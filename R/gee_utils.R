

## ----------------------------------------------------------------------------------- ##
## FOLLOW ONE EXPORT ----
## ----------------------------------------------------------------------------------- ##


#' State of an export
#'
#' Reads the state of one export of [sev_gee_process_task()] or [sev_gee_export()]. Jobs do
#' this by themselves: see [sev_job_run()].
#'
#' @param geeTask The export task.
#'
#' @return A list with `id`, `description`, `state`, `error` and `eecu` (EECU-hours, when it
#' has ended).
#'
#' @export
#'

sev_gee_task_status <- function(geeTask){
  out <- as.list(sev_ee_status(as.character(geeTask$id)))
  out$description <- as.character(geeTask$config$description)
  return(out)
}


#' Wait for an export
#'
#' Waits until one export ends, showing its state.
#'
#' @param geeTask The export task.
#' @param sleep Seconds between two checks.
#' @param verbose Show messages?
#'
#' @return The last state, as in [sev_gee_task_status()].
#'
#' @export
#'

sev_gee_task_wait <- function(geeTask, sleep = 60, verbose = FALSE){

  ti <- Sys.time()

  repeat{

    geeStatus <- sev_gee_task_status(geeTask)

    if(verbose){
      mins <- as.numeric(difftime(Sys.time(), ti, units = "mins"))
      message("GEE Process ID: ", geeStatus$id, " | Status: ", geeStatus$state,
              " | approx. run time: ", round(mins, 1), " minutes")
    }

    if(geeStatus$state %in% c("COMPLETED", "FAILED", "CANCELLED", "CANCEL_REQUESTED", "UNKNOWN")){
      break
    }
    Sys.sleep(sleep)
  }

  if(geeStatus$state != "COMPLETED"){
    warning("GEE Process ID: ", geeStatus$id, " ", tolower(geeStatus$state), ". ",
            if(!is.na(geeStatus$error)) geeStatus$error)
  }
  return(geeStatus)
}


#' Download an export
#'
#' Downloads the files of one export that has ended, from Google Drive or Google Cloud
#' Storage. Large images have several files.
#'
#' @param geeTask The export task, or its name.
#' @param outFolder Folder for the files.
#' @param config Settings created with [sev_config()].
#'
#' @return The paths of the files.
#'
#' @examples
#' \dontrun{
#' # Needs a connection: sev_connect()
#' sev_gee_download("my_severity", outFolder = "products")
#' }
#'
#' @export
#'

sev_gee_download <- function(geeTask, outFolder, config = sev_config_get()){

  name  <- if(is.character(geeTask)) geeTask else as.character(geeTask$config$description)
  files <- sev_store_list(name, config)

  if(nrow(files) == 0){
    stop("No files were found for ", name, ". Has the export ended?")
  }

  dir.create(outFolder, showWarnings = FALSE, recursive = TRUE)
  paths <- file.path(outFolder, basename(files$name))
  for(i in seq_len(nrow(files))){
    sev_store_get(as.list(files[i, ]), paths[i], config)
  }
  return(paths)
}
