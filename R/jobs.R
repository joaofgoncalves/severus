
## ----------------------------------------------------------------------------------- ##
## PLAN AND ADD JOBS ----
## ----------------------------------------------------------------------------------- ##


#' Preview jobs
#'
#' Shows the jobs that a set of tasks would create, with problems, the date when they
#' can be complete and the expected cost. Nothing is saved and no quota is used.
#'
#' @param tasks Tasks from [sev_task_generate()].
#' @param count Count the fires in Google Earth Engine? This is needed for the expected
#' cost. Needs a connection: see [sev_connect()].
#' @param config Settings created with [sev_config()].
#'
#' @return A data frame with one row per job: main parameters, `indicators`, `ok`,
#' `message`, `completeOn`, and with `count = TRUE` also `nFires`, `areaHa` and
#' `eecuEstimate` (EECU-hours).
#'
#' @examples
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
#'                            severityIndicator = c("DELTA", "RBR"),
#'                            burntAreaDataset = "MyFires", referenceYear = 2021:2022,
#'                            postFireRef = 3, config = config)
#' sev_job_plan(tasks, config = config)
#'
#' @export
#'

sev_job_plan <- function(tasks, count = FALSE, config = sev_config_get()){

  jobs <- sev_group_tasks(tasks)

  # Empty for the jobs that cannot be calculated
  if(count){
    jobs[c("nFires", "areaHa", "eecuEstimate")] <- NA_real_
    sev_progress(0, nrow(jobs), "job")
  }

  for(i in seq_len(nrow(jobs))){

    task  <- sev_job_task(as.list(jobs[i, ]))
    check <- sev_task_check(task, config)

    jobs$ok[i]         <- check$ok
    jobs$message[i]    <- paste(c(check$problems, check$warnings), collapse = " ")
    jobs$completeOn[i] <- as.character(check$completeOn)

    if(count && check$ok){
      sev_ensure_connected(config, drive = FALSE)
      size <- sev_ee_count(task, config)
      jobs$nFires[i]       <- size$n
      jobs$areaHa[i]       <- size$areaHa
      jobs$eecuEstimate[i] <- sev_eecu_estimate(sev_sat_code(task), size$n, size$areaHa, config)$eecu
    }
    if(count) sev_progress(i, nrow(jobs), "job")
  }
  return(jobs)
}


# The same text for tasks of the same job
sev_job_key <- function(x) do.call(paste, c(lapply(x[SEV_JOB_FIELDS], as.character), sep = "\r"))


# One row per job: tasks that differ only in the severity indicator are joined
sev_group_tasks <- function(tasks){

  tasks <- as.data.frame(tasks)
  key   <- sev_job_key(tasks)
  first <- !duplicated(key)

  jobs            <- tasks[first, SEV_JOB_FIELDS, drop = FALSE]
  jobs$indicators <- vapply(unique(key), function(k){
    paste(unique(tasks$severityIndicator[key == k]), collapse = ",")
  }, "")
  rownames(jobs) <- NULL
  return(jobs)
}


#' Add jobs
#'
#' Saves jobs in the project database, ready for [sev_job_run()]. Tasks that differ
#' only in the severity indicator become one job, because the indicators are calculated
#' from the same images.
#'
#' A job keeps a copy of the settings that change its results, such as masks, dataset
#' and projection. Later changes in the settings only affect new jobs.
#'
#' @param tasks Tasks from [sev_task_generate()].
#' @param provisional Run even if the time windows of the last fires have not ended?
#' If `FALSE`, the job waits until they have. Provisional products say so in the
#' metadata.
#' @param note Free text.
#' @param config Settings created with [sev_config()].
#'
#' @return The numbers of the new jobs, invisibly. Jobs that already exist are not added
#' again.
#'
#' @examples
#' # Planning needs no connection to Google
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
#'                      projectDir = tempfile("severus"))
#' tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR",
#'                            severityIndicator = c("DELTA", "RBR"),
#'                            burntAreaDataset = "MyFires", referenceYear = 2020,
#'                            postFireRef = c(3, 6), config = config)
#' sev_job_add(tasks, config = config)
#' sev_job_list(config = config)
#'
#' @export
#'

sev_job_add <- function(tasks, provisional = FALSE, note = NA, config = sev_config_get()){

  jobs <- sev_job_plan(tasks, config = config)

  if(any(!jobs$ok)){
    stop("Nothing was added. ", paste(unique(jobs$message[!jobs$ok]), collapse = " "), call. = FALSE)
  }
  version <- sev_version_check(config)
  if(!version$ok) cli::cli_alert_warning("Version {version$version}: {version$message}")

  ids <- sev_db(config, function(con){
    DBI::dbWithTransaction(con, {

      ids <- integer()
      for(i in seq_len(nrow(jobs))){

        job  <- as.list(jobs[i, ])
        text <- as.character(sev_job_config_text(config, job$burntAreaDataset, job$baseIndex))
        # Jobs of version 0.3.0 did not keep the automatic projection
        old  <- as.character(sev_job_config_text(config, job$burntAreaDataset, job$baseIndex, resolved = FALSE))

        same <- sev_db_get(con, paste(
          "SELECT jobID, stage, config FROM jobs WHERE status != 'cancelled' AND indicators = ? AND",
          paste("coalesce(", SEV_JOB_FIELDS, ", '') = coalesce(?, '')", collapse = " AND ")),
          job$indicators, job$satCode, job$procLevel, job$modisProduct, job$baseIndex,
          job$burntAreaDataset, job$referenceYear, job$preFireRef, job$preFireType,
          job$postFireRef, job$minFireSize, job$crsCode, job$crsName)
        same <- same[sev_job_same_text(same$config) %in% sev_job_same_text(c(text, old)), ]

        if(nrow(same) > 0){
          # Only the batches can be different, and they can change until the job starts
          if(same$stage[1] == "prepare" && !(same$config[1] %in% c(text, old))){
            sev_db_set(con, "jobs", same$jobID[1], config = text)
            sev_db_log(con, "Changed: batches", jobID = same$jobID[1])
            cli::cli_alert_info("Job {same$jobID[1]} is the same, and now has the new batches.")
          }else{
            cli::cli_alert_warning("Not added: it is the same as job {same$jobID[1]}.")
          }
          next
        }

        DBI::dbAppendTable(con, "jobs", data.frame(
          jobs[i, c(SEV_JOB_FIELDS, "indicators", "completeOn")],
          jobUID = substr(uuid::UUIDgenerate(), 1, 8), status = "ready", stage = "prepare",
          provisional = as.integer(provisional), note = as.character(note), config = text,
          created = sev_now(), updated = sev_now()))

        id  <- sev_db_get(con, "SELECT last_insert_rowid() AS id")$id
        ids <- c(ids, id)
        sev_db_log(con, "Added", jobID = id, stage = "prepare")
      }
      ids
    })
  })
  return(invisible(as.integer(ids)))
}


#' Change or remove jobs
#'
#' `sev_job_edit()` changes the parameters of a job that has not started.
#' `sev_job_remove()` deletes jobs from the database, with their messages, list of fires and
#' cost. Product files are kept.
#'
#' @param jobID Job number, from [sev_job_list()]. `sev_job_remove()` accepts several,
#' for example `sev_job_list("done")$jobID` for all finished jobs.
#' @param ... New values, for example `postFireRef = 6`. Any parameter of
#' [sev_task_generate()] can be changed, and also `provisional` and `note`.
#' @param config Settings created with [sev_config()].
#'
#' @return The job numbers, invisibly.
#'
#' @examples
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
#'                      projectDir = tempfile("severus"))
#' tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR",
#'                            severityIndicator = c("DELTA", "RBR"),
#'                            burntAreaDataset = "MyFires", referenceYear = 2020,
#'                            postFireRef = c(3, 6), config = config)
#' sev_job_add(tasks, config = config)
#' sev_job_edit(1, minFireSize = 50, note = "Only large fires", config = config)
#' sev_job_remove(2, config = config)
#'
#' @export
#'

sev_job_edit <- function(jobID, ..., config = sev_config_get()){

  new <- list(...)

  sev_db(config, function(con){

    job <- sev_db_job(con, jobID)
    if(job$stage != "prepare" && !all(names(new) == "note")){
      stop("Job ", jobID, " has started. Use sev_job_retry(", jobID,
           ", from = \"prepare\") first, or add another job.", call. = FALSE)
    }

    fields  <- setdiff(SEV_JOB_FIELDS, c("crsCode", "crsName"))
    allowed <- c(fields, "severityIndicator", "provisional", "note")
    unknown <- setdiff(names(new), allowed)
    if(length(new) == 0 || is.null(names(new)) || length(unknown) > 0){
      stop("Give the values to change by name: ", paste(allowed, collapse = ", "), ".", call. = FALSE)
    }

    # Make the task again with the new values, so they are checked
    values <- c(job[fields], list(severityIndicator = strsplit(job$indicators, ",")[[1]]))
    params <- new[names(new) %in% names(values)]
    values[names(params)] <- params
    values$config <- sev_job_config(job, config)
    group <- sev_job_plan(do.call(sev_task_generate, values), config = values$config)

    if(nrow(group) != 1) stop("Each parameter must have one value.", call. = FALSE)
    if(!group$ok) stop(group$message, call. = FALSE)

    sets <- as.list(group[c(fields, "indicators", "completeOn")])
    sets$provisional <- as.integer(if(is.null(new$provisional)) job$provisional else new$provisional)
    sets$note        <- if(is.null(new$note)) job$note else as.character(new$note)
    sets$status      <- if(job$status == "waiting") "ready" else job$status

    do.call(sev_db_set, c(list(con, "jobs", jobID), sets))
    sev_db_log(con, paste("Changed:", paste(names(new), collapse = ", ")), jobID = jobID)
  })
  return(invisible(jobID))
}


#' @rdname sev_job_edit
#' @export

sev_job_remove <- function(jobID, config = sev_config_get()){

  sev_db(config, function(con){
    for(id in jobID){
      job <- sev_db_job(con, id)
      if(job$status == "running"){
        stop("Job ", id, " is running. Use sev_job_cancel(", id, ") first.", call. = FALSE)
      }
      unlink(sev_work_dir(job, config), recursive = TRUE)
      for(tb in c("fires", "batches", "products", "log", "jobs")){
        DBI::dbExecute(con, sprintf("DELETE FROM %s WHERE jobID = ?", tb), params = list(id))
      }
    }
  })
  return(invisible(jobID))
}


## ----------------------------------------------------------------------------------- ##
## LOOK AT JOBS ----
## ----------------------------------------------------------------------------------- ##


#' List jobs, batches, fires, products and messages
#'
#' Reads the project database. Nothing is changed and no connection is needed, so these
#' functions can be used while another session runs the jobs.
#'
#' @param status Show only jobs with these states: `"waiting"`, `"ready"`, `"running"`,
#' `"done"`, `"failed"` or `"cancelled"`.
#' @param jobID Job numbers. If `NULL`, all jobs.
#' @param n Number of messages, the most recent ones.
#' @param config Settings created with [sev_config()].
#'
#' @return A data frame. In `sev_job_list()`, `progress` is the share of batches that were
#' downloaded and costs are in EECU-hours. In `sev_job_fires()`, `fireID` is the identifier in
#' the dataset, and `id` the one that Earth Engine uses. Times are in UTC.
#'
#' @examples
#' config <- sev_config(projectDir = tempdir())
#' sev_job_list(config = config)
#'
#' @export
#'

sev_job_list <- function(status = NULL, config = sev_config_get()){

  out <- sev_db(config, function(con) sev_db_get(con, "
    SELECT j.*, (SELECT COUNT(*) FROM batches b WHERE b.jobID = j.jobID AND b.status = 'downloaded') AS nDone
    FROM jobs j ORDER BY j.jobID"))

  out$progress <- ifelse(out$status == "done", 1,
                         ifelse(is.na(out$nBatches) | out$nBatches == 0, 0, out$nDone / out$nBatches))
  out$provisional <- out$provisional == 1

  if(!is.null(status)){
    out <- out[out$status %in% status, , drop = FALSE]
  }
  rownames(out) <- NULL
  return(out[c("jobID", "status", "stage", "progress", "satCode", "modisProduct", "baseIndex",
               "indicators", "burntAreaDataset", "referenceYear", "preFireType", "preFireRef",
               "postFireRef", "minFireSize", "procLevel", "crsCode", "nFires", "areaHa", "nBatches",
               "eecuEstimate", "eecuUsed", "completeOn", "provisional", "error", "note",
               "created", "updated", "finished")])
}


#' @rdname sev_job_list
#' @export

sev_job_batches <- function(jobID = NULL, config = sev_config_get()){
  sev_job_rows("batches", "number", jobID, config)
}


#' @rdname sev_job_list
#' @export

sev_job_fires <- function(jobID = NULL, config = sev_config_get()){
  out <- sev_job_rows("fires", "fireDate", jobID, config)
  out$fireDate <- as.Date(out$fireDate)
  return(out)
}


#' @rdname sev_job_list
#' @export

sev_job_products <- function(jobID = NULL, config = sev_config_get()){
  out <- sev_job_rows("products", "productID", jobID, config)
  out <- out[!is.na(out$created), ]   # the others are being written
  out$provisional <- out$provisional == 1
  out$exists      <- file.exists(out$path)
  return(out)
}


#' @rdname sev_job_list
#' @export

sev_job_log <- function(jobID = NULL, n = 50, config = sev_config_get()){
  out <- sev_job_rows("log", "logID", jobID, config)
  return(utils::tail(out, n))
}


sev_job_rows <- function(table, order, jobID, config){
  sev_db(config, function(con){
    where <- if(is.null(jobID)) "" else paste("WHERE jobID IN", sev_sql_ids(jobID))
    sev_db_get(con, sprintf("SELECT * FROM %s %s ORDER BY jobID, %s", table, where, order))
  })
}


#' Save and read jobs as CSV
#'
#' `sev_job_export()` saves the list of jobs, to look at or edit in a spreadsheet.
#' `sev_job_import()` adds jobs from a CSV file with the same column names. Only the
#' parameters are read, with the settings of the current session.
#'
#' @param path Path of the CSV file.
#' @param config Settings created with [sev_config()].
#' @param ... Other arguments of [sev_job_add()].
#'
#' @return `sev_job_export()` returns the path and `sev_job_import()` the new job numbers,
#' invisibly.
#'
#' @examples
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
#'                      projectDir = tempfile("severus"))
#' tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR",
#'                            severityIndicator = c("DELTA", "RBR"),
#'                            burntAreaDataset = "MyFires", referenceYear = 2020,
#'                            postFireRef = c(3, 6), config = config)
#' sev_job_add(tasks, config = config)
#' path <- tempfile(fileext = ".csv")
#' sev_job_export(path, config = config)
#' read.csv(path)[c("satCode", "referenceYear", "postFireRef")]
#'
#' @export
#'

sev_job_export <- function(path, config = sev_config_get()){
  write.csv(sev_job_list(config = config), path, row.names = FALSE, na = "", fileEncoding = "UTF-8")
  return(invisible(path))
}


#' @rdname sev_job_export
#' @export

sev_job_import <- function(path, ..., config = sev_config_get()){

  tab    <- read.csv(path, na.strings = c("", "NA"), stringsAsFactors = FALSE, fileEncoding = "UTF-8")
  needed <- c("satCode", "baseIndex", "indicators", "burntAreaDataset", "referenceYear", "postFireRef")
  if(!all(needed %in% names(tab))){
    stop("The file needs the columns ", paste(needed, collapse = ", "), ".", call. = FALSE)
  }

  other <- intersect(c("procLevel", "modisProduct", "preFireRef", "preFireType", "minFireSize"), names(tab))
  tasks <- lapply(seq_len(nrow(tab)), function(i){
    row  <- as.list(tab[i, ])
    vals <- c(row[setdiff(needed, "indicators")], row[other[!is.na(unlist(row[other]))]])
    vals$severityIndicator <- trimws(strsplit(row$indicators, ",")[[1]])
    do.call(sev_task_generate, c(vals, list(config = config)))
  })
  return(invisible(sev_job_add(do.call(rbind, tasks), ..., config = config)))
}
