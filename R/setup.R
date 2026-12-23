
## ----------------------------------------------------------------------------------- ##
## SETUP AND CONNECTION ----
## ----------------------------------------------------------------------------------- ##


#' Check that this computer is ready
#'
#' Checks what the package needs to work with Google Earth Engine and says how to
#' fix what is missing. It does not connect to Google or change anything.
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

  py <- sev_python_status()

  checks <- list(

    list("Python", py$python,
         if(py$python) py$python_path else
           "Not found. Run rgee::ee_install() or set the RETICULATE_PYTHON variable."),

    list("Earth Engine for Python", py$ee,
         if(py$ee) paste("Version", py$ee_version) else
           "Not found. Run rgee::ee_install()."),

    list("Earth Engine login", py$login,
         if(py$login) "Saved login found (not tested)" else
           "No saved login. Run sev_connect()."),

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

  out <- data.frame(
    check  = vapply(checks, function(x) x[[1]], character(1)),
    ok     = vapply(checks, function(x) isTRUE(x[[2]]), logical(1)),
    detail = vapply(checks, function(x) as.character(x[[3]]), character(1))
  )

  if(!quiet){
    for(i in seq_len(nrow(out))){
      # The text is passed as a value, so paths with braces print correctly
      txt <- paste0(out$check[i], ": ", out$detail[i])
      if(out$ok[i]) cli::cli_alert_success("{txt}") else cli::cli_alert_danger("{txt}")
    }
  }
  return(invisible(out))
}


#' Connect to Google Earth Engine
#'
#' Starts an Earth Engine session, with access to Google Drive, using the project in
#' the settings.
#'
#' @param config Settings created with [sev_config()].
#' @param drive Also connect to Google Drive, where products are exported?
#' @param ... Other arguments for [rgee::ee_Initialize()], such as `credentials` for a
#' service account.
#'
#' @return `TRUE`, invisibly.
#'
#' @examples
#' \dontrun{
#' sev_connect(sev_config(geeProject = "my-project"))
#' }
#'
#' @export
#'

sev_connect <- function(config = sev_config_get(), drive = TRUE, ...){

  tryCatch(
    rgee::ee_Initialize(user    = config$geeUser,
                        project = config$geeProject,
                        drive   = drive, ...),
    error = function(e){
      # rgee hides the reason when Earth Engine refuses the connection
      why <- tryCatch({ ee$Initialize(project = config$geeProject); NULL }, error = function(e2) conditionMessage(e2))
      stop("Could not connect to Google", if(!is.null(config$geeProject)) paste0(" with project '", config$geeProject, "'"),
           ". ", sub("\\s*Run `reticulate.*$", "", sub("^[A-Za-z._]*EEException: ", "", (why %||% conditionMessage(e))[1])), call. = FALSE)
    })

  return(invisible(TRUE))
}


## ----------------------------------------------------------------------------------- ##
## INTERNAL HELPERS ----
## ----------------------------------------------------------------------------------- ##


sev_has_package <- function(x) requireNamespace(x, quietly = TRUE)


# What is installed on the Python side
sev_python_status <- function(){

  out <- list(python = FALSE, python_path = NA, ee = FALSE, ee_version = NA, login = FALSE)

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
                "print(os.path.exists(ee.oauth.get_credentials_path()))")

  res <- tryCatch(
    suppressWarnings(system2(path, c("-c", shQuote(code)), stdout = TRUE, stderr = FALSE)),
    error = function(e) character())

  if(length(res) >= 2){
    out$ee         <- TRUE
    out$ee_version <- res[length(res) - 1]
    out$login      <- identical(res[length(res)], "True")
  }
  return(out)
}
