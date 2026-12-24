
## ----------------------------------------------------------------------------------- ##
## RUN JOBS ----
## ----------------------------------------------------------------------------------- ##


#' Run jobs
#'
#' `sev_job_run()` runs the jobs of the project until they end: it lists the fires,
#' exports them in batches from Google Earth Engine, downloads the files, joins them
#' into products and writes the metadata. **This uses processing quota.**
#'
#' It can be stopped at any time. Running it again, also after a crash or on another
#' day, continues from where it was. Exports go on at Google in the meantime, and are
#' not sent twice.
#'
#' `sev_job_sync()` does the same in one pass and returns, without waiting for exports.
#' It is useful in scheduled scripts.
#'
#' @param jobID Job numbers. If `NULL`, all jobs that have not ended.
#' @param maxActive Most exports at the same time in Google Earth Engine.
#' @param maxShare Stop sending exports when this share of the monthly quota
#' (`eecuQuota` in the settings) would be passed. `1` is the whole quota.
#' @param removeRemote Remove the files from Google Drive (to the bin) or from the bucket
#' when a job is done?
#' @param wait Seconds between two checks.
#' @param verbose Show messages?
#' @param config Settings created with [sev_config()].
#'
#' @return The list of jobs, invisibly. See [sev_job_list()].
#'
#' @details
#' One problem does not stop the other jobs. Downloads are tried again up to three
#' times. A batch that is too large for Google Earth Engine is split in two. A job that
#' cannot continue is marked as failed: see [sev_job_log()] and [sev_job_retry()].
#'
#' Only one session at a time can run the jobs of a project folder.
#'
#' @examples
#' \dontrun{
#' sev_job_add(tasks)
#' sev_job_run()
#' sev_job_list()
#' }
#'
#' @export
#'

sev_job_run <- function(jobID = NULL, maxActive = 5, maxShare = 1, removeRemote = FALSE,
                        wait = 60, verbose = TRUE, config = sev_config_get()){

  lock <- sev_run_lock(config)
  on.exit(filelock::unlock(lock), add = TRUE)

  # sev_job_stop() asks to stop with a file
  unlink(sev_stop_path(config))
  on.exit(unlink(sev_stop_path(config)), add = TRUE)

  repeat{
    left <- sev_run_pass(jobID, maxActive, maxShare, removeRemote, verbose, config)
    if(left$running == 0 && left$changed == 0) break
    if(left$changed == 0) sev_wait(wait, config)
    if(file.exists(sev_stop_path(config))){
      if(verbose) cli::cli_alert_info("Stopped. Run again to continue.")
      break
    }
  }

  if(verbose && left$blocked > 0){
    cli::cli_alert_warning("{left$blocked} job{?s} not finished: the quota limit was reached.")
  }
  if(verbose && left$waiting > 0){
    cli::cli_alert_info("{left$waiting} job{?s} waiting for the time windows to end.")
  }
  return(invisible(sev_job_list(config = config)))
}


#' @rdname sev_job_run
#' @export

sev_job_sync <- function(jobID = NULL, maxActive = 5, maxShare = 1, removeRemote = FALSE,
                         verbose = TRUE, config = sev_config_get()){

  lock <- sev_run_lock(config)
  on.exit(filelock::unlock(lock), add = TRUE)

  sev_run_pass(jobID, maxActive, maxShare, removeRemote, verbose, config)
  return(invisible(sev_job_list(config = config)))
}


#' Try a job again
#'
#' Continues a failed or cancelled job, or repeats part of a finished one. By default,
#' only the batches that failed are repeated.
#'
#' @param jobID Job numbers.
#' @param from Where to start again: `"failed"` (only what failed), `"download"` (get all
#' files again, no new processing), or `"prepare"` (everything, including the list of
#' fires: **uses quota again**).
#' @param config Settings created with [sev_config()].
#'
#' @return The job numbers, invisibly. Use [sev_job_run()] to run them.
#'
#' @examples
#' \dontrun{
#' # After a failure
#' sev_job_retry(3)
#' sev_job_run()
#'
#' # The export was fine, but the files were lost
#' sev_job_retry(3, from = "download")
#' sev_job_run()
#' }
#'
#' @export
#'

sev_job_retry <- function(jobID, from = c("failed", "download", "prepare"), config = sev_config_get()){

  from <- match.arg(from)

  sev_db(config, function(con){
    for(id in jobID){

      job <- sev_db_job(con, id)
      if(job$status == "running"){
        stop("Job ", id, " is running. Use sev_job_cancel(", id, ") first.", call. = FALSE)
      }

      DBI::dbWithTransaction(con, {
        if(from == "prepare" || is.na(job$nBatches)){

          # With a new identifier, the exports of before are never used by mistake
          sev_clear_job(con, id)
          unlink(sev_work_dir(job, config), recursive = TRUE)
          sev_db_set(con, "jobs", id, status = "ready", stage = "prepare", nBatches = NA,
                     error = NA, attempts = 0, eecuUsed = NA, finished = NA,
                     jobUID = substr(uuid::UUIDgenerate(), 1, 8))
        }else{
          if(from == "download"){
            DBI::dbExecute(con, "UPDATE batches SET status = 'exported', attempts = 0, error = NULL, files = NULL
                                 WHERE jobID = ? AND status = 'downloaded'", params = list(id))
          }
          # A batch that was exported but not downloaded does not need to be exported again.
          # It is only sent again if its export is known to have ended without files.
          # Otherwise Earth Engine is asked first, because the export may still be running, or
          # may be too old for its list and have its files in the storage.
          again <- "geeID IS NULL OR geeState IN ('CANCELLED', 'FAILED')"
          DBI::dbExecute(con, paste("UPDATE batches SET attempts = 0, error = NULL,
                                       status   = CASE WHEN geeState = 'COMPLETED' THEN 'exported'
                                                       WHEN", again, "THEN 'ready' ELSE 'submitted' END,
                                       geeState = CASE WHEN geeState = 'COMPLETED' OR", again, "THEN geeState
                                                       WHEN status = 'cancelled' THEN 'STOPPING' ELSE geeState END
                                     WHERE jobID = ? AND status IN ('failed', 'cancelled')"), params = list(id))
          sev_db_set(con, "jobs", id, status = "running", stage = "export", error = NA,
                     attempts = 0, finished = NA)
        }
        sev_db_log(con, paste("Try again from:", from), jobID = id)
      })
    }
  })
  return(invisible(jobID))
}


#' Cancel jobs
#'
#' Stops the exports of a job in Google Earth Engine and marks it as cancelled. What was
#' already processed is kept: [sev_job_retry()] continues from there.
#'
#' @param jobID Job numbers.
#' @param config Settings created with [sev_config()].
#'
#' @return The job numbers, invisibly.
#'
#' @examples
#' \dontrun{
#' sev_job_cancel(3)
#' }
#'
#' @export
#'

sev_job_cancel <- function(jobID, config = sev_config_get()){

  sev_db(config, function(con){
    for(id in jobID){

      sev_db_job(con, id)
      # Marked first, so a session that is running does not send more batches
      sev_db_set(con, "jobs", id, status = "cancelled", finished = sev_now())

      sent <- sev_db_get(con, "SELECT * FROM batches WHERE jobID = ? AND status IN ('submitting', 'submitted')", id)
      if(nrow(sent) > 0){
        sev_ensure_connected(config, drive = FALSE)
        sent$geeID <- ifelse(is.na(sent$geeID), sev_ee_find(sent$name)[sent$name], sent$geeID)
        sev_cancel_exports(con, sent[!is.na(sent$geeID), ])
      }
      DBI::dbExecute(con, "UPDATE batches SET status = 'cancelled' WHERE jobID = ? AND
                           status IN ('ready', 'submitting', 'submitted')", params = list(id))
      sev_db_log(con, "Cancelled", jobID = id, level = "warning")
    }
  })
  return(invisible(jobID))
}


# Cancel exports and save their state: one that had already ended is kept, not paid again
sev_cancel_exports <- function(con, sent){

  if(nrow(sent) == 0) return()
  sev_ee_cancel(sent$geeID)
  now <- tryCatch(sev_ee_status(sent$geeID), error = function(e) NULL)

  for(i in seq_len(nrow(sent))){
    # The cost of one that is still stopping is added when it ends
    ended <- !is.null(now) && now$state[i] %in% c("COMPLETED", "FAILED", "CANCELLED")
    used  <- if(!ended || is.na(now$eecu[i])) 0 else now$eecu[i]
    sev_db_set(con, "batches", sent$batchID[i], status = "cancelled", geeID = sent$geeID[i],
               geeState = if(is.null(now)) NA else now$state[i], eecuUsed = sent$eecuUsed[i] + used)
  }
}


## ----------------------------------------------------------------------------------- ##
## ONE PASS ----
## ----------------------------------------------------------------------------------- ##


# Only one session runs the jobs of a folder. The system releases the lock after a crash.
sev_run_lock <- function(config){
  dir.create(config$projectDir, showWarnings = FALSE, recursive = TRUE)
  # sev_job_running() can hold it for an instant
  lock <- filelock::lock(paste0(sev_db_path(config), ".lock"), timeout = 1000)
  if(is.null(lock)){
    stop("Another session is running the jobs of this project folder.", call. = FALSE)
  }
  return(lock)
}


# Move every job as far as it can go now. Returns how many jobs still have work.
sev_run_pass <- function(jobID, maxActive, maxShare, removeRemote, verbose, config){

  sev_db(config, function(con){

    only  <- if(is.null(jobID)) "" else paste("AND jobID IN", sev_sql_ids(jobID))
    open  <- function(status) sev_db_get(con, paste0(
      "SELECT jobID FROM jobs WHERE status IN (", status, ") ", only, " ORDER BY jobID"))$jobID
    count <- function() sev_db_get(con, "SELECT COUNT(*) AS n FROM log WHERE level = 'info'")$n
    start <- count()

    # Jobs whose time windows have ended
    for(id in open("'waiting'")){
      if(sev_db_job(con, id)$completeOn <= as.character(sev_today())) sev_db_set(con, "jobs", id, status = "ready")
    }

    if(length(open("'ready', 'running'")) == 0){
      return(list(running = 0, changed = 0, blocked = 0, waiting = length(open("'waiting'"))))
    }
    sev_ensure_connected(config)

    for(id in open("'ready'")) sev_try_job(con, id, "prepare", verbose, sev_run_prepare(con, id, config, verbose))

    # The exports of all jobs, because all count for maxActive
    sent <- sev_db_get(con, "SELECT DISTINCT jobID FROM batches WHERE status IN ('submitting', 'submitted')")$jobID
    sev_run_status(con, sent, config, verbose)
    blocked <- sev_run_submit(con, open("'running'"), maxActive, maxShare, config, verbose)
    sev_run_download(con, open("'running'"), config, verbose)

    for(id in open("'running'")) sev_run_finish(con, id, removeRemote, config, verbose)

    running <- open("'ready', 'running'")
    return(list(running = length(setdiff(running, blocked)), changed = count() - start,
                blocked = length(blocked), waiting = length(open("'waiting'"))))
  })
}


# Run a step of a job. A problem that remains after 3 attempts stops only this job.
sev_try_job <- function(con, jobID, stage, verbose, code){

  tryCatch({
    force(code)
    sev_db_set(con, "jobs", jobID, attempts = 0)
  }, error = function(e){

    n <- sev_db_job(con, jobID)$attempts + 1
    if(n < 3){
      sev_db_set(con, "jobs", jobID, attempts = n)
      sev_db_log(con, paste0("Attempt ", n, " of 3: ", conditionMessage(e)), jobID, stage = stage,
                 level = "warning", verbose = verbose)
    }else{
      sev_fail_job(con, jobID, stage, conditionMessage(e), verbose)
    }
  })
}


sev_fail_job <- function(con, jobID, stage, message, verbose){
  sev_db_set(con, "jobs", jobID, status = "failed", error = message, finished = sev_now())
  sev_db_log(con, message, jobID, stage = stage, level = "error", verbose = verbose)
}


# List the fires and group them in batches
sev_run_prepare <- function(con, jobID, config, verbose){

  job    <- sev_db_job(con, jobID)
  jobCfg <- sev_job_config(job, config)
  task   <- sev_job_task(job)
  fires  <- sev_ee_fires(task, jobCfg)
  usable <- sev_fires_usable(fires)

  if(any(!usable)){
    sev_db_log(con, sprintf("%d fires skipped, because their polygon or date is not valid: %s", sum(!usable),
                            paste(utils::head(fires$fireID[!usable], 10), collapse = ", ")), jobID, stage = "prepare",
               level = "warning", verbose = verbose)
    fires <- fires[usable, ]
  }

  if(nrow(fires) == 0){
    sev_fail_job(con, jobID, "prepare", "No fires were found for this job.", verbose)
    return()
  }

  # The window of the last fire decides when the product is complete
  # New fires can still be added until the end of the fire year.
  completeOn <- as.character(max(sev_task_check(task, jobCfg, fireDates = range(fires$fireDate))$completeOn,
                                 sev_year_dates(task, jobCfg)[2] + 1))
  if(completeOn > as.character(sev_today()) && job$provisional == 0){
    sev_db_set(con, "jobs", jobID, status = "waiting", completeOn = completeOn)
    sev_db_log(con, paste0("Waiting until ", completeOn, ", when the time windows of all fires are complete"),
               jobID, stage = "prepare", verbose = verbose)
    return()
  }

  snow <- sev_snow_note(sev_fires_latitude(fires, sev_task_crs(task, jobCfg)), job$satCode, job$modisProduct, jobCfg)
  if(!is.null(snow)){
    sev_db_log(con, snow, jobID, stage = "prepare", level = "warning", verbose = verbose)
  }

  batch <- sev_fires_batch(fires, jobCfg$batchFires, jobCfg$batchWidth, sev_check_batches(jobCfg$batches))
  most  <- max(table(batch))
  if(most > SEV_MANY_FIRES){
    sev_db_log(con, sprintf("There are %d fires in one batch. If this is too complex for Earth Engine, it is split in two", most),
               jobID, stage = "prepare", level = "warning", verbose = verbose)
  }
  cost  <- sev_eecu_estimate(job$satCode, nrow(fires), sum(fires$areaHa), config)
  scale <- cost$eecu / sev_eecu_general(job$satCode, nrow(fires), sum(fires$areaHa))

  DBI::dbWithTransaction(con, {
    sev_clear_job(con, jobID)
    for(i in seq_len(max(batch))) sev_add_batch(con, job, i, fires[batch == i, ], scale)
    sev_db_set(con, "jobs", jobID, status = "running", stage = "export", nFires = nrow(fires),
               areaHa = sum(fires$areaHa), nBatches = max(batch), eecuEstimate = cost$eecu,
               completeOn = completeOn, error = NA)
    sev_db_log(con, sprintf("%d fires in %d batches. Expected cost: %.2f EECU-hours (%s)", nrow(fires),
                            max(batch), cost$eecu, cost$basis), jobID, stage = "prepare", verbose = verbose)
  })
}


# Earth Engine can say that the calculation of more fires is too complex
SEV_MANY_FIRES <- 200


sev_clear_job <- function(con, jobID){
  DBI::dbExecute(con, "DELETE FROM fires WHERE jobID = ?", params = list(jobID))
  DBI::dbExecute(con, "DELETE FROM batches WHERE jobID = ?", params = list(jobID))
}


# `scale` is the ratio between the real and the general cost in past jobs
sev_add_batch <- function(con, job, number, fires, scale){

  DBI::dbAppendTable(con, "batches", data.frame(
    jobID = job$jobID, number = number, status = "ready", nFires = nrow(fires),
    areaHa = sum(fires$areaHa), eecuEstimate = scale * sev_eecu_general(job$satCode, nrow(fires), sum(fires$areaHa))))

  batchID <- sev_db_get(con, "SELECT last_insert_rowid() AS id")$id
  DBI::dbAppendTable(con, "fires", data.frame(
    jobID = job$jobID, batchID = batchID, id = fires$id, fireDate = as.character(fires$fireDate),
    fires[c("areaHa", "xmin", "ymin", "xmax", "ymax", "fireID")]))
  return(batchID)
}


# Batches of some jobs that are in one of these states
sev_batches <- function(con, jobIDs, status){
  sev_db_get(con, paste0("SELECT * FROM batches WHERE jobID IN ", sev_sql_ids(jobIDs), " AND status IN ('",
                         paste(status, collapse = "', '"), "') ORDER BY jobID, number"))
}


# Ask Earth Engine about the exports
sev_run_status <- function(con, jobIDs, config, verbose){

  # Sent, but R stopped before the answer was saved: find them by name
  lost <- sev_batches(con, jobIDs, "submitting")
  if(nrow(lost) > 0){
    found <- tryCatch(sev_ee_find(lost$name), error = function(e) e)
    if(inherits(found, "error")){
      sev_db_log(con, paste("Could not look for the exports:", conditionMessage(found)), stage = "export",
                 level = "warning", verbose = verbose)
      return()
    }
    for(i in seq_len(nrow(lost))){
      id <- unname(found[lost$name[i]])
      if(is.na(id)){
        sev_db_set(con, "batches", lost$batchID[i], status = "ready")
      }else{
        sev_db_set(con, "batches", lost$batchID[i], status = "submitted", geeID = id)
      }
      sev_db_log(con, paste("Batch", lost$number[i], if(is.na(id)) "was not sent" else "was found in Earth Engine"),
                 lost$jobID[i], lost$batchID[i], "export", verbose = verbose)
    }
  }

  sent <- sev_batches(con, jobIDs, "submitted")
  if(nrow(sent) == 0) return()

  # Without connection the batches stay as they are until the next pass
  now <- tryCatch(sev_ee_status(sent$geeID), error = function(e) e)
  if(inherits(now, "error")){
    sev_db_log(con, paste("Could not read the state of the exports:", conditionMessage(now)), stage = "export",
               level = "warning", verbose = verbose)
    return()
  }

  for(i in seq_len(nrow(sent))){

    b     <- as.list(sent[i, ])
    state <- now$state[i]

    # Stopped by sev_job_cancel(), and then the job was tried again
    if(b$geeState %in% "STOPPING"){
      if(state == "CANCELLED"){
        used <- b$eecuUsed + ifelse(is.na(now$eecu[i]), 0, now$eecu[i])
        sev_db_set(con, "batches", b$batchID, status = "ready", geeState = state, eecuUsed = used)
        next
      }
    }else if(state != b$geeState || is.na(b$geeState)){
      sev_db_set(con, "batches", b$batchID, geeState = state)
    }

    # Exports are listed for some days only. If the files exist, it had finished.
    if(state == "UNKNOWN"){
      files <- tryCatch(sev_store_list(b$name, config), error = function(e) NULL)
      if(is.null(files)) next   # no connection: asked again in the next pass
      state <- if(nrow(files) > 0) "COMPLETED" else "FAILED"
      now$error[i] <- "Earth Engine no longer knows this export"
    }

    if(state %in% c("COMPLETED", "FAILED", "CANCELLED")){
      b$eecuUsed <- b$eecuUsed + ifelse(is.na(now$eecu[i]), 0, now$eecu[i])
      sev_db_set(con, "batches", b$batchID, eecuUsed = b$eecuUsed, finished = sev_now(), geeState = state)
    }
    if(state == "COMPLETED"){
      sev_db_set(con, "batches", b$batchID, status = "exported", attempts = 0)
      sev_db_log(con, sprintf("Batch %d exported (%s EECU-hours)", b$number, signif(now$eecu[i], 3)), b$jobID, b$batchID,
                 "export", verbose = verbose)
    }
    if(state == "CANCELLED") sev_fail_batch(con, b, "The export was cancelled in Earth Engine", verbose)
    if(state == "FAILED")    sev_export_failed(con, b, now$error[i], verbose)
  }
}


# What to do with a failed export: split it, send it again or stop
sev_export_failed <- function(con, b, message, verbose){

  large <- grepl("too complex|memory|timed out|too many|too large", message, ignore.case = TRUE)

  if(large && b$nFires > 1){

    fires <- sev_db_get(con, "SELECT * FROM fires WHERE batchID = ?", b$batchID)
    job   <- sev_db_job(con, b$jobID)
    scale <- b$eecuEstimate / sev_eecu_general(job$satCode, b$nFires, b$areaHa)
    half  <- sev_fires_batch(fires, maxFires = ceiling(nrow(fires) / 2), maxWidth = Inf)
    last  <- sev_db_get(con, "SELECT MAX(number) AS n FROM batches WHERE jobID = ?", b$jobID)$n

    DBI::dbWithTransaction(con, {
      # The cost of the failed export stays in the log, and in the first new batch
      DBI::dbExecute(con, "DELETE FROM fires WHERE batchID = ?", params = list(b$batchID))
      DBI::dbExecute(con, "DELETE FROM batches WHERE batchID = ?", params = list(b$batchID))
      ids <- vapply(seq_len(max(half)), function(i) as.numeric(
        sev_add_batch(con, job, last + i, fires[half == i, ], scale)), 0)
      sev_db_set(con, "batches", ids[1], eecuUsed = b$eecuUsed)
      DBI::dbExecute(con, "UPDATE jobs SET nBatches = (SELECT COUNT(*) FROM batches WHERE jobID = ?) WHERE jobID = ?",
                     params = list(b$jobID, b$jobID))
      sev_db_log(con, sprintf("Batch %d was too large (%s). Split in %d", b$number, message, max(half)),
                 b$jobID, stage = "export", level = "warning", verbose = verbose)
    })
  }else if(b$attempts < 2 && !large){
    sev_db_set(con, "batches", b$batchID, status = "ready", error = message)
    sev_db_log(con, sprintf("Batch %d failed and will be sent again: %s", b$number, message), b$jobID, b$batchID,
               "export", "warning", verbose)
  }else{
    sev_fail_batch(con, b, message, verbose)
  }
}


sev_fail_batch <- function(con, b, message, verbose, stage = "export"){
  sev_db_set(con, "batches", b$batchID, status = "failed", error = message)
  sev_db_log(con, sprintf("Batch %d failed: %s", b$number, message), b$jobID, b$batchID, stage, "error", verbose)
}


# Send batches to Earth Engine. Returns the jobs that are stopped by the quota.
sev_run_submit <- function(con, jobIDs, maxActive, maxShare, config, verbose){

  ready <- sev_batches(con, jobIDs, "ready")
  sent  <- sev_db_get(con, "SELECT * FROM batches WHERE status IN ('submitting', 'submitted')")
  free  <- maxActive - nrow(sent)
  if(nrow(ready) == 0 || free <= 0) return(integer())

  quota <- config$eecuQuota
  use   <- if(is.null(quota)) NULL else sev_eecu_now(con, config)
  used  <- if(is.null(use)) 0 else use$used
  if(!is.null(use)) sev_warn_quota(con, use, verbose)
  expected <- used + sum(sent$eecuEstimate, na.rm = TRUE)

  blocked <- integer()

  for(i in seq_len(nrow(ready))){

    b <- as.list(ready[i, ])
    if(free <= 0) break
    if(b$jobID %in% blocked) next

    if(!is.null(quota) && expected + b$eecuEstimate > quota * maxShare){
      blocked <- c(blocked, b$jobID)
      next
    }

    job <- sev_db_job(con, b$jobID)
    if(job$status != "running") next   # cancelled by another session

    jobCfg <- sev_job_config(job, config)
    fires  <- sev_db_get(con, "SELECT * FROM fires WHERE batchID = ?", b$batchID)

    # Saved before sending, so the export can be found if R stops here
    # If an earlier one has no answer, it may have arrived. It is sent with the same name and
    # request number: if it had arrived, Earth Engine refuses this one, and the next pass
    # finds the first by name.
    b$attempts <- b$attempts + 1
    if(is.na(b$requestID) || !is.na(b$geeID)){
      try         <- if(is.na(b$name)) 1 else as.integer(sub("^.*_T", "", b$name)) + 1
      b$name      <- sprintf("%s_%s_B%04d_T%d", sev_job_name(job, jobCfg), job$jobUID, b$number, try)
      b$requestID <- uuid::UUIDgenerate()
    }
    sev_db_set(con, "batches", b$batchID, status = "submitting", name = b$name, requestID = b$requestID,
               attempts = b$attempts, geeID = NA, geeState = NA, submitted = sev_now())

    id <- tryCatch(
      sev_ee_submit(sev_job_task(job), strsplit(job$indicators, ",")[[1]], fires, b$name, b$requestID, jobCfg),
      error = function(e) e)

    if(inherits(id, "error")){
      # The request may have arrived: the next pass looks for it by name
      if(b$attempts < 3){
        sev_db_log(con, sprintf("Batch %d could not be sent: %s", b$number, conditionMessage(id)), b$jobID,
                   b$batchID, "export", "warning", verbose)
      }else{
        sev_fail_batch(con, b, conditionMessage(id), verbose)
      }
      next
    }

    sev_db_set(con, "batches", b$batchID, status = "submitted", geeID = id, error = NA)
    if(sev_db_job(con, b$jobID)$status != "running"){   # cancelled while it was being sent
      sev_cancel_exports(con, sev_db_get(con, "SELECT * FROM batches WHERE batchID = ?", b$batchID))
      next
    }
    sev_db_log(con, sprintf("Batch %d sent (%d fires)", b$number, b$nFires), b$jobID, b$batchID, "export",
               verbose = verbose)
    expected <- expected + b$eecuEstimate
    free     <- free - 1
  }

  # Jobs with other batches still running are not blocked
  busy <- sev_db_get(con, "SELECT DISTINCT jobID FROM batches WHERE status IN ('submitting', 'submitted', 'exported')")
  return(setdiff(blocked, busy$jobID))
}


# Name of the exports of a job: like the product, without the indicator
sev_job_name <- function(job, config){
  sub("_[A-Z]+_", "_ALL_", sev_task_filename(sev_job_task(job), config))
}


# Warn once a month at 50, 80 and 100% of the quota
sev_warn_quota <- function(con, use, verbose){

  level <- c(1, 0.8, 0.5)[use$share >= c(1, 0.8, 0.5)]
  if(length(level) == 0 || is.na(level[1])) return()

  key  <- sprintf("Quota of %s: %d%% used", use$month, as.integer(level[1] * 100))
  seen <- sev_db_get(con, "SELECT COUNT(*) AS n FROM log WHERE message LIKE ?", paste0(key, "%"))$n
  if(seen == 0){
    sev_db_log(con, sprintf("%s (%.1f of %.0f EECU-hours)", key, use$used, use$quota), stage = "quota",
               level = "warning", verbose = verbose)
  }
}


# Get the files of the exports that ended
sev_run_download <- function(con, jobIDs, config, verbose){

  done <- sev_batches(con, jobIDs, "exported")

  for(i in seq_len(nrow(done))){

    b   <- as.list(done[i, ])
    job <- sev_db_job(con, b$jobID)
    dir <- sev_work_dir(job, config)
    dir.create(dir, showWarnings = FALSE, recursive = TRUE)

    res <- tryCatch({

      files <- sev_store_list(b$name, config)
      if(nrow(files) == 0) stop("The exported files were not found in ", config$storage, ".")

      paths <- file.path(dir, basename(files$name))
      for(k in seq_len(nrow(files))){
        if(!isTRUE(file.size(paths[k]) == files$size[k])) sev_store_get(as.list(files[k, ]), paths[k], config)
      }
      sev_check_parts(paths, sev_db_get(con, "SELECT * FROM fires WHERE batchID = ?", b$batchID),
                      sev_spatial_resolution(sev_job_task(job)))
      paths
    }, error = function(e) e)

    if(inherits(res, "error")){
      n <- b$attempts + 1
      if(n < 3){
        sev_db_set(con, "batches", b$batchID, attempts = n, error = conditionMessage(res))
        sev_db_log(con, sprintf("Batch %d, download attempt %d of 3: %s", b$number, n, conditionMessage(res)),
                   b$jobID, b$batchID, "download", "warning", verbose)
      }else{
        sev_fail_batch(con, b, conditionMessage(res), verbose, stage = "download")
      }
    }else{
      sev_db_set(con, "batches", b$batchID, status = "downloaded", error = NA,
                 files = as.character(jsonlite::toJSON(basename(res))))
      sev_db_log(con, sprintf("Batch %d downloaded", b$number), b$jobID, b$batchID, "download", verbose = verbose)
    }
  }
}


# Large exports have several files, and some can appear later than others. Together they
# must cover the area of the batch. Also stops if a file cannot be read.
sev_check_parts <- function(paths, fires, resolution){

  size <- sum(vapply(paths, function(p){
    r <- terra::rast(p)
    terra::ncell(r) * prod(terra::res(r))
  }, 0))
  box  <- sev_fires_extent(fires, resolution)
  full <- (box[["xmax"]] - box[["xmin"]]) * (box[["ymax"]] - box[["ymin"]])

  if(size < 0.99 * full) stop(sprintf("The files of the export have only %.0f%% of its area.", 100 * size / full))
}


sev_work_dir <- function(job, config) file.path(config$projectDir, "work", job$jobUID)


# When all batches have ended: make the products, or report the failure
sev_run_finish <- function(con, jobID, removeRemote, config, verbose){

  batches <- sev_db_get(con, "SELECT * FROM batches WHERE jobID = ? ORDER BY number", jobID)
  if(any(batches$status %in% c("ready", "submitting", "submitted", "exported"))) return()

  if(any(batches$status == "failed")){
    bad <- batches[batches$status == "failed", ]
    sev_fail_job(con, jobID, "export", sprintf("%d of %d batches failed. First error: %s", nrow(bad),
                                               nrow(batches), bad$error[1]), verbose)
    return()
  }

  sev_try_job(con, jobID, "merge", verbose, {

    job    <- sev_db_job(con, jobID)
    jobCfg <- sev_job_config(job, config)
    sev_db_set(con, "jobs", jobID, stage = "merge", eecuUsed = sum(batches$eecuUsed))

    files <- unlist(lapply(batches$files, function(x) file.path(sev_work_dir(job, config), jsonlite::fromJSON(x))))
    if(!all(file.exists(files))){
      DBI::dbExecute(con, "UPDATE batches SET status = 'exported', attempts = 0 WHERE jobID = ?", params = list(jobID))
      stop("Some downloaded files are missing. They will be downloaded again.")
    }

    paths <- sev_product_paths(job, jobCfg)
    known <- sev_db_get(con, "SELECT jobID, path FROM products")
    own   <- basename(known$path[known$jobID == jobID])
    other <- basename(known$path[known$jobID != jobID])
    if(any(basename(paths) %in% other | (file.exists(paths) & !basename(paths) %in% own))){
      # The name does not have all parameters, such as the smallest fire
      paths[] <- sub("[.]tif$", paste0("_J", jobID, ".tif"), paths)
      sev_db_log(con, sprintf("There are other products with the same name, so these end in _J%d", jobID), jobID,
                 stage = "merge", level = "warning", verbose = verbose)
    }

    # Saved before the files are written, so that a run that stops here knows which are its own.
    # Products of another day are kept until the new ones are complete.
    DBI::dbWithTransaction(con, {
      for(p in paths) DBI::dbExecute(con, "DELETE FROM products WHERE jobID = ? AND path = ?", params = list(jobID, p))
      DBI::dbAppendTable(con, "products", data.frame(jobID = jobID, layer = names(paths), path = unname(paths)))
    })
    dir.create(dirname(paths[1]), showWarnings = FALSE, recursive = TRUE)
    paths <- sev_merge_batches(files, paths)

    sev_db_set(con, "jobs", jobID, stage = "metadata")
    fires       <- sev_db_get(con, "SELECT * FROM fires WHERE jobID = ?", jobID)
    provisional <- job$completeOn > substr(min(batches$submitted), 1, 10)   # when it was calculated

    for(layer in names(paths)){
      severity <- !(layer %in% c("DATE", "NPRE", "NPOST"))
      meta <- sev_meta_build(sev_job_task(job, if(severity) layer else names(paths)[1]), jobCfg)
      meta <- sev_meta_layer(meta, layer, job$baseIndex)
      meta <- sev_meta_fill(meta, list(
        ProductStatus     = if(provisional) "Provisional: the time windows of the last fires have not ended" else "Complete",
        WindowsCompleteOn = job$completeOn,
        NumberOfFires     = nrow(fires),
        FirstFireDate     = min(fires$fireDate),
        LastFireDate      = max(fires$fireDate),
        ProcessingUsed    = paste(signif(sum(batches$eecuUsed), 3), "EECU-hours, for all indicators")))
      sev_meta_write(meta, paths[[layer]])
    }

    # Files that an earlier run left half written, on another day
    left <- sev_db_get(con, "SELECT path FROM products WHERE jobID = ? AND created IS NULL", jobID)$path
    left <- setdiff(left, paths)
    unlink(c(left, outer(left, c(".meta.txt", ".meta.csv", ".meta.json"), paste0)))

    DBI::dbWithTransaction(con, {
      DBI::dbExecute(con, "DELETE FROM products WHERE jobID = ?", params = list(jobID))
      DBI::dbAppendTable(con, "products", data.frame(
        jobID = jobID, layer = names(paths), path = unname(paths), provisional = as.integer(provisional),
        created = sev_now()))
      sev_db_set(con, "jobs", jobID, status = "done", stage = "done", finished = sev_now(), error = NA)
      sev_db_log(con, sprintf("Done: %d products (%s EECU-hours)", length(paths), signif(sum(batches$eecuUsed), 3)), jobID,
                 stage = "done", verbose = verbose)
    })

    unlink(sev_work_dir(job, config), recursive = TRUE)
    if(removeRemote){
      for(nm in batches$name) try(sev_store_remove(nm, config), silent = TRUE)
    }
  })
}


# Paths of the products of a job, named with the layer
sev_product_paths <- function(job, config){

  layers <- c(strsplit(job$indicators, ",")[[1]], config$extraLayers)
  base   <- sev_task_filename(sev_job_task(job), config)
  ver    <- paste0("_", config$productVersion, "$")
  base   <- sub(ver, paste0("_", sev_ymd_date(), "_", config$productVersion), base)

  first <- strsplit(job$indicators, ",")[[1]][1]
  names <- vapply(layers, function(x) sub(paste0("_", first, "_"), paste0("_", x, "_"), base, fixed = TRUE), "")
  paths <- file.path(config$projectDir, "products", paste0(names, ".tif"))
  names(paths) <- layers
  return(paths)
}


## ----------------------------------------------------------------------------------- ##
## CALLS TO EARTH ENGINE ----
## ----------------------------------------------------------------------------------- ##

# All contact of the engine with Earth Engine is here, so tests can replace it.


sev_is_connected <- function(){
  reticulate::py_available() && tryCatch(isTRUE(ee$data$is_initialized()), error = function(e) FALSE)
}


sev_ensure_connected <- function(config, drive = config$storage == "drive"){

  ok <- sev_is_connected()
  if(drive){
    ok <- ok && requireNamespace("googledrive", quietly = TRUE) && googledrive::drive_has_token()
  }
  if(!ok) sev_connect(config, drive = drive)
  return(invisible(TRUE))
}


sev_ee_fires <- function(task, config){
  crs <- sev_task_crs(task, config)
  if(sev_from_file(task, config)){
    return(sev_fires_table_file(sev_task_fires_file(task, config), crs))
  }
  sev_fires_table(sev_task_fires(task, config), crs)
}


sev_from_file <- function(task, config) !is.null(sev_dataset_get(sev_ba_dataset(task), config)$file)


sev_ee_count <- function(task, config){
  if(sev_from_file(task, config)){
    fires <- sev_task_fires_file(task, config)
    return(list(n = nrow(fires), areaHa = sum(fires$area_ha)))
  }
  # Broken polygons have no limits and an infinite area. Jobs leave them out too
  fires <- sev_task_fires(task, config)$filter(ee$Filter$lt("area_ha", 1e9))
  list(n = fires$size()$getInfo(), areaHa = fires$aggregate_sum("area_ha")$getInfo())
}


# Number of fires of a collection, and the shapes of some of them
sev_ee_size <- function(fires) fires$size()$getInfo()

sev_ee_shapes <- function(fires, from, n){
  part <- ee$FeatureCollection(fires$toList(as.integer(n), as.integer(from)))
  sf::st_read(reticulate::import("json")$dumps(part$getInfo()), quiet = TRUE)
}


sev_ee_submit <- function(task, indicators, fires, name, requestID, config){

  res   <- sev_spatial_resolution(task)
  image <- sev_gee_severity(task, sev_batch_fires(task, fires$id, res, config, fires$fireDate), config, indicators)

  geeTask <- sev_gee_export(image, name, region = sev_fires_extent(fires, res), crs = sev_task_crs(task, config),
                            resolution = res, config = config, requestID = requestID)
  return(as.character(geeTask$id))
}


# Fires of a batch: from the asset, or sent with the request when they are in a file
sev_batch_fires <- function(task, ids, resolution, config, dates = NULL){

  if(!sev_from_file(task, config)){
    return(sev_fires_subset(sev_task_fires(task, config), ids))
  }
  fires <- sev_task_fires_file(task, config)
  row   <- match(ids, fires$fire_id)
  if(anyNA(row) || (!is.null(dates) && any(as.character(dates) != as.character(fires$fire_date[row])))){
    stop("The file of fires has changed. Use sev_job_retry(from = \"prepare\").")
  }
  return(sev_fires_to_ee(fires[row, ], resolution))
}


# State, error and cost of exports, in the order of the numbers given
sev_ee_status <- function(ids){

  # Read as text, because R cannot hold the large numbers that Earth Engine uses for time
  ee_py <- reticulate::import("ee", convert = FALSE)
  json  <- reticulate::import("json")
  res   <- jsonlite::fromJSON(json$dumps(ee_py$data$getTaskStatus(as.list(ids))), simplifyVector = FALSE)

  get <- function(x, nm, none) if(is.null(x[[nm]])) none else x[[nm]]
  data.frame(id    = ids,
             state = vapply(res, get, "", nm = "state", none = "UNKNOWN"),
             error = vapply(res, get, "", nm = "error_message", none = NA_character_),
             eecu  = vapply(res, function(x) as.numeric(get(x, "batch_eecu_usage_seconds", NA)), 0) / 3600)
}


# Find exports by name. Returns their numbers, named with the export.
sev_ee_find <- function(names){

  ee_py <- reticulate::import("ee", convert = FALSE)
  json  <- reticulate::import("json")
  res   <- jsonlite::fromJSON(json$dumps(ee_py$data$listOperations()), simplifyVector = FALSE)

  desc <- vapply(res, function(x) if(is.null(x$metadata$description)) "" else x$metadata$description, "")
  id   <- vapply(res, function(x) basename(x$name), "")
  out  <- id[match(names, desc)]
  names(out) <- names
  return(out)
}


sev_ee_cancel <- function(ids){
  for(id in ids) try(ee$data$cancelTask(id), silent = TRUE)
}
