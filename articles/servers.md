# Servers, scripts and other ways to log in

> **If R is on your own computer, you do not need this guide:**
> [`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md)
> opens the browser, and that is all.

Read it if R is on a server, if your scripts run without you, or if your
organisation has its own rules to log in.

First do the steps of [Set up Earth Engine, rgee and Google
Drive](https://joaogoncalves.cc/severus/articles/setup.md). Python and
the packages must be installed on the computer where R runs.

## Which login do I need?

| Where R runs | What to use | Lasts |
|----|----|----|
| Your own computer | Nothing to choose. The default is `"localhost"` | Until you remove it, or do not use it for six months |
| RStudio Server, Posit Workbench, Positron Server, Colab | Nothing to choose. The default there is `"notebook"` | **7 days** |
| A server, for weeks or months | `"localhost"` [through SSH](#a-login-that-lasts-on-a-server) | As on your own computer |
| Scheduled scripts, with your account | The login that you saved [on that computer](#scripts-that-run-without-you) | As above |
| Scripts that do not depend on a person | A [service account](#service-accounts), with Google Cloud Storage | Until it is removed |

Organisations can set shorter times for their accounts.

## How the login is chosen

With `"localhost"`, Google sends the answer to an address of your own
computer, where R is waiting. If R is on another computer, the answer
does not arrive.
[`sev_connect()`](https://joaogoncalves.cc/severus/reference/sev_connect.md)
uses `"notebook"` when it sees a server: RStudio Server, Posit
Workbench, Positron Server, Colab, an SSH session, or Linux without a
screen. In that mode, you copy a code from the browser to R.

You can always choose:

``` r

library(severus)

config <- sev_config(geeProject = "my-project")
sev_connect(config, auth_mode = "notebook")
```

With `"notebook"`, a page called *Notebook Authenticator* asks for a
project. Choose yours: you must be its owner or editor. Google then says
that it has not verified the app. This is expected, because the “app”
belongs to your own project. Continue only if you started the login
yourself.

If you use the Google Cloud command line, `auth_mode = "gcloud"` logs in
with it. More: [Earth Engine
authentication](https://developers.google.com/earth-engine/guides/auth).

## A login that lasts, on a server

If you can enter the server with SSH, the answer of Google can go
through that connection.

1.  On your computer, connect with a tunnel for port 8085, and keep it
    open:

``` text
ssh -L 8085:localhost:8085 user@server
```

2.  In R **on the server** (also in RStudio Server):

``` r

sev_connect(config, auth_mode = "localhost")
```

3.  R writes a long address. Open it in the browser of **your
    computer**, and log in. The answer goes through the tunnel to R.

You do this once. After that, `sev_connect(config)` uses the saved login
and the tunnel is not needed. If port 8085 is taken, use another one in
both places, for example `auth_mode = "localhost:8086"`.

### Google Drive on a server

Google Drive has its own login. RStudio Server, Posit Workbench,
Positron Server and Colab ask for a code by themselves. In an SSH
session, run this before you connect for the first time, and add it to
the `.Rprofile` file of the server:

``` r

options(gargle_oob_default = TRUE)
```

With Google Cloud Storage, this login is not needed. More:
[non-interactive use of
gargle](https://gargle.r-lib.org/articles/non-interactive-auth.html),
the package behind `googledrive`.

## Scripts that run without you

This is for cron, the Windows Task Scheduler, or the queue of a cluster.

1.  Log in once with `sev_connect(config)`, on the same computer and
    with the **same user** that will run the script. Avoid `"notebook"`:
    it stops working after 7 days.
2.  Prepare the jobs, in R or in the app, and save the settings with
    [`sev_config_write()`](https://joaogoncalves.cc/severus/reference/sev_config_read.md).
3.  Run a script like this one:

``` r

library(severus)

config <- sev_config_read("/path/to/project/severus.yml")
sev_job_run(config = config)
```

- **Expired logins.** In the app, a window says what to do: on a server
  it gives the lines to run in R, because the code has to be copied
  there. A script never waits for a login. It stops with *The Earth
  Engine login has expired*. Log in again and run it again: it continues
  where it stopped, and nothing is paid for twice.
- **One at a time.** Only one process can run the jobs of a project
  folder. Another one stops at once, so a script that starts every hour
  is safe.
- **Python.** Schedulers may not read your `.Renviron` file. If Python
  is not found, set `RETICULATE_PYTHON` in the script, before
  [`library(severus)`](https://github.com/joaofgoncalves/severus).
- **Clusters.** The computer that runs the script needs internet. It
  does little work, because images are calculated at Google, so one core
  is enough.

## Service accounts

A service account belongs to a project, not to a person. Use it when the
work must go on without anybody’s login. It is more work to prepare, and
this way has been tested much less than the others: start with one small
job.

It cannot use your Google Drive, so it needs a [bucket in Google Cloud
Storage](https://joaogoncalves.cc/severus/articles/setup.html#optional-google-cloud-storage).

1.  [Create the service
    account](https://docs.cloud.google.com/iam/docs/service-accounts-create)
    in your project.
2.  Give it only these roles: *Service Usage Consumer*, *Earth Engine
    Resource Writer*, *Storage Object Admin* in the bucket and, to see
    the quota, *Monitoring Viewer*.
3.  If your fires are in a private asset, share it with the e-mail of
    the service account.

### On a computer of Google Cloud

[Attach the service
account](https://docs.cloud.google.com/compute/docs/access/create-enable-service-accounts-for-instances)
to the computer. There is no key to protect, and Earth Engine finds the
account by itself:

``` r

config <- sev_config(geeProject = "my-project", storage = "gcs", bucket = "my-bucket")
sev_connect(config)
```

### On another computer

You need a key file.

> **Who has this file has the account**, so Google recommends [other
> ways](https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys)
> when they are possible.

Keep it outside the project folder, readable only by the user that runs
the script, and give its location in an environment variable:

``` r

account <- rgee::ee$ServiceAccountCredentials(key_file = Sys.getenv("SEV_KEY_FILE"))

sev_connect(config, credentials = account)
sev_job_run(config = config)
```

The account is used only in this R session.
[`sev_job_run_background()`](https://joaogoncalves.cc/severus/reference/sev_job_run_background.md)
and the app start their own connection, with a saved login, so they
cannot use it.

More: [Service accounts in Earth
Engine](https://developers.google.com/earth-engine/guides/service_account).

## Several people on one server

- Each person uses their own system user and their own login. Never
  share one.
- Logins are in `~/.config/earthengine`. Make sure that only you can
  read them:

``` text
chmod 700 ~/.config/earthengine
```

- People can work in the same Google Cloud project, with [these
  roles](https://joaogoncalves.cc/severus/articles/setup.html#working-in-a-project-of-another-person).
  They share its monthly quota.

## Containers

> **Never put a login or a key in an image:** everyone who gets the
> image gets the account.

Give the folder when the container starts, for example with
`docker run -v`, and keep it only on the server.

A container without a screen uses `"notebook"` by default. If the login
is already in the folder, nothing is asked.
