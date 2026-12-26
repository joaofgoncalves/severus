# Use the app

The app does the same as the R code of [Get
started](https://joaogoncalves.cc/severus/articles/severus.md), in the
browser and without writing code. Log in to Google once before you open
it, as in [Set up Earth Engine, rgee and Google
Drive](https://joaogoncalves.cc/severus/articles/setup.md). Then:

``` r

severus::sev_app()
```

![The Fires page of the app after loading a dataset from Google Earth
Engine and selecting a fire, with example
shapes.](../reference/figures/app.jpg)

The Fires page of the app after loading a dataset from Google Earth
Engine and selecting a fire, with example shapes.

A line at the top says what the next step is. The **?** next to each
field says what it does, and which value to use if in doubt.

## The five steps

### 1. Setup

Choose the project folder, write your Google Cloud project, and connect.
**Browse** also lists your recent projects, and opens one with a click.
The other parts are optional:

- **Region.** To use only part of a dataset, draw a region on the map or
  write its limits. **Use a file** takes the box around the shapes of
  any file, for example a country, a park or your study area. The file
  can be a GeoPackage, GeoJSON, KML or shapefile, in any coordinate
  system. It is only read, and its shapes are not used as fires.
- *Names and version of the products* has the first and last parts of
  the file names: see [Version of the
  products](https://joaogoncalves.cc/severus/articles/products.html#version-of-the-products).
- *Project and contact details for the metadata* says who made the
  products: see [Project and contact
  details](https://joaogoncalves.cc/severus/articles/products.html#project-and-contact-details).

### 2. Fires

**Choose the burned areas.** They can be in a file, in one of your Earth
Engine assets, or in a public dataset.

- Check that the dates are read well. The page shows one of them, for
  example “10/01/2020 is read as 10 January 2020”, and the first and
  last day.
- If the file has no dates, choose the day of each fire in the calendar
  (up to 20 fires).
- Each dataset needs its own code, because the code is part of the file
  names.
- **Use these fires** adds them to the project. For an asset, it also
  asks Google how many fires each year has, and shows the last year on
  the map.

**Check them on the map (optional).** This only shows the fires, and
calculates nothing. Columns show how many fires each year has. **Plan
these fires** takes the dataset, the year and the smallest size to the
next page.

### 3. Plan

Choose satellite, index, years and time windows, up to 10 years after
the fire.

- **Severity indicators.** Every index is calculated with `DELTA`. `RBR`
  and `RDT` were designed for NBR, and are only calculated with the burn
  ratios: NBR, NBR2, NBRSWIR and NBRP. If you choose another index, such
  as NDVI, a line below the indicators says that it gets `DELTA` only.
  [How severity is
  calculated](https://joaogoncalves.cc/severus/articles/methods.html#from-images-to-severity)
  explains why.
- The box *Which dates do these windows cover?* shows an example.
- **Count fires and cost** asks Earth Engine for the expected cost.
- *Divide the work in batches* can stay in Automatic. [Large catalogues
  and the
  quota](https://joaogoncalves.cc/severus/articles/catalogues.html#batches)
  compares the options.
- **Add to jobs** puts them in the list of the Jobs page. Nothing is
  calculated yet.
- To follow one fire, click it on the map of the Fires page. It gets a
  pin, and a yellow box above the map shows its name, date and area,
  with the button **Follow this fire**. See [Follow a fire over
  time](https://joaogoncalves.cc/severus/articles/follow.md).

![The Plan page with two indices. NBR gets the three indicators; the
line below them says that NDVI gets DELTA only.](figures/plan.jpg)

The Plan page with two indices. NBR gets the three indicators; the line
below them says that NDVI gets DELTA only.

### 4. Jobs

Use **Run**. A bar at the top of every page shows what is happening, and
a window says when the work finished. You can close the page, the app
and R, and the work goes on.

> **Keep the computer on, awake and connected** until the work finishes.

![The Jobs page while two jobs run. The bar at the top says what is
being done, and where: the logo of Earth Engine marks what Google
does.](figures/jobs.jpg)

The Jobs page while two jobs run. The bar at the top says what is being
done, and where: the logo of Earth Engine marks what Google does.

- **Long lists** are shown in pages: choose 10, 20, 50, 100 or all rows
  per page, click the name of a column to change the order, and use the
  search to find, for example, `failed` or `2018`. **Select all** takes
  the jobs of all pages, or only those that the search found.
- **The red buttons remove jobs from the list**, after a question:
  **Remove from the list** those that are selected, and **Remove all
  finished** those with the status *Done*. The product files are kept,
  and stay in the Products page. The messages, the list of fires and the
  cost are deleted, and a job that is added again is calculated again.

### 5. Products

See the rasters on the map, and open their folder. *File metadata*,
below the map, says how the chosen file was made, in groups such as
satellite images and time windows. To see the field names used in the
files, tick the box at its top. [Files, names and
metadata](https://joaogoncalves.cc/severus/articles/products.md)
explains what is in the files.

## What the app is doing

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
| *Connect* or *Connected*, at the top | If the app is connected to Google. It connects by itself when it is needed, once each time it is opened. If the login is missing or has expired, a window opens to sign in to Google again |
| Red box | Something failed. It says in which step and why, and stays until you close it |

Reading the fires of an asset can take from some seconds to some
minutes: they come in parts of 200, and shapes with many points are
slower. To make it faster, choose fewer years, a larger *Smallest fire*,
or a region in the Setup page. None of this makes products. That only
happens with **Run** in the Jobs page and **Start** in the Plan page,
which work in the background and show their progress in a bar at the
top.

## If Google asks you to sign in again

Google asks for a new login from time to time. When that happens, the
app opens this window. Your settings, jobs and files are kept.

![The window that opens when the login has expired, with the button Sign
in to Google.](figures/sign-in.jpg)

The window that opens when the login has expired, with the button Sign
in to Google.

1.  Use **Sign in to Google**. A tab opens in your browser.
2.  Choose your Google account and allow access to Earth Engine.
3.  Come back to the app. It connects by itself, and you repeat what you
    were doing.

If the login does not finish in 5 minutes, or fails, the window says why
and has the button **Try again**. If R is on a server, the browser
cannot answer it, so the window has the lines to run in R instead: see
[Servers, scripts and other ways to log
in](https://joaogoncalves.cc/severus/articles/servers.md).

| The app says | What to do |
|----|----|
| *The Earth Engine login has expired*, or *There is no saved Earth Engine login* | **Sign in to Google**, in the window |
| *Google paused Earth Engine for the project … until you confirm again that its use is noncommercial* | Open the address in the message, sign in with the account that owns the Google Cloud project, answer the questions, wait a few minutes and connect again. Projects without a paid plan must do this from time to time; the login is not the problem |
| *Could not connect to Google with project …* | Check the Google Cloud project in the Setup page, and that Earth Engine is [enabled for it](https://joaogoncalves.cc/severus/articles/setup.md) |

## See the jobs again after closing the app

Jobs are saved in the project folder, and not in the app. Open the app
with that folder:

``` r

sev_app("my-folder")
```

Or open
[`sev_app()`](https://joaogoncalves.cc/severus/reference/sev_app.md) and
use **Browse** in the Setup page. It starts with your recent projects:
one click opens the project, with its jobs. If the work is still going
on, the bar at the top appears again. If it ended, the jobs are *Done*
in the Jobs page, and the files are in the Products page.

| What happened | What to do |
|----|----|
| You closed the page, the app or R | Nothing. The work goes on. Open the app to see it |
| The computer was turned off or lost the connection | Open the app and use **Run** again. Exports that were sent are found in Earth Engine and downloaded, and are not paid twice |
| You want to see it without the app | `sev_job_running(config)`, `sev_job_list(config = config)` and `sev_job_log(config = config)` |
| You want to see what Google is doing | The [list of tasks of Earth Engine](https://code.earthengine.google.com/tasks) has the exports of your Google Cloud project. This package is still needed to download and join them |
| The app says that two datasets have the same code | Choose the one to keep, and the project opens. Jobs and products do not change |

## Change between the app and R

The app uses the same project folder as R code, so you can go on in R at
any time:

``` r

library(severus)

config <- sev_config_read("my-folder/severus.yml")
sev_job_list(config = config)
```
