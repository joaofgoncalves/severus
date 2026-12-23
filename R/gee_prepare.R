
## ----------------------------------------------------------------------------------- ##
## SENTINEL-2 ----
## ----------------------------------------------------------------------------------- ##

#' Masks clouds and cirrus from Sentinel-2 imagery
#'
#' This function applies a cloud and cirrus mask to Sentinel-2 imagery based on the quality
#' assessment (QA) layer. It identifies cloud and cirrus pixels using specific bit masks and
#' creates a mask to remove those pixels from the image.
#'
#' @param img An Earth Engine image object representing Sentinel-2 imagery.
#' @param snow Also mask snow? Needs the scene classification of level 2 images.
#'
#' @return An Earth Engine image object with clouds and cirrus masked.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the quality assessment (QA) layer from the input image.
#'   \item Defines bit masks for cloud and cirrus (bits 10 and 11).
#'   \item Creates a mask by checking that both cloud and cirrus flags are set to zero,
#'   indicating clear conditions.
#'   \item Applies the mask to the input image using the \code{updateMask} function.
#' }
#'
#' @export
#'

# Works with L1 and L2!!
sev_mask_clouds_s2 <- function(img, snow = FALSE){

  # Select quality layer
  qa <- img$select("QA60")

  # Bits 10 and 11 are clouds and cirrus, respectively.
  cloudBitMask <- ee$Number(bitwShiftL(1L, 10L))  # 1 << 10
  cirrusBitMask <- ee$Number(bitwShiftL(1L, 11L)) # 1 << 11

  # Both flags should be set to zero, indicating clear conditions.
  mask <- ((qa$bitwiseAnd(cloudBitMask))$eq(0))$And(qa$bitwiseAnd(cirrusBitMask)$eq(0))

  if(snow){
    mask <- mask$And(img$select("SCL")$neq(11)) # 11 = snow or ice
  }

  return(ee$Image(img$updateMask(mask)))
}


#' Mask clouds in Sentinel-2 with Cloud Score+
#'
#' Keeps the pixels that Google's Cloud Score+ rates as clear. It covers all Sentinel-2
#' images since 2015, while the older QA60 band is incomplete from January 2022 to
#' February 2024: in most regions it marks clouds as clear.
#'
#' @param img An Earth Engine image from [sev_gee_collection()], with the `CS` band.
#' @param threshold Minimum score, from 0 (cloudy) to 1 (clear). Higher values remove
#' more haze and shadow, but also leave fewer images.
#' @param snow Also mask snow? Needs the scene classification of level 2 images.
#'
#' @return An Earth Engine image with the other pixels masked.
#'
#' @export
#'

sev_mask_clouds_s2cs <- function(img, threshold = 0.60, snow = FALSE){

  mask <- img$select("CS")$gte(threshold)

  if(snow){
    mask <- mask$And(img$select("SCL")$neq(11)) # 11 = snow or ice
  }

  return(ee$Image(img$updateMask(mask)))
}


#' Scales Sentinel-2 imagery data
#'
#' This function scales the pixel values of Sentinel-2 imagery by multiplying them
#' with a scaling factor of 0.0001. It is commonly used to convert the data from integer
#' format to floating-point format.
#'
#' @param img An Earth Engine image object representing Sentinel-2 imagery.
#'
#' @return An Earth Engine image object with scaled pixel values.
#'
#' @details
#' The function performs the following step:
#' \enumerate{
#'   \item Multiplies the pixel values of the input image by a scaling factor of 0.0001 using
#'   the \code{multiply} function.
#' }
#'
#' @export
#'

sev_scale_s2 <- function(img){
  return(ee$Image(img$multiply(0.0001)))
}


## ----------------------------------------------------------------------------------- ##
## LANDSAT MISSIONS ----
## ----------------------------------------------------------------------------------- ##


#' Masks clouds in Landsat 5 imagery
#'
#' This function applies a cloud mask to Landsat 5 imagery based on the quality
#' assessment (QA) layer. Clouds and cloud shadows are identified using specific bit
#' masks and are then masked out in the image.
#'
#' @param img An Earth Engine image object representing Landsat 5 imagery.
#' @param dilated Also mask the pixels next to clouds?
#' @param snow Also mask snow?
#'
#' @return An Earth Engine image object with clouds and cloud shadows masked out.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the quality assessment (QA) layer from the input image using
#'   the \code{select} function.
#'   \item Defines the cloud and cloud shadow bit masks using the \code{ee$Number}
#'   function and bitwise left shift operator (\code{\%<<\%}).
#'   \item Applies the cloud and cloud shadow masks by performing bitwise operations
#'   (\code{bitwiseAnd}) on the QA layer and checking if the corresponding bits are
#'   set to zero.
#'   \item Updates the image mask using the \code{updateMask} function, where pixels
#'   identified as clouds or cloud shadows are masked out.
#' }
#'
#' @export
#'

# Works with L1 and L2!!
sev_mask_clouds_lt5 <- function(img, dilated=TRUE, snow=FALSE){
  return(img$updateMask(sev_clear_lt(img, dilated=dilated, snow=snow)))
}


#' Masks clouds in Landsat-7 imagery
#'
#' This function applies a cloud mask to Landsat 7 imagery based on the quality
#' assessment (QA) layer. Clouds and cloud shadows are identified using specific
#' bit masks and are then masked out in the image.
#'
#' @param img An Earth Engine image object representing Landsat 7 imagery.
#' @param dilated Also mask the pixels next to clouds?
#' @param snow Also mask snow?
#'
#' @return An Earth Engine image object with clouds and cloud shadows masked out.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the quality assessment (QA) layer from the input image using
#'   the \code{select} function.
#'   \item Defines the cloud and cloud shadow bit masks using the \code{ee$Number}
#'   function and bitwise left shift operator (\code{\%<<\%}).
#'   \item Applies the cloud and cloud shadow masks by performing bitwise operations
#'   (\code{bitwiseAnd}) on the QA layer and checking if the corresponding bits are
#'   set to zero.
#'   \item Updates the image mask using the \code{updateMask} function, where pixels
#'   identified as clouds or cloud shadows are masked out.
#' }
#'
#' @export
#'

sev_mask_clouds_lt7 <- function(img, dilated=TRUE, snow=FALSE){

  out <- img$updateMask(sev_clear_lt(img, dilated=dilated, snow=snow))

  # Keep the quality band as it was, so sev_fill_lt7() can tell gaps from clouds
  return(out$addBands(img$select("QA_PIXEL"), NULL, TRUE))
}


#' Masks clouds in Landsat 8 imagery
#'
#' This function applies a cloud mask to Landsat 8 imagery based on the quality
#' assessment (QA) layer. Clouds, cloud shadows, and cirrus clouds are identified
#' using specific bit masks and are then masked out in the image.
#'
#' @param img An Earth Engine image object representing Landsat 8 imagery.
#' @param dilated Also mask the pixels next to clouds?
#' @param snow Also mask snow?
#'
#' @return An Earth Engine image object with clouds, cloud shadows, and cirrus
#' clouds masked out.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the quality assessment (QA) layer from the input image using
#'   the \code{select} function.
#'   \item Defines the bit masks for cirrus clouds, clouds, and cloud shadows
#'   using the \code{ee$Number} function and bitwise left shift operator (\code{\%<<\%}).
#'   \item Applies the masks for cirrus clouds, clouds, and cloud shadows by
#'   performing bitwise operations (\code{bitwiseAnd}) on the QA layer and
#'   checking if the corresponding bits are set to zero.
#'   \item Updates the image mask using the \code{updateMask} function, where
#'   pixels identified as cirrus clouds, clouds, or cloud shadows are masked out.
#' }
#'
#' @export
#'

# Works with L1 and L2!!
sev_mask_clouds_lt8 <- function(img, dilated=TRUE, snow=FALSE){
  return(img$updateMask(sev_clear_lt(img, cirrus=TRUE, dilated=dilated, snow=snow)))
}


# Clear pixels in the Landsat quality band (the same bits in levels 1 and 2)
sev_clear_lt <- function(img, cirrus=FALSE, dilated=TRUE, snow=FALSE){

  # Bits: 1 dilated cloud, 2 cirrus, 3 cloud, 4 cloud shadow, 5 snow
  bits <- c(if(dilated) 1L, if(cirrus) 2L, 3L, 4L, if(snow) 5L)

  return(img$select("QA_PIXEL")$bitwiseAnd(sum(bitwShiftL(1L, bits)))$eq(0))
}


#' Masks clouds in Landsat 9 imagery
#'
#' This function applies a cloud mask to Landsat 9 imagery based on the quality
#' assessment (QA) layer. Clouds, cloud shadows, and cirrus clouds are identified
#' using specific bit masks and are then masked out in the image.
#'
#' @param img An Earth Engine image object representing Landsat 9 imagery.
#' @param dilated Also mask the pixels next to clouds?
#' @param snow Also mask snow?
#'
#' @return An Earth Engine image object with clouds, cloud shadows, and cirrus
#' clouds masked out.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the quality assessment (QA) layer from the input image using
#'   the \code{select} function.
#'   \item Defines the bit masks for cirrus clouds, clouds, and cloud shadows using
#'   the \code{ee$Number} function and bitwise left shift operator (\code{\%<<\%}).
#'   \item Applies the masks for cirrus clouds, clouds, and cloud shadows by performing
#'   bitwise operations (\code{bitwiseAnd}) on the QA layer and checking if the
#'   corresponding bits are set to zero.
#'   \item Updates the image mask using the \code{updateMask} function, where pixels
#'   identified as cirrus clouds, clouds, or cloud shadows are masked out.
#' }
#'
#' @export
#'

sev_mask_clouds_lt9 <- function(img, dilated=TRUE, snow=FALSE){
  return(sev_mask_clouds_lt8(img, dilated=dilated, snow=snow))
}


#' Scales Landsat TM surface reflectance imagery in GEE
#'
#' This function scales the surface reflectance bands of Landsat TM imagery to their
#' corresponding surface reflectance values using pre-defined scaling factors and
#' offsets. It applies the scaling to the optical bands (Blue, Green, Red, NIR, SWIR1, SWIR2)
#' and adds the scaled bands as new bands to the input image.
#'
#' @param img An Earth Engine image object representing Landsat TM surface reflectance imagery.
#'
#' @return An Earth Engine image object with the optical bands scaled to surface reflectance values.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the optical bands (Blue, Green, Red, NIR, SWIR1, SWIR2) from the input
#'   image using the \code{select} function.
#'   \item Scales the selected bands by multiplying them with a scaling factor (0.0000275)
#'   and subtracting an offset (-0.2) using the \code{multiply} and \code{add} functions.
#'   \item Adds the scaled bands as new bands to the input image using the \code{addBands}
#'   function.
#' }
#'
#' @export
#'

sev_scale_lt_tm_sr <- function(img){

  opticalBands = img$select(c("Blue", "Green",
                              "Red", "NIR", "SWIR1", "SWIR2"))$multiply(0.0000275)$add(-0.2)

  return(img$addBands(opticalBands, NULL, TRUE));
}


#' Scales Landsat OLI surface reflectance imagery
#'
#' This function scales the surface reflectance bands of Landsat OLI imagery to
#' their corresponding surface reflectance values using pre-defined scaling factors
#' and offsets. It applies the scaling to the optical bands (Coastal, Blue, Green, Red,
#' NIR, SWIR1, SWIR2) and adds the scaled bands as new bands to the input image.
#'
#' @param img An Earth Engine image object representing Landsat OLI surface reflectance
#' imagery.
#'
#' @return An Earth Engine image object with the optical bands scaled to surface
#' reflectance values.
#'
#' @details
#' The function performs the following steps:
#' \enumerate{
#'   \item Selects the optical bands (Coastal, Blue, Green, Red, NIR, SWIR1, SWIR2) from
#'   the input image using the \code{select} function.
#'   \item Scales the selected bands by multiplying them with a scaling factor (0.0000275)
#'   and subtracting an offset (-0.2) using the \code{multiply} and \code{add} functions.
#'   \item Adds the scaled bands as new bands to the input image using the \code{addBands}
#'   function.
#' }
#'
#' @export
#'

sev_scale_lt_oli_sr <- function(img){

  opticalBands = img$select(c("Coastal","Blue", "Green",
                              "Red", "NIR", "SWIR1", "SWIR2"))$multiply(0.0000275)$add(-0.2)

  return(img$addBands(opticalBands, NULL, TRUE));
}


#' Scales Landsat top-of-atmosphere (TOA) imagery (placeholder function)
#'
#' This function maintains the top-of-atmosphere (TOA) reflectance (placeholder function because values
#' area already scaled in this case)
#'
#' @param img An Earth Engine image object representing Landsat top-of-atmosphere (TOA) imagery.
#'
#' @return An Earth Engine image object with the TOA reflectance values
#'
#' @details
#' The function simply multiplies the input image by a scaling factor of 1 using the \code{multiply} function.
#' This operation retains the original TOA values of the image.
#'
#' @export
#'

sev_scale_lt_toa <- function(img){
  return(ee$Image(img$multiply(1)))
}


#' Fill the gaps of Landsat-7 images
#'
#' Since May 2003, Landsat-7 images have gaps between scan lines. This function fills
#' them with the mean of the pixels around. All other pixels keep their values, and
#' clouds stay masked.
#'
#' @param img An Earth Engine image after [sev_mask_clouds_lt7()].
#'
#' @return The image with its optical bands filled.
#'
#' @export
#'

sev_fill_lt7 <- function(img){

  bands  <- c('Blue', 'Green', 'Red', 'NIR', 'SWIR1', 'SWIR2')
  sr     <- img$select(bands)
  filled <- ee$Image$focal_mean(sr, 1, 'square', 'pixels', 8)

  # Gaps have no quality value, or are marked as fill (bit 0)
  qa   <- img$select("QA_PIXEL")
  gaps <- qa$unmask(1)$bitwiseAnd(1)$eq(1)

  out <- sr$unmask(filled)$updateMask(sr$select("NIR")$mask()$Or(gaps))
  return(ee$Image(out$copyProperties(img, list("system:time_start"))))
}

## ----------------------------------------------------------------------------------- ##
## MODIS/Terra/Aqua ----
## ----------------------------------------------------------------------------------- ##


#' Extracts bits from a numeric value using bitwise operations
#'
#' This function performs bitwise operations to extract a range of bits from a numeric value.
#' It can extract a single bit or a range of bits specified by the start and end positions.
#'
#' @param value A numeric value from which bits are to be extracted.
#' @param fromBit The starting bit position from which extraction should begin.
#' @param toBit (optional) The ending bit position at which extraction should stop.
#'              If not provided, extraction will be performed for a single bit at
#'              the \code{fromBit} position.
#'
#' @return A numeric value representing the extracted bits.
#'
#' @details
#' The function performs bitwise right shift and bitwise AND operations to extract the
#' desired bits from the input value. If only \code{fromBit} is provided, a single bit is
#' extracted. If both \code{fromBit} and \code{toBit} are provided, a range of bits is extracted,
#' inclusive of both positions. The extracted bits are returned as a numeric value.
#'
#' @examples
#' \dontrun{
#' # Bits 2 and 3 of a quality band
#' qa <- ee$Image("MODIS/061/MOD09A1/2024_01_01")$select("StateQA")
#' sev_bitwise_extract(qa, fromBit = 2, toBit = 3)
#' }
#'
#' @export
#'

sev_bitwise_extract <- function(value, fromBit, toBit = NULL) {

  if (is.null(toBit)) {
    toBit <- fromBit
  }

  maskSize <- ee$Number(1)$add(toBit)$subtract(fromBit)
  mask <- ee$Number(1)$leftShift(maskSize)$subtract(1)

  return(value$rightShift(fromBit)$bitwiseAnd(mask))
}


#' Masks clouds, cloud shadows, and cirrus in MOD09A1 imagery
#'
#' This function applies cloud, cloud shadow, and cirrus masks to MOD09A1 imagery
#' based on the StateQA band values. It extracts specific bits from the StateQA band
#' using the \code{sev_bitwise_extract} function and applies masks based on the extracted values.
#'
#' @param image An ee$Image object representing the MOD09A1 imagery.
#' @param snow Also mask snow?
#'
#' @return An ee$Image object with clouds, cloud shadows, and cirrus masked out.
#'
#' @details
#' The function applies masks to the input image using the StateQA band values. It extracts
#' specific bits from the StateQA band using the \code{sev_bitwise_extract} function and creates
#' masks based on the extracted values. Clouds, cloud shadows, and cirrus are masked out by setting
#' the corresponding pixels to \code{NA} (Not Available) in the output image.
#'
#'
#' @export
#'

sev_mask_clouds_mod09a1 <- function(image, snow=FALSE) {

  qa <- image$select("StateQA")

  cloudState <- sev_bitwise_extract(qa, 0, 1)
  cloudShadowState <- sev_bitwise_extract(qa, 2)
  cirrusState <- sev_bitwise_extract(qa, 8, 9)

  cloud  <- cloudState$eq(0)
  shadow <- cloudShadowState$eq(0)
  cirrus <- cirrusState$eq(0)
  mask   <- cloud$And(shadow)$And(cirrus)

  if(snow){
    mask <- mask$And(sev_bitwise_extract(qa, 12)$eq(0))
  }

  return(image$updateMask(mask))
}


#' Masks clouds in MOD13Q1 vegetation index imagery
#'
#' This function applies a cloud mask to MOD13Q1 vegetation index imagery based on
#' the SummaryQA band values.
#'
#' @param image An ee$Image object representing the MOD13Q1 vegetation index imagery.
#'
#' @return An ee$Image object with clouds masked out.
#'
#' @details
#' The function applies a mask to the input image using the SummaryQA band values.
#' It extracts specific bits from the SummaryQA band using the \code{sev_bitwise_extract}
#' function and creates a mask based on the extracted values. Cloudy pixels are masked out
#' by setting them to \code{NA} (Not Available) in the output image.
#'
#' @export
#'

sev_mask_clouds_mod13q1 <- function(image) {

  qa <- image$select("SummaryQA")

  goodQualityVI <- sev_bitwise_extract(qa, 0, 1)
  mask  <- goodQualityVI$eq(0)

  maskedImage <- image$updateMask(mask)

  return(maskedImage)
}


#' Scales the values of MODIS images
#'
#' This function scales the pixel values of an image in MOD format by multiplying
#' them with a scaling factor of 0.0001.
#'
#' @param img An `ee$Image` object representing the MOD-format image.
#'
#' @return An `ee$Image` object with scaled pixel values.
#'
#' @details
#' The function applies a scaling factor of 0.0001 to the pixel values of the input image.
#' This scaling is commonly used to convert MOD-format pixel values to their physical
#' measurement units.
#'
#' @export
#'

sev_scale_mod <- function(img){
  return(ee$Image(img$multiply(0.0001)))
}


## ----------------------------------------------------------------------------------- ##
## HLS AND VIIRS ----
## ----------------------------------------------------------------------------------- ##


#' Masks clouds in Harmonized Landsat Sentinel-2 (HLS) images
#'
#' Removes clouds and cloud shadows with the `Fmask` band, which is the same for the Landsat
#' (L30) and Sentinel-2 (S30) parts of HLS.
#'
#' @param img An Earth Engine image from [sev_gee_collection()], with the `QA` band.
#' @param dilated Also remove pixels next to clouds and shadows?
#' @param snow Also remove snow and ice?
#'
#' @return The image with clouds masked.
#'
#' @export
#'

sev_mask_clouds_hls <- function(img, dilated=TRUE, snow=FALSE){

  # Bits: 1 cloud, 2 next to cloud or shadow, 3 cloud shadow, 4 snow or ice
  bits <- c(1L, if(dilated) 2L, 3L, if(snow) 4L)

  return(img$updateMask(img$select("QA")$toInt()$bitwiseAnd(sum(bitwShiftL(1L, bits)))$eq(0)))
}


#' Masks clouds in VIIRS vegetation products
#'
#' Keeps the pixels that the band `pixel_reliability` rates from 0 (excellent) to 3
#' (marginal). Clouds, cloud shadows and snow are removed.
#'
#' @param img An Earth Engine image from [sev_gee_collection()], with the `QA` band.
#' @param dilated,snow Not used: these products always mask snow, and do not identify the
#' pixels next to clouds.
#'
#' @return The image with clouds masked.
#'
#' @details
#' Compared with Landsat 8 in four regions, pixels rated 0 to 3 were equally good, and
#' those rated as shadow, snow or cloud were worse.
#'
#' @export
#'

sev_mask_clouds_viirs <- function(img, dilated=TRUE, snow=FALSE){
  return(img$updateMask(img$select("QA")$lte(3)))
}
