# Changelog

## severus (development version)

Spectral indices and severity indicators, after an assessment of the 17
indices against the three indicators with fires of five satellites
(`dev/indicator-rules.md`):

- **`RBR` and `RDT` are only calculated with the burn ratios**: `NBR`,
  `NBR2`, `NBRSWIR` and `NBRP`. Both were designed for NBR. With other
  indices they changed sign (`RBR` of MIRBI), were unstable or only
  repeated `DELTA`. Every index is still calculated with `DELTA`. A task
  with another pair stops with one sentence that says what to use;
  `sev_config(anyIndicator = TRUE)` accepts every pair. The new
  [`sev_indicator_check()`](https://joaogoncalves.cc/severus/reference/sev_indicator_check.md)
  answers for any pair. In the app, indices that are not burn ratios get
  `DELTA`, and one line below the indicators says so.
- **`RDT` is no longer infinite** where the index before the fire is
  zero. The index before the fire has a smallest value in the division:
  0.07 for NBR, 0.05 for NBRP, 0.03 for NBR2 and 0.02 for NBRSWIR. Only
  pixels below it change. The metadata has the new formula.
- **BAI is multiplied by -1**, so burned areas are positive, as in every
  other index.
- **DBSI left the package**: it does not go the same way after fire
  everywhere. To keep using it:
  `sev_index("DBSI", "((SWIR1 - Green) / (SWIR1 + Green)) - ((NIR - Red) / (NIR + Red))")`.
- **Pixels with negative reflectance** in a band of the index (water,
  deep shadow) are left out in every index. NBR and NDVI already did it.
- **`DELTA` and `RBR` of NBR, and `DELTA` of NDVI, have exactly the same
  values as before.**
- The default `productVersion` is `v01`, not `v03`: the package does not
  continue the numbers of SeverusPT. Projects that are saved keep
  theirs. If yours relied on the default, set `productVersion = "v03"`
  (or the next number, since `RDT` and BAI changed).

In the app:

- **A login that is missing or has expired is renewed from the app.** A
  window explains what happened and has the button **Sign in to
  Google**, which opens the browser; the app connects by itself
  afterwards. Before, the message only said to close the app and use
  [`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md).
  Where R is on a server, the window gives the exact lines to run in R.
  Messages in R also say what to do, in order.

- When Google pauses Earth Engine for a project until its noncommercial
  use is confirmed again, the message says so in plain words, with the
  address to open and the steps, in R and in the app.

- The guide of the app has pictures of the Plan page, of the Jobs page
  while jobs run, and of the window to sign in, and a table with what to
  do when the connection fails. `dev/app-pictures.R` makes them from the
  demo of the app.

- **Use a file**, in the region of the Setup page, reads a file with any
  shapes, such as a country, a park or a study area, and sets the region
  to the box around them. The file is only read: it is not copied to the
  project, and its shapes are not used as fires.

- The fire that is selected on the map is easy to see. It gets a pin
  with its name and a dark and yellow line, on the map and on the
  images, and its name, date and area are in a yellow box above the map.
  The box and the line flash when another fire is selected. The Plan
  page has the same box for the fires to follow, and the Fires page for
  the file that was chosen.

## severus 1.1.0

The app now says what it is doing, step by step, and which part is done
at Google. The guides are on a website, and inside the package.
Calculations and products are the same as in 1.0.0.

While the app works:

- A box in the corner lists the steps, with the time of each one, how
  much is ready and, when it can be calculated, the time left. It stays
  until the map and the checks are ready, and then gives the result.
  **Use these fires** stopped the page for some seconds, or longer, and
  did not say why.
- The logo of Google Earth Engine marks everything that is done at
  Google: buttons, steps and datasets. A small computer marks what is
  done where R is running.
- A button that was pressed shows that it is working. A second click
  does not repeat the work.
- Errors say in which step the work stopped and what was done before it.
  They stay until they are closed.
- The bar at the top, for jobs, lists the parts of the work: fires,
  calculation, download, batches and metadata.

Projects:

- **Browse**, in the Setup page, starts with a list of your recent
  projects: when each one was open, its burned areas and its jobs. One
  click opens it. The list is only on this computer, and taking a
  project out of it does not change its folder.
- The window to choose folders and files shows the way to the folder, to
  go back with a click, marks the folders that have a project, finds a
  name in long lists, and goes to a path with the Enter key.
- It says what will happen before you choose: if a project will be
  opened, or if a new one can start there. It also warns when the Setup
  page has changes that are not saved.

More information:

- The bar at the top of the page shows if there is a connection to
  Google, and connects with a click.
- The Fires page shows how many fires each year has, in a small chart,
  and says before loading if a year has too many for the map.
- The checks of the fires say where the fires came from, and when. The
  use of the quota also has its time.
- The Setup page opens at once. It waited until Python was found.

Corrections:

- After opening another project in the app, Google was asked with the
  connection of the first one. The work could go to the quota of the
  wrong Google Cloud project. The app now connects again. Jobs were not
  affected: they run in another process.
- Asking twice for the list of assets no longer clears the asset that
  was chosen.

Guides that are easier to find and to read:

- The guides and the help of all functions are on a website,
  <https://joaogoncalves.cc/severus/>. The README and the help pages
  link to it, and no longer to the source files on GitHub.
- The README now installs the last released version, which has the
  guides inside: `browseVignettes("severus")` opens them without
  internet. Versions installed from the GitHub repository do not have
  them, because `pak` does not build them.
- *Get started* had too much in one page. It is now three guides: *Get
  started* in R, *Use the app*, and *Files, names and metadata*, which
  also explains the values and the file names.
- Figures of the time windows of a fire and of the years of each
  satellite. Each guide has its contents at the top, and links to the
  others.
- [`?severus`](https://joaogoncalves.cc/severus/reference/severus-package.md)
  lists all the guides.

## severus 1.0.0

First stable version. It also includes what `NEWS.md` lists under 0.5.0
and 0.4.0, which were not released: harmonized Landsat and Sentinel-2
images (HLS), VIIRS, your own spectral indices, and the corrections of a
review of the calculation and of the jobs.

Guides and help:

- Seven guides: set up Earth Engine, `rgee` and Google Drive, get
  started, how severity is calculated, choose the satellite and the
  index, large catalogues and the quota, follow a fire over time, and
  work on servers and in scripts.
- Examples in the help pages of the main functions. Those of jobs run
  without a Google account.
- All formats of ignition dates are listed in
  [`vignette("severus")`](https://joaogoncalves.cc/severus/articles/severus.md)
  and
  [`?sev_dataset`](https://joaogoncalves.cc/severus/reference/sev_dataset.md).

Login:

- The login of
  [`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md)
  no longer expires after 7 days, and there is no code to copy. On
  servers, where that login cannot work, it still uses the one with a
  code. `auth_mode` chooses another one.
- An expired login is replaced by
  [`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md).
  Scripts, jobs in the background and the app stop and say so. The app
  could freeze, waiting for a code in the console.
- `sev_connect(credentials = )` works for service accounts without the
  login of a person, and Google Drive is only asked for when it is used.
- [`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md)
  has its own message. The one of `rgee` showed an asset as if it were
  the account.
- [`sev_setup()`](https://joaogoncalves.cc/severus/reference/sev_setup.md)
  finds the Python installed by
  [`rgee::ee_install()`](https://r-spatial.github.io/rgee/reference/ee_install.html).
  It said that it was missing.

Products and jobs:

- The version of the products follows the rules of SeverusPT.
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md)
  now only accepts `v01` to `v99` in `productVersion`, and
  major.minor.patch in `productVersionFull`, with the same first number.
  [`sev_version_check()`](https://joaogoncalves.cc/severus/reference/sev_version_check.md)
  compares it with the products that the project has.
- [`sev_meta_update()`](https://joaogoncalves.cc/severus/reference/sev_meta_update.md)
  writes the project and contact details of the settings in the metadata
  of products that exist.
- The metadata has more of what was used: the collections of images, the
  region, the months of the fire year, how ignition dates were read, the
  rule for fires that overlap, whether snow was removed, and the
  unburned area of a followed fire. The files with dates and numbers of
  images also have it.
- `excludeDates` works with any date format, written as
  `"{year}-01-01"`. In files with other formats, and in assets with
  Earth Engine times, nothing was left out.
- [`sev_fires_check()`](https://joaogoncalves.cc/severus/reference/sev_fires_check.md)
  reports shapes that were repaired and shapes that cross the 180 degree
  meridian. The quality of the dates is also read from Earth Engine
  assets.
- [`sev_monitor_plan()`](https://joaogoncalves.cc/severus/reference/sev_monitor_plan.md)
  shows the periods and the expected cost of following a fire. A small
  unburned area is now reported also without `stats = TRUE`.
- [`sev_project()`](https://joaogoncalves.cc/severus/reference/sev_project.md)
  accepts coordinate systems without an EPSG code, and
  [`sev_gee_process_task()`](https://joaogoncalves.cc/severus/reference/sev_gee_process_task.md)
  shows the warnings of
  [`sev_task_check()`](https://joaogoncalves.cc/severus/reference/sev_task_check.md).
- [`sev_setup()`](https://joaogoncalves.cc/severus/reference/sev_setup.md)
  checks the bucket and not Google Drive when `storage = "gcs"`.
- The number of batches can be chosen with `sev_config(batches = )`:
  automatic, one, or any number. The products are the same. In a test,
  one batch used 3 to 14 times as much quota as several, and was not
  clearly faster or slower: see
  [`vignette("catalogues")`](https://joaogoncalves.cc/severus/articles/catalogues.md).
- `sev_job_plan(count = TRUE)` gives no number of fires and no cost to
  jobs that cannot be calculated. They had the values of the first job,
  and the total cost was too high.
- [`sev_fires_get()`](https://joaogoncalves.cc/severus/reference/sev_fires_get.md),
  the map and the count of fires leave out broken polygons that cover
  the whole world, as jobs already did. Three in GlobFire 2020 hid the
  map and gave an infinite area.

App,
[`sev_app()`](https://joaogoncalves.cc/severus/reference/sev_app.md):

- A line at the top says what the next step is, and all fields have
  help.
- **Setup:** a window chooses the project folder. `sev_app("my-folder")`
  opens a project, to see its jobs again after closing the app. The
  region can be drawn on a map, and the page says which coordinate
  system it gets. The Google logins saved on this computer are in a
  list. The version of the products, and the project and contact details
  for the metadata, can be written here.
- **Fires:** the burned areas come from a file, a list of your Earth
  Engine assets or a public dataset. The fields with the date, the name
  and the area of each fire are found, and the page shows how the dates
  are read. Files without dates can be used, with a calendar to choose
  the day of each fire. KML files, and shapefiles without a zip, can be
  used. **Plan these fires** takes the dataset, the year and the
  smallest size to the plan.
- The app warns when many fires are on 1 January, which can mean that
  the day is not known, and can leave them out. If a dataset has the
  start and the end of each fire, it suggests the start.
- **Plan:** only years with fires are listed, with the number of fires.
  The plan is updated while you choose. Time windows go up to 10 years
  after the fire, with their real dates, and the plan says how many jobs
  must wait for their windows to end.
- **Jobs:** a window says that the work started, a bar on every page
  shows the step and how much is ready, and a window says when it ended
  and what can be closed. The table has pages, a search, and buttons to
  select all jobs or none. **Remove all finished** takes the jobs that
  are done out of the list, after a question.
- **Follow a fire** shows the expected cost, and can leave other fires
  and water out of the unburned ring.
- **Products:** the file metadata is below the map, in groups. Products
  of jobs that were removed from the list stay here. A click on a fire
  in the map is enough to follow it.
- Saving never replaces the settings of another project, and there is a
  warning about changes that are not saved.
- Corrected: dates such as `2024/08/31`, and dates with a time in other
  formats, were shown as correct but failed in Earth Engine assets.
- Corrected: the raster disappeared when the background of the map
  changed to **Images**.

João Gonçalves is the only author of the package, and also wrote all the
code of SeverusPT, the earlier version.

## severus 0.5.0

Corrections from an independent review of the calculation and of the job
engine. The review also confirmed that each fire is calculated from its
own ignition date, whatever other fires are in the same batch, year or
job.

Results:

- The post-fire window cannot start before the fire: `postFireRef`
  smaller than `preFireRef` is refused.
- MODIS and VIIRS composites join 8 or 16 days. Those of the pre-fire
  window now end before the ignition date: when needed, the window moves
  back by up to 15 days and keeps its length. This affects windows that
  end 12 or 24 months after the fire, and `preFireType = "fixed"`.
- `region` follows the parallels for fires of a file, as it already did
  for assets. Fires near the north and south limits of a wide region
  could be lost.
- Files with longitudes from 0 to 360 are read correctly.
- Dates with time in files keep the day that is written, in any time
  zone. East of UTC, the day before could be used.
- `modisProduct` is ignored for other satellites, which could get
  repeated tasks.
- `excludeDates = "{year}-01-01"` works for fire years that start in
  another month.
- `maskSnow` also works with `s2CloudMask = "qa60"`.
- Very large values, possible with BAI, no longer become no-data.
- [`sev_monitor_fire()`](https://joaogoncalves.cc/severus/reference/sev_monitor_fire.md)
  does not reuse files of another MODIS product or processing level.

Jobs:

- A job that starts again from the list of fires never uses its older
  exports.
- Jobs whose products would have the same file name keep separate files,
  also after one of them is removed.
- Products stay provisional if they were calculated before the time
  windows ended.
- An export that ended just before it was cancelled is kept, one that
  could not be cancelled is used, and one with no answer from Google is
  not sent as a new one, so nothing is paid twice.
- The end of the time windows is decided in UTC, like the dates of the
  images.
- Exports of jobs that were not selected in
  [`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md)
  no longer block the others.
- An export with missing files is not accepted.
- [`sev_job_fires()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md)
  has the identifier of each fire in the dataset (`fireID`).

## severus 0.4.0

- Harmonized Landsat Sentinel-2 can be used: `HLS`, or its parts
  `HLSL30` and `HLSS30`. It joins Landsat 8 and 9 and Sentinel-2, with
  an image every few days at 30 m.
- VIIRS can be used: `VIIRS`, or its satellites `VNP13A1` (S-NPP) and
  `VJ213A1` (NOAA-21). It continues the MODIS series at 500 m, because
  Terra stopped in December 2026.
- [`sev_index()`](https://joaogoncalves.cc/severus/reference/sev_index.md)
  adds your own spectral index, as a formula.
- [`sev_sensors()`](https://joaogoncalves.cc/severus/reference/sev_sensors.md)
  lists the bands of each satellite, and
  [`sev_task_check()`](https://joaogoncalves.cc/severus/reference/sev_task_check.md)
  uses them to say which bands an index lacks.
- Dates of an Earth Engine asset that are not written as `YYYY-MM-DD`,
  and have no `dateFormat`, now stop with a message before anything is
  sent.
- Tasselled cap in merged Landsat (`LTH`) uses the coefficients of OLI
  for all images, because TM and ETM+ reflectance is adjusted to OLI
  before.
- Index formulas in the metadata are now the same as the calculated
  ones. The minus sign of NBRSWIR, MIRBI and NBRP was not written.
- Jobs and
  [`sev_monitor_fire()`](https://joaogoncalves.cc/severus/reference/sev_monitor_fire.md)
  warn when fires are at more than 45 degrees of latitude and snow is
  not masked. In a fire in Canada, snow lowered the RBR of months 10 to
  12 from 0.35 to 0.01.
- [`sev_plot_monitor()`](https://joaogoncalves.cc/severus/reference/sev_plot_monitor.md)
  uses colours that people with colour blindness can tell apart.

## severus 0.3.0

First release. It includes everything listed under 0.2.0 and 0.1.0,
which were not released.

- [`sev_app()`](https://joaogoncalves.cc/severus/reference/sev_app.md)
  opens an app in the browser to choose the settings, read and check
  fires, plan and run jobs, follow fires, see the quota used, and see
  the products on a map.
- [`sev_job_run_background()`](https://joaogoncalves.cc/severus/reference/sev_job_run_background.md)
  runs the jobs in another R process, which goes on after the session is
  closed.
  [`sev_job_running()`](https://joaogoncalves.cc/severus/reference/sev_job_run_background.md)
  and
  [`sev_job_stop()`](https://joaogoncalves.cc/severus/reference/sev_job_run_background.md)
  control it.
- [`sev_fires_read()`](https://joaogoncalves.cc/severus/reference/sev_fires_read.md)
  stops when no date can be read, and suggests a `dateFormat` when only
  one is possible. Dates need years with four digits, so they are never
  guessed.
- [`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md)
  says why Google refused the connection.

## severus 0.2.0

- [`sev_monitor_fire()`](https://joaogoncalves.cc/severus/reference/sev_monitor_fire.md)
  follows fires over time, with a severity raster for each period after
  the ignition date. Images come directly, without exports.
- Optional extras, which do not change these rasters: a table of
  metrics, an unburned control
  ([`sev_control_ring()`](https://joaogoncalves.cc/severus/reference/sev_control_ring.md)
  or your own polygon), rasters with the change of the control
  subtracted, and a plot
  ([`sev_plot_monitor()`](https://joaogoncalves.cc/severus/reference/sev_plot_monitor.md)).
- `sev_gee_severity(extra = c("PRE", "POST"))` also gives the index
  before and after the fire.

## severus 0.1.0

First version as an R package, from the SeverusPT code.

- All functions now start with `sev_`. The old names are listed in
  `dev/function-names.md`.
- [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md)
  and
  [`sev_dataset()`](https://joaogoncalves.cc/severus/reference/sev_dataset.md)
  replace the global variables. Region, coordinate system, datasets,
  account, naming and project details are settings of the user.
- [`sev_setup()`](https://joaogoncalves.cc/severus/reference/sev_setup.md)
  checks Python, the Earth Engine login and the settings.
- Any burned area dataset can be used, with any field names.
- Products have one coordinate system, set by the user or chosen from
  the region with
  [`sev_crs_choose()`](https://joaogoncalves.cc/severus/reference/sev_crs_choose.md).
  [`sev_project()`](https://joaogoncalves.cc/severus/reference/sev_project.md)
  projects to any other.
- [`sev_fire_year()`](https://joaogoncalves.cc/severus/reference/sev_fire_year.md)
  groups fires in years that start in any month.
- [`sev_meta_build()`](https://joaogoncalves.cc/severus/reference/sev_meta_build.md)
  and
  [`sev_meta_write()`](https://joaogoncalves.cc/severus/reference/sev_meta_write.md)
  create the product metadata, with times in UTC.
- [`sev_task_generate()`](https://joaogoncalves.cc/severus/reference/sev_task_generate.md)
  accepts values held in variables.
- [`sev_task_get()`](https://joaogoncalves.cc/severus/reference/sev_task_get.md)
  finds tasks by any identifier, and stops if there is not exactly one.

### Calculation (product version v03)

- [`sev_gee_severity()`](https://joaogoncalves.cc/severus/reference/sev_gee_severity.md)
  describes the calculation. As before, each fire uses its own ignition
  date, so all fires have the same post-fire period.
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
- [`sev_task_check()`](https://joaogoncalves.cc/severus/reference/sev_task_check.md)
  finds tasks without images or bands and time windows that are still
  open.
- Fires can be split into batches by location with
  [`sev_fires_batch()`](https://joaogoncalves.cc/severus/reference/sev_fires_batch.md)
  and joined with
  [`sev_merge_batches()`](https://joaogoncalves.cc/severus/reference/sev_merge_batches.md).
- Equal-area projections can be exported.
- Dates can be text in any format or Earth Engine times. Year and area
  fields are optional.

### Jobs

- [`sev_job_add()`](https://joaogoncalves.cc/severus/reference/sev_job_add.md)
  and
  [`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md)
  make whole catalogues: they list the fires, export them in batches,
  download and join the files, and write the metadata.
- A run can be stopped at any time, also by a crash. The next run
  continues, and exports that were already sent are found and not
  repeated.
- [`sev_job_plan()`](https://joaogoncalves.cc/severus/reference/sev_job_plan.md)
  shows the number of fires and the expected cost before running.
- [`sev_job_list()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md),
  [`sev_job_batches()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md),
  [`sev_job_fires()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md),
  [`sev_job_products()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md)
  and
  [`sev_job_log()`](https://joaogoncalves.cc/severus/reference/sev_job_list.md)
  show the state.
  [`sev_job_edit()`](https://joaogoncalves.cc/severus/reference/sev_job_edit.md),
  [`sev_job_retry()`](https://joaogoncalves.cc/severus/reference/sev_job_retry.md),
  [`sev_job_cancel()`](https://joaogoncalves.cc/severus/reference/sev_job_cancel.md)
  and
  [`sev_job_remove()`](https://joaogoncalves.cc/severus/reference/sev_job_edit.md)
  change it.
  [`sev_job_export()`](https://joaogoncalves.cc/severus/reference/sev_job_export.md)
  and
  [`sev_job_import()`](https://joaogoncalves.cc/severus/reference/sev_job_export.md)
  use CSV files.
- Jobs wait until the time windows of all fires have ended. Provisional
  products are possible and are marked in the metadata.
- [`sev_eecu_usage()`](https://joaogoncalves.cc/severus/reference/sev_eecu_usage.md)
  gets the processing quota used this month and
  [`sev_eecu_estimate()`](https://joaogoncalves.cc/severus/reference/sev_eecu_estimate.md)
  the expected cost. Runs warn at 50, 80 and 100% of the quota and stop
  at the limit you set.
- Files can go through Google Drive or Google Cloud Storage. Large
  exports that Earth Engine splits are joined.
- Broken polygons are skipped and reported.
- The CSV task table with states was replaced by a database in the
  project folder.

### Burned areas

- A dataset can be a file: `sev_dataset(file = "fires.gpkg")`. Fires are
  sent with each request, so no asset or bucket is needed.
- [`sev_fires_read()`](https://joaogoncalves.cc/severus/reference/sev_fires_read.md)
  reads any vector file or `sf` object, with any field names and date
  format, repairs the shapes and calculates the area.
- [`sev_fires_check()`](https://joaogoncalves.cc/severus/reference/sev_fires_check.md)
  reports missing, future and suspicious dates, repeated fires and
  overlaps, before any quota is used.
- [`sev_fires_get()`](https://joaogoncalves.cc/severus/reference/sev_fires_get.md)
  brings the fires of a year from an asset or a file.
- [`sev_dataset_public()`](https://joaogoncalves.cc/severus/reference/sev_dataset_public.md)
  describes GlobFire, MTBS and EFFIS.
- [`sev_asset_upload()`](https://joaogoncalves.cc/severus/reference/sev_asset_upload.md)
  saves fires as an Earth Engine asset, without a bucket.
