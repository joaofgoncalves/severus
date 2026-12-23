
#' Gets a Spectral Index Function based on the index name and satellite
#'
#' This function selects and returns the corresponding spectral index calculation
#' function based on the specified parameters.
#'
#' @param baseIndex The spectral index to be calculated (character).
#' @param satCode The satellite code (character). Default is NULL.
#' @param modisProduct The MODIS product (character). Default is NULL.
#' @return The spectral index calculation function.
#' @export
#'

sev_get_index_fun <- function(baseIndex, satCode=NULL, modisProduct=NULL){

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

    # New indices added from Duarte Velho contributed code:
    BAI   = sev_calc_bai,
    DBSI  = sev_calc_dbsi,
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
      MYD   = sev_calc_nbrp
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
#' @return The cloud mask function.
#' @export
#'

sev_get_mask_fun <- function(satCode, modisProduct=NULL){


  if((satCode %in% c("MOD","MYD")) && is.null(modisProduct)){
    stop("modisProduct must be defined")
  }

  maskFuns <- list(

    S2MSI = sev_mask_clouds_s2,
    L5TM  = sev_mask_clouds_lt5,
    L7ETM = sev_mask_clouds_lt7,
    L8OLI = sev_mask_clouds_lt8,
    L9OLI = sev_mask_clouds_lt9,

    MOD   = list(
      MOD09A1 = sev_mask_clouds_mod09a1,
      MOD13Q1 = sev_mask_clouds_mod13q1
    ),
    MYD   = list(
      MYD09A1 = sev_mask_clouds_mod09a1,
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


#' Process GEE Task
#'
#' Calculates one severity product in Google Earth Engine and starts its export to
#' Google Drive. This uses processing quota (EECU) of the connected account.
#'
#' For each fire, median composites of the post-fire window and of the same period
#' before the fire are compared, using the ignition date of that fire.
#'
#' @param task An object of class `task`, from [sev_task_get()].
#' @param config Settings created with [sev_config()]. They provide the burned area
#' dataset, region, product name and Google Drive folder.
#' @param boundBox Area to export, as an `ee.Geometry`. By default, the region in the
#' settings.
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

sev_gee_process_task <- function(task, config = sev_config_get(), boundBox = NULL,
                                 cog = FALSE){

  # Get the project settings
  dataset     = sev_dataset_get(sev_ba_dataset(task), config)
  baGEEasset  = dataset$asset
  dateField   = dataset$dateField
  yearField   = dataset$yearField
  areaField   = dataset$areaField
  outFolder   = config$driveFolder
  crsCode     = sev_crs_code(task)

  if(is.null(baGEEasset)){
    stop("Dataset '", dataset$name, "' has no Google Earth Engine asset. ",
         "Set it with sev_dataset(asset = ...).")
  }

  if(!grepl("^[0-9]+$", crsCode)){
    stop("Exports need an EPSG code for now, and this task uses '", crsCode, "'. ",
         "Set one with sev_config(crs = ...).")
  }
  coordRefSys = paste0("EPSG:", crsCode)

  if(is.null(boundBox)){
    if(is.null(config$region)){
      stop("Set the area to export with sev_config(region = ...).")
    }
    boundBox = sev_gee_region(config$region)
  }

  # Get run parameters
  mainTaskStatus    = sev_task_status(task,taskStep = "main")

  satCode           = sev_sat_code(task)                 # Satellite code
  procLevel         = sev_proc_level(task)               # Data processing level L1, L2, ..
  modisProduct      = sev_modis_product(task)            # MODIS product name, eg MOD09A1
  baseIndex         = sev_base_index(task)               # Base index name, eg NBR
  severityIndicator = sev_severity_indicator(task)       # Severity indicator name, eg, DELTA

  burntAreaDataset  = sev_ba_dataset(task)               # Burned area dataset name, as in the settings
  referenceYear     = sev_reference_year(task)           # Reference year for calculations

  minFireSizeHa          = sev_min_fire_size(task)        # Minimum size of the fire (hectares)
  fixedPreFireWindowSize = sev_pre_fire_ref(task)
  preFireWindowType      = sev_pre_fire_type(task)
  postFireWindowEndMonths= sev_post_fire_ref(task)
  postFireWindowDays     = sev_post_window_days(task)

  refPeriods = paste0(# Pre-fire ref period
                      ifelse(preFireWindowType %in% c("moving","mov","m"),"R","S"),
                      sev_pad_number(fixedPreFireWindowSize),
                      # Post-fire ref period
                      "P",sev_pad_number(postFireWindowEndMonths))


  prodName = sev_product_name(ProjectAccronym   = config$projectCode,
                              SeverityIndicator = severityIndicator,
                              BaseIndex         = baseIndex,
                              SatCode           = satCode,
                              BurntAreaDataset  = dataset$code,
                              ReferenceYear  = referenceYear,
                              RefPeriods     = refPeriods,
                              CRScode        = crsCode, # CRS code of the task
                              addCalcDate    = TRUE,
                              VersionNumber  = config$productVersion)

  # Get the spatial resolution of the data
  spatialRes <- sev_spatial_resolution(task)

  # Create the burned area feature collection
  baData = sev_fires_filter(
    baGEEasset    = baGEEasset,
    referenceYear = referenceYear,
    minFireSizeHa = minFireSizeHa,
    dateField     = dateField,
    yearField     = yearField,
    areaField     = areaField,
    excludeDates  = dataset$excludeDates)

  ## Convert burned area polygons to a list to iterate more easily
  baList = ee$FeatureCollection$toList(baData, baData$size())


  if(satCode != "LTH"){

    # Get the Image Collection object to handle in GEE
    sits = sev_gee_collection(satCode    = satCode,
                            procLevel    = procLevel,
                            modisProduct = modisProduct)

    # Get the cloud mask function
    cloud_mask_fun = sev_get_mask_fun(satCode, modisProduct)

    # Get the scale data function
    scale_data_fun = sev_get_scale_fun(satCode, procLevel, modisProduct)

    # Get the spectral index function
    base_index_fun = sev_get_index_fun(baseIndex, satCode, modisProduct)

  }else{

    # Get inputs adjusted to the Landsat-5,7,8 Harmonized collection

    # LT5
    lt5_sits           = sev_gee_collection(satCode = "L5TM", procLevel = procLevel)
    cloud_mask_fun_lt5 = sev_get_mask_fun("L5TM")
    scale_data_fun_lt5 = sev_get_scale_fun("L5TM", procLevel)
    base_index_fun_lt5 = sev_get_index_fun(baseIndex, "L5TM")

    # LT7
    lt7_sits           = sev_gee_collection(satCode = "L7ETM", procLevel = procLevel)
    cloud_mask_fun_lt7 = sev_get_mask_fun("L7ETM")
    scale_data_fun_lt7 = sev_get_scale_fun("L7ETM", procLevel)
    base_index_fun_lt7 = sev_get_index_fun(baseIndex, "L7ETM")

    # LT8
    lt8_sits           = sev_gee_collection(satCode = "L8OLI",  procLevel = procLevel)
    cloud_mask_fun_lt8 = sev_get_mask_fun("L8OLI")
    scale_data_fun_lt8 = sev_get_scale_fun("L8OLI", procLevel)
    base_index_fun_lt8 = sev_get_index_fun(baseIndex, "L8OLI")
  }


  # Adjust to the proper homologous year depending on the number of days
  # since fire
  nyr_sta = ceiling(postFireWindowDays[1]/365)
  nyr_end = ceiling(postFireWindowDays[2]/365)
  nr_yrs_to_subtract = -1*max(c(nyr_sta, nyr_end))

  # Set the start and end of the post-fire window
  timeWindowStart = ee$Number(postFireWindowDays[1])
  timeWindowEnd   = ee$Number(postFireWindowDays[2])


  # Function to iterate through each burned area polygon
  #
  #
  accumulate = function(currentListItem, previousImgResult){

    # Get a single feature from the iterated list
    selFeat = ee$Feature(currentListItem)

    # Extract the date as string
    # Fire ignition date
    dt = ee$String(selFeat$get(dateField))

    fd = ee$Date(dt$slice(0, 11)$trim())

    # Post-fire window:
    # Start date
    postfireDate_sta = ee$Date(fd$advance(timeWindowStart,'day'))
    # End date
    postfireDate_end = ee$Date(fd$advance(timeWindowEnd,'day'))

    # Pre-fire window by type
    # Fixed window made n days before the ignition date
    if(preFireWindowType %in% c("fixed","fix","f")){

      prefireDate_sta = ee$Date(fd$advance(ee$Number((-1)*fixedPreFireWindowSize),'day'))
      prefireDate_end = fd

      # Moving window referencing the same period one year before
      # Aka "Homologous year" approach
    }else if(preFireWindowType %in% c("moving","mov","m")){
#
#       prefireDate_sta = postfireDate_sta$advance(-1, 'year')
#       prefireDate_end = postfireDate_end$advance(-1, 'year')

      prefireDate_sta = postfireDate_sta$advance(
        ee$Number(nr_yrs_to_subtract), 'year')
      prefireDate_end = postfireDate_end$advance(
        ee$Number(nr_yrs_to_subtract), 'year')
    }

    #### Interpolate images for Landsat-7/ETM ----

    if(satCode == "L7ETM"){

      # Pre-fire reference image
      preFiltCol = sits %>%
        ee$ImageCollection$filterDate(prefireDate_sta, prefireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry())

      # Post-fire reference image
      postFiltCol = sits %>%
        ee$ImageCollection$filterDate(postfireDate_sta, postfireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry())

      preFiltColSize  = ee$Number(preFiltCol$size())
      postFiltColSize = ee$Number(postFiltCol$size())

      preFire = ee$Image(ee$Algorithms$If(

        preFiltColSize$eq(0)$Or(postFiltColSize$eq(0)),
        ee$Image$constant(0),
        preFiltCol %>%
          ee$ImageCollection$map(cloud_mask_fun) %>%
          ee$ImageCollection$map(scale_data_fun) %>%
          ee$ImageCollection$map(sev_fill_lt7) %>%
          ee$ImageCollection$map(base_index_fun) %>%
          ee$ImageCollection$median()
      ))


      postFire = ee$Image(ee$Algorithms$If(

        preFiltColSize$eq(0)$Or(postFiltColSize$eq(0)),
        ee$Image$constant(0),
        postFiltCol %>%
          ee$ImageCollection$map(cloud_mask_fun) %>%
          ee$ImageCollection$map(scale_data_fun) %>%
          ee$ImageCollection$map(sev_fill_lt7) %>%
          ee$ImageCollection$map(base_index_fun) %>%
          ee$ImageCollection$median()
      ))


    }else if(satCode == "LTH"){

      #### LTH Pre-fire reference image ----

      preFire_lt5 = lt5_sits %>%
        ee$ImageCollection$filterDate(prefireDate_sta, prefireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry()) %>%
        ee$ImageCollection$map(cloud_mask_fun_lt5) %>%
        ee$ImageCollection$map(scale_data_fun_lt5) %>%
        ee$ImageCollection$map(sev_adjust_etm_oli) %>%
        ee$ImageCollection$map(base_index_fun_lt5)

      preFire_lt7 = lt7_sits %>%
        ee$ImageCollection$filterDate(prefireDate_sta, prefireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry()) %>%
        ee$ImageCollection$map(cloud_mask_fun_lt7) %>%
        ee$ImageCollection$map(scale_data_fun_lt7) %>%
        ee$ImageCollection$map(sev_fill_lt7) %>%
        ee$ImageCollection$map(sev_adjust_etm_oli) %>%
        ee$ImageCollection$map(base_index_fun_lt7)

      preFire_lt8 = lt8_sits %>%
        ee$ImageCollection$filterDate(prefireDate_sta, prefireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry()) %>%
        ee$ImageCollection$map(cloud_mask_fun_lt8) %>%
        ee$ImageCollection$map(scale_data_fun_lt8) %>%
        ee$ImageCollection$map(base_index_fun_lt8)

      preFire_combn = ee$ImageCollection$merge(preFire_lt5, preFire_lt7) %>%
                      ee$ImageCollection$merge(preFire_lt8)

      preFire = ee$Image(ee$Algorithms$If(

        ee$Number(preFire_combn$size())$eq(0),
        ee$Image$constant(0),
        preFire_combn %>%
          ee$ImageCollection$median()
      ))



      #### LTH Post-fire reference image ----

      postFire_lt5 = lt5_sits %>%
        ee$ImageCollection$filterDate(postfireDate_sta, postfireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry()) %>%
        ee$ImageCollection$map(cloud_mask_fun_lt5) %>%
        ee$ImageCollection$map(scale_data_fun_lt5) %>%
        ee$ImageCollection$map(sev_adjust_etm_oli) %>%
        ee$ImageCollection$map(base_index_fun_lt5)

      postFire_lt7 = lt7_sits %>%
        ee$ImageCollection$filterDate(postfireDate_sta, postfireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry()) %>%
        ee$ImageCollection$map(cloud_mask_fun_lt7) %>%
        ee$ImageCollection$map(scale_data_fun_lt7) %>%
        ee$ImageCollection$map(sev_fill_lt7) %>%
        ee$ImageCollection$map(sev_adjust_etm_oli) %>%
        ee$ImageCollection$map(base_index_fun_lt7)

      postFire_lt8 = lt8_sits %>%
        ee$ImageCollection$filterDate(postfireDate_sta, postfireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry()) %>%
        ee$ImageCollection$map(cloud_mask_fun_lt8) %>%
        ee$ImageCollection$map(scale_data_fun_lt8) %>%
        ee$ImageCollection$map(base_index_fun_lt8)

      postFire_combn = ee$ImageCollection$merge(postFire_lt5, postFire_lt7) %>%
                       ee$ImageCollection$merge(postFire_lt8)

      postFire = ee$Image(ee$Algorithms$If(

        ee$Number(postFire_combn$size())$eq(0),
        ee$Image$constant(0),
        postFire_combn %>%
          ee$ImageCollection$median()
      ))

    }else{

      # Pre-fire reference image
      preFiltCol = sits %>%
        ee$ImageCollection$filterDate(prefireDate_sta, prefireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry())

      # Post-fire reference image
      postFiltCol = sits %>%
        ee$ImageCollection$filterDate(postfireDate_sta, postfireDate_end) %>%
        ee$ImageCollection$filterBounds(selFeat$geometry())

      preFiltColSize  = ee$Number(preFiltCol$size())
      postFiltColSize = ee$Number(postFiltCol$size())

      preFire = ee$Image(ee$Algorithms$If(

        preFiltColSize$eq(0)$Or(postFiltColSize$eq(0)),
        ee$Image$constant(0),
        preFiltCol %>%
          ee$ImageCollection$map(cloud_mask_fun) %>%
          ee$ImageCollection$map(scale_data_fun) %>%
          ee$ImageCollection$map(base_index_fun) %>%
          ee$ImageCollection$median()
      ))


      postFire = ee$Image(ee$Algorithms$If(

        preFiltColSize$eq(0)$Or(postFiltColSize$eq(0)),
        ee$Image$constant(0),
        postFiltCol %>%
          ee$ImageCollection$map(cloud_mask_fun) %>%
          ee$ImageCollection$map(scale_data_fun) %>%
          ee$ImageCollection$map(base_index_fun) %>%
          ee$ImageCollection$median()
      ))
    }


    if(severityIndicator %in% c("DELTA", "DLT")){
      # Calculate delta
      imgDiffClip =
        ee$Image$subtract(ee$Image(preFire), ee$Image(postFire)) %>%
        ee$Image$rename(severityIndicator) %>%
        ee$Image$clip(selFeat$geometry()) %>%
        ee$Image$multiply(10000) %>%
        ee$Image$toInt()
    }
    else if(severityIndicator == "RBR"){
      # Calculate the relativized burn ratio
      # Parks et al (2014) Remote Sensing https://www.mdpi.com/2072-4292/6/3/1827#
      #  A New Metric for Quantifying Burn Severity: The Relativized Burn Ratio

      imgDiffClip =
        ee$Image$divide(
          ee$Image$subtract(ee$Image(preFire), ee$Image(postFire)),
          ee$Image$add(ee$Image(preFire), 1.001)
        ) %>%
        ee$Image$rename(severityIndicator) %>%
        ee$Image$clip(selFeat$geometry()) %>%
        ee$Image$multiply(10000) %>%
        ee$Image$toInt()

    }
    else if(severityIndicator %in% c("RDELTA","RDT")){

      # Calculate relative difference delta
      imgDiffClip =
        ee$Image$divide(
          ee$Image$subtract(ee$Image(preFire), ee$Image(postFire)),
          ee$Image$sqrt(ee$Image$abs(ee$Image(preFire)))
        )%>%
        ee$Image$rename(severityIndicator) %>%
        ee$Image$clip(selFeat$geometry()) %>%
        ee$Image$multiply(10000) %>%
        ee$Image$toInt()

    }
    else{
      stop("Wrong value in severityIndicator for method sev_gee_process_task")
    }

    imColClip = ee$ImageCollection(list(imgDiffClip))

    imColPrevious = ee$ImageCollection(list(ee$Image(ee$List(previousImgResult)$get(0))))

    added = imColPrevious$merge(imColClip)$sum()$toInt()

    return(ee$List(list(added)))
  }


  ## ----------------------------------------------------------------------------------- ##

  # Default image to start the accumulation
  imgFirst = ee$List(list(ee$Image$constant(0)$rename(severityIndicator)$toInt()));

  # Iterate through each fire polygon
  accumRaster = baList$iterate(ee_utils_pyfunc(accumulate), imgFirst);

  # Clip data
  accumRasterClip = ee$Image(ee$List(accumRaster)$get(0))$clipToCollection(baData);

  ### Process the GEE task to google drive

  if(cog){
    geeProcTask = ee_image_to_drive(
      image         = accumRasterClip,
      description   = prodName,
      folder        = outFolder,
      region        = boundBox,
      scale         = spatialRes,
      crs           = coordRefSys,
      maxPixels     = 1E12,
      # https://developers.google.com/earth-engine/apidocs/export-image-todrive
      # Export COG
      fileFormat    = "GeoTIFF",
      formatOptions = list(
        cloudOptimized = TRUE
      )
    )
  }else{
    geeProcTask = ee_image_to_drive(
      image         = accumRasterClip,
      description   = prodName,
      folder        = outFolder,
      region        = boundBox,
      scale         = spatialRes,
      crs           = coordRefSys,
      maxPixels     = 1E12,
      fileFormat    = "GeoTIFF"
    )
  }


  geeProcTask$start()

  return(geeProcTask)

}


# Export area as an Earth Engine geometry. Edges follow parallels and meridians, and
# boxes with xmin > xmax cross the 180 degree meridian.
sev_gee_region <- function(region){
  ee$Geometry$BBox(region[["xmin"]], region[["ymin"]], region[["xmax"]], region[["ymax"]])
}
