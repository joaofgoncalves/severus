# Project settings

Creates the settings used by the package: Google Earth Engine project,
region, coordinate system, burned area datasets, file naming and project
details. The package has no built-in region, account or dataset.

## Usage

``` r
sev_config(
  projectCode = "SEV",
  productVersion = "v03",
  productVersionFull = "v3.0.0",
  datasets = list(),
  crs = "auto",
  region = NULL,
  fireYearStart = 1,
  s2CloudMask = "csplus",
  s2ClearScore = 0.6,
  maskDilated = TRUE,
  maskSnow = FALSE,
  fireLoop = "iterate",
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

  Version label at the end of every product file name.

- productVersionFull:

  Full version number, written to the metadata.

- datasets:

  One [`sev_dataset()`](sev_dataset.md) or a list of them.

- crs:

  Coordinate system of the products: an EPSG code, or `"auto"` to choose
  one from `region` with [`sev_crs_choose()`](sev_crs_choose.md).

- region:

  Area to process, as `c(xmin, ymin, xmax, ymax)` in degrees. Use
  `xmin > xmax` for a region that crosses the 180 degree meridian.

- fireYearStart:

  Month in which the fire year starts (1 to 12). Use 1 for calendar
  years, or for example 7 where the fire season crosses the new year. It
  is the default of [`sev_fire_year()`](sev_fire_year.md), and does not
  change the years already stored in a dataset.

- s2CloudMask:

  Cloud mask for Sentinel-2: `"csplus"` (Cloud Score+) or `"qa60"`,
  which misses most clouds from January 2022 to February 2024.

- s2ClearScore:

  Minimum Cloud Score+ of a clear pixel, from 0 to 1. See
  [`sev_mask_clouds_s2cs()`](sev_mask_clouds_s2cs.md).

- maskDilated:

  Also mask the pixels next to clouds in Landsat images?

- maskSnow:

  Also mask snow? Useful in cold regions. Not available for MODIS
  vegetation products.

- fireLoop:

  How the fires of a batch are put together: `"iterate"`, one after
  another, or `"map"`, side by side. Each fire is calculated in the same
  way, with its own ignition date, and the results are the same. `"map"`
  is faster and uses less quota for batches of more than about 50 fires.

- batchFires:

  Most fires that are calculated and exported together.

- batchWidth:

  Largest width and height of a group of fires, in metres.

- extraLayers:

  Other rasters to save: `"DATE"` (ignition date, in days since
  1970-01-01), `"NPRE"` and `"NPOST"` (clear observations before and
  after the fire).

- projectDir:

  Folder for downloads, job records and logs.

- geeProject:

  Google Cloud project used by Earth Engine.

- geeUser:

  Name of the `rgee` user profile. Optional.

- storage:

  Where exports go before they are downloaded: `"drive"` (Google Drive)
  or `"gcs"` (Google Cloud Storage).

- driveFolder:

  Folder that receives the exports.

- bucket:

  Google Cloud Storage bucket, when `storage = "gcs"`.

- eecuQuota:

  Monthly Earth Engine quota, in EECU-hours. Not used yet: it is stored
  for the usage warnings planned for the job engine.

- projectName, projectWebsite, contactEntity, contactAddress,
  contactEmail:

  Project details written to the product metadata.

## Value

A list of class `sev_config`.

## See also

[`sev_config_set()`](sev_config_get.md) to make the settings active, and
[`sev_config_write()`](sev_config_read.md) to save them.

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
#>   Product names  : SEV ... v03 
#>   Datasets       : MyFires 
#>   CRS            : auto 
#>   Region         : 147, -38, 150, -35 
#>   Fire year from : July 
#>   Project folder : . 
#>   GEE project    : not set 
#>   EECU quota     : not set 
```
