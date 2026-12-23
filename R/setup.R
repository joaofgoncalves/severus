
## ----------------------------------------------------------------------------------- ##
## SETUP AND CONNECTION ----
## ----------------------------------------------------------------------------------- ##


#' Check that this computer is ready
#'
#' Checks what the package needs to work with Google Earth Engine and says how to
#' fix what is missing. It does not connect to Google or change anything. All the steps are
#' in `vignette("setup")`.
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

    list("Google Drive support", sev_has_package("googledrive"),
         if(sev_has_package("googledrive")) "Package googledrive is installed" else
           "Run install.packages(\"googledrive\")."),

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
#' Starts an Earth Engine session, with access to Google Drive, using the project in
#' the settings.
#'
#' @param config Settings created with [sev_config()].
#' @param drive Also connect to Google Drive, where products are exported?
#' @param quiet Do not print a message when the connection is ready?
#' @param ... Other arguments for [rgee::ee_Initialize()], such as `auth_mode`, or
#' `credentials` for a service account.
#'
#' @return `TRUE`, invisibly.
#'
#' @details
#' The first time, the browser opens to log in, and the logins are saved on this computer.
#' On your own computer, use `auth_mode = "localhost"`: there is no code to copy. The default
#' of `rgee` is `"notebook"`, which works when the browser is on another computer, but expires
#' after 7 days. See `vignette("setup")`.
#'
#' @examples
#' \dontrun{
#' sev_connect(sev_config(geeProject = "my-project"), auth_mode = "localhost")
#' }
#'
#' @export
#'

sev_connect <- function(config = sev_config_get(), drive = TRUE, quiet = FALSE, ...){

  tryCatch(
    rgee::ee_Initialize(user    = config$geeUser,
                        project = config$geeProject,
                        drive   = drive,
                        quiet   = TRUE, ...),   # its text shows an asset as if it were the account
    error = function(e){
      # rgee hides the reason when Earth Engine refuses the connection
      why <- tryCatch({ ee$Initialize(project = config$geeProject); NULL }, error = function(e2) conditionMessage(e2))
      stop("Could not connect to Google", if(!is.null(config$geeProject)) paste0(" with project '", config$geeProject, "'"),
           ". ", sub("\\s*Run `reticulate.*$", "", sub("^[A-Za-z._]*EEException: ", "", (why %||% conditionMessage(e))[1])), call. = FALSE)
    })

  if(!quiet){
    txt <- paste0("Connected to Google Earth Engine",
                  if(!is.null(config$geeProject)) paste0(", project ", config$geeProject),
                  if(!is.null(config$geeUser)) paste0(", with the saved login ", config$geeUser))
    cli::cli_alert_success("{txt}")
  }
  return(invisible(TRUE))
}


## ----------------------------------------------------------------------------------- ##
## INTERNAL HELPERS ----
## ----------------------------------------------------------------------------------- ##


sev_has_package <- function(x) requireNamespace(x, quietly = TRUE)


# What is installed on the Python side
sev_python_status <- function(){

  out <- list(python = FALSE, python_path = NA, ee = FALSE, ee_version = NA, login = FALSE, logins = NULL)

  # rgee::ee_install() saves Python with this name, which rgee only reads when it connects
  saved <- Sys.getenv("EARTHENGINE_PYTHON")
  if(nzchar(saved)) withr::local_envvar(RETICULATE_PYTHON = saved)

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
         "Run sev_connect() in R to save it.")
}
