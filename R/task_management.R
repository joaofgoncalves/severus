

## ------------------------------------------------------------------------------------- ##
## GET TASKS AND THEIR PROPERTIES ----
## ------------------------------------------------------------------------------------- ##


#' Get a single task by its identifiers
#'
#' Finds one task in a task table by any of its identifiers. If several identifiers are
#' given, the task must match all of them.
#'
#' @param taskTable A data frame with the task table. If not provided, it is read from
#' taskTablePath.
#' @param taskID The ID of the task (row number given when it was created).
#' @param taskUID The unique ID of the task.
#' @param geeTaskID The ID of the GEE stage.
#' @param geeTaskCode The task code given by Google Earth Engine.
#' @param postProcTaskID The ID of the post-processing stage.
#' @param closingTaskID The ID of the closing stage.
#' @param taskTablePath The path to the task table file.
#'
#' @return A data frame with one row and the additional class `task`.
#'
#' @examples
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
#'                            severityIndicator = "RBR", burntAreaDataset = "MyFires",
#'                            referenceYear = 2024, postFireRef = c(3, 6),
#'                            config = config)
#' task <- sev_task_get(tasks, taskID = 2)
#' sev_post_fire_ref(task)
#'
#' @export
#'

sev_task_get <- function(taskTable      = NULL,
                         taskID         = NULL,
                         taskUID        = NULL,
                         geeTaskID      = NULL,
                         geeTaskCode    = NULL,
                         postProcTaskID = NULL,
                         closingTaskID  = NULL,
                         taskTablePath) {

  ids <- sev_drop_null(list(
    taskID         = taskID,
    taskUID        = taskUID,
    geeTaskID      = geeTaskID,
    geeTaskCode    = geeTaskCode,
    postProcTaskID = postProcTaskID,
    closingTaskID  = closingTaskID
  ))

  if (length(ids) == 0) {
    stop("At least one UID or ID needed")
  }

  if (is.null(taskTable)) {
    taskTable <- sev_task_read_table(taskTablePath)
  }

  idx <- rep(TRUE, nrow(taskTable))
  for (nm in names(ids)) {
    idx <- idx & taskTable[[nm]] %in% ids[[nm]]
  }

  if (sum(idx) != 1) {
    stop("Expected one task and found ", sum(idx), " for ",
         paste(names(ids), unlist(ids), sep = " = ", collapse = ", "))
  }

  outTask <- taskTable[idx, ]
  class(outTask) <- c("task", class(outTask))

  return(outTask)
}


#' Read the parameters of a task
#'
#' Each function returns one parameter of a task.
#'
#' @param x An object of class `task`, from [sev_task_get()].
#' @param taskStep Processing stage: `"main"`, `"gee"`, `"post"`, `"meta"` or `"close"`.
#' @param ... Not used.
#'
#' @return The value of the parameter.
#'
#' @name task_parameters
NULL


#' @rdname task_parameters
#' @export
sev_sat_code <- function(x) UseMethod("sev_sat_code", x)

#' @rdname task_parameters
#' @export
sev_proc_level <- function(x) UseMethod("sev_proc_level", x)

#' @rdname task_parameters
#' @export
sev_modis_product <- function(x) UseMethod("sev_modis_product", x)

#' @rdname task_parameters
#' @export
sev_base_index <- function(x) UseMethod("sev_base_index", x)

#' @rdname task_parameters
#' @export
sev_severity_indicator <- function(x) UseMethod("sev_severity_indicator", x)

#' @rdname task_parameters
#' @export
sev_ba_dataset <- function(x) UseMethod("sev_ba_dataset", x)

#' @rdname task_parameters
#' @export
sev_reference_year <- function(x) UseMethod("sev_reference_year", x)

#' @rdname task_parameters
#' @export
sev_pre_fire_ref <- function(x) UseMethod("sev_pre_fire_ref", x)

#' @rdname task_parameters
#' @export
sev_pre_fire_type <- function(x) UseMethod("sev_pre_fire_type", x)

#' @rdname task_parameters
#' @export
sev_post_fire_ref <- function(x) UseMethod("sev_post_fire_ref", x)

#' @rdname task_parameters
#' @export
sev_min_fire_size <- function(x) UseMethod("sev_min_fire_size", x)

#' @rdname task_parameters
#' @export
sev_crs_code <- function(x) UseMethod("sev_crs_code", x)

#' @rdname task_parameters
#' @export
sev_crs_name <- function(x) UseMethod("sev_crs_name", x)

#' @rdname task_parameters
#' @export
sev_task_status <- function(x, taskStep, ...) UseMethod("sev_task_status", x)

#' @rdname sev_post_window_days.task
#' @export
sev_post_window_days <- function(x, ...) UseMethod("sev_post_window_days", x)

#' @rdname sev_spatial_resolution.task
#' @export
sev_spatial_resolution <- function(x) UseMethod("sev_spatial_resolution", x)


## ------------------------------------------------------------------------------------- ##
# Get functions to access task parameters

#' @export
sev_sat_code.task <- function(x) as.character(x$satCode)

#' @export
sev_proc_level.task <- function(x) as.character(x$procLevel)

#' @export
sev_modis_product.task <- function(x) as.character(x$modisProduct)

#' @export
sev_base_index.task <- function(x) as.character(x$baseIndex)

#' @export
sev_severity_indicator.task <- function(x) as.character(x$severityIndicator)

#' @export
sev_ba_dataset.task <- function(x) as.character(x$burntAreaDataset)

#' @export
sev_reference_year.task <- function(x) as.integer(x$referenceYear)

#' @export
sev_pre_fire_ref.task <- function(x) as.integer(x$preFireRef)

#' @export
sev_pre_fire_type.task <- function(x) as.character(x$preFireType)

#' @export
sev_post_fire_ref.task <- function(x) as.integer(x$postFireRef)

#' @export
sev_min_fire_size.task <- function(x) as.double(x$minFireSize)

#' @export
sev_crs_code.task <- function(x) as.character(x$crsCode)

#' @export
sev_crs_name.task <- function(x) as.character(x$crsName)

#' @export
sev_task_status.task <- function(x, taskStep, ...) {

  column <- switch(taskStep,
                   main  = "mainStatus",
                   gee   = "geeTaskStatus",
                   post  = "postProcTaskStatus",
                   meta  = "metadataTaskStatus",
                   close = "closingTaskStatus",
                   stop("Unknown stage in taskStep: ", taskStep))

  return(as.character(x[[column]]))
}


## ------------------------------------------------------------------------------------- ##
## OTHER PROPERTIES ----
## ------------------------------------------------------------------------------------- ##

#' Spatial Resolution for Task
#'
#' This function determines the spatial resolution for a given task based on the satellite
#' code and MODIS product (if applicable).
#'
#' @param x A task object containing information about the satellite code and the MODIS
#' product (if applicable).
#'
#' @return The spatial resolution in meters.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_spatial_resolution(task)
#' }
#'
#' @export
#'

sev_spatial_resolution.task <- function(x) {
  if (x$satCode %in% c("L5TM", "L7ETM", "L8OLI", "L8TIRS", "LTH")) {

    spatialRes <- 30

  } else if (x$satCode %in% c("MOD", "MYD", "MCD")) {
    if (x$modisProduct %in% c("MOD13Q1", "MOD09GQ", "MOD09Q1",
                              "MYD09GQ", "MYD09Q1", "MYD13Q1")) {
      spatialRes <- 250

    } else if (x$modisProduct %in% c("MOD09A1", "MYD09A1", "MCD43A4")) {

      spatialRes <- 500

    } else {
      stop("Cannot find spatial resolution - unsupported MODIS product")
    }
  } else if (x$satCode == "S2MSI") {

    spatialRes <- 20

  }
  else{
    stop("Satellite code not supported in sev_spatial_resolution")
  }

  return(spatialRes)
}


#' Post-Fire Window Days for Task
#'
#' This function calculates the number of days in the post-fire window for a given task,
#' based on the pre-fire and post-fire references.
#'
#' @param x A task object containing information about the pre-fire and post-fire references.
#' @param ... Not used.
#'
#' @return A numeric vector with two elements: the number of days in the post-fire window
#' from pre-fire reference to post-fire reference, and the number of days in the post-fire
#' reference.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_post_window_days(task)
#' }
#'
#' @export
#'

sev_post_window_days.task <- function(x, ...) {
  return(c(
    (sev_post_fire_ref(x) - sev_pre_fire_ref(x)) * 30 + 1,
    sev_post_fire_ref(x) * 30
  ))
}


#' Generate Task Filename
#'
#' This function generates a filename for a given task based on its properties and the
#' project settings.
#'
#' @param task A task object containing information about the task.
#' @param config Settings created with [sev_config()].
#'
#' @return A character string representing the generated filename for the task.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_filename(task)
#' }
#'
#' @export
#'

sev_task_filename <- function(task, config = sev_config_get()){

  satCode           = sev_sat_code(task)
  baseIndex         = sev_base_index(task)
  severityIndicator = sev_severity_indicator(task)

  burntAreaDataset  = sev_dataset_get(sev_ba_dataset(task), config)$code
  referenceYear     = sev_reference_year(task)

  fixedPreFireWindowSize    = sev_pre_fire_ref(task)
  preFireWindowType         = sev_pre_fire_type(task)
  postFireWindowEndMonths   = sev_post_fire_ref(task)
  crsCode                   = sev_crs_code(task)

  refPeriods = paste0(
    # Pre-fire ref period
    ifelse(preFireWindowType %in% c("moving","mov","m"),"R","S"),sev_pad_number(fixedPreFireWindowSize),
    # Post-fire ref period
    "P",sev_pad_number(postFireWindowEndMonths))

  prodName = sev_product_name(ProjectAccronym   = config$projectCode,
                              SeverityIndicator = severityIndicator,
                              BaseIndex         = baseIndex,
                              SatCode           = satCode,
                              BurntAreaDataset  = burntAreaDataset,
                              ReferenceYear     = referenceYear,
                              RefPeriods        = refPeriods,
                              CRScode           = crsCode, # CRS code of the task
                              addCalcDate       = FALSE,
                              VersionNumber     = config$productVersion)

  return(prodName)
}


## ------------------------------------------------------------------------------------- ##
## TRASNFORM FUNCTIONS ----
## ------------------------------------------------------------------------------------- ##


#' Convert Task to Data Frame
#'
#' This function converts a task object into a data frame, where each column represents a
#' task parameter and the corresponding value.
#'
#' @param task A task object containing information about the task.
#'
#' @return A data frame with two columns: "taskParam" representing the task parameter names,
#' and "taskValue" representing the corresponding task values.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_to_df(task)
#' }
#'
#' @export
#'

sev_task_to_df <- function(task) {
  data.frame(
    taskParam = colnames(task),
    taskValue = as.character(task[1, ])
  )
}


## ------------------------------------------------------------------------------------- ##
## UPDATE SUB-TASKS STATUS ----
## ------------------------------------------------------------------------------------- ##

#' Update GEE Task
#'
#' This function updates the status and information of a Google Earth Engine (GEE) task in
#' the task table.
#'
#' @param geeTask The GEE task object to update.
#' @param task The task object containing information about the task.
#' @param taskTable The task table to update (optional). If not provided, it will be
#' read from the specified \code{taskTablePath}.
#' @param taskTablePath The file path to the task table.
#'
#' @return \code{TRUE} if the update is successful, \code{FALSE} otherwise.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' geeTask <- sev_gee_process_task(task)
#' sev_task_update_gee(geeTask, task, taskTablePath = "tasks.csv")
#' }
#'
#' @export
#'

sev_task_update_gee <- function(geeTask, task, taskTable=NULL, taskTablePath){

  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if(is.null(taskTable)){
    taskTable <- sev_task_read_table(taskTablePath)
  }

  if(is.null(lck))
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)

  taskStatusList <- try(sev_gee_task_status(geeTask))

  if(inherits(taskStatusList,"try-error")){

    return(FALSE)

  }else{

    if(taskStatusList$state %in% c("RUNNING","READY")){
      geeTaskStatus <- "GEE PROCESSING"
    }
    else if(taskStatusList$state == "FAILED"){
      geeTaskStatus <- "GEE PROCESSING ERROR"
    }
    else if(taskStatusList$state == "COMPLETED"){
      geeTaskStatus <- "GEE COMPLETED"
    }
    else if(taskStatusList$state == "CANCELLED"){
      geeTaskStatus <- "GEE CANCELLED"
    }
    else{
      geeTaskStatus <- "GEE STATUS UNKNOWN"
    }

    idx <- taskTable$taskUID == task$taskUID
    taskTable[idx, "geeTaskCode"]   <- taskStatusList$id
    taskTable[idx, "geeTaskStatus"] <- geeTaskStatus
    taskTable[idx, "fileName"]      <- taskStatusList$description

  }

  out <- try({
    sev_task_write_table(taskTable, taskTablePath)
    filelock::unlock(lck)
  })

  if(inherits(out,"try-error")){
    return(FALSE)
  }else{
    return(TRUE)
  }

}


#' Start GEE Task status
#'
#' This function updates the status of a task in the task table to indicate that the associated
#' Google Earth Engine (GEE) task has started.
#'
#' @param task The task object containing information about the task.
#' @param taskTable The task table to update (optional). If not provided, it will be read
#' from the specified \code{taskTablePath}.
#' @param taskTablePath The file path to the task table.
#'
#' @return \code{TRUE} if the update is successful, \code{FALSE} otherwise.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_start_gee(task, taskTablePath = "tasks.csv")
#' }
#'
#' @export
#'

sev_task_start_gee <- function(task, taskTable=NULL, taskTablePath){

  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if(is.null(taskTable)){
    taskTable <- sev_task_read_table(taskTablePath)
  }

  if(is.null(lck))
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)

  idx <- taskTable$taskUID == task$taskUID
  taskTable[idx, "geeTaskStatus"] <- "GEE STARTED"

  out <- try({
    sev_task_write_table(taskTable, taskTablePath)
    filelock::unlock(lck)
  })

  if(inherits(out,"try-error")){
    return(FALSE)
  }else{
    return(TRUE)
  }
}


#' Update Post-Processing Task status
#'
#' This function updates the status of a post-processing task in the task table.
#'
#' @param task The task object containing information about the task.
#' @param state The new state of the post-processing task.
#' @param taskTable The task table to update (optional). If not provided, it will
#' be read from the specified \code{taskTablePath}.
#' @param taskTablePath The file path to the task table.
#'
#' @return \code{TRUE} if the update is successful, \code{FALSE} otherwise.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_update_post(task, state = "COMPLETED", taskTablePath = "tasks.csv")
#' }
#'
#' @export
#'

sev_task_update_post <- function(task, state, taskTable=NULL, taskTablePath){
  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if(is.null(taskTable)){
    taskTable <- sev_task_read_table(taskTablePath)
  }

  if(is.null(lck))
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)


  idx <- taskTable$taskUID == task$taskUID
  taskTable[idx, "postProcTaskStatus"] <- state

  out <- try({
    #sev_task_write_table(taskTable)
    sev_task_write_table(taskTable, taskTablePath)

    filelock::unlock(lck)
  })

  if(inherits(out,"try-error")){
    return(FALSE)
  }else{
    return(TRUE)
  }

}


#' Update Metadata Task status
#'
#' This function updates the status of a metadata task in the task table.
#'
#' @param task The task object containing information about the task.
#' @param state The new state of the metadata task.
#' @param taskTable The task table to update (optional). If not provided,
#' it will be read from the specified \code{taskTablePath}.
#' @param taskTablePath The file path to the task table.
#'
#' @return \code{TRUE} if the update is successful, \code{FALSE} otherwise.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_update_meta(task, state = "COMPLETED", taskTablePath = "tasks.csv")
#' }
#'
#' @export
#'

sev_task_update_meta <- function(task, state, taskTable = NULL, taskTablePath) {
  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if (is.null(taskTable)) {
    taskTable <- sev_task_read_table(taskTablePath)
  }

  if (is.null(lck)) {
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)
  }


  idx <- taskTable$taskUID == task$taskUID
  taskTable[idx, "metadataTaskStatus"] <- state

  out <- try({
    #sev_task_write_table(taskTable)
    sev_task_write_table(taskTable, taskTablePath)

    filelock::unlock(lck)
  })

  if (inherits(out, "try-error")) {
    return(FALSE)
  } else {
    return(TRUE)
  }
}


#' Update Closing Task status
#'
#' This function updates the status of a closing task in the task table.
#'
#' @param task The task object containing information about the task.
#' @param state The new state of the closing task.
#' @param taskTable The task table to update (optional). If not provided,
#' it will be read from the specified \code{taskTablePath}.
#' @param taskTablePath The file path to the task table.
#'
#' @return \code{TRUE} if the update is successful, \code{FALSE} otherwise.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_update_closing(task, state = "COMPLETED", taskTablePath = "tasks.csv")
#' }
#'
#' @export
#'

sev_task_update_closing <- function(task, state, taskTable = NULL, taskTablePath) {
  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if (is.null(taskTable)) {
    taskTable <- sev_task_read_table(taskTablePath)
  }

  if (is.null(lck)) {
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)
  }

  idx <- taskTable$taskUID == task$taskUID
  taskTable[idx, "closingTaskStatus"] <- state

  out <- try({
    #sev_task_write_table(taskTable)
    sev_task_write_table(taskTable, taskTablePath)

    filelock::unlock(lck)
  })

  if (inherits(out, "try-error")) {
    return(FALSE)
  } else {
    return(TRUE)
  }
}


#' Update Main Task status
#'
#' This function updates the status of a main task in the task table.
#'
#' @param task The task object containing information about the task.
#' @param state The new state of the main task.
#' @param taskTable The task table to update (optional). If not provided,
#' it will be read from the specified \code{taskTablePath}.
#' @param taskTablePath The file path to the task table.
#'
#' @return \code{TRUE} if the update is successful, \code{FALSE} otherwise.
#'
#' @examples
#' \dontrun{
#' task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
#' sev_task_update_main(task, state = "COMPLETED", taskTablePath = "tasks.csv")
#' }
#'
#' @export
#'

sev_task_update_main <- function(task, state, taskTable = NULL, taskTablePath) {
  # Acquire a lock over the file
  lck <- filelock::lock(paste0(tools::file_path_sans_ext(taskTablePath),
                               ".lock"), timeout = 30000)

  if (is.null(taskTable)) {
    taskTable <- sev_task_read_table(taskTablePath)
  }

  if (is.null(lck)) {
    stop("Failed to acquire a lock over the task table file!", call. = TRUE)
  }

  idx <- taskTable$taskUID == task$taskUID
  taskTable[idx, "mainStatus"] <- state

  out <- try({
    #sev_task_write_table(taskTable)
    sev_task_write_table(taskTable, taskTablePath)

    filelock::unlock(lck)
  })

  if (inherits(out, "try-error")) {
    return(FALSE)
  } else {
    return(TRUE)
  }
}
