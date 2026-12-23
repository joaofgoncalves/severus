

#' Convert Zeros to NA in Raster
#'
#' This function reads a raster file, converts all zero values to NA (missing values),
#' and optionally writes the modified raster to the same file.
#'
#' Only for files made before version v03, where zero meant "no data". In newer products
#' zero is a valid value, and this function would remove it.
#'
#' @param rstPath A character string representing the path to the raster file.
#' @param writeRast A logical value indicating whether to write the modified raster
#' to the same file. Default is TRUE.
#' @param COG Make Cloud optimized GeoTIFF? (default: FALSE)
#' @param ... Additional arguments to be passed to the writeRaster function if
#' writeRast is TRUE.
#' @return The modified raster.
#' @export
#'

sev_raster_zeros_to_na <- function(rstPath, writeRast=TRUE, COG=FALSE, ...) {

  # Read the raster file
  rst <- terra::rast(rstPath)

  # Convert all zeros to NA
  rst[rst == 0] <- NA

  if(writeRast){

    # Add overviews?
    if(COG){

      terra::writeRaster(rst, rstPath, overwrite=TRUE,
                         gdal = c("TILED=YES", "COMPRESS=LZW"), ...)

      sf::gdal_addo(rstPath)

    }else{

      terra::writeRaster(rst, rstPath, overwrite=TRUE,
                         gdal = c("COMPRESS=LZW"), ...)
    }
  }

  if(!writeRast){
    return(rst)
  }

  # Return the raster object
  return(terra::rast(rstPath))
}


#' Project a raster to another coordinate reference system
#'
#' Projects a raster, or a raster file, to any coordinate reference system. When the
#' input is a product file, the EPSG code in its name is replaced by the new one.
#'
#' @param x A raster object or the path to a raster file.
#' @param crs EPSG code of the new coordinate reference system, or any other that
#' [sf::st_crs()] reads, such as WKT or PROJ text. Without an EPSG code, `outPath` is needed
#' to write a file.
#' @param writeData Write the projected raster to a new file? Default is TRUE.
#' @param outPath Path of the new file. If `NULL` and `x` is a product file, the name
#' is made from it. Ignored if writeData is FALSE.
#' @param COG Make Cloud optimized GeoTIFF? (default: FALSE)
#' @param ... Additional arguments for [terra::project()], such as `method`. Use
#' `method = "near"` to keep the original pixel values.
#'
#' @return The projected raster.
#'
#' @examples
#' r <- terra::rast(terra::ext(500000, 500300, 4000000, 4000300), resolution = 30,
#'                  crs = "EPSG:32755", vals = 1:100)
#' sev_project(r, crs = 3577, writeData = FALSE, method = "near")
#'
#' @export
#'

sev_project <- function(x, crs, writeData=TRUE, outPath=NULL, COG=FALSE, ...) {

  isCode  <- length(crs) == 1 && grepl("^(EPSG:)?[0-9]+$", crs, ignore.case = TRUE)
  crsCode <- if(isCode) sev_check_crs(crs)
  target  <- if(isCode) paste0("EPSG:", crsCode) else sf::st_crs(crs)$wkt
  if(is.na(target)) stop("The coordinate reference system could not be read.", call. = FALSE)

  if(is.character(x)){
    filePath <- x
    x <- terra::rast(x)

    if(writeData && is.null(outPath)){

      if(!isCode) stop("Set outPath: this coordinate reference system has no EPSG code for the file name.", call. = FALSE)

      # Replace the CRS code in the file name by the new one
      outPath <- sev_replace_crs_code(filePath,
                                      from = terra::crs(x, describe = TRUE)$code,
                                      to   = crsCode)
      if(outPath == filePath){
        stop("Could not make a new name from ", basename(filePath), ". Set outPath.")
      }
    }
  }else{
    if(writeData && is.null(outPath)){
      stop("outPath cannot be null")
    }
  }

  # Transform the raster to the target coordinate reference system
  if(writeData){

    rst <- terra::project(x,
                          target,
                          res=terra::res(x)[1],
                          overwrite=TRUE,
                          filename=outPath,
                          gdal = c(if(COG) "TILED=YES", "COMPRESS=LZW"), ...)

    # Add overviews?
    if(COG){
      sf::gdal_addo(outPath)
    }

  }else{
    rst <- terra::project(x, target, res=terra::res(x)[1], ...)
  }

  # Return the new raster object
  return(rst)
}
