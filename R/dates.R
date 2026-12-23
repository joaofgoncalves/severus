
## ----------------------------------------------------------------------------------- ##
## FIRE YEARS ----
## ----------------------------------------------------------------------------------- ##


#' Fire year of a date
#'
#' Gives the year used to group fires. Where the fire season crosses the new year,
#' as in much of the southern hemisphere, a fire year that starts in another month
#' keeps each season together.
#'
#' @param date Ignition dates, as `Date` or text starting with `YYYY-MM-DD`.
#' @param startMonth Month in which the fire year starts (1 to 12).
#' @param label Name each fire year after the calendar year in which it starts
#' (`"start"`) or ends (`"end"`).
#'
#' @return Whole numbers, with `NA` for missing dates.
#'
#' @examples
#' # The same season, with a fire year from July to June
#' sev_fire_year(c("2019-11-08", "2020-01-04"), startMonth = 7)
#'
#' @export
#'

sev_fire_year <- function(date, startMonth = sev_config_get()$fireYearStart,
                          label = c("start", "end")){

  label <- match.arg(label)

  if(!is.numeric(startMonth) || length(startMonth) != 1 || !(startMonth %in% 1:12)){
    stop("startMonth must be a month number from 1 to 12.")
  }

  if(!inherits(date, "Date")){
    date <- as.Date(substr(as.character(date), 1, 10), format = "%Y-%m-%d")
  }

  year  <- as.integer(format(date, "%Y"))
  month <- as.integer(format(date, "%m"))

  out <- year - as.integer(month < startMonth)

  # A fire year that starts in January also ends in the same calendar year
  if(label == "end" && startMonth > 1){
    out <- out + 1L
  }
  return(out)
}
