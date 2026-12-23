
## ----------------------------------------------------------------------------------- ##
## FIRES AND BATCHES ----
## ----------------------------------------------------------------------------------- ##


#' List the fires of a collection
#'
#' Gets the identifier, ignition date, area and limits of each fire from Google Earth
#' Engine. The limits are in the coordinate system of the product.
#'
#' @param fires An `ee.FeatureCollection`, from [sev_fires_filter()].
#' @param crs Coordinate system of the limits: EPSG code or WKT.
#'
#' @return A data frame with one row per fire: `id` (the number that Earth Engine uses),
#' `fireDate`, `areaHa`, `xmin`, `ymin`, `xmax`, `ymax`, and `fireID`, the identifier in the
#' dataset.
#'
#' @export
#'

sev_fires_table <- function(fires, crs){

  proj <- ee$Projection(sev_crs_gee(crs))

  # Limits of each fire, as numbers
  info <- fires$map(ee_utils_pyfunc(function(f){
    f    <- ee$Feature(f)
    ring <- ee$List(f$geometry()$bounds(ee$ErrorMargin(10), proj)$coordinates()$get(0))
    ll   <- ee$List(ring$get(0))
    ur   <- ee$List(ring$get(2))
    ee$Feature(NULL, list(
      id = f$get("system:index"), date = f$get("fire_date"), area = f$get("area_ha"),
      xmin = ll$get(0), ymin = ll$get(1), xmax = ur$get(0), ymax = ur$get(1),
      fireID = ee$String(ee$List(list(f$get("fire_id"), f$get("system:index")))$reduce(ee$Reducer$firstNonNull()))))
  }))

  cols <- c("id", "date", "area", "xmin", "ymin", "xmax", "ymax", "fireID")

  # Earth Engine returns at most 5000 features at a time
  n    <- fires$size()$getInfo()
  page <- 5000L
  out  <- lapply(seq_len(ceiling(n / page)), function(i){
    part <- ee$FeatureCollection(info$toList(page, as.integer((i - 1) * page)))
    vals <- part$reduceColumns(ee$Reducer$toList()$`repeat`(length(cols)), as.list(cols))
    sev_fires_frame(vals$get("list")$getInfo())
  })

  if(length(out) == 0){
    return(sev_fires_frame(rep(list(list()), length(cols))))
  }
  return(do.call(rbind, out))
}


# Dates of an asset are used as they are written, so another format must be described
sev_check_date_text <- function(x){

  x   <- x[!is.na(x) & x != ""]
  bad <- x[!grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", x)]
  if(length(bad) == 0) return(invisible(TRUE))

  format <- sev_guess_dates(bad)$format
  stop("Ignition dates are not written as YYYY-MM-DD, for example \"", bad[1], "\". Set dateFormat in sev_dataset()",
       if(nzchar(format)) paste0(", here \"", format, "\""), ".", call. = FALSE)
}


sev_fires_frame <- function(x){
  num  <- function(v) as.numeric(unlist(v))
  date <- substr(as.character(unlist(x[[2]])), 1, 10)
  sev_check_date_text(date)
  data.frame(id       = as.character(unlist(x[[1]])),
             fireDate = as.Date(date),
             areaHa   = num(x[[3]]),
             xmin = num(x[[4]]), ymin = num(x[[5]]),
             xmax = num(x[[6]]), ymax = num(x[[7]]),
             fireID = as.character(unlist(x[[8]])))
}


# Fires with a usable polygon and date. Some datasets have broken polygons, which have no
# limits and would be part of every region.
sev_fires_usable <- function(fireTable){
  box <- as.matrix(fireTable[c("xmin", "ymin", "xmax", "ymax", "areaHa")])
  rowSums(!is.finite(box)) == 0 & !is.na(fireTable$fireDate) & fireTable$areaHa > 0
}


# Area to export for a set of fires, in whole pixels and with one more on each side
sev_fires_extent <- function(fireTable, resolution){
  c(xmin = floor(min(fireTable$xmin) / resolution) * resolution - resolution,
    ymin = floor(min(fireTable$ymin) / resolution) * resolution - resolution,
    xmax = ceiling(max(fireTable$xmax) / resolution) * resolution + resolution,
    ymax = ceiling(max(fireTable$ymax) / resolution) * resolution + resolution)
}


#' Split fires into batches
#'
#' Groups fires that are close together, so each group can be calculated and exported
#' on its own. Only the location is used: the ignition date of each fire is kept and
#' fires of any date can be in the same batch.
#'
#' @param fireTable A data frame from [sev_fires_table()].
#' @param maxFires Most fires in a batch.
#' @param maxWidth Largest width and height of a batch, in the units of the coordinate
#' system (metres). A fire that is larger gets its own batch.
#'
#' @return Whole numbers: the batch of each fire.
#'
#' @details
#' The area is split in two at the middle of its longest side, as many times as needed.
#' Fires that are close together stay in the same batch.
#'
#' @examples
#' fires <- data.frame(xmin = c(0, 100, 90000), ymin = 0, xmax = c(50, 150, 90050), ymax = 50)
#' sev_fires_batch(fires, maxFires = 2)
#'
#' @export
#'

sev_fires_batch <- function(fireTable, maxFires = 50, maxWidth = 150000){

  if(!is.numeric(maxFires) || maxFires < 1 || !is.numeric(maxWidth) || maxWidth <= 0){
    stop("maxFires and maxWidth must be positive.")
  }

  x <- (fireTable$xmin + fireTable$xmax) / 2
  y <- (fireTable$ymin + fireTable$ymax) / 2

  batch <- integer(nrow(fireTable))
  queue <- list(seq_len(nrow(fireTable)))
  n     <- 0L

  while(length(queue) > 0){

    idx   <- queue[[1]]
    queue <- queue[-1]
    if(length(idx) == 0) next

    width  <- max(fireTable$xmax[idx]) - min(fireTable$xmin[idx])
    height <- max(fireTable$ymax[idx]) - min(fireTable$ymin[idx])

    if(length(idx) == 1 || (length(idx) <= maxFires && max(width, height) <= maxWidth)){
      n <- n + 1L
      batch[idx] <- n
      next
    }

    # Split at the middle of the longest side, so fires that are close stay together
    pos  <- if(width >= height) x[idx] else y[idx]
    half <- pos <= mean(range(pos))

    # All in the same place: split by number
    if(all(half)) half <- seq_along(idx) <= length(idx) %/% 2

    queue <- c(list(idx[half], idx[!half]), queue)
  }

  return(batch)
}


# Keep only some fires of a collection
sev_fires_subset <- function(fires, ids){
  fires$filter(ee$Filter$inList("system:index", as.list(as.character(ids))))
}


## ----------------------------------------------------------------------------------- ##
## JOIN BATCHES ----
## ----------------------------------------------------------------------------------- ##


#' Join batches into products
#'
#' Joins the files of all batches and saves each layer in its own file. Where fires of
#' two batches overlap, the most recent one is kept, as inside each batch.
#'
#' @param files Paths of the files exported for the batches.
#' @param outPaths Paths of the new files, named with the layers to save: severity
#' indicators, `DATE`, `NPRE` or `NPOST`.
#' @param COG Add tiles and overviews for faster display? (default: FALSE)
#'
#' @return `outPaths`, invisibly.
#'
#' @export
#'

sev_merge_batches <- function(files, outPaths, COG = FALSE){

  if(is.null(names(outPaths)) || any(names(outPaths) == "")){
    stop("outPaths must be named with the layers to save.")
  }

  rst <- lapply(files, terra::rast)

  missing <- setdiff(names(outPaths), names(rst[[1]]))
  if(length(missing) > 0){
    stop("The files do not have the layers: ", paste(missing, collapse = ", "))
  }

  # Remove pixels that a more recent fire of another batch also has. When the dates
  # are the same, the first batch is kept.
  if(length(rst) > 1){
    pairs <- utils::combn(length(rst), 2)
    exts  <- lapply(rst, function(r) as.vector(terra::ext(r)))
    for(k in seq_len(ncol(pairs))){
      i <- pairs[1, k]
      j <- pairs[2, k]
      a <- exts[[i]]
      b <- exts[[j]]
      if(a[1] >= b[2] || b[1] >= a[2] || a[3] >= b[4] || b[3] >= a[4]) next

      common <- terra::intersect(terra::ext(rst[[i]]), terra::ext(rst[[j]]))
      di     <- terra::crop(rst[[i]][["DATE"]], common)
      dj     <- terra::crop(rst[[j]][["DATE"]], common)
      both   <- !is.na(di) & !is.na(dj)
      if(!isTRUE(terra::global(both, "max", na.rm = TRUE)[1, 1] > 0)) next

      older <- function(r, drop){
        drop <- terra::extend(terra::ifel(drop, 1, NA), terra::ext(r))
        terra::mask(r, drop, inverse = TRUE)
      }
      rst[[i]] <- older(rst[[i]], both & dj > di)
      rst[[j]] <- older(rst[[j]], both & dj <= di)
    }
  }

  opts <- c("COMPRESS=DEFLATE", "PREDICTOR=2", if(COG) "TILED=YES", "BIGTIFF=IF_SAFER")

  for(layer in names(outPaths)){
    parts <- lapply(rst, function(r) r[[layer]])
    out   <- if(length(parts) == 1) parts[[1]] else terra::merge(terra::sprc(parts))
    names(out) <- layer
    terra::writeRaster(out, outPaths[[layer]], overwrite = TRUE, datatype = "INT4S",
                       gdal = opts)
    if(COG){
      sf::gdal_addo(outPaths[[layer]])
    }
  }
  return(invisible(outPaths))
}
