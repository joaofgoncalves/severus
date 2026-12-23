
## ----------------------------------------------------------------------------------- ##
## SENSORS ----
## ----------------------------------------------------------------------------------- ##


#' Satellites available
#'
#' Lists the satellites and products that can be used, their pixel size and the period
#' with data in Google Earth Engine.
#'
#' @return A data frame with one row per satellite code and MODIS product: `satCode`,
#' `modisProduct`, `name`, `resolution` (metres), `start` and `end` (`NA` while the
#' satellite is active), and `lagDays`, the usual wait until images are available.
#'
#' @details
#' `lagDays` is an approximate value, used to decide when a time window is complete.
#' Landsat images take longest because the final version (Tier 1) is published some
#' weeks after the image is taken.
#'
#' `LTH` joins all Landsat satellites.
#'
#' @examples
#' sev_sensors()
#'
#' @export
#'

sev_sensors <- function(){

  sensors <- read.csv(text = "
satCode,modisProduct,name,resolution,start,end,lagDays
S2MSI,,Sentinel-2a/b/c/MSI,20,2017-03-28,,5
L5TM,,Landsat-5/TM,30,1984-03-16,2012-05-05,30
L7ETM,,Landsat-7/ETM+,30,1999-05-28,2024-01-19,30
L8OLI,,Landsat-8/OLI,30,2013-03-18,,30
L9OLI,,Landsat-9/OLI,30,2021-10-31,,30
LTH,,\"Landsat Harmonized (LT-5,7,8,9)\",30,1984-03-16,,30
MOD,MOD09A1,Terra/MODIS,500,2000-02-18,2026-12-01,20
MOD,MOD13Q1,Terra/MODIS,250,2000-02-18,2026-12-01,30
MYD,MYD09A1,Aqua/MODIS,500,2002-07-04,,20
MYD,MYD13Q1,Aqua/MODIS,250,2002-07-04,,30
", na.strings = "", strip.white = TRUE)

  sensors$start <- as.Date(sensors$start)
  sensors$end   <- as.Date(sensors$end)

  return(sensors)
}


# One row of the sensor table. Level 1 Sentinel-2 images start earlier.
sev_sensor_get <- function(satCode, modisProduct = NA, procLevel = "L2A"){

  sensors <- sev_sensors()
  idx     <- sensors$satCode %in% satCode

  if(any(!is.na(sensors$modisProduct[idx]))){
    idx <- idx & sensors$modisProduct %in% modisProduct
  }
  if(sum(idx) != 1){
    stop("Satellite not available: ", satCode,
         if(!is.null(modisProduct) && !is.na(modisProduct)) paste0(" / ", modisProduct),
         ". See sev_sensors().", call. = FALSE)
  }

  out <- as.list(sensors[idx, ])
  if(satCode == "S2MSI" && procLevel %in% c("L1", "L1C")){
    out$start <- as.Date("2015-06-27")
  }
  return(out)
}


# Satellites joined in a task: all Landsat with images between two dates, or one
sev_sensor_members <- function(satCode, from = NULL, to = NULL){

  if(satCode != "LTH"){
    return(satCode)
  }

  members <- c("L5TM", "L7ETM", "L8OLI", "L9OLI")

  if(!is.null(from) && !is.null(to)){
    active <- vapply(members, function(x){
      s <- sev_sensor_get(x)
      s$start <= to && (is.na(s$end) || s$end >= from)
    }, logical(1))
    members <- members[active]
  }
  return(members)
}


## ----------------------------------------------------------------------------------- ##
## TIME WINDOWS ----
## ----------------------------------------------------------------------------------- ##


# Years between the pre- and post-fire windows (homologous year). It grows for windows
# that end after 12, 24, ... months, so the pre-fire window is always before the fire.
sev_window_years <- function(task) max(ceiling(sev_post_window_days(task) / 365))


# First and last day of the pre- and post-fire windows of one ignition date
sev_window_dates <- function(task, fireDate){

  fireDate <- as.Date(fireDate)
  days     <- sev_post_window_days(task)
  post     <- fireDate + days

  if(sev_pre_fire_type(task) %in% c("fixed", "fix", "f")){
    pre <- fireDate + c(-30 * sev_pre_fire_ref(task), 0)
  }else{
    # Same shift as in Earth Engine, where 29 February goes to 28 February
    lt      <- as.POSIXlt(post)
    lt$year <- lt$year - sev_window_years(task)
    pre     <- as.Date(lt)
    leap    <- format(post, "%m-%d") == "02-29" & format(pre, "%m-%d") == "03-01"
    pre[leap] <- pre[leap] - 1
  }

  return(list(pre = pre, post = post))
}


# First and last possible ignition date in the reference year of a task
sev_year_dates <- function(task, config = sev_config_get()){
  return(sev_year_limits(sev_reference_year(task), config$fireYearStart))
}


# A fire year has the name of the calendar year in which it starts
sev_year_limits <- function(year, startMonth = 1){
  start <- as.Date(sprintf("%d-%02d-01", as.integer(year), as.integer(startMonth)))
  end   <- as.Date(sprintf("%d-%02d-01", as.integer(year) + 1L, as.integer(startMonth))) - 1
  return(c(start, end))
}


#' Check a task before running it
#'
#' Looks for problems that would waste processing quota: no satellite images for the
#' time windows, an index that the satellite cannot provide, or a post-fire window that
#' is not complete yet. Nothing is sent to Google.
#'
#' Each fire has its own time window, counted from its ignition date. The product is
#' complete when the window of the last fire has ended and its images are available.
#'
#' @param task An object of class `task`, from [sev_task_get()].
#' @param config Settings created with [sev_config()].
#' @param fireDates First and last ignition dates, if known. Otherwise the limits of
#' the reference year are used.
#' @param today Date used to decide if the windows have ended.
#'
#' @return A list with `ok` (can it run?), `problems` and `warnings` (text), and
#' `completeOn`, the date from which the product is complete.
#'
#' @examples
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
#'                            severityIndicator = "RBR", burntAreaDataset = "MyFires",
#'                            referenceYear = 2017, postFireRef = 3, config = config)
#' sev_task_check(sev_task_get(tasks, taskID = 1), config)
#'
#' @export
#'

sev_task_check <- function(task, config = sev_config_get(), fireDates = NULL,
                           today = Sys.Date()){

  problems <- warnings <- character()

  sat    <- sev_sat_code(task)
  sensor <- sev_sensor_get(sat, sev_modis_product(task), sev_proc_level(task))

  # Can the satellite provide the index?
  for(member in sev_sensor_members(sat)){
    fun <- tryCatch(sev_get_index_fun(sev_base_index(task), member, sev_modis_product(task)),
                    error = function(e) NULL)
    if(is.null(fun)){
      problems <- c(problems, paste0("Index ", sev_base_index(task),
                                     " is not available for ", member, "."))
    }
  }
  if(sev_modis_product(task) %in% c("MOD13Q1", "MYD13Q1") &&
     !(sev_base_index(task) %in% c("NBR", "NDVI", "EVI", "CSI", "SAVI", "MSAVI", "GEMI", "BAI"))){
    problems <- c(problems, paste("Product", sev_modis_product(task),
                                  "does not have the bands for", paste0(sev_base_index(task), ".")))
  }

  if(config$maskSnow && sat == "S2MSI" && sev_proc_level(task) %in% c("L1", "L1C")){
    problems <- c(problems, "Snow cannot be masked in level 1 Sentinel-2 images.")
  }

  # Are there images for the first and last fires?
  if(is.null(fireDates)){
    fireDates <- sev_year_dates(task, config)
  }
  fireDates <- range(as.Date(fireDates))
  first     <- sev_window_dates(task, fireDates[1])
  last      <- sev_window_dates(task, fireDates[2])

  end <- if(is.na(sensor$end)) as.Date("9999-12-31") else sensor$end

  if(last$pre[2] < sensor$start || first$post[1] > end){
    problems <- c(problems, sprintf("%s has no images for these dates (it has them from %s to %s).",
                                    sat, sensor$start, if(is.na(sensor$end)) "now" else sensor$end))
  }else if(first$pre[1] < sensor$start || last$post[2] > end){
    warnings <- c(warnings, sprintf("Some fires will have no data: %s has images from %s to %s.",
                                    sat, sensor$start, if(is.na(sensor$end)) "now" else sensor$end))
  }

  if(sat == "S2MSI" && !(sev_proc_level(task) %in% c("L1", "L1C")) &&
     first$pre[1] < as.Date("2018-12-14") && length(problems) == 0){
    warnings <- c(warnings, paste("Some regions have no level 2 Sentinel-2 images before",
                                  "December 2018. Level 1 images (procLevel = \"L1C\") start in 2015."))
  }

  # Has the window of the last fire ended?
  completeOn <- last$post[2] + sensor$lagDays
  if(completeOn > today){
    warnings <- c(warnings, paste0("The time window of the last fires is not complete until ",
                                   completeOn, "."))
  }

  return(list(ok = length(problems) == 0, problems = problems, warnings = warnings,
              completeOn = completeOn))
}
