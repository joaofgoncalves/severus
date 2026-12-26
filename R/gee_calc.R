
#' Gets a Spectral Index Function based on the index name and satellite
#'
#' This function selects and returns the corresponding spectral index calculation
#' function based on the specified parameters.
#'
#' @param baseIndex The spectral index to be calculated (character).
#' @param satCode The satellite code (character). Default is NULL.
#' @param modisProduct The MODIS product (character). Default is NULL.
#' @param config Settings created with [sev_config()], with your own indices.
#' @return The spectral index calculation function.
#' @export
#'

sev_get_index_fun <- function(baseIndex, satCode=NULL, modisProduct=NULL, config=sev_config_get()){

  if(baseIndex == "DBSI" && is.null(config$indices$DBSI)){
    stop("DBSI is no longer an index of the package, because its direction after fire is not the same everywhere. ",
         "To use it, add it to the settings with sev_index().", call. = FALSE)
  }

  # Index of the user, see sev_index()
  userIndex <- config$indices[[baseIndex]]
  if(!is.null(userIndex)){
    return(function(img) sev_calc_formula(img, userIndex))
  }

  # HLS has the reflectance of Landsat 8
  if(!is.null(satCode) && satCode %in% c("HLSL30", "HLSS30")){
    satCode <- "L8OLI"
  }

  if((baseIndex %in% c("TCTB","TCTG","TCTW","NBRP")) && is.null(satCode)){
    stop("The spectral index is specific to a satellite which has not been defined. Check satCode")
  }

  if((baseIndex %in% c("TCTB","TCTG","TCTW")) && (satCode %in% c("MOD","MYD"))){
    if(!(modisProduct %in% c("MOD09A1","MYD09A1"))){
      stop("MODIS product not supported")
    }
  }

  indexFunctions <- list(

    # General indices
    NBR     = sev_calc_nbr,
    NDVI    = sev_calc_ndvi,
    EVI     = sev_calc_evi,
    NBRSWIR = sev_calc_nbrswir,
    MIRBI   = sev_calc_mirbi,
    CSI     = sev_calc_csi,

    # Other indices:
    BAI   = sev_calc_bai,
    NBR2  = sev_calc_nbr2,
    GEMI  = sev_calc_gemi,
    SAVI  = sev_calc_savi,
    MSAVI = sev_calc_msavi,
    NDWI  = sev_calc_ndwi,

    # Satellite specific indices
    NBRP = list(
      S2MSI = sev_calc_nbrp_s2,
      L5TM  = sev_calc_nbrp,
      L7ETM = sev_calc_nbrp,
      L8OLI = sev_calc_nbrp,
      L9OLI = sev_calc_nbrp,
      MOD   = sev_calc_nbrp,
      MYD   = sev_calc_nbrp,
      VNP13A1 = sev_calc_nbrp,
      VJ213A1 = sev_calc_nbrp
    ),

    TCTB = list(
      S2MSI = sev_calc_tctb_s2,
      L5TM  = sev_calc_tctb_l5,
      L7ETM = sev_calc_tctb_l7,
      L8OLI = sev_calc_tctb_l8,
      L9OLI = sev_calc_tctb_l8,
      MOD   = sev_calc_tctb_mod09a1,
      MYD   = sev_calc_tctb_mod09a1
    ),

    TCTG = list(
      S2MSI = sev_calc_tctg_s2,
      L5TM  = sev_calc_tctg_l5,
      L7ETM = sev_calc_tctg_l7,
      L8OLI = sev_calc_tctg_l8,
      L9OLI = sev_calc_tctg_l8,
      MOD   = sev_calc_tctg_mod09a1,
      MYD   = sev_calc_tctg_mod09a1
    ),

    TCTW = list(
      S2MSI = sev_calc_tctw_s2,
      L5TM  = sev_calc_tctw_l5,
      L7ETM = sev_calc_tctw_l7,
      L8OLI = sev_calc_tctw_l8,
      L9OLI = sev_calc_tctw_l8,
      MOD   = sev_calc_tctw_mod09a1,
      MYD   = sev_calc_tctw_mod09a1
    )
  )

  if(baseIndex %in% c("TCTB","TCTG","TCTW","NBRP")){
    return(indexFunctions[[baseIndex]][[satCode]])
  }else{
    return(indexFunctions[[baseIndex]])
  }
}


#' Get a specific Cloud Mask Function by satellite name
#'
#' This function selects and returns the corresponding cloud mask function based on the specified parameters.
#'
#' @param satCode The satellite code (character).
#' @param modisProduct The MODIS product (character). Default is NULL.
#' @param config Settings created with [sev_config()], with the options of the masks.
#'
#' @return The cloud mask function.
#' @export
#'

sev_get_mask_fun <- function(satCode, modisProduct=NULL, config=sev_config_get()){

  if((satCode %in% c("MOD","MYD")) && is.null(modisProduct)){
    stop("modisProduct must be defined")
  }

  snow    <- config$maskSnow
  dilated <- config$maskDilated

  # Satellites described in sev_sensor_data()
  sensor <- sev_sensor_data(satCode)
  if(!is.null(sensor)){
    return(function(img) sensor$mask(img, dilated=dilated, snow=snow))
  }

  s2 <- if(config$s2CloudMask == "csplus"){
    function(img) sev_mask_clouds_s2cs(img, threshold=config$s2ClearScore, snow=snow)
  }else{
    function(img) sev_mask_clouds_s2(img, snow=snow)
  }
  mod09a1 <- function(img) sev_mask_clouds_mod09a1(img, snow=snow)

  maskFuns <- list(
    S2MSI = s2,
    L5TM  = function(img) sev_mask_clouds_lt5(img, dilated=dilated, snow=snow),
    L7ETM = function(img) sev_mask_clouds_lt7(img, dilated=dilated, snow=snow),
    L8OLI = function(img) sev_mask_clouds_lt8(img, dilated=dilated, snow=snow),
    L9OLI = function(img) sev_mask_clouds_lt9(img, dilated=dilated, snow=snow),

    MOD   = list(
      MOD09A1 = mod09a1,
      MOD13Q1 = sev_mask_clouds_mod13q1
    ),

    MYD   = list(
      MYD09A1 = mod09a1,
      MYD13Q1 = sev_mask_clouds_mod13q1
    )
  )

  if(satCode %in% c("MOD","MYD")){
    return(maskFuns[[satCode]][[modisProduct]])
  }else{
    return(maskFuns[[satCode]])
  }
}


#' Get a specific Scale Function based on the satellite code and processing level
#'
#' This function selects and returns the corresponding scaling function based on
#' the specified parameters.
#'
#' @param satCode The satellite code (character).
#' @param procLevel The processing level (character). Default is NULL.
#' @param modisProduct The MODIS product (character). Default is NULL.
#' @return The scaling function.
#' @export
#'

sev_get_scale_fun <- function(satCode, procLevel=NULL, modisProduct=NULL){


  if((satCode %in% c("MOD","MYD")) && is.null(modisProduct)){
    stop("MODIS product name (modisProduct) must be defined")
  }

  if((satCode %in% c("L5TM", "L7ETM", "L8OLI", "L9OLI")) && is.null(procLevel)){
    stop("Processing level (procLevel) must be defined")
  }

  # Satellites described in sev_sensor_data()
  sensor <- sev_sensor_data(satCode)
  if(!is.null(sensor)){
    return(sensor$scale)
  }

  scaleFuns <- list(

    S2MSI = sev_scale_s2,

    L5TM  = list(
      L1  = sev_scale_lt_toa,
      L1C = sev_scale_lt_toa,
      L2  = sev_scale_lt_tm_sr,
      L2A = sev_scale_lt_tm_sr
    ),

    L7ETM = list(
      L1  = sev_scale_lt_toa,
      L1C = sev_scale_lt_toa,
      L2  = sev_scale_lt_tm_sr,
      L2A = sev_scale_lt_tm_sr
    ),

    L8OLI = list(
      L1  = sev_scale_lt_toa,
      L1C = sev_scale_lt_toa,
      L2  = sev_scale_lt_oli_sr,
      L2A = sev_scale_lt_oli_sr
    ),

    L9OLI = list(
      L1  = sev_scale_lt_toa,
      L1C = sev_scale_lt_toa,
      L2  = sev_scale_lt_oli_sr,
      L2A = sev_scale_lt_oli_sr
    ),

    MOD   = list(
      MOD09A1 = sev_scale_mod,
      MOD13Q1 = sev_scale_mod
    ),

    MYD   = list(
      MYD09A1 = sev_scale_mod,
      MYD13Q1 = sev_scale_mod
    )
  )

  if(satCode %in% c("MOD","MYD")){
    return(scaleFuns[[satCode]][[modisProduct]])
  }
  else if(satCode %in% c("L5TM", "L7ETM", "L8OLI", "L9OLI")){
    return(scaleFuns[[satCode]][[procLevel]])
  }
  else{
    return(scaleFuns[[satCode]])
  }
}


#' Severity image of a set of fires
#'
#' Describes the severity calculation in Google Earth Engine, without running it. The
#' result can be exported with [sev_gee_export()].
#'
#' Every fire is calculated on its own: images are searched around **its own ignition
#' date**, so all fires get the same post-fire period, counted from the day each one
#' started. The pre-fire period is the same period of the year, one or more years
#' before (homologous year).
#'
#' @param task An object of class `task`, from [sev_task_get()].
#' @param fires An `ee.FeatureCollection` with the ignition date of each fire in the
#' field `fire_date` (year-month-day), for example from [sev_fires_filter()].
#' @param config Settings created with [sev_config()].
#' @param indicators Severity indicators to calculate from the same images. By default,
#' the ones of the task.
#' @param extra Also return the spectral index before (`"PRE"`) and after (`"POST"`) the fire?
#'
#' @return An `ee.Image` with one band per indicator and three more: `DATE`, the
#' ignition date of the fire in each pixel (days since 1970-01-01), and `NPRE` and
#' `NPOST`, the number of clear observations before and after the fire.
#'
#' @details
#' Indicators are multiplied by 10000 and stored as whole numbers. Pixels without clear
#' observations before or after the fire have no data. Where fires of the same year
#' overlap, the most recent one is kept.
#'
#' `DELTA` is the index before the fire minus the index after it, `RBR` is
#' `DELTA / (before + 1.001)` and `RDT` is `DELTA / sqrt(max(abs(before), floor))`. The floor
#' keeps `RDT` finite where the index before the fire is zero: 0.07 for NBR, 0.05 for NBRP,
#' 0.03 for NBR2 and 0.02 for NBRSWIR. Pixels with negative reflectance in a band of the index
#' are left out of every image.
#'
#' @examples
#' \dontrun{
#' # Image of one task, to use in your own Earth Engine code
#' fires <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2020)
#' image <- sev_gee_severity(task, fires)
#' image$bandNames()$getInfo()
#' }
#'
#' @export
#'

sev_gee_severity <- function(task, fires, config = sev_config_get(),
                             indicators = sev_severity_indicator(task), extra = NULL){

  # Get run parameters
  satCode            = sev_sat_code(task)        # Satellite code
  procLevel          = sev_proc_level(task)      # Data processing level L1, L2, ..
  modisProduct       = sev_modis_product(task)   # MODIS product name, eg MOD09A1
  baseIndex          = sev_base_index(task)      # Base index name, eg NBR
  preFireWindowType  = sev_pre_fire_type(task)
  postFireWindowDays = sev_post_window_days(task)
  compositeDays      = sev_composite_days(satCode, modisProduct)

  # Adjust to the proper homologous year depending on the number of days
  # since fire
  nr_yrs_to_subtract = -1*sev_window_years(task)

  # Set the start and end of the post-fire window
  timeWindowStart = ee$Number(postFireWindowDays[1])
  timeWindowEnd   = ee$Number(postFireWindowDays[2])

  # Functions that prepare the images of each satellite. LTH joins several, so only
  # those with images in these years are used
  years    = sev_year_dates(task, config)
  members  = sev_sensor_members(satCode, from = years[1] + 365*nr_yrs_to_subtract,
                                to = years[2] + postFireWindowDays[2])

  if(length(members) == 0){
    stop("No satellite has images for the dates of this task.")
  }

  sensors  = lapply(members, function(x) sev_gee_sensor(x, procLevel, modisProduct, baseIndex,
                                                        harmonize = satCode == "LTH",
                                                        config    = config))

  # Whole numbers. Indices without limits, such as BAI, can pass the largest one, and the
  # smallest means no data. The limits are a bit lower because decimal numbers are rounded.
  scale_int = function(img) img$multiply(10000)$clamp(-2147480000, 2147480000)$toInt()

  # Image without data: keeps the calculation valid when a fire has no images
  emptyImg = ee$Image$constant(0)$toFloat()$rename("INDEX")$updateMask(0)


  # Spectral index of all images of a fire between two dates
  #
  #
  index_series = function(dateStart, dateEnd, fireGeom){

    series = ee$ImageCollection(list(emptyImg))

    for(sensor in sensors){

      imCol = sensor$images %>%
        ee$ImageCollection$filterDate(dateStart, dateEnd) %>%
        ee$ImageCollection$filterBounds(fireGeom)

      # Mask clouds, scale, fill gaps, harmonize and calculate the index
      for(step in sensor$steps){
        imCol = imCol %>% ee$ImageCollection$map(step)
      }
      series = ee$ImageCollection$merge(series, imCol)
    }
    return(series)
  }


  # Function to calculate each burned area polygon
  #
  #
  fire_severity = function(selFeat){

    # Extract the date as string
    # Fire ignition date
    dt = ee$String(selFeat$get("fire_date"))

    fd = ee$Date(dt$slice(0, 10)$trim())

    # Post-fire window:
    # Start date
    postfireDate_sta = ee$Date(fd$advance(timeWindowStart,'day'))
    # End date
    postfireDate_end = ee$Date(fd$advance(timeWindowEnd,'day'))

    # Pre-fire window by type
    # Fixed window that ends at the ignition date
    if(preFireWindowType %in% c("fixed","fix","f")){

      prefireDate_sta = ee$Date(fd$advance(-30*sev_pre_fire_ref(task),'day'))
      prefireDate_end = fd

      # Moving window referencing the same period one year before
      # Aka "Homologous year" approach
    }else{

      prefireDate_sta = postfireDate_sta$advance(
        ee$Number(nr_yrs_to_subtract), 'year')
      prefireDate_end = postfireDate_end$advance(
        ee$Number(nr_yrs_to_subtract), 'year')
    }

    # MODIS and VIIRS images join several days and have the date of the first one. In the
    # pre-fire window, their last day must be before the fire: the window moves back and
    # keeps its length
    if(compositeDays > 1){
      lastStart       = fd$advance(-(compositeDays - 1), 'day')
      moveBack        = prefireDate_end$difference(lastStart, 'day')$max(0)$multiply(-1)
      prefireDate_sta = prefireDate_sta$advance(moveBack, 'day')
      prefireDate_end = prefireDate_end$advance(moveBack, 'day')
    }

    # Pre- and post-fire reference images
    preFireCol  = index_series(prefireDate_sta, prefireDate_end, selFeat$geometry())
    postFireCol = index_series(postfireDate_sta, postfireDate_end, selFeat$geometry())

    preFire  = preFireCol$median()
    postFire = postFireCol$median()

    # Calculate the severity indicators
    delta = ee$Image$subtract(preFire, postFire)
    bands = list()

    for(severityIndicator in indicators){

      if(severityIndicator %in% c("DELTA", "DLT")){
        # Calculate delta
        img = delta
      }
      else if(severityIndicator == "RBR"){
        # Calculate the relativized burn ratio
        # Parks et al (2014) Remote Sensing https://www.mdpi.com/2072-4292/6/3/1827#
        #  A New Metric for Quantifying Burn Severity: The Relativized Burn Ratio
        img = ee$Image$divide(delta, ee$Image$add(preFire, 1.001))
      }
      else if(severityIndicator %in% c("RDELTA","RDT")){
        # Calculate relative difference delta
        # The index before the fire has a smallest value, or the result is infinite at zero
        img = ee$Image$divide(delta, ee$Image$sqrt(ee$Image$abs(preFire)$max(sev_rdt_floor(baseIndex))))
      }
      else{
        stop("Wrong value in severityIndicator for method sev_gee_severity")
      }

      bands[[severityIndicator]] = scale_int(img)$rename(severityIndicator)
    }

    # Spectral index before and after the fire
    if("PRE" %in% extra)  bands$PRE  = scale_int(preFire)$rename("PRE")
    if("POST" %in% extra) bands$POST = scale_int(postFire)$rename("POST")

    # Ignition date and number of clear observations
    fireDays      = ee$Number(fd$millis())$divide(86400000)$round()
    bands$DATE    = ee$Image$constant(fireDays)$toInt()$rename("DATE")
    bands$NPRE    = preFireCol$count()$toInt()$rename("NPRE")
    bands$NPOST   = postFireCol$count()$toInt()$rename("NPOST")

    fireImg = ee$Image$cat(unname(bands)) %>%
      ee$Image$updateMask(delta$mask()) %>%
      sev_gee_clip(selFeat$geometry())

    return(fireImg)
  }


  # Function to iterate through each burned area polygon
  #
  #
  accumulate = function(currentListItem, previousImgResult){

    fireImg = fire_severity(ee$Feature(currentListItem))

    # Put the fire over the previous ones. Fires are sorted by date, so the most
    # recent stays on top
    added = ee$ImageCollection(list(ee$Image(previousImgResult), fireImg))$mosaic()

    return(added)
  }


  ## ----------------------------------------------------------------------------------- ##

  bandNames = c(indicators, intersect(c("PRE", "POST"), extra), "DATE", "NPRE", "NPOST")

  # Default image to start the accumulation
  imgFirst = ee$Image$constant(rep(0, length(bandNames)))$rename(bandNames)$toInt()$updateMask(0)

  # Oldest fires first, so the most recent stays on top
  fires = ee$FeatureCollection(fires)$sort("fire_date")

  if(config$fireLoop == "map"){

    # Calculate all fires side by side with the same function, and join them at the end
    fireImgs = fires$map(ee_utils_pyfunc(function(selFeat) fire_severity(ee$Feature(selFeat))))

    return(ee$ImageCollection(list(imgFirst))$merge(ee$ImageCollection(fireImgs))$mosaic())
  }

  ## Convert burned area polygons to a list to iterate more easily
  baList = fires$toList(fires$size())

  # Iterate through each fire polygon
  accumRaster = baList$iterate(ee_utils_pyfunc(accumulate), imgFirst)

  return(ee$Image(accumRaster))
}


# Clip to a polygon, with all covered pixels opaque. clip() alone makes the pixels at the
# limit partly transparent, and mosaic() then mixes the values and dates of two fires
# that touch each other. The outline is the same as with clip().
sev_gee_clip <- function(image, geometry){

  covered <- ee$Image$constant(1)$clip(geometry)$mask()$gt(0)

  # The wider rectangle only avoids calculations far from the fire
  around  <- geometry$bounds(1)$buffer(2000, 1)$bounds(1)

  return(image$updateMask(covered)$clip(around))
}


# Images of a satellite and the steps to prepare them, in order
sev_gee_sensor <- function(satCode, procLevel, modisProduct, baseIndex,
                           harmonize = FALSE, config = sev_config_get()){

  cloud_mask_fun = sev_get_mask_fun(satCode, modisProduct, config)
  scale_data_fun = sev_get_scale_fun(satCode, procLevel, modisProduct)

  # TM and ETM+ adjusted to OLI also use the tasseled cap of OLI
  toOLI          = harmonize && satCode %in% c("L5TM", "L7ETM")
  base_index_fun = sev_get_index_fun(baseIndex, if(toOLI) "L8OLI" else satCode, modisProduct, config)

  if(is.null(base_index_fun)){
    stop("Index ", baseIndex, " is not available for ", satCode, ".")
  }

  steps = list(cloud_mask_fun, scale_data_fun)

  # Fill the gaps of Landsat-7/ETM+
  if(satCode == "L7ETM"){
    steps = c(steps, sev_fill_lt7)
  }

  # Adjust TM and ETM+ to OLI
  if(toOLI){
    steps = c(steps, sev_adjust_etm_oli)
  }

  # Leave out negative reflectance (water, shadow) in the bands of the index. NBR and NDVI
  # already do it, in normalizedDifference()
  bands = sev_formula_bands(sev_index_formula(baseIndex, if(toOLI) "L8OLI" else satCode, config))
  if(!(baseIndex %in% c("NBR", "NDVI")) && length(bands) > 0){
    steps = c(steps, function(img) img$updateMask(img$select(bands)$reduce(ee$Reducer$min())$gte(0)))
  }

  steps = c(steps, function(img) ee$Image(base_index_fun(img))$rename("INDEX")$toFloat())

  return(list(
    images = sev_gee_collection(satCode      = satCode,
                                procLevel    = procLevel,
                                modisProduct = modisProduct),
    steps  = steps))
}


#' Export a severity image
#'
#' Starts the export of an image to Google Drive or Google Cloud Storage. This uses processing
#' quota (EECU) of the connected account.
#'
#' All exports with the same coordinate system and pixel size share one pixel grid, so
#' they can be joined without changing any value.
#'
#' @param image An `ee.Image`, from [sev_gee_severity()].
#' @param name Name of the file and of the Earth Engine task.
#' @param region Area to export: `c(xmin, ymin, xmax, ymax)` in the units of `crs`.
#' @param crs Coordinate system: EPSG code or full definition (WKT).
#' @param resolution Pixel size, in the units of `crs`.
#' @param config Settings created with [sev_config()].
#' @param cog Make Cloud optimized GeoTIFF? (default: FALSE)
#' @param requestID Number that Google uses to refuse the same request twice.
#'
#' @return The Google Earth Engine export task.
#'
#' @examples
#' \dontrun{
#' # Needs a connection, and uses quota. `task` is from sev_task_get()
#' fires  <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2023)
#' image  <- sev_gee_severity(task, fires)
#' export <- sev_gee_export(image, name = "my_severity", crs = 32755, resolution = 20,
#'                          region = c(600000, 6000000, 620000, 6020000))
#' sev_gee_task_wait(export)
#' sev_gee_download(export, outFolder = "products")
#' }
#'
#' @export
#'

sev_gee_export <- function(image, name, region, crs, resolution,
                           config = sev_config_get(), cog = FALSE,
                           requestID = NULL){

  crs = sev_crs_gee(crs)

  # Earth Engine writes 0 in masked pixels, even with the noData option, which only sets
  # the label in the file. So the value is written here.
  image = image$unmask(SEV_NODATA, FALSE)$toInt32()

  args = list(
    image          = image,
    description    = name,
    timePrefix     = FALSE,
    region         = sev_gee_rectangle(region, crs),
    crs            = crs,
    crsTransform   = c(resolution, 0, 0, 0, -resolution, 0),
    maxPixels      = 1E12,
    # https://developers.google.com/earth-engine/apidocs/export-image-todrive
    fileFormat     = "GeoTIFF",
    formatOptions  = list(cloudOptimized = cog, noData = SEV_NODATA)
  )

  if(config$storage == "gcs"){
    geeProcTask = do.call(ee_image_to_gcs, c(args, list(bucket         = config$bucket,
                                                        fileNamePrefix = sev_gcs_prefix(name, config))))
  }else{
    geeProcTask = do.call(ee_image_to_drive, c(args, list(folder         = config$driveFolder,
                                                          fileNamePrefix = name)))
  }

  if(!is.null(requestID)){
    reticulate::py_set_attr(geeProcTask, "_request_id", requestID)
  }

  geeProcTask$start()

  return(geeProcTask)
}


#' Process GEE Task
#'
#' Calculates one task in Google Earth Engine and starts its export to Google Drive, in
#' a single file. This uses processing quota (EECU) of the connected account.
#'
#' It is meant for one fire or a few fires close together. For larger sets, and to
#' download the results and write the metadata, use [sev_job_add()] and [sev_job_run()].
#'
#' @param task An object of class `task`, from [sev_task_get()].
#' @param config Settings created with [sev_config()]. They provide the burned area
#' dataset, region, product name and Google Drive folder.
#' @param cog Make Cloud optimized GeoTIFF? (default: FALSE)
#'
#' @return The Google Earth Engine export task.
#'
#' @examples
#' \dontrun{
#' geeTask <- sev_gee_process_task(task)
#' sev_gee_task_wait(geeTask, verbose = TRUE)
#' }
#'
#' @export
#'

sev_gee_process_task <- function(task, config = sev_config_get(), cog = FALSE){

  check = sev_task_check(task, config)
  if(!check$ok){
    stop(paste(check$problems, collapse = " "))
  }
  for(w in check$warnings) warning(w, call. = FALSE)

  crs       = sev_task_crs(task, config)
  fireTable = sev_ee_fires(task, config)
  usable    = sev_fires_usable(fireTable)

  if(any(!usable)){
    warning(sum(!usable), " fires skipped, because their polygon or date is not valid.")
    fireTable = fireTable[usable, ]
  }

  if(nrow(fireTable) == 0){
    stop("No fires were found for this task.")
  }

  res    = sev_spatial_resolution(task)
  region = sev_fires_extent(fireTable, res)
  name   = sub(paste0("_", config$productVersion, "$"),
               paste0("_", sev_ymd_date(), "_", config$productVersion),
               sev_task_filename(task, config))

  fires  = sev_batch_fires(task, fireTable$id, res, config)

  sev_gee_export(image      = sev_gee_severity(task, fires, config),
                 name       = name,
                 region     = region,
                 crs        = crs,
                 resolution = res,
                 config     = config,
                 cog        = cog)
}


## ----------------------------------------------------------------------------------- ##
## INTERNAL HELPERS ----
## ----------------------------------------------------------------------------------- ##


# Value of pixels without data in the products (the lowest whole number of 32 bits)
SEV_NODATA <- -2147483648


# Fires of a task, as an Earth Engine collection
sev_task_fires <- function(task, config = sev_config_get(), dateQuality = NULL){

  dataset <- sev_dataset_get(sev_ba_dataset(task), config)

  if(is.null(dataset$asset)){
    stop("Dataset '", dataset$name, "' has no Google Earth Engine asset. ",
         "Set it with sev_dataset(asset = ...) or use a file.", call. = FALSE)
  }

  fires <- sev_fires_filter(
    baGEEasset    = dataset$asset,
    referenceYear = sev_reference_year(task),
    minFireSizeHa = sev_min_fire_size(task),
    dateField     = dataset$dateField,
    yearField     = dataset$yearField,
    areaField     = dataset$areaField,
    idField       = dataset$idField,
    dateFormat    = dataset$dateFormat,
    excludeDates  = dataset$excludeDates,
    fireYearStart = config$fireYearStart,
    region        = config$region,
    dateQuality   = dateQuality)

  return(fires)
}


# Coordinate system of a task: EPSG code or, for equal-area projections, WKT
sev_task_crs <- function(task, config = sev_config_get()){
  code <- sev_crs_code(task)
  if(grepl("^[0-9]+$", code)) paste0("EPSG:", code) else sev_crs_resolve(config)$wkt
}


# Coordinate system in a form that Earth Engine reads: EPSG code or the older WKT 1
sev_crs_gee <- function(crs){
  if(grepl("^[0-9]+$", crs)) return(paste0("EPSG:", crs))
  if(grepl("^EPSG:[0-9]+$", crs)) return(crs)
  return(sf::st_as_text(sf::st_crs(crs)))
}


# Rectangle with straight edges in the coordinate system of the product
sev_gee_rectangle <- function(region, crs){
  ee$Geometry$Rectangle(unname(region), ee$Projection(crs), FALSE)
}
