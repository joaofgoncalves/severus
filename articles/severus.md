# Get started

This guide goes from a file with fires to a burn severity raster, in
five steps with R code. If you prefer not to write code, [the
app](https://joaogoncalves.cc/severus/articles/app.md) does the same.

## What you need

- **Earth Engine, `rgee` and Google Drive ready to use.** You prepare
  them once for each computer: see [Set up Earth Engine, rgee and Google
  Drive](https://joaogoncalves.cc/severus/articles/setup.md).
- **Polygons of burned areas with an ignition date.** An approximate
  date also works, but the result is then approximate too.

## 1. Read and check the fires

Use any format that GDAL reads (GeoPackage, Shapefile, GeoJSON and many
others), in any coordinate system. Say which field has the date when
each fire **started**, not when it ended, and how it is written:

``` r

library(severus)

fires <- sev_fires_read("fires.gpkg", dateField = "day", idField = "code",
                        dateFormat = "dd/MM/yyyy")
sev_fires_check(fires)
```

[`sev_fires_check()`](https://joaogoncalves.cc/severus/reference/sev_fires_check.md)
lists what may be wrong:

- dates that are missing, in the future or suspicious;
- shapes that were not valid and had to be repaired, or that cross the
  180 degree meridian;
- fires that are repeated or overlap.

### Ignition dates

These formats are accepted, in files and in Earth Engine assets:

| How the date is written | Example | `dateFormat` |
|----|----|----|
| Field of type date, or date and time |  | not needed |
| Year first | `2024-08-31`, `2024-08-31 14:30` | not needed |
| Year first, with slashes | `2024/08/31` | `"yyyy/MM/dd"` |
| Day first | `31/08/2024`, `31-08-2024`, `31.08.2024` | `"dd/MM/yyyy"`, `"dd-MM-yyyy"`, `"dd.MM.yyyy"` |
| Month first | `08/31/2024` | `"MM/dd/yyyy"` |
| No separators, text or number | `20240831` | `"yyyyMMdd"` |
| Earth Engine time, in milliseconds (assets) | `1725062400000` | `"time"` |

A time after the date is ignored: only the day is used.

**Not accepted:** years with two digits (`31/08/24`), names of months
(`31 Aug 2024`), or only the year or the month. Correct these in your
file first.

> **Day and month are easy to confuse.** `10/01/2020` is 10 January with
> `"dd/MM/yyyy"`, and 1 October with `"MM/dd/yyyy"`.

> **Many fires on 1 January** often mean that the day is not known.
> Those fires would be measured in the wrong months. Leave them out with
> `excludeDates = "{year}-01-01"` in
> [`sev_dataset()`](https://joaogoncalves.cc/severus/reference/sev_dataset.md),
> whatever the format of the dates is, or with the checkbox in the app.

## 2. Describe the project

The settings say where the fires are, which Google Cloud project to use,
and where to save the results:

``` r

config <- sev_config(
  datasets   = sev_dataset("MyFires", code = "MF", file = "fires.gpkg",
                           dateField = "day", idField = "code",
                           dateFormat = "dd/MM/yyyy"),
  geeProject = "my-project",   # your Google Cloud project
  projectDir = "severity",     # folder for jobs and products
  eecuQuota  = 1000            # EECU-hours per month of your Earth Engine plan
)
sev_config_set(config)

sev_setup()     # says what is missing on this computer
sev_connect()   # uses the login that you saved
```

The region and the coordinate system come from the fires. You can set
both in
[`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

Save the settings to use them again, with
`sev_config_read("severus.yml")`. The file has the ID of your Google
Cloud project, so keep it private.

``` r

sev_config_write(config, "severus.yml")
```

## 3. Choose the products

Each combination of values is one product. This makes four: two
indicators, for windows that end 3 and 6 months after each fire.

``` r

tasks <- sev_task_generate(
  satCode           = "S2MSI",            # Sentinel-2
  baseIndex         = "NBR",
  severityIndicator = c("DELTA", "RBR"),
  burntAreaDataset  = "MyFires",
  referenceYear     = 2023,               # year of the fires
  postFireRef       = c(3, 6)             # windows that end 3 and 6 months after the fire
)
sev_job_plan(tasks, count = TRUE)         # fires and expected cost; nothing runs
```

Not sure what to choose? Sentinel-2, `NBR` and `RBR` are a good start
for recent fires: since 2018 in Europe, and since about 2020 elsewhere.
[Choose the satellite and the
index](https://joaogoncalves.cc/severus/articles/satellites.md) has the
other options, and [How severity is
calculated](https://joaogoncalves.cc/severus/articles/methods.md)
explains the indicators and the time windows.

## 4. Run

``` r

sev_job_add(tasks)
sev_job_run()
```

You can stop R at any time. Run
[`sev_job_run()`](https://joaogoncalves.cc/severus/reference/sev_job_run.md)
again and it continues: nothing that was sent is paid for twice.

``` r

sev_job_list()       # the state of the jobs
sev_job_products()   # the files that are ready
```

## 5. Use the raster

``` r

path <- subset(sev_job_products(), layer == "RBR")$path[1]
rbr  <- terra::rast(path) / 10000
terra::plot(rbr)
```

The files have the values multiplied by 10000, so the code divides them.
Higher values are more severe. Areas outside the fires, and pixels
without clear images, have no data. [Files, names and
metadata](https://joaogoncalves.cc/severus/articles/products.md)
explains the file names and the metadata next to each raster.

## Next

| If you want to | Read |
|----|----|
| Do the same without code | [Use the app](https://joaogoncalves.cc/severus/articles/app.md) |
| Understand the numbers, and their limits | [How severity is calculated](https://joaogoncalves.cc/severus/articles/methods.md) |
| Choose another satellite or index, or write your own | [Choose the satellite and the index](https://joaogoncalves.cc/severus/articles/satellites.md) |
| Calculate many fires and years | [Large catalogues and the quota](https://joaogoncalves.cc/severus/articles/catalogues.md) |
| See how one fire changes over months or years | [Follow a fire over time](https://joaogoncalves.cc/severus/articles/follow.md) |
