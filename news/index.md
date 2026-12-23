# Changelog

## severus 0.3.0

First release. It includes everything listed under 0.2.0 and 0.1.0,
which were not released.

- [`sev_app()`](../reference/sev_app.md) opens an app in the browser to
  choose the settings, read and check fires, plan and run jobs, follow
  fires, see the quota used, and see the products on a map.
- [`sev_job_run_background()`](../reference/sev_job_run_background.md)
  runs the jobs in another R process, which goes on after the session is
  closed. [`sev_job_running()`](../reference/sev_job_run_background.md)
  and [`sev_job_stop()`](../reference/sev_job_run_background.md) control
  it.
- [`sev_fires_read()`](../reference/sev_fires_read.md) stops when no
  date can be read, and suggests a `dateFormat` when only one is
  possible. Dates need years with four digits, so they are never
  guessed.
- [`sev_connect()`](../reference/sev_connect.md) says why Google refused
  the connection.

## severus 0.2.0

- [`sev_monitor_fire()`](../reference/sev_monitor_fire.md) follows fires
  over time, with a severity raster for each period after the ignition
  date. Images come directly, without exports.
- Optional extras, which do not change these rasters: a table of
  metrics, an unburned control
  ([`sev_control_ring()`](../reference/sev_control_ring.md) or your own
  polygon), rasters with the change of the control subtracted, and a
  plot ([`sev_plot_monitor()`](../reference/sev_plot_monitor.md)).
- `sev_gee_severity(extra = c("PRE", "POST"))` also gives the index
  before and after the fire.

## severus 0.1.0

First version as an R package, from the SeverusPT code.

- All functions now start with `sev_`. The old names are listed in
  `dev/function-names.md`.
- [`sev_config()`](../reference/sev_config.md) and
  [`sev_dataset()`](../reference/sev_dataset.md) replace the global
  variables. Region, coordinate system, datasets, account, naming and
  project details are settings of the user.
- [`sev_setup()`](../reference/sev_setup.md) checks Python, the Earth
  Engine login and the settings.
- Any burned area dataset can be used, with any field names.
- Products have one coordinate system, set by the user or chosen from
  the region with [`sev_crs_choose()`](../reference/sev_crs_choose.md).
  [`sev_project()`](../reference/sev_project.md) projects to any other.
- [`sev_fire_year()`](../reference/sev_fire_year.md) groups fires in
  years that start in any month.
- [`sev_meta_build()`](../reference/sev_meta_build.md) and
  [`sev_meta_write()`](../reference/sev_meta_write.md) create the
  product metadata, with times in UTC.
- [`sev_task_generate()`](../reference/sev_task_generate.md) accepts
  values held in variables.
- [`sev_task_get()`](../reference/sev_task_get.md) finds tasks by any
  identifier, and stops if there is not exactly one.

### Calculation (product version v03)

- [`sev_gee_severity()`](../reference/sev_gee_severity.md) describes the
  calculation. As before, each fire uses its own ignition date, so all
  fires have the same post-fire period.
- Several indicators are calculated in one export, with the ignition
  date and the number of clear observations before and after the fire.
- Pixels without clear images before or after the fire have no data. In
  merged Landsat (`LTH`) products they had wrong values. Zero is now a
  valid value.
- Clouds in Sentinel-2 are masked with Cloud Score+. The QA60 band
  misses most clouds from January 2022 to February 2024.
- Pixels next to clouds are masked in Landsat images. Snow can also be
  masked.
- Only the gaps of Landsat 7 images are filled. Before, the whole image
  was smoothed.
- Landsat 9 can be used, and is part of `LTH`.
- A fixed pre-fire window has its length in months. It was in days.
- Where fires overlap, the most recent one is kept. They were added.
  This includes the pixels on the line between two fires that touch each
  other.
- [`sev_task_check()`](../reference/sev_task_check.md) finds tasks
  without images or bands and time windows that are still open.
- Fires can be split into batches by location with
  [`sev_fires_batch()`](../reference/sev_fires_batch.md) and joined with
  [`sev_merge_batches()`](../reference/sev_merge_batches.md).
- Equal-area projections can be exported.
- Dates can be text in any format or Earth Engine times. Year and area
  fields are optional.

### Jobs

- [`sev_job_add()`](../reference/sev_job_add.md) and
  [`sev_job_run()`](../reference/sev_job_run.md) make whole catalogues:
  they list the fires, export them in batches, download and join the
  files, and write the metadata.
- A run can be stopped at any time, also by a crash. The next run
  continues, and exports that were already sent are found and not
  repeated.
- [`sev_job_plan()`](../reference/sev_job_plan.md) shows the number of
  fires and the expected cost before running.
- [`sev_job_list()`](../reference/sev_job_list.md),
  [`sev_job_batches()`](../reference/sev_job_list.md),
  [`sev_job_fires()`](../reference/sev_job_list.md),
  [`sev_job_products()`](../reference/sev_job_list.md) and
  [`sev_job_log()`](../reference/sev_job_list.md) show the state.
  [`sev_job_edit()`](../reference/sev_job_edit.md),
  [`sev_job_retry()`](../reference/sev_job_retry.md),
  [`sev_job_cancel()`](../reference/sev_job_cancel.md) and
  [`sev_job_remove()`](../reference/sev_job_edit.md) change it.
  [`sev_job_export()`](../reference/sev_job_export.md) and
  [`sev_job_import()`](../reference/sev_job_export.md) use CSV files.
- Jobs wait until the time windows of all fires have ended. Provisional
  products are possible and are marked in the metadata.
- [`sev_eecu_usage()`](../reference/sev_eecu_usage.md) gets the
  processing quota used this month and
  [`sev_eecu_estimate()`](../reference/sev_eecu_estimate.md) the
  expected cost. Runs warn at 50, 80 and 100% of the quota and stop at
  the limit you set.
- Files can go through Google Drive or Google Cloud Storage. Large
  exports that Earth Engine splits are joined.
- Broken polygons are skipped and reported.
- The CSV task table with states was replaced by a database in the
  project folder.

### Burned areas

- A dataset can be a file: `sev_dataset(file = "fires.gpkg")`. Fires are
  sent with each request, so no asset or bucket is needed.
- [`sev_fires_read()`](../reference/sev_fires_read.md) reads any vector
  file or `sf` object, with any field names and date format, repairs the
  shapes and calculates the area.
- [`sev_fires_check()`](../reference/sev_fires_check.md) reports
  missing, future and suspicious dates, repeated fires and overlaps,
  before any quota is used.
- [`sev_fires_get()`](../reference/sev_fires_get.md) brings the fires of
  a year from an asset or a file.
- [`sev_dataset_public()`](../reference/sev_dataset_public.md) describes
  GlobFire, MTBS and EFFIS.
- [`sev_asset_upload()`](../reference/sev_asset_upload.md) saves fires
  as an Earth Engine asset, without a bucket.
