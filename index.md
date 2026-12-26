# severus

Burn severity maps from satellite images, with Google Earth Engine, in
R.

Give `severus` a set of burned areas with their ignition dates, from
anywhere in the world. It returns severity rasters: how much each pixel
changed after its fire. It works for one fire or for a catalogue with
thousands, from R code or from an app.

![Severity (RBR) of a fire in Evia, Greece, 3, 12 and 24 months after it
started](reference/figures/severity.png)*Severity (RBR) of a fire in
Evia, Greece, 3, 12 and 24 months after it started. [Example
1](#example-1-follow-one-fire) makes these maps.*

- **Every fire has its own dates.** The time windows are counted from
  the day when each fire started, so all fires are measured after the
  same time.
- **Seasons do not look like damage.** Each period is compared with the
  same time of the year before the fire.
- **Clouds are removed.** Each map uses the median of all the clear
  images of the period.
- **Work is not lost.** Jobs continue after a crash, and nothing that
  was sent is paid for twice.

**[Read the guides](https://joaogoncalves.cc/severus/articles/)** · [Set
up](#set-up) · [Use the app](#use-the-app) ·
[Examples](#example-1-follow-one-fire) · [Help of the
functions](https://joaogoncalves.cc/severus/reference/)

## Set up

You do this once. The guide **[Set up Earth Engine, rgee and Google
Drive](https://joaogoncalves.cc/severus/articles/setup.html)** explains
every step, the costs, how to keep your account safe, and what to do
when something fails.

**1. Prepare Google.** With a Google account:

- [Create a Google Cloud
  project](https://console.cloud.google.com/projectcreate), and write
  down its **project ID**.
- [Enable the Earth Engine
  API](https://console.cloud.google.com/apis/library/earthengine.googleapis.com)
  in that project.
- [Register the
  project](https://console.cloud.google.com/earth-engine/configuration)
  for Earth Engine. Noncommercial use is free, with a [monthly
  quota](https://developers.google.com/earth-engine/guides/noncommercial_tiers).

**2. Install the package.** This also installs
[rgee](https://github.com/r-spatial/rgee), which connects R to Earth
Engine, and what the app and Google Drive need:

``` r

install.packages("pak")
pak::pak("url::https://github.com/joaofgoncalves/severus/releases/latest/download/severus.tar.gz",
         dependencies = TRUE)
```

This is the last released version, with its guides. The newest changes,
less tested and without the guides, are in the development version:
`pak::pak("joaofgoncalves/severus", dependencies = TRUE)`.

**3. Install Python for rgee.** You do not need to know Python:

``` r

reticulate::install_miniconda()   # only on Windows. Then restart R
rgee::ee_install()                # answer yes, and restart R
```

If you already have a Python environment called `rgee`, `ee_install()`
replaces it. The guide says how to use your own.

**4. Log in.** The browser opens for Google Drive and for Earth Engine.
Tick all the boxes with permissions:

``` r

library(severus)
config <- sev_config(geeProject = "my-project")   # your project ID
sev_connect(config)
```

The login is saved. If it expires,
[`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md)
opens the browser again, and the app has a window with the button **Sign
in to Google**. If R is on a server, or your scripts run without you,
see [Servers, scripts and other ways to log
in](https://joaogoncalves.cc/severus/articles/servers.html).

**5. Check.** This says what is ready and how to fix the rest:

``` r

sev_setup(config)
```

Results go to a folder in your **Google Drive**, and `severus` downloads
them. A free account has 15 GB, shared with Gmail. A bucket in **Google
Cloud Storage** is optional, and it is paid. You do not need the Google
Cloud command line or a service account key.

## Use the app

``` r

severus::sev_app()
```

![The Fires page of the app after loading a dataset from Google Earth
Engine and selecting a fire, with example
shapes](reference/figures/app.jpg)

The Fires page of the app after loading a dataset from Google Earth
Engine and selecting a fire, with example shapes

The app needs no code. A line at the top says what the next step is, and
the **?** next to each field explains it:

1.  **Setup.** Choose a folder and your Google Cloud project, and
    connect. You can draw a region on the map, or take it from a file
    with your study area. **Browse** also lists your recent projects,
    and opens one with a click.
2.  **Fires.** Choose a file, a table from the list of your Earth Engine
    assets, or a public dataset. The app finds the fields with dates,
    names and areas, and shows how the dates are read. If a file has no
    dates, choose the day of each fire in a calendar (up to 20 fires).
    You can check the fires on the map, and take them to the plan.
3.  **Plan.** Choose satellite, index, years and time windows, up to 10
    years after the fire. You see at once how many files they make and,
    if you ask, the expected cost. You can also choose in how many
    batches the work is divided: [Large catalogues and the
    quota](https://joaogoncalves.cc/severus/articles/catalogues.html)
    compares their cost and time.
4.  **Jobs.** Run them. A bar shows what is happening, and a window says
    when the work finished. You can close the app and R, but keep the
    computer on and connected. To see the jobs again, use
    `sev_app("my-folder")` with the folder of the project, or choose it
    from the recent projects in **Browse**.
5.  **Products.** See the rasters on the map, with the metadata of each
    file below it, and open their folder.

The logo of Google Earth Engine marks everything that is done at Google.
While the app waits for an answer, a box in the corner shows the steps,
how much is ready and the time, so you know that it is not stuck.

The app and R code use the same project folder, so you can change
between them. The guide [Use the
app](https://joaogoncalves.cc/severus/articles/app.html) has every step.

## Example 1: follow one fire

This makes the maps above. The fire comes from GlobFire, a public
dataset, so you only have to change the name of the project.

``` r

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

For your own fire, read it from a file, and use the same
[`sev_monitor_fire()`](https://joaogoncalves.cc/severus/reference/sev_monitor_fire.md):

``` r

fire <- sev_fires_read("my_fire.gpkg", dateField = "day", dateFormat = "dd/MM/yyyy")
```

To see the periods and the expected cost first, use
[`sev_monitor_plan()`](https://joaogoncalves.cc/severus/reference/sev_monitor_plan.md).
Run it again after some months to add the new periods. A table of
metrics and an unburned area for comparison are optional: see the guide
[Follow a fire over
time](https://joaogoncalves.cc/severus/articles/follow.html).

## Example 2: a catalogue of many years

Ten years of large fires in California, with one raster for each year
and indicator:

``` r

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

For your own catalogue, describe your file or Earth Engine asset, and
the rest is the same:

``` r

# A file. Nothing has to be uploaded.
sev_dataset("MyFires", code = "MF", file = "fires.gpkg",
            dateField = "day", dateFormat = "dd/MM/yyyy")

# An Earth Engine asset with the fires of many years
sev_dataset("MyFires", code = "MF", asset = "projects/my-project/assets/fires",
            dateField = "ignition", areaField = "area_ha")
```

## Read the results

Rasters have values multiplied by 10000, and no data outside the fires.
Higher values are more severe. The file name says how each one was made:

`SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v01.tif`

| Part              | Meaning                                                 |
|-------------------|---------------------------------------------------------|
| `SEV`             | Your code for the project                               |
| `RBR`, `NBR`      | Severity indicator and spectral index                   |
| `S2MSI`           | Satellite, here Sentinel-2                              |
| `MF2024`          | Code of the dataset and fire year                       |
| `R003P006`        | A window of 3 months that ends 6 months after each fire |
| `32755`           | Coordinate system (EPSG)                                |
| `20261223`, `v01` | Day of the calculation and version of the method        |

More in [Files, names and
metadata](https://joaogoncalves.cc/severus/articles/products.html).

Next to each product there is a metadata file that says how it was made:
images, masks, time windows, region, rules for dates and version. To add
your project, website and contact, use the Setup page of the app or
[`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md):
see
[how](https://joaogoncalves.cc/severus/articles/products.html#project-and-contact-details).
The version is chosen in the [same
way](https://joaogoncalves.cc/severus/articles/products.html#version-of-the-products).

## What you can choose

|  | Options |
|----|----|
| Satellites | Sentinel-2, Landsat 5, 7, 8 and 9 (alone or together), Harmonized Landsat Sentinel-2, MODIS and VIIRS. See [`sev_sensors()`](https://joaogoncalves.cc/severus/reference/sev_sensors.md) |
| Spectral indices | NBR, NDVI, EVI, NBR2, NBR+, MIRBI, CSI, BAI, SAVI, tasselled cap and others, or your own formula with [`sev_index()`](https://joaogoncalves.cc/severus/reference/sev_index.md) |
| Severity indicators | Delta (as dNBR) for every index; relativised delta (as RdNBR) and Relativized Burn Ratio (RBR) for NBR and the other burn ratios |
| Time windows | That end 3, 6, 9 or 12 months after the fire, or any other number of months, up to 10 years in the app |
| Ignition dates | Date fields, or text such as `2024-08-31`, `31/08/2024`, `08/31/2024` and `20240831`. See [all formats](https://joaogoncalves.cc/severus/articles/severus.html#ignition-dates) |
| Fires | Any file that GDAL reads, an Earth Engine asset, or the public datasets GlobFire, MTBS and EFFIS |

## Guides

All the guides are on the
[website](https://joaogoncalves.cc/severus/articles/), with the [help of
every function](https://joaogoncalves.cc/severus/reference/).

| If you want to | Read |
|----|----|
| Prepare Google, R and Python, or solve a problem with them | [Set up Earth Engine, rgee and Google Drive](https://joaogoncalves.cc/severus/articles/setup.html) |
| Go from a file with fires to a raster, in R | [Get started](https://joaogoncalves.cc/severus/articles/severus.html) |
| Do the same without code | [Use the app](https://joaogoncalves.cc/severus/articles/app.html) |
| Understand the numbers, and their limits | [How severity is calculated](https://joaogoncalves.cc/severus/articles/methods.html) |
| Decide which images and index to use, or write your own index | [Choose the satellite and the index](https://joaogoncalves.cc/severus/articles/satellites.html) |
| Read the file names, or add your project and contact to the files | [Files, names and metadata](https://joaogoncalves.cc/severus/articles/products.html) |
| Calculate many fires and years, and know the cost | [Large catalogues and the quota](https://joaogoncalves.cc/severus/articles/catalogues.html) |
| See how one fire changes over months or years | [Follow a fire over time](https://joaogoncalves.cc/severus/articles/follow.html) |
| Work on a server, or with scripts that run without you | [Servers, scripts and other ways to log in](https://joaogoncalves.cc/severus/articles/servers.html) |

They are also in R, without internet, if you installed a released
version: `browseVignettes("severus")`.

What changed in each version is in the
[news](https://joaogoncalves.cc/severus/news/). Problems and ideas are
welcome in the
[issues](https://github.com/joaofgoncalves/severus/issues).

## Good to know

- Calculations use the processing quota (EECU) of your Earth Engine
  account.
  [`sev_eecu_usage()`](https://joaogoncalves.cc/severus/reference/sev_eecu_usage.md)
  shows how much of the month is used.
- Every fire needs an ignition date. An approximate one works, but the
  result is then approximate too.
- `severus.yml` has the ID of your Google Cloud project, and your logins
  are in the folder `.config/earthengine` of your user. [Keep them
  private](https://joaogoncalves.cc/severus/articles/setup.html#keep-your-account-safe).

## Origin

`severus` starts from the code of the [SeverusPT](https://severus.pt)
project, which mapped burn severity in mainland Portugal with funding
from the Portuguese Foundation for Science and Technology (FCT). That
project was led by BIOPOLIS/CIBIO/InBIO, University of Porto, with the
Polytechnic Institute of Viana do Castelo. This package is independent
of it and is meant for any region.

Author: João Gonçalves, who also wrote all the code of the earlier
SeverusPT version.
