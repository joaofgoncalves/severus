
## ----------------------------------------------------------------------------------- ##
## COORDINATE SYSTEMS AND REGIONS ----
## ----------------------------------------------------------------------------------- ##


#' Choose a coordinate system for a region
#'
#' Picks a projection in metres that suits the location and width of a region,
#' anywhere in the world. Compact regions get their UTM zone. Regions that are too
#' wide for one zone, or near the poles, get an equal-area projection centred on
#' them.
#'
#' @param x An `sf` object, or a box as `c(xmin, ymin, xmax, ymax)` in degrees.
#' Use `xmin > xmax` for a box that crosses the 180 degree meridian.
#'
#' @return A list with `code` (EPSG code, or `NA` for an equal-area projection),
#' `label` (short name) and `wkt` (full definition).
#'
#' @details
#' UTM is used when the region is at most 6 degrees wide, lies within 4.5 degrees of
#' the centre of its zone, and is between 80 degrees south and 84 degrees north.
#' The special zones of Norway and Svalbard are not used.
#'
#' @examples
#' sev_crs_choose(c(147, -38, 150, -35))$label
#' sev_crs_choose(c(-125, 32, -102, 49))$label
#'
#' @export
#'

sev_crs_choose <- function(x){

  if(inherits(x, c("sf", "sfc"))){
    box <- sev_lonlat_box(x)
  }else{
    box <- sev_check_bbox(x)
  }

  # Width and centre are measured eastwards from xmin, so that boxes that cross
  # the 180 degree meridian work in the same way
  width <- sev_box_width(box)
  lon0  <- sev_wrap_lon(box[["xmin"]] + width / 2)
  lat0  <- (box[["ymin"]] + box[["ymax"]]) / 2

  zone    <- min(floor((lon0 + 180) / 6) + 1, 60)
  central <- zone * 6 - 183
  reach   <- abs(sev_wrap_lon(lon0 - central)) + width / 2

  if(width <= 6 && reach <= 4.5 && box[["ymin"]] >= -80 && box[["ymax"]] <= 84){

    code  <- as.character(ifelse(lat0 < 0, 32700, 32600) + zone)
    label <- code
    crs   <- sf::st_crs(as.integer(code))

  }else{

    code  <- NA_character_
    label <- "LAEA"
    crs   <- sf::st_crs(sprintf(
      "+proj=laea +lat_0=%s +lon_0=%s +datum=WGS84 +units=m +no_defs",
      round(lat0, 1), round(lon0, 1)))
  }

  return(list(code = code, label = label, wkt = crs$wkt))
}


## ----------------------------------------------------------------------------------- ##
## INTERNAL HELPERS ----
## ----------------------------------------------------------------------------------- ##


# CRS used for the products of a project: short code for file names and full name
sev_crs_resolve <- function(config = sev_config_get()){

  if(!is.null(config$crsResolved)) return(config$crsResolved)   # settings of a job

  if(identical(config$crs, "auto")){
    region <- config$region
    if(is.null(region)) region <- sev_files_region(config)
    if(is.null(region)){
      stop("Set region or crs in sev_config(), so the products have a coordinate system.",
           call. = FALSE)
    }
    chosen <- sev_crs_choose(region)
    code   <- chosen$label
    wkt    <- chosen$wkt
  }else{
    code <- config$crs
    wkt  <- sf::st_crs(as.integer(code))$wkt
  }

  if(grepl("^[0-9]+$", code)){
    name <- paste0(sf::st_crs(wkt)$Name, " (EPSG:", code, ")")
  }else{
    name <- sub(" \\+units.*$", "", paste("Equal-area projection:", sf::st_crs(wkt)$proj4string))
  }

  return(list(code = code, name = name, wkt = wkt))
}


# EPSG code as text: 32755, "32755" and "EPSG:32755" all give "32755"
sev_check_crs <- function(x){

  code <- sub("^EPSG:", "", toupper(as.character(x)))

  if(length(code) != 1 || is.na(code) || !grepl("^[0-9]+$", code)){
    stop("crs must be an EPSG code, for example 32755 or \"EPSG:32755\".", call. = FALSE)
  }
  if(is.na(suppressWarnings(sf::st_crs(as.integer(code))))){
    stop("Unknown EPSG code: ", code, call. = FALSE)
  }
  return(code)
}


sev_check_bbox <- function(x){

  if(inherits(x, "bbox")){
    x <- as.numeric(x)
  }
  if(!is.numeric(x) || length(x) != 4 || anyNA(x)){
    stop("The region must be c(xmin, ymin, xmax, ymax) in degrees.", call. = FALSE)
  }

  x <- stats::setNames(as.numeric(x), c("xmin", "ymin", "xmax", "ymax"))

  if(any(abs(x[c("xmin", "xmax")]) > 180) || any(abs(x[c("ymin", "ymax")]) > 90)){
    stop("The region must be in degrees: longitude -180 to 180, latitude -90 to 90.",
         call. = FALSE)
  }
  if(x[["ymin"]] >= x[["ymax"]] || x[["xmin"]] == x[["xmax"]]){
    stop("The region has no area: check the order xmin, ymin, xmax, ymax.", call. = FALSE)
  }
  return(x)
}


sev_wrap_lon <- function(x) ((x + 180) %% 360) - 180


sev_box_width <- function(box){
  width <- box[["xmax"]] - box[["xmin"]]
  if(width < 0) width <- width + 360
  return(width)
}


# Smallest box in degrees around the vertices of an sf object. Longitudes are on a
# circle, so the box starts after the widest empty gap between them.
sev_lonlat_box <- function(x){

  x <- sf::st_geometry(x)

  if(length(x) == 0 || all(sf::st_is_empty(x))){
    stop("There are no shapes to work with.", call. = FALSE)
  }
  if(is.na(sf::st_crs(x))){
    stop("The shapes have no coordinate system.", call. = FALSE)
  }

  xy  <- sf::st_coordinates(sf::st_transform(x, 4326))
  lon <- sort(unique(sev_wrap_lon(xy[, "X"])))
  lat <- range(xy[, "Y"])

  gaps <- c(diff(lon), lon[1] + 360 - lon[length(lon)])
  i    <- which.max(gaps)

  if(i == length(lon)){
    xmin <- lon[1]
    xmax <- lon[length(lon)]
  }else{
    xmin <- lon[i + 1]
    xmax <- lon[i]
  }

  return(c(xmin = xmin, ymin = lat[1], xmax = xmax, ymax = lat[2]))
}


# Region of the fires, when all datasets are files
sev_files_region <- function(config){

  isFile <- vapply(config$datasets, function(x) !is.null(x$file), logical(1))
  if(length(isFile) == 0 || !all(isFile)) return(NULL)

  boxes <- lapply(config$datasets, function(x) sf::st_geometry(sev_file_fires(x, config)))
  boxes <- do.call(c, unname(boxes))
  return(sev_lonlat_box(boxes[!sf::st_is_empty(boxes)]))
}
