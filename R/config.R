
## ----------------------------------------------------------------------------------- ##
## PROJECT SETTINGS ----
## ----------------------------------------------------------------------------------- ##


#' Describe a burned area dataset
#'
#' Tells the package where a burned area dataset is and what its fields are called,
#' so any set of dated polygons can be used.
#'
#' @param name Name used to refer to the dataset, for example in a task table.
#' @param code Short code (letters only) used in product file names.
#' @param asset Google Earth Engine asset with the polygons.
#' @param file File with the polygons, instead of an asset: any format that GDAL reads. The
#' path can be relative to the project folder.
#' @param layer Layer of the file, if it has several.
#' @param dateQuality Field with the quality of the dates, or one value for all fires, such as
#' `"approximate"`. [sev_fires_check()] reports the dates that are not `"exact"`.
#' @param dateField Field with the ignition date.
#' @param yearField Field with the year of each fire, if there is one. Otherwise the
#' year is taken from the ignition date. If your fire year does not start in January,
#' this field must hold the fire year: see [sev_fire_year()]. Only for assets: with a file,
#' the year always comes from the ignition date.
#' @param areaField Field with the burned area in hectares, if there is one. Otherwise
#' the area is calculated from the polygons.
#' @param idField Field that identifies each fire, if there is one.
#' @param dateFormat How dates are written. `NULL`: text that starts with `YYYY-MM-DD`.
#' `"time"`: Earth Engine time numbers. Otherwise a pattern, for example
#' `"dd/MM/yyyy"`. See *Ignition dates* below.
#' @param excludeDates Dates to leave out, because the dataset uses them when the day is not
#' known. Write them as year-month-day, whatever the format of the dataset is, or as they are
#' in the field. `{year}` is replaced by the reference year. For example `"{year}-01-01"`. In
#' an asset, a date with a time, such as `"{year}-01-01 00:00:00"`, only leaves out the fires with
#' exactly that text, so fires with a real time on that day are kept.
#' @param url Web page of the dataset, written to the product metadata.
#'
#' @return A list of class `sev_dataset`.
#'
#' @section Ignition dates:
#' | Accepted | Example | `dateFormat` |
#' |---|---|---|
#' | Field of type date, or date and time (files) | | `NULL` |
#' | Text, year first | `2024-08-31`, `2024-08-31 14:30` | `NULL` |
#' | Text, year first, with slashes | `2024/08/31` | `"yyyy/MM/dd"` |
#' | Text, day first | `31/08/2024`, `31-08-2024`, `31.08.2024` | `"dd/MM/yyyy"`, `"dd-MM-yyyy"`, `"dd.MM.yyyy"` |
#' | Text, month first | `08/31/2024` | `"MM/dd/yyyy"` |
#' | Text or number, without separators | `20240831` | `"yyyyMMdd"` |
#' | Earth Engine time, in milliseconds (assets) | `1725062400000` | `"time"` |
#'
#' A time after the date is ignored. Years with two digits, names of months, and a year or a
#' month alone are not accepted.
#'
#' @examples
#' sev_dataset("MyFires", code = "MF", asset = "projects/my-project/assets/fires",
#'             dateField = "ignition")
#'
#' # Polygons in a file
#' sev_dataset("Survey", code = "SV", file = "survey.gpkg", dateField = "day",
#'             dateFormat = "dd/MM/yyyy")
#'
#' @export
#'

sev_dataset <- function(name, code, asset = NULL, dateField = "fire_date",
                        yearField = NULL, areaField = NULL, idField = NULL,
                        dateFormat = NULL, excludeDates = NULL, url = NULL,
                        file = NULL, layer = NULL, dateQuality = NULL){

  sev_check_string(name, "name")
  sev_check_string(code, "code")
  sev_check_string(dateField, "dateField")
  sev_check_string(asset, "asset", nullOk = TRUE)
  sev_check_string(yearField, "yearField", nullOk = TRUE)
  sev_check_string(areaField, "areaField", nullOk = TRUE)
  sev_check_string(idField, "idField", nullOk = TRUE)
  sev_check_string(dateFormat, "dateFormat", nullOk = TRUE)
  sev_check_string(url, "url", nullOk = TRUE)
  sev_check_string(file, "file", nullOk = TRUE)
  sev_check_string(layer, "layer", nullOk = TRUE)
  sev_check_string(dateQuality, "dateQuality", nullOk = TRUE)

  if(!is.null(asset) && !is.null(file)){
    stop("Give an asset or a file, not both.")
  }
  if(!is.null(yearField) && !is.null(file)){
    stop("yearField is only for assets. With a file, the year comes from the ignition date.", call. = FALSE)
  }
  if(!is.null(excludeDates) && !is.character(excludeDates)){
    stop("excludeDates must be text, for example \"{year}-01-01\".", call. = FALSE)
  }
  if(!is.null(file) && anyNA(sev_exclude_days(gsub("{year}", "2000", excludeDates, fixed = TRUE), dateFormat))){
    stop("excludeDates cannot be read as dates. Write them as year-month-day, for example \"{year}-01-01\".", call. = FALSE)
  }
  if(!grepl("^[A-Za-z]+$", code)){
    stop("code must have letters only, because it is joined to the year in file names.")
  }

  out <- list(
    name         = name,
    code         = code,
    asset        = asset,
    dateField    = dateField,
    yearField    = yearField,
    areaField    = areaField,
    idField      = idField,
    dateFormat   = dateFormat,
    excludeDates = excludeDates,
    url          = url,
    file         = file,
    layer        = layer,
    dateQuality  = dateQuality
  )

  class(out) <- "sev_dataset"
  return(out)
}


#' Project settings
#'
#' Creates the settings used by the package: Google Earth Engine project, region,
#' coordinate system, burned area datasets, file naming and project details. The
#' package has no built-in region, account or dataset.
#'
#' @param projectCode Short code at the start of every product file name.
#' @param productVersion Version of the products, at the end of every file name: `"v01"` to
#' `"v99"`. A number, such as `4`, is also accepted. See [sev_version_check()] for the rules.
#' @param productVersionFull Full version number for the metadata, as major.minor.patch, for
#' example `"v3.1.0"`. By default, the major version followed by zeros.
#' @param datasets One [sev_dataset()] or a list of them.
#' @param indices Your own spectral indices: one [sev_index()] or a list of them.
#' @param crs Coordinate system of the products: an EPSG code, or `"auto"` to
#' choose one from `region` with [sev_crs_choose()].
#' @param region Area to process, as `c(xmin, ymin, xmax, ymax)` in degrees.
#' Use `xmin > xmax` for a region that crosses the 180 degree meridian.
#' @param fireYearStart Month in which the fire year starts (1 to 12). Use 1 for
#' calendar years, or for example 7 where the fire season crosses the new year. It is
#' the default of [sev_fire_year()], and does not change the years already stored in
#' a dataset.
#' @param s2CloudMask Cloud mask for Sentinel-2: `"csplus"` (Cloud Score+) or `"qa60"`,
#' which misses most clouds from January 2022 to February 2024.
#' @param s2ClearScore Minimum Cloud Score+ of a clear pixel, from 0 to 1. See
#' [sev_mask_clouds_s2cs()].
#' @param maskDilated Also mask the pixels next to clouds in Landsat images?
#' @param maskSnow Also mask snow? Use it where there is snow in some of the time windows,
#' because snow before and after a fire can hide it. The masks of VIIRS and of the MODIS
#' vegetation products always remove snow.
#' @param anyIndicator Accept `RBR` and `RDT` with any spectral index? By default only with
#' the burn ratios, for which they were designed: see [sev_indicator_check()].
#' @param fireLoop How the fires of a batch are put together: `"iterate"`, one after
#' another, or `"map"`, side by side. Each fire is calculated in the same way, with its
#' own ignition date, and the results are the same. `"map"` accepts more fires in one batch
#' and can be faster, but smaller batches use much less quota than one large batch.
#' @param batches How the fires of a job are divided. Each batch is one export, and the files
#' are joined at the end. `"auto"` (recommended) uses `batchFires` and `batchWidth`; a number
#' makes that many batches; `1` makes one export with all the fires, which can use several
#' times more quota. The products are the same. The guide
#' [Large catalogues and the quota](https://joaogoncalves.cc/severus/articles/catalogues.html#batches) compares cost and time.
#' @param batchFires With `batches = "auto"`, most fires in a batch.
#' @param batchWidth With `batches = "auto"`, largest width and height of a batch, in metres.
#' @param extraLayers Other rasters to save: `"DATE"` (ignition date, in days since
#' 1970-01-01), `"NPRE"` and `"NPOST"` (clear observations before and after the fire).
#' @param projectDir Folder for downloads, job records and logs.
#' @param geeProject Google Cloud project used by Earth Engine.
#' @param geeUser Name of the login saved on this computer (the `user` of `rgee`), not the
#' e-mail. Only needed if you use more than one Google account.
#' @param storage Where exports go before they are downloaded: `"drive"` (Google Drive) or
#' `"gcs"` (Google Cloud Storage).
#' @param driveFolder Folder that receives the exports.
#' @param bucket Google Cloud Storage bucket, when `storage = "gcs"`.
#' @param eecuQuota Monthly Earth Engine quota, in EECU-hours. Used for warnings, and to stop
#' sending work: see [sev_job_run()].
#' @param projectName,projectWebsite,contactEntity,contactAddress,contactEmail
#' Name and website of the project, and who to contact about the products: a person or
#' institution, its postal address and email. They are optional, and are written in the
#' metadata next to each product, which others can read. See [sev_meta_update()] for
#' products that exist.
#'
#' @return A list of class `sev_config`.
#'
#' @seealso [sev_config_set()] to make the settings active, and
#' [sev_config_write()] to save them.
#'
#' @examples
#' # South-east Australia, with fire years from July to June
#' sev_config(
#'   datasets = sev_dataset("MyFires", code = "MF",
#'                          asset = "projects/my-project/assets/fires"),
#'   region = c(147, -38, 150, -35),
#'   fireYearStart = 7
#' )
#'
#' @export
#'

sev_config <- function(projectCode        = "SEV",
                       productVersion     = "v01",
                       productVersionFull = NULL,
                       datasets           = list(),
                       indices            = list(),
                       crs                = "auto",
                       region             = NULL,
                       fireYearStart      = 1,
                       s2CloudMask        = "csplus",
                       s2ClearScore       = 0.60,
                       maskDilated        = TRUE,
                       maskSnow           = FALSE,
                       anyIndicator       = FALSE,
                       fireLoop           = "iterate",
                       batches            = "auto",
                       batchFires         = 50,
                       batchWidth         = 150000,
                       extraLayers        = NULL,
                       projectDir         = ".",
                       geeProject         = NULL,
                       geeUser            = NULL,
                       storage            = "drive",
                       driveFolder        = "severus",
                       bucket             = NULL,
                       eecuQuota          = NULL,
                       projectName        = NULL,
                       projectWebsite     = NULL,
                       contactEntity      = NULL,
                       contactAddress     = NULL,
                       contactEmail       = NULL){

  # File name fields are separated by "_", so it cannot be part of them
  sev_check_string(projectCode, "projectCode")
  if(!grepl("^[A-Za-z0-9.-]+$", projectCode)){
    stop("projectCode can only have letters, numbers, '.' and '-'.")
  }
  version            <- sev_version_numbers(productVersion, productVersionFull)
  productVersion     <- version$short
  productVersionFull <- version$full

  sev_check_string(projectDir, "projectDir")
  sev_check_string(driveFolder, "driveFolder")

  for(nm in c("geeProject", "geeUser", "projectName", "projectWebsite",
              "contactEntity", "contactAddress", "contactEmail")){
    sev_check_string(get(nm), nm, nullOk = TRUE)
  }

  # Accept a single dataset or a list of them
  if(inherits(datasets, "sev_dataset")){
    datasets <- list(datasets)
  }
  if(!is.list(datasets) || !all(vapply(datasets, inherits, logical(1), "sev_dataset"))){
    stop("datasets must be created with sev_dataset().")
  }
  sev_check_datasets(datasets)
  names(datasets) <- vapply(datasets, function(x) x$name, character(1))

  # Accept a single index or a list of them
  if(inherits(indices, "sev_index")){
    indices <- list(indices)
  }
  if(!is.list(indices) || !all(vapply(indices, inherits, logical(1), "sev_index"))){
    stop("indices must be created with sev_index().")
  }
  names(indices) <- vapply(indices, function(x) x$code, character(1))
  if(anyDuplicated(names(indices))){
    stop("Each index needs its own code.")
  }

  if(!identical(crs, "auto")){
    crs <- sev_check_crs(crs)
  }

  if(!is.null(region)){
    region <- sev_check_bbox(region)
  }

  if(!is.numeric(fireYearStart) || length(fireYearStart) != 1 ||
     !(fireYearStart %in% 1:12)){
    stop("fireYearStart must be a month number from 1 to 12.")
  }

  if(!(s2CloudMask %in% c("csplus", "qa60"))){
    stop("s2CloudMask must be \"csplus\" or \"qa60\".")
  }
  batches <- sev_check_batches(batches) %||% "auto"
  if(!is.numeric(batchFires) || !isTRUE(batchFires >= 1) || !is.numeric(batchWidth) || !isTRUE(batchWidth > 0)){
    stop("batchFires and batchWidth must be positive.")
  }
  if(!all(extraLayers %in% c("DATE", "NPRE", "NPOST"))){
    stop("extraLayers can have \"DATE\", \"NPRE\" and \"NPOST\".")
  }
  if(!(storage %in% c("drive", "gcs"))){
    stop("storage must be \"drive\" or \"gcs\".")
  }
  if(storage == "gcs"){
    sev_check_string(bucket, "bucket")
  }
  if(!(fireLoop %in% c("iterate", "map"))){
    stop("fireLoop must be \"iterate\" or \"map\".")
  }
  if(!is.numeric(s2ClearScore) || length(s2ClearScore) != 1 || is.na(s2ClearScore) ||
     s2ClearScore <= 0 || s2ClearScore >= 1){
    stop("s2ClearScore must be between 0 and 1.")
  }
  if(!isTRUE(maskDilated) && !isFALSE(maskDilated) || !isTRUE(maskSnow) && !isFALSE(maskSnow)){
    stop("maskDilated and maskSnow must be TRUE or FALSE.")
  }
  if(!isTRUE(anyIndicator) && !isFALSE(anyIndicator)) stop("anyIndicator must be TRUE or FALSE.")

  if(!is.null(eecuQuota) &&
     (!is.numeric(eecuQuota) || length(eecuQuota) != 1 || is.na(eecuQuota) ||
      eecuQuota <= 0)){
    stop("eecuQuota must be a positive number of EECU-hours.")
  }

  out <- list(
    projectCode        = projectCode,
    productVersion     = productVersion,
    productVersionFull = productVersionFull,
    datasets           = datasets,
    indices            = indices,
    crs                = crs,
    region             = region,
    fireYearStart      = as.integer(fireYearStart),
    s2CloudMask        = s2CloudMask,
    s2ClearScore       = s2ClearScore,
    maskDilated        = maskDilated,
    maskSnow           = maskSnow,
    anyIndicator       = anyIndicator,
    fireLoop           = fireLoop,
    batches            = batches,
    batchFires         = batchFires,
    batchWidth         = batchWidth,
    extraLayers        = extraLayers,
    projectDir         = projectDir,
    geeProject         = geeProject,
    geeUser            = geeUser,
    storage            = storage,
    driveFolder        = driveFolder,
    bucket             = bucket,
    eecuQuota          = eecuQuota,
    projectName        = projectName,
    projectWebsite     = projectWebsite,
    contactEntity      = contactEntity,
    contactAddress     = contactAddress,
    contactEmail       = contactEmail
  )

  class(out) <- "sev_config"
  return(out)
}


#' Get or set the active settings
#'
#' Functions use the active settings unless you pass others through their `config`
#' argument. The active settings last for the R session.
#'
#' @param config Settings created with [sev_config()].
#'
#' @return `sev_config_get()` returns the active settings, or the default ones if
#' none were set. `sev_config_set()` returns the previous settings, invisibly.
#'
#' @examples
#' old <- sev_config_set(sev_config(projectCode = "ABC"))
#' sev_config_get()$projectCode
#' sev_config_set(old)
#'
#' @export
#'

sev_config_get <- function(){
  config <- getOption("severus.config")
  if(is.null(config)){
    config <- sev_config()
  }
  return(config)
}


#' @rdname sev_config_get
#' @export

sev_config_set <- function(config){
  if(!is.null(config) && !inherits(config, "sev_config")){
    stop("config must be created with sev_config().")
  }
  old <- getOption("severus.config")
  options(severus.config = config)
  return(invisible(old))
}


#' Save settings to a file, or read them back
#'
#' The file is plain text (YAML), so it can be read and edited by hand. It may hold
#' account and project names: keep it out of public repositories.
#'
#' @param config Settings created with [sev_config()].
#' @param path Path of the settings file.
#' @param overwrite Replace the file if it exists?
#'
#' @return `sev_config_read()` returns the settings. `sev_config_write()` returns
#' the path, invisibly.
#'
#' @examples
#' path <- tempfile(fileext = ".yml")
#' sev_config_write(sev_config(projectCode = "ABC"), path)
#' sev_config_read(path)
#'
#' @export
#'

sev_config_read <- function(path){

  vals <- sev_config_values(path)
  tryCatch(do.call(sev_config, vals), error = function(e){
    how <- if(length(sev_same_code(vals$datasets)) > 0) "Open its folder in sev_app(), which corrects it, or change" else "Correct"
    stop("The settings in ", path, " cannot be used. ", conditionMessage(e), " ", how, " the file in a text editor.", call. = FALSE)
  })
}


# Values of a settings file, before they are checked together
sev_config_values <- function(path){

  if(!file.exists(path)){
    stop("Settings file not found: ", path)
  }

  vals <- yaml::read_yaml(path)

  unknown <- setdiff(names(vals), names(formals(sev_config)))
  if(length(unknown) > 0){
    stop("Unknown settings in ", path, ": ", paste(unknown, collapse = ", "))
  }

  vals$datasets <- lapply(unname(vals$datasets), function(x) do.call(sev_dataset, x))
  vals$indices  <- lapply(unname(vals$indices), function(x) do.call(sev_index, x))
  return(vals)
}


#' @rdname sev_config_read
#' @export

sev_config_write <- function(config, path, overwrite = FALSE){

  if(!inherits(config, "sev_config")){
    stop("config must be created with sev_config().")
  }
  if(file.exists(path) && !overwrite){
    stop("The file already exists: ", path, ". Use overwrite = TRUE to replace it.")
  }
  # A list can be changed without sev_config(). A file that cannot be read back is never saved.
  sev_check_datasets(config$datasets)

  vals <- unclass(config)
  vals$datasets <- lapply(unname(vals$datasets), function(x) sev_drop_null(unclass(x)))
  vals$indices  <- if(length(vals$indices) > 0) lapply(unname(vals$indices), unclass)

  yaml::write_yaml(sev_drop_null(vals), path)
  return(invisible(path))
}


#' @export

print.sev_config <- function(x, ...){

  show <- function(v) if(is.null(v)) "not set" else paste(v, collapse = ", ")

  cat("<severus settings>\n")
  cat("  Product names  :", x$projectCode, "...", x$productVersion, "\n")
  cat("  Datasets       :", if(length(x$datasets)) show(names(x$datasets)) else "not set", "\n")
  cat("  CRS            :", show(x$crs), "\n")
  cat("  Region         :", show(x$region), "\n")
  cat("  Fire year from :", month.name[x$fireYearStart], "\n")
  cat("  Project folder :", x$projectDir, "\n")
  cat("  Project name   :", show(x$projectName), "\n")
  cat("  Contact        :", show(c(x$contactEntity, x$contactAddress, x$contactEmail)), "\n")
  cat("  GEE project    :", show(x$geeProject), "\n")
  cat("  EECU quota     :", show(x$eecuQuota), "\n")
  return(invisible(x))
}


## ----------------------------------------------------------------------------------- ##
## INTERNAL HELPERS ----
## ----------------------------------------------------------------------------------- ##


# Names of the datasets that share a code, for each repeated code
sev_same_code <- function(datasets, field = "code"){
  datasets <- unname(datasets)
  value    <- vapply(datasets, function(x) x[[field]], "")
  name     <- vapply(datasets, function(x) x$name, "")
  same     <- split(name, factor(value, unique(value)))
  same[lengths(same) > 1]
}


# The name finds a dataset, and the code is part of the file names
sev_check_datasets <- function(datasets){
  same <- sev_same_code(datasets, "name")
  if(length(same) > 0){
    stop("Each dataset needs its own name. More than one is called ", paste(names(same), collapse = ", "), ".", call. = FALSE)
  }
  same <- sev_same_code(datasets)
  if(length(same) > 0){
    stop("Each dataset needs its own code, because it is part of the file names. ",
         paste(sprintf("%s have the code %s.", vapply(same, paste, "", collapse = " and "), names(same)), collapse = " "), call. = FALSE)
  }
}


# Find one of the datasets in the settings by name
sev_dataset_get <- function(name, config = sev_config_get()){

  ds <- config$datasets[[name]]

  if(is.null(ds)){
    stop("Burned area dataset '", name, "' is not in the settings. ",
         "Add it with sev_config(datasets = sev_dataset(...)).", call. = FALSE)
  }
  return(ds)
}


sev_check_string <- function(x, what, nullOk = FALSE){
  if(is.null(x) && nullOk){
    return(invisible(TRUE))
  }
  if(!is.character(x) || length(x) != 1 || is.na(x) || !nzchar(x)){
    stop(what, " must be a single text value.", call. = FALSE)
  }
  return(invisible(TRUE))
}


sev_drop_null <- function(x) x[!vapply(x, is.null, logical(1))]


`%||%` <- function(a, b) if(is.null(a) || length(a) == 0) b else a
