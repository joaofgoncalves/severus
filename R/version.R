## ----------------------------------------------------------------------------------- ##
## VERSION OF THE PRODUCTS ----
## ----------------------------------------------------------------------------------- ##

# Rules of the SeverusPT manual: file names have the major version with two digits (v03), and
# the metadata has the full number, as major.minor.patch (v3.0.0).


# "v04" from 4, "4", "v4" or "v04". Other texts are returned as they are, to be refused later.
sev_version_text <- function(x){
  x <- trimws(as.character(x))
  if(length(x) == 1 && grepl("^[vV]?[0-9]{1,2}$", x)) sprintf("v%02d", as.integer(sub("^[vV]", "", x))) else x
}


# The first number: 4 from "v04" and from "v4.1.0"
sev_version_major <- function(x) as.integer(sub("^[vV]?([0-9]+).*$", "\\1", x))


# Both numbers in the right form, or an error
sev_version_numbers <- function(productVersion, productVersionFull = NULL){

  short <- sev_version_text(productVersion)
  sev_check_string(short, "productVersion")
  if(!grepl("^v[0-9]{2}$", short) || short == "v00"){
    stop("productVersion must be \"v\" and two digits, from \"v01\" to \"v99\". File names only have the major version: ",
         "write others, such as v3.1.0, in productVersionFull.", call. = FALSE)
  }

  full <- if(is.null(productVersionFull)) sprintf("v%d.0.0", sev_version_major(short)) else trimws(as.character(productVersionFull))
  sev_check_string(full, "productVersionFull")
  if(!grepl("^[vV]?[0-9]+[.][0-9]+[.][0-9]+$", full)){
    stop("productVersionFull must have three numbers, major.minor.patch, for example \"v3.1.0\".", call. = FALSE)
  }
  full <- paste0("v", sub("^[vV]", "", full))
  if(sev_version_major(full) != sev_version_major(short)){
    stop("productVersionFull (", full, ") does not start with the number of productVersion (", short, ").", call. = FALSE)
  }
  return(list(short = short, full = full))
}


# Versions of the jobs and of the product files of a project, with the number of files
sev_version_known <- function(config){

  file <- list.files(file.path(config$projectDir, "products"), "_[0-9]{8}_v[0-9]{2}(_J[0-9]+)?[.]tif$")
  file <- sub("^.*_[0-9]{8}_(v[0-9]{2})(_J[0-9]+)?[.]tif$", "\\1", file)
  jobs <- character()
  if(file.exists(sev_db_path(config))){
    jobs <- sev_db(config, function(con) sev_db_get(con, "SELECT config FROM jobs"))$config
    jobs <- grep("\"productVersion\":\"v[0-9]{2}\"", jobs, value = TRUE)
    jobs <- sub("^.*\"productVersion\":\"(v[0-9]{2})\".*$", "\\1", jobs)
  }
  all <- sort(unique(c(file, jobs)))
  return(stats::setNames(vapply(all, function(v) sum(file == v), 0L), all))
}


#' Check the version number of the products
#'
#' Every product has a version, `productVersion` in [sev_config()]. It is the last part of
#' the file name. `sev_config()` refuses numbers that do not follow the rules below, and
#' `sev_version_check()` compares the version with those that the project already has.
#' [sev_job_add()] does it too, and warns.
#'
#' @details
#' The rules are those of the SeverusPT products:
#'
#' | | Form | Where | Example |
#' |---|---|---|---|
#' | `productVersion` | `v` and two digits, the major version | File name and metadata | `v03` |
#' | `productVersionFull` | `v` and major.minor.patch | Only in the metadata | `v3.1.0` |
#'
#' Both start with the same number. Change the major version when the method or the burned
#' areas change so much that the products should not be mixed with the older ones. For smaller
#' corrections, change only the full number.
#'
#' A new version applies to new jobs, and these are calculated again, with quota. Jobs and
#' products that exist keep theirs.
#'
#' @param config Settings created with [sev_config()].
#'
#' @return A list: `version` and `full`, the two numbers; `known`, the number of product files
#' of each version in the project; `following`, the version after the last one; `ok`, `FALSE`
#' if the number is lower than the last one or skips some; and `message`, which explains it.
#'
#' @examples
#' config <- sev_config(productVersion = "v04", projectDir = tempfile("severus"))
#' sev_version_check(config)$message
#'
#' # The full number is v4.0.0 if it is not given
#' config$productVersionFull
#'
#' # Not valid: the two numbers are different
#' try(sev_config(productVersion = "v04", productVersionFull = "v3.1.0"))
#'
#' @export
#'

sev_version_check <- function(config = sev_config_get()){

  version <- config$productVersion
  known   <- sev_version_known(config)
  n       <- if(version %in% names(known)) known[[version]] else 0L
  last    <- if(length(known) > 0) max(sev_version_major(names(known))) else NA
  this    <- sev_version_major(version)
  label   <- function(v) sprintf("v%02d", v)
  files   <- if(n == 1) "1 file" else paste(n, "files")

  message <- if(is.na(last)) "The project has no other products yet." else
             if(this == last && n > 0) sprintf("The project has %s with this version.", files) else
             if(this == last) "It is the version of the jobs of this project." else
             if(this == last + 1) sprintf("A new version. The last one in this project is %s.", label(last)) else
             if(this > last) sprintf("The last version in this project is %s, so the next one should be %s, not %s.", label(last), label(last + 1), version) else
             if(n > 0) sprintf("The project already has a newer version, %s. Use %s only to complete the %s that it has.", label(last), version, files) else
               sprintf("The project already has a newer version, %s, and no files of %s.", label(last), version)

  return(list(version = version, full = config$productVersionFull, known = known,
              following = label(if(is.na(last)) this else min(last + 1, 99)), ok = is.na(last) || this %in% c(last, last + 1), message = message))
}
