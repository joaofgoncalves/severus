
#' Get List of Status Values
#'
#' This function returns a character vector containing a list of status values
#' for a specific process.
#'
#' @return A character vector containing the list of status values.
#' @export
#'

sev_task_statuses <- function(){

  return(c(
    "NOT COMPLETED",
    "COMPLETED",

    "GEE NOT COMPLETED",
    "GEE TASKED",
    "GEE STARTED",
    "GEE PROCESSING",
    "GEE PROCESSING ERROR",
    "GEE COMPLETED",
    "GEE CANCELLED",
    "GEE STATUS UNKNOWN",

    "POST NOT COMPLETED",
    "POST TASKED",
    "POST PROCESSING",
    "POST PROCESSING ERROR",
    "POST COMPLETED",

    "METADATA NOT COMPLETED",
    "METADATA TASKED",
    "METADATA PROCESSING",
    "METADATA PROCESSING ERROR",
    "METADATA COMPLETED",

    "CLOSING NOT COMPLETED",
    "CLOSING TASKED",
    "CLOSING PROCESSING",
    "CLOSING PROCESSING ERROR",
    "CLOSING COMPLETED"
   )
  )
}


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
    satCode = c("S2MSI", "MOD", "MYD", "MCD", "L5TM", "L7ETM",
                "L8OLI", "L8TIRS", "LTH"),

    # Processing levels
    procLevel = c("L1", "L1C", "L2", "L2A", NA), # Can be NA for MODIS

    # MODIS products
    modisProduct = c("MOD09A1", "MOD13Q1", "MOD09GQ", "MOD09Q1",
                     "MYD09A1", "MYD09GQ", "MYD09Q1", "MYD13Q1",
                     "MCD43A4", NA), # Can be NA for Sentinel-2 and Landsat

    # Spectral indices
    baseIndex = c("NBR", "NDVI", "EVI", "TCTB", "TCTG", "TCTW",
                  "NBRSWIR", "MIRBI", "CSI", "NBRP", "LST",
                  "LAI", "GPP", "NPP", "ALB", "FVC",
                  "BAI", "DBSI", "NBR2", "GEMI", "SAVI", "MSAVI", "NDWI"),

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
  if(what %in% c("preFireRef", "postFireRef", "minFireSize")){
    return(is.numeric(value) && !anyNA(value) && all(value > 0))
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
#'
#' @param n The number of rows to create in the tasks table.
#' @return A data frame representing the tasks table with empty columns.
#' @export
#'

sev_task_table <- function(n){

  taskTable <- data.frame(

    # Task identifiers & status
    taskID          = integer(n),
    taskUID         = character(n),
    mainStatus      = character(n),
    fileName        = character(n),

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

    # GEE task code & status
    geeTaskID       = character(n),
    geeTaskCode     = character(n), # The Task ID from GEE platform
    geeTaskStatus   = character(n),

    # Post-processing task code & status
    postProcTaskID      = character(n),
    postProcTaskStatus  = character(n),

    # Metadata task code & status
    metadataTaskID      = character(n),
    metadataTaskStatus  = character(n),

    # Closing task code & status
    closingTaskID       = character(n),
    closingTaskStatus   = character(n),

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
#' @param severityIndicator The severity indicator.
#' @param burntAreaDataset Name of a burned area dataset in the settings.
#' @param referenceYear The year of the fires, or the fire year.
#' @param preFireRef The size of the time windows, in months.
#' @param preFireType `"moving"` for the same period in a year before the fire
#' (homologous year), or `"fixed"` for a window that ends at the fire.
#' @param postFireRef The end of the post-fire window, in months after the fire.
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

  if(any(satCode %in% c("MOD", "MYD", "MCD")) && anyNA(modisProduct)){
    stop("MODIS tasks need a product in modisProduct, for example \"MOD09A1\".")
  }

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
  newTaskTable$mainStatus      <- "NOT COMPLETED"

  # GEE task codes & status
  newTaskTable$geeTaskID       <- uuid::UUIDgenerate(n = nr)
  newTaskTable$geeTaskCode     <- NA # The Task ID from GEE platform
  newTaskTable$geeTaskStatus   <- "GEE NOT COMPLETED"

  # Post-processing tasks code & status
  newTaskTable$postProcTaskID      <- uuid::UUIDgenerate(n = nr)
  newTaskTable$postProcTaskStatus  <- "POST NOT COMPLETED"

  # Metadata tasks code & status
  newTaskTable$metadataTaskID      <- uuid::UUIDgenerate(n = nr)
  newTaskTable$metadataTaskStatus  <- "METADATA NOT COMPLETED"

  # Closing tasks code & status
  newTaskTable$closingTaskID       <- uuid::UUIDgenerate(n = nr)
  newTaskTable$closingTaskStatus   <- "CLOSING NOT COMPLETED"

  # CRS information
  newTaskTable$crsCode <- crsInfo$code
  newTaskTable$crsName <- crsInfo$name


  if(is.null(taskTable)){
    return(newTaskTable)
  }else{
    return(rbind(taskTable, newTaskTable))
  }

}


#' Read Tasks Table
#'
#' This function reads a task table from a specified file path and returns the table as a data frame.
#' Uses a file lock.
#'
#' @param taskTablePath The file path of the task table.
#' @return A data frame representing the read task table.
#' @export
#'

sev_task_read_table <- function(taskTablePath){

  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if(is.null(lck))
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)

  tb <- read.csv(taskTablePath)

  filelock::unlock(lck)

  return(tb)

}


#' Write Tasks Table
#'
#' This function writes a task table to a specified file path.
#' Uses a file lock over the to ensure concurrence management.
#'
#' @param taskTable The task table to be written (data frame).
#' @param taskTablePath The file path where the task table should be written.
#' @return TRUE if the writing is successful, FALSE otherwise.
#' @export
#'

sev_task_write_table <- function(taskTable, taskTablePath){

  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if(is.null(lck))
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)

  # After getting the lock write the file
  write.csv(taskTable,
            file      = taskTablePath,
            row.names = FALSE)

  # Unlock to the file to make it available
  # to other processes if needed
  filelock::unlock(lck)
  return(TRUE)
}
