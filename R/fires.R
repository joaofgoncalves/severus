
## ----------------------------------------------------------------------------------- ##
## READ AND CHECK FIRES ----
## ----------------------------------------------------------------------------------- ##


#' Read burned area polygons
#'
#' Reads polygons from a file or an `sf` object and gives them the standard fields of the
#' package, whatever their names and date format are. Every fire needs an ignition date,
#' at least an approximate one.
#'
#' To use a file in jobs there is no need to call this function: give the path to
#' [sev_dataset()]. It is useful to look at the fires first, with [sev_fires_check()].
#'
#' @param x Path of a file that GDAL can read (GeoPackage, shapefile, GeoJSON, ...), or an
#' `sf` object.
#' @param dateField Field with the ignition date.
#' @param idField Field that identifies each fire. If `NULL`, fires are numbered.
#' @param areaField Field with the burned area in hectares. If `NULL`, it is calculated on
#' the ellipsoid, which is valid anywhere.
#' @param dateFormat How dates are written. `NULL`: dates, or text that starts with
#' `YYYY-MM-DD`. Otherwise a pattern such as `"dd/MM/yyyy"`. All the formats are in
#' [sev_dataset()].
#' @param dateQuality Field with the quality of each date, or one value for all fires, for
#' example `"approximate"`. If `NULL`, `"exact"`.
#' @param layer Layer to read, in files with several.
#' @param keep Names of other fields to keep.
#' @param fireYearStart First month of the fire year. See [sev_fire_year()].
#'
#' @return An `sf` object in WGS 84 with the fields `fire_id`, `fire_date`, `fire_year`,
#' `area_ha`, `date_quality` and `shape_quality` (`"valid"`, or what was changed).
#'
#' @details
#' Shapes that are not valid are repaired. Lines and points are removed. Shapes that
#' cross the 180 degree meridian are split there. [sev_fires_check()] says which ones. Fires without date are kept with an
#' empty date, so [sev_fires_check()] can report them, but they are never processed.
#'
#' @examples
#' box <- function(x, y) sf::st_polygon(list(cbind(x + c(0, .1, .1, 0, 0), y + c(0, 0, .1, .1, 0))))
#' shapes <- sf::st_sf(day = c("15/01/2020", "03/11/2020"),
#'                     geometry = sf::st_sfc(box(148, -36), box(149, -36), crs = 4326))
#' sev_fires_read(shapes, dateField = "day", dateFormat = "dd/MM/yyyy", fireYearStart = 7)
#'
#' @export
#'

sev_fires_read <- function(x, dateField = "fire_date", idField = NULL, areaField = NULL,
                           dateFormat = NULL, dateQuality = NULL, layer = NULL, keep = NULL,
                           fireYearStart = sev_config_get()$fireYearStart){

  if(is.character(x)){
    if(!file.exists(x)){
      stop("File not found: ", x, call. = FALSE)
    }
    x <- sev_read_shapes(x, layer)
  }
  if(!inherits(x, "sf")){
    stop("Fires must be a file or an sf object with one row per fire.", call. = FALSE)
  }

  # Field names are the same with small and capital letters: some formats change them
  find_field <- function(field){
    if(is.null(field)) return(NULL)
    found <- names(x)[tolower(names(x)) == tolower(field)]
    if(field %in% names(x)) return(field)
    if(length(found) == 1) return(found)
    stop("There is no field '", field, "'. The fields are: ",
         paste(setdiff(names(x), attr(x, "sf_column")), collapse = ", "), ".", call. = FALSE)
  }

  dateField <- find_field(dateField)
  idField   <- find_field(idField)
  areaField <- find_field(areaField)
  keep      <- unlist(lapply(keep, find_field))

  if(is.na(sf::st_crs(x))){
    stop("The shapes have no coordinate system.", call. = FALSE)
  }

  # Quality of the dates: a field, or one value for all
  quality <- rep("exact", nrow(x))
  if(!is.null(dateQuality)){
    quality <- if(dateQuality %in% names(x)) as.character(x[[dateQuality]]) else rep(dateQuality, nrow(x))
  }

  id   <- if(is.null(idField)) as.character(seq_len(nrow(x))) else as.character(x[[idField]])
  id[is.na(id) | id == ""] <- "unknown"
  date <- sev_parse_date(x[[dateField]], dateFormat)
  quality[is.na(date)] <- NA

  if(nrow(x) > 0 && all(is.na(date))){
    stop("No date could be read in field '", dateField, "'. The first value is \"", as.character(x[[dateField]][1]),
         "\". Set dateFormat, for example \"dd/MM/yyyy\".", call. = FALSE)
  }

  shapes <- sev_clean_shapes(sf::st_geometry(x), report = TRUE)
  out <- sf::st_sf(fire_id       = make.unique(id, sep = "_"),
                   fire_date     = date,
                   fire_year     = sev_fire_year(date, fireYearStart),
                   date_quality  = quality,
                   shape_quality = shapes$quality,
                   sf::st_drop_geometry(x)[keep],
                   geometry      = shapes$geometry)

  out$area_ha <- if(is.null(areaField)){
    sev_area_ha(out)
  }else{
    suppressWarnings(as.numeric(x[[areaField]]))
  }

  return(out[c("fire_id", "fire_date", "fire_year", "area_ha", "date_quality", "shape_quality", keep)])
}


#' Get fires from a dataset
#'
#' Brings the polygons of one fire year to R, from any dataset in the settings: an Earth
#' Engine asset or a file. Use it to look at the fires, to check them or to follow some of
#' them with [sev_monitor_fire()].
#'
#' @param dataset Name of the dataset.
#' @param referenceYear Fire year.
#' @param fireID Get only these fires.
#' @param minFireSize Get only fires of at least this size, in hectares.
#' @param maxFires Stop if there are more fires than this, because it can take long.
#' @param config Settings created with [sev_config()].
#'
#' @return Same as [sev_fires_read()], sorted by date. `region` in the settings is used.
#' Broken polygons of an asset, which cover the whole world, are left out with a warning.
#'
#' @examples
#' \dontrun{
#' config <- sev_config(datasets = sev_dataset_public("MTBS"), region = c(-120, 37, -119, 38))
#' fires  <- sev_fires_get("MTBS", 2020, config = config)
#' }
#'
#' @export
#'

sev_fires_get <- function(dataset, referenceYear, fireID = NULL, minFireSize = 0, maxFires = 5000,
                          config = sev_config_get()){

  # Satellite and index do not matter here: a task is how datasets are read
  task <- sev_task_get(sev_task_generate(
    satCode = "MOD", modisProduct = "MOD09A1", baseIndex = "NBR", severityIndicator = "DELTA",
    burntAreaDataset = dataset, referenceYear = referenceYear, postFireRef = 3, minFireSize = minFireSize,
    config = sev_with(config, crs = if(identical(config$crs, "auto")) 4326 else config$crs)), taskID = 1)

  broken <- FALSE
  if(sev_from_file(task, config)){
    out <- sev_task_fires_file(task, config)
    if(!is.null(fireID)) out <- out[out$fire_id %in% as.character(fireID), ]
  }else{

    sev_ensure_connected(config, drive = FALSE)
    quality <- sev_dataset_get(dataset, config)$dateQuality
    fires   <- sev_task_fires(task, config, dateQuality = quality)
    if(!is.null(fireID)){
      # Identifiers can be numbers or text
      ids    <- as.list(as.character(fireID))
      number <- suppressWarnings(as.numeric(fireID))
      if(!anyNA(number)) ids <- c(ids, as.list(number))
      fires  <- fires$filter(ee$Filter$inList("fire_id", ids))
    }
    n <- fires$size()$getInfo()
    if(n > maxFires){
      stop(n, " fires found. Use a smaller region, minFireSize, or a larger maxFires.", call. = FALSE)
    }
    if(n == 0) return(sev_no_fires())

    # In parts, because Earth Engine limits the size of each reply
    json  <- reticulate::import("json")
    parts <- lapply(seq(0, n - 1, by = 200), function(from){
      part <- ee$FeatureCollection(fires$toList(200L, as.integer(from)))
      part <- sf::st_read(json$dumps(part$getInfo()), quiet = TRUE)
      if(!("date_quality" %in% names(part))) part$date_quality <- NA_character_   # not written if all are empty
      part[c("fire_id", "fire_date", "area_ha", "date_quality")]
    })
    out <- sev_fires_read(do.call(rbind, parts), idField = "fire_id", areaField = "area_ha",
                          dateQuality = if(!is.null(quality)) "date_quality", fireYearStart = config$fireYearStart)
    broken <- sev_fires_broken(out)
    if(any(broken)){
      cli::cli_alert_warning("{sum(broken)} fire{?s} with a broken polygon left out: {utils::head(out$fire_id[broken], 10)}")
      out <- out[!broken, ]
    }
  }
  out <- out[order(out$fire_date), ]
  if(any(broken)) attr(out, "broken") <- sum(broken)
  return(out)
}


# Polygons without limits, which Earth Engine sends as the whole world. Jobs also leave
# them out: see sev_fires_usable()
sev_fires_broken <- function(fires){
  width <- vapply(sf::st_geometry(fires), function(g){ b <- sf::st_bbox(g); as.numeric(b[["xmax"]] - b[["xmin"]]) }, 0)
  is.infinite(fires$area_ha) | (sf::st_is_longlat(fires) & !is.na(width) & width > 359)
}


sev_no_fires <- function(){
  sf::st_sf(fire_id = character(), fire_date = as.Date(character()), fire_year = integer(), area_ha = numeric(),
            date_quality = character(), shape_quality = character(), geometry = sf::st_sfc(crs = 4326))
}


sev_with <- function(config, ...){
  new <- list(...)
  config[names(new)] <- new
  return(config)
}


# Text, dates or numbers as Date. Dates that cannot be read are NA.
sev_parse_date <- function(x, dateFormat = NULL){

  if(inherits(x, "Date"))   return(x)
  # The day as it is written: as.Date() would move it to UTC
  if(inherits(x, "POSIXt")) return(as.Date(format(x, "%Y-%m-%d")))

  if(identical(dateFormat, "time")){
    return(as.Date(floor(as.numeric(x) / 86400000), origin = "1970-01-01"))
  }

  if(is.null(dateFormat)){
    # GDAL can write dates with slashes. The year needs 4 digits: R would read
    # 26/12/2019 as the year 26
    text <- gsub("/", "-", substr(trimws(as.character(x)), 1, 10), fixed = TRUE)
    text[!grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", text)] <- NA
    return(as.Date(text, format = "%Y-%m-%d"))
  }

  # Same patterns as Earth Engine: dd/MM/yyyy
  pattern <- dateFormat
  codes   <- c(yyyy = "%Y", YYYY = "%Y", MM = "%m", dd = "%d", HH = "%H", mm = "%M", ss = "%S")
  for(nm in names(codes)) pattern <- gsub(nm, codes[[nm]], pattern, fixed = TRUE)
  out <- as.Date(strptime(trimws(as.character(x)), format = pattern, tz = "UTC"))
  out[which(out < as.Date("1000-01-01"))] <- NA   # year with 2 digits
  return(out)
}


# The same in Earth Engine, for a field of an asset. Text after the date, such as the time, is
# removed: Earth Engine would not read the date.
sev_gee_date <- function(date, dateFormat = NULL, out = "YYYY-MM-dd"){

  if(identical(dateFormat, "time")) return(ee$Date(date)$format(out))

  text <- ee$String(date)$trim()
  if(is.null(dateFormat)) return(text$slice(0, nchar(out)))
  if(!grepl("MMM|[^yYMdHms [:punct:]]", dateFormat)) text <- text$slice(0, nchar(dateFormat))
  return(ee$Date$parse(dateFormat, text)$format(out))
}


# Which format do these dates have? The share of values that look like dates, and the
# format if it is certain: 26/12/2019 can only start with the day, 03/04/2019 can be both.
sev_guess_dates <- function(x){

  if(inherits(x, c("Date", "POSIXt"))) return(list(share = mean(!is.na(x)), format = ""))

  # Times of Earth Engine: milliseconds since 1970
  if(is.numeric(x)){
    time <- abs(x[!is.na(x)]) > 1e11 & abs(x[!is.na(x)]) < 5e12
    if(length(time) > 0 && mean(time) >= 0.5) return(list(share = mean(time), format = "time"))
  }

  text <- trimws(as.character(x))
  text <- text[!is.na(text) & text != ""]
  if(length(text) == 0) return(list(share = 0, format = ""))

  iso  <- grepl("^[0-9]{4}[-/][0-9]{2}[-/][0-9]{2}", text)
  if(mean(iso) >= 0.5) return(list(share = mean(iso), format = if(all(grepl("/", text[iso], fixed = TRUE))) "yyyy/MM/dd" else ""))

  joined <- grepl("^(19|20)[0-9]{2}(0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])$", text)
  if(mean(joined) >= 0.5) return(list(share = mean(joined), format = "yyyyMMdd"))

  part <- regmatches(text, regexec("^([0-9]{2})([-/.])([0-9]{2})[-/.]([0-9]{4})", text))
  part <- part[lengths(part) > 0]
  if(length(part) == 0) return(list(share = 0, format = ""))

  first  <- max(as.integer(vapply(part, `[`, "", 2)))
  second <- max(as.integer(vapply(part, `[`, "", 4)))
  sep    <- part[[1]][3]
  format <- if(first > 12 && second <= 12) paste("dd", "MM", "yyyy", sep = sep) else
            if(second > 12 && first <= 12) paste("MM", "dd", "yyyy", sep = sep) else ""
  return(list(share = length(part) / length(text), format = format))
}


# Read a file with polygons. Dates with time are read in UTC, so they keep the day that is
# written, whatever the time zone of the computer.
sev_read_shapes <- function(path, layer = NULL){

  zone <- Sys.getenv("TZ", NA)
  on.exit(if(is.na(zone)) Sys.unsetenv("TZ") else Sys.setenv(TZ = zone), add = TRUE)
  Sys.setenv(TZ = "UTC")

  x <- if(is.null(layer)) sf::st_read(path, quiet = TRUE) else sf::st_read(path, layer = layer, quiet = TRUE)
  for(nm in names(x)){
    if(inherits(x[[nm]], "POSIXct")) attr(x[[nm]], "tzone") <- "UTC"
  }
  return(x)
}


# Valid polygons in WGS 84, without height, split at the 180 degree meridian. With `report`,
# also what was changed in each one.
sev_clean_shapes <- function(geom, report = FALSE){

  geom  <- sf::st_transform(sf::st_zm(geom), 4326)
  fixed <- rep(FALSE, length(geom))

  # Repaired first in the plane and then on the sphere: each finds problems that the
  # other does not repair
  old <- sf::sf_use_s2()
  on.exit(suppressMessages(sf::sf_use_s2(old)), add = TRUE)

  for(sphere in c(FALSE, TRUE)){
    suppressMessages(sf::sf_use_s2(sphere))
    bad <- !(sf::st_is_valid(geom) %in% TRUE)
    if(any(bad)) geom[bad] <- suppressMessages(sf::st_make_valid(geom[bad]))
    fixed <- fixed | bad
  }

  type <- as.character(sf::st_geometry_type(geom))
  mix  <- type == "GEOMETRYCOLLECTION" & !sf::st_is_empty(geom)
  for(i in which(mix)){
    geom[i] <- sf::st_union(sf::st_collection_extract(geom[i], "POLYGON"))
  }
  other <- !(as.character(sf::st_geometry_type(geom)) %in% c("POLYGON", "MULTIPOLYGON"))
  if(any(other)) geom[other] <- sf::st_sfc(sf::st_multipolygon(), crs = 4326)

  # Also longitudes from 0 to 360
  wide <- vapply(geom, function(g){
    if(sf::st_is_empty(g)) return(FALSE)
    lon <- range(sf::st_coordinates(g)[, 1])
    diff(lon) > 180 || any(abs(lon) > 180)
  }, logical(1))
  if(any(wide)) geom[wide] <- sf::st_wrap_dateline(geom[wide], options = "WRAPDATELINE=YES")

  geom <- sf::st_cast(geom, "MULTIPOLYGON")
  if(!report) return(geom)

  # With parts on both sides of the meridian
  split <- wide
  split[wide] <- vapply(geom[wide], function(g) diff(range(sf::st_coordinates(g)[, 1])) > 180, TRUE)
  return(list(geometry = geom, quality = ifelse(fixed, ifelse(split, "repaired and split", "repaired"), ifelse(split, "split", "valid"))))
}


# Area on the ellipsoid, in hectares
sev_area_ha <- function(x){
  out   <- rep(0, nrow(x))
  full  <- !sf::st_is_empty(x)
  if(any(full)) out[full] <- terra::expanse(terra::vect(x[full, ]), unit = "ha", transform = TRUE)
  return(out)
}


#' Check burned area polygons
#'
#' Looks for fires that cannot be processed and for signs of wrong dates, before any
#' quota is used.
#'
#' @param fires Fires from [sev_fires_read()].
#' @param minArea Fires smaller than this (hectares) are reported. The default is about 5
#' pixels of Landsat.
#' @param today Date used to find dates in the future.
#'
#' @return A data frame with one row per problem: `check`, `type` (`"error"`: these fires are
#' not processed; `"warning"`: look at them), `n`, `share` of all fires and `fires` (a few
#' identifiers). Without problems it has no rows.
#'
#' @details
#' Dates matter most, because the time windows are counted from the ignition date of each
#' fire. Many fires on the first day of a year or month often mean that the real date was
#' not known.
#'
#' @examples
#' square <- sf::st_buffer(sf::st_sfc(sf::st_point(c(148.5, -36.5)), crs = 4326), 1000)
#' fires  <- sf::st_sf(day = c("2019-12-26", NA), geometry = c(square, square))
#' fires  <- sev_fires_read(fires, dateField = "day")
#' sev_fires_check(fires)
#'
#' @export
#'

sev_fires_check <- function(fires, minArea = 0.5, today = Sys.Date()){

  needed <- c("fire_id", "fire_date", "area_ha", "date_quality")
  if(!inherits(fires, "sf") || !all(needed %in% names(fires))){
    stop("Read the fires with sev_fires_read() first.", call. = FALSE)
  }

  n    <- nrow(fires)
  date <- fires$fire_date
  day  <- format(date, "%m-%d")

  problem <- function(check, type, which){
    which <- which %in% TRUE
    if(any(which)) data.frame(
      check = check, type = type, n = sum(which), share = round(sum(which) / n, 3),
      fires = paste(c(utils::head(fires$fire_id[which], 5), if(sum(which) > 5) "..."), collapse = ", "))
  }

  empty <- sf::st_is_empty(fires)
  first <- day %in% "01-01"
  start <- substr(day, 4, 5) %in% "01"
  key   <- paste(date, sf::st_as_text(sf::st_geometry(fires), digits = 6))
  same  <- duplicated(key) & !empty

  out <- list(
    problem("No ignition date", "error", is.na(date)),
    problem("Empty or not a polygon", "error", empty),
    problem("Date in the future", "error", date > today),
    problem("Before the first satellite images (1985)", "error", date < as.Date("1985-03-16")),
    problem("Approximate date", "warning", fires$date_quality != "exact" & !is.na(date)),
    problem("Shape was not valid: repaired, look at it on a map", "warning", grepl("repaired", fires$shape_quality) & !empty),
    problem("Crosses the 180 degree meridian: split there", "warning", grepl("split", fires$shape_quality)),
    problem("Very small", "warning", fires$area_ha < minArea & !empty),

    # More fires on one day than expected: is it used for unknown dates?
    if(sum(first) > max(3, 0.02 * n)) problem("1 January: is it used for unknown dates?", "warning", first),
    if(sum(start) > max(5, 0.15 * n)) problem("First day of the month: is it used for unknown dates?", "warning", start & !first),

    problem("Repeated: same shape and date", "warning", same))

  # Overlaps in the same fire year: the most recent fire is kept
  ok <- which(!empty & !is.na(date) & !same)
  if(length(ok) > 1){
    metric <- suppressWarnings(sf::st_transform(fires[ok, ], sev_crs_choose(fires[ok, ])$wkt))
    inner  <- suppressWarnings(sf::st_buffer(sf::st_geometry(metric), -30))
    hits   <- sf::st_intersects(inner, sf::st_geometry(metric))
    year   <- fires$fire_year[ok]
    over   <- vapply(seq_along(ok), function(i) any(year[setdiff(hits[[i]], i)] == year[i]), logical(1))
    which  <- rep(FALSE, n)
    which[ok[over]] <- TRUE
    out <- c(out, list(problem("Overlap with a fire of the same year: the most recent is kept", "warning", which)))
  }

  out <- do.call(rbind, out)
  if(is.null(out)){
    return(data.frame(check = character(), type = character(), n = integer(), share = numeric(), fires = character()))
  }
  return(out)
}


## ----------------------------------------------------------------------------------- ##
## PUBLIC DATASETS ----
## ----------------------------------------------------------------------------------- ##


#' Describe a public burned area dataset
#'
#' Gives the description of some well-known datasets, ready for [sev_config()]. They have
#' no special treatment: any other dataset can be described with [sev_dataset()].
#'
#' @param name `"GlobFire"` (all the world, 2001 to 2020), `"MTBS"` (United States, large
#' fires since 1984) or `"EFFIS"` (Europe, Middle East and North Africa).
#' @param file For EFFIS, path of the file with burned areas from the EFFIS web page. The
#' other two are read from Google Earth Engine.
#' @param code Short code for file names, if you want another one.
#'
#' @return A list of class `sev_dataset`.
#'
#' @details
#' GlobFire groups MODIS burned area pixels, so its dates and limits are less precise. It
#' is useful where there is no better dataset. In EFFIS, 1 January is used for unknown
#' dates and these fires are left out.
#'
#' Check the licence and the citation of each dataset on its web page.
#'
#' @examples
#' sev_dataset_public("GlobFire")
#'
#' @export
#'

sev_dataset_public <- function(name = c("GlobFire", "MTBS", "EFFIS"), file = NULL, code = NULL){

  name <- match.arg(name)

  if(name == "EFFIS" && is.null(file)){
    stop("Give the path of the EFFIS file. It can be downloaded from ",
         "https://forest-fire.emergency.copernicus.eu.", call. = FALSE)
  }

  out <- switch(name,
    GlobFire = sev_dataset("GlobFire", code = "GF", asset = "JRC/GWIS/GlobFire/v2/FinalPerimeters",
                           dateField = "IDate", idField = "Id", dateFormat = "time",
                           url = "https://doi.org/10.1038/s41597-019-0312-2"),
    MTBS     = sev_dataset("MTBS", code = "MTBS", asset = "USFS/GTAC/MTBS/burned_area_boundaries/v1",
                           dateField = "Ig_Date", idField = "Event_ID", dateFormat = "time",
                           url = "https://www.mtbs.gov"),
    EFFIS    = sev_dataset("EFFIS", code = "E", file = file, dateField = "FIREDATE", idField = "id",
                           areaField = "AREA_HA", excludeDates = "{year}-01-01",
                           url = "https://forest-fire.emergency.copernicus.eu"))

  if(!is.null(code)) out$code <- code
  return(out)
}


## ----------------------------------------------------------------------------------- ##
## FIRES FROM FILES IN THE CALCULATION ----
## ----------------------------------------------------------------------------------- ##


# Files are read once per session, unless they change
sev_cache <- new.env(parent = emptyenv())


sev_dataset_path <- function(dataset, config){
  if(file.exists(dataset$file)) return(dataset$file)
  path <- file.path(config$projectDir, dataset$file)
  if(!file.exists(path)){
    stop("File of dataset '", dataset$name, "' not found: ", dataset$file, call. = FALSE)
  }
  return(path)
}


# All fires of a dataset that is a file
sev_file_fires <- function(dataset, config){

  path <- normalizePath(sev_dataset_path(dataset, config), winslash = "/")
  key  <- paste(path, file.mtime(path), config$fireYearStart, jsonlite::toJSON(unclass(dataset), null = "null"))

  if(!identical(sev_cache$key, key)){
    fires <- sev_fires_read(path, dateField = dataset$dateField, idField = dataset$idField,
                            areaField = dataset$areaField, dateFormat = dataset$dateFormat,
                            dateQuality = dataset$dateQuality, layer = dataset$layer,
                            fireYearStart = config$fireYearStart)
    sev_cache$fires <- fires
    sev_cache$box   <- NULL
    sev_cache$key   <- key
  }
  return(sev_cache$fires)
}


# Dates that a dataset uses for unknown dates. A fire year can be in two calendar years.
sev_exclude_dates <- function(excludeDates, year, fireYearStart){
  years <- unique(format(sev_year_limits(year, fireYearStart), "%Y"))
  unique(unlist(lapply(years, function(y) gsub("{year}", y, excludeDates, fixed = TRUE))))
}


# The same as days. They can be written in the format of the dataset, or as year-month-day.
sev_exclude_days <- function(dates, dateFormat = NULL){
  days <- sev_parse_date(as.character(dates))
  if(!is.null(dateFormat) && dateFormat != "time"){
    own  <- sev_parse_date(as.character(dates), dateFormat)
    days[!is.na(own)] <- own[!is.na(own)]
  }
  return(days)
}


# Fires of a task, when the dataset is a file
sev_task_fires_file <- function(task, config){

  dataset <- sev_dataset_get(sev_ba_dataset(task), config)
  fires   <- sev_file_fires(dataset, config)
  year    <- sev_reference_year(task)

  noDates <- sev_exclude_days(sev_exclude_dates(dataset$excludeDates, year, config$fireYearStart), dataset$dateFormat)
  fires   <- fires[fires$fire_year %in% year & fires$area_ha >= sev_min_fire_size(task) &
                     !(fires$fire_date %in% noDates) & !sf::st_is_empty(fires), ]

  if(!is.null(config$region) && nrow(fires) > 0){
    r <- config$region
    # The limits follow the parallels, as in Earth Engine, and not the shortest path on the sphere
    old <- sf::sf_use_s2()
    on.exit(suppressMessages(sf::sf_use_s2(old)), add = TRUE)
    suppressMessages(sf::sf_use_s2(FALSE))
    # The region can cross the 180 degree meridian
    lon <- if(r[["xmin"]] < r[["xmax"]]) list(r[c("xmin", "xmax")]) else list(c(r[["xmin"]], 180), c(-180, r[["xmax"]]))
    inside <- lapply(lon, function(x){
      box <- sf::st_as_sfc(sf::st_bbox(c(xmin = x[[1]], ymin = r[["ymin"]], xmax = x[[2]], ymax = r[["ymax"]]), crs = 4326))
      suppressMessages(lengths(sf::st_intersects(fires, box)) > 0)
    })
    fires <- fires[Reduce(`|`, inside), ]
  }
  return(fires)
}


# Same table as sev_fires_table(), for fires of a file
sev_fires_table_file <- function(fires, crs){

  geom <- sf::st_transform(sf::st_geometry(fires), sf::st_crs(crs))
  box  <- vapply(geom, function(g) as.numeric(sf::st_bbox(g)), numeric(4))
  box  <- matrix(box, nrow = 4)

  data.frame(id = fires$fire_id, fireDate = fires$fire_date, areaHa = fires$area_ha,
             xmin = box[1, ], ymin = box[2, ], xmax = box[3, ], ymax = box[4, ],
             fireID = as.character(fires$fire_id))
}


# Fires as an Earth Engine collection that travels with the request. Earth Engine accepts
# up to 10 MB, so very detailed shapes are simplified, by less than half a pixel.
sev_fires_to_ee <- function(fires, resolution = 20, maxMB = 8){

  out <- fires[c("fire_id", "fire_date", "area_ha")]
  out$fire_date <- as.character(out$fire_date)

  json <- sev_geojson(out)
  step <- 0

  while(nchar(json) > maxMB * 1e6 && step < 3){
    step   <- step + 1
    metric <- sf::st_transform(out, sev_crs_choose(out)$wkt)
    simple <- sf::st_simplify(metric, dTolerance = resolution * step / 6, preserveTopology = TRUE)
    json   <- sev_geojson(sf::st_transform(simple, 4326))
  }
  if(nchar(json) > maxMB * 1e6){
    stop("The shapes of these fires are too large to send to Earth Engine. ",
         "Use sev_asset_upload() first.", call. = FALSE)
  }

  loads <- reticulate::import("json", convert = FALSE)$loads
  return(ee$FeatureCollection(loads(json)))
}


sev_geojson <- function(x){
  path <- tempfile(fileext = ".geojson")
  on.exit(unlink(path))
  sf::st_write(x, path, quiet = TRUE, layer_options = c("COORDINATE_PRECISION=6", "RFC7946=NO"))
  return(paste(readLines(path, encoding = "UTF-8", warn = FALSE), collapse = ""))
}


## ----------------------------------------------------------------------------------- ##
## UPLOAD TO EARTH ENGINE ----
## ----------------------------------------------------------------------------------- ##


#' Save fires as an Earth Engine asset
#'
#' Copies burned area polygons to a table asset of your account. It is not needed to run
#' jobs, because fires from files are sent with each request. It is useful to share a
#' dataset, to use it in the Code Editor, or when shapes are very detailed.
#'
#' No bucket is needed. Large datasets are sent in parts, which are joined in Earth
#' Engine and then removed.
#'
#' @param fires Fires from [sev_fires_read()].
#' @param asset Name of the new asset, for example `"projects/my-project/assets/fires"`. The
#' folder must exist.
#' @param overwrite Replace the asset if it exists? The existing one is only removed when
#' the new parts are ready.
#' @param partMB Size of each part, in megabytes. Earth Engine accepts up to 10.
#' @param wait Seconds between two checks.
#' @param verbose Show messages?
#' @param config Settings created with [sev_config()].
#'
#' @return The name of the asset, invisibly. It is private: sharing it is up to you.
#'
#' @details
#' Fires without date or shape are not sent. At the end, the number of fires in the asset
#' is compared with the original.
#'
#' Earth Engine runs few exports at the same time. If jobs are running, the upload waits
#' for its turn.
#'
#' @examples
#' \dontrun{
#' fires <- sev_fires_read("fires.gpkg", dateField = "ignition")
#' sev_fires_check(fires)
#' sev_asset_upload(fires, "projects/my-project/assets/fires")
#' }
#'
#' @export
#'

sev_asset_upload <- function(fires, asset, overwrite = FALSE, partMB = 6, wait = 10,
                             verbose = TRUE, config = sev_config_get()){

  if(!grepl("^(projects/[^/]+/assets|users/[^/]+)/.+[^/]$", asset)){
    stop("The asset must be like \"projects/my-project/assets/fires\".", call. = FALSE)
  }

  problems <- sev_fires_check(fires)
  fires    <- fires[!is.na(fires$fire_date) & !sf::st_is_empty(fires), ]
  if(nrow(fires) == 0){
    stop("There are no fires with date and shape.", call. = FALSE)
  }

  sev_ensure_connected(config, drive = FALSE)
  if(sev_asset_exists(asset) && !overwrite){
    stop("The asset already exists: ", asset, ". Use another name, or overwrite = TRUE.", call. = FALSE)
  }

  # Everything is saved, also the other fields that were kept
  fires$fire_date <- as.character(fires$fire_date)
  size  <- vapply(seq_len(nrow(fires)), function(i) as.numeric(utils::object.size(sf::st_geometry(fires)[i])), 0)
  json  <- nchar(sev_geojson(fires))
  part  <- as.integer((cumsum(size) - size / 2) / sum(size) * ceiling(json / (partMB * 1e6)) * 0.9999) + 1L
  parts <- split(seq_len(nrow(fires)), part)

  if(verbose){
    bad <- problems[problems$type == "error", ]
    cli::cli_alert_info("{nrow(fires)} fires, {round(json / 1e6, 1)} MB, in {length(parts)} part{?s}, to {asset}")
    if(nrow(bad) > 0) cli::cli_alert_warning("Problems: {paste0(bad$check, ' (', bad$n, ')', collapse = '; ')}")
  }

  loads <- reticulate::import("json", convert = FALSE)$loads
  names <- if(length(parts) == 1) asset else paste0(asset, "_part", seq_along(parts))
  tasks <- character()

  # When something fails, or R is stopped, cancel what was sent. The parts are always removed.
  finished <- FALSE
  on.exit({
    if(!finished) for(id in tasks) try(sev_ee_cancel(id), silent = TRUE)
    if(length(parts) > 1) for(nm in names) if(sev_asset_exists(nm)) ee$data$deleteAsset(nm)
  }, add = TRUE)
  if(length(parts) == 1 && overwrite && sev_asset_exists(asset)) ee$data$deleteAsset(asset)

  for(i in seq_along(parts)){
    if(length(parts) > 1 && sev_asset_exists(names[i])) ee$data$deleteAsset(names[i])
    fc    <- ee$FeatureCollection(loads(sev_geojson(fires[parts[[i]], ])))
    tasks <- c(tasks, sev_table_to_asset(fc, names[i]))
  }
  sev_wait_exports(tasks, wait, verbose)

  if(length(parts) > 1){
    all <- ee$FeatureCollection(lapply(names, function(nm) ee$FeatureCollection(nm)))$flatten()
    if(overwrite && sev_asset_exists(asset)) ee$data$deleteAsset(asset)
    tasks <- c(tasks, sev_table_to_asset(all, asset))
    sev_wait_exports(tasks, wait, verbose)
  }

  finished <- TRUE

  n <- ee$FeatureCollection(asset)$size()$getInfo()
  if(n != nrow(fires)){
    stop("The asset has ", n, " fires, but ", nrow(fires), " were sent.", call. = FALSE)
  }
  if(verbose) cli::cli_alert_success("{n} fires saved in {asset}")
  return(invisible(asset))
}


sev_asset_exists <- function(asset) !is.null(tryCatch(ee$data$getInfo(asset), error = function(e) NULL))


sev_table_to_asset <- function(fc, asset){
  task <- ee$batch$Export$table$toAsset(collection = fc, description = gsub("[^A-Za-z0-9_-]", "_", basename(asset)),
                                        assetId = asset)
  task$start()
  return(as.character(task$id))
}


sev_wait_exports <- function(ids, wait, verbose){
  repeat{
    now <- sev_ee_status(ids)
    if(any(now$state %in% c("FAILED", "CANCELLED", "UNKNOWN"))){
      stop("The upload failed: ", paste(unique(stats::na.omit(now$error)), collapse = "; "), call. = FALSE)
    }
    if(all(now$state == "COMPLETED")) break
    if(verbose) cli::cli_alert_info("{sum(now$state == 'COMPLETED')} of {length(ids)} ready")
    Sys.sleep(wait)
  }
}
