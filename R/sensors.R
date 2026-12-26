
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
#' satellite is active), `lagDays`, the usual wait until images are available, and `bands`,
#' the bands that a spectral index can use. All satellites have the same band names.
#'
#' @details
#' `lagDays` is an approximate value, used to decide when a time window is complete.
#' Landsat images take longest because the final version (Tier 1) is published some
#' weeks after the image is taken.
#'
#' `LTH` joins all Landsat satellites, `HLS` the two parts of NASA's Harmonized Landsat
#' Sentinel-2, and `VIIRS` the satellites S-NPP and NOAA-21.
#'
#' `HLS` has an image every few days, with Sentinel-2 adjusted to Landsat 8. `VIIRS`
#' (vegetation products of 16 days) continues the MODIS series: Terra stopped in December
#' 2026. Its bands are wider than those of MODIS, so do not mix the two in one series.
#'
#' @examples
#' sev_sensors()
#'
#' @export
#'

sev_sensors <- function(){

  sensors <- read.csv(text = "
satCode,modisProduct,name,resolution,start,end,lagDays,bands
S2MSI,,Sentinel-2a/b/c/MSI,20,2017-03-28,,5,Blue Green Red RE1 RE2 RE3 NIR RE4 SWIR1 SWIR2
L5TM,,Landsat-5/TM,30,1984-03-16,2012-05-05,30,Blue Green Red NIR SWIR1 SWIR2
L7ETM,,Landsat-7/ETM+,30,1999-05-28,2024-01-19,30,Blue Green Red NIR SWIR1 SWIR2
L8OLI,,Landsat-8/OLI,30,2013-03-18,,30,Coastal Blue Green Red NIR SWIR1 SWIR2
L9OLI,,Landsat-9/OLI,30,2021-10-31,,30,Coastal Blue Green Red NIR SWIR1 SWIR2
LTH,,\"Landsat Harmonized (LT-5,7,8,9)\",30,1984-03-16,,30,Blue Green Red NIR SWIR1 SWIR2
HLS,,Harmonized Landsat Sentinel-2 (L30 and S30),30,2013-04-11,,5,Blue Green Red NIR SWIR1 SWIR2
HLSL30,,Landsat-8/9 of HLS,30,2013-04-11,,5,Blue Green Red NIR SWIR1 SWIR2
HLSS30,,Sentinel-2 of HLS,30,2015-11-28,,5,Blue Green Red NIR SWIR1 SWIR2
MOD,MOD09A1,Terra/MODIS,500,2000-02-18,2026-12-01,20,Blue Green Red NIR NIR2 SWIR1 SWIR2
MOD,MOD13Q1,Terra/MODIS,250,2000-02-18,2026-12-01,30,Blue Red NIR SWIR2
MYD,MYD09A1,Aqua/MODIS,500,2002-07-04,,20,Blue Green Red NIR NIR2 SWIR1 SWIR2
MYD,MYD13Q1,Aqua/MODIS,250,2002-07-04,,30,Blue Red NIR SWIR2
VIIRS,,VIIRS of S-NPP and NOAA-21,500,2012-01-17,,60,Blue Green Red NIR NIR2 SWIR1 SWIR2
VNP13A1,,S-NPP/VIIRS,500,2012-01-17,,60,Blue Green Red NIR NIR2 SWIR1 SWIR2
VJ213A1,,NOAA-21/VIIRS,500,2023-02-10,,30,Blue Green Red NIR NIR2 SWIR1 SWIR2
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


# Earth Engine collections that a task uses, for the metadata
sev_task_collections <- function(task, config = sev_config_get()){
  years   <- sev_year_dates(task, config)
  members <- sev_sensor_members(sev_sat_code(task), from = years[1] - 365*sev_window_years(task),
                                to = years[2] + sev_post_window_days(task)[2])
  vapply(members, sev_collection_id, "", sev_proc_level(task), sev_modis_product(task), USE.NAMES = FALSE)
}


sev_collection_id <- function(satCode, procLevel, modisProduct){
  data <- sev_sensor_data(satCode)
  if(!is.null(data)) return(data$collection)
  if(satCode %in% c("MOD", "MYD")) return(paste0("MODIS/061/", modisProduct))
  surface <- procLevel %in% c("L2", "L2A")
  if(satCode == "S2MSI") return(if(surface) "COPERNICUS/S2_SR_HARMONIZED" else "COPERNICUS/S2_HARMONIZED")
  paste0("LANDSAT/", c(L5TM = "LT05", L7ETM = "LE07", L8OLI = "LC08", L9OLI = "LC09")[[satCode]], "/C02/T1_", if(surface) "L2" else "TOA")
}


# Satellites that are described only by data: the collection, its bands with the common
# names, and the functions that mask clouds and scale the values. To add one, write it here,
# in sev_sensors(), and its cost in SEV_EECU_RATE.
sev_sensor_data <- function(satCode){

  viirs <- c(Blue = "blue_reflectance", Green = "green_reflectance", Red = "red_reflectance",
             NIR   = "NIR_reflectance",
             NIR2  = "SWIR1_reflectance",   # 1.24 um, as the NIR2 of MODIS
             SWIR1 = "SWIR2_reflectance",   # 1.61 um
             SWIR2 = "SWIR3_reflectance",   # 2.25 um
             QA    = "pixel_reliability")

  # Values are already reflectance, so there is nothing to scale
  no_scale <- function(img) img

  sensors <- list(

    HLSL30 = list(
      collection = "NASA/HLS/HLSL30/v002",
      bands      = c(Blue = "B2", Green = "B3", Red = "B4", NIR = "B5", SWIR1 = "B6",
                     SWIR2 = "B7", QA = "Fmask"),
      mask       = sev_mask_clouds_hls,
      scale      = no_scale),

    # NIR is the narrow band (B8A), which is the one adjusted to Landsat 8
    HLSS30 = list(
      collection = "NASA/HLS/HLSS30/v002",
      bands      = c(Blue = "B2", Green = "B3", Red = "B4", NIR = "B8A", SWIR1 = "B11",
                     SWIR2 = "B12", QA = "Fmask"),
      mask       = sev_mask_clouds_hls,
      scale      = no_scale),

    VNP13A1 = list(
      collection = "NASA/VIIRS/002/VNP13A1",
      bands      = viirs,
      mask       = sev_mask_clouds_viirs,
      scale      = no_scale),

    VJ213A1 = list(
      collection = "NASA/VIIRS/002/VJ213A1",
      bands      = viirs,
      mask       = sev_mask_clouds_viirs,
      scale      = no_scale)
  )
  return(sensors[[satCode]])
}


# Satellites joined in a task: those with images between two dates, or only one
sev_sensor_members <- function(satCode, from = NULL, to = NULL){

  members <- switch(satCode,
                    LTH   = c("L5TM", "L7ETM", "L8OLI", "L9OLI"),
                    HLS   = c("HLSL30", "HLSS30"),
                    VIIRS = c("VNP13A1", "VJ213A1"))

  if(is.null(members)){
    return(satCode)
  }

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


# Days that each image joins. Composites have the date of their first day.
sev_composite_days <- function(satCode, modisProduct){
  if(satCode %in% c("VIIRS", "VNP13A1", "VJ213A1")) return(16)
  if(satCode %in% c("MOD", "MYD")) return(if(modisProduct %in% c("MOD13Q1", "MYD13Q1")) 16 else 8)
  return(1)
}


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

  # Composites must end before the fire. The window moves back and keeps its length.
  lastStart <- fireDate - (sev_composite_days(sev_sat_code(task), sev_modis_product(task)) - 1)
  pre       <- pre - max(0, as.numeric(pre[2] - lastStart))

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
#' time windows, an index that the satellite cannot provide, an indicator that is not
#' calculated with the index ([sev_indicator_check()]), or a post-fire window that is not
#' complete yet. Nothing is sent to Google.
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
                           today = sev_today()){

  problems <- warnings <- character()

  if(sev_post_fire_ref(task) < sev_pre_fire_ref(task)) problems <- SEV_WINDOW_TEXT

  sat    <- sev_sat_code(task)
  sensor <- sev_sensor_get(sat, sev_modis_product(task), sev_proc_level(task))

  # Can the satellite provide the index?
  for(member in sev_sensor_members(sat)){
    fun <- tryCatch(sev_get_index_fun(sev_base_index(task), member, sev_modis_product(task), config),
                    error = function(e) NULL)
    if(is.null(fun)){
      problems <- c(problems, paste0("Index ", sev_base_index(task),
                                     " is not available for ", member, "."))
    }
  }
  needed <- sev_formula_bands(sev_index_formula(sev_base_index(task), sat, config))
  absent <- setdiff(needed, strsplit(sensor$bands, " ")[[1]])
  if(length(absent) > 0 && length(problems) == 0){
    problems <- c(problems, paste0(if(is.na(sensor$modisProduct)) sat else sensor$modisProduct,
                                   " does not have the bands for ", sev_base_index(task), ": ",
                                   paste(absent, collapse = ", "), "."))
  }

  if(!is.null(sev_sensor_data(sev_sensor_members(sat)[1])) && sev_proc_level(task) %in% c("L1", "L1C")){
    problems <- c(problems, paste0(sat, " only has surface reflectance: use procLevel = \"L2A\"."))
  }

  problems <- c(problems, sev_indicator_check(sev_base_index(task), sev_severity_indicator(task), config))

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


SEV_WINDOW_TEXT <- paste("The post-fire window would start before the fire. The month in which it ends",
                         "(postFireRef) cannot be smaller than its length in months (preFireRef).")


# Snow before and after a fire looks the same and hides it, so say when it is likely and is
# not masked. The masks of VIIRS and of the MODIS vegetation products always remove it.
sev_snow_note <- function(latitude, satCode, modisProduct, config){

  always <- sev_composite_days(satCode, modisProduct) == 16
  far    <- max(abs(latitude)) > SEV_SNOW_LATITUDE

  if(config$maskSnow || always || !far) return(NULL)
  sprintf(paste("Some fires are at more than %d degrees of latitude, and snow is not masked.",
                "Snow can hide a burned area: see maskSnow in sev_config()."), SEV_SNOW_LATITUDE)
}

SEV_SNOW_LATITUDE <- 45


# Latitude of the fires in a table with their limits
sev_fires_latitude <- function(fireTable, crs){
  xy <- cbind((fireTable$xmin + fireTable$xmax) / 2, (fireTable$ymin + fireTable$ymax) / 2)
  sf::sf_project(sf::st_crs(crs), sf::st_crs(4326), xy, keep = TRUE)[, 2]
}
