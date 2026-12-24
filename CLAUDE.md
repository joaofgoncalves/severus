# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working
with code in this repository.

## Project context and aims

The severus R package calculates spectral fire/burn severity data
products from satellite time series using Google Earth Engine (GEE) and
the rgee package. It also uses Google Drive or Google Cloud Storage to
move data (the second was tested only with stand-ins).

It is meant for **any geography, any burned area dataset and any
scale**: from one fire supplied by the user to large annual catalogues.
Portability, scalability and generality come first in the design. It
started from the code of the Portuguese SeverusPT project but breaks
from it: never fix a region, CRS, dataset, account or path in `R/`;
these are settings of the user.

João Gonçalves is the only author, and also wrote all the code of
SeverusPT. Do not add other authors or contributors to `DESCRIPTION`,
the README, comments or other files without asking.

Any catalogue of timestamped burned areas can be used. Products are
multi-sensor, multi-index and multi-indicator, on annual basis and for
time windows ending 3, 6, 9 and 12 months after fire (longer windows are
possible). Median composites of cloud-masked images are used to get, as
far as possible, cloud-free mosaics.

The delta follows the homologous year approach: the pre-fire period is
the same period of the year as the post-fire one, in a year before the
fire, to avoid phenological/seasonal deviations. The baseline always
stays before the fire.

Version 1.1.0 is complete. `ROADMAP.md` has its state, known limits and
possible next steps, and `dev/roadmap-1.0.md` the finished plan with its
decisions. **No next step is approved yet: agree on it with the user
first, and on a design note before any change of the core calculation or
of the job engine.**

## Working rules

- Do not redesign the core calculation
  ([`sev_gee_process_task()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_process_task.md))
  or deviate from the existing code style without the user’s approval.
  Keep the human-centric style.
- Anything that starts a GEE export or connects to Google
  ([`sev_connect()`](https://joaofgoncalves.github.io/severus/reference/sev_connect.md),
  [`rgee::ee_Initialize()`](https://r-spatial.github.io/rgee/reference/ee_Initialize.html))
  uses the user’s account and quota: 1,000 EECU-hours per month. Ask
  first, and use one small fire.
- Do not create or push to GitHub, or publish anything, without asking.
- `legacy/` is local only (git-ignored). It holds the original SeverusPT
  scripts, task table and manuals. **Never run its scripts**: they
  [`setwd()`](https://rdrr.io/r/base/getwd.html) into the live
  production project, overwrite public GEE assets and send email.
- **The README and all other documentation must always be up to date and
  helpful**, because they are how users find their way in the package.
  Update them in the same change as the code, not later: `README.md`
  (what it does, installation, app, and one or two examples that anyone
  can repeat), the guides in `vignettes/`, the help pages (roxygen), the
  help of the app (`SEV_APP_HELP`), `NEWS.md` and the pictures. Write
  for someone who has never used the package. `test-docs.R` checks the
  code, links and pictures, but not if the text is still true: read it.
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

No test connects to Google, except `test-live.R` when it is asked for
(see below). `tests/testthat/helper-ee.R` starts Earth Engine with the
offline function list of its Python library, so calculations can be
built and inspected (`ee_graph()`, `capture_export()`) but not run. Use
this to show that a refactor leaves the calculation unchanged, at no
cost.

**Releases** (only when the user asks): write the version in
`DESCRIPTION` and as the first heading of `NEWS.md`, merge into `main`,
wait for its checks, and push the tag `v<version>`. GitHub then makes
the release, with the notes of that heading. Afterwards, `DESCRIPTION`
goes to `<version>.9000` and `NEWS.md` gets the heading
`# severus (development version)`. Work is done in a branch and merged
by pull request. If the Mac check says “not acquired by Runner”, GitHub
had no machine free: run it again.

## Architecture

**Settings** (`config.R`):
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md)
holds region, CRS, datasets, naming and account;
[`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md)
describes one burned area asset and its field names. Version numbers are
in `version.R`, with the rules of the SeverusPT manual (`v03` in file
names, `v3.0.0` in the metadata). The project and contact details of the
metadata are in `SEV_META_DETAILS` (`metadata.R`); jobs do not keep a
copy, because they do not change the results. A list of settings can be
changed without
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md),
so
[`sev_config_write()`](https://joaofgoncalves.github.io/severus/reference/sev_config_read.md)
checks the datasets again. Functions take `config = sev_config_get()`.

**Tasks** (`task_generator.R`, `task_management.R`): the parameters of
one product.
[`sev_task_generate()`](https://joaofgoncalves.github.io/severus/reference/sev_task_generate.md)
expands parameter vectors into rows;
[`sev_task_get()`](https://joaofgoncalves.github.io/severus/reference/sev_task_get.md)
returns one row of class `task`, read with accessors such as
`sev_sat_code(task)`.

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
[`sev_fires_read()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_read.md)
gives any file or `sf` object the standard fields. A dataset with `file`
skips the asset: `sev_task_fires_file()` selects the fires in R and
`sev_batch_fires()` sends them with the request. Both routes give the
same table to the job engine. Dates to leave out go through
`sev_exclude_days()`, whatever the format of the dataset is. What was
repaired in a shape is in `shape_quality`.

**Monitoring** (`monitor.R`):
[`sev_monitor_fire()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_fire.md)
runs
[`sev_gee_severity()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_severity.md)
for one fire and gets the images directly with `computePixels`
(`sev_get_image()`, in tiles). The control is another polygon with the
same date. Metrics come from the local rasters. The main rasters must be
the same with and without the extras.
[`sev_monitor_plan()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_plan.md)
gives periods and cost without connecting.

**Metadata** (`metadata.R`, fields in `inst/extdata/meta_template.csv`):
a setting that changes the values must be written there.
`sev_meta_layer()` adapts it to the extra layers.

**App** (`app.R`; window for folders and files, and the list of recent
projects, in `app_browse.R`, help and next step in `app_help.R`, lists
of assets, fields and years in `app_assets.R`, region map and time
windows in `app_visual.R`, what the app is doing in `app_work.R`, state
of the work after **Run** in `app_progress.R`, file metadata in
`app_metadata.R`, where a new metadata field needs a group and a text):
[`sev_app()`](https://joaofgoncalves.github.io/severus/reference/sev_app.md)
is a thin layer that calls the same functions and keeps nothing of its
own. Every field needs a text in `SEV_APP_HELP`. An error in an
`observe()` or in the reactive of an `observeEvent()` closes the page,
so use `attempt()`. What takes time also gets a title and steps,
`attempt(expr, title, steps)`, from `SEV_APP_STEPS`: it is the only way
to say that the app is working, and the logo of Earth Engine is only for
what is done at Google (rules in `dev/app-messages.md`). Functions of
the package say how much is ready with `sev_progress()`.
`dev/app-demo.R` opens the app with slow stand-ins for Google, to look
at it and to make its pictures. The recent projects are in a text file
in [`tools::R_user_dir()`](https://rdrr.io/r/tools/userdir.html), the
only thing the app writes outside the project: `tests/testthat/setup.R`
and the demo use another folder, so they never change the list of the
user. Connect with `online()`, which refuses logins that are not saved:
`rgee` would wait for a new one in the console. Jobs run through
[`sev_job_run_background()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run_background.md)
(`background.R`), a separate R process that holds the lock file of the
project;
[`sev_job_stop()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run_background.md)
leaves a file that asks it to stop. That process writes `Started:` and
its errors, as `FAILED:`, in `work/background.log`; the bar at the top
reads them with the database, so it is also right after the page is
loaded again. Buttons that remove are red and ask first; the job numbers
of the question are kept in `pending()`, because the table can change
before the answer. In tests with
[`shiny::testServer()`](https://rdrr.io/pkg/shiny/man/testServer.html),
read each output, or errors in tables stay hidden.

**Quota** (`eecu.R`): use of the month from Cloud Monitoring, expected
cost from past jobs.

**Sensors and time windows** (`sensors.R`):
[`sev_sensors()`](https://joaofgoncalves.github.io/severus/reference/sev_sensors.md)
holds pixel size and dates of each satellite. `sev_window_dates()` gives
the windows of one ignition date in R; it must agree with
[`sev_gee_severity()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_severity.md).
[`sev_task_check()`](https://joaofgoncalves.github.io/severus/reference/sev_task_check.md)
finds tasks without images or bands and windows that have not ended.

**GEE computation** (`gee_calc.R`):

1.  `sev_task_fires()` selects the fires and gives them standard fields:
    `fire_id`, `fire_date` (text), `area_ha`.
2.  [`sev_gee_severity()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_severity.md)
    is the core. For **each fire polygon** it builds pre- and post-fire
    composites around **its own ignition date**: filter, mask, scale,
    fill, harmonize, compute the index per image, then take the median.
    Every fire gets the same post-fire period, counted from the day it
    started.
3.  The result has one band per indicator plus `DATE`, `NPRE` and
    `NPOST`. Fires are sorted by date and put together with server-side
    `iterate()` (default) or `map()` + `mosaic()` (`fireLoop`), with the
    most recent on top.
4.  [`sev_gee_export()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_export.md)
    exports to Google Drive on a pixel grid shared by all batches.

`LTH` joins the Landsat satellites with images in those years, adjusting
TM/ETM+ reflectance to OLI.

**Batches** (`batches.R`):
[`sev_fires_table()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_table.md)
lists the fires with their limits,
[`sev_fires_batch()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_batch.md)
groups them by location (never by date), with the limits of `batchFires`
and `batchWidth` or in the number of `config$batches`,
[`sev_merge_batches()`](https://joaofgoncalves.github.io/severus/reference/sev_merge_batches.md)
joins the files and keeps the most recent fire.

[`sev_gee_collection()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_collection.md)
renames every sensor’s bands to common names (`Blue`, `NIR`, `SWIR1`,
…), so index functions are written once. Tasseled cap and NBRP are
sensor-specific.

[`sev_gee_process_task()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_process_task.md)
exports one task in a single file, without the job engine.

**Adding an index** means editing `gee_indices.R` (with `SEV_INDICES`),
the lookup in `gee_calc.R`, and the name and formula in `metadata.R`.
Users add theirs with
[`sev_index()`](https://joaofgoncalves.github.io/severus/reference/sev_index.md),
a formula kept in `config$indices` and copied to each job. A test
compares the formula in the metadata with the calculated one.

**Adding a satellite** means an entry in `sev_sensor_data()`
(collection, bands with common names, mask, scale), a row in
[`sev_sensors()`](https://joaofgoncalves.github.io/severus/reference/sev_sensors.md),
and its cost in `SEV_EECU_RATE`. The first satellites keep their own
code in `gee_data.R`, `gee_prepare.R` and the lookups. Check real pixel
values first: the catalogue does not always give the scale, and band
names can mislead (VIIRS `SWIR3` is the common `SWIR2`).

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
- `batches`, `batchFires`, `batchWidth` and `fireLoop` only divide the
  work (`SEV_JOB_DIVISION`). The products are the same, so
  [`sev_job_add()`](https://joaofgoncalves.github.io/severus/reference/sev_job_add.md)
  ignores them when it looks for a job that already exists.
- Dates as text of an asset go through `sev_gee_date()`: Earth Engine
  fails if the text is longer than the pattern, for example with a time.
- Never read Earth Engine times (milliseconds) into R: reticulate
  returns -1 for whole numbers above 2^31, without an error, and the
  next Python call fails with a misleading message. Format dates as text
  in Earth Engine.
- QA60 marks most clouds as clear from 2022-01-26 to 2024-02-27, so
  Cloud Score+ is the default for Sentinel-2.
- Earth Engine reads coordinate systems as EPSG codes or WKT 1, not WKT
  2 or PROJ text: use `sev_crs_gee()`.
- Exports write 0 in masked pixels even with the `noData` option, so
  [`sev_gee_export()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_export.md)
  unmasks with the no-data value first.
- [`clip()`](https://rdrr.io/r/graphics/clip.html) gives pixels at the
  limit of a polygon a mask between 0 and 1, and `mosaic()` uses the
  mask as opacity, so fires that touch are mixed. Use `sev_gee_clip()`.
- More than about 200 fires in one `iterate()` calculation can fail with
  “Computation is too complex”.
- MODIS and VIIRS composites have the date of their first day, so the
  pre-fire window moves back when it is close to the fire
  (`sev_composite_days()`). `sev_window_dates()` and
  [`sev_gee_severity()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_severity.md)
  must both do it.
- Product names do not have all parameters (MODIS product, smallest
  fire, level): a job whose names are taken adds `_J<jobID>`, and
  `sev_monitor_same()` refuses to mix them in one folder.
- An export sent again without an answer to the first keeps its name and
  `requestID`; a failed one gets new ones. A cancelled batch is only
  sent again when Earth Engine says that its export ended. This is what
  avoids paying twice.
- Snow before and after a fire hides it (RBR 0.01 instead of 0.35 in a
  boreal fire), so `sev_snow_note()` warns above 45 degrees of latitude
  when `maskSnow = FALSE`.
- Guides (`vignettes/`) must not connect to Google: chunks that need it
  have `eval = FALSE`. Their figures are made with `dev/guide-fires.R`
  (uses quota) and `dev/guide-figures.R`.
- `rgee` logs in with `auth_mode = "notebook"`, which expires after 7
  days, and does it again by itself when a login expires, also when
  there is nobody to answer. So
  [`sev_connect()`](https://joaofgoncalves.github.io/severus/reference/sev_connect.md)
  first checks the saved login (`sev_login_check()`) and chooses the
  login of the computer (`sev_login_mode()`): `"localhost"`, or
  `"notebook"` on servers. Connect only through it.
- [`rgee::ee_install()`](https://r-spatial.github.io/rgee/reference/ee_install.html)
  deletes an environment called `rgee` and makes it again: never run it
  on a computer that is already set up. It saves Python as
  `EARTHENGINE_PYTHON`, which reticulate does not read
  (`sev_use_python()`).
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
