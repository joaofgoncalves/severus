
## ----------------------------------------------------------------------------------- ##
## RUN IN ANOTHER R PROCESS ----
## ----------------------------------------------------------------------------------- ##


#' Run jobs in the background
#'
#' Same as [sev_job_run()], but in another R process, so this session stays free. It goes on
#' after this session is closed. Follow it with [sev_job_list()] and [sev_job_log()].
#'
#' @param ... Arguments of [sev_job_run()], such as `maxShare`.
#' @param config Settings created with [sev_config()].
#'
#' @return `sev_job_run_background()` returns the process, invisibly.
#' `sev_job_running()` returns `TRUE` if the jobs of the project folder are running, in any
#' session. `sev_job_stop()` asks them to stop at the next step; exports that were sent
#' continue in Earth Engine, and are found when jobs run again.
#'
#' @details
#' You need a saved login: use [sev_connect()] once before. What the process writes is in
#' `work/background.log` in the project folder.
#'
#' R can be closed, but the computer must stay on, awake and connected to the internet. If it
#' stops, exports that were already sent continue in Google, and nothing is lost or paid
#' twice: run it again.
#'
#' @examples
#' \dontrun{
#' sev_job_run_background(maxShare = 0.5)
#' sev_job_running()
#' sev_job_stop()
#' }
#'
#' @export
#'

sev_job_run_background <- function(..., config = sev_config_get()){

  if(sev_job_running(config)){
    stop("The jobs of this project folder are already running.", call. = FALSE)
  }
  p <- sev_background(function(args) do.call(severus::sev_job_run, args),
                      list(..., config = config), log = sev_background_log(config, "background"))

  # Wait until it starts, so sev_job_running() is right from now on
  for(i in seq_len(100)){
    if(sev_job_running(config) || !p$is_alive()) break
    Sys.sleep(0.1)
  }
  return(invisible(p))
}


#' @rdname sev_job_run_background
#' @export

sev_job_running <- function(config = sev_config_get()){

  path <- paste0(sev_db_path(config), ".lock")
  if(!file.exists(path)) return(FALSE)

  lock <- filelock::lock(path, timeout = 0)
  if(is.null(lock)) return(TRUE)
  filelock::unlock(lock)
  return(FALSE)
}


#' @rdname sev_job_run_background
#' @export

sev_job_stop <- function(config = sev_config_get()){
  if(!sev_job_running(config)) return(invisible(FALSE))
  file.create(sev_stop_path(config))
  return(invisible(TRUE))
}


sev_stop_path <- function(config) paste0(sev_db_path(config), ".stop")


# Wait, but stop at once when asked
sev_wait <- function(seconds, config){
  end <- Sys.time() + seconds
  while(Sys.time() < end && !file.exists(sev_stop_path(config))) Sys.sleep(min(1, seconds))
}


sev_background_log <- function(config, name){
  dir <- file.path(config$projectDir, "work")
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  file.path(normalizePath(dir, winslash = "/"), paste0(name, ".log"))
}


# The folder is made absolute, because the other process can start somewhere else
sev_background <- function(fun, args, log){

  if(!sev_has_package("callr")){
    stop("Run install.packages(\"callr\") to work in the background.", call. = FALSE)
  }
  args$config$projectDir <- normalizePath(args$config$projectDir, winslash = "/")
  environment(fun) <- globalenv()

  # The reason of an error is easy to find in the log
  run <- function(fun, args){
    cat("Started: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC"), " UTC\n", sep = "", file = stderr())
    tryCatch(fun(args), error = function(e){
      cat("\nFAILED: ", conditionMessage(e), "\n", sep = "")
      quit(save = "no", status = 1)
    })
    invisible(NULL)
  }
  environment(run) <- globalenv()

  callr::r_bg(run, list(fun, args), stdout = log, stderr = "2>&1", cleanup = FALSE, supervise = FALSE)
}
