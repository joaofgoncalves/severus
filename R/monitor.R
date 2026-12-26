
## ----------------------------------------------------------------------------------- ##
## FOLLOW A FIRE OVER TIME ----
## ----------------------------------------------------------------------------------- ##


#' Follow burn severity after a fire
#'
#' Makes severity rasters for one or more fires at regular intervals after the ignition
#' date, for as long as there are images. **This uses processing quota** of the connected
#' account.
#'
#' The rasters are the main result, and are calculated as in the annual catalogues, on the
#' same pixel grid. The pre-fire period is always in the last year before the fire, at the
#' same time of the year as each post-fire period.
#'
#' Running it again adds only the new periods. Files that exist are not calculated again,
#' except those of periods that had not ended. If the date, the shape, the control or the
#' settings have changed, it stops, so different results are not mixed in the same folder.
#'
#' @param fires Fires from [sev_fires_read()].
#' @param satCode,modisProduct,procLevel Satellite. See [sev_sensors()].
#' @param baseIndex Spectral index.
#' @param indicators Severity indicators. `RBR` and `RDT` only with the burn ratios: see
#' [sev_indicator_check()].
#' @param months Months after the fire to follow.
#' @param step Length of each period, in months.
#' @param stats Also calculate a table of metrics from the rasters? The rasters of the index
#' before and after the fire are then saved too.
#' @param classes Limits of severity classes, in the units of the indicator (not multiplied
#' by 10000), for example `c(0.1, 0.27, 0.44, 0.66)`. The table then has the area of each
#' class. If there are several indicators, a list named with the indicators.
#' @param control Unburned area for comparison: [sev_control_ring()], or an `sf` object with
#' your own polygon. If `NULL`, there is none.
#' @param adjust Also save rasters with the median of the control subtracted? Needs `control`.
#' @param provisional Include the periods that have not ended?
#' @param folder Folder for the results. Each fire has its own folder inside.
#' @param verbose Show messages?
#' @param config Settings created with [sev_config()]. If `crs` is `"auto"`, each fire gets
#' the best projection for its location.
#'
#' @return A list of class `sev_monitor`:
#' * `rasters`: one row per file, with `fire_id`, `month` (end of the period), `start`, `end`,
#'   `area` (`"burned"`, `"control"` or `"adjusted"`), `layer` and `path`.
#' * `stats`: the metrics (`NULL` without `stats = TRUE`), also saved as `metrics.csv`.
#' * `fires` and `controls`: the polygons.
#'
#' @details
#' **Metrics.** One row per fire, period, area and layer: `mean`, `median`, `sd`, percentiles
#' (`p10`, `p25`, `p75`, `p90`), number of pixels with data (`n`) and their share of the area
#' (`valid`, from 0 to 1). Layers `PRE` and `POST` have the spectral index. With a control,
#' `controlMedian`, `adjMedian` and `adjMean` (median and mean minus the median of the control) are
#' added. All are calculated on this computer, at no cost.
#'
#' **Cost.** [sev_monitor_plan()] shows the periods and the expected processing first.
#'
#' **Control.** It can show changes that are not caused by the fire, such as a dry year. It
#' is only as good as its similarity with the burned area: check that vegetation and terrain
#' are alike before using adjusted values. There is a warning when it has fewer than 100 pixels
#' with data.
#'
#' @examples
#' \dontrun{
#' fires <- sev_fires_read("my_fire.gpkg", dateField = "date")
#' m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 36)
#' m$rasters
#'
#' # With the optional extras
#' m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 36, stats = TRUE,
#'                       control = sev_control_ring(gap = 100, width = 500))
#' sev_plot_monitor(m)
#' }
#'
#' @export
#'

sev_monitor_fire <- function(fires, satCode, baseIndex = "NBR", indicators = "RBR",
                             months = 24, step = 3, stats = FALSE, classes = NULL,
                             control = NULL, adjust = FALSE, provisional = FALSE,
                             modisProduct = NA, procLevel = "L2A",
                             folder = file.path(config$projectDir, "monitor"),
                             verbose = TRUE, config = sev_config_get()){

  if(!inherits(fires, "sf") || !all(c("fire_id", "fire_date", "area_ha") %in% names(fires))){
    stop("Read the fires with sev_fires_read() first.", call. = FALSE)
  }
  if(!is.numeric(step) || step < 1 || !is.numeric(months) || months < step){
    stop("months and step must be positive, and months at least as long as step.", call. = FALSE)
  }
  if(adjust && is.null(control)){
    stop("adjust = TRUE needs a control: see sev_control_ring().", call. = FALSE)
  }

  refused <- sev_indicator_check(baseIndex, indicators, config)
  if(length(refused) > 0) stop(refused[1], call. = FALSE)

  bad <- is.na(fires$fire_date) | sf::st_is_empty(fires)
  if(any(bad)){
    cli::cli_alert_warning("{sum(bad)} fire{?s} without date or shape left out: {fires$fire_id[bad]}")
    fires <- fires[!bad, ]
  }
  if(nrow(fires) == 0) stop("There are no fires to follow.", call. = FALSE)

  snow <- sev_snow_note(sf::st_bbox(sf::st_transform(fires, 4326))[c("ymin", "ymax")], satCode, modisProduct, config)
  if(!is.null(snow)) cli::cli_alert_warning(snow)

  classes <- sev_check_classes(classes, indicators)
  res     <- sev_sensor_get(satCode, modisProduct, procLevel)$resolution
  files   <- table <- controls <- list()

  for(i in seq_len(nrow(fires))){

    fire <- fires[i, ]
    cfg  <- sev_monitor_config(fire, config)
    dir  <- file.path(folder, sev_clean_name(fire$fire_id))
    dir.create(dir, showWarnings = FALSE, recursive = TRUE)

    # Areas to calculate: the fire and, if asked, the control with the same date
    areas <- list(burned = fire)
    water <- inherits(control, "sev_control") && control$water
    if(!is.null(control)){
      areas$control <- sev_control_area(fire, control, res)
      controls[[i]] <- areas$control
    }
    about <- if(!is.null(control)) sev_control_text(control, areas$control, res)
    sev_monitor_same(dir, areas, water, satCode, modisProduct, procLevel, cfg)

    tasks <- sev_monitor_tasks(fire, satCode, modisProduct, procLevel, baseIndex, indicators,
                               months, step, provisional, cfg, verbose)

    if(verbose && length(tasks) > 0){
      cost <- sev_monitor_cost(length(tasks), areas, satCode)
      cli::cli_alert_info("Fire {fire$fire_id}: {length(tasks)} period{?s}, up to about {signif(cost, 2)} EECU-hours")
    }

    done <- lapply(tasks, function(task){
      out <- lapply(names(areas), function(area){
        sev_monitor_period(areas[[area]], area, task, indicators, stats, water && area == "control", dir, cfg, verbose,
                           about = if(area == "control") about)
      })
      do.call(rbind, out)
    })
    done <- do.call(rbind, done)
    if(is.null(done)) next

    if(adjust) done <- rbind(done, sev_monitor_adjust(done, indicators, about, cfg))
    done$fire_id <- fire$fire_id
    files[[i]]   <- done

    if(stats) table[[i]] <- cbind(fire_id = fire$fire_id, sev_monitor_stats(done, areas, classes, res))
  }

  files <- do.call(rbind, files)
  if(is.null(files)){
    stop("There are no complete periods with images for these fires.", call. = FALSE)
  }

  out <- list(rasters  = files[c("fire_id", "month", "start", "end", "area", "layer", "path")],
              stats    = if(stats) do.call(rbind, table),
              fires    = fires,
              controls = if(!is.null(control)) do.call(rbind, controls))
  rownames(out$rasters) <- NULL

  if(stats) write.csv(out$stats, file.path(folder, "metrics.csv"), row.names = FALSE, na = "")
  if(!is.null(control)) sev_warn_control(if(stats) out$stats else sev_count_control(out$rasters, indicators))

  class(out) <- "sev_monitor"
  return(out)
}


#' Periods and cost of following a fire
#'
#' Shows what [sev_monitor_fire()] would calculate, before any quota is used. It does not
#' connect to Google.
#'
#' @inheritParams sev_monitor_fire
#'
#' @return A data frame with one row per fire: `fire_id`, `periods` that can be calculated now,
#' periods that are still `open`, `area_ha`, `control_ha` (`NA` without a control) and `eecu`, the
#' expected processing in EECU-hours. Periods that you already have are not calculated again, so
#' the real cost can be lower. It is a general value, which can be wrong by several times.
#'
#' @examples
#' square <- sf::st_buffer(sf::st_sfc(sf::st_point(c(148.5, -36.5)), crs = 4326), 1000)
#' fire   <- sev_fires_read(sf::st_sf(day = "2019-12-26", geometry = square), dateField = "day")
#' config <- sev_config(projectDir = tempdir())
#'
#' # An unburned area for comparison costs more, because it is also calculated
#' sev_monitor_plan(fire, "HLS", months = 24, config = config)
#' sev_monitor_plan(fire, "HLS", months = 24, control = sev_control_ring(), config = config)
#'
#' @export
#'

sev_monitor_plan <- function(fires, satCode, baseIndex = "NBR", months = 24, step = 3, control = NULL,
                             provisional = FALSE, modisProduct = NA, procLevel = "L2A", config = sev_config_get()){

  if(!inherits(fires, "sf") || !all(c("fire_id", "fire_date", "area_ha") %in% names(fires))){
    stop("Read the fires with sev_fires_read() first.", call. = FALSE)
  }
  if(!is.numeric(step) || step < 1 || !is.numeric(months) || months < step){
    stop("months and step must be positive, and months at least as long as step.", call. = FALSE)
  }
  fires <- fires[!is.na(fires$fire_date) & !sf::st_is_empty(fires), ]
  if(nrow(fires) == 0) stop("There are no fires to follow.", call. = FALSE)
  res   <- sev_sensor_get(satCode, modisProduct, procLevel)$resolution

  do.call(rbind, lapply(seq_len(nrow(fires)), function(i){
    fire  <- fires[i, ]
    areas <- list(burned = fire)
    if(!is.null(control)) areas$control <- sev_control_area(fire, control, res)
    tasks <- sev_monitor_tasks(fire, satCode, modisProduct, procLevel, baseIndex, "DELTA",
                               months, step, provisional, sev_monitor_config(fire, config), verbose = FALSE)
    data.frame(fire_id = fire$fire_id, periods = length(tasks), open = attr(tasks, "open"), area_ha = fire$area_ha,
               control_ha = if(is.null(control)) NA_real_ else areas$control$area_ha,
               eecu = sev_monitor_cost(length(tasks), areas, satCode))
  }))
}


sev_monitor_cost <- function(periods, areas, satCode){
  periods * sum(vapply(areas, function(a) sev_eecu_general(satCode, 1, a$area_ha), 0))
}


#' @export

print.sev_monitor <- function(x, ...){
  cli::cli_text("{.strong Severity after fire}: {nrow(x$fires)} fire{?s}, {nrow(x$rasters)} raster{?s}")
  for(id in unique(x$rasters$fire_id)){
    r <- x$rasters[x$rasters$fire_id == id, ]
    cli::cli_bullets(c("*" = "{id}: months {paste(sort(unique(r$month)), collapse = ', ')} ({paste(unique(r$area), collapse = ', ')})"))
  }
  if(!is.null(x$stats)) cli::cli_text("Metrics: {nrow(x$stats)} rows in {.code $stats}")
  return(invisible(x))
}


## ----------------------------------------------------------------------------------- ##
## CONTROL AREA ----
## ----------------------------------------------------------------------------------- ##


#' Unburned ring around a fire
#'
#' Describes a control area for [sev_monitor_fire()]: a ring outside the fire. It starts at
#' some distance, to avoid mixed pixels and mapping errors at the limit of the fire.
#'
#' @param gap Distance from the fire to the ring, in metres. At least the size of a pixel is
#' used.
#' @param width Width of the ring, in metres.
#' @param exclude Other fires ([sev_fires_read()]), removed from the ring together with the
#' same gap. Only fires from 2 years before the ignition date onwards are used.
#' @param mask `sf` polygons where the control must be, for example the same type of
#' vegetation.
#' @param water Leave out permanent water? Uses the JRC Global Surface Water map.
#'
#' @return A list of class `sev_control`.
#'
#' @details
#' The default values are a compromise: a wider ring has more pixels, but is less like
#' the burned area.
#'
#' @examples
#' sev_control_ring(gap = 200, width = 1000)
#'
#' @export
#'

sev_control_ring <- function(gap = 100, width = 500, exclude = NULL, mask = NULL, water = FALSE){

  if(!is.numeric(gap) || length(gap) != 1 || gap < 0 || !is.numeric(width) || length(width) != 1 || width <= 0){
    stop("gap and width must be distances in metres.", call. = FALSE)
  }
  if(!is.null(exclude) && !all(c("fire_date", "fire_id") %in% names(exclude))){
    stop("exclude must come from sev_fires_read().", call. = FALSE)
  }
  out <- list(gap = gap, width = width, exclude = exclude, mask = mask, water = water)
  class(out) <- "sev_control"
  return(out)
}


# Polygon of the control, with the fields of a fire and the same date
sev_control_area <- function(fire, control, resolution){

  out <- fire[c("fire_id", "fire_date", "area_ha")]

  if(inherits(control, "sf") || inherits(control, "sfc")){
    geom <- sf::st_union(sev_clean_shapes(sf::st_geometry(control)))
  }else{

    # Distances in a local projection
    local <- sev_local_crs(fire)
    gap   <- max(control$gap, resolution)
    shape <- sf::st_transform(sf::st_geometry(fire), local)
    ring  <- sf::st_difference(sf::st_buffer(shape, gap + control$width), sf::st_buffer(shape, gap))

    if(!is.null(control$exclude)){
      other <- control$exclude
      other <- other[!is.na(other$fire_date) & other$fire_date >= fire$fire_date - 730 & !sf::st_is_empty(other), ]
      near  <- sf::st_transform(sf::st_geometry(other), local)
      near  <- near[lengths(sf::st_is_within_distance(near, ring, gap)) > 0]
      if(length(near) > 0) ring <- sf::st_difference(ring, sf::st_union(sf::st_buffer(near, gap)))
    }
    if(!is.null(control$mask)){
      mask <- sf::st_union(sf::st_make_valid(sf::st_transform(sf::st_geometry(control$mask), local)))
      ring <- sf::st_intersection(ring, mask)
    }
    if(length(ring) == 0 || all(sf::st_is_empty(ring))){
      stop("Nothing is left of the control of fire ", fire$fire_id, ". Use a wider ring.", call. = FALSE)
    }
    geom <- sev_clean_shapes(sf::st_union(ring))
  }

  sf::st_geometry(out) <- sf::st_cast(geom, "MULTIPOLYGON")
  out$area_ha <- sev_area_ha(out)
  return(out)
}


# Projection with small distortion around a fire
sev_local_crs <- function(x){
  box <- sev_lonlat_box(x)
  lon <- sev_wrap_lon(box[["xmin"]] + sev_box_width(box) / 2)
  sf::st_crs(sprintf("+proj=laea +lat_0=%.4f +lon_0=%.4f +datum=WGS84 +units=m +no_defs",
                     (box[["ymin"]] + box[["ymax"]]) / 2, lon))
}


# How the control was made, for the metadata
sev_control_text <- function(control, area, resolution){
  size <- paste(signif(area$area_ha, 4), "ha")
  if(!inherits(control, "sev_control")) return(paste0("Polygon of the user, ", size))
  gap  <- max(control$gap, resolution)
  paste0("Ring from ", gap, " to ", gap + control$width, " m outside the fire, ", size,
         if(!is.null(control$exclude)) "; other fires left out", if(!is.null(control$mask)) "; only inside the mask of the user",
         if(control$water) "; permanent water left out")
}


# Pixels with data in the rasters of the control
sev_count_control <- function(rasters, indicators){
  r   <- rasters[rasters$area == "control" & rasters$layer %in% indicators, c("fire_id", "area", "layer", "path")]
  r$n <- vapply(r$path, function(p) as.numeric(terra::global(terra::rast(p), "notNA")[1, 1]), 0, USE.NAMES = FALSE)
  return(r)
}


# The control is weak when it has few pixels
sev_warn_control <- function(stats, few = 100){
  weak <- stats[stats$area == "control" & !(stats$layer %in% c("PRE", "POST")) & stats$n < few, ]
  if(nrow(weak) > 0){
    cli::cli_alert_warning(paste("The control has fewer than {few} pixels with data in {nrow(weak)} case{?s}",
                                 "(fire{?s} {unique(weak$fire_id)}). Do not rely on it there."))
  }
}


## ----------------------------------------------------------------------------------- ##
## RASTERS OF EACH PERIOD ----
## ----------------------------------------------------------------------------------- ##


# Settings for one fire: its own projection and a dataset with only that fire
sev_monitor_config <- function(fire, config){
  config$datasets <- list(Monitor = sev_dataset("Monitor", code = "F"))
  if(identical(config$crs, "auto")){
    chosen <- sev_crs_choose(fire)
    config$region <- sev_lonlat_box(fire)
    if(!is.na(chosen$code)) config$crs <- chosen$code
  }
  return(config)
}


# Stop if the files in the folder were made in another way. A small text file keeps what
# was used.
sev_monitor_same <- function(dir, areas, water, satCode, modisProduct, procLevel, config){

  shape <- function(x) cli::hash_md5(sf::st_as_text(sf::st_geometry(x), digits = 8))
  new   <- list(date     = as.character(areas$burned$fire_date),
                shape    = shape(areas$burned),
                settings = cli::hash_md5(as.character(jsonlite::toJSON(config[c("crs", "s2CloudMask", "s2ClearScore", "maskDilated", "maskSnow")], null = "null"))))
  if(!is.null(areas$control)) new$control <- paste(shape(areas$control), water)
  for(index in config$indices) new[[paste("formula of", index$code)]] <- index$formula
  # These are not in the names of the files
  product <- paste("product or level of", satCode)
  new[[product]] <- if(satCode %in% c("MOD", "MYD")) modisProduct else procLevel

  path <- file.path(dir, "monitor.json")
  if(file.exists(path)){
    old   <- jsonlite::fromJSON(path)
    # Folders of version 0.3.0 only have it in the metadata of the files
    if(is.null(old[[product]])) old[[product]] <- sev_monitor_product(dir, satCode, procLevel)
    names <- c(date = "ignition date", shape = "shape", settings = "calculation settings", control = "control")
    both  <- intersect(names(old), names(new))
    diff  <- both[!vapply(both, function(x) identical(old[[x]], new[[x]]), logical(1))]
    if(length(diff) > 0){
      stop("Fire ", areas$burned$fire_id, " already has results with another ", paste(ifelse(diff %in% names(names), names[diff], diff), collapse = " and "),
           ". Use another folder, or remove ", dir, ".", call. = FALSE)
    }
    new <- utils::modifyList(old, new)
  }
  writeLines(jsonlite::toJSON(new, auto_unbox = TRUE, pretty = TRUE), path)
}


# Product (MODIS) or processing level of the files of a satellite in a folder
sev_monitor_product <- function(dir, satCode, procLevel){

  files <- list.files(dir, paste0("_", satCode, "_.*[.]meta[.]csv$"), full.names = TRUE)
  if(length(files) == 0) return(NULL)

  modis <- satCode %in% c("MOD", "MYD")
  found <- unique(vapply(files, function(f){
    meta  <- read.csv(f, colClasses = "character")
    value <- meta$Value[match(if(modis) "SatCollectionData" else "SatProcLevel", meta$Parameter)]
    if(modis) sub("^.*Product: *", "", value) else value
  }, ""))
  if(!modis && identical(found, sev_proc_level_name(procLevel))) return(procLevel)
  paste(found, collapse = " and ")   # several: the folder is refused
}


sev_clean_name <- function(x){
  out <- gsub("[^A-Za-z0-9]+", "-", as.character(x))
  gsub("^-|-$", "", out)
}


# One task per period with images, from the first to the last month
sev_monitor_tasks <- function(fire, satCode, modisProduct, procLevel, baseIndex, indicators,
                              months, step, provisional, config, verbose){

  ends  <- seq(step, months, by = step)
  tasks <- sev_task_generate(satCode = satCode, procLevel = procLevel, modisProduct = modisProduct,
                             baseIndex = baseIndex, severityIndicator = indicators[1],
                             burntAreaDataset = "Monitor", preFireRef = step, postFireRef = ends,
                             referenceYear = sev_fire_year(fire$fire_date, config$fireYearStart),
                             minFireSize = 0, config = config)
  out  <- list()
  open <- 0

  for(k in seq_along(ends)){
    task  <- sev_task_get(tasks, taskID = k)
    check <- sev_task_check(task, config, fireDates = fire$fire_date)
    if(!check$ok){
      if(verbose) cli::cli_alert_warning("Fire {fire$fire_id}, month {ends[k]}: {check$problems}")
      next
    }
    if(check$completeOn > sev_today() && !provisional){ open <- open + 1; next }
    if(sev_window_dates(task, fire$fire_date)$post[1] > sev_today()){ open <- open + 1; next }
    out[[length(out) + 1]] <- task
  }
  if(open > 0 && verbose) cli::cli_alert_info("Fire {fire$fire_id}: {open} period{?s} not complete yet.")
  attr(out, "open") <- open
  return(out)
}


# Files of one area and period. Only the layers that do not exist are calculated.
sev_monitor_period <- function(area, areaName, task, indicators, stats, water, dir, config, verbose, about = NULL){

  layers  <- c(indicators, "NPRE", "NPOST", if(stats) c("PRE", "POST"))
  paths   <- vapply(layers, function(x) sev_monitor_path(dir, area, task, x, areaName, config), "")
  missing <- layers[!file.exists(paths)]

  if(length(missing) > 0){

    res <- sev_spatial_resolution(task)
    crs <- sev_task_crs(task, config)

    if(verbose) cli::cli_alert_info("Fire {area$fire_id}, month {sev_post_fire_ref(task)}: {areaName} area")
    sev_ensure_connected(config, drive = FALSE)

    ext <- sev_fires_extent(sev_fires_table_file(area, crs), res)
    tmp <- withr::local_tempdir()
    img <- sev_monitor_image(task, area, res, intersect(missing, indicators), water, config)
    rst <- sev_get_image(img, ext, crs, res, tmp)

    for(x in missing){
      # Written under another name first, so an interrupted run leaves no broken file
      part <- file.path(tmp, paste0(x, ".tif"))
      one  <- rst[[x]]
      names(one) <- x
      terra::writeRaster(one, part, overwrite = TRUE, datatype = "INT4S", gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2"))
      if(!file.copy(part, paths[[x]], overwrite = TRUE)) stop("Could not save ", paths[[x]], call. = FALSE)
      sev_monitor_meta(task, x, if(x %in% indicators) x else indicators[1], areaName, area, paths[[x]], config, about)
    }
  }

  dates <- sev_window_dates(task, area$fire_date)$post
  data.frame(month = sev_post_fire_ref(task), start = dates[1], end = dates[2], area = areaName,
             layer = layers, path = unname(paths))
}


sev_monitor_image <- function(task, area, resolution, indicators, water, config){

  if(length(indicators) == 0) indicators <- "DELTA"
  img <- sev_gee_severity(task, sev_fires_to_ee(area, resolution), config, indicators, extra = c("PRE", "POST"))

  if(water){
    # Water in more than half of the images since 1984
    occurrence <- ee$Image("JRC/GSW1_4/GlobalSurfaceWater")$select("occurrence")$unmask(0)
    img <- img$updateMask(occurrence$lt(50))
  }
  return(img)
}


# Path of a monitoring raster. Existing files are used if they were calculated after the
# period was complete, or today.
sev_monitor_path <- function(dir, shape, task, layer, area, config){

  name <- c(burned = "", control = "control", adjusted = "adjusted")[[area]]
  mode <- if(sev_pre_fire_type(task) %in% c("fixed", "fix", "f")) "S" else "R"
  base <- paste(config$projectCode, paste0(layer, name), sev_base_index(task), sev_sat_code(task),
                paste0("F", sev_clean_name(shape$fire_id)),
                paste0(mode, sev_pad_number(sev_pre_fire_ref(task)), "P", sev_pad_number(sev_post_fire_ref(task))),
                sev_crs_code(task), sep = "_")
  old  <- list.files(dir, paste0("^", base, "_[0-9]{8}_", config$productVersion, "[.]tif$"), full.names = TRUE)
  made <- as.Date(sub("^.*_([0-9]{8})_[^_]*$", "\\1", old), "%Y%m%d")
  old  <- old[made >= sev_task_check(task, config, fireDates = shape$fire_date)$completeOn]
  if(length(old) > 0) return(utils::tail(sort(old), 1))
  return(file.path(dir, paste0(base, "_", sev_ymd_date(), "_", config$productVersion, ".tif")))
}


sev_monitor_meta <- function(task, layer, indicator, area, shape, path, config, about = NULL){

  task$severityIndicator <- indicator
  dates <- sev_window_dates(task, shape$fire_date)$post
  open  <- sev_task_check(task, config, fireDates = shape$fire_date)$completeOn

  meta <- sev_meta_fill(sev_meta_build(task, config), list(
    ProductType       = c(burned   = "Severity of one fire over time",
                          control  = "Change in the unburned control area of one fire",
                          adjusted = "Severity of one fire over time, minus the median of the control")[[area]],
    ProductStatus     = if(open > sev_today()) "Provisional: the period has not ended" else "Complete",
    BurntAreaDataset  = paste("Fire", shape$fire_id),
    IgnitionDates     = "Given with the fire",
    Region            = "N/A",
    OverlappingFires  = "N/A",
    ControlArea       = if(is.null(about)) "N/A" else about,
    NumberOfFires     = 1,
    FirstFireDate     = shape$fire_date,
    LastFireDate      = shape$fire_date,
    MinFireSize       = "N/A",
    WindowsCompleteOn = open))
  sev_meta_write(sev_meta_layer(meta, layer, sev_base_index(task)), path)
}


# Severity minus the median change of the control, as separate rasters
sev_monitor_adjust <- function(files, indicators, about, config){

  out <- list()
  for(k in which(files$area == "burned" & files$layer %in% indicators)){

    ctl <- files$path[files$area == "control" & files$layer == files$layer[k] & files$month == files$month[k]]
    new <- sub(paste0("_", files$layer[k], "_"), paste0("_", files$layer[k], "adjusted_"), files$path[k], fixed = TRUE)

    if(!file.exists(new)){
      mid <- stats::median(terra::values(terra::rast(ctl)), na.rm = TRUE)
      if(is.na(mid)) next   # a control without data cannot adjust anything
      terra::writeRaster(round(terra::rast(files$path[k]) - mid), new, datatype = "INT4S", overwrite = TRUE,
                         gdal = c("COMPRESS=DEFLATE", "PREDICTOR=2"))
      old <- paste0(files$path[k], ".meta.csv")
      if(file.exists(old)){
        meta <- read.csv(old, colClasses = "character", na.strings = NULL, fileEncoding = "UTF-8")
        sev_meta_write(sev_meta_fill(sev_meta_current(meta, config), list(
          ControlArea      = about,
          ProductType      = "Severity of one fire over time, minus the median of the control",
          OtherCorrections = paste("Median of the control subtracted:", mid / 10000))), new)
      }
    }
    row <- files[k, ]
    row$area <- "adjusted"
    row$path <- new
    out[[length(out) + 1]] <- row
  }
  return(do.call(rbind, out))
}


## ----------------------------------------------------------------------------------- ##
## GET AN IMAGE DIRECTLY ----
## ----------------------------------------------------------------------------------- ##


# Calculate an image and get it at once, without an export. Large areas are divided in
# tiles, also when Earth Engine says that a tile is too large.
sev_get_image <- function(image, extent, crs, resolution, dir, maxMB = 30){

  image <- image$unmask(SEV_NODATA, FALSE)$toInt32()
  bands <- unlist(image$bandNames()$getInfo())

  get <- function(e, name){

    size <- c(e[["xmax"]] - e[["xmin"]], e[["ymax"]] - e[["ymin"]]) / resolution
    res  <- if(prod(size) * length(bands) * 4 > maxMB * 1e6 || any(size > 8000)) "large" else {
      path <- file.path(dir, paste0(name, ".tif"))
      tryCatch({ sev_ee_pixels(image, e, crs, resolution, path); path }, error = function(err) err)
    }

    if(is.character(res) && res != "large") return(res)

    large <- identical(res, "large") ||
      grepl("too complex|memory|timed out|too large|must be less than", conditionMessage(res), ignore.case = TRUE)
    if(!large || max(size) < 64) stop(res)

    # Divide along the longest side, in whole pixels
    a <- b <- e
    if(size[1] >= size[2]){
      a[["xmax"]] <- b[["xmin"]] <- e[["xmin"]] + floor(size[1] / 2) * resolution
    }else{
      a[["ymax"]] <- b[["ymin"]] <- e[["ymin"]] + floor(size[2] / 2) * resolution
    }
    c(get(a, paste0(name, "a")), get(b, paste0(name, "b")))
  }

  files <- get(as.list(extent), "tile")
  out   <- if(length(files) == 1) terra::rast(files) else terra::merge(terra::sprc(lapply(files, terra::rast)))
  names(out) <- bands
  return(out)
}


# One tile, saved as GeoTIFF
sev_ee_pixels <- function(image, extent, crs, resolution, path){

  grid <- list(
    dimensions = list(width  = as.integer(round((extent$xmax - extent$xmin) / resolution)),
                      height = as.integer(round((extent$ymax - extent$ymin) / resolution))),
    affineTransform = list(scaleX = resolution, shearX = 0, translateX = extent$xmin,
                           shearY = 0, scaleY = -resolution, translateY = extent$ymax))

  crs <- sev_crs_gee(crs)
  grid[[if(grepl("^EPSG:", crs)) "crsCode" else "crsWkt"]] <- crs

  bytes <- ee$data$computePixels(list(expression = image, fileFormat = "GEO_TIFF", grid = grid))
  writeBin(as.raw(bytes), path)

  r <- terra::rast(path)
  if(is.na(terra::NAflag(r)[1])){
    # The tile has no label for missing data: write it
    terra::NAflag(r) <- SEV_NODATA
    r <- r + 0
    unlink(path)
    terra::writeRaster(r, path, datatype = "INT4S", overwrite = TRUE)
  }
  return(path)
}


## ----------------------------------------------------------------------------------- ##
## METRICS AND PLOTS ----
## ----------------------------------------------------------------------------------- ##


sev_check_classes <- function(classes, indicators){
  if(is.null(classes)) return(NULL)
  if(!is.list(classes)){
    if(length(indicators) > 1){
      stop("With several indicators, classes must be a list named with the indicators.", call. = FALSE)
    }
    classes <- stats::setNames(list(classes), indicators)
  }
  ok <- vapply(classes, function(x) is.numeric(x) && !anyNA(x) && !is.unsorted(x, strictly = TRUE), logical(1))
  if(!all(ok) || !all(names(classes) %in% indicators)){
    stop("classes must be increasing numbers for the indicators in use.", call. = FALSE)
  }
  return(classes)
}


# Metrics of all files of one fire, from the rasters on this computer
sev_monitor_stats <- function(files, areas, classes, resolution){

  files <- files[!(files$layer %in% c("NPRE", "NPOST")) & files$area != "adjusted", ]

  out <- lapply(seq_len(nrow(files)), function(k){

    f     <- files[k, ]
    r     <- terra::rast(f$path)
    v     <- terra::values(r)[, 1] / 10000
    v     <- v[!is.na(v)]
    q     <- stats::quantile(v, c(0.10, 0.25, 0.50, 0.75, 0.90), names = FALSE)
    shape <- terra::project(terra::vect(areas[[f$area]]), terra::crs(r))
    total <- sum(terra::values(terra::rasterize(shape, r, touches = FALSE)), na.rm = TRUE)

    row <- data.frame(month = f$month, start = f$start, end = f$end, area = f$area, layer = f$layer,
                      mean = if(length(v) > 0) mean(v) else NA, median = q[3], sd = stats::sd(v),
                      p10 = q[1], p25 = q[2], p75 = q[4], p90 = q[5], n = length(v),
                      valid = if(total > 0) min(length(v) / total, 1) else NA)

    limits <- classes[[f$layer]]
    if(!is.null(classes)){
      n     <- max(lengths(classes)) + 1
      count <- rep(NA_real_, n)
      if(!is.null(limits)){
        count[seq_len(length(limits) + 1)] <- tabulate(findInterval(v, limits) + 1, length(limits) + 1)
      }
      row[paste0("class", seq_len(n), "_ha")] <- as.list(count * resolution^2 / 10000)
    }
    row
  })
  out <- do.call(rbind, out)

  if("control" %in% out$area){
    ctl <- out[out$area == "control", ]
    mid <- ctl$median[match(paste(out$month, out$layer), paste(ctl$month, ctl$layer))]
    out$controlMedian <- ifelse(out$area == "burned", mid, NA)
    out$adjMean       <- out$mean - out$controlMedian
    out$adjMedian     <- out$median - out$controlMedian
  }
  rownames(out) <- NULL
  return(out)
}


#' Plot severity after a fire
#'
#' Shows the median of each period, with the range between the 25th and 75th percentiles,
#' for the burned area and the control.
#'
#' @param x Result of [sev_monitor_fire()] with `stats = TRUE`.
#' @param layer Indicator to show, or `"POST"` for the spectral index after the fire. By
#' default, the first indicator.
#' @param fire Fire to show, if there are several. By default, the first.
#' @param ... Other arguments of [plot()].
#'
#' @return The values in the plot, invisibly.
#'
#' @examples
#' \dontrun{
#' m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 24, stats = TRUE,
#'                       control = sev_control_ring())
#' sev_plot_monitor(m)
#' }
#'
#' @export
#'

sev_plot_monitor <- function(x, layer = NULL, fire = NULL, ...){

  if(!inherits(x, "sev_monitor") || is.null(x$stats)){
    stop("Use sev_monitor_fire() with stats = TRUE.", call. = FALSE)
  }
  tab  <- x$stats
  fire <- if(is.null(fire)) tab$fire_id[1] else as.character(fire)
  if(is.null(layer)) layer <- setdiff(tab$layer, c("PRE", "POST"))[1]
  tab  <- tab[tab$fire_id == fire & tab$layer == layer & tab$n > 0, ]
  if(nrow(tab) == 0) stop("There are no values of ", layer, " for fire ", fire, ".", call. = FALSE)

  color <- c(burned = "#B5451B", control = "#2A6FBB")
  lim   <- range(tab$p25, tab$p75, if(layer %in% c("PRE", "POST")) NULL else 0)
  if(length(unique(tab$area)) > 1) lim[2] <- lim[2] + 0.2 * diff(lim)   # room for the legend
  args  <- utils::modifyList(list(
    x = range(tab$month), y = lim, type = "n",
    xlab = "Months after the fire", ylab = layer, main = paste("Fire", fire), xaxt = "n", las = 1, bty = "l"), list(...))
  do.call(graphics::plot, args)
  graphics::axis(1, at = unique(tab$month))
  if(!(layer %in% c("PRE", "POST"))) graphics::abline(h = 0, col = "grey70", lty = 3)

  for(a in intersect(names(color), tab$area)){
    t <- tab[tab$area == a, ]
    t <- t[order(t$month), ]
    graphics::polygon(c(t$month, rev(t$month)), c(t$p25, rev(t$p75)), border = NA, col = grDevices::adjustcolor(color[[a]], 0.2))
    graphics::lines(t$month, t$median, type = "b", pch = 19, lwd = 2, col = color[[a]])
  }
  if(length(unique(tab$area)) > 1){
    graphics::legend("top", names(color), col = color, lwd = 2, pch = 19, bty = "n", horiz = TRUE)
  }
  return(invisible(tab))
}
