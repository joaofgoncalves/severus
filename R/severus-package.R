#' severus: Burn Severity Mapping with Google Earth Engine
#'
#' Calculates burn severity rasters from satellite time series in Google Earth
#' Engine, for any set of dated burned area polygons. Each fire is compared with
#' the same period one or more years before it (the homologous year), using
#' multi-temporal median composites.
#'
#' Start with [sev_config()] to describe your project and [sev_setup()] to check
#' your computer and Google Earth Engine login.
#'
#' @keywords internal
#' @importFrom magrittr %>%
#' @importFrom rgee ee ee_image_to_drive ee_image_to_gcs ee_utils_pyfunc
#'   ee_drive_to_local
#' @importFrom utils read.csv write.csv
"_PACKAGE"


# Python must be known before it is used for the first time, also by rgee::ee
.onLoad <- function(libname, pkgname) sev_use_python()
