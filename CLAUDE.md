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

**Tasks** (`task_generator.R`, `task_management.R`): the parameters of
one product. [`sev_task_generate()`](reference/sev_task_generate.md)
expands parameter vectors into rows;
[`sev_task_get()`](reference/sev_task_get.md) returns one row of class
`task`, read with accessors such as `sev_sat_code(task)`.

**Jobs** (`jobs.R`, `jobs_run.R`, `jobs_db.R`; design in
`dev/job-engine.md`): tasks that differ only in the indicator form one
job. Jobs, batches, fires, products and log are in `severus.sqlite` in
the project folder. `sev_run_pass()` moves every job as far as it can
go: prepare, submit, status, download, merge, metadata. Batches are
saved as `submitting` with their name **before** they are sent, so a
crash never repeats an export. Each job keeps its own copy of the
settings that change results. All contact with Earth Engine is in the
`sev_ee_*()` functions at the end of `jobs_run.R` and in `storage.R`;
`helper-jobs.R` replaces them in the tests and can fail or crash on
purpose.

**Burned areas** (`fires.R`):
[`sev_fires_read()`](reference/sev_fires_read.md) gives any file or `sf`
object the standard fields. A dataset with `file` skips the asset:
`sev_task_fires_file()` selects the fires in R and `sev_batch_fires()`
sends them with the request. Both routes give the same table to the job
engine.

**Monitoring** (`monitor.R`):
[`sev_monitor_fire()`](reference/sev_monitor_fire.md) runs
[`sev_gee_severity()`](reference/sev_gee_severity.md) for one fire and
gets the images directly with `computePixels` (`sev_get_image()`, in
tiles). The control is another polygon with the same date. Metrics come
from the local rasters. The main rasters must be the same with and
without the extras.

**App** (`app.R`): [`sev_app()`](reference/sev_app.md) is a thin layer
that calls the same functions and keeps nothing of its own. Jobs run
through
[`sev_job_run_background()`](reference/sev_job_run_background.md)
(`background.R`), a separate R process that holds the lock file of the
project; [`sev_job_stop()`](reference/sev_job_run_background.md) leaves
a file that asks it to stop. Errors of that process are written as
`FAILED:` in `work/background.log`. In tests with
[`shiny::testServer()`](https://rdrr.io/pkg/shiny/man/testServer.html),
read each output, or errors in tables stay hidden.

**Quota** (`eecu.R`): use of the month from Cloud Monitoring, expected
cost from past jobs.

**Sensors and time windows** (`sensors.R`):
[`sev_sensors()`](reference/sev_sensors.md) holds pixel size and dates
of each satellite. `sev_window_dates()` gives the windows of one
ignition date in R; it must agree with
[`sev_gee_severity()`](reference/sev_gee_severity.md).
[`sev_task_check()`](reference/sev_task_check.md) finds tasks without
images or bands and windows that have not ended.

**GEE computation** (`gee_calc.R`):

1.  `sev_task_fires()` selects the fires and gives them standard fields:
    `fire_id`, `fire_date` (text), `area_ha`.
2.  [`sev_gee_severity()`](reference/sev_gee_severity.md) is the core.
    For **each fire polygon** it builds pre- and post-fire composites
    around **its own ignition date**: filter, mask, scale, fill,
    harmonize, compute the index per image, then take the median. Every
    fire gets the same post-fire period, counted from the day it
    started.
3.  The result has one band per indicator plus `DATE`, `NPRE` and
    `NPOST`. Fires are sorted by date and put together with server-side
    `iterate()` (default) or `map()` + `mosaic()` (`fireLoop`), with the
    most recent on top.
4.  [`sev_gee_export()`](reference/sev_gee_export.md) exports to Google
    Drive on a pixel grid shared by all batches.

`LTH` joins the Landsat satellites with images in those years, adjusting
TM/ETM+ reflectance to OLI.

**Batches** (`batches.R`):
[`sev_fires_table()`](reference/sev_fires_table.md) lists the fires with
their limits, [`sev_fires_batch()`](reference/sev_fires_batch.md) groups
them by location (never by date),
[`sev_merge_batches()`](reference/sev_merge_batches.md) joins the files
and keeps the most recent fire.

[`sev_gee_collection()`](reference/sev_gee_collection.md) renames every
sensor’s bands to common names (`Blue`, `NIR`, `SWIR1`, …), so index
functions are written once. Tasseled cap and NBRP are sensor-specific.

[`sev_gee_process_task()`](reference/sev_gee_process_task.md) exports
one task in a single file, without the job engine.

**Adding an index** means editing `gee_indices.R`, the lookup in
`gee_calc.R`, the name and formula in `metadata.R`, and
[`sev_task_values()`](reference/sev_task_values.md). A new sensor also
needs `gee_data.R`, `gee_prepare.R` and
[`sev_sensors()`](reference/sev_sensors.md).

## Product conventions

File: `SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03`

- Fields: project, severity indicator, base index, satellite, dataset
  code + year, reference periods, CRS, calculation date, version.
- `R003P006` = 3-month moving composite ending 6 months after fire
  (months 4 to 6); `S` replaces `R` for a fixed pre-fire window.

Indicators: `DELTA` = pre - post; `RDT` = delta / sqrt(abs(pre)); `RBR`
= delta / (pre + 1.001).

Values are INT4S scaled by 10000, with -2147483648 as no-data; 0 is a
valid value. Months count as 30 days.

## Things to know

- Pre-fire minus post-fire is used for every index, so the sign is
  reversed for indices that rise after fire (e.g. BAI, MIRBI).
- Never read Earth Engine times (milliseconds) into R: reticulate
  returns -1 for whole numbers above 2^31, without an error, and the
  next Python call fails with a misleading message. Format dates as text
  in Earth Engine.
- QA60 marks most clouds as clear from 2022-01-26 to 2024-02-27, so
  Cloud Score+ is the default for Sentinel-2.
- Earth Engine reads coordinate systems as EPSG codes or WKT 1, not WKT
  2 or PROJ text: use `sev_crs_gee()`.
- Exports write 0 in masked pixels even with the `noData` option, so
  [`sev_gee_export()`](reference/sev_gee_export.md) unmasks with the
  no-data value first.
- [`clip()`](https://rdrr.io/r/graphics/clip.html) gives pixels at the
  limit of a polygon a mask between 0 and 1, and `mosaic()` uses the
  mask as opacity, so fires that touch are mixed. Use `sev_gee_clip()`.
- More than about 200 fires in one `iterate()` calculation can fail with
  “Computation is too complex”.
- `test-live.R` is the only test that connects to Google. It runs only
  with `SEV_LIVE_PROJECT` set, and alone (`filter = "live"`), because
  the offline Earth Engine stays active in the session.

## Code style

Functions use the `sev_` prefix with roxygen headers (markdown);
arguments, settings and task fields are camelCase. Earth Engine code
uses `%>%` with `ee$ImageCollection$...` methods and often `=` for
assignment. Files are split by `## ---- ##` banner comments. Keep R
sources ASCII. No [`library()`](https://rdrr.io/r/base/library.html),
[`setwd()`](https://rdrr.io/r/base/getwd.html) or `<<-` in `R/`.
