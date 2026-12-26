# Set up Earth Engine, rgee and Google Drive

This guide prepares your computer and your Google account. You do it
once, in **six steps**. The parts after them are optional, or for when
you need them. If a step does not work, see [If something
fails](#if-something-fails).

Each step has the essentials and a link to the official page, because
Google changes its pages often. In the examples, replace `my-project`
with your own project.

## What you need

| What | Why | Needed? | Cost |
|----|----|----|----|
| Google account | To log in, and to receive the results in Google Drive | Yes | Free, with 15 GB |
| Google Cloud project | Earth Engine counts what you use in a project | Yes | Free |
| Earth Engine registration | Permission to calculate | Yes | Free for noncommercial use |
| R, `severus` and `rgee` | `rgee` connects R to Earth Engine | Yes | Free |
| Python with `earthengine-api` | `rgee` uses it to talk to Google | Yes | Free |
| Google Cloud Storage | Another place to receive the results | No | Paid, usually little |
| Google Cloud command line (`gcloud`) | Older guides ask for it | No | Free |

## 1. Create a Google Cloud project

1.  Log in with your Google account at
    [console.cloud.google.com/projectcreate](https://console.cloud.google.com/projectcreate).
    Accounts of a university or company sometimes cannot create
    projects: ask your IT support, or use a personal account.
2.  Give it a name and create it.
3.  Write down the **project ID**. It is not the same as the name or the
    number of the project, and it cannot be changed later. It is what
    `severus` calls `geeProject`.

More: [Creating and managing
projects](https://docs.cloud.google.com/resource-manager/docs/creating-managing-projects).

## 2. Register it for Earth Engine

1.  Choose your project at the top of the page, and [enable the Earth
    Engine
    API](https://console.cloud.google.com/apis/library/earthengine.googleapis.com).
2.  [Register the
    project](https://console.cloud.google.com/earth-engine/configuration).
    Say what kind of organisation you are in, and answer the questions
    about noncommercial use. Research, education and nonprofit work are
    usually noncommercial. Commercial use is paid.
3.  Choose a plan. Access starts at once.

Noncommercial plans have a monthly quota, in EECU-hours (a measure of
processing), for each project:

| Plan | EECU-hours per month | What it asks for |
|----|----|----|
| Community | 150 | Nothing else |
| Contributor | 1,000 | An active billing account. Earth Engine is not charged for noncommercial use, but other Google Cloud services can be |
| Partner | Up to 100,000 | An application, for climate work |

When the quota ends, Earth Engine becomes slower and runs one export at
a time until the first day of the next month. Google asks you to confirm
your noncommercial use every year.

**Check:** open the [Code Editor](https://code.earthengine.google.com).
Your project is in the menu of your account, at the top right.

More: [Earth Engine
access](https://developers.google.com/earth-engine/guides/access) and
[noncommercial
plans](https://developers.google.com/earth-engine/guides/noncommercial_tiers).

## 3. Install R and the packages

You need [R](https://cran.r-project.org) 4.1 or later.
[RStudio](https://docs.posit.co/ide/user/) makes it easier to use, but
is optional. Rtools is not needed.

``` r

install.packages("pak")
pak::pak("url::https://github.com/joaofgoncalves/severus/releases/latest/download/severus.tar.gz",
         dependencies = TRUE)
```

This installs the last version that was released, with these guides.
`dependencies = TRUE` also installs the packages of the app and
`googledrive`, which downloads the results. `rgee` is installed too.

To see the list of guides without internet:

``` r

browseVignettes("severus")
```

**Development version.** It has the newest changes, which are less
tested. It is installed without the guides, but you can read them on the
[website](https://joaogoncalves.cc/severus/articles/):

``` r

pak::pak("joaofgoncalves/severus", dependencies = TRUE)
```

## 4. Install Python for rgee

You do not need to know Python. `rgee` makes a separate environment for
it, so other programs are not affected.

On **Windows**, install Miniconda first, and restart R:

``` r

reticulate::install_miniconda()
```

Then, on **any system**:

``` r

rgee::ee_install()
```

Answer yes to the questions, and **restart R**. The location of Python
is saved in your `.Renviron` file, so this is done only once.

> **If you already have an environment called `rgee`, `ee_install()`
> deletes it and makes it again.** To keep yours, use the option below.

- On macOS and Linux, if no Python is found, use
  [`reticulate::install_python()`](https://rstudio.github.io/reticulate/reference/install_python.html)
  first.
- Large companies may need a licence for Miniconda: see the [Anaconda
  terms](https://www.anaconda.com/legal/terms/terms-of-service).

### If you already use Python

Add the library to it in a terminal:

``` text
python -m pip install earthengine-api numpy
```

Then tell `rgee` where that Python is:

``` r

rgee::ee_install_set_pyenv(py_path = "path/to/python", py_env = NULL)
```

More: the [rgee page](https://github.com/r-spatial/rgee) and [Python
versions in
reticulate](https://rstudio.github.io/reticulate/articles/versions.html).

## 5. Log in to Google

``` r

library(severus)

config <- sev_config(geeProject = "my-project")
sev_connect(config)
```

The browser opens **twice**: once for Google Drive and once for Earth
Engine. Each time:

1.  Choose the Google account of your project.
2.  **Tick all the boxes** in the list of permissions. If the one of
    Google Drive is not ticked, the results cannot be downloaded.
3.  Go back to R when the page says that you can close it.

You write your password only on Google’s pages, never in R or in
`severus`. The logins are saved on your computer, so the next time
`sev_connect(config)` is enough.

The login lasts until you remove it, or do not use it for six months.
Organisations can set shorter times.

> **R on a server, or scripts that run without you?** The browser and R
> are then on different computers, and you need another login: see
> [Servers, scripts and other ways to log
> in](https://joaogoncalves.cc/severus/articles/servers.md).

### Log in again

Google asks for a new login from time to time. Nothing of your work is
lost: settings, jobs and files stay as they are.

- **In R**, use `sev_connect(config)`. It sees the problem and opens the
  browser.
- **In the app**, a window opens with the button **Sign in to Google**.
  It opens a tab in your browser; choose your account, allow access, and
  come back to the app, which connects by itself. Then repeat what you
  were doing. If R is on a server, the window gives the lines to run in
  R instead, because the login needs a code that is copied to R.

### More than one Google account

Give each login a name. The name is only a label on your computer:

``` r

config <- sev_config(geeProject = "my-project", geeUser = "work")
sev_connect(config)
```

More: [Earth Engine
authentication](https://developers.google.com/earth-engine/guides/auth)
and [googledrive](https://googledrive.tidyverse.org).

## 6. Check

``` r

sev_setup(config)
```

It says what is ready and how to fix the rest. At this point, only the
burned area dataset should be missing: you add it in the next guide.

To test the connection:

``` r

rgee::ee$String("Earth Engine works")$getInfo()
```

That is all. Go on with [Get
started](https://joaogoncalves.cc/severus/articles/severus.md), in R, or
with [the app](https://joaogoncalves.cc/severus/articles/app.md).

## Google Drive

Earth Engine leaves the results in a folder of your Google Drive, and
`severus` downloads them to your computer. The folder is called
`severus`, and is made when it is needed. Choose another name with
`driveFolder` in
[`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

- **Space.** The 15 GB of a free account are shared with Gmail and
  Google Photos. If Drive is full, exports fail.
- **Cleaning.** `sev_job_run(removeRemote = TRUE)` moves files to the
  bin of Google Drive after they are downloaded. Files in the bin still
  use space until you empty it.
- **One fire.**
  [`sev_monitor_fire()`](https://joaogoncalves.cc/severus/reference/sev_monitor_fire.md)
  gets the images directly and does not use Google Drive.

## Optional: quota used this month

[`sev_eecu_usage()`](https://joaogoncalves.cc/severus/reference/sev_eecu_usage.md)
and the app read this from Google Cloud Monitoring. In most projects it
works without preparation, because the [Monitoring
API](https://console.cloud.google.com/apis/library/monitoring.googleapis.com)
is enabled in new ones. Write the quota of your plan in the settings to
get warnings:

``` r

config <- sev_config(geeProject = "my-project", eecuQuota = 150)
sev_eecu_usage(config)
```

You can also see it in the [Metrics
Explorer](https://console.cloud.google.com/monitoring/metrics-explorer).
More: [Monitoring
usage](https://developers.google.com/earth-engine/guides/monitoring_usage).

## Optional: Google Cloud Storage

Use it if Google Drive is too small, or if a team shares the results.
Google Drive is the default, and has been tested much more.

1.  Add a [billing account](https://console.cloud.google.com/billing) to
    the project. This needs a bank card. Google charges for the files
    that are stored and downloaded: see the
    [prices](https://cloud.google.com/storage/pricing), and set a
    [budget
    alert](https://docs.cloud.google.com/billing/docs/how-to/budgets).
2.  [Create a bucket](https://console.cloud.google.com/storage/browser).
    Keep **Prevent public access** on and choose **Uniform** access. The
    name of a bucket is unique in the world and can be seen by others,
    so do not put personal details in it.
3.  Add a rule that [deletes old
    files](https://docs.cloud.google.com/storage/docs/lifecycle), for
    example after 30 days.
4.  Write it in the settings:

``` r

config <- sev_config(geeProject = "my-project", storage = "gcs", bucket = "my-bucket")
```

> **You do not need a service account key.** Older guides for `rgee` ask
> for a key file (JSON) to use Google Cloud Storage. `severus` uses your
> Earth Engine login instead.

More: [Create
buckets](https://docs.cloud.google.com/storage/docs/creating-buckets).

## Working in a project of another person

The owner gives you these roles in
[IAM](https://console.cloud.google.com/iam-admin/iam):

| To | Role |
|----|----|
| Use the project | Service Usage Consumer |
| Calculate, export and save assets | Earth Engine Resource Writer |
| See the quota used | Monitoring Viewer |
| Use a bucket | Storage Object Admin, only in that bucket |

More: [Earth Engine access
control](https://developers.google.com/earth-engine/guides/access_control).

## Keep your account safe

- **Logins are like passwords.** They are in the folder
  `.config/earthengine` of your user folder. Who has these files can use
  your Google Drive and your projects. Do not copy, send or synchronise
  them.
- **Never share a login code**, even if someone sends you a link that
  asks for one.
- **Look at pictures before you share them.** Screenshots of Google
  pages often show your e-mail, project ID or a login code.
- **`severus.yml` has your project ID.** It is not a password, but keep
  it out of public repositories. If you use git, add this to
  `.gitignore`:

``` text
severus.yml
.Renviron
*.sqlite*
work/
```

- **Avoid service account keys.** They are files that work without a
  password and do not expire by themselves. Google [recommends other
  ways](https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys).
  If you need one, see [Service
  accounts](https://joaogoncalves.cc/severus/articles/servers.html#service-accounts),
  and delete it in Google Cloud if it was ever shared.
- **Do not open the app to other computers.** Who opens it can use your
  account.

To remove the logins from a computer:

``` r

rgee::ee_clean_user_credentials()
```

Add `user = "work"` if you gave the login a name. To cancel the access
itself, for example if you lost the computer, remove Earth Engine and
Tidyverse API Packages from [the apps linked to your
account](https://myaccount.google.com/linkedapps).

## If something fails

Start with `sev_setup(config)`. Then look for the message here:

| Message or problem | What to do |
|----|----|
| Python is not found | Restart R after [`rgee::ee_install()`](https://r-spatial.github.io/rgee/reference/ee_install.html). If it is still not found, see step 4 |
| Miniconda cannot be installed in a path with spaces | Run `Sys.setenv(RETICULATE_MINICONDA_PATH = "C:/miniconda")` before `install_miniconda()`, and add `RETICULATE_MINICONDA_PATH=C:/miniconda` to your `.Renviron` |
| The project is not registered | Do step 2 again, with the same account and project |
| The API has not been used in this project, or it is disabled | Enable it (step 2), and wait a few minutes |
| You do not have permission to use the project | Check the project ID. If the project is not yours, ask for the roles above |
| The login has expired | [Log in again](#log-in-again) |
| *Google paused Earth Engine for the project … until you confirm again that its use is noncommercial* | Open the address in the message, sign in with the account that owns the project, answer the questions, and connect again after a few minutes. Google asks this from time to time of projects without a paid plan |
| Google Drive has no permission to see or change files | Run [`rgee::ee_clean_user_credentials()`](https://r-spatial.github.io/rgee/reference/ee_clean_user_credentials.html), connect again, and tick all the boxes |
| The browser cannot open a page of `localhost`, or R waits and nothing happens | R is probably on another computer. Restart R and use `sev_connect(config, auth_mode = "notebook")` |
| Google blocks the login of a work account | Your organisation does not allow it: ask your IT support, or use a personal account |
| An export fails because there is no space | Empty the bin of Google Drive, or use another account or a bucket |

If it is not here, [open an
issue](https://github.com/joaofgoncalves/severus/issues). Remove your
e-mail and project ID from the text first.
