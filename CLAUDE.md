# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working
with code in this repository.

## Project context and aims

The severus R package calculates spectral fire/burn severity data
products from satellite time series using Google Earth Engine (GEE) and
the rgee package. It also uses Google Drive (and, later, Google Cloud
Storage) to move data.

It is meant for **any geography, any burned area dataset and any
scale**: from one fire supplied by the user to large annual catalogues.
Portability, scalability and generality come first in the design. It
started from the code of the Portuguese SeverusPT project but breaks
from it: never fix a region, CRS, dataset, account or path in `R/`;
these are settings of the user.

Any catalogue of timestamped burned areas can be used. Products are
multi-sensor, multi-index and multi-indicator, on annual basis and for
time windows ending 3, 6, 9 and 12 months after fire (longer windows are
possible). Average/median composites of cloud-masked images are used to
get, as far as possible, cloud-free mosaics.

The delta follows the homologous year approach: the pre-fire period is
the same period of the year as the post-fire one, in a year before the
fire, to avoid phenological/seasonal deviations. The baseline always
stays before the fire.

`ROADMAP.md` has the approved plan and milestones. M0 and M1 are done;
**M2 (corrected calculation) is next, and M3 (job engine) needs a design
note agreed with the user before coding**.

## Working rules

- Do not redesign the core calculation
  ([`sev_gee_process_task()`](reference/sev_gee_process_task.md)) or
  deviate from the existing code style without the user’s approval. Keep
  the human-centric style.
- Anything that starts a GEE export or connects to Google
  ([`sev_connect()`](reference/sev_connect.md),
  [`rgee::ee_Initialize()`](https://r-spatial.github.io/rgee/reference/ee_Initialize.html))
  uses the user’s account and quota: 1,000 EECU-hours per month. Ask
  first, and use one small fire.
- Do not create or push to GitHub, or publish anything, without asking.
- `legacy/` is local only (git-ignored). It holds the original SeverusPT
  scripts, task table and manuals. **Never run its scripts**: they
  [`setwd()`](https://rdrr.io/r/base/getwd.html) into the live
  production project, overwrite public GEE assets and send email.
- Keep emails, service accounts, buckets and project IDs out of tracked
  files. The only email is the maintainer’s, in `DESCRIPTION`.

## Commands

`Rscript` may not be on the PATH; on the main machine use
`C:/Program Files/R/R-4.5.2/bin/x64/Rscript.exe`.

``` r

pkgload::load_all()                                   # load the package
roxygen2::roxygenise()                                # update man/ and NAMESPACE
testthat::test_local()                                # all tests
testthat::test_local(filter = "crs")                  # one test file
rcmdcheck::rcmdcheck(args = c("--as-cran", "--no-manual"))
```

Set `RETICULATE_PYTHON` to a Python with `earthengine-api`. Git Bash
does not read the R environment file in Documents, and without it
reticulate tries to download its own Python. Set `NOT_CRAN=true` too, or
the Earth Engine tests are skipped.

No test connects to Google. `tests/testthat/helper-ee.R` starts Earth
Engine with the offline function list of its Python library, so
calculations can be built and inspected (`ee_graph()`,
`capture_export()`) but not run. Use this to show that a refactor leaves
the calculation unchanged, at no cost.

## Architecture

**Settings** (`config.R`): [`sev_config()`](reference/sev_config.md)
holds region, CRS, datasets, naming and account;
[`sev_dataset()`](reference/sev_dataset.md) describes one burned area
asset and its field names. Functions take `config = sev_config_get()`.

**Tasks** (`task_generator.R`, `task_management.R`): one row per
product. [`sev_task_generate()`](reference/sev_task_generate.md) expands
parameter vectors into rows;
[`sev_task_get()`](reference/sev_task_get.md) returns one row of class
`task`, read with accessors such as `sev_sat_code(task)`. The CSV table
and the `sev_task_update_*()` functions are temporary: the SQLite job
engine of M3 replaces them. There is no loop that runs a whole table
yet.

**GEE computation** (`gee_calc.R`), in
[`sev_gee_process_task()`](reference/sev_gee_process_task.md):

1.  Select fires for the year, above the minimum size and with a valid
    date ([`sev_fires_filter()`](reference/sev_fires_filter.md)).
2.  Look up the cloud mask, scaling and index functions for the sensor
    ([`sev_get_mask_fun()`](reference/sev_get_mask_fun.md),
    [`sev_get_scale_fun()`](reference/sev_get_scale_fun.md),
    [`sev_get_index_fun()`](reference/sev_get_index_fun.md)).
3.  For each fire polygon, build pre- and post-fire composites around
    its own ignition date: filter, mask, scale, compute the index per
    image, then take the median.
4.  Compute the indicator, clip to the polygon and add it to an
    accumulating image with server-side `iterate()`.
5.  Export to Google Drive.

[`sev_gee_collection()`](reference/sev_gee_collection.md) renames every
sensor’s bands to common names (`Blue`, `NIR`, `SWIR1`, …), so index
functions are written once. Tasseled cap and NBRP are sensor-specific.
`LTH` merges Landsat 5, 7 and 8, adjusting TM/ETM+ reflectance to OLI.

**After the export**:
[`sev_gee_download_drive()`](reference/sev_gee_download_drive.md),
[`sev_raster_zeros_to_na()`](reference/sev_raster_zeros_to_na.md),
optionally [`sev_project()`](reference/sev_project.md), then
[`sev_meta_build()`](reference/sev_meta_build.md) and
[`sev_meta_write()`](reference/sev_meta_write.md).

**Adding an index** means editing `gee_indices.R`, the lookup in
`gee_calc.R`, the name and formula in `metadata.R`, and
[`sev_task_values()`](reference/sev_task_values.md). A new sensor also
needs `gee_data.R`, `gee_prepare.R` and
[`sev_spatial_resolution.task()`](reference/sev_spatial_resolution.task.md).

## Product conventions

File: `SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03`

- Fields: project, severity indicator, base index, satellite, dataset
  code + year, reference periods, CRS, calculation date, version.
- `R003P006` = 3-month moving composite ending 6 months after fire
  (months 4 to 6); `S` replaces `R` for a fixed pre-fire window.

Indicators: `DELTA` = pre - post; `RDT` = delta / sqrt(abs(pre)); `RBR`
= delta / (pre + 1.001).

Values are INT4S scaled by 10000, with 0 as no-data in the GEE export.
Months count as 30 days.

## Known issues, to correct in M2

- `LTH` replaces a missing side (no images before or after) with 0, so
  severity is wrong there. Other sensors skip the pixel.
- The Sentinel-2 mask uses QA60, which has no data from 2022-01-25 to
  2024-02-28.
- [`sev_fill_lt7()`](reference/sev_fill_lt7.md) smooths the whole image,
  not only the gaps.
- Landsat 9 (`L9OLI`) has band, mask and index support but is not in
  [`sev_task_values()`](reference/sev_task_values.md),
  [`sev_spatial_resolution.task()`](reference/sev_spatial_resolution.task.md)
  or `LTH`.
- With `preFireType = "fixed"`, `preFireRef` is applied as days, not
  months.
- Overlapping fires in the same year are summed, and true zero values
  become NA.
- Pre-fire minus post-fire is used for every index, so the sign is
  reversed for indices that rise after fire (e.g. BAI, MIRBI).
- Nothing checks that the time window has closed or that the sensor has
  data for it.
- Equal-area projections chosen by
  [`sev_crs_choose()`](reference/sev_crs_choose.md) are not accepted for
  exports yet.

## Code style

Functions use the `sev_` prefix with roxygen headers (markdown);
arguments, settings and task fields are camelCase. Earth Engine code
uses `%>%` with `ee$ImageCollection$...` methods and often `=` for
assignment. Files are split by `## ---- ##` banner comments. Keep R
sources ASCII. No [`library()`](https://rdrr.io/r/base/library.html),
[`setwd()`](https://rdrr.io/r/base/getwd.html) or `<<-` in `R/`.
