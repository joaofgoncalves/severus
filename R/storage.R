
## ----------------------------------------------------------------------------------- ##
## FILES IN GOOGLE DRIVE OR GOOGLE CLOUD STORAGE ----
## ----------------------------------------------------------------------------------- ##


# Is this file part of an export? Large images are split: name-0000000000-0000032768.tif
sev_is_part <- function(files, name){
  grepl(paste0("^", name, "(-[0-9]+-[0-9]+)?\\.tif$"), basename(files))
}


# Files of an export: data frame with name, id, size and time
sev_store_list <- function(name, config = sev_config_get()){

  if(config$storage == "gcs"){

    out <- sev_google_api(
      paste0("https://storage.googleapis.com/storage/v1/b/", config$bucket, "/o"), config,
      prefix = sev_gcs_prefix(name, config), maxResults = 1000,
      fields = "items(name,size,timeCreated)")

    out <- data.frame(name = vapply(out$items, function(x) x$name, ""),
                      id   = vapply(out$items, function(x) x$name, ""),
                      size = vapply(out$items, function(x) as.numeric(x$size), 0),
                      time = vapply(out$items, function(x) x$timeCreated, ""))
  }else{

    sev_need("googledrive", "to download files from Google Drive")
    if(!googledrive::drive_has_token()){
      stop("Google Drive is not connected. Run sev_connect().", call. = FALSE)
    }
    files <- googledrive::with_drive_quiet(
      googledrive::drive_find(q = c(sprintf("name contains '%s'", name), "trashed = false")))
    res   <- files$drive_resource

    out <- data.frame(name = files$name, id = as.character(files$id),
                      size = vapply(res, function(x) as.numeric(x$size), 0),
                      time = vapply(res, function(x) x$createdTime, ""))
  }

  out <- out[sev_is_part(out$name, name), , drop = FALSE]

  # The same file can exist twice in Google Drive: keep the last one
  out <- out[order(out$time, decreasing = TRUE), , drop = FALSE]
  out <- out[!duplicated(out$name), , drop = FALSE]
  return(out[order(out$name), , drop = FALSE])
}


# Download one file. It gets its final name only when it is complete.
sev_store_get <- function(file, path, config = sev_config_get()){

  part <- paste0(path, ".part")
  on.exit(unlink(part), add = TRUE)

  if(config$storage == "gcs"){
    sev_google_api(paste0("https://storage.googleapis.com/storage/v1/b/", config$bucket, "/o/",
                          utils::URLencode(file$id, reserved = TRUE)), config, alt = "media", path = part)
  }else{
    googledrive::with_drive_quiet(
      googledrive::drive_download(googledrive::as_id(file$id), path = part, overwrite = TRUE))
  }

  if(!isTRUE(file.size(part) == file$size)){
    stop("The download of ", file$name, " is not complete.", call. = FALSE)
  }
  if(!file.rename(part, path)){
    stop("Could not save ", path, ".", call. = FALSE)
  }
  return(path)
}


# Move the files of an export to the Drive bin, or delete them from the bucket
sev_store_remove <- function(name, config = sev_config_get()){

  files <- sev_store_list(name, config)

  for(id in files$id){
    if(config$storage == "gcs"){
      sev_google_api(paste0("https://storage.googleapis.com/storage/v1/b/", config$bucket, "/o/",
                            utils::URLencode(id, reserved = TRUE)), config, method = "DELETE")
    }else{
      googledrive::with_drive_quiet(googledrive::drive_trash(googledrive::as_id(id)))
    }
  }
  return(invisible(nrow(files)))
}


sev_gcs_prefix <- function(name, config){
  if(nchar(config$driveFolder) > 0) paste0(config$driveFolder, "/", name) else name
}


## ----------------------------------------------------------------------------------- ##
## REQUESTS TO GOOGLE ----
## ----------------------------------------------------------------------------------- ##


sev_need <- function(package, why){
  if(!requireNamespace(package, quietly = TRUE)){
    stop("Package ", package, " is needed ", why, ". Run install.packages(\"", package, "\").",
         call. = FALSE)
  }
}


# Access token of the Earth Engine session. It is kept only in memory.
sev_google_token <- function(){
  ee_py <- reticulate::import("ee", convert = FALSE)
  # The session can have another login than the saved one, such as a service account
  cred  <- tryCatch(ee_py$data[["_get_state"]]()$credentials, error = function(e) NULL)
  if(is.null(cred) || inherits(cred, "python.builtin.NoneType")) cred <- ee_py$data$get_persistent_credentials()
  if(!isTRUE(reticulate::py_to_r(cred$valid))){
    transport <- reticulate::import("google.auth.transport.requests", convert = FALSE)
    cred$refresh(transport$Request())
  }
  return(reticulate::py_to_r(cred$token))
}


sev_google_api <- function(url, config, ..., method = "GET", path = NULL){

  sev_need("httr2", "to connect to Google Cloud")

  req <- httr2::request(url)
  req <- httr2::req_method(req, method)
  req <- httr2::req_auth_bearer_token(req, sev_google_token())
  req <- httr2::req_headers(req, `x-goog-user-project` = config$geeProject)
  req <- httr2::req_url_query(req, ...)
  req <- httr2::req_timeout(req, if(is.null(path)) 90 else 3600)
  req <- httr2::req_retry(req, max_tries = 4)

  resp <- httr2::req_perform(req, path = path)
  if(!is.null(path) || method == "DELETE") return(invisible(TRUE))
  return(httr2::resp_body_json(resp, simplifyVector = FALSE))
}
