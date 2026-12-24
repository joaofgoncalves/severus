
## ----------------------------------------------------------------------------------- ##
## Ancillary R functions ----
## ----------------------------------------------------------------------------------- ##


#' Pad a Number with Leading Zeros
#'
#' This function pads a number with leading zeros to a specified width.
#'
#' @param x A numeric or character value to be padded.
#' @param width An integer specifying the desired width of the padded number. Default is 3.
#' @return A character string representing the padded number.
#' @examples
#' sev_pad_number(7, width = 5)
#' sev_pad_number(123, width = 8)
#' sev_pad_number("42", width = 4)
#' @export
#'

sev_pad_number <- function(x, width = 3){
  x <- as.character(x)
  paste0(strrep("0", pmax(0, width - nchar(x))), x)
}


#' Get the Current Date in YYYYMMDD Format
#'
#' This function returns the current date in the format "YYYYMMDD".
#'
#' @return A character string representing the current date in YYYYMMDD format.
#' @examples
#' sev_ymd_date()
#' @export
#'

sev_ymd_date <- function() {
  date <- Sys.Date()
  year <- format(date, "%Y")
  month <- format(date, "%m")
  day <- format(date, "%d")
  if (nchar(month) == 1) {
    month <- paste0("0", month)
  }
  if (nchar(day) == 1) {
    day <- paste0("0", day)
  }
  return(paste0(year, month, day))
}


#' Get the Current Date and Time
#'
#' This function returns the current date and time in UTC, in the format
#' "YYYY-MM-DD HH:MM:SS".
#'
#' @return A character string representing the current date and time in "YYYY-MM-DD HH:MM:SS" format.
#' @examples
#' sev_current_date_time()
#' @export
#'

sev_current_date_time <- function() {
  current_time <- Sys.time()
  datetime_str <- format(current_time, "%Y-%m-%d %H:%M:%S", tz = "UTC")
  return(datetime_str)
}


#' Generate the Product Name
#'
#' This function generates a product name based on the provided parameters.
#'
#' @param ProjectAccronym A character string representing the project acronym.
#' @param SeverityIndicator A character string representing the severity indicator.
#' @param BaseIndex A character string representing the base index.
#' @param SatCode A character string representing the satellite code.
#' @param BurntAreaDataset Short code of the burned area dataset, as set in [sev_dataset()].
#' @param ReferenceYear A character string representing the reference year.
#' @param RefPeriods A character string representing the reference periods.
#' @param CRScode EPSG code of the product.
#' @param addCalcDate A logical value indicating whether to include the calculation date in the product name. Default is FALSE.
#' @param VersionNumber A character string representing the version number.
#' @return A character string representing the generated product name.
#' @examples
#' sev_product_name("SEV", "RBR", "NBR", "S2MSI", "MF", 2025, "R003P003", "32755",
#'                  VersionNumber = "v03")
#' @export
#'

sev_product_name <- function(ProjectAccronym,
                           SeverityIndicator,
                           BaseIndex,
                           SatCode,
                           BurntAreaDataset,
                           ReferenceYear,
                           RefPeriods,
                           CRScode,
                           addCalcDate = FALSE,
                           VersionNumber) {
  if (addCalcDate) {
    CalculationDate <- sev_ymd_date()

    productName <- paste(
      ProjectAccronym, "_",
      SeverityIndicator, "_",
      BaseIndex, "_",
      SatCode, "_",
      BurntAreaDataset,
      ReferenceYear, "_",
      RefPeriods, "_",
      CRScode, "_", ## Added CRS code to changes in names from version 0.6-20230506 doc
      CalculationDate, "_",
      VersionNumber,
      sep = "")

  } else {

    productName <- paste(
      ProjectAccronym, "_",
      SeverityIndicator, "_",
      BaseIndex, "_",
      SatCode, "_",
      BurntAreaDataset,
      ReferenceYear, "_",
      RefPeriods, "_",
      CRScode, "_",## Added CRS code to changes in names from version 0.6-20230506 doc
      VersionNumber,
      sep = "")
  }

  return(productName)
}


#' Convert Data Frame to Markdown Table
#'
#' This function converts a data frame into a Markdown table format.
#'
#' @param df A data frame to be converted to Markdown.
#' @return A knitr_kable object representing the data frame in Markdown table format.
#' @examples
#' sev_meta_to_md(head(iris))
#' @export
#'

sev_meta_to_md <- function(df) {
  knitr::kable(df,
    format = "markdown",
    col.names = colnames(df), align = "l"
  )
}


#' Export Data Frame to Markdown File
#'
#' This function exports a data frame to a Markdown file.
#'
#' @param df A data frame to be exported to Markdown.
#' @param filename A character string representing the name of the Markdown file.
#' @examples
#' sev_meta_write_md(head(iris), tempfile(fileext = ".md"))
#' @return Nothing. The file is saved.
#'
#' @export
#'

sev_meta_write_md <- function(df, filename) {
  # Create a pretty table
  ktable <- sev_meta_to_md(df)
  writeLines(enc2utf8(as.character(ktable)), filename, useBytes = TRUE)
}


#' Replace the Coordinate Reference System (CRS Code) in a String
#'
#' This function replaces a specific CRS (Coordinate Reference System) code in a given string with a new CRS code.
#' @param x A character string in which the CRS code will be replaced.
#' @param from A character string representing the CRS code to be replaced.
#' @param to A character string representing the new CRS code to replace the original CRS code.
#' @return A character string with the replaced CRS code.
#' @examples
#' sev_replace_crs_code("product_32755_v03.tif", from = "32755", to = "4326")
#' @export
#'

sev_replace_crs_code <- function(x, from, to){

  return(
    gsub(paste0("_",from,"_"), paste0("_",to,"_"), x))
}


# How much is ready, for who is listening: the app shows it. In R code nothing happens.
sev_progress <- function(done, total, what = "fire"){
  signalCondition(structure(class = c("sev_progress", "condition"),
                            list(message = "progress", call = NULL, done = done, total = total, what = what)))
  return(invisible(NULL))
}
