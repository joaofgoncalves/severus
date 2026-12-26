
# Satellite spectral indices
#
# Author: Joao Goncalves
#

## ----------------------------------------------------------------------------------- ##
## ALL SATELLITE MISSIONS / GENERIC INDICES ----
## ----------------------------------------------------------------------------------- ##

#' Calculate Normalized Difference Vegetation Index (NDVI)
#'
#' Calculates the NDVI from an input image using the NIR (Near Infrared) and Red bands.
#'
#' @param img An input image containing NIR and Red bands.
#'
#' @return An image representing the NDVI.
#'
#' @details
#' This function calculates the NDVI (Normalized Difference Vegetation Index) by taking the difference
#' between the NIR and Red bands and normalizing it. The NDVI is a common index used to assess vegetation
#' health and density.
#'
#' The input image should contain the NIR and Red bands as specified in the function.
#' The output image will have a band named 'NDVI' and will inherit the properties of the input image.
#'
#' @examples
#' \dontrun{
#' # Load an image with NIR and Red bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate NDVI
#' ndvi <- sev_calc_ndvi(img)
#' }
#'
#' @export
#'

sev_calc_ndvi <- function(img) {
  out <- ee$Image$normalizedDifference(img, c('NIR', 'Red'))
  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename('NDVI')
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate Normalized Burn Ratio (NBR)
#'
#' Calculates the NBR from an input image using the NIR (Near Infrared) and SWIR2 (Shortwave Infrared 2) bands.
#'
#' @param img An input image containing NIR and SWIR2 bands.
#'
#' @return An image representing the NBR.
#'
#' @details
#' This function calculates the NBR (Normalized Burn Ratio) by taking the difference
#' between the NIR and SWIR2 bands and normalizing it. The NBR is commonly used to assess
#' burned area severity and vegetation recovery after wildfires.
#'
#' The input image should contain the NIR and SWIR2 bands as specified in the function.
#' The output image will have a band named 'NBR' and will inherit the properties of the input image.
#'
#' @examples
#' \dontrun{
#' # Load an image with NIR and SWIR2 bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate NBR
#' nbr <- sev_calc_nbr(img)
#' }
#'
#' @export
#'

sev_calc_nbr <- function(img) {
  out <- ee$Image$normalizedDifference(img, c('NIR', 'SWIR2'))
  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename('NBR')
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate Enhanced Vegetation Index (EVI)
#'
#' Calculates the EVI from an input image using the NIR (Near Infrared), Red, and Blue bands.
#'
#' @param img An input image containing NIR, Red, and Blue bands.
#'
#' @return An image representing the EVI.
#'
#' @details
#' This function calculates the Enhanced Vegetation Index (EVI) using the NIR, Red, and Blue bands.
#' The formula for EVI is: 2.5 ((NIR - Red) / (NIR + 6 Red - 7.5 Blue + 1)).
#'
#' The input image should contain the NIR, Red, and Blue bands as specified in the function.
#' The output image will have a band named 'EVI' and will inherit the properties of the input image.
#'
#' @examples
#' \dontrun{
#' # Load an image with NIR, Red, and Blue bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate EVI
#' evi <- sev_calc_evi(img)
#' }
#'
#' @export
#'

sev_calc_evi <- function(img){
  out <- ee$Image(img$expression(
    '2.5 * ((NIR - Red) / (NIR + 6 * Red - 7.5 * Blue + 1))',
    list(
      NIR = img$select('NIR'),
      Red = img$select('Red'),
      Blue = img$select('Blue')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("EVI")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate a novel Normalized Burn Ratio (NBR_SWIR)
#'
#' Calculates the Normalized Burn Ratio (NBR_SWIR) from an input image using the SWIR1 and SWIR2 bands.
#'
#' @param img An input image containing SWIR1 and SWIR2 bands.
#'
#' @return An image representing the NBR_SWIR index.
#'
#' @details
#' This function calculates the Normalized Burn Ratio (NBR_SWIR) using the SWIR1 and SWIR2 bands.
#' The formula for NBR_SWIR is: - ((SWIR2 - SWIR1 - 0.02) / (SWIR2 + SWIR1 + 0.1)).
#'
#' The input image should contain the SWIR1 and SWIR2 bands as specified in the function.
#' The output image will have a band named 'NBRSWIR' and will inherit the properties of the input image.
#'
#' Based on:
#' Sicong Liu , Yongjie Zheng , Michele Dalponte & Xiaohua Tong (2020) A
#' novel fire index-based burned area change detection approach using Landsat-8 OLI data,
#' European Journal of Remote Sensing, 53:1, 104-112, DOI: 10.1080/22797254.2020.1738900
#'
#' NOTE: THIS INDEX WAS ADJUSTED TO NEGATIVE FORM TO GIVE POSITIVE DELTAS HIGH SEVERITY
#' @examples
#' \dontrun{
#' # Load an image with SWIR1 and SWIR2 bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate NBR_SWIR
#' nbr_swir <- sev_calc_nbrswir(img)
#' }
#'
#' @export
#'


sev_calc_nbrswir <- function(img){

  out <- ee$Image(img$expression(
    '-1*((SWIR2 - SWIR1 - 0.02) / (SWIR2 + SWIR1 + 0.1))',
    list(
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("NBRSWIR")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate Mid-Infrared Burn Index (MIRBI)
#'
#' Calculates the Mid-Infrared Burn Index (MIRBI) from an input image using the SWIR1 and SWIR2 bands.
#'
#' @param img An input image containing SWIR1 and SWIR2 bands.
#'
#' @return An image representing the MIRBI.
#'
#' @details
#' This function calculates the Mid-Infrared Burn Index (MIRBI) using the SWIR1 and SWIR2 bands.
#' The formula for MIRBI is: -1 * (10 * SWIR2 - 9.8 * SWIR1 + 2).
#'
#' The input image should contain the SWIR1 and SWIR2 bands as specified in the function.
#' The output image will have a band named 'MIRBI' and will inherit the properties of the input image.
#'
#' Trigg, S., & Flasse, S. (2001). An evaluation of different
#' bi-spectral spaces for discriminating burned shrub-savannah. International Journal
#' of RemoteSensing, 22(13), 2641-2647. https://doi.org/10.1080/01431160110053185
#'
#' NOTE: THIS INDEX WAS ADJUSTED TO NEGATIVE FORM TO GIVE POSITIVE DELTAS HIGH SEVERITY
#'
#' @examples
#' \dontrun{
#' # Load an image with SWIR1 and SWIR2 bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate MIRBI
#' mirbi <- sev_calc_mirbi(img)
#' }
#'
#' @export
#'

sev_calc_mirbi <- function(img){

  out <- ee$Image(img$expression(
    '-1*(10 * SWIR2 - 9.8 * SWIR1 + 2)',
    list(
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("MIRBI")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate Char Soil Index (CSI)
#'
#' Calculates the Char Soil Index (CSI) from an input image using the NIR and SWIR2
#' bands.
#'
#' @param img An input image containing NIR and SWIR2 bands.
#'
#' @return An image representing the CSI.
#'
#' @details
#' This function calculates the Char Soil Index (CSI) using the NIR and SWIR2 bands.
#' The formula for CSI is: NIR / SWIR2.
#'
#' The input image should contain the NIR and SWIR2 bands as specified in the function.
#' The output image will have a band named 'CSI' and will inherit the properties of the
#' input image.
#'
#' Based on Smith et al. (2007).
#'
#' @examples
#' \dontrun{
#' # Load an image with NIR and SWIR2 bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate CSI
#' csi <- sev_calc_csi(img)
#' }
#'
#' @export
#'

sev_calc_csi <- function(img){

  out <- ee$Image(img$expression(
    'NIR / SWIR2',
    list(
      'NIR' = img$select('NIR'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("CSI")
  out <- out$copyProperties(img)
  return(out)
}


#' Adapted NBR+ (Normalized Burn Ratio Plus) that are not Sentinel-2
#'
#' Calculates the NBR+ (Normalized Burn Ratio Plus) from an input image using the SWIR2, NIR, Green,
#' and Blue bands. This function modifies the calculation to use the NIR band instead of the
#' Red edge-4 band used in the original index formulation.
#'
#' @param img An input image containing SWIR2, NIR, Green, and Blue bands.
#'
#' @return An image representing the NBR+.
#'
#' @details
#' This function calculates the NBR+ (Normalized Burn Ratio Plus) using the SWIR2, NIR, Green, and
#' Blue bands.
#' The formula for NBR+ is: -1 * ((SWIR2 - NIR - Green - Blue) / (SWIR2 + NIR + Green + Blue)).
#'
#' The input image should contain the SWIR2, NIR, Green, and Blue bands as specified in the function.
#' The output image will have a band named 'NBRP' and will inherit the properties of the input image.
#'
#' Please note that the NBR+ index was adjusted to a negative form to give positive deltas high severity.
#' The adjustment was made according to the paper by Alcaras (2022).
#'
#' @references
#' Alcaras, E., Costantino, D., Guastaferro, F., Parente, C., Pepe, M. 2022. "Normalized Burn
#' Ratio Plus (NBR+): A New Index for Sentinel-2 Imagery." Remote Sensing, 14(7), 1727.
#' \doi{10.3390/rs14071727}
#'
#' @examples
#' \dontrun{
#' # Load an image with SWIR2, NIR, Green, and Blue bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate NBR+
#' nbrp <- sev_calc_nbrp(img)
#' }
#'
#' @export

sev_calc_nbrp <- function(img){

  out <- ee$Image(img$expression(
    # Original formula
    # (B12 - B8A - B3 - B2) / (B12 + B8A + B3 + B2)
    '-1*((SWIR2 - NIR - GREEN - BLUE) / (SWIR2 + NIR + GREEN + BLUE))',
    list(
      'SWIR2' = img$select('SWIR2'),
      'NIR'   = img$select('NIR'),
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("NBRP")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate the Burned Area Index (BAI) for an image.
#'
#' This function calculates the Burned Area Index (BAI) for an image in Google Earth Engine (GEE).
#'
#' @param img The input image for which to calculate the BAI.
#' @return An image representing the calculated BAI with appropriate metadata.
#'
#' @details
#' The Burned Area Index (BAI) is a spectral index used to detect burned areas in remote sensing imagery.
#' It is calculated using the formula: -1 / ((0.1 - RED)^2 + (0.06 - NIR)^2),
#' where RED represents the red band values of the input image and NIR represents the near-infrared band values.
#' The BAI can be used to identify areas affected by fire and assess the severity of burn scars.
#'
#' NOTE: THIS INDEX WAS ADJUSTED TO NEGATIVE FORM TO GIVE POSITIVE DELTAS HIGH SEVERITY
#'
#'
#' @examples
#' \dontrun{
#' # Assuming 'image' is a valid GEE image object
#' bai_image <- sev_calc_bai(image)
#' }
#'
#' @export

sev_calc_bai <- function(img){

  out <- ee$Image(img$expression(
    '-1 / (pow(0.1 - RED,2) + pow(0.06 - NIR,2))',
    list(
      'RED' = img$select('Red'),
      'NIR'   = img$select('NIR')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("BAI")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate the Normalized Burn Ratio 2 (NBR2) for an image
#'
#' This function calculates the Normalized Burn Ratio 2 (NBR2) for an image in
#' Google Earth Engine (GEE).
#'
#' @param img The input image for which to calculate the NBR2.
#' @return An image representing the calculated NBR2 with appropriate metadata.
#'
#' @details
#' The Normalized Burn Ratio 2 (NBR2) is a spectral index commonly used in remote sensing
#' to assess burned areas and monitor post-fire effects.
#' It is calculated using the formula: (SWIR1 - SWIR2) / (SWIR1 + SWIR2),
#' where SWIR1 and SWIR2 represent the respective short-wave infrared band values of
#' the input image.
#' The NBR2 can help identify and quantify the severity and extent of burn scars, vegetation
#' recovery, and changes in land cover after a fire event.
#'
#'
#' @examples
#' \dontrun{
#' # Assuming 'image' is a valid GEE image object
#' nbr2_image <- sev_calc_nbr2(image)
#' }
#'
#' @export

sev_calc_nbr2 <- function(img){

  # Calculate the NBR2
  out <- ee$Image(img$expression(
    '(SWIR1 - SWIR2) / (SWIR1 + SWIR2)',
    list(
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("NBR2")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate the Global Environment Monitoring Index (GEMI) for an image.
#'
#' This function calculates the Global Environment Monitoring Index (GEMI) for an image in
#' Google Earth Engine (GEE).
#'
#' @param img The input image for which to calculate the GEMI.
#' @return An image representing the calculated GEMI with appropriate metadata.
#'
#' @details
#' The Global Environment Monitoring Index (GEMI) is a spectral index used to estimate the greenness and
#' vegetation conditions in remote sensing.
#'
#' It is calculated using the formula:
#' ((2.0((NIR  2.0)-(RED  2.0)) + 1.5NIR + 0.5RED) /
#' (NIR + RED + 0.5))(1.0 - 0.25((2.0  ((NIR  2.0) - (RED  2)) + 1.5  NIR + 0.5  RED) /
#' (NIR + RED + 0.5)))-((RED - 0.125)/(1 - RED)),
#'
#' where NIR and RED represent the respective near-infrared and red band values of the input image.
#'
#' The GEMI can provide information about vegetation health, chlorophyll content, and overall environmental
#' monitoring.
#'
#'
#' @examples
#' \dontrun{
#' # Assuming 'image' is a valid GEE image object
#' gemi_image <- sev_calc_gemi(image)
#' }
#'
#' @export

sev_calc_gemi <- function(img){

  # Calculate the Global Environment Monitoring Index (GEMI)
  out <- ee$Image(img$expression(
    '((2.0*((NIR ** 2.0)-(RED ** 2.0)) + 1.5*NIR + 0.5*RED)/(NIR + RED + 0.5))*(1.0 - 0.25*((2.0 * ((NIR ** 2.0) - (RED ** 2)) + 1.5 * NIR + 0.5 * RED)/(NIR + RED + 0.5)))-((RED - 0.125)/(1 - RED))',
    list(
      'NIR' = img$select('NIR'),
      'RED' = img$select('Red')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("GEMI")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate the Soil-Adjusted Vegetation Index (SAVI) for an image.
#'
#' This function calculates the Soil-Adjusted Vegetation Index (SAVI) for an image in
#' Google Earth Engine (GEE).
#'
#' @param img The input image for which to calculate the SAVI.
#' @return An image representing the calculated SAVI with appropriate metadata.
#'
#' @details
#' The Soil-Adjusted Vegetation Index (SAVI) is a vegetation index that adjusts the
#' standard NDVI (Normalized Difference Vegetation Index) by taking into account the
#' soil background reflectance. It is calculated using the formula:
#' (1 + L) * (NIR - RED) / (NIR + RED + L),
#'
#' where NIR and RED represent the respective near-infrared and red band values of the
#' input image, and L is a soil adjustment factor (typically set to 0.5).
#'
#' The SAVI is useful for vegetation analysis in areas with varying soil backgrounds
#' and can help minimize the influence of soil reflectance.
#'
#'
#' @examples
#' \dontrun{
#' # Assuming 'image' is a valid GEE image object
#' savi_image <- sev_calc_savi(image)
#' }
#'
#' @export

sev_calc_savi <- function(img){

  # Calculate the Soil-Adjusted Vegetation Index (SAVI)
  out <- ee$Image(img$expression(
    '(1 + L) * (NIR - RED) / (NIR + RED + L)',
    list(
      'NIR' = img$select('NIR'),
      'RED' = img$select('Red'),
      'L'   = ee$Image(0.5)
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("SAVI")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate the Modified Soil-Adjusted Vegetation Index (MSAVI) by Rogan and
#' Yool (2001) for an image.
#'
#' This function calculates the Modified Soil-Adjusted Vegetation Index (MSAVI)
#' by Rogan and Yool (2001) for an image in Google Earth Engine (GEE).
#'
#' @param img The input image for which to calculate the MSAVI.
#' @return An image representing the calculated MSAVI with appropriate metadata.
#'
#' @details
#' The Modified Soil-Adjusted Vegetation Index (MSAVI) by Rogan and Yool (2001)
#' is a modification of the Soil-Adjusted Vegetation Index (SAVI) that improves the
#' index's performance in areas with low vegetation cover.
#'
#' It is calculated using the formula:
#'
#' (2NIR + 1 - sqrt(pow((2NIR + 1), 2) - 8 * (NIR - RED))) / 2,
#'
#' where NIR and RED represent the respective near-infrared and red band values of
#' the input image.
#' The MSAVI is particularly useful for estimating vegetation greenness in sparse
#' vegetation areas.
#'
#'
#' @examples
#' \dontrun{
#' # Assuming 'image' is a valid GEE image object
#' msavi_image <- sev_calc_msavi(image)
#' }
#'
#' @export

sev_calc_msavi <- function(img){

  # Calculate the Modified Soil-Adjusted Vegetation Index (SAVI) by Rogan and Yool (2001)
  #
  out <- ee$Image(img$expression(
    '(2 * NIR + 1 - sqrt(pow((2 * NIR + 1), 2) - 8 * (NIR - RED))) / 2',
    list(
      'NIR' = img$select('NIR'),
      'RED' = img$select('Red')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("MSAVI")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate the Normalized Difference Water Index (NDWI) for an image.
#'
#' This function calculates the Normalized Difference Water Index (NDWI) for an
#' image in Google Earth Engine (GEE).
#'
#' @param img The input image for which to calculate the NDWI.
#' @return An image representing the calculated NDWI with appropriate metadata.
#'
#' @details
#' The Normalized Difference Water Index (NDWI) is a derived index used to estimate the
#' leaf water content at the canopy level. It is particularly useful for mapping water
#' bodies and assessing vegetation water stress. The NDWI is calculated using the formula:
#'
#' (NIR - SWIR1) / (NIR + SWIR1)
#'
#' where NIR and SWIR1 represent the respective near-infrared and shortwave infrared
#' band values of the input image.
#' Higher NDWI values indicate the presence of more water content, while lower values
#' indicate less water content.
#'
#' @references
#' Gao, B. 1996. "NDWI - A normalized difference water index for remote sensing of vegetation
#' liquid water from space." Remote Sensing of Environment, 58(3), 257-266.
#' \doi{10.1016/S0034-4257(96)00067-3}
#'
#' @examples
#' \dontrun{
#' # Assuming 'image' is a valid GEE image object
#' ndwi_image <- sev_calc_ndwi(image)
#' }
#'
#' @export

sev_calc_ndwi <- function(img){

  # Calculate the The Normalized Difference Water Index (NDWI) - a derived index
  # estimating the leaf water content at canopy level
  # Gao (1996)
  #
  out <- ee$Image(img$expression(
    '(NIR - SWIR1) / (NIR + SWIR1)',
    list(
      'NIR' = img$select('NIR'),
      'SWIR1' = img$select('SWIR1')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("NDWI")
  out <- out$copyProperties(img)
  return(out)
}


## ----------------------------------------------------------------------------------- ##
## SENTINEL-2 ----
## ----------------------------------------------------------------------------------- ##


#' Calculate NBR+ (Normalized Burn Ratio Plus) for Sentinel-2
#'
#' Calculates the NBR+ (Normalized Burn Ratio Plus) for Sentinel-2 images using the SWIR2,
#' RE4, Green, and Blue bands.
#'
#' @param img An input image containing SWIR2, RE4, Green, and Blue bands.
#'
#' @return An image representing the NBR+ for Sentinel-2.
#'
#' @details
#' This function calculates the NBR+ (Normalized Burn Ratio Plus) for Sentinel-2 images using
#' the SWIR2, RE4, Green, and Blue bands.
#' The formula for NBR+ is: -1 * ((SWIR2 - RE4 - Green - Blue) / (SWIR2 + RE4 + Green + Blue)).
#'
#' The input image should contain the SWIR2, RE4, Green, and Blue bands as specified in the function.
#' The output image will have a band named 'NBRP' and will inherit the properties of the input image.
#'
#' Note: Please note that the NBR+ index was adjusted to a negative form to give positive deltas high severity.
#' The adjustment was made according to the specified note.
#'
#' @references
#' Alcaras, E., Costantino, D., Guastaferro, F., Parente, C., Pepe, M. 2022. "Normalized Burn
#' Ratio Plus (NBR+): A New Index for Sentinel-2 Imagery." Remote Sensing, 14(7), 1727.
#' \doi{10.3390/rs14071727}
#'
#' @examples
#' \dontrun{
#' # Load an image with SWIR2, RE4, Green, and Blue bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate NBR+ for Sentinel-2
#' nbrp <- sev_calc_nbrp_s2(img)
#' }
#'
#' @export

sev_calc_nbrp_s2 <- function(img){

  out <- ee$Image(img$expression(
    # (B12 - B8A - B3 - B2) / (B12 + B8A + B3 + B2)
    '-1*((SWIR2 - RE4 - GREEN - BLUE) / (SWIR2 + RE4 + GREEN + BLUE))',
    list(
      'SWIR2' = img$select('SWIR2'),  # B12
      'RE4'   = img$select('RE4'),    # B8A
      'BLUE'  = img$select('Blue'),   # B2
      'GREEN' = img$select('Green')  # B3
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("NBRP")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTB (Tasseled Cap Transformation Brightness) for Sentinel-2
#'
#' Calculates the TCTB (Tasseled Cap Transformation Brightness) for Sentinel-2 images
#' using the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image representing the TCTB for Sentinel-2.
#'
#' @details
#' This function calculates the TCTB (Tasseled Cap Transformation Brightness) for Sentinel-2
#' images using the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#' The formula for TCTB is: (BLUE x 0.351) + (GREEN x 0.3813) + (RED x 0.3437) + (NIR x 0.7196) +
#' (SWIR1 x 0.2396) + (SWIR2 x 0.1949).
#'
#' The input image should contain the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands as specified in the function.
#' The output image will have a band named 'TCTB' and will inherit the properties of the input image.
#'
#' @examples
#' \dontrun{
#' # Load an image with Blue, Green, Red, NIR, SWIR1, and SWIR2 bands
#' img <- ee$Image('path/to/image')
#'
#' # Calculate TCTB for Sentinel-2
#' tctb <- sev_calc_tctb_s2(img)
#' }
#'
#' @export

sev_calc_tctb_s2 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.351) + (GREEN * 0.3813) + (RED * 0.3437) + (NIR * 0.7196) + (SWIR1 * 0.2396) + (SWIR2 * 0.1949)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTB")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTG (Tasseled Cap Transformation Greenness) for Sentinel-2
#'
#' Calculates the TCTG (Tasseled Cap Transformation Greenness) for Sentinel-2 images using the
#' Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTG values.
#'
#' @details The TCTG is calculated using the following formula:
#' \deqn{TCTG = (BLUE \times -0.3599) + (GREEN \times -0.3533) + (RED \times -0.4734) +
#' (NIR \times 0.6633) + (SWIR1 \times 0.0087) + (SWIR2 \times -0.2856)}
#'
#'
#' @examples
#' \dontrun{
#' # Load a Sentinel-2 image
#' image <- ee$Image('COPERNICUS/S2_SR/20210901T184201_20210901T184205_T18TVJ')
#'
#' # Calculate TCTG
#' tctg <- sev_calc_tctg_s2(image)
#' }
#'
#' @export

sev_calc_tctg_s2 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * -0.3599) + (GREEN * -0.3533) + (RED * -0.4734) + (NIR * 0.6633) + (SWIR1 * 0.0087) + (SWIR2 * -0.2856)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTG")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTW (Tasseled Cap Transformation Wetness) for Sentinel-2
#'
#' Calculates the TCTW (Tasseled Cap Transformation Wetness) for Sentinel-2 images using the Blue,
#' Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTW values.
#'
#' @details The TCTW is calculated using the following formula:
#' \deqn{TCTW = (BLUE \times 0.2578) + (GREEN \times 0.2305) +
#' (RED \times 0.0883) + (NIR \times 0.1071) +
#' (SWIR1 \times -0.7611) + (SWIR2 \times -0.5308)}
#'
#'
#' @export
#'

sev_calc_tctw_s2 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.2578) + (GREEN * 0.2305) + (RED * 0.0883) + (NIR * 0.1071) + (SWIR1 * -0.7611) + (SWIR2 * -0.5308)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTW")
  out <- out$copyProperties(img)
  return(out)
}

## ----------------------------------------------------------------------------------- ##
## LANDSAT MISSIONS ----
## ----------------------------------------------------------------------------------- ##

## Landsat-5 ----

#' Calculate TCTB (Tasseled Cap Transformation Brightness) for Landsat-5
#'
#' Calculates the TCTB (Tasseled Cap Transformation Brightness) for Landsat-5 images using
#' the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTB values.
#'
#' @details The TCTB is calculated using the formula described in the references.
#'
#' @export
#'

sev_calc_tctb_l5 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.2043) + (GREEN * 0.4158) + (RED * 0.5524) + (NIR * 0.5741) + (SWIR1 * 0.3124) + (SWIR2 * 0.2303)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTB")
  out <- out$copyProperties(img)
  return(out)
}

#' Calculate TCTG (Tasseled Cap Transformation Greenness) for Landsat-5
#'
#' Calculates the TCTG (Tasseled Cap Transformation Greenness) for Landsat-5 images using
#' the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTG values.
#'
#' @details The TCTG is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctg_l5 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * -0.1603) + (GREEN * -0.2819) + (RED * -0.4934) + (NIR * 0.7940) + (SWIR1 * -0.0002) + (SWIR2 * -0.1446)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTG")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTW (Tasseled Cap Transformation Wetness) for Landsat-5
#'
#' Calculates the TCTW (Tasseled Cap Transformation Wetness) for Landsat-5 images using the
#' Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTW values.
#'
#' @details The TCTW is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctw_l5 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.0315) + (GREEN * 0.2021) + (RED * 0.3102) + (NIR * 0.1594) + (SWIR1 * -0.6806) + (SWIR2 * -0.6109)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTW")
  out <- out$copyProperties(img)
  return(out)
}


## Landsat-7 ----


#' Calculate TCTB (Tasseled Cap Transformation Brightness) for Landsat-7
#'
#' Calculates the TCTB (Tasseled Cap Transformation Brightness) for Landsat-7 images using the
#' Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTB values.
#'
#' @details The TCTB is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctb_l7 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.3561) + (GREEN * 0.3972) + (RED * 0.3904) + (NIR * 0.6966) + (SWIR1 * 0.2286) + (SWIR2 * 0.1596)',
      list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTB")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTG (Tasseled Cap Transformation Greenness) for Landsat-7
#'
#' Calculates the TCTG (Tasseled Cap Transformation Greenness) for Landsat-7 images using the
#' Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTG values.
#'
#' @details The TCTG is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctg_l7 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * -0.3344) + (GREEN * -0.3544) + (RED * -0.4556) + (NIR * 0.6966) + (SWIR1 * -0.0242) + (SWIR2 * -0.2630)',
      list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTG")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTW (Tasseled Cap Transformation Wetness) for Landsat-7
#'
#' Calculates the TCTW (Tasseled Cap Transformation Wetness) for Landsat-7 images using the
#' Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTW values.
#'
#' @details The TCTW is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctw_l7 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.2626) + (GREEN * 0.2141) + (RED * 0.0926) + (NIR * 0.0656) + (SWIR1 * -0.7629) + (SWIR2 * -0.5388)',
      list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTW")
  out <- out$copyProperties(img)
  return(out)
}


## Landsat-8/9 ----

#' Calculate TCTB (Tasseled Cap Transformation Brightness) for Landsat-8 and 9
#'
#' Calculates the TCTB (Tasseled Cap Transformation Brightness) for Landsat-8/9 images using
#' the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTB values.
#'
#' @details The TCTB is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctb_l8 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.3029) + (GREEN * 0.2786) + (RED * 0.4733) + (NIR * 0.5599) + (SWIR1 * 0.508) + (SWIR2 * 0.1872)',

    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTB")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTG (Tasseled Cap Transformation Greenness) for Landsat-8 and 9
#'
#' Calculates the TCTG (Tasseled Cap Transformation Greenness) for Landsat-8/9 images using the
#' Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTG values.
#'
#' @details The TCTG is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctg_l8 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * -0.2941) + (GREEN * -0.243) + (RED * -0.5424) + (NIR * 0.7276) + (SWIR1 * 0.0713) + (SWIR2 * -0.1608)',

    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTG")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTW (Tasseled Cap Transformation Wetness) for Landsat-8/9
#'
#' Calculates the TCTW (Tasseled Cap Transformation Wetness) for Landsat-8 images
#' using the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2 bands.
#'
#' @return An image containing the TCTW values.
#'
#' @details The TCTW is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctw_l8 <- function(img){

  out <- ee$Image(img$expression(
    '(BLUE * 0.1511) + (GREEN * 0.1973) + (RED * 0.3283) + (NIR * 0.3407) + (SWIR1 * -0.7117) + (SWIR2 * -0.4559)',

    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTW")
  out <- out$copyProperties(img)
  return(out)
}


## ----------------------------------------------------------------------------------- ##
## MODIS/Terra/Aqua ----
## ----------------------------------------------------------------------------------- ##

## MOD09A1 ----

#' Calculate TCTB (Tasseled Cap Transformation Brightness) for MOD09A1
#'
#' Calculates the TCTB (Tasseled Cap Transformation Brightness) for MOD09A1
#' images using the Blue, Green, Red, NIR, NIR2, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, NIR2, SWIR1,
#' and SWIR2 bands.
#'
#' @return An image containing the TCTB values.
#'
#' @details The TCTB is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctb_mod09a1 <- function(img){

  out <- ee$Image(img$expression(
    '(0.4395 * RED) + (0.5945 * NIR) + (0.2460 * BLUE) + (0.3918 * GREEN) + (0.3506 * NIR2) + (0.2136 * SWIR1) + (0.2678 * SWIR2)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'NIR2'  = img$select('NIR2'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTB")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTG (Tasseled Cap Transformation Greenness) for MOD09A1
#'
#' Calculates the TCTG (Tasseled Cap Transformation Greenness) for MOD09A1 images using
#' the Blue, Green, Red, NIR, NIR2, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, NIR2, SWIR1, and
#' SWIR2 bands.
#'
#' @return An image containing the TCTG values.
#'
#' @details The TCTG is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctg_mod09a1 <- function(img){

  out <- ee$Image(img$expression(
    '(-0.4064 * RED) + (0.5129 * NIR) + (-0.2744 * BLUE) + (-0.2893 * GREEN) + (0.4882 * NIR2) + (-0.0036 * SWIR1) + (-0.4169 * SWIR2)',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'NIR2'  = img$select('NIR2'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTG")
  out <- out$copyProperties(img)
  return(out)
}


#' Calculate TCTW (Tasseled Cap Transformation Wetness) for MOD09A1
#'
#' Calculates the TCTW (Tasseled Cap Transformation Wetness) for MOD09A1 images
#' using the Blue, Green, Red, NIR, NIR2, SWIR1, and SWIR2 bands.
#'
#' @param img An input image containing the Blue, Green, Red, NIR, NIR2, SWIR1, and
#' SWIR2 bands.
#'
#' @return An image containing the TCTW values.
#'
#' @details The TCTW is calculated using a specific formula.
#'
#' @export
#'

sev_calc_tctw_mod09a1 <- function(img){

  out <- ee$Image(img$expression(
    '(0.1147 * RED) + (0.2489 * NIR) + (0.2408 * BLUE) + (0.3132 * GREEN) + (-0.3122 * NIR2) + (-0.6416 * SWIR1) + (-0.5087 * SWIR2) ',
    list(
      'BLUE'  = img$select('Blue'),
      'GREEN' = img$select('Green'),
      'RED'   = img$select('Red'),
      'NIR'   = img$select('NIR'),
      'NIR2'  = img$select('NIR2'),
      'SWIR1' = img$select('SWIR1'),
      'SWIR2' = img$select('SWIR2')
    ))
  )

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename("TCTW")
  out <- out$copyProperties(img)
  return(out)
}


## ----------------------------------------------------------------------------------- ##
## INDICES OF THE USER ----
## ----------------------------------------------------------------------------------- ##


#' Add your own spectral index
#'
#' Describes a spectral index with a formula, so it can be used like the ones of the package.
#' Give it to [sev_config()] in `indices`, and use its code as `baseIndex`.
#'
#' @param code Short code, used in tasks and file names. Capital letters and numbers.
#' @param formula Formula with the names of the bands: `Blue`, `Green`, `Red`, `NIR`, `SWIR1`
#' and `SWIR2`. Some satellites also have `Coastal`, `RE1` to `RE4` and `NIR2`: see
#' [sev_sensors()]. Use `+ - * / **`, parentheses, comparisons (1 if true, 0 if false), and
#' the functions `pow`, `sqrt`, `abs`, `exp`, `log`, `log10`, `min` and `max`.
#' @param name Full name, for the metadata.
#'
#' @return A list of class `sev_index`.
#'
#' @details
#' Bands are reflectance, from 0 to 1. Water and deep shadow can have small negative values.
#'
#' Severity is the index before the fire minus the index after it. If your index rises after
#' a fire, multiply it by -1, so that burned areas have positive values.
#'
#' Pixels with a negative reflectance in a band of the formula are left out.
#'
#' Your index is calculated with `DELTA`. `RBR` and `RDT` were designed for NBR and are only
#' accepted with the burn ratios of the package: see [sev_indicator_check()].
#'
#' @examples
#' ndii <- sev_index("NDII2", "(NIR - SWIR2) / (NIR + SWIR2 + Red)", "NBR with the red band")
#' config <- sev_config(indices = ndii)
#' "NDII2" %in% sev_task_values(config)$baseIndex
#'
#' @export
#'

sev_index <- function(code, formula, name = code){

  sev_check_string(code, "code")
  sev_check_string(formula, "formula")
  sev_check_string(name, "name")

  if(!grepl("^[A-Z][A-Z0-9]*$", code)){
    stop("code can only have capital letters and numbers, and starts with a letter.", call. = FALSE)
  }
  if(code %in% SEV_INDICES){
    stop("The package already has an index called ", code, ". Choose another code.", call. = FALSE)
  }

  # Find mistakes now, and not after the export starts
  bands <- sev_formula_bands(formula)
  words <- sev_formula_words(formula)
  bad   <- setdiff(words, c(SEV_BANDS, names(SEV_FORMULA_FUNS)))
  if(length(bad) > 0){
    stop("Unknown band or function in the formula: ", paste(bad, collapse = ", "),
         ". The bands are ", paste(SEV_BANDS, collapse = ", "), ".", call. = FALSE)
  }
  if(length(bands) == 0){
    stop("The formula has no bands.", call. = FALSE)
  }
  value <- tryCatch(sev_formula_value(formula, stats::setNames(seq(0.1, 0.4, length.out = length(bands)), bands)),
                    error = function(e) NULL)
  if(!is.numeric(value) && !is.logical(value) || length(value) != 1){
    stop("The formula cannot be calculated: ", formula, call. = FALSE)
  }

  out <- list(code = code, formula = formula, name = name)
  class(out) <- "sev_index"
  return(out)
}


# Indices of the package
SEV_INDICES <- c("NBR", "NDVI", "EVI", "TCTB", "TCTG", "TCTW", "NBRSWIR", "MIRBI", "CSI", "NBRP",
                 "BAI", "NBR2", "GEMI", "SAVI", "MSAVI", "NDWI")

# The burn ratios: the only indices that RBR and RDT are calculated with. Both were designed
# for NBR, and need an index from -1 to 1 that falls with fire
SEV_RELATIVE_INDICES <- c("NBR", "NBR2", "NBRSWIR", "NBRP")

# Smallest value of the index before the fire in the division of RDT, which is infinite at
# zero without it: 10% of the change of each index in a full burn. Other indices, only
# calculated with anyIndicator, get the 0.001 of the literature
SEV_RDT_FLOOR <- c(NBR = 0.07, NBRP = 0.05, NBR2 = 0.03, NBRSWIR = 0.02)

sev_rdt_floor <- function(baseIndex){
  if(baseIndex %in% names(SEV_RDT_FLOOR)) SEV_RDT_FLOOR[[baseIndex]] else 0.001
}


#' Can a severity indicator be used with a spectral index?
#'
#' `DELTA` is calculated with every index. `RBR` and `RDT` were designed for NBR: they divide
#' by the index before the fire, which only makes sense for an index from -1 to 1 that falls
#' with fire. They are accepted with the burn ratios, `NBR`, `NBR2`, `NBRSWIR` and `NBRP`.
#' With other indices they change sign, become unstable or only repeat `DELTA`.
#'
#' @param baseIndex Spectral indices.
#' @param severityIndicator Severity indicators.
#' @param config Settings created with [sev_config()]. With `anyIndicator = TRUE` every pair
#' is accepted.
#'
#' @return Text with one sentence for each pair that is not accepted, or `character(0)`.
#'
#' @examples
#' sev_indicator_check("NBR", c("DELTA", "RBR", "RDT"))
#' sev_indicator_check("NDVI", c("DELTA", "RBR"))
#'
#' @export
#'

sev_indicator_check <- function(baseIndex, severityIndicator, config = sev_config_get()){

  if(isTRUE(config$anyIndicator)) return(character())

  relative <- setdiff(unique(severityIndicator), c("DELTA", "DLT"))
  other    <- setdiff(unique(baseIndex), SEV_RELATIVE_INDICES)
  pairs    <- expand.grid(indicator = relative, index = other, stringsAsFactors = FALSE)

  sprintf("%s was designed for NBR and is not calculated with %s: use DELTA (or anyIndicator = TRUE in sev_config()).",
          pairs$indicator, pairs$index)
}

# Common names of the bands
SEV_BANDS <- c("Coastal", "Blue", "Green", "Red", "RE1", "RE2", "RE3", "RE4", "NIR", "NIR2", "SWIR1", "SWIR2")

# What a formula can use, with the names of Earth Engine
SEV_FORMULA_FUNS <- list(pow = `^`, sqrt = sqrt, abs = abs, exp = exp, log = log, log10 = log10, min = min, max = max)


# Names in a formula, without the numbers (such as 1e-3)
sev_formula_words <- function(formula){
  if(is.null(formula)) return(character())
  unique(regmatches(formula, gregexpr("(?<![A-Za-z0-9.])[A-Za-z][A-Za-z0-9_.]*", formula, perl = TRUE))[[1]])
}


# Bands of a formula. The formulas of the package have some names in capitals.
sev_formula_bands <- function(formula){
  SEV_BANDS[toupper(SEV_BANDS) %in% toupper(sev_formula_words(formula))]
}


# Value of a formula in R, to check it. Only arithmetic can be used.
sev_formula_value <- function(formula, bands){
  ops  <- c("(", "+", "-", "*", "/", "^", "<", ">", "<=", ">=", "==", "!=")
  env  <- list2env(c(as.list(bands), SEV_FORMULA_FUNS, stats::setNames(lapply(ops, get, envir = baseenv()), ops)),
                   envir = new.env(parent = emptyenv()))
  code <- parse(text = formula, keep.source = FALSE)
  if(length(code) != 1) stop("One formula is needed.")
  eval(code[[1]], env)
}


# Index of a formula, in Earth Engine
sev_calc_formula <- function(img, index){

  bands <- sev_formula_bands(index$formula)
  out   <- ee$Image(img$expression(index$formula, lapply(stats::setNames(bands, bands), function(b) img$select(b))))

  out <- out$set("system:time_start", img$get("system:time_start"))
  out <- out$rename(index$code)
  out <- out$copyProperties(img)
  return(out)
}
