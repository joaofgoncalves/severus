
## ----------------------------------------------------------------------------------- ##
## PROCESSING QUOTA (EECU) ----
## ----------------------------------------------------------------------------------- ##


#' Earth Engine use this month
#'
#' Gets the processing used by the Google Cloud project in the current month, from all
#' tools and users, and compares it with the quota in the settings. Earth Engine
#' measures processing in EECU-hours. Quotas start again on the first day of the
#' month, Pacific Time.
#'
#' The value comes from Google Cloud Monitoring and can be some minutes late.
#'
#' @param config Settings created with [sev_config()]: `geeProject` and `eecuQuota`.
#' @param now Date and time. The month that contains it is used.
#'
#' @return A list with `month`, `used`, `quota` and `left` (EECU-hours), and `share`
#' (0 to 1). Values that are not known are `NA`.
#'
#' @examples
#' \dontrun{
#' sev_eecu_usage(sev_config(geeProject = "my-project", eecuQuota = 1000))
#' }
#'
#' @export
#'

sev_eecu_usage <- function(config = sev_config_get(), now = Sys.time()){

  if(is.null(config$geeProject)){
    stop("Set geeProject in sev_config().", call. = FALSE)
  }

  tz    <- "America/Los_Angeles"
  month <- format(now, "%Y-%m", tz = tz)
  start <- as.POSIXct(paste0(month, "-01 00:00:00"), tz = tz)
  iso   <- function(x) format(x, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")

  used  <- 0
  n     <- 0
  page  <- NULL

  repeat{
    res <- sev_google_api(
      paste0("https://monitoring.googleapis.com/v3/projects/", config$geeProject, "/timeSeries"),
      config,
      filter = paste0("metric.type = \"earthengine.googleapis.com/project/cpu/usage_time\" AND ",
                      "resource.type = \"earthengine.googleapis.com/Project\""),
      interval.startTime = iso(start), interval.endTime = iso(now),
      view = "FULL", pageSize = 100000, pageToken = page)

    for(series in res$timeSeries){
      values <- vapply(series$points, function(p) as.numeric(unlist(p$value)[1]), 0)
      used   <- used + sum(values)
      n      <- n + length(values)
    }
    page <- res$nextPageToken
    if(is.null(page) || page == "") break
  }

  # No values can mean no use or late values, so it is not reported as zero
  used <- if(n == 0) NA_real_ else used / 3600

  return(sev_usage_list(month, used, config$eecuQuota))
}


sev_usage_list <- function(month, used, quota){
  quota <- if(is.null(quota)) NA_real_ else quota
  list(month = month, used = used, quota = quota, left = max(quota - used, 0),
       share = used / quota)
}


#' Expected Earth Engine cost
#'
#' Estimates the processing needed for a job, from the number of fires and the burned area.
#' The finished jobs of the project with the same satellite are used to correct the
#' estimate. Before there are any, general values are used, which can be wrong by several
#' times, because cost depends on the number of images and on the distance between fires.
#'
#' @param satCode Satellite code. See [sev_sensors()].
#' @param nFires Number of fires.
#' @param areaHa Burned area, in hectares.
#' @param config Settings created with [sev_config()].
#'
#' @return A list with `eecu` (EECU-hours) and `basis`: the number of past jobs, or
#' "general value".
#'
#' @examples
#' sev_eecu_estimate("S2MSI", nFires = 40, areaHa = 5000,
#'                   config = sev_config(projectDir = tempdir()))
#'
#' @export
#'

sev_eecu_estimate <- function(satCode, nFires, areaHa, config = sev_config_get()){

  general <- sev_eecu_general(satCode, nFires, areaHa)

  if(file.exists(sev_db_path(config))){
    past <- sev_db(config, function(con){
      sev_db_get(con, "SELECT SUM(eecuUsed) AS eecu, SUM(nFires) AS fires, SUM(areaHa) AS area, COUNT(*) AS n
                       FROM jobs WHERE status = 'done' AND eecuUsed > 0 AND nFires > 0 AND satCode = ?", satCode)
    })
    if(past$n > 0){
      return(list(eecu  = general * past$eecu / sev_eecu_general(satCode, past$fires, past$area),
                  basis = paste(past$n, "past job(s)")))
    }
  }
  return(list(eecu = general, basis = "general value"))
}


# General cost in EECU-hours. Values measured in 2026 with 135 fires of all sizes, in
# batches of up to 50 (`dev/job-engine.md`).
sev_eecu_general <- function(satCode, nFires, areaHa){
  rate <- SEV_EECU_RATE[[satCode]]
  nFires * rate + areaHa / 1000 * rate / 4
}

# Per fire
SEV_EECU_RATE <- c(S2MSI = 0.012, L5TM = 0.006, L7ETM = 0.008, L8OLI = 0.006, L9OLI = 0.006, LTH = 0.010,
                   MOD = 0.001, MYD = 0.001, HLS = 0.012, HLSL30 = 0.005, HLSS30 = 0.008,
                   VIIRS = 0.0005, VNP13A1 = 0.0005, VJ213A1 = 0.0005)


# Use of the month for the engine: from Google or, if that fails, from the past jobs
sev_eecu_now <- function(con, config){

  use <- if(is.null(config$geeProject)) NULL else {
    tryCatch(sev_eecu_usage(config), error = function(e) NULL)
  }
  if(!is.null(use) && !is.na(use$used)) return(use)

  month <- format(Sys.time(), "%Y-%m", tz = "America/Los_Angeles")
  used  <- sev_db_get(con, "SELECT SUM(eecuUsed) AS x FROM batches WHERE substr(finished, 1, 7) = ?", month)$x
  return(sev_usage_list(month, if(is.na(used)) 0 else used, config$eecuQuota))
}
