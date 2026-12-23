

## ----------------------------------------------------------------------------------- ##
## TASK MANAGEMENT FUNCTIONS ----
## ----------------------------------------------------------------------------------- ##


#' Retrieve the status of a Google Earth Engine (GEE) task and convert it to an R list object
#'
#' This function retrieves the status of a GEE task and converts it to an R list object.
#'
#' @param geeTask The GEE task object.
#' @return A list containing the task status and additional parameters for the download function.
#'
#' @details
#' The function checks the status of the GEE task using \code{ee$batch$Task$status(geeTask)} and converts
#' the result from Python to an R list object using the \code{ee_utils_py_to_r} function. It then adds
#' extra parameters to the output list, such as the file export options, filename prefix, and file format,
#' which are needed for the download function but cannot be stored directly from the GEE task object.
#'
#' If the task has finished and the \code{"destination_uris"} field exists in the output list, the function
#' retrieves the basename of the URI for the Google Drive file and stores it as \code{basename_uri}.
#'
#' @seealso
#' [rgee::ee_utils_py_to_r()]
#'
#' @examples
#' \dontrun{
#' # Assuming 'geeTask' is a valid GEE task object
#' sev_gee_task_status(geeTask)
#' }
#'
#' @export

sev_gee_task_status <- function(geeTask){

  # Check task Status and convert back to a R list object
  out <- ee_utils_py_to_r(ee$batch$Task$status(geeTask))

  # Add extra parameters to feed the download function without using the
  # actual GEE task object (which is non-storable)
  out$ExportOptions  <- geeTask[["config"]][["fileExportOptions"]]
  out$filenamePrefix <- out$ExportOptions[["driveDestination"]][["filenamePrefix"]]
  out$fileFormat     <- out$ExportOptions[["fileFormat"]]

  # Get URI for google drive if the calculation is finished
  if("destination_uris" %in% names(out)){
    out$basename_uri   <- basename(out[["destination_uris"]])
  }

  return(out)
}


#' Check the status of a Google Earth Engine (GEE) task and wait until completion
#'
#' This function checks the status of a GEE task at regular intervals and waits until the
#' task is completed, failed, or cancelled.
#'
#' @param geeTask The GEE task object.
#' @param sleep The number of seconds to sleep between status checks (default is 60 seconds).
#' @param verbose If TRUE, verbose output will be printed during the status check (default
#' is FALSE).
#'
#' @return The final status of the GEE task as a list.
#'
#' @details
#' The function initializes the `status` variable as "RUNNING" and starts a timer. It then
#' enters a `repeat` loop
#' where it calls the `sev_gee_task_status` function to retrieve the current status of the GEE
#' task. The loop continues until the task status is one of "COMPLETED", "FAILED", "CANCELLED",
#' or "CANCEL_REQUESTED". During each iteration, the function calculates the time difference and
#' prints the GEE process ID, task status, and approximate run time if `verbose` is set to TRUE.
#'
#' Once the loop is exited, the function checks the final status and prints appropriate
#' messages if `verbose` is TRUE. It then returns the final status of the GEE task as a list.
#'
#' @seealso
#' \code{\link{sev_gee_task_status}}
#'
#' @examples
#' \dontrun{
#' # Assuming 'geeTask' is a valid GEE task object
#' sev_gee_task_wait(geeTask)
#' }
#'
#' @export

sev_gee_task_wait <- function(geeTask, sleep=60, verbose=FALSE){


  # initialize the status variable
  status <- "RUNNING"
  ti <- Sys.time()

  # use a while loop to check the status every n seconds
  repeat{

    # call the sev_gee_task_status function and store the result in the status variable
    geeStatus <- sev_gee_task_status(geeTask)

    status <- geeStatus$state

    tf = Sys.time()
    diff <- as.numeric(difftime(tf, ti, units = "secs"))

    # Calculate the number of minutes and seconds in the time difference
    mins <- floor(diff / 60)
    secs <- diff %% 60

    if(verbose){
      message("GEE Process ID: ",geeStatus$id," | Status: ",geeStatus$state,
              " | approx. run time: ",mins," mins ",round(secs)," seconds")
    }

    if(status %in% c("COMPLETED", "FAILED", "CANCELLED", "CANCEL_REQUESTED")){
      break
    }else{
      Sys.sleep(sleep)
      #if(verbose) cat("\014")
    }
  }

  if(verbose){
    if(status=="COMPLETED"){
      if(verbose) message("GEE Process ID: ",geeStatus$id," completed")
    }
    if(status=="FAILED"){
      if(verbose) warning("GEE Process ID: ",geeStatus$id," failed")
    }
    if(status %in% c("CANCELLED","CANCEL_REQUESTED")){
      if(verbose) warning("GEE Process ID: ",geeStatus$id," cancelled")
    }
  }
  return(geeStatus)
}


#' Download a Google Earth Engine (GEE) task result from Google Drive
#'
#' This function downloads a GEE task result from Google Drive to a local folder.
#'
#' @param geeTask The GEE task object or GEE status list.
#' @param outFolder The output folder to save the downloaded file.
#' @param dataFormat The format of the downloaded file (default is "tif").
#' @return The path to the downloaded file if successful, NULL otherwise.
#'
#' @details
#' The function first checks the status of the GEE task using the \code{sev_gee_task_status}
#' function. If the task is in the "COMPLETED" state, it proceeds to download the result from Google
#' Drive to the specified \code{outFolder}. The downloaded file is named based on the task description
#' and the specified \code{dataFormat}.
#'
#' If the input \code{geeTask} is a GEE task object of class \code{"ee.batch.Task"}, the
#' function calls \code{ee_drive_to_local} the task has already been completed
#' and calls \code{ee_drive_to_local} directly.
#'
#' The function returns the path to the downloaded file if the download is successful. Otherwise,
#' it returns NULL.
#'
#' @seealso
#' \code{\link{sev_gee_task_status}}, [rgee::ee_drive_to_local()]
#'
#' @export

sev_gee_download_drive <- function(geeTask, outFolder, dataFormat="tif"){

  # Use a ee.batch.Task / python.builtin.object

  if(inherits(geeTask,"ee.batch.Task")){

    taskStatusList <- sev_gee_task_status(geeTask)

    if(taskStatusList$state == "COMPLETED"){

      outFile <- paste0(outFolder,"/",taskStatusList$description,".",dataFormat)

      out <- try(ee_drive_to_local(task      = geeTask,
                                   dsn       = outFile,
                                   overwrite = TRUE,
                                   consider  = "last"))

    }else{
      return(NULL)
    }

  # Use a GEE status list instead

  }else if(inherits(geeTask, "list")){

    outFile <- paste0(outFolder,"/",geeTask$description,".",dataFormat)

    out <- try(ee_drive_to_local(task      = geeTask,
                                 dsn       = outFile,
                                 overwrite = TRUE,
                                 consider  = "last"))

  }else{
    stop("Non-supported object type in geeTask for method sev_gee_download_drive.")
  }

  if(inherits(out,"try-error")){
    return(NULL)
  }else{
    return(outFile)
  }
}


#' Save a Google Earth Engine (GEE) status list to disk.
#'
#' This function saves a GEE status list to disk as RDS and CSV files.
#'
#' @param task The GEE task object.
#' @param geeStatusList The GEE status list to be saved.
#' @param geeTaskPath The path to the GEE task folder where the files will be saved.
#'
#'
#' @details
#' The function saves the GEE status list to disk in two formats: RDS and CSV. It uses the \code{saveRDS}
#' function to save the status list as an RDS file, and \code{write.csv} to save it as a CSV file.
#' The files are named based on the task ID andtask UID to ensure uniqueness.
#'

sev_gee_save_status <- function(task, geeStatusList, geeTaskPath){

  saveRDS(geeStatusList, paste0(geeTaskPath,"/geeStatusList_TaskID_",
                                sev_pad_number(task$taskID),"-UID_",
                                substr(task$taskUID,1,8),".rds"))

  write.csv(geeStatusList, paste0(geeTaskPath,"/geeStatusList_TaskID_",
                                  sev_pad_number(task$taskID),"-UID_",
                                  substr(task$taskUID,1,8),".csv"), row.names = FALSE)

}

#' Read a Google Earth Engine (GEE) status list from disk.
#'
#' This function reads a GEE status list from disk in RDS format.
#'
#' @param task The GEE task object.
#' @param geeTaskPath The path to the GEE task folder where the status list is stored.
#' @return The GEE status list read from disk.
#'
#' @details
#' The function reads the GEE status list from disk using the \code{readRDS} function. It assumes
#' that the status list was previously saved in the specified \code{geeTaskPath} using the
#' \code{sev_gee_save_status} function.
#'
#'

sev_gee_read_status <- function(task, geeTaskPath){

  geeStatusList <- readRDS(paste0(geeTaskPath,"/geeStatusList_TaskID_",
                                  sev_pad_number(task$taskID),"-UID_",
                                  substr(task$taskUID,1,8),".rds"))
  return(geeStatusList)
}


