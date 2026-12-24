# Get started

This guide goes from a file with fires to a burn severity raster. The
first part uses R code, and the last one the
[app](#the-same-without-code), which needs no code.

## What you need

1.  Earth Engine, `rgee` and Google Drive ready to use.
    [`vignette("setup")`](https://joaofgoncalves.github.io/severus/articles/setup.md)
    explains how to do it, once for each computer.
2.  Polygons of burned areas with an **ignition date**. An approximate
    date also works, but the result is then approximate too.

## 1. Read and check the fires

Any format that GDAL reads can be used, in any coordinate system. Say
which field has the date when each fire started (not when it ended), and
how it is written:

``` r

library(severus)

fires <- sev_fires_read("fires.gpkg", dateField = "day", idField = "code",
                        dateFormat = "dd/MM/yyyy")
sev_fires_check(fires)
```

[`sev_fires_check()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_check.md)
lists missing, future or suspicious dates, shapes that were not valid
and had to be repaired, shapes that cross the 180 degree meridian,
repeated fires and overlaps.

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

- A time after the date is ignored: only the day is used.
- **Not accepted:** years with two digits (`31/08/24`), names of months
  (`31 Aug 2024`), or only the year or the month. Correct these in your
  file first.
- Day and month are easy to confuse. `10/01/2020` is 10 January with
  `"dd/MM/yyyy"`, and 1 October with `"MM/dd/yyyy"`.
- Many fires on 1 January often mean that the day is not known. Those
  fires would be measured in the wrong months. Leave them out with
  `excludeDates = "{year}-01-01"` in
  [`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md),
  whatever the format of the dates is, or with the checkbox in the app.

## 2. Describe the project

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
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

Save the settings to use them again. The file has the name of your
Google project, so keep it private.

``` r

sev_config_write(config, "severus.yml")
```

## 3. Choose the products

Each combination of values is one product:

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

## 4. Run

``` r

sev_job_add(tasks)
sev_job_run()
```

You can stop R at any time. Run
[`sev_job_run()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run.md)
again and it continues: nothing that was sent is paid for twice.

``` r

sev_job_list()
sev_job_products()
```

## 5. Use the raster

``` r

path <- subset(sev_job_products(), layer == "RBR")$path[1]
rbr  <- terra::rast(path) / 10000
terra::plot(rbr)
```

Values are stored multiplied by 10000. Areas outside the fires, and
pixels without clear images, have no data. A metadata file is next to
each raster. It has the satellite images, masks, time windows, region,
rules for dates and version that were used.

## The same without code

``` r

sev_app()
```

Log in to Google once before, as in
[`vignette("setup")`](https://joaofgoncalves.github.io/severus/articles/setup.md).
The app goes through five steps, and the line at the top says which one
is next:

1.  **Setup.** Choose the project folder and write your Google Cloud
    project. To use only part of a dataset, draw a region on the map.
    *Names and version of the products* has the first and last parts of
    the file names: see [below](#version-of-the-products). *Project and
    contact details for the metadata* says who made the products: see
    [below](#project-and-contact-details).
2.  **Fires.** This page has two parts:
    - *Choose the burned areas*: a file, one of your Earth Engine
      assets, or a public dataset. Check that the dates are read well:
      the page shows one of them, for example “10/01/2020 is read as 10
      January 2020”, and the first and last day. If the file has no
      dates, choose the day of each fire in the calendar (up to 20
      fires). **Use these fires** adds them to the project. For an
      asset, it also asks Google how many fires each year has, and shows
      the last year on the map. Each dataset needs its own code, because
      the code is part of the file names.
    - *Check them on the map (optional)*: only shows the fires, and
      calculates nothing. Columns show how many fires each year has.
      **Plan these fires** takes the dataset, the year and the smallest
      size to the next page.
3.  **Plan.** Choose satellite, index, years and time windows, up to 10
    years after the fire. The box *Which dates do these windows cover?*
    shows an example. **Count fires and cost** asks Earth Engine for the
    expected cost. *Divide the work in batches* can stay in Automatic:
    [`vignette("catalogues")`](https://joaofgoncalves.github.io/severus/articles/catalogues.md)
    compares the options. To follow one fire, click it on the map of the
    Fires page.
4.  **Jobs.** Use **Run**. A bar at the top of every page shows what is
    happening, and a window says when the work finished. You can close
    the page, the app and R, and the work goes on. Keep the computer on,
    awake and connected.
    - Long lists are shown in pages: choose 10, 20, 50, 100 or all rows
      per page, click the name of a column to change the order, and use
      the search to find, for example, `failed` or `2018`. **Select
      all** takes the jobs of all pages, or only those that the search
      found.
    - The red buttons remove jobs from the list, after a question:
      **Remove from the list** those that are selected, and **Remove all
      finished** those with the status *Done*. The product files are
      kept, and stay in the Products page. The messages, the list of
      fires and the cost are deleted, and a job that is added again is
      calculated again.
5.  **Products.** See the rasters on the map, and open their folder.
    *File metadata*, below the map, says how the chosen file was made,
    in groups such as satellite images and time windows. To see the
    field names used in the files, tick the box at its top.

The **?** next to each field says what it does and which value to use if
in doubt. The app uses the same project folder as R code, so you can go
on in R:

``` r

config <- sev_config_read("my-folder/severus.yml")
sev_job_list(config = config)
```

### What the app is doing

R does one thing at a time, so the page does not answer while it waits
for Google. A box in the corner then shows what is happening:

![The Fires page while the shapes of 860 fires are downloaded. The box
in the corner has the steps, how much is ready and the
time.](figures/loading.jpg)

The Fires page while the shapes of 860 fires are downloaded. The box in
the corner has the steps, how much is ready and the time.

| What you see | What it means |
|----|----|
| Logo of Google Earth Engine | Done at Google, or read from there. A button with the logo asks something to Google |
| Small computer | Done on the computer where R is running |
| Ring that turns around one of them | It is going on. Wait: other buttons answer when it ends |
| *Connect* or *Connected*, at the top | If the app is connected to Google. It connects by itself when it is needed, once each time it is opened |
| Red box | Something failed. It says in which step and why, and stays until you close it |

Reading the fires of an asset can take from some seconds to some
minutes: they come in parts of 200, and shapes with many points are
slower. To make it faster, choose fewer years, a larger *Smallest fire*,
or a region in the Setup page. None of this makes products. That only
happens with **Run** in the Jobs page and **Start** in the Plan page,
which work in the background and show their progress in a bar at the
top.

### See the jobs again after closing the app

Jobs are saved in the project folder, and not in the app. Open the app
with that folder:

``` r

sev_app("my-folder")
```

Or open
[`sev_app()`](https://joaofgoncalves.github.io/severus/reference/sev_app.md)
and use **Browse** in the Setup page. It starts with your recent
projects: one click opens the project, with its jobs. If the work is
still going on, the bar at the top appears again. If it ended, the jobs
are *Done* in the Jobs page, and the files are in the Products page.

| What happened | What to do |
|----|----|
| You closed the page, the app or R | Nothing. The work goes on. Open the app to see it |
| The computer was turned off or lost the connection | Open the app and use **Run** again. Exports that were sent are found in Earth Engine and downloaded, and are not paid twice |
| You want to see it without the app | `sev_job_running(config)`, `sev_job_list(config = config)` and `sev_job_log(config = config)` |
| You want to see what Google is doing | The [list of tasks of Earth Engine](https://code.earthengine.google.com/tasks) has the exports of your Google Cloud project. This package is still needed to download and join them |
| The app says that two datasets have the same code | Choose the one to keep, and the project opens. Jobs and products do not change |

## Version of the products

The last part of a file name is the version, such as `v03` in
`SEV_RBR_NBR_S2MSI_MF2024_R003P006_32755_20261223_v03.tif`. Choose it in
the Setup page of the app, or in the settings:

``` r

config <- sev_config(productVersion = "v04", productVersionFull = "v4.1.0")   # and the other settings
sev_version_check(config)$message
```

|  | Rule | Where |
|----|----|----|
| `productVersion` | `v` and two digits, from `v01` to `v99`: the major version | File name and metadata |
| `productVersionFull` | `v` and three numbers, major.minor.patch. The first is the same as above | Only in the metadata |

Other forms are refused. The version is also compared with the products
of the project: you get a warning if it is lower than the last one or
skips a number.

Use a new version when the method or the burned areas change so much
that the new products should not be mixed with the old ones. It is only
for new jobs, which are calculated again and use quota. Jobs and files
that exist keep their version.

## Project and contact details

Each product has metadata files that say how it was made (`.meta.txt`,
`.meta.csv` and `.meta.json`). They can also say which project it
belongs to, and who to contact. These five fields are empty until you
write them:

| Field in the metadata | Setting | Example |
|----|----|----|
| `ProjectName` | `projectName` | Fires of the Alps |
| `ProjectWebsite` | `projectWebsite` | <https://example.org> |
| `ContactEntity` | `contactEntity` | Fire Ecology Group, Example University |
| `ContactAddress` | `contactAddress` | 1 Example Street, Example City |
| `ContactEmail` | `contactEmail` | <contact@example.org> |

All are optional. Metadata files go with the products when you share
them, so only write what can be public.

There are three ways to set them. All change the same file,
`severus.yml` in the project folder:

1.  **In the app.** Open the Setup page, then *Project and contact
    details for the metadata*, write them and save.

2.  **In R**, for a project that exists:

    ``` r

    config <- sev_config_read("my-folder/severus.yml")
    config$projectName  <- "Fires of the Alps"
    config$contactEmail <- "contact@example.org"
    sev_config_write(config, "my-folder/severus.yml", overwrite = TRUE)
    ```

    For a new project, they are arguments of
    [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

3.  **In a text editor.** Close the app, open `severus.yml`, and add
    these lines, or change them if they are already there. Save it as
    UTF-8:

    ``` yaml
    projectName: Fires of the Alps
    projectWebsite: https://example.org
    contactEntity: Fire Ecology Group, Example University
    contactAddress: 1 Example Street, Example City
    contactEmail: contact@example.org
    ```

They are used in the products that are made from then on. To write them
in products that you already have, use **Write them there too** in the
same part of the Setup page, or:

``` r

config <- sev_config_read("my-folder/severus.yml")
sev_meta_update(config = config)   # only these fields change; nothing is calculated
```

To remove a detail from those files too, such as an old email, use
`empty = TRUE`. The app always does it, after showing what will be
written.

## Next

- [`vignette("setup")`](https://joaofgoncalves.github.io/severus/articles/setup.md):
  Earth Engine, `rgee`, Google Drive, and what to do when something
  fails.
- [`vignette("methods")`](https://joaofgoncalves.github.io/severus/articles/methods.md):
  how severity is calculated, and its limits.
- [`vignette("satellites")`](https://joaofgoncalves.github.io/severus/articles/satellites.md):
  which satellite and index to use.
- [`vignette("catalogues")`](https://joaofgoncalves.github.io/severus/articles/catalogues.md):
  many fires, many years, and the quota.
- [`vignette("follow")`](https://joaofgoncalves.github.io/severus/articles/follow.md):
  follow one fire for months or years.
- [`vignette("servers")`](https://joaofgoncalves.github.io/severus/articles/servers.md):
  work on a server, or with scripts that run without you.
