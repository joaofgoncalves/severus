

# ----------------------------------------------------------------------------------- #
# Make datasets ----
# ----------------------------------------------------------------------------------- #


#' Select the fires of a year
#'
#' Selects burned areas in a Google Earth Engine dataset by year, size and date, and
#' gives them the same field names, whatever the dataset uses.
#'
#' @param baGEEasset Asset of the dataset, or an `ee.FeatureCollection`.
#' @param referenceYear Year of the fires.
#' @param minFireSizeHa Minimum fire size, in hectares.
#' @param dateField Field with the ignition date.
#' @param yearField Field with the year of the fire. If `NULL`, the year is taken from
#' the ignition date.
#' @param areaField Field with the burned area in hectares. If `NULL`, the area is
#' calculated from the polygon.
#' @param idField Field that identifies the fire. If `NULL`, the Earth Engine index.
#' @param dateFormat How dates are written. `NULL`: text that starts with year, month and
#' day, as in `2024-08-15`. `"time"`: Earth Engine time numbers. Otherwise a pattern,
#' for example `"dd/MM/yyyy"`.
#' @param excludeDates Dates that mean "unknown" in the dataset: see [sev_dataset()].
#' `{year}` is replaced by the year, for example `"{year}-01-01"`.
#' @param fireYearStart First month of the fire year, when `yearField` is `NULL`.
#' @param dateQuality Field with the quality of the dates, or one value for all fires. If
#' `NULL`, it is not in the result.
#' @param region Keep only fires that touch this area: `c(xmin, ymin, xmax, ymax)` in
#' degrees. If `NULL`, all fires are used.
#'
#' @return An `ee.FeatureCollection` with the fields `fire_id`, `fire_date`
#' (year-month-day, as text) and `area_ha`, and `date_quality` when `dateQuality` is given.
#'
#' @examples
#' \dontrun{
#' # Needs a connection: sev_connect()
#' fires <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2023,
#'                           minFireSizeHa = 10, dateField = "ignition",
#'                           dateFormat = "dd/MM/yyyy", excludeDates = "{year}-01-01")
#' fires$size()$getInfo()
#' }
#'
#' @export
#'

sev_fires_filter <- function(baGEEasset, referenceYear, minFireSizeHa = 5,
                             dateField = "fire_date", yearField = NULL, areaField = NULL,
                             idField = NULL, dateFormat = NULL, excludeDates = NULL,
                             fireYearStart = 1, region = NULL, dateQuality = NULL) {

  baData <- ee$FeatureCollection(baGEEasset)
  dates  <- sev_year_limits(referenceYear, fireYearStart)

  # Filters on the original fields come first, because they are much faster
  if(!is.null(region)){
    baData <- baData %>%
      ee$FeatureCollection$filterBounds(ee$Geometry$BBox(region[[1]], region[[2]],
                                                         region[[3]], region[[4]]))
  }

  timeNumber <- identical(dateFormat, "time")

  if(is.null(yearField) && (is.null(dateFormat) || timeNumber)){

    limits <- c(dates[1], dates[2] + 1)
    limits <- if(timeNumber) as.numeric(limits) * 86400000 else as.character(limits)
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$gte(dateField, limits[1])) %>%
      ee$FeatureCollection$filter(ee$Filter$lt(dateField, limits[2]))
  }

  if(!is.null(yearField)){
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$Or(
        ee$Filter$eq(yearField, as.character(referenceYear)),
        ee$Filter$eq(yearField, as.integer(referenceYear))
      ))
  }
  if(!is.null(areaField)){
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$gte(areaField, minFireSizeHa))
  }

  # Remove fires without date, and dates that the dataset uses for unknown dates
  noDates <- sev_exclude_dates(excludeDates, referenceYear, fireYearStart)
  for(rmDate in if(!timeNumber) c("", noDates)){
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$neq(dateField, rmDate))
  }
  baData <- baData %>%
    ee$FeatureCollection$filter(ee$Filter$notNull(list(dateField)))

  # Same field names for all datasets. Dates become text here, because R cannot read
  # the large numbers that Earth Engine uses for time.
  baData <- baData$map(ee_utils_pyfunc(function(f){

    f    <- ee$Feature(f)
    date <- f$get(dateField)
    text <- sev_gee_date(date, dateFormat)
    area <- if(is.null(areaField)) f$geometry()$area(10)$divide(10000) else f$get(areaField)
    id   <- f$get(if(is.null(idField)) "system:index" else idField)

    f <- f$set(list(fire_id = id, fire_date = text, area_ha = area))
    if(is.null(dateQuality)) return(f$select(list("fire_id", "fire_date", "area_ha")))

    isField <- f$propertyNames()$contains(dateQuality)
    f$set("date_quality", ee$Algorithms$If(isField, f$get(dateQuality), dateQuality))$
      select(list("fire_id", "fire_date", "area_ha", "date_quality"))
  }))

  if(is.null(yearField)){
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$gte("fire_date", as.character(dates[1]))) %>%
      ee$FeatureCollection$filter(ee$Filter$lte("fire_date", as.character(dates[2])))
  }
  if(is.null(areaField)){
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$gte("area_ha", minFireSizeHa))
  }
  # Days without a time are left out whatever the format of the field is
  days <- sev_exclude_days(if(timeNumber) noDates else noDates[nchar(noDates) <= 10], dateFormat)
  for(rmDate in as.character(days[!is.na(days)])){
    baData <- baData %>%
      ee$FeatureCollection$filter(ee$Filter$neq("fire_date", rmDate))
  }

  return(baData)
}


#' Get an Earth Engine image collection
#'
#' Retrieves the Earth Engine image collection based on the satellite code, processing
#' level, and MODIS product (if applicable).
#'
#' @param satCode Character. Satellite code specifying the satellite mission. Supported
#' values are "S2MSI" (Sentinel-2), "MOD" (MODIS), "MYD" (Aqua/MODIS), "MCD"
#' (Combined Aqua/Terra MODIS), "L5TM" (Landsat-5/TM), "L7ETM" (Landsat-7/ETM),
#' "L8OLI" (Landsat-8/OLI), "L9OLI" (Landsat-9/OLI), "HLSL30" and "HLSS30" (Harmonized
#' Landsat Sentinel-2), "VNP13A1" (S-NPP/VIIRS) and "VJ213A1" (NOAA-21/VIIRS).
#' @param procLevel Character. Processing level of the satellite imagery. Supported
#' values depend on the satellite mission. For Sentinel-2, supported values are "L2A"
#' and "L1C". For Landsat missions, supported values are "L2A" and "L1C". Default is "L2A".
#' @param modisProduct Character. MODIS product code specifying the specific product
#' to retrieve. Required for MODIS and Aqua/MODIS missions. Supported values depend
#' on the satellite mission. Default is NULL.
#'
#' @return An Earth Engine image collection corresponding to the specified satellite
#' mission, processing level, and MODIS product (if applicable).
#'
#' @examples
#' \dontrun{
#' # Retrieve Sentinel-2 Level-2A image collection
#' s2_collection <- sev_gee_collection(satCode = "S2MSI", procLevel = "L2A")
#'
#' # Retrieve MODIS MOD09A1 image collection
#' modis_collection <- sev_gee_collection(satCode = "MOD", modisProduct = "MOD09A1")
#' }
#'
#' @export
#'

sev_gee_collection <- function(satCode = "S2MSI",
                               procLevel = "L2A",
                               modisProduct = NULL) {


  ## ----------------------------------------------------------------------- ##
  ## Sentinel-2a/b mission ----
  ## ----------------------------------------------------------------------- ##

  if (satCode == "S2MSI") {
    if (procLevel %in% c("L2A", "L2")) {

      # Harmonized Sentinel-2 MSI: MultiSpectral Instrument, Level-2A
      imCol = ee$ImageCollection("COPERNICUS/S2_SR_HARMONIZED") %>%
              ee$ImageCollection$select(c("B2", "B3", "B4", "B5", "B6", "B7",
                                          "B8", "B8A", "B11", "B12", "QA60", "SCL"),
                                        # Renamed bands
                                        c("Blue", "Green", "Red", "RE1", "RE2", "RE3",
                                          "NIR", "RE4", "SWIR1", "SWIR2", "QA60", "SCL"))
      return(sev_link_cloud_score(imCol))

    } else if (procLevel %in% c("L1C", "L1")) {

      # Harmonized Sentinel-2 MSI: MultiSpectral Instrument, Level-1C
      imCol = ee$ImageCollection("COPERNICUS/S2_HARMONIZED") %>%
              ee$ImageCollection$select(c("B2","B3","B4","B5","B6","B7",
                                    "B8","B8A","B11","B12","QA60"),
                                   # Renamed bands
                                  c("Blue", "Green", "Red","RE1","RE2",
                                    "RE3","NIR","RE4","SWIR1", "SWIR2","QA60"))
      return(sev_link_cloud_score(imCol))

    } else {
      stop("Sentinel-2 - Processing level value in procLevel is not supported")
    }
  }

  ## ----------------------------------------------------------------------- ##
  ## MODIS missions ----
  ## ----------------------------------------------------------------------- ##

  # Terra/MODIS mission ----------------------------------------------------- #

  else if (satCode == "MOD") {
    if (is.null(modisProduct)) {
      stop("A MODIS product must be defined")
    } else if (modisProduct == "MOD09A1") {

      # MOD09A1.006 Terra Surface Reflectance 8-Day Global 500m
      imCol = ee$ImageCollection("MODIS/061/MOD09A1") %>%
        ee$ImageCollection$select(c("sur_refl_b01","sur_refl_b02","sur_refl_b03",
                                    "sur_refl_b04","sur_refl_b05","sur_refl_b06",
                                    "sur_refl_b07","QA","StateQA"),
                                  # Renamed bands
                                  c("Red", "NIR", "Blue",
                                    "Green", "NIR2", "SWIR1",
                                    "SWIR2","QA","StateQA"))
      return(imCol)

    } else if (modisProduct == "MOD13Q1") {

      # MOD13Q1.006 Terra Vegetation Indices 16-Day Global 250m
      imCol = ee$ImageCollection("MODIS/061/MOD13Q1") %>%
        ee$ImageCollection$select(c("sur_refl_b01", "sur_refl_b02", "sur_refl_b03",
                                    "sur_refl_b07", "NDVI", "EVI",
                                    "DetailedQA", "SummaryQA"),
                                  # Renamed bands
                                  c("Red", "NIR", "Blue",
                                    "SWIR2", "NDVI", "EVI",
                                    "DetailedQA", "SummaryQA"))
      return(imCol)

    } else if (modisProduct == "MOD09GQ") {

      # MOD09GQ.006 Terra Surface Reflectance Daily Global 250m
      imCol = ee$ImageCollection("MODIS/061/MOD09GQ") %>%
        ee$ImageCollection$select(c("sur_refl_b01", "sur_refl_b02", "QC_250m"),
                                  # Renamed bands
                                  c("Red", "NIR", "QC_250m"))
      return(imCol)

    } else if (modisProduct == "MOD09Q1") {

      # MOD09Q1.006 Terra Surface Reflectance 8-Day Global 250m
      imCol = ee$ImageCollection("MODIS/061/MOD09Q1") %>%
        ee$ImageCollection$select(c("sur_refl_b01", "sur_refl_b02", "State", "QA"),
                                  # Renamed bands
                                  c("Red", "NIR", "State", "QA"))
      return(imCol)

    }
  }

  # Aqua/MODIS mission ---------------------------------------------------- #

  else if (satCode == "MYD") {
    if (is.null(modisProduct)) {
      stop("A MODIS product must be defined")
    } else if (modisProduct == "MYD09A1") {

      # MYD09A1.061 Aqua Surface Reflectance 8-Day Global 500m
      imCol = ee$ImageCollection("MODIS/061/MYD09A1") %>%
        ee$ImageCollection$select(c("sur_refl_b01","sur_refl_b02","sur_refl_b03",
                                    "sur_refl_b04","sur_refl_b05","sur_refl_b06",
                                    "sur_refl_b07","QA","StateQA"),
                                  # Renamed bands
                                  c("Red", "NIR", "Blue",
                                    "Green", "NIR2", "SWIR1",
                                    "SWIR2","QA","StateQA"))
      return(imCol)

    } else if (modisProduct == "MYD09GQ") {

      # MYD09GQ.061 Aqua Surface Reflectance Daily Global 250m
      imCol = ee$ImageCollection("MODIS/061/MYD09GQ") %>%
        ee$ImageCollection$select(c("sur_refl_b01", "sur_refl_b02", "QC_250m"),
                                  # Renamed bands
                                  c("Red", "NIR", "QC_250m"))
      return(imCol)

    } else if (modisProduct == "MYD09Q1") {

      # MYD09Q1.061 Aqua Surface Reflectance 8-Day Global 250m
      imCol = ee$ImageCollection("MODIS/061/MYD09Q1") %>%
        ee$ImageCollection$select(c("sur_refl_b01", "sur_refl_b02", "State", "QA"),
                                  # Renamed bands
                                  c("Red", "NIR", "State", "QA"))
      return(imCol)

    } else if (modisProduct == "MYD13Q1") {


      # MYD13Q1.061 Aqua Vegetation Indices 16-Day Global 250m
      imCol = ee$ImageCollection("MODIS/061/MYD13Q1") %>%
        ee$ImageCollection$select(c("sur_refl_b01", "sur_refl_b02", "sur_refl_b03",
                                    "sur_refl_b07", "NDVI", "EVI",
                                    "DetailedQA", "SummaryQA"),
                                  # Renamed bands
                                  c("Red", "NIR", "Blue",
                                    "SWIR2", "NDVI", "EVI",
                                    "DetailedQA", "SummaryQA"))
      return(imCol)

    }
  }

  # Combined Aqua/Terra --------------------------------------------------- #

  else if (satCode == "MCD") {
    if(modisProduct == "MCD43A4"){

      # MCD43A4.061 MODIS Nadir BRDF-Adjusted Reflectance Daily 500m
      imCol = ee$ImageCollection("MODIS/061/MCD43A4") %>%
        ee$ImageCollection$select(c("Nadir_Reflectance_Band1",
                                    "Nadir_Reflectance_Band2",
                                    "Nadir_Reflectance_Band3",
                                    "Nadir_Reflectance_Band4",
                                    "Nadir_Reflectance_Band5",
                                    "Nadir_Reflectance_Band6",
                                    "Nadir_Reflectance_Band7",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band1",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band2",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band3",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band4",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band5",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band6",
                                    "BRDF_Albedo_Band_Mandatory_Quality_Band7"),
                                  # Renamed bands
                                  c("Red", "NIR", "Blue",
                                    "Green", "NIR2", "SWIR1","SWIR2",
                                    "QA_B1","QA_B2","QA_B3","QA_B4",
                                    "QA_B5","QA_B6","QA_B7"))
      return(imCol)

    }
  }

  ## ----------------------------------------------------------------------- ##
  ## Landsat missions ----
  ## ----------------------------------------------------------------------- ##

  ### Landsat-5/TM ----

  else if (satCode == "L5TM") {
    if (procLevel %in% c("L2A", "L2")) {

      # USGS Landsat 5 Level 2, Collection 2, Tier 1
      imCol = ee$ImageCollection("LANDSAT/LT05/C02/T1_L2") %>%
        ee$ImageCollection$select(c("SR_B1", "SR_B2", "SR_B3",
                                    "SR_B4", "SR_B5", "SR_B7",
                                    "SR_CLOUD_QA", "QA_PIXEL"),
                                  # Renamed bands
                                  c("Blue", "Green", "Red",
                                    "NIR", "SWIR1", "SWIR2",
                                    "SR_CLOUD_QA", "QA_PIXEL"))
      return(imCol)

    } else if (procLevel %in% c("L1C", "L1")) {

      # USGS Landsat 5 Top of Atmosphere, Collection 2, Tier 1
      imCol = ee$ImageCollection("LANDSAT/LT05/C02/T1_TOA") %>%
        ee$ImageCollection$select(c("B1", "B2", "B3",
                                    "B4", "B5", "B7",
                                    "QA_PIXEL"),
                                  # Renamed bands
                                  c("Blue", "Green", "Red",
                                    "NIR", "SWIR1", "SWIR2",
                                    "QA_PIXEL"))
      return(imCol)

    } else {
      stop("Landsat-5: Processing level value in procLevel is not supported")
    }
  }


  ### Landsat-7/ETM ----
  else if (satCode == "L7ETM") {
    if (procLevel %in% c("L2A", "L2")) {

      # USGS Landsat 7 Level 2, Collection 2, Tier 1
      imCol = ee$ImageCollection("LANDSAT/LE07/C02/T1_L2") %>%
        ee$ImageCollection$select(c("SR_B1", "SR_B2", "SR_B3",
                                    "SR_B4", "SR_B5", "SR_B7",
                                    "SR_CLOUD_QA", "QA_PIXEL"),
                                  # Renamed bands
                                  c("Blue", "Green", "Red",
                                    "NIR", "SWIR1", "SWIR2",
                                    "SR_CLOUD_QA", "QA_PIXEL"))
      return(imCol)

    } else if (procLevel %in% c("L1C", "L1")) {

      # USGS Landsat 7 Tof of Atmosphere, Collection 2, Tier 1
      imCol = ee$ImageCollection("LANDSAT/LE07/C02/T1_TOA") %>%
        ee$ImageCollection$select(c("B1", "B2", "B3",
                                    "B4", "B5", "B7",
                                    "QA_PIXEL"),
                                  # Renamed bands
                                  c("Blue", "Green", "Red",
                                    "NIR", "SWIR1", "SWIR2",
                                    "QA_PIXEL"))
      return(imCol)

    } else {
      stop("Landsat-7: Processing level value in procLevel is not supported")
    }
  }

  ### Landsat-8/OLI ----
  else if (satCode == "L8OLI") {
    if (procLevel %in% c("L2A", "L2")) {

      # USGS Landsat 8 Level 2, Collection 2, Tier 1
      imCol = ee$ImageCollection("LANDSAT/LC08/C02/T1_L2") %>%
        ee$ImageCollection$select(c("SR_B1", "SR_B2", "SR_B3",
                                    "SR_B4", "SR_B5", "SR_B6", "SR_B7",
                                    "SR_QA_AEROSOL", "QA_PIXEL"),
                                  # Renamed bands
                                  c("Coastal","Blue", "Green",
                                    "Red", "NIR", "SWIR1", "SWIR2",
                                    "SR_QA_AEROSOL", "QA_PIXEL"))
      return(imCol)

    } else if (procLevel %in% c("L1C", "L1")) {

      # USGS Landsat 8 Collection 2 Tier 1 TOA Reflectance
      imCol = ee$ImageCollection("LANDSAT/LC08/C02/T1_TOA") %>%
        ee$ImageCollection$select(c("B1","B2","B3",
                                    "B4","B5","B6",
                                    "B7","QA_PIXEL"),
                                  # Renamed bands
                                  c("Coastal","Blue", "Green", "Red",
                                    "NIR", "SWIR1", "SWIR2",
                                    "QA_PIXEL"))
      return(imCol)

    } else {
      stop("Landsat-8: Processing level value in procLevel is not supported")
    }
  }

  ### Landsat-9/OLI ----
  else if (satCode == "L9OLI") {
    if (procLevel %in% c("L2A", "L2")) {

      # USGS Landsat 9 Level 2, Collection 2, Tier 1
      imCol = ee$ImageCollection("LANDSAT/LC09/C02/T1_L2") %>%
        ee$ImageCollection$select(c("SR_B1", "SR_B2", "SR_B3",
                                    "SR_B4", "SR_B5", "SR_B6", "SR_B7",
                                    "SR_QA_AEROSOL", "QA_PIXEL"),
                                  # Renamed bands
                                  c("Coastal", "Blue", "Green",
                                    "Red", "NIR", "SWIR1", "SWIR2",
                                    "SR_QA_AEROSOL", "QA_PIXEL"))
      return(imCol)

    } else if (procLevel %in% c("L1C", "L1")) {

      # USGS Landsat 9 Collection 2 Tier 1 TOA Reflectance
      imCol = ee$ImageCollection("LANDSAT/LC09/C02/T1_TOA") %>%
        ee$ImageCollection$select(c("B1","B2","B3",
                                    "B4","B5","B6", "B7",
                                    "QA_PIXEL"),
                                  # Renamed bands
                                  c("Coastal", "Blue", "Green",
                                    "Red", "NIR", "SWIR1", "SWIR2",
                                    "QA_PIXEL"))
      return(imCol)

    } else {
      stop("Landsat-9: Processing level value in procLevel is not supported")
    }
  }

  ## ----------------------------------------------------------------------- ##
  ## Other missions, described in sev_sensor_data() ----
  ## ----------------------------------------------------------------------- ##

  else if (!is.null(sev_sensor_data(satCode))) {

    sensor = sev_sensor_data(satCode)
    imCol  = ee$ImageCollection(sensor$collection) %>%
      ee$ImageCollection$select(unname(sensor$bands), names(sensor$bands))
    return(imCol)
  }
  else{
    stop("Satellite code not available or malformed!")
  }
}


#' Radiometric corrections between Landsat TM/ETM and OLI sensors
#'
#' Converts/merges Landsat Thematic Mapper (TM) and Enhanced Thematic Mapper Plus (ETM+)
#' imagery to Operational Land Imager (OLI) reflectance using the provided coefficients.
#'
#' @param img An Earth Engine image object representing Landsat TM/ETM+ imagery.
#'
#' @return An Earth Engine image object representing Landsat OLI reflectance.
#'
#' @examples
#' \dontrun{
#' # Convert Landsat ETM+ image to OLI reflectance
#' etm_image <- ee$Image('LANDSAT/LE07/C01/T1_SR/LE07_044034_20181028')
#' oli_image <- sev_adjust_etm_oli(etm_image)
#' }
#'
#' @export
#'

sev_adjust_etm_oli <- function(img){

  itcps = ee$Image$constant(c(0.0003, 0.0088, 0.0061, 0.0412, 0.0254, 0.0172))
  slopes = ee$Image$constant(c(0.8474, 0.8483, 0.9047, 0.8462, 0.8937, 0.9071))

  out <- img$select(c('Blue', 'Green', 'Red', 'NIR', 'SWIR1', 'SWIR2')) %>%
    ee$Image$multiply(slopes) %>%
    ee$Image$add(itcps)

  return(out)
}


# Add the Cloud Score+ of each Sentinel-2 image, as the band "CS"
sev_link_cloud_score <- function(imCol){
  scores <- ee$ImageCollection("GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED")$
    select(list("cs_cdf"), list("CS"))
  return(imCol$linkCollection(scores, list("CS")))
}
