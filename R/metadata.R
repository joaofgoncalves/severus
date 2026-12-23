

#' Export Metadata to JSON
#'
#' This function exports a data frame to a prettified JSON file.
#'
#' @param x The data frame to be exported.
#' @param outFilePath The file path for the JSON output file.
#'
#' @examples
#' sev_meta_write_json(head(iris), tempfile(fileext = ".json"))
#'
#' @return Nothing. The file is saved.
#'
#' @export
#'

sev_meta_write_json <- function(x, outFilePath) {
  # Export the data.frame to a prettified JSON file
  json_text <- jsonlite::toJSON(x, pretty = TRUE)
  cat(json_text, file = outFilePath)
}


#' Fill Metadata Template
#'
#' This function fills in a metadata template with values from a metadata list.
#'
#' @param metaTemplate The metadata template data frame.
#' @param metaList The metadata list containing parameter-value pairs.
#'
#' @return The filled metadata template with updated values.
#'
#' @examples
#' sev_meta_fill(sev_meta_template(), list(ReferenceYear = 2025))
#'
#' @export
#'
#'

sev_meta_fill <- function(metaTemplate, metaList) {

  nms <- names(metaList)

  for (i in seq_along(metaList)) {

    if (!(nms[i] %in% metaTemplate$Parameter)) {
      warning(nms[i], " is not a valid parameter to metadata")
      next
    }

    metaTemplate[metaTemplate$Parameter == nms[i], "Value"] <- as.character(metaList[[i]])
  }
  return(metaTemplate)
}


#' Spectral Index Full Name
#'
#' This function retrieves the full name of a spectral index based on its acronym.
#'
#' @param spiAcronym The acronym of the spectral index.
#'
#' @param config Settings created with [sev_config()], with your own indices.
#'
#' @return Character. The full name of the spectral index corresponding to
#' the given acronym.
#'
#' @examples
#' fullname <- sev_index_name("NBR")
#'
#' @export
#'

sev_index_name <- function(spiAcronym, config = sev_config_get()) {

  if(!is.null(config$indices[[spiAcronym]])){
    return(config$indices[[spiAcronym]]$name)
  }

  spiNames <- list(
    NBR     = "Normalized Burn Ratio",
    NDVI    = "Normalized Difference Vegetation Index",
    EVI     = "Enhanced Vegetation Index",
    NBRSWIR = 'Normalized Burn Ratio SWIR (Liu, et al 2020)',
    MIRBI   = 'Mid-Infrared Burn Index',
    CSI  = 'Char Soil Index',
    NBRP = 'Normalized Burn Ratio plus (Alcaras, 2022)',
    TCTB = "Tasseled Cap Transformation - Brightness",
    TCTG = "Tasseled Cap Transformation - Greenness",
    TCTW = "Tasseled Cap Transformation - Wetness",
    LST  = "Land Surface Temperature",
    LAI  = "Leaf Area Index",
    GPP  = "Gross Primary Productivity",
    NPP  = "Net Primary Productivity",
    ALB  = "Albedo",
    FVC  = "Fractional Vegetation Cover",

    # Other indices:
    BAI   = "Burned Area Index",
    DBSI  = "Dry Bareness Index",
    NBR2  = "Normalized Burn Ratio 2",
    GEMI  = "Global Environment Monitoring Index",
    SAVI  = "Soil-Adjusted Vegetation Index",
    MSAVI = "Modified Soil Adjusted Vegetation Index",
    NDWI  = "Normalized Difference Water Index"
  )

  return(spiNames[[spiAcronym]])
}


#' Spectral Index Formula
#'
#' This function retrieves the formula of a spectral index based on its
#' acronym and satellite code.
#'
#' @param spiAcronym The acronym of the spectral index.
#' @param satCode The satellite code.
#' @param config Settings created with [sev_config()], with your own indices.
#'
#' @return Character. The formula of the spectral index corresponding to the given
#' acronym and satellite code.
#'
#' @examples
#' formula <- sev_index_formula("TCTB", "MOD")
#'
#' @export
#'

sev_index_formula <- function(spiAcronym, satCode, config = sev_config_get()) {

  if(!is.null(config$indices[[spiAcronym]])){
    return(config$indices[[spiAcronym]]$formula)
  }

  # These have the reflectance of Landsat 8
  if(satCode %in% c("LTH", "HLS", "HLSL30", "HLSS30")){
    satCode <- "L8OLI"
  }

  spiForms <- list(

    NBR     = "(NIR - SWIR2) / (NIR + SWIR2)",
    NDVI    = "(NIR - Red) / (NIR + Red)",
    EVI     = "2.5*((NIR - Red) / ((NIR + 6 * Red - 7.5 * Blue) + 1))",
    NBRSWIR = '-1*((SWIR2 - SWIR1 - 0.02) / (SWIR2 + SWIR1 + 0.1))',
    MIRBI   = '-1*(10 * SWIR2 - 9.8 * SWIR1 + 2)',
    CSI     = 'NIR / SWIR2',
    NBRP    = if(satCode == "S2MSI"){
      '-1*((SWIR2 - RE4 - GREEN - BLUE) / (SWIR2 + RE4 + GREEN + BLUE))'
    }else{
      '-1*((SWIR2 - NIR - GREEN - BLUE) / (SWIR2 + NIR + GREEN + BLUE))'
    },

    # Other indices:
    BAI   = "1 / (pow(0.1 - RED,2) + pow(0.06 - NIR,2))",
    DBSI  = "((SWIR1 - GREEN) / (SWIR1 + GREEN)) - ((NIR - RED) / (NIR + RED))",
    NBR2  = "(SWIR1 - SWIR2) / (SWIR1 + SWIR2)",
    GEMI  = "((2.0*((NIR ** 2.0)-(RED ** 2.0)) + 1.5*NIR + 0.5*RED)/(NIR + RED + 0.5))*(1.0 - 0.25*((2.0 * ((NIR ** 2.0) - (RED ** 2)) + 1.5 * NIR + 0.5 * RED)/(NIR + RED + 0.5)))-((RED - 0.125)/(1 - RED))",
    SAVI  = "(1 + L) * (NIR - RED) / (NIR + RED + L); L=0.5",
    MSAVI = "(2 * NIR + 1 - sqrt(pow((2 * NIR + 1), 2) - 8 * (NIR - RED))) / 2",
    NDWI  = "(NIR - SWIR1) / (NIR + SWIR1)",

    TCTB = list(
      S2MSI = '(BLUE * 0.351) + (GREEN * 0.3813) + (RED * 0.3437) + (NIR * 0.7196) + (SWIR1 * 0.2396) + (SWIR2 * 0.1949)',
      L5TM  = '(BLUE * 0.2043) + (GREEN * 0.4158) + (RED * 0.5524) + (NIR * 0.5741) + (SWIR1 * 0.3124) + (SWIR2 * 0.2303)',
      L7ETM = '(BLUE * 0.3561) + (GREEN * 0.3972) + (RED * 0.3904) + (NIR * 0.6966) + (SWIR1 * 0.2286) + (SWIR2 * 0.1596)',
      L8OLI = '(BLUE * 0.3029) + (GREEN * 0.2786) + (RED * 0.4733) + (NIR * 0.5599) + (SWIR1 * 0.508) + (SWIR2 * 0.1872)',
      L9OLI = '(BLUE * 0.3029) + (GREEN * 0.2786) + (RED * 0.4733) + (NIR * 0.5599) + (SWIR1 * 0.508) + (SWIR2 * 0.1872)',
      MOD   = '(0.4395 * RED) + (0.5945 * NIR) + (0.2460 * BLUE) + (0.3918 * GREEN) + (0.3506 * NIR2) + (0.2136 * SWIR1) + (0.2678 * SWIR2)',
      MYD   = '(0.4395 * RED) + (0.5945 * NIR) + (0.2460 * BLUE) + (0.3918 * GREEN) + (0.3506 * NIR2) + (0.2136 * SWIR1) + (0.2678 * SWIR2)'
    ),
    TCTG = list(
      S2MSI = '(BLUE * -0.3599) + (GREEN * -0.3533) + (RED * -0.4734) + (NIR * 0.6633) + (SWIR1 * 0.0087) + (SWIR2 * -0.2856)',
      L5TM  = '(BLUE * -0.1603) + (GREEN * -0.2819) + (RED * -0.4934) + (NIR * 0.7940) + (SWIR1 * -0.0002) + (SWIR2 * -0.1446)',
      L7ETM = '(BLUE * -0.3344) + (GREEN * -0.3544) + (RED * -0.4556) + (NIR * 0.6966) + (SWIR1 * -0.0242) + (SWIR2 * -0.2630)',
      L8OLI = '(BLUE * -0.2941) + (GREEN * -0.243) + (RED * -0.5424) + (NIR * 0.7276) + (SWIR1 * 0.0713) + (SWIR2 * -0.1608)',
      L9OLI = '(BLUE * -0.2941) + (GREEN * -0.243) + (RED * -0.5424) + (NIR * 0.7276) + (SWIR1 * 0.0713) + (SWIR2 * -0.1608)',
      MOD   = '(-0.4064 * RED) + (0.5129 * NIR) + (-0.2744 * BLUE) + (-0.2893 * GREEN) + (0.4882 * NIR2) + (-0.0036 * SWIR1) + (-0.4169 * SWIR2)',
      MYD   = '(-0.4064 * RED) + (0.5129 * NIR) + (-0.2744 * BLUE) + (-0.2893 * GREEN) + (0.4882 * NIR2) + (-0.0036 * SWIR1) + (-0.4169 * SWIR2)'
    ),
    TCTW = list(
      S2MSI = '(BLUE * 0.2578) + (GREEN * 0.2305) + (RED * 0.0883) + (NIR * 0.1071) + (SWIR1 * -0.7611) + (SWIR2 * -0.5308)',
      L5TM  = '(BLUE * 0.0315) + (GREEN * 0.2021) + (RED * 0.3102) + (NIR * 0.1594) + (SWIR1 * -0.6806) + (SWIR2 * -0.6109)',
      L7ETM = '(BLUE * 0.2626) + (GREEN * 0.2141) + (RED * 0.0926) + (NIR * 0.0656) + (SWIR1 * -0.7629) + (SWIR2 * -0.5388)',
      L8OLI = '(BLUE * 0.1511) + (GREEN * 0.1973) + (RED * 0.3283) + (NIR * 0.3407) + (SWIR1 * -0.7117) + (SWIR2 * -0.4559)',
      L9OLI = '(BLUE * 0.1511) + (GREEN * 0.1973) + (RED * 0.3283) + (NIR * 0.3407) + (SWIR1 * -0.7117) + (SWIR2 * -0.4559)',
      MOD   = '(0.1147 * RED) + (0.2489 * NIR) + (0.2408 * BLUE) + (0.3132 * GREEN) + (-0.3122 * NIR2) + (-0.6416 * SWIR1) + (-0.5087 * SWIR2) ',
      MYD   = '(0.1147 * RED) + (0.2489 * NIR) + (0.2408 * BLUE) + (0.3132 * GREEN) + (-0.3122 * NIR2) + (-0.6416 * SWIR1) + (-0.5087 * SWIR2) '
    ),
    LST  = "N/A",
    LAI  = "N/A",
    GPP  = "N/A",
    NPP  = "N/A",
    ALB  = "N/A",
    FVC  = "N/A"
  )

  if(is.list(spiForms[[spiAcronym]])){
    return(spiForms[[spiAcronym]][[satCode]])
  }else{
    return(spiForms[[spiAcronym]])
  }
}


#' Satellite Mission Full Name
#'
#' This function retrieves the full name of a satellite mission based on its code.
#'
#' @param satCode The code of the satellite
#'
#' @return The full name of the satellite mission corresponding to the given code.
#'
#' @examples
#' fullname <- sev_sat_name("S2MSI")
#'
#' @export
#'

sev_sat_name <- function(satCode) {
  sensors <- sev_sensors()
  return(sensors$name[match(satCode, sensors$satCode)])
}


#' Get the Severity Indicator Formula
#'
#' This function generates the formula for a severity indicator based on the
#' selected spectral index (spi) and severity indicator (si). Available options
#' are delta, Relative delta and Relativized Burn Ratio.
#'
#' @param spi The selected spectral index.
#' @param si The selected severity indicator.
#'
#' @return The formula for the severity indicator based on the selected
#' spectral index and severity indicator.
#'
#' @examples
#' formula <- sev_indicator_formula("NDVI", "DELTA")
#'
#' @export
#'

sev_indicator_formula <- function(spi, si) {
  if (si %in% c("DELTA", "DLT")) {
    return(paste(si, " = ", spi, "_prefire - ", spi, "_postfire", sep = ""))
  }
  else if (si %in% c("RBR")) {
    return(paste(si, " = (", spi, "_prefire - ", spi, "_postfire",") / (", spi, "_prefire + 1.001)", sep = ""))
  }
  else if (si %in% c("RDELTA", "RDT")) {
    return(paste(si, " = (", spi, "_prefire - ", spi, "_postfire) / sqrt(abs(",spi,"_prefire))", sep = ""))
  }
  else {
    return("N/A")
  }
}


#' Processing Levels description
#'
#' This function provides a description of the processing levels for satellite data.
#'
#' @param procLevel The processing level of the satellite data.
#'
#' @return A description of the processing level.
#'
#' @examples
#' levelDesc <- sev_proc_level_name("L1C")
#'
#' @export
#'

sev_proc_level_name <- function(procLevel) {
  if (procLevel %in% c("L1C", "L1")) {
    return("Level L1/L1C: Top-of-the-atmosphere reflectance (TOAR)")
  } else if (procLevel %in% c("L2A", "L2")) {
    return("Level L2/L2A: Surface reflectance (SR)")
  } else {
    return("N/A")
  }
}


#' Metadata template
#'
#' Creates the empty metadata table of a product, with the project and contact details
#' from the settings: `projectName`, `projectWebsite`, `contactEntity`, `contactAddress` and
#' `contactEmail` in [sev_config()]. See [sev_meta_update()] for products that exist.
#'
#' @param config Settings created with [sev_config()].
#'
#' @return A data frame with the columns `Parameter` and `Value`.
#'
#' @examples
#' sev_meta_template(sev_config(projectName = "My project"))
#'
#' @export
#'

sev_meta_template <- function(config = sev_config_get()){

  template <- read.csv(system.file("extdata", "meta_template.csv", package = "severus"),
                       colClasses = "character", na.strings = NULL)

  sev_meta_fill(template, c(list(ProjectAcronym = config$projectCode), sev_meta_details(config)))
}


# Fields with the project and contact details, and the settings that they come from
SEV_META_DETAILS <- c(ProjectName    = "projectName",
                      ProjectWebsite = "projectWebsite",
                      ContactEntity  = "contactEntity",
                      ContactAddress = "contactAddress",
                      ContactEmail   = "contactEmail")

# Those that are set. With `empty`, also the others, as empty text.
sev_meta_details <- function(config, empty = FALSE){
  details <- lapply(SEV_META_DETAILS, function(x) config[[x]])
  if(empty) lapply(details, function(x) if(is.null(x)) "" else x) else sev_drop_null(details)
}


#' Metadata of a product
#'
#' Describes how a product was made: data, methods, dates and settings.
#'
#' @param task An object of class `task`, from [sev_task_get()].
#' @param config Settings created with [sev_config()].
#'
#' @return A data frame with the columns `Parameter` and `Value`.
#'
#' @seealso [sev_meta_write()] to save it.
#'
#' @examples
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
#'                             severityIndicator = "RBR", burntAreaDataset = "MyFires",
#'                             referenceYear = 2020, postFireRef = 3, config = config)
#' meta <- sev_meta_build(sev_task_get(tasks, taskID = 1), config)
#' head(meta)
#'
#' @export
#'

sev_meta_build <- function(task, config = sev_config_get()){

  dataset <- sev_dataset_get(sev_ba_dataset(task), config)

  sev_meta_fill(sev_meta_template(config), list(

    ProductType          = "Observed/historical severity",
    ProductName          = paste("Fire/burn severity / Indicator:",
                                 task$severityIndicator, task$baseIndex,
                                 "/", task$preFireType, "window", task$preFireRef,
                                 "months composite"),
    SpatialResolution    = paste(sev_spatial_resolution(task), "meters"),
    TemporalResolution   = paste(task$preFireRef, "months composite"),
    CoordRefSystem       = sev_crs_name(task),
    CalculationDate      = paste(sev_current_date_time(), "UTC"),
    CalculationPlatforms = paste("Google Earth Engine; R package severus",
                                 utils::packageVersion("severus"),
                                 "/ rgee", utils::packageVersion("rgee"),
                                 "/ Earth Engine API", sev_ee_version()),

    BurntAreaDataset     = task$burntAreaDataset,
    BurntAreaDatasetURL  = if(is.null(dataset$url)) "N/A" else dataset$url,
    IgnitionDates        = sev_dates_text(dataset),
    Region               = if(is.null(config$region)) "Not limited" else
                             paste0(c("West ", "south ", "east ", "north "), round(unlist(config$region), 4), collapse = ", "),
    FireYear             = if(config$fireYearStart == 1) "January to December" else
                             paste(month.name[config$fireYearStart], "to", month.name[config$fireYearStart - 1], "of the next year"),
    ReferenceYear        = task$referenceYear,
    MinFireSize          = paste(task$minFireSize, "hectares"),
    OverlappingFires     = "Pixels that burned more than once have the values of the most recent fire",

    SatCollectionData    = paste0(task$satCode, " / ", sev_sat_name(task$satCode),
                                  ifelse(task$satCode %in% c("MOD", "MYD", "MCD"),
                                         paste(" / Product:", task$modisProduct), "")),
    SatProcLevel         = sev_proc_level_name(task$procLevel),
    SatColVersion        = paste(sev_task_collections(task, config), collapse = "; "),
    CloudMaskUsed        = "Yes",
    CloudMaskMethod      = sev_mask_text(task, config),
    OtherCorrections     = sev_corrections_text(task),

    BaseIndex             = paste(task$baseIndex, sev_index_name(task$baseIndex, config), sep = " - "),
    BaseIndexFormula      = sev_index_formula(task$baseIndex, task$satCode, config),
    SeverityIndicator     = task$severityIndicator,
    SeverityIndicatorForm = sev_indicator_formula(task$baseIndex, task$severityIndicator),
    CompAggMeasure        = "Median",

    PreFireType          = paste(task$preFireType, "/", if(sev_pre_fire_type(task) %in% c("fixed", "fix", "f")){
      "period that ends on the ignition date"
    }else{
      paste("same period of the year,", sev_window_years(task),
            "year(s) before the post-fire period, i.e., homologous year")
    }),
    PreFireRefPeriod     = paste(task$preFireRef, "months"),
    PostFireType         = "moving",
    PostFireRefPeriod    = paste("Start post-fire window:",
                                 task$postFireRef - task$preFireRef, "months",
                                 "/ End:", task$postFireRef, "months", ", i.e.,",
                                 paste(sev_post_window_days(task), collapse = " to "),
                                 "days after ignition date"),

    NoDataValue          = "-2147483648. Zero is a valid value",
    WindowsCompleteOn    = as.character(sev_task_check(task, config)$completeOn),

    VersionNumber        = config$productVersion,
    VersionFullNumber    = config$productVersionFull
  ))
}


# The files with the date and the number of images, and the index before and after the fire,
# have the metadata of the same calculation, except for what they are
sev_meta_layer <- function(meta, layer, baseIndex){

  name <- c(DATE  = "Ignition date of the fire in each pixel, in days since 1970-01-01",
            NPRE  = "Number of clear images before the fire",
            NPOST = "Number of clear images after the fire",
            PRE   = paste(baseIndex, "before the fire"),
            POST  = paste(baseIndex, "after the fire"))
  if(!(layer %in% names(name))) return(meta)

  sev_meta_fill(meta, c(
    list(ProductType = "Extra layer", ProductName = name[[layer]], SeverityIndicator = "N/A", SeverityIndicatorForm = "N/A"),
    if(!(layer %in% c("PRE", "POST"))) list(ScaleFactor = "None: values are whole numbers")))
}


# Old metadata with the fields of this version
sev_meta_current <- function(meta, config = sev_config_get()){
  out   <- sev_meta_template(config)
  found <- match(out$Parameter, meta$Parameter)
  out$Value[!is.na(found)] <- meta$Value[found[!is.na(found)]]
  rbind(out, meta[!(meta$Parameter %in% out$Parameter), c("Parameter", "Value")])
}


# How the dates of a dataset are read, in words
sev_dates_text <- function(dataset){
  format <- if(is.null(dataset$dateFormat)) "year-month-day" else if(dataset$dateFormat == "time") "Earth Engine time" else dataset$dateFormat
  paste0("Field ", dataset$dateField, ", read as ", format,
         if(length(dataset$excludeDates) > 0) paste0("; left out because the day is not known: ", paste(dataset$excludeDates, collapse = ", ")),
         if(!is.null(dataset$dateQuality)) paste0("; quality: ", dataset$dateQuality))
}


# Cloud mask of a task, in words
sev_mask_text <- function(task, config = sev_config_get()){

  sat <- sev_sat_code(task)

  out <- if(sat == "S2MSI"){
    if(config$s2CloudMask == "csplus"){
      paste("Cloud Score+ (cs_cdf), pixels with a score of", config$s2ClearScore, "or more are kept")
    }else{
      "QA60 band: clouds and cirrus removed"
    }
  }else if(sat %in% c("HLS", "HLSL30", "HLSS30")){
    paste0("Fmask band: clouds, cloud shadows", if(config$maskDilated) " and pixels next to them", " removed",
           if(!config$maskDilated) "; pixels next to them kept")
  }else if(sat %in% c("VIIRS", "VNP13A1", "VJ213A1")){
    "pixel_reliability band: only pixels rated 0 (excellent) to 3 (marginal) are kept; clouds, shadows and snow removed"
  }else if(sev_modis_product(task) %in% c("MOD13Q1", "MYD13Q1")){
    "SummaryQA band: only pixels of good quality are kept"
  }else if(sat %in% c("MOD", "MYD")){
    "StateQA band: clouds, cloud shadows and cirrus removed"
  }else{
    paste0("QA_PIXEL band: clouds, cloud shadows", if(config$maskDilated) ", pixels next to clouds",
           " and cirrus (Landsat 8 and 9) removed", if(!config$maskDilated) "; pixels next to clouds kept")
  }

  if(!(sev_modis_product(task) %in% c("MOD13Q1", "MYD13Q1")) && !(sat %in% c("VIIRS", "VNP13A1", "VJ213A1"))){
    out <- paste0(out, if(config$maskSnow) "; snow removed" else "; snow not removed")
  }
  return(out)
}


sev_corrections_text <- function(task){
  out <- c(
    if(sev_sat_code(task) %in% c("L7ETM", "LTH")) "Gaps of Landsat 7 filled with the mean of pixels up to 8 pixels away",
    if(sev_sat_code(task) == "LTH") "TM and ETM+ reflectance adjusted to OLI (Roy et al., 2016)",
    if(sev_sat_code(task) %in% c("HLS", "HLSL30", "HLSS30")) "View angle normalized (NBAR), and Sentinel-2 adjusted to Landsat 8, by HLS")
  if(length(out) == 0) "None" else paste(out, collapse = "; ")
}


#' Save product metadata
#'
#' Writes the metadata next to a product file, as text (`.meta.txt`), CSV
#' (`.meta.csv`) and JSON (`.meta.json`).
#'
#' @param meta Metadata from [sev_meta_build()].
#' @param rasterPath Path of the product file.
#'
#' @return The paths of the three files, invisibly.
#'
#' @examples
#' sev_meta_write(sev_meta_template(), file.path(tempdir(), "product.tif"))
#'
#' @export
#'

sev_meta_write <- function(meta, rasterPath){

  paths <- paste0(rasterPath, c(".meta.txt", ".meta.csv", ".meta.json"))

  sev_meta_write_md(meta, paths[1])
  write.csv(meta, paths[2], row.names = FALSE, quote = TRUE, fileEncoding = "UTF-8")
  sev_meta_write_json(meta, paths[3])

  return(invisible(paths))
}


#' Change the project and contact details of products that exist
#'
#' New products take the name and website of the project, and who to contact, from
#' [sev_config()]. This function writes the details of the current settings in the metadata of
#' products that were made before. Nothing is calculated again.
#'
#' @details
#' Only these fields change, in the three metadata files of each product:
#'
#' | Setting | Field in the metadata |
#' |---|---|
#' | `projectName` | `ProjectName` |
#' | `projectWebsite` | `ProjectWebsite` |
#' | `contactEntity` | `ContactEntity` |
#' | `contactAddress` | `ContactAddress` |
#' | `contactEmail` | `ContactEmail` |
#'
#' Settings that are `NULL` leave the field as it is, unless `empty = TRUE`: use it to remove,
#' for example, an old email.
#'
#' Metadata files go with the products when they are shared, so only write what can be public.
#'
#' @param paths Paths of product files (`.tif`). By default, all products of the project,
#' also those of [sev_monitor_fire()] in the folder `monitor`.
#' @param empty Make empty the fields that are not in the settings?
#' @param config Settings created with [sev_config()].
#'
#' @return The paths of the products that changed, invisibly.
#'
#' @examples
#' dir    <- tempfile("severus")
#' config <- sev_config(projectDir = dir, projectName = "My project",
#'                      contactEmail = "contact@example.org")
#' file   <- file.path(dir, "products", "product.tif")
#' dir.create(dirname(file), recursive = TRUE)
#' sev_meta_write(sev_meta_template(sev_config()), file)   # without details
#'
#' sev_meta_update(file, config = config)
#' head(read.csv(paste0(file, ".meta.csv")), 6)
#'
#' @export
#'

sev_meta_update <- function(paths = NULL, empty = FALSE, config = sev_config_get()){

  details <- sev_meta_details(config, empty)
  if(length(details) == 0){
    stop("The settings have no project or contact details. Add them, for example with sev_config(projectName = , contactEmail = ).", call. = FALSE)
  }
  missing <- paths[!file.exists(paste0(paths, ".meta.csv")[seq_along(paths)])]
  if(length(missing) > 0){
    stop("There is no metadata file (.meta.csv) for ", paste(missing, collapse = ", "), call. = FALSE)
  }

  paths <- sev_meta_different(config, paths, empty)
  for(p in paths) sev_meta_write(sev_meta_fill(sev_meta_read(p), details), p)
  return(invisible(paths))
}


# Products with other details than those of the settings
sev_meta_different <- function(config, paths = NULL, empty = FALSE){

  details <- sev_meta_details(config, empty)
  if(is.null(paths)){
    paths <- list.files(file.path(config$projectDir, c("products", "monitor")), "[.]tif[.]meta[.]csv$", recursive = TRUE, full.names = TRUE)
    paths <- sub("[.]meta[.]csv$", "", paths)
  }
  other <- vapply(paths, function(p){
    m <- sev_meta_read(p)
    !is.null(m) && !identical(m$Value[match(names(details), m$Parameter)], unlist(details, use.names = FALSE))
  }, TRUE)
  return(paths[other])
}


# Metadata of a product, or NULL if the file is not one of this package
sev_meta_read <- function(path){
  meta <- tryCatch(read.csv(paste0(path, ".meta.csv"), colClasses = "character", na.strings = NULL, fileEncoding = "UTF-8"), error = function(e) NULL)
  if(identical(names(meta), c("Parameter", "Value")) && all(names(SEV_META_DETAILS) %in% meta$Parameter)) meta
}


# Version of the Earth Engine library in use. Python is not started just for this.
sev_ee_version <- function(){
  if(!reticulate::py_available()){
    return("not recorded")
  }
  return(tryCatch(as.character(rgee::ee_version()), error = function(e) "not recorded"))
}
