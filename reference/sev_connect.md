# Connect to Google Earth Engine

Starts an Earth Engine session, with access to Google Drive if it is
needed, using the project in the settings. The first time, the browser
opens to log in.

## Usage

``` r
sev_connect(
  config = sev_config_get(),
  drive = config$storage == "drive",
  quiet = FALSE,
  ...
)
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

- drive:

  Also connect to Google Drive? By default, when results are exported to
  it.

- quiet:

  Do not print a message when the connection is ready?

- ...:

  Other arguments for
  [`rgee::ee_Initialize()`](https://r-spatial.github.io/rgee/reference/ee_Initialize.html):

  - `auth_mode`: how to log in to Earth Engine. See Details.

  - `credentials`: a service account, to work without the login of a
    person.

## Value

`TRUE`, invisibly.

## Details

Logins are saved on this computer. A new one is only needed if there is
none, or if it has expired. Without a person to log in (in a script or
in the background), the function stops and says so. The app opens a
window to sign in to Google again.

There are three ways to log in:

- `"localhost"`: the browser sends the answer to R. It needs both on the
  same computer. It is the default there, because there is nothing to
  copy and it does not expire after some days.

- `"notebook"`: a code is copied from the browser to R. It works when R
  is on another computer, and is the default in RStudio Server, Positron
  Server, Colab, SSH sessions and Linux without a screen. **It expires
  after 7 days.**

- `"gcloud"`: uses the Google Cloud command line, if you have it.

The guide [Servers, scripts and other ways to log
in](https://joaogoncalves.cc/severus/articles/servers.html) explains
when to choose another one, and how to work on servers, in scheduled
scripts and with service accounts.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_connect(sev_config(geeProject = "my-project"))

# Copy a code from the browser of another computer
sev_connect(sev_config(geeProject = "my-project"), auth_mode = "notebook")
} # }
```
