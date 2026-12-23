
## ----------------------------------------------------------------------------------- ##
## JOB DATABASE ----
## ----------------------------------------------------------------------------------- ##

# One SQLite file per project folder. See dev/job-engine.md for the design.


sev_db_path <- function(config = sev_config_get()){
  file.path(config$projectDir, "severus.sqlite")
}


# Fields that define a job. Tasks that differ only in the indicator share a job.
SEV_JOB_FIELDS <- c("satCode", "procLevel", "modisProduct", "baseIndex", "burntAreaDataset",
                    "referenceYear", "preFireRef", "preFireType", "postFireRef", "minFireSize",
                    "crsCode", "crsName")


# Open the database (created when needed), run a function and close it
sev_db <- function(config, fun){

  path <- sev_db_path(config)
  dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)

  con <- DBI::dbConnect(RSQLite::SQLite(), path)
  on.exit(DBI::dbDisconnect(con), add = TRUE)

  # Wait when another session is writing
  DBI::dbExecute(con, "PRAGMA busy_timeout = 15000")

  if(!DBI::dbExistsTable(con, "log")){
    DBI::dbWithTransaction(con, sev_db_create(con))
  }
  # Projects of version 0.3.0
  if(DBI::dbGetQuery(con, "PRAGMA user_version")[[1]] == 1){
    if(!("fireID" %in% DBI::dbListFields(con, "fires"))) DBI::dbExecute(con, "ALTER TABLE fires ADD COLUMN fireID TEXT")
    DBI::dbExecute(con, "PRAGMA user_version = 2")
  }
  fun(con)
}


sev_db_create <- function(con){

  sql <- c(
    "CREATE TABLE IF NOT EXISTS jobs (
       jobID INTEGER PRIMARY KEY AUTOINCREMENT, jobUID TEXT, status TEXT, stage TEXT,
       satCode TEXT, procLevel TEXT, modisProduct TEXT, baseIndex TEXT, indicators TEXT,
       burntAreaDataset TEXT, referenceYear INTEGER, preFireRef INTEGER, preFireType TEXT,
       postFireRef INTEGER, minFireSize REAL, crsCode TEXT, crsName TEXT,
       provisional INTEGER DEFAULT 0, completeOn TEXT, nFires INTEGER, areaHa REAL,
       nBatches INTEGER, eecuEstimate REAL, eecuUsed REAL, attempts INTEGER DEFAULT 0,
       error TEXT, note TEXT, config TEXT, created TEXT, updated TEXT, finished TEXT)",
    "CREATE TABLE IF NOT EXISTS batches (
       batchID INTEGER PRIMARY KEY AUTOINCREMENT, jobID INTEGER, number INTEGER, status TEXT,
       name TEXT, requestID TEXT, geeID TEXT, geeState TEXT, attempts INTEGER DEFAULT 0,
       nFires INTEGER, areaHa REAL, eecuEstimate REAL, eecuUsed REAL DEFAULT 0, files TEXT,
       error TEXT, submitted TEXT, finished TEXT)",
    "CREATE TABLE IF NOT EXISTS fires (
       jobID INTEGER, batchID INTEGER, id TEXT, fireDate TEXT, areaHa REAL,
       xmin REAL, ymin REAL, xmax REAL, ymax REAL, fireID TEXT)",
    "CREATE TABLE IF NOT EXISTS products (
       productID INTEGER PRIMARY KEY AUTOINCREMENT, jobID INTEGER, layer TEXT, path TEXT,
       provisional INTEGER, created TEXT)",
    "CREATE TABLE IF NOT EXISTS log (
       logID INTEGER PRIMARY KEY AUTOINCREMENT, time TEXT, jobID INTEGER, batchID INTEGER,
       level TEXT, stage TEXT, message TEXT)",
    "CREATE INDEX IF NOT EXISTS batches_job ON batches (jobID)",
    "CREATE INDEX IF NOT EXISTS fires_batch ON fires (batchID)",
    "CREATE INDEX IF NOT EXISTS fires_job ON fires (jobID)",
    "PRAGMA user_version = 2")

  for(x in sql) DBI::dbExecute(con, x)
}


sev_now <- function() format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")


# Images have dates in UTC, so this is the day that decides if a time window has ended
sev_today <- function() as.Date(format(Sys.time(), "%Y-%m-%d", tz = "UTC"))


sev_db_get <- function(con, sql, ...){
  params <- unname(list(...))
  if(length(params) == 0) DBI::dbGetQuery(con, sql) else DBI::dbGetQuery(con, sql, params = params)
}


# Change some fields of one row
sev_db_set <- function(con, table, id, ...){

  values <- lapply(list(...), function(x) if(is.null(x)) NA else x)
  key    <- c(jobs = "jobID", batches = "batchID")[[table]]
  if(table == "jobs") values$updated <- sev_now()

  DBI::dbExecute(con, sprintf("UPDATE %s SET %s WHERE %s = ?", table,
                              paste(names(values), "= ?", collapse = ", "), key),
                 params = unname(c(values, id)))
}


sev_db_log <- function(con, message, jobID = NA, batchID = NA, stage = NA, level = "info",
                       verbose = FALSE){

  DBI::dbExecute(con, "INSERT INTO log (time, jobID, batchID, level, stage, message)
                       VALUES (?, ?, ?, ?, ?, ?)",
                 params = list(sev_now(), jobID, batchID, level, stage, message))

  if(verbose){
    text <- paste0(if(!is.na(jobID)) paste0("Job ", jobID, ": "), message)
    switch(level, error = cli::cli_alert_danger("{text}"),
           warning = cli::cli_alert_warning("{text}"), cli::cli_alert_info("{text}"))
  }
}


# Several job numbers for "WHERE jobID IN (...)"
sev_sql_ids <- function(ids) paste0("(", paste(as.integer(ids), collapse = ", "), ")")


# One job as a list, or an error
sev_db_job <- function(con, jobID){
  job <- sev_db_get(con, "SELECT * FROM jobs WHERE jobID = ?", as.integer(jobID))
  if(nrow(job) != 1){
    stop("There is no job ", jobID, ". See sev_job_list().", call. = FALSE)
  }
  return(as.list(job))
}


# Job as a task, for the functions that calculate and name products
sev_job_task <- function(job, indicator = NULL){
  indicators <- strsplit(job$indicators, ",")[[1]]
  task <- as.data.frame(job[SEV_JOB_FIELDS])
  task$severityIndicator <- if(is.null(indicator)) indicators[1] else indicator
  class(task) <- c("task", "data.frame")
  return(task)
}


## ----------------------------------------------------------------------------------- ##
## SETTINGS OF A JOB ----
## ----------------------------------------------------------------------------------- ##


# Settings that change the values or names of the products. They are saved with each job.
SEV_JOB_CONFIG <- c("projectCode", "productVersion", "productVersionFull", "crs", "region",
                    "fireYearStart", "s2CloudMask", "s2ClearScore", "maskDilated", "maskSnow",
                    "fireLoop", "batches", "batchFires", "batchWidth", "extraLayers")


# These only decide how the work is divided. The products are the same.
SEV_JOB_DIVISION <- c("fireLoop", "batches", "batchFires", "batchWidth")

# Settings of a job as text without them, to find jobs with the same products
sev_job_same_text <- function(text){
  vapply(text, function(x){
    x <- jsonlite::fromJSON(x, simplifyVector = FALSE)
    as.character(jsonlite::toJSON(x[setdiff(names(x), SEV_JOB_DIVISION)], auto_unbox = TRUE, null = "null", digits = NA))
  }, "", USE.NAMES = FALSE)
}


sev_job_config_text <- function(config, dataset, baseIndex, resolved = TRUE){
  out <- config[SEV_JOB_CONFIG]
  out$region  <- if(!is.null(config$region)) as.list(config$region)
  out$dataset <- unclass(sev_dataset_get(dataset, config))
  # An automatic projection depends on all datasets, and the job only keeps its own
  if(resolved && identical(config$crs, "auto")){
    out$crsResolved <- sev_crs_resolve(config)
  }
  if(!is.null(config$indices[[baseIndex]])){
    out$index <- unclass(config$indices[[baseIndex]])
  }
  jsonlite::toJSON(out, auto_unbox = TRUE, null = "null", digits = NA)
}


# Saved settings, with the account and folders of this session
sev_job_config <- function(job, config){

  saved   <- jsonlite::fromJSON(job$config)
  dataset <- do.call(sev_dataset, saved$dataset[names(saved$dataset) %in% names(formals(sev_dataset))])

  out <- config
  for(nm in SEV_JOB_CONFIG){
    out[nm] <- list(saved[[nm]])
  }
  out["crsResolved"] <- list(saved$crsResolved)
  if(!is.null(saved$region)){
    out$region <- sev_check_bbox(unlist(saved$region))
  }
  out$datasets <- list(dataset)
  names(out$datasets) <- dataset$name
  if(!is.null(saved$index)){
    out$indices[[saved$index$code]] <- do.call(sev_index, saved$index)
  }
  return(out)
}
