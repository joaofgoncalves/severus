# The plan of version 1.0.0

This is the plan that was approved in December 2026, with what was found and decided in each milestone. All of it is done. It is kept to explain why things are as they are: what is next is in [`ROADMAP.md`](../ROADMAP.md).

Parts called "today" or "current code" describe the SeverusPT code, before `severus`.

## Context

`severus` is a new, general R package for mapping burn severity with Google Earth Engine (GEE). It must work for **any geography, any burned area dataset and any scale**, from one fire to a continental catalogue. It starts from the SeverusPT code but is not tied to that project: Portugal is only one possible use case.

Two uses:

1. **Catalogues**: severity products for many fires, grouped by year or fire season.
2. **Single-fire monitoring**: long-term severity rasters for polygons supplied by the user (new).

The scientific core stays: homologous-year delta, median composites, one computation per fire date.

## Design principles (these come first)

1. **No geography in the code.** Region, projection, dataset, dates and naming come from the user's data or settings. The package never assumes a country.
2. **Any dated polygons work.** Named datasets are optional helpers, not special cases in the core.
3. **Any size.** The same call works for 1 or 100,000 fires; the package splits the work into batches.
4. **Any user and computer.** Windows, macOS and Linux; personal or service account; any GEE project and quota. No fixed paths, accounts or buckets.
5. **Any fire regime.** Both hemispheres, seasons that cross the new year, cloudy tropics, snowy or dark high latitudes.
6. **Defaults are choices, not limits.** Settings can be changed and are recorded in the metadata. Two parts of the core are fixed: the median, and the adjustment of Landsat 5 and 7 when satellites are joined.

### What is tied to Portugal today, and its replacement

| Today | In `severus` |
|---|---|
| Fixed bounding box of mainland Portugal | Calculated from the fires in each batch |
| Export in UTM 29N, then ETRS89/PT-TM06, always two files | One CRS, chosen by the user or automatically: local UTM for compact areas, an equal-area projection for large ones. Extra CRS copies are optional |
| Only `ICNF` and `EFFIS` accepted, with personal assets | Any asset, file or `sf` object, with user-set date, year and area fields and a free dataset code |
| 1 January dates always removed for EFFIS | A date-quality rule the user can switch on for any dataset |
| Calendar year only | Fire year with a configurable start month (e.g. July to June) |
| Metadata with SeverusPT contacts and Lisbon time | User-set project details and UTC time |
| Fixed settings: 10 ha, 3-month windows | Same values as defaults, adjustable. The median stays fixed, because it is part of the core calculation |
| `SPT` names in code and files | `sev_` functions; configurable project code, default `SEV` |

## Decisions already made

SQLite job database with CSV import/export; DELTA, RDT and RBR computed in one GEE job; corrected methods as default with product version `v03` (also a setting); new repo in this folder with a clean start; monitoring is centred on rasters, with optional tables and unburned control; job engine before polygon import, monitoring and Shiny. Development budget: 1,000 EECU-hours per month (GEE Contributor tier).

## What I found in the current code

**Calculation errors to fix**

- **LTH treats missing images as 0**, so severity becomes the pre-fire value. Confirmed in existing 2024 products.
- **Sentinel-2 cloud band QA60 misses most clouds** from 2022-01-26 to 2024-02-27. Checked on cloudy images at four sites: in Portugal, Australia and Zambia it marked 0 to 11% of the area as cloud where 47 to 80% was cloudy. Parts of California are filled.
- **The Landsat 7 filter smooths the whole image**, not only the scan-line gaps.
- **LTH is now only Landsat 8**: Landsat 7 data end in January 2024 and Landsat 9 is missing. LTH and L8 DELTA for 2025 are identical in every pixel.
- **Products can be computed before their time window has closed**, and nothing marks them as incomplete.

**Data sources**

- Collection IDs, scale and offset values match the current GEE catalogue for Sentinel-2, Landsat 5/7/8/9 (L2) and MODIS.
- **Terra stopped collecting data on 1 December 2026.** Aqua is expected to follow around September 2027; VIIRS is the successor.

**Scale, cost and recovery**

- **The per-fire calculation is right and stays.** Each fire has its own start date, so images are searched and composites are made for each polygon separately, and every fire gets the same post-fire period counted from its own start date. This is a key design element of the annual products.
- What limits scale is only how the results are put together: all fires of a year are added, one after another, into a single image that is exported for the whole region at once. The size of that single job grows with the number of fires. Batches (M2) split the fires by location, never by date, so each fire keeps its own dates.
- **How this was checked** (December 2026, GlobFire fires, Landsat 8 and MODIS):
  - Six fires in Australia with ignition dates from February to December 2019 gave **exactly the same values in one group and one by one**, for the windows ending 3 and 12 months after fire. A separate calculation, written only for this check, gave the same severity, apart from differences of 1 in 10,000 in one case. One of the 12 cases had no clear images, in all three ways. So the loop does not mix the dates of the fires.
  - The number of fires in one calculation has a limit. In one area of Zambia, 200 fires took 76 seconds, 400 did not finish in 100 seconds and 800 failed with "Computation is too complex".
  - The same per-fire function run side by side (`map()`) instead of one after another (`iterate()`) gave the same values, handled 800 fires in 20 seconds and used half the quota at 200 fires (142 against 302 EECU-seconds).
- **What was decided:** `iterate()` stays the default, in batches of up to 50 fires, where both ways cost about the same. `sev_config(fireLoop = "map")` is there for larger batches.
- **Test with real exports (23 December 2026):** Landsat 8, three indicators, GlobFire 2020. With 26 fires, one export used 0.5 EECU-hours and 4 batches 0.17. With 135 fires, one export (`"map"`) used 5.0, 8 batches 0.8 to 1.0, and 23 batches 0.35. Google worked on 3 exports at a time, the time was not clearly shorter with batches, and the products were identical. So `batches = "auto"` keeps the groups by location, because they use less quota.
- Median cost per product, from 84 past jobs over Portugal: Sentinel-2 27.6, LTH 14.2, L8 13.1, MODIS 0.3 EECU-hours. The three indicators repeat the same work.
- Jobs cannot resume: the GEE task exists only in the R session, download failures are hidden, one error stops the loop, and cancelled tasks count as finished.

## Roadmap

Each milestone ends with a pull request, passing checks and your review.

### M0. New repository (done)

- Start git here with a clean first commit, without outputs, live task tables or personal details (emails, service accounts, buckets, project IDs).
- Save this roadmap as `ROADMAP.md` and rewrite `CLAUDE.md` for the general package.
- **Decided:** a public repository on GitHub.

### M1. General package foundation (done)

- **Settings:** `sev_config()` replaces `globvars.r`. It holds the GEE project, storage, region, CRS, fire-year start, naming, project details and quota, and can be saved per project as a readable file. Paths are relative to a project folder the user picks.
- **Setup:** `sev_setup()` checks Python, the Earth Engine login and storage access, and explains what is missing.
- **Structure:** correct `DESCRIPTION` and roxygen tags; no `setwd()`, `library()` or `<<-` in package code. Old scripts are not carried into the package.
- **Names:** `spt_` becomes `sev_`, grouped by topic (`sev_calc_*`, `sev_mask_*`, `sev_gee_*`, `sev_job_*`, `sev_fires_*`). I provide an old-to-new table.
- **Dependencies:** drop `tidyverse`, `raster`, `crayon`, `clisymbols` and `rgee:::` internals. Shiny packages are optional.
- **Tests and CI:** testthat, with GitHub Actions for checks on three systems, coverage, website and releases.
- **Done when:** `R CMD check --as-cran` has 0 errors and 0 warnings, notes are explained, and no country, CRS or account is fixed in `R/`.

### M2. Corrected and scalable calculation (done)

Main files: `R/gee_calc.R`, `gee_data.R`, `gee_prepare.R`, `post_proc.R`.

- **General input:** the calculation accepts any fire collection with the standard fields, instead of branching on `ICNF` or `EFFIS`.
- **Batches:** fires are grouped by location into batches with their own export area, then merged locally. The per-fire calculation, with the start date of each fire, stays as it is. Batch size is set from measurements. Tests must show that a fire gives the same values alone or in a batch with fires of other dates.
- **Combined indicators:** one multi-band export, split locally into the usual single-indicator files.
- **Missing data:** no-data if either side is empty, for all sensors, with a real no-data value. An optional layer gives the number of clear observations per pixel.
- **Masks:** Cloud Score+ for Sentinel-2 (adjustable threshold, default 0.60, available from 2015); dilated clouds for Landsat; optional snow mask.
- **Landsat:** fill only the gaps in Landsat 7; enable Landsat 9 and add it to LTH.
- **Checks before submitting:** sensor data exist for both windows, the index suits the sensor, and the window has closed. Otherwise the job waits or is marked provisional.
- **CRS:** `sev_project()` replaces `spt_project_to_pttm06()`, for any CRS. To confirm: GEE accepts custom equal-area projections.
- **Decided:** where fires overlap, the most recent one is kept. Before, they were added.

### M3. Job engine and EECU tracking (done)

The design and its reasons are in `dev/job-engine.md`. Two names changed: running again always continues, so there is no `sev_job_resume()`, and the CSV functions are `sev_job_export()` and `sev_job_import()`.

- **Co-design first:** a short design note on tables, states and functions, agreed with you before coding.
- **Stages:** submit, GEE export, download, post-process, merge batches, metadata. Each stores status, attempts, times and last error; the GEE operation ID is saved, so any later session can continue.

| Task | Proposed functions |
|---|---|
| Plan | `sev_job_plan()` (preview with cost), `sev_job_add()`, `sev_job_edit()`, `sev_job_remove()` |
| Run | `sev_job_run()`, `sev_job_sync()` |
| Recover | `sev_job_resume()`, `sev_job_retry(from = "download")`, `sev_job_cancel()` |
| Inspect | `sev_job_list()`, `sev_job_log()`, `sev_job_export_csv()`, `sev_job_import_csv()` |

- **Running:** several jobs run at once and are checked together. A failed batch is retried alone, without repeating the others. After a crash, submissions are matched to GEE by name, so nothing is paid for twice.
- **Storage:** Google Drive or Google Cloud Storage. Large exports that GEE splits into several files are handled.
- **EECU:** `sev_eecu_usage()` reuses `scripts/gee_eecu_monthly.R`; `sev_eecu_estimate()` predicts cost from sensor, number of fires, burned area and past jobs. Warnings at 50, 80 and 100% of whatever quota the user sets.
- **Release 0.1.0**: catalogues for any region. Released together with M5 and M6 as 0.3.0.

**Large test (23 December 2026).** GlobFire 2020 in western Iberia: 135 fires, 85,500 ha, three indicators, post-fire months 1 to 3, in 8 batches per satellite. Both jobs took 28 minutes together.

| | Landsat 8 | Sentinel-2 |
|---|---|---|
| Cost of the three indicators together (EECU-hours) | 0.74 | 1.62 |
| Fires with data | 135 of 135 | 135 of 135 |

- Past SeverusPT products cost a median of 13.1 (Landsat 8) and 27.6 (Sentinel-2) for **one** indicator, but with other fires, so this is not a strict comparison.
- Five fires were calculated again alone. All pixels with their date were the same, except on the line between two fires that touch each other, where values and dates of both were mixed. This was an error of the new joining step, not of the original code. It is corrected and has its own test.
- After the correction, the same catalogue was calculated with HLS. All 929,059 pixels inside the 135 polygons have the ignition date of their own fire, and all 68 dates are present.

### M4. Burned area data (done)

Files are used directly in jobs: the fires of each batch travel with the request, simplified by less than half a pixel if they are too large. This works for almost any catalogue, so an asset is optional and Cloud Storage is not needed.

- `sev_fires_read()` accepts files, `sf` objects or GEE assets, with field mapping for any column names and date formats.
- `sev_fires_check()` requires an ignition date and reports missing, future or suspicious dates, invalid shapes, duplicates, overlaps and shapes crossing the 180° meridian. Approximate dates are allowed but flagged.
- Standard fields: `fire_id`, `fire_date`, `fire_year`, `area_ha`, `date_quality`. Area is calculated on the ellipsoid, so it is valid anywhere.
- **Transfer chosen by size:** with the request, as an asset without a bucket, or through Cloud Storage.
- `sev_asset_upload()` previews, validates, shows progress and verifies. It never overwrites or shares unless asked. It reuses the checks in `tasks/update_effis_asset_corrigido.R`.
- **Optional source helpers**, all giving the same standard fields: EFFIS (any covered country), MTBS (USA, in GEE to 2024) and GlobFire (global, in GEE only to the start of 2021). Others can be added without touching the core.

### M5. Single-fire monitoring (done)

Images are downloaded directly for fires of any size, in tiles when they are large, so the job engine is not needed here. The default ring starts at 100 m and is 500 m wide.

**Core output: rasters.** `sev_monitor_fire()` takes dated polygons, sensor, index, indicators, time step and end date, and returns one severity raster per period.

- It uses the M2 calculation in the fire's own area and projection. The baseline stays the last pre-fire year.
- Small fires download directly; large ones use the job engine. Rerunning adds only new periods.

**Optional extras, all off by default.** They never change the main rasters.

| Extra | How to ask for it | What it gives |
|---|---|---|
| Metrics table | `stats = TRUE` | One row per fire, period and indicator: mean, median, spread, percentiles, valid area (%) and, if the user sets class breaks, area per severity class. Also pre- and post-fire index values |
| Unburned control | `control = sev_control_ring(gap, width)` | The same rasters and metrics for a ring outside the perimeter |
| Control-adjusted severity | `adjust = TRUE` (needs a control) | Severity minus the median change in the control, as extra columns and separate, clearly named rasters |
| Plots | `sev_plot_monitor()` | Burned area and control over time |

How the control works:

- **Ring:** starts after a `gap`, which avoids mixed edge pixels and mapping errors, and extends outward by `width`. Distances are in metres, measured in a local projection.
- **Same method:** the ring is processed as another polygon with the same fire date, so the core calculation does not change.
- **Exclusions:** other known fires are removed when a fire catalogue is supplied; water and a user-supplied mask are optional.
- **Own control:** the user can supply a control polygon instead of a ring.
- **Warnings:** the result reports control size and valid pixels, and warns if the control is too small. A ring may differ from the fire in vegetation or terrain, so the guide explains when to trust it.

Metrics are calculated locally from the downloaded rasters, so they add no GEE cost. A control does add cost, because it covers more area; the estimate shows it before running.

- **Decided:** a gap of 100 m and a width of 500 m.
- **Release 0.2.0.** Released together with M6 as 0.3.0.

### M6. Shiny app (done)

`sev_app()`, a thin layer over the same functions: **Setup**, **Fires** (upload, world map, validation), **Plan** (options, monitoring extras and estimated cost), **Jobs** (status, errors, retry, resume, cancel), **Usage** (EECU spent, remaining, warnings) and **Products** (map, files, metadata). Jobs run in the background, so closing the browser does not stop them. **Release 0.3.0.**

**Test with only the app (23 December 2026).** A file with three fires in Australia was uploaded, planned and run. A project that does not exist was used to force a failure: the reason was shown and nothing was lost. After correcting it, the same job finished and its raster was on the map. One fire was also followed for 9 months with metrics and control.

### M7. More satellites and indices (done)

- One table describes each sensor (collection, bands, scale, mask, resolution, dates), so adding one no longer means editing five files. Users can register their own index.
- **HLS** first, then **VIIRS** as the MODIS successor. The catalogue lists no scale factors for either, so real pixel values are checked first.

**What was found (23 December 2026).**

- HLS and VIIRS values are already reflectance, so nothing is scaled. HLS and Landsat 8 agree within about 0.002 in four regions.
- The VIIRS bands `SWIR1` to `SWIR3` are at 1.24, 1.61 and 2.25 um. NBR needs the last one. `VNP09H1` has no such band, so `VNP13A1` and `VJ213A1` are used.
- VIIRS pixels rated 0 to 3 in `pixel_reliability` agree equally well with Landsat 8; those rated as shadow, snow or cloud do not.
- Single fires in Greece, Brazil, Canada and South Africa were followed for 24 months with HLS. Unmasked snow hid the fire in Canada, with no message, so the package now warns above 45 degrees of latitude.
- The catalogue of 135 fires cost 1.70 EECU-hours with HLS and 0.05 with VIIRS. The median RBR of each fire has a correlation of 0.98 between HLS and Sentinel-2, and 0.90 between HLS and Landsat 8.
- Landsat 8 and Sentinel-2 differ where there are few images: the correlation is 0.67 with one clear Landsat image and 0.99 with five or more.
- The code of the existing satellites was kept as it was. New ones are described only by data in `sev_sensor_data()`, so adding one means an entry there, a row in `sev_sensors()` and its cost.

### Review before 1.0.0 (done)

An independent review of the calculation and the job engine compared 12,960 cases of ignition date, window type, length and satellite in Earth Engine and in R, and found no difference: each fire keeps its own dates. It also found 15 problems around that rule, and a second round that checked the corrections found nine more. All were corrected in 0.5.0 (see `NEWS.md`), each with a test.

### M8. Documentation and 1.0.0 (done)

Complete help pages, guides with examples from different continents, README, website and a final CRAN-style check. Help pages are kept correct along the way; this is the full pass.

The guides are in `vignettes/`. Their code is shown but not run, except where no account is needed, so building them never uses quota. The figures come from four real fires: `dev/guide-fires.R` calculates them and `dev/guide-figures.R` draws them.

### Last check of the plan (done)

Before the release, the code was compared with every point of this plan. The job engine and the satellites had nothing missing. These points were missing or incomplete, and were corrected:

- `excludeDates` did nothing for some date formats.
- Repaired shapes and shapes at the 180 degree meridian were corrected, but not reported.
- The metadata did not have the region, the fire year, the rules for dates, the collections of images or the unburned area.
- The cost of following a fire was only shown when it started.
- A small unburned area was only reported with the table of metrics.
- `sev_setup()` did not check the bucket.
- Some checks of the section *Verification* had no record. They are below.

| Check | Result |
|---|---|
| Three indicators in one export, or RBR alone | Five fires of 2020, with Landsat 8 and with Sentinel-2, months 1 to 3. The same value in 26,270 of 26,272 pixels with Landsat 8, and in 58,567 of 58,572 with Sentinel-2. The others differ by 0.0028 or less |
| A followed fire, or the same fire in a catalogue | The same rasters as above. For months 3, 6, 9 and 12, a test shows that both send the same calculation to Earth Engine |
| Google Cloud Storage | Tested only with stand-ins, never with a real bucket |

## Testing

| Level | What | When | Cost |
|---|---|---|---|
| Offline | Settings, names, windows, CRS choice, fire years, 180° meridian, database, recovery, small rasters; GEE and storage replaced by stand-ins that can fail on purpose | Every push | 0 |
| Live, small | One small fire at a time from a fixed set: Mediterranean, southern hemisphere, tropical, boreal | On request | Target under 1 EECU-hour per run |
| Live, large | One large catalogue to test batches and cost | M2 and before releases, with your OK | About 15 to 40 EECU-hours |

I propose a cap of **150 EECU-hours per month** for development. CI does not use GEE by default.

## Risks

- **Very large catalogues:** batches should handle them without redesigning your core. If tests show the per-fire loop is still the limit, I bring you a separate proposal.
- **Method validity elsewhere:** default thresholds and the Landsat sensor adjustment were not validated for every region. Thresholds are adjustable. The Landsat adjustment is not, and the guide says so. Both appear in the metadata.
- **rgee and Python versions:** GEE calls go through a few functions, so rgee could be replaced.
- **Changes in Google quotas and services:** limits are settings, not fixed values.

## Verification

- **M1:** installs from GitHub on a clean library; tests and checks pass on Windows, macOS and Linux; a search of `R/` finds no fixed region, CRS or account.
- **M2:** each fire uses its own start date, whatever else is in its batch; the four regional test fires give sensible results in their own CRS; batched and unbatched results match; combined and separate exports match; an empty window gives no-data.
- **M3:** R is stopped at each stage and the job resumes without a second export; two sessions never take the same job.
- **M4:** three datasets with different column names and date formats load without code changes; bad files give clear messages.
- **M5:** one fire followed for 24 months or more; its first 12 months match the catalogue product. The main rasters are identical with and without the extras, and table values match statistics calculated separately from the rasters.
- **M6:** a job goes from upload to raster using only the app, including one forced failure and retry.
