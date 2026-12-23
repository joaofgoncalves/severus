# severus

Burn severity mapping with Google Earth Engine, in R.

`severus` calculates burn severity rasters from satellite time series
for any set of dated burned area polygons, anywhere in the world. Each
fire is compared with the same period of a year before it, using
cloud-masked median composites and the ignition date of that fire.

> **Status: in development.** Catalogues, monitoring of single fires and
> the app work for any region. More satellites and full guides come
> next. See the [roadmap](ROADMAP.md) and [NEWS](NEWS.md).

## What it covers

|  | Options |
|----|----|
| Satellites | Sentinel-2, Landsat 5, 7, 8 and 9 (alone or merged), MODIS |
| Spectral indices | NBR, NDVI, EVI, NBR2, NBR+, MIRBI, CSI, BAI, SAVI, tasselled cap and others |
| Severity indicators | Delta, relativised delta (RdNBR-type) and Relativized Burn Ratio (RBR) |
| Time windows | Composites ending 3, 6, 9 or 12 months after the fire, or any other number of months |

## Install

``` r

# install.packages("pak")
pak::pak("joaofgoncalves/severus")
```

You also need a Google Earth Engine account and its Python library,
which
[`rgee::ee_install()`](https://r-spatial.github.io/rgee/reference/ee_install.html)
can set up.

## Describe your project

Nothing about region, coordinate system or account is built in. You set
it once:

``` r

library(severus)

config <- sev_config(
  datasets = sev_dataset("MyFires", code = "MF",
                         asset = "projects/my-project/assets/fires",
                         dateField = "ignition", yearField = "year", areaField = "area_ha"),
  region        = c(147, -38, 150, -35),   # xmin, ymin, xmax, ymax in degrees
  fireYearStart = 7,                       # fire years from July to June
  geeProject    = "my-project"
)

sev_config_set(config)
sev_setup()                                # checks what is missing on this computer
sev_config_write(config, "severus.yml")    # keep this file private
```

Burned areas can also be in a file on your computer. Nothing has to be
uploaded, and the region and coordinate system come from the fires:

``` r

fires <- sev_fires_read("fires.gpkg", dateField = "ignition", dateFormat = "dd/MM/yyyy")
sev_fires_check(fires)   # missing or suspicious dates, repeated fires, overlaps

config <- sev_config(
  datasets   = sev_dataset("MyFires", code = "MF", file = "fires.gpkg",
                           dateField = "ignition", dateFormat = "dd/MM/yyyy"),
  geeProject = "my-project"
)
```

Every fire needs an ignition date, at least an approximate one.
[`sev_dataset_public()`](reference/sev_dataset_public.md) has ready
descriptions of GlobFire, MTBS and EFFIS.

## Make a catalogue

This uses Earth Engine processing quota (EECU) from your account.

``` r

tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                           severityIndicator = c("DELTA", "RDT", "RBR"),
                           burntAreaDataset = "MyFires",
                           referenceYear = 2021:2024, postFireRef = c(3, 6, 9, 12))

sev_connect()
sev_job_plan(tasks, count = TRUE)   # number of fires and expected cost; nothing is run
sev_job_add(tasks)
sev_job_run()                       # can be stopped, and continues when you run it again
```

Every fire is calculated from its own ignition date, so all fires get
the same post-fire period. Fires are grouped by location and exported in
batches, then joined into one raster for each year, time window and
indicator.

| To | Use |
|----|----|
| See the jobs, files and messages | [`sev_job_list()`](reference/sev_job_list.md), [`sev_job_products()`](reference/sev_job_list.md), [`sev_job_log()`](reference/sev_job_list.md) |
| Try a failed job again | [`sev_job_retry()`](reference/sev_job_retry.md), then [`sev_job_run()`](reference/sev_job_run.md) |
| Stop a job | [`sev_job_cancel()`](reference/sev_job_cancel.md) |
| See the quota used this month | [`sev_eecu_usage()`](reference/sev_eecu_usage.md) |

The file name says how the product was made, for example
`SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03`: indicator,
index, satellite, dataset and year, time windows, coordinate system,
calculation date and version. A metadata file with the methods is saved
next to each product.

## Follow a fire

``` r

fires <- sev_fires_read("my_fire.gpkg", dateField = "date")
m     <- sev_monitor_fire(fires, satCode = "S2MSI", months = 36, step = 3)
m$rasters   # one severity raster every 3 months
```

Rasters are the main result. You can also ask for a table of metrics,
and for an unburned area to compare with. The rasters stay the same.

``` r

m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 36, stats = TRUE,
                      control = sev_control_ring(gap = 100, width = 500))
sev_plot_monitor(m)
```

## Use the app

``` r

sev_app()
```

It does the same without code: settings, fires, plan, jobs, quota and
maps of the products. It uses the same project folder, so you can change
between the app and R code. Jobs run in the background and go on when
you close the browser.

The app needs some more packages:
`install.packages(c("shiny", "bslib", "DT", "leaflet", "callr"))`. Log
in once before with [`sev_connect()`](reference/sev_connect.md).

## Origin

`severus` starts from the code of the [SeverusPT](https://severus.pt)
project, which mapped burn severity in mainland Portugal with funding
from the Portuguese Foundation for Science and Technology (FCT). That
project was led by BIOPOLIS/CIBIO/InBIO, University of Porto, with the
Polytechnic Institute of Viana do Castelo. This package is independent
of it and is meant for any region.

Author: João Gonçalves. Contributors: Duarte Velho, Bruno Marcos, Ana
Paula Portela.
