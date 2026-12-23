

## ------------------------------------------------------------------------------------- ##
## GET TASKS AND THEIR PROPERTIES ----
## ------------------------------------------------------------------------------------- ##


#' Get a single task by its identifiers
#'
#' Finds one task in a task table by any of its identifiers. If several identifiers are
#' given, the task must match all of them.
#'
#' @param taskTable A data frame with the task table, from [sev_task_generate()].
#' @param taskID The ID of the task (row number given when it was created).
#' @param taskUID The unique ID of the task.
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

sev_task_get <- function(taskTable, taskID = NULL, taskUID = NULL) {

  ids <- sev_drop_null(list(
    taskID         = taskID,
    taskUID        = taskUID
  ))

  if (length(ids) == 0) {
    stop("At least one UID or ID needed")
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
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
#'                             burntAreaDataset = "MyFires", referenceYear = 2023,
#'                             postFireRef = 6, config = config)
#' task   <- sev_task_get(tasks, taskID = 1)
#' sev_spatial_resolution(task)
#'
#' @export
#'

sev_spatial_resolution.task <- function(x) {
  return(sev_sensor_get(sev_sat_code(x), sev_modis_product(x))$resolution)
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
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
#'                             burntAreaDataset = "MyFires", referenceYear = 2023,
#'                             postFireRef = 6, config = config)
#' task   <- sev_task_get(tasks, taskID = 1)
#' sev_post_window_days(task)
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
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
#'                             burntAreaDataset = "MyFires", referenceYear = 2023,
#'                             postFireRef = 6, config = config)
#' task   <- sev_task_get(tasks, taskID = 1)
#' sev_task_filename(task, config)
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
#' config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
#' tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
#'                             burntAreaDataset = "MyFires", referenceYear = 2023,
#'                             postFireRef = 6, config = config)
#' task   <- sev_task_get(tasks, taskID = 1)
#' sev_task_to_df(task)
#'
#' @export
#'

sev_task_to_df <- function(task) {
  data.frame(
    taskParam = colnames(task),
    taskValue = as.character(task[1, ])
  )
}
