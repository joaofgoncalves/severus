
## ----------------------------------------------------------------------------------- ##
## SETUP AND CONNECTION ----
## ----------------------------------------------------------------------------------- ##


#' Check that this computer is ready
#'
#' Checks what the package needs to work with Google Earth Engine and says how to
#' fix what is missing. It does not connect to Google or change anything. All the steps are
#' in the guide [Set up Earth Engine, rgee and Google Drive](https://joaogoncalves.cc/severus/articles/setup.html).
#'
#' @param config Settings created with [sev_config()].
#' @param quiet Return the results without printing them?
#'
#' @return A data frame with one row per check: `check`, `ok` and `detail`,
#' invisibly.
#'
#' @examples
#' \dontrun{
#' sev_setup()
#' }
#'
#' @export
#'

sev_setup <- function(config = sev_config_get(), quiet = FALSE){

  py  <- sev_python_status()
  out <- sev_setup_table(config, py)

  if(!quiet){
    for(i in seq_len(nrow(out))){
      # The text is passed as a value, so paths with braces print correctly
      txt <- paste0(out$check[i], ": ", out$detail[i])
      if(out$ok[i]) cli::cli_alert_success("{txt}") else cli::cli_alert_danger("{txt}")
    }
  }
  attr(out, "logins") <- py$logins
  return(invisible(out))
}


# The checks, from what is known about Python: finding that takes some seconds
sev_setup_table <- function(config, py){

  checks <- list(

    list("Python", py$python,
         if(py$python) py$python_path else
           "Not found. Run rgee::ee_install() or set the RETICULATE_PYTHON variable."),

    list("Earth Engine for Python", py$ee,
         if(py$ee) paste("Version", py$ee_version) else
           "Not found. Run rgee::ee_install()."),

    list("Earth Engine login", py$login && sev_login_ok(config$geeUser, py$logins),
         if(!py$login) "No saved login. Run sev_connect()." else
           if(!sev_login_ok(config$geeUser, py$logins)) sev_login_text(config$geeUser, py$logins) else
             paste0("Saved login found", if(!is.null(config$geeUser)) paste0(": ", config$geeUser), " (not tested)")),

    if(identical(config$storage, "gcs")){
      list("Google Cloud Storage", sev_has_package("httr2") && !is.null(config$bucket),
           if(!sev_has_package("httr2")) "Run install.packages(\"httr2\")." else
             if(is.null(config$bucket)) "Set bucket in sev_config()." else paste("Exports go to the bucket", config$bucket, "(not tested)"))
    }else{
      list("Google Drive support", sev_has_package("googledrive"),
           if(sev_has_package("googledrive")) "Package googledrive is installed" else
             "Run install.packages(\"googledrive\").")
    },

    list("Google Cloud project", !is.null(config$geeProject),
         if(!is.null(config$geeProject)) config$geeProject else
           "Set geeProject in sev_config()."),

    list("Burned area dataset", length(config$datasets) > 0,
         if(length(config$datasets) > 0) paste(names(config$datasets), collapse = ", ") else
           "Add one with sev_config(datasets = sev_dataset(...))."),

    list("Project folder", dir.exists(config$projectDir),
         if(dir.exists(config$projectDir)) normalizePath(config$projectDir, winslash = "/") else
           paste("Folder does not exist:", config$projectDir))
  )

  data.frame(
    check  = vapply(checks, function(x) x[[1]], character(1)),
    ok     = vapply(checks, function(x) isTRUE(x[[2]]), logical(1)),
    detail = vapply(checks, function(x) as.character(x[[3]]), character(1))
  )
}


#' Connect to Google Earth Engine
#'
#' Starts an Earth Engine session, with access to Google Drive if it is needed, using the
#' project in the settings. The first time, the browser opens to log in.
#'
#' @param config Settings created with [sev_config()].
#' @param drive Also connect to Google Drive? By default, when results are exported to it.
#' @param quiet Do not print a message when the connection is ready?
#' @param ... Other arguments for [rgee::ee_Initialize()]:
#' * `auth_mode`: how to log in to Earth Engine. See Details.
#' * `credentials`: a service account, to work without the login of a person.
#'
#' @return `TRUE`, invisibly.
#'
#' @details
#' Logins are saved on this computer. A new one is only needed if there is none, or if it has
#' expired. Without a person to log in (in a script or in the background), the function stops
#' and says so. The app opens a window to sign in to Google again.
#'
#' There are three ways to log in:
#' * `"localhost"`: the browser sends the answer to R. It needs both on the same computer. It is
#'   the default there, because there is nothing to copy and it does not expire after some days.
#' * `"notebook"`: a code is copied from the browser to R. It works when R is on another
#'   computer, and is the default in RStudio Server, Positron Server, Colab, SSH sessions and
#'   Linux without a screen. **It expires after 7 days.**
#' * `"gcloud"`: uses the Google Cloud command line, if you have it.
#'
#' The guide [Servers, scripts and other ways to log in](https://joaogoncalves.cc/severus/articles/servers.html)
#' explains when to choose another one, and how to work on servers, in scheduled scripts and
#' with service accounts.
#'
#' @examples
#' \dontrun{
#' sev_connect(sev_config(geeProject = "my-project"))
#'
#' # Copy a code from the browser of another computer
#' sev_connect(sev_config(geeProject = "my-project"), auth_mode = "notebook")
#' }
#'
#' @export
#'

sev_connect <- function(config = sev_config_get(), drive = config$storage == "drive", quiet = FALSE, ...){

  args    <- list(...)
  account <- !is.null(args$credentials) && !is.character(args$credentials)

  if(account && drive){
    stop("Google Drive needs the login of a person. With credentials, use storage = \"gcs\" in sev_config(), ",
         "or drive = FALSE.", call. = FALSE)
  }
  if(!account){
    if(is.null(args$auth_mode)) args$auth_mode <- sev_login_mode()
    sev_login_check(config$geeUser, args$auth_mode)
  }

  tryCatch(
    if(account){
      # rgee would also ask for the login of a person
      ee$Initialize(credentials = args$credentials, project = config$geeProject)
    }else{
      do.call(rgee::ee_Initialize, c(list(user    = config$geeUser,
                                          project = config$geeProject,
                                          drive   = drive,
                                          quiet   = TRUE), args))   # its text shows an asset as if it were the account
    },
    error = function(e){
      # rgee hides the reason when Earth Engine refuses the connection
      why <- if(!account) tryCatch({ ee$Initialize(project = config$geeProject); NULL }, error = function(e2) conditionMessage(e2))
      stop("Could not connect to Google", if(!is.null(config$geeProject)) paste0(" with project '", config$geeProject, "'"),
           ". ", sev_google_reason((why %||% conditionMessage(e))[1]), call. = FALSE)
    })

  if(!quiet){
    txt <- paste0("Connected to Google Earth Engine",
                  if(!is.null(config$geeProject)) paste0(", project ", config$geeProject),
                  if(account) ", with a service account" else
                    if(!is.null(config$geeUser)) paste0(", with the saved login ", config$geeUser))
    cli::cli_alert_success("{txt}")
  }
  return(invisible(TRUE))
}


## ----------------------------------------------------------------------------------- ##
## INTERNAL HELPERS ----
## ----------------------------------------------------------------------------------- ##


# The reason that Earth Engine gives for a refusal, without the names of Python and the advice
# of reticulate. What Google asks the person to do is said in order.
sev_google_reason <- function(text){

  text <- sub("\\s*Run \\S*reticulate::py_last_error.*$", "", sub("^[A-Za-z._]*EEException: ", "", text))

  # Projects without a paid plan confirm from time to time that their use is noncommercial
  if(grepl("noncommercial Earth Engine access has expired", text)){
    project <- sub("^.*Project (\\S+) noncommercial.*$", "\\1", text)
    text <- paste0("Google paused Earth Engine for the project ", project, " until you confirm again that its use is noncommercial. ",
                   "(1) Open https://console.cloud.google.com/earth-engine/configuration/register?project=", project,
                   " and sign in with the Google account that owns the project. ",
                   "(2) Answer the questions and confirm. (3) Wait a few minutes and connect again. ",
                   "Your settings, jobs, files and login are not affected.")
  }
  return(text)
}


sev_has_package <- function(x) requireNamespace(x, quietly = TRUE)


# rgee::ee_install() saves Python with a name that reticulate does not read. rgee changes it
# too, but only when it connects.
sev_use_python <- function(){
  saved <- Sys.getenv("EARTHENGINE_PYTHON")
  if(nzchar(saved)) Sys.setenv(RETICULATE_PYTHON = saved)
}


# How to log in to Earth Engine. "localhost" needs R and the browser on the same computer: on
# another one, it would wait for ever.
sev_login_mode <- function(){

  is_set <- function(...) any(nzchar(Sys.getenv(c(...))))

  remote <- Sys.getenv("RSTUDIO_PROGRAM_MODE") == "server" ||
    Sys.getenv("POSITRON_MODE") == "server" ||
    is_set("RS_SERVER_URL", "SSH_CONNECTION", "SSH_TTY", "COLAB_RELEASE_TAG", "CODESPACES") ||
    (sev_is_linux() && !is_set("DISPLAY", "WAYLAND_DISPLAY"))

  if(remote) "notebook" else "localhost"
}

sev_is_linux <- function() Sys.info()[["sysname"]] == "Linux"


# Is there a person who can log in now? Not in scripts and other processes. In the app, a login
# would wait in the console and stop the page.
sev_can_login <- function() interactive() && !sev_in_app()
sev_in_app    <- function() isNamespaceLoaded("shiny") && shiny::isRunning()


# Stop, or prepare a new login, if the saved one does not work. rgee does it by itself, but
# always with the login of 7 days, and also when there is nobody to answer.
sev_login_check <- function(user, mode){

  state <- sev_login_state(user)
  if(state %in% c("ok", "unknown")) return(invisible(state))

  what <- if(state == "expired") "The Earth Engine login has expired." else "There is no saved Earth Engine login."
  if(!sev_can_login()){
    sev_login_stop(paste(what, if(sev_in_app()) SEV_LOGIN_IN_APP else
      "Run sev_connect() in the R console, where the browser can open for you to sign in, and try again."))
  }

  if(state == "expired") unlink(sev_login_path(user))
  txt <- paste(what, if(mode == "notebook") "Log in, and copy the code to R. This login lasts 7 days." else "Log in with the browser.")
  cli::cli_alert_info("{txt}")
  return(invisible(state))
}


# An error that the app answers with its window to sign in
sev_login_stop <- function(text){
  stop(structure(class = c("sev_login", "error", "condition"), list(message = text, call = NULL)))
}

SEV_LOGIN_IN_APP <- "Sign in to Google again, in the window that opened: nothing of your work is lost."


# A new login without the console, for the app: the browser opens and sends the answer, so there
# is nothing to type. Only where R and the browser are on the same computer. Run in another R
# process, because it waits for the person.
sev_login_renew <- function(user = NULL){

  sev_use_python()
  sev_login_browser()

  # rgee keeps one login for each name, next to the main one
  if(!is.null(user)){
    dir.create(dirname(sev_login_path(user)), showWarnings = FALSE, recursive = TRUE)
    file.copy(sev_login_path(), sev_login_path(user), overwrite = TRUE)
  }
  if(sev_login_state(user) != "ok") stop("Google did not confirm the new login.", call. = FALSE)
  return(invisible(TRUE))
}

sev_login_browser <- function() reticulate::import("ee")$Authenticate(auth_mode = "localhost", force = TRUE)


sev_login_path <- function(user = NULL){
  main <- reticulate::py_to_r(reticulate::import("ee", convert = FALSE)$oauth$get_credentials_path())
  if(is.null(user)) main else file.path(dirname(main), user, "credentials")
}


# Does the saved login still work? "ok", "missing", "expired", or "unknown" if it could not be
# tested, for example without internet. The login never leaves Python.
sev_login_state <- function(user = NULL){
  sev_use_python()
  tryCatch({
    py <- reticulate::py_run_string(SEV_LOGIN_CODE, local = TRUE, convert = FALSE)
    reticulate::py_to_r(py[["login_state"]](sev_login_path(user), is.null(user)))
  }, error = function(e) "unknown")
}

SEV_LOGIN_CODE <- "
def login_state(path, any_login):
    import json, os, ee
    from google.auth import exceptions
    from google.auth.transport.requests import Request
    from google.oauth2.credentials import Credentials
    saved = {}
    if os.path.exists(path):
        with open(path) as f:
            saved = json.load(f)
    try:
        if saved.get('refresh_token'):
            Credentials(None, refresh_token=saved['refresh_token'], token_uri=ee.oauth.TOKEN_URI,
                        client_id=saved.get('client_id', ee.oauth.CLIENT_ID),
                        client_secret=saved.get('client_secret', ee.oauth.CLIENT_SECRET),
                        scopes=saved.get('scopes', ee.oauth.SCOPES)).refresh(Request())
        elif any_login:
            # Google Cloud computers and gcloud have their own login
            ee.data.get_persistent_credentials()
        else:
            return 'missing'
    except ee.EEException:
        return 'missing'
    except exceptions.RefreshError as e:
        return 'unknown' if getattr(e, 'retryable', False) else 'expired'
    except exceptions.GoogleAuthError:
        return 'unknown'
    return 'ok'
"


# What is installed on the Python side
sev_python_status <- function(){

  out <- list(python = FALSE, python_path = NA, ee = FALSE, ee_version = NA, login = FALSE, logins = NULL)

  sev_use_python()

  # Only look for Python that is already installed. Otherwise reticulate may
  # download one.
  path <- tryCatch(reticulate::py_discover_config(required_module = "ee")$python,
                   error = function(e) NULL)

  if(is.null(path) || !file.exists(path)){
    return(out)
  }

  out$python      <- TRUE
  out$python_path <- path

  code <- paste("import ee, os;",
                "print(ee.__version__);",
                "p = ee.oauth.get_credentials_path();",
                "print(os.path.exists(p));",
                "print(os.path.dirname(p))")

  res <- tryCatch(
    suppressWarnings(system2(path, c("-c", shQuote(code)), stdout = TRUE, stderr = FALSE)),
    error = function(e) character())

  if(length(res) >= 3){
    res            <- utils::tail(res, 3)
    out$ee         <- TRUE
    out$ee_version <- res[1]
    out$login      <- identical(res[2], "True")
    out$logins     <- sev_saved_logins(res[3])
  }
  return(out)
}


# Logins that rgee saved on this computer, each in a folder with the name given by the user.
# The e-mail is in the name of the file of Google Drive. NULL if they cannot be listed.
sev_saved_logins <- function(path){

  if(!dir.exists(path)) return(NULL)
  dirs  <- list.dirs(path, recursive = FALSE)
  dirs  <- dirs[file.exists(file.path(dirs, "credentials"))]
  email <- vapply(dirs, function(d){
    f <- grep("^[^_]*_.*@", list.files(d), value = TRUE)
    if(length(f) == 0) "" else sub("^[^_]*_", "", f[1])
  }, "")
  data.frame(name = basename(dirs), email = unname(email))
}


sev_login_ok   <- function(user, logins) is.null(user) || is.null(logins) || user %in% logins$name
sev_login_text <- function(user, logins){
  paste0("There is no saved login with the name '", user, "'. ",
         if(nrow(logins) > 0) paste0("Saved: ", paste(logins$name, collapse = ", "), ". "),
         "Choose one of them in Setup, or sign in to save this one.")
}
