# Project settings

Creates the settings used by the package: Google Earth Engine project,
region, coordinate system, burned area datasets, file naming and project
details. The package has no built-in region, account or dataset.

## Usage

``` r
sev_config(
  projectCode = "SEV",
  productVersion = "v01",
  productVersionFull = NULL,
  datasets = list(),
  indices = list(),
  crs = "auto",
  region = NULL,
  fireYearStart = 1,
  s2CloudMask = "csplus",
  s2ClearScore = 0.6,
  maskDilated = TRUE,
  maskSnow = FALSE,
  anyIndicator = FALSE,
  fireLoop = "iterate",
  batches = "auto",
  batchFires = 50,
  batchWidth = 150000,
  extraLayers = NULL,
  projectDir = ".",
  geeProject = NULL,
  geeUser = NULL,
  storage = "drive",
  driveFolder = "severus",
  bucket = NULL,
  eecuQuota = NULL,
  projectName = NULL,
  projectWebsite = NULL,
  contactEntity = NULL,
  contactAddress = NULL,
  contactEmail = NULL
)
```

## Arguments

- projectCode:

  Short code at the start of every product file name.

- productVersion:

  Version of the products, at the end of every file name: `"v01"` to
  `"v99"`. A number, such as `4`, is also accepted. See
  [`sev_version_check()`](https://joaogoncalves.cc/severus/reference/sev_version_check.md)
  for the rules.

- productVersionFull:

  Full version number for the metadata, as major.minor.patch, for
  example `"v3.1.0"`. By default, the major version followed by zeros.

- datasets:

  One
  [`sev_dataset()`](https://joaogoncalves.cc/severus/reference/sev_dataset.md)
  or a list of them.

- indices:

  Your own spectral indices: one
  [`sev_index()`](https://joaogoncalves.cc/severus/reference/sev_index.md)
  or a list of them.

- crs:

  Coordinate system of the products: an EPSG code, or `"auto"` to choose
  one from `region` with
  [`sev_crs_choose()`](https://joaogoncalves.cc/severus/reference/sev_crs_choose.md).

- region:

  Area to process, as `c(xmin, ymin, xmax, ymax)` in degrees. Use
  `xmin > xmax` for a region that crosses the 180 degree meridian.

- fireYearStart:

  Month in which the fire year starts (1 to 12). Use 1 for calendar
  years, or for example 7 where the fire season crosses the new year. It
  is the default of
  [`sev_fire_year()`](https://joaogoncalves.cc/severus/reference/sev_fire_year.md),
  and does not change the years already stored in a dataset.

- s2CloudMask:

  Cloud mask for Sentinel-2: `"csplus"` (Cloud Score+) or `"qa60"`,
  which misses most clouds from January 2022 to February 2024.

- s2ClearScore:

  Minimum Cloud Score+ of a clear pixel, from 0 to 1. See
  [`sev_mask_clouds_s2cs()`](https://joaogoncalves.cc/severus/reference/sev_mask_clouds_s2cs.md).

- maskDilated:

  Also mask the pixels next to clouds in Landsat images?

- maskSnow:

  Also mask snow? Use it where there is snow in some of the time
  windows, because snow before and after a fire can hide it. The masks
  of VIIRS and of the MODIS vegetation products always remove snow.

- anyIndicator:

  Accept `RBR` and `RDT` with any spectral index? By default only with
  the burn ratios, for which they were designed: see
  [`sev_indicator_check()`](https://joaogoncalves.cc/severus/reference/sev_indicator_check.md).

- fireLoop:

  How the fires of a batch are put together: `"iterate"`, one after
  another, or `"map"`, side by side. Each fire is calculated in the same
  way, with its own ignition date, and the results are the same. `"map"`
  accepts more fires in one batch and can be faster, but smaller batches
  use much less quota than one large batch.

- batches:

  How the fires of a job are divided. Each batch is one export, and the
  files are joined at the end. `"auto"` (recommended) uses `batchFires`
  and `batchWidth`; a number makes that many batches; `1` makes one
  export with all the fires, which can use several times more quota. The
  products are the same. The guide [Large catalogues and the
  quota](https://joaogoncalves.cc/severus/articles/catalogues.html#batches)
  compares cost and time.

- batchFires:

  With `batches = "auto"`, most fires in a batch.

- batchWidth:

  With `batches = "auto"`, largest width and height of a batch, in
  metres.

- extraLayers:

  Other rasters to save: `"DATE"` (ignition date, in days since
  1970-01-01), `"NPRE"` and `"NPOST"` (clear observations before and
  after the fire).

- projectDir:

  Folder for downloads, job records and logs.

- geeProject:

  Google Cloud project used by Earth Engine.

- geeUser:

  Name of the login saved on this computer (the `user` of `rgee`), not
  the e-mail. Only needed if you use more than one Google account.

- storage:

  Where exports go before they are downloaded: `"drive"` (Google Drive)
  or `"gcs"` (Google Cloud Storage).

- driveFolder:

  Folder that receives the exports.

- bucket:

  Google Cloud Storage bucket, when `storage = "gcs"`.

- eecuQuota:

  Monthly Earth Engine quota, in EECU-hours. Used for warnings, and to
  stop sending work: see
  [`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md).

- projectName, projectWebsite, contactEntity, contactAddress,
  contactEmail:

  Name and website of the project, and who to contact about the
  products: a person or institution, its postal address and email. They
  are optional, and are written in the metadata next to each product,
  which others can read. See
  [`sev_meta_update()`](https://joaogoncalves.cc/severus/reference/sev_meta_update.md)
  for products that exist.

## Value

A list of class `sev_config`.

## See also

[`sev_config_set()`](https://joaogoncalves.cc/severus/reference/sev_config_get.md)
to make the settings active, and
[`sev_config_write()`](https://joaogoncalves.cc/severus/reference/sev_config_read.md)
to save them.

## Examples

``` r
# South-east Australia, with fire years from July to June
sev_config(
  datasets = sev_dataset("MyFires", code = "MF",
                         asset = "projects/my-project/assets/fires"),
  region = c(147, -38, 150, -35),
  fireYearStart = 7
)
#> <severus settings>
#>   Product names  : SEV ... v01 
#>   Datasets       : MyFires 
#>   CRS            : auto 
#>   Region         : 147, -38, 150, -35 
#>   Fire year from : July 
#>   Project folder : . 
#>   Project name   : not set 
#>   Contact        : not set 
#>   GEE project    : not set 
#>   EECU quota     : not set 
```
