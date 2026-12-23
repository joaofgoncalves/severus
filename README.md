# severus

Burn severity maps from satellite images, with Google Earth Engine, in R.

Give `severus` a set of burned areas with their ignition dates, from anywhere in the world. It returns severity rasters: how much each pixel changed after its fire. It works for one fire or for a catalogue with thousands, from R code or from an app.

![Severity (RBR) of a fire in Evia, Greece, 3, 12 and 24 months after it started](man/figures/severity.png)

*Severity (RBR) of a fire in Evia, Greece, 3, 12 and 24 months after it started. [Example 1](#example-1-follow-one-fire) makes these maps.*

- **Every fire has its own dates.** The time windows are counted from the day when each fire started, so all fires are measured after the same time.
- **Seasons do not look like damage.** Each period is compared with the same time of the year before the fire.
- **Clouds are removed.** Each map uses the median of all the clear images of the period.
- **Work is not lost.** Jobs continue after a crash, and nothing that was sent is paid for twice.

## Install

```r
# install.packages("pak")
pak::pak("joaofgoncalves/severus")
```

You also need:

1. A Google account with [access to Earth Engine](https://earthengine.google.com/), and a Google Cloud project registered for it.
2. Python with the Earth Engine library. `rgee::ee_install()` installs both.

`severus::sev_setup()` says what is missing on your computer. The first `sev_connect()` opens the browser to log in, and the login is saved.

## Use the app

```r
install.packages(c("shiny", "bslib", "DT", "leaflet", "callr"))   # only once
severus::sev_app()
```

![The Fires page of the app, with example shapes](man/figures/app.jpg)

The app needs no code. A line at the top says what the next step is, and the **?** next to each field explains it:

1. **Setup.** Choose a folder and your Google Cloud project, and connect. You can draw a region on the map.
2. **Fires.** Choose a file, a table from the list of your Earth Engine assets, or a public dataset. The app finds the fields with dates, names and areas. If a file has no dates, choose the day of each fire in a calendar (up to 20 fires).
3. **Plan.** Choose satellite, index, years and time windows. You see at once how many files they make and, if you ask, the expected cost.
4. **Jobs.** Run them. They continue when you close the app.
5. **Products.** See the rasters on the map, and open their folder.

The app and R code use the same project folder, so you can change between them.

## Example 1: follow one fire

This makes the maps above. The fire comes from GlobFire, a public dataset, so you only have to change the name of the project.

```r
library(severus)

config <- sev_config(
  datasets   = sev_dataset_public("GlobFire"),
  region     = c(22.5, 37.5, 24.6, 39.2),   # west, south, east, north, in degrees
  geeProject = "my-project"                 # your Google Cloud project
)
sev_connect(config)

fire <- sev_fires_get("GlobFire", 2019, fireID = 23184109, config = config)
m    <- sev_monitor_fire(fire, satCode = "HLS", months = 24, step = 3, config = config)

m$rasters   # one severity raster for every 3 months
terra::plot(terra::rast(m$rasters$path[1]) / 10000)
```

For your own fire, read it from a file, and use the same `sev_monitor_fire()`:

```r
fire <- sev_fires_read("my_fire.gpkg", dateField = "day", dateFormat = "dd/MM/yyyy")
```

Run it again after some months to add the new periods. A table of metrics and an unburned area for comparison are optional: see the guide [Follow a fire over time](vignettes/follow.Rmd).

## Example 2: a catalogue of many years

Ten years of large fires in California, with one raster for each year and indicator:

```r
library(severus)

config <- sev_config(
  datasets   = sev_dataset_public("MTBS"),
  region     = c(-124.5, 32.5, -114.1, 42.1),
  geeProject = "my-project",
  projectDir = "california",   # folder for jobs and products
  eecuQuota  = 1000            # EECU-hours per month of your Earth Engine plan
)
sev_config_set(config)
sev_connect()

tasks <- sev_task_generate(
  satCode           = "L8OLI",                   # Landsat 8
  baseIndex         = "NBR",
  severityIndicator = c("DELTA", "RDT", "RBR"),
  burntAreaDataset  = "MTBS",
  referenceYear     = 2014:2023,
  postFireRef       = 12,                        # months 10 to 12 after each fire
  minFireSize       = 400                        # hectares
)

sev_job_plan(tasks, count = TRUE)   # 676 fires, about 14 EECU-hours; nothing runs yet
sev_job_add(tasks)
sev_job_run()                       # stop it at any time, and run it again to continue
sev_job_products()                  # the files
```

For your own catalogue, describe your file or Earth Engine asset, and the rest is the same:

```r
# A file. Nothing has to be uploaded.
sev_dataset("MyFires", code = "MF", file = "fires.gpkg",
            dateField = "day", dateFormat = "dd/MM/yyyy")

# An Earth Engine asset with the fires of many years
sev_dataset("MyFires", code = "MF", asset = "projects/my-project/assets/fires",
            dateField = "ignition", areaField = "area_ha")
```

## Read the results

Rasters have values multiplied by 10000, and no data outside the fires. Higher values are more severe for NBR and most indices. The file name says how each one was made:

`SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03.tif`

| Part | Meaning |
|---|---|
| `SEV` | Your code for the project |
| `RBR`, `NBR` | Severity indicator and spectral index |
| `S2MSI` | Satellite, here Sentinel-2 |
| `MF2024` | Code of the dataset and fire year |
| `R003P006` | A window of 3 months that ends 6 months after each fire |
| `32755` | Coordinate system (EPSG) |
| `20261223`, `v03` | Day of the calculation and version of the method |

A metadata file with the complete method is next to each product.

## What you can choose

| | Options |
|---|---|
| Satellites | Sentinel-2, Landsat 5, 7, 8 and 9 (alone or together), Harmonized Landsat Sentinel-2, MODIS and VIIRS. See `sev_sensors()` |
| Spectral indices | NBR, NDVI, EVI, NBR2, NBR+, MIRBI, CSI, BAI, SAVI, tasselled cap and others, or your own formula with `sev_index()` |
| Severity indicators | Delta (as dNBR), relativised delta (as RdNBR) and Relativized Burn Ratio (RBR) |
| Time windows | That end 3, 6, 9 or 12 months after the fire, or any other number of months |
| Fires | Any file that GDAL reads, an Earth Engine asset, or the public datasets GlobFire, MTBS and EFFIS |

## Guides

- [Get started](vignettes/severus.Rmd): from a file with fires to a raster
- [How severity is calculated](vignettes/methods.Rmd), and its limits
- [Choose the satellite and the index](vignettes/satellites.Rmd)
- [Large catalogues and the quota](vignettes/catalogues.Rmd)
- [Follow a fire over time](vignettes/follow.Rmd)

What changed in each version is in [NEWS](NEWS.md). Problems and ideas are welcome in the [issues](https://github.com/joaofgoncalves/severus/issues).

## Good to know

- Calculations use the processing quota (EECU) of your Earth Engine account. `sev_eecu_usage()` shows how much of the month is used.
- Every fire needs an ignition date. An approximate one works, but the result is then approximate too.
- `severus.yml` has the name of your Google Cloud project. Keep it private.

## Origin

`severus` starts from the code of the [SeverusPT](https://severus.pt) project, which mapped burn severity in mainland Portugal with funding from the Portuguese Foundation for Science and Technology (FCT). That project was led by BIOPOLIS/CIBIO/InBIO, University of Porto, with the Polytechnic Institute of Viana do Castelo. This package is independent of it and is meant for any region.

Author: João Gonçalves. Contributors: Duarte Velho, Bruno Marcos, Ana Paula Portela.
