#' severus: Burn Severity Mapping with Google Earth Engine
#'
#' Calculates burn severity rasters from satellite time series in Google Earth
#' Engine, for any set of dated burned area polygons. Each fire is compared with
#' the same period one or more years before it (the homologous year), using
#' multi-temporal median composites.
#'
#' Start with [sev_config()] to describe your project and [sev_setup()] to check
#' your computer and Google Earth Engine login. Or open the app, with [sev_app()].
#'
#' @section Guides:
#' Start:
#' * [Set up Earth Engine, rgee and Google Drive](https://joaogoncalves.cc/severus/articles/setup.html)
#' * [Get started](https://joaogoncalves.cc/severus/articles/severus.html): from a file with fires to a raster
#' * [Use the app](https://joaogoncalves.cc/severus/articles/app.html)
#'
#' Understand the results:
#' * [How severity is calculated](https://joaogoncalves.cc/severus/articles/methods.html), and its limits
#' * [Choose the satellite and the index](https://joaogoncalves.cc/severus/articles/satellites.html)
#' * [Files, names and metadata](https://joaogoncalves.cc/severus/articles/products.html)
#'
#' Go further:
#' * [Large catalogues and the quota](https://joaogoncalves.cc/severus/articles/catalogues.html)
#' * [Follow a fire over time](https://joaogoncalves.cc/severus/articles/follow.html)
#' * [Servers, scripts and other ways to log in](https://joaogoncalves.cc/severus/articles/servers.html)
#'
#' They are also in R, without internet, if you installed a released version of the package:
#' `browseVignettes("severus")` opens the list.
#'
#' @keywords internal
#' @importFrom magrittr %>%
#' @importFrom rgee ee ee_image_to_drive ee_image_to_gcs ee_utils_pyfunc
#'   ee_drive_to_local
#' @importFrom utils read.csv write.csv
"_PACKAGE"


# Python must be known before it is used for the first time, also by rgee::ee
.onLoad <- function(libname, pkgname) sev_use_python()
