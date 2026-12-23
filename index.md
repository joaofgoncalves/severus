# severus

Burn severity mapping with Google Earth Engine, in R.

`severus` calculates burn severity rasters from satellite time series
for any set of dated burned area polygons, anywhere in the world. Each
fire is compared with the same period of a year before it, using
cloud-masked median composites and the ignition date of that fire.

> **Status: in development. Do not use the results yet.** The
> calculation still has known errors from the original code, for example
> with merged Landsat data and Sentinel-2 cloud masks. They are
> corrected in the next milestone. The job engine that runs whole
> catalogues comes after that. See the [roadmap](ROADMAP.md).

## What it covers

|  | Options |
|----|----|
| Satellites | Sentinel-2, Landsat 5, 7 and 8 (alone or merged), MODIS |
| Spectral indices | NBR, NDVI, EVI, NBR2, NBR+, MIRBI, CSI, BAI, SAVI, tasselled cap and others |
| Severity indicators | Delta, relativised delta (RdNBR-type) and Relativized Burn Ratio (RBR) |
| Time windows | Composites ending 3, 6, 9 or 12 months after the fire, or any other number of months |

## Install

``` r

# install.packages("pak")
pak::pak("local::path/to/severus")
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

## Calculate one product

This uses Earth Engine processing quota (EECU) from your account.

``` r

tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                           severityIndicator = "RBR", burntAreaDataset = "MyFires",
                           referenceYear = 2024, postFireRef = 6)

sev_connect()
export <- sev_gee_process_task(sev_task_get(tasks, taskID = 1))
sev_gee_task_wait(export, verbose = TRUE)
sev_gee_download_drive(export, outFolder = "products")
```

The file name says how the product was made, for example
`SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03`: indicator,
index, satellite, dataset and year, time windows, coordinate system,
calculation date and version.

## Origin

`severus` starts from the code of the [SeverusPT](https://severus.pt)
project, which mapped burn severity in mainland Portugal with funding
from the Portuguese Foundation for Science and Technology (FCT). That
project was led by BIOPOLIS/CIBIO/InBIO, University of Porto, with the
Polytechnic Institute of Viana do Castelo. This package is independent
of it and is meant for any region.

Author: João Gonçalves. Contributors: Duarte Velho, Bruno Marcos, Ana
Paula Portela.
