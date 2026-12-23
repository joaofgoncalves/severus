# severus 1.0.0

* Seven guides: set up Earth Engine, `rgee` and Google Drive, get started, how severity is
  calculated, choose the satellite and the index, large catalogues and the quota, follow a
  fire over time, and work on servers and in scripts.
* The login of `sev_connect()` no longer expires after 7 days, and there is no code to copy. On
  servers, where that login cannot work, it still uses the one with a code. `auth_mode` chooses
  another one.
* An expired login is replaced by `sev_connect()`. Scripts, jobs in the background and the app
  stop and say so. The app could freeze, waiting for a code in the console.
* `sev_connect(credentials = )` works for service accounts without the login of a person, and
  Google Drive is only asked for when it is used.
* Examples in the help pages of the main functions. Those of jobs run without a Google account.
* `sev_app()` shows what happens after **Run**: a window when the work starts, a bar on every
  page with the step and how much is ready, and a window when it ends. It says what can be
  closed. The same bar follows one fire, also after the page is loaded again.
* `sev_app("my-folder")` opens a project, to see its jobs again after closing the app. The app says
  so when the work starts, and has a link to the exports in Earth Engine.
* The page **Products** of `sev_app()` shows the file metadata below the map, in groups, instead of
  one long column.
* The app uses the names of the shapes of a KML file to identify the fires, also where GDAL adds
  its own numbers.
* The only author of the package is João Gonçalves, who also wrote all the code of SeverusPT, the
  earlier version.
* The project and contact details of the metadata (`ProjectName`, `ProjectWebsite`, `ContactEntity`,
  `ContactAddress` and `ContactEmail`) can be written in `sev_app()`. `sev_meta_update()`, or a button
  in the app, writes them in products that exist. `vignette("severus")` shows all ways to set them.
* The version of the products can be chosen in `sev_app()`. `sev_config()` now only accepts `v01` to
  `v99` in `productVersion`, and major.minor.patch in `productVersionFull`, with the same first
  number. `sev_version_check()` compares the version with the products that the project has.
* Corrected: `sev_app()` could save two datasets with the same code, and the project did not open
  again. It asks for another code now, and corrects projects that were saved like this.
* The Jobs page of `sev_app()` works with hundreds of jobs: the table has pages, with 10, 20, 50,
  100 or all rows, a search, and buttons to select all jobs or none. **Remove all finished** takes
  the jobs that are done out of the list, after a question. The buttons that remove are red.
* Products of jobs that were removed from the list stay in the Products page of `sev_app()`.
* The Fires page of `sev_app()` separates choosing the fires from looking at them on the map.
  **Plan these fires** takes the dataset, the year and the smallest size to the plan.
* The number of batches can be chosen, with `sev_config(batches = )` or in the Plan page of
  `sev_app()`: automatic, one, or any number. The products are the same. In a test, one batch
  used 3 to 14 times as much quota as several, and was not clearly faster or slower: see
  `vignette("catalogues")`.
* Time windows up to 10 years after the fire in `sev_app()`, with their real dates. The plan
  says how many jobs must wait for their windows to end.
* All formats of ignition dates are listed in `vignette("severus")` and `?sev_dataset`.
* When a dataset has the start and the end of each fire, `sev_app()` suggests the start, and says
  which other fields have dates.
* `sev_fires_get()`, the map and the count of fires leave out broken polygons that cover the
  whole world, as jobs already did. Three in GlobFire 2020 hid the map and gave an infinite area.
* `sev_app()` warns when many fires are on 1 January, which can mean that the day is not known,
  and can leave them out.
* Corrected: dates such as `2024/08/31`, and dates with a time in other formats, were shown as
  correct in `sev_app()` but failed in Earth Engine assets.
* Corrected: in the Products page of `sev_app()`, the raster disappeared when the background
  changed to **Images**. The background is also kept when another fire or product is chosen.
* `sev_app()` is easier to use:
    * A line at the top says what the next step is, and all fields have help.
    * The region can be drawn on a map, and the page says which coordinate system it gets.
    * Earth Engine assets are chosen from a list. The fields with the date, the name and the area
      of each fire are found, and the page shows how the dates are read.
    * Files without dates can be used: the ignition date of each fire is chosen in a calendar.
    * Only years with fires are listed, with the number of fires.
    * The plan is updated while you choose, and the time windows of an example fire are drawn.
    * A click on a fire in the map is enough to follow it.
    * KML files can be used.
    * Datasets are saved with the project when they are added, and there is a warning about
      changes that are not saved.
* `sev_app()` has a window to choose the project folder and the file with the fires. Shapefiles
  do not need to be zipped, and a folder that already has a project is opened with its settings.
* Saving in `sev_app()` never replaces the settings of another project.
* `sev_app()` lists the Google logins saved on this computer, with their e-mail. A name that is
  not saved is reported, and no longer starts a new login.
* `sev_job_plan(count = TRUE)` gives no number of fires and no cost to jobs that cannot be
  calculated. They had the values of the first job, and the total cost was too high.
* `sev_setup()` finds the Python installed by `rgee::ee_install()`. It said that it was missing.
* `sev_connect()` has its own message. The one of `rgee` showed an asset as if it were the account.

# severus 0.5.0

Corrections from an independent review of the calculation and of the job engine. The review
also confirmed that each fire is calculated from its own ignition date, whatever other fires
are in the same batch, year or job.

Results:

* The post-fire window cannot start before the fire: `postFireRef` smaller than `preFireRef`
  is refused.
* MODIS and VIIRS composites join 8 or 16 days. Those of the pre-fire window now end before
  the ignition date: when needed, the window moves back by up to 15 days and keeps its length.
  This affects windows that end 12 or 24 months after the fire, and `preFireType = "fixed"`.
* `region` follows the parallels for fires of a file, as it already did for assets. Fires near
  the north and south limits of a wide region could be lost.
* Files with longitudes from 0 to 360 are read correctly.
* Dates with time in files keep the day that is written, in any time zone. East of UTC, the day
  before could be used.
* `modisProduct` is ignored for other satellites, which could get repeated tasks.
* `excludeDates = "{year}-01-01"` works for fire years that start in another month.
* `maskSnow` also works with `s2CloudMask = "qa60"`.
* Very large values, possible with BAI, no longer become no-data.
* `sev_monitor_fire()` does not reuse files of another MODIS product or processing level.

Jobs:

* A job that starts again from the list of fires never uses its older exports.
* Jobs whose products would have the same file name keep separate files, also after one of them
  is removed.
* Products stay provisional if they were calculated before the time windows ended.
* An export that ended just before it was cancelled is kept, one that could not be cancelled is
  used, and one with no answer from Google is not sent as a new one, so nothing is paid twice.
* The end of the time windows is decided in UTC, like the dates of the images.
* Exports of jobs that were not selected in `sev_job_run()` no longer block the others.
* An export with missing files is not accepted.
* `sev_job_fires()` has the identifier of each fire in the dataset (`fireID`).

# severus 0.4.0

* Harmonized Landsat Sentinel-2 can be used: `HLS`, or its parts `HLSL30` and `HLSS30`.
  It joins Landsat 8 and 9 and Sentinel-2, with an image every few days at 30 m.
* VIIRS can be used: `VIIRS`, or its satellites `VNP13A1` (S-NPP) and `VJ213A1` (NOAA-21).
  It continues the MODIS series at 500 m, because Terra stopped in December 2026.
* `sev_index()` adds your own spectral index, as a formula.
* `sev_sensors()` lists the bands of each satellite, and `sev_task_check()` uses them to say
  which bands an index lacks.
* Dates of an Earth Engine asset that are not written as `YYYY-MM-DD`, and have no
  `dateFormat`, now stop with a message before anything is sent.
* Tasselled cap in merged Landsat (`LTH`) uses the coefficients of OLI for all images,
  because TM and ETM+ reflectance is adjusted to OLI before.
* Index formulas in the metadata are now the same as the calculated ones. The minus sign of
  NBRSWIR, MIRBI and NBRP was not written.
* Jobs and `sev_monitor_fire()` warn when fires are at more than 45 degrees of latitude and
  snow is not masked. In a fire in Canada, snow lowered the RBR of months 10 to 12 from 0.35
  to 0.01.
* `sev_plot_monitor()` uses colours that people with colour blindness can tell apart.

# severus 0.3.0

First release. It includes everything listed under 0.2.0 and 0.1.0, which were not released.

* `sev_app()` opens an app in the browser to choose the settings, read and check fires, plan
  and run jobs, follow fires, see the quota used, and see the products on a map.
* `sev_job_run_background()` runs the jobs in another R process, which goes on after the
  session is closed. `sev_job_running()` and `sev_job_stop()` control it.
* `sev_fires_read()` stops when no date can be read, and suggests a `dateFormat` when only one
  is possible. Dates need years with four digits, so they are never guessed.
* `sev_connect()` says why Google refused the connection.

# severus 0.2.0

* `sev_monitor_fire()` follows fires over time, with a severity raster for each period
  after the ignition date. Images come directly, without exports.
* Optional extras, which do not change these rasters: a table of metrics, an unburned
  control (`sev_control_ring()` or your own polygon), rasters with the change of the
  control subtracted, and a plot (`sev_plot_monitor()`).
* `sev_gee_severity(extra = c("PRE", "POST"))` also gives the index before and after the fire.

# severus 0.1.0

First version as an R package, from the SeverusPT code.

* All functions now start with `sev_`. The old names are listed in `dev/function-names.md`.
* `sev_config()` and `sev_dataset()` replace the global variables. Region, coordinate
  system, datasets, account, naming and project details are settings of the user.
* `sev_setup()` checks Python, the Earth Engine login and the settings.
* Any burned area dataset can be used, with any field names.
* Products have one coordinate system, set by the user or chosen from the region with
  `sev_crs_choose()`. `sev_project()` projects to any other.
* `sev_fire_year()` groups fires in years that start in any month.
* `sev_meta_build()` and `sev_meta_write()` create the product metadata, with times in UTC.
* `sev_task_generate()` accepts values held in variables.
* `sev_task_get()` finds tasks by any identifier, and stops if there is not exactly one.

## Calculation (product version v03)

* `sev_gee_severity()` describes the calculation. As before, each fire uses its own
  ignition date, so all fires have the same post-fire period.
* Several indicators are calculated in one export, with the ignition date and the number of
  clear observations before and after the fire.
* Pixels without clear images before or after the fire have no data. In merged Landsat
  (`LTH`) products they had wrong values. Zero is now a valid value.
* Clouds in Sentinel-2 are masked with Cloud Score+. The QA60 band misses most clouds from
  January 2022 to February 2024.
* Pixels next to clouds are masked in Landsat images. Snow can also be masked.
* Only the gaps of Landsat 7 images are filled. Before, the whole image was smoothed.
* Landsat 9 can be used, and is part of `LTH`.
* A fixed pre-fire window has its length in months. It was in days.
* Where fires overlap, the most recent one is kept. They were added. This includes the pixels
  on the line between two fires that touch each other.
* `sev_task_check()` finds tasks without images or bands and time windows that are still open.
* Fires can be split into batches by location with `sev_fires_batch()` and joined with
  `sev_merge_batches()`.
* Equal-area projections can be exported.
* Dates can be text in any format or Earth Engine times. Year and area fields are optional.

## Jobs

* `sev_job_add()` and `sev_job_run()` make whole catalogues: they list the fires, export them
  in batches, download and join the files, and write the metadata.
* A run can be stopped at any time, also by a crash. The next run continues, and exports that
  were already sent are found and not repeated.
* `sev_job_plan()` shows the number of fires and the expected cost before running.
* `sev_job_list()`, `sev_job_batches()`, `sev_job_fires()`, `sev_job_products()` and
  `sev_job_log()` show the state. `sev_job_edit()`, `sev_job_retry()`, `sev_job_cancel()` and
  `sev_job_remove()` change it. `sev_job_export()` and `sev_job_import()` use CSV files.
* Jobs wait until the time windows of all fires have ended. Provisional products are possible
  and are marked in the metadata.
* `sev_eecu_usage()` gets the processing quota used this month and `sev_eecu_estimate()` the
  expected cost. Runs warn at 50, 80 and 100% of the quota and stop at the limit you set.
* Files can go through Google Drive or Google Cloud Storage. Large exports that Earth Engine
  splits are joined.
* Broken polygons are skipped and reported.
* The CSV task table with states was replaced by a database in the project folder.

## Burned areas

* A dataset can be a file: `sev_dataset(file = "fires.gpkg")`. Fires are sent with each
  request, so no asset or bucket is needed.
* `sev_fires_read()` reads any vector file or `sf` object, with any field names and date
  format, repairs the shapes and calculates the area.
* `sev_fires_check()` reports missing, future and suspicious dates, repeated fires and
  overlaps, before any quota is used.
* `sev_fires_get()` brings the fires of a year from an asset or a file.
* `sev_dataset_public()` describes GlobFire, MTBS and EFFIS.
* `sev_asset_upload()` saves fires as an Earth Engine asset, without a bucket.
