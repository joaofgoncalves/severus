# Nothing here connects to Google: the answers of Google are replaced.

# A computer with only these variables
on_computer <- function(..., linux = FALSE){
  vars <- c("RSTUDIO_PROGRAM_MODE", "POSITRON_MODE", "RS_SERVER_URL", "SSH_CONNECTION", "SSH_TTY",
            "COLAB_RELEASE_TAG", "CODESPACES", "DISPLAY", "WAYLAND_DISPLAY")
  set  <- c(...)
  withr::local_envvar(replace(stats::setNames(rep(NA_character_, length(vars)), vars), names(set), set))
  local_mocked_bindings(sev_is_linux = function() linux)
  sev_login_mode()
}

# Connect with a login in this state. Gives the arguments sent to rgee.
connect_with <- function(state, ..., person = TRUE, app = FALSE, config = sev_config(geeProject = "my-project")){
  sent <- NULL
  local_mocked_bindings(ee_Initialize = function(...) sent <<- list(...), .package = "rgee")
  local_mocked_bindings(sev_login_state = function(user) state, sev_can_login = function() person, sev_in_app = function() app,
                        sev_login_path = function(user = NULL) file.path(tempdir(), user %||% "", "credentials"),
                        sev_login_mode = function() "localhost")
  suppressMessages(sev_connect(config, ..., quiet = TRUE))
  sent
}

test_that("the login without a code is the default, but not on computers without a browser", {
  expect_equal(on_computer(), "localhost")
  expect_equal(on_computer(RSTUDIO_PROGRAM_MODE = "desktop"), "localhost")
  expect_equal(on_computer(DISPLAY = ":0", linux = TRUE), "localhost")
  expect_equal(on_computer(WAYLAND_DISPLAY = "wayland-0", linux = TRUE), "localhost")

  expect_equal(on_computer(RSTUDIO_PROGRAM_MODE = "server", DISPLAY = ":0", linux = TRUE), "notebook")
  expect_equal(on_computer(POSITRON_MODE = "server"), "notebook")
  expect_equal(on_computer(RS_SERVER_URL = "https://server"), "notebook")
  expect_equal(on_computer(SSH_CONNECTION = "10.0.0.1 1 10.0.0.2 22"), "notebook")
  expect_equal(on_computer(COLAB_RELEASE_TAG = "release"), "notebook")
  expect_equal(on_computer(linux = TRUE), "notebook")
})

test_that("the default login is sent to rgee, and another one can be chosen", {
  sent <- connect_with("ok")
  expect_equal(sent[c("auth_mode", "project", "drive")], list(auth_mode = "localhost", project = "my-project", drive = TRUE))
  expect_equal(connect_with("missing", auth_mode = "notebook")$auth_mode, "notebook")
  # Without internet, the reason comes from the connection itself
  expect_equal(connect_with("unknown", person = FALSE)$project, "my-project")
})

test_that("Google Drive is only asked for when it is used", {
  gcs <- sev_config(geeProject = "my-project", storage = "gcs", bucket = "my-bucket")
  expect_false(connect_with("ok", config = gcs)$drive)
  expect_false(connect_with("ok", drive = FALSE)$drive)
})

test_that("an expired login is replaced when there is a person, and only that one", {
  file  <- file.path(tempdir(), "work", "credentials")
  other <- file.path(tempdir(), "credentials")
  dir.create(dirname(file), showWarnings = FALSE)
  withr::defer(unlink(c(dirname(file), other), recursive = TRUE))
  work  <- sev_config(geeProject = "my-project", geeUser = "work")

  writeLines("{}", file); writeLines("{}", other)
  connect_with("ok", config = work)
  expect_true(file.exists(file))
  # Without a person, nothing is removed
  expect_error(connect_with("expired", person = FALSE, config = work), "has expired")
  expect_true(file.exists(file))

  expect_equal(connect_with("expired", config = work)$user, "work")
  expect_false(file.exists(file))
  expect_true(file.exists(other))
})

test_that("nothing waits for a login when there is nobody to answer", {
  expect_error(connect_with("expired", person = FALSE), "has expired. Run sev_connect\\(\\) in the R console")
  expect_error(connect_with("missing", person = FALSE), "no saved Earth Engine login")
  expect_error(connect_with("expired", person = FALSE, app = TRUE), "Sign in to Google again, in the window that opened")
  expect_s3_class(tryCatch(connect_with("expired", person = FALSE, app = TRUE), error = function(e) e), "sev_login")

  local_mocked_bindings(sev_in_app = function() TRUE)
  expect_false(sev_can_login())
  if(!interactive()){
    local_mocked_bindings(sev_in_app = function() FALSE)
    expect_false(sev_can_login())
  }
})

test_that("a service account connects without the login of a person", {
  sent <- NULL
  local_mocked_bindings(ee_Initialize = function(...) stop("rgee must not be used"), .package = "rgee")
  local_mocked_bindings(ee = list(Initialize = function(...) sent <<- list(...)),
                        sev_login_state = function(...) stop("no login is needed"))
  gcs <- sev_config(geeProject = "my-project", storage = "gcs", bucket = "my-bucket")
  expect_message(sev_connect(gcs, credentials = list("account")), "service account")
  expect_equal(sent, list(credentials = list("account"), project = "my-project"))
  expect_error(sev_connect(sev_config(geeProject = "my-project"), credentials = list("account")), "storage = \"gcs\"")

  local_mocked_bindings(ee = list(Initialize = function(...) stop("ee.ee_exception.EEException: not registered")))
  expect_error(sev_connect(gcs, credentials = list("account")), "'my-project'. not registered")
})

test_that("the state of a saved login is known", {
  local_offline_ee()
  dir  <- withr::local_tempdir()
  py   <- reticulate::py_run_string("
from google.oauth2 import credentials as _c
from google.auth import exceptions as _e
import ee as _ee
real = (_c.Credentials.refresh, _ee.oauth.get_credentials_path, _ee.data.get_persistent_credentials)
seen = []
def answer(kind, path):
    def refresh(self, request):
        seen.append(self.client_id)
        if kind == 'expired': raise _e.RefreshError('invalid_grant: Token has been expired or revoked.')
        if kind == 'busy': raise _e.RefreshError('server', retryable=True)
        if kind == 'offline': raise _e.TransportError('no internet')
    def nothing(): raise _ee.EEException('Please authorize access')
    _c.Credentials.refresh = refresh
    _ee.oauth.get_credentials_path = lambda: path
    _ee.data.get_persistent_credentials = nothing if kind != 'cloud' else (lambda: 'account')
def restore():
    _c.Credentials.refresh, _ee.oauth.get_credentials_path, _ee.data.get_persistent_credentials = real
", local = FALSE)
  withr::defer(py$restore())

  main <- file.path(dir, "credentials")
  dir.create(file.path(dir, "work"))
  state <- function(kind, user = NULL){ py$answer(kind, main); sev_login_state(user) }

  # No file: only the login of a Google Cloud computer can work
  expect_equal(state("ok"), "missing")
  expect_equal(state("cloud"), "ok")
  expect_equal(state("cloud", "work"), "missing")

  writeLines('{"refresh_token": "a", "client_id": "own"}', main)
  expect_equal(state("ok"), "ok")
  expect_equal(state("expired"), "expired")
  expect_equal(state("busy"), "unknown")
  expect_equal(state("offline"), "unknown")
  expect_true("own" %in% unlist(py$seen))

  # Each name has its own login
  expect_equal(state("ok", "work"), "missing")
  writeLines('{"refresh_token": "b"}', file.path(dir, "work", "credentials"))
  expect_equal(state("ok", "work"), "ok")
  expect_equal(normalizePath(sev_login_path("work"), "/"), normalizePath(file.path(dir, "work", "credentials"), "/"))
})

test_that("requests to Google use the login of the session", {
  local_offline_ee()
  cred <- function(token) list(token = token, valid = TRUE, refresh = function(...) NULL)
  fake <- function(session) list(data = list(`_get_state` = function() list(credentials = session),
                                             get_persistent_credentials = function() cred("saved")))
  token <- function(session){
    local_mocked_bindings(import = function(...) fake(session), .package = "reticulate")
    sev_google_token()
  }
  expect_equal(token(cred("service account")), "service account")
  expect_equal(token(NULL), "saved")
})

test_that("a login is renewed with the browser, and kept under its name", {
  dir  <- withr::local_tempdir()
  main <- file.path(dir, "credentials")
  done <- 0
  local_mocked_bindings(sev_use_python = function() NULL,
                        sev_login_browser = function(){ done <<- done + 1; writeLines("new", main) },
                        sev_login_path = function(user = NULL) if(is.null(user)) main else file.path(dir, user, "credentials"),
                        sev_login_state = function(user = NULL) if(file.exists(if(is.null(user)) main else file.path(dir, user, "credentials"))) "ok" else "missing")
  expect_true(sev_login_renew("work"))
  expect_equal(readLines(file.path(dir, "work", "credentials")), "new")
  expect_equal(done, 1)

  local_mocked_bindings(sev_login_state = function(user = NULL) "expired")
  expect_error(sev_login_renew(), "did not confirm")
})

test_that("a project that must confirm its noncommercial use gets the steps to do it", {
  raw <- paste0("ee.ee_exception.EEException: Project my-project-123 noncommercial Earth Engine access has expired. Visit ",
                "https://console.cloud.google.com/earth-engine/configuration/register?project=my-project-123 to reverify your project's ",
                "noncommercial eligibility or change to commercial access. See https://developers.google.com/earth-engine/guides/access#verification ",
                "for more details. Run \033]8;;rstudio:run:reticulate::py_last_error()\a`reticulate::py_last_error()`\033]8;;\a for details.")
  text <- sev_google_reason(raw)
  expect_match(text, "^Google paused Earth Engine for the project my-project-123 until you confirm")
  expect_match(text, "\\(1\\) Open https://console.cloud.google.com/earth-engine/configuration/register\\?project=my-project-123 .*\\(2\\).*\\(3\\)")
  expect_no_match(text, "reticulate|EEException")
  expect_match(sev_app_text(paste("Could not connect to Google with project 'my-project-123'.", raw)), "^Google paused Earth Engine for the project my-project-123")

  # Other reasons stay as Google wrote them, without the advice of reticulate
  expect_equal(sev_google_reason("ee.ee_exception.EEException: Not signed up. Run `reticulate::py_last_error()` for details."), "Not signed up.")
})
