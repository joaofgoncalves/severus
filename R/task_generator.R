

#' Valid values of the task parameters
#'
#' Lists the values accepted for each task parameter. Burned area datasets are the
#' ones in your settings.
#'
#' @param config Settings created with [sev_config()].
#'
#' @return A named list.
#'
#' @examples
#' sev_task_values()$severityIndicator
#'
#' @export
#'

sev_task_values <- function(config = sev_config_get()){

  list(

    # Satellite codes
    satCode = unique(sev_sensors()$satCode),

    # Processing levels
    procLevel = c("L1", "L1C", "L2", "L2A", NA), # Can be NA for MODIS

    # MODIS products
    modisProduct = c(stats::na.omit(sev_sensors()$modisProduct), NA), # NA if not MODIS

    # Spectral indices, and the ones added with sev_index()
    baseIndex = c(SEV_INDICES, names(config$indices)),

    # Severity indicators
    severityIndicator = c("DELTA", "DLT", "RDELTA", "RDT", "RBR"),

    burntAreaDataset = as.character(names(config$datasets)),

    preFireType = c("moving", "m", "mov",
                    "fixed",  "f", "fix")
  )
}


#' Check Validity of Parameter Values
#'
#' Checks the values of a task parameter against [sev_task_values()].
#'
#' @param value The value(s) to be checked.
#' @param what Name of the parameter.
#' @param verbose Display a message when a parameter cannot be checked? Default is TRUE.
#' @param config Settings created with [sev_config()].
#'
#' @return TRUE if all values are valid, FALSE otherwise.
#'
#' @examples
#' sev_check_values(c("NBR", "NDVI"), "baseIndex")
#' sev_check_values("XYZ", "baseIndex")
#'
#' @export
#'

sev_check_values <- function(value, what, verbose=TRUE, config=sev_config_get()) {

  # Validate numeric values
  if(what %in% c("preFireRef", "postFireRef")){
    return(is.numeric(value) && !anyNA(value) && all(value > 0))
  }
  if(what == "minFireSize"){
    return(is.numeric(value) && !anyNA(value) && all(value >= 0))
  }

  if(what == "referenceYear"){
    return(is.numeric(value) && !anyNA(value) && all(value == round(value)) &&
             all(value >= 1984 & value <= as.integer(format(Sys.Date(), "%Y"))))
  }

  # Validate other params with specific values/bounded
  vals <- sev_task_values(config)

  if (!(what %in% names(vals))) {
    if(verbose) message("Parameter ",what," cannot be checked by method sev_check_values")
    return(TRUE)
  }

  return(all(value %in% vals[[what]]))
}


#' Create Tasks Table
#'
#' This function creates an empty tasks table with predefined columns to store task-related information.
#' [sev_task_generate()] makes one that is filled.
#'
#' @param n The number of rows to create in the tasks table.
#' @return A data frame representing the tasks table with empty columns.
#'
#' @examples
#' names(sev_task_table(1))
#'
#' @export
#'

sev_task_table <- function(n){

  taskTable <- data.frame(

    # Task identifiers
    taskID          = integer(n),
    taskUID         = character(n),

    # Analysis parameters
    satCode           = character(n),
    procLevel         = character(n),
    modisProduct      = character(n),
    baseIndex         = character(n),
    severityIndicator = character(n),
    burntAreaDataset  = character(n),
    referenceYear     = integer(n),
    preFireRef        = integer(n), # in months
    preFireType       = character(n), # either single/static or moving/relative to the homologous year -1
    postFireRef       = integer(n), # in months
    minFireSize       = double(n),

    # CRS information
    crsCode             = character(n),
    crsName             = character(n)
  )

  return(taskTable)
}


#' Generate Tasks
#'
#' Creates one task for each combination of the parameters.
#'
#' @param taskTable An optional existing tasks table to append the generated tasks to.
#' @param satCode The satellite code.
#' @param procLevel The processing level.
#' @param modisProduct The MODIS product. Only used for MODIS.
#' @param baseIndex The base index.
#' @param severityIndicator The severity indicator: `"DELTA"`, `"RBR"` or `"RDT"`. `RBR` and
#' `RDT` are only accepted with the burn ratios (`NBR`, `NBR2`, `NBRSWIR` and `NBRP`): see
#' [sev_indicator_check()].
#' @param burntAreaDataset Name of a burned area dataset in the settings.
#' @param referenceYear The year of the fires, or the fire year.
#' @param preFireRef The size of the time windows, in months.
#' @param preFireType `"moving"` for the same period in a year before the fire
#' (homologous year), or `"fixed"` for a window that ends at the fire.
#' @param postFireRef The end of the post-fire window, in months after the fire. It cannot be
#' smaller than `preFireRef`, or the window would start before the fire.
#' @param minFireSize The minimum fire size, in hectares.
#' @param config Settings created with [sev_config()].
#'
#' @return A data frame with one row per task, after the rows of `taskTable`.
#'
#' @seealso [sev_task_values()] for the values accepted.
#'
#' @examples
#' config <- sev_config(
#'   datasets = sev_dataset("MyFires", code = "MF",
#'                          asset = "projects/my-project/assets/fires"),
#'   crs = 32755
#' )
#' tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
#'                            severityIndicator = c("DELTA", "RBR"),
#'                            burntAreaDataset = "MyFires", referenceYear = 2024,
#'                            postFireRef = c(3, 6), config = config)
#' tasks[, c("severityIndicator", "referenceYear", "postFireRef", "crsCode")]
#'
#' @export
#'

sev_task_generate <- function(taskTable = NULL, satCode, procLevel = "L2A",
                              modisProduct = NA,
                              baseIndex, severityIndicator, burntAreaDataset,
                              referenceYear, preFireRef = 3, preFireType = "moving",
                              postFireRef, minFireSize = 10,
                              config = sev_config_get()){

  # Check the values of each parameter
  params <- list(satCode           = satCode,
                 procLevel         = procLevel,
                 modisProduct      = modisProduct,
                 baseIndex         = baseIndex,
                 severityIndicator = severityIndicator,
                 burntAreaDataset  = burntAreaDataset,
                 referenceYear     = referenceYear,
                 preFireRef        = preFireRef,
                 preFireType       = preFireType,
                 postFireRef       = postFireRef,
                 minFireSize       = minFireSize)

  for(nm in names(params)){
    if(!sev_check_values(params[[nm]], nm, config = config)){
      stop("The ",nm," value is invalid. See sev_task_values() and the settings.")
    }
  }

  if(any(satCode %in% c("MOD", "MYD")) && anyNA(modisProduct)){
    stop("MODIS tasks need a product in modisProduct, for example \"MOD09A1\".")
  }

  if(min(postFireRef) < max(preFireRef)) stop(SEV_WINDOW_TEXT, call. = FALSE)

  # RBR and RDT are for the burn ratios
  refused <- sev_indicator_check(baseIndex, severityIndicator, config)
  if(length(refused) > 0) stop(refused[1], call. = FALSE)

  crsInfo <- sev_crs_resolve(config)

  # Generate combinations of parameters
  taskCombns <- expand.grid(satCode, procLevel, modisProduct, baseIndex, severityIndicator,
                            burntAreaDataset, referenceYear, preFireRef,
                            preFireType, postFireRef, minFireSize,
                            stringsAsFactors = FALSE)

  # Name columns for indexing
  colnames(taskCombns) <- c("satCode","procLevel", "modisProduct", "baseIndex",
                            "severityIndicator", "burntAreaDataset","referenceYear",
                            "preFireRef", "preFireType", "postFireRef", "minFireSize")

  # The product is only for MODIS. Without it, tasks of other satellites could be repeated
  taskCombns$modisProduct[!(taskCombns$satCode %in% c("MOD", "MYD"))] <- NA
  taskCombns <- unique(taskCombns)

  # Generate a new task table
  nr <- nrow(taskCombns)
  newTaskTable <- sev_task_table(nr)

  if(is.null(taskTable)){
    taskID_start <- 1
    taskID_end <- nr
  }else{
    taskID_start <- max(0, taskTable$taskID) + 1
    taskID_end <- taskID_start + nr - 1
  }

  ### Save the task parameters to the task table

  # Sat data and indices
  newTaskTable$satCode           <- taskCombns$satCode
  newTaskTable$procLevel         <- taskCombns$procLevel
  newTaskTable$modisProduct      <- taskCombns$modisProduct

  # Add indices and severity indicators
  newTaskTable$baseIndex         <- taskCombns$baseIndex
  newTaskTable$severityIndicator <- taskCombns$severityIndicator
  newTaskTable$minFireSize       <- taskCombns$minFireSize

  # Burned dataset and reference year
  newTaskTable$burntAreaDataset  <- taskCombns$burntAreaDataset
  newTaskTable$referenceYear     <- taskCombns$referenceYear

  # Reference periods
  newTaskTable$preFireRef        <- taskCombns$preFireRef
  newTaskTable$preFireType       <- taskCombns$preFireType
  newTaskTable$postFireRef       <- taskCombns$postFireRef

  # Main task identifiers
  newTaskTable$taskID          <- taskID_start:taskID_end
  newTaskTable$taskUID         <- uuid::UUIDgenerate(n = nr)

  # CRS information
  newTaskTable$crsCode <- crsInfo$code
  newTaskTable$crsName <- crsInfo$name


  if(is.null(taskTable)){
    return(newTaskTable)
  }else{
    return(rbind(taskTable, newTaskTable))
  }

}
