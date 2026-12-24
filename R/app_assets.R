## ----------------------------------------------------------------------------------- ##
## ASSETS, FIELDS AND YEARS FOR THE LISTS OF THE APP ----
## ----------------------------------------------------------------------------------- ##


# These read names and a few rows only. Answers come as JSON text, because reticulate
# cannot read the large numbers that Earth Engine uses for time.
sev_ee_json <- function(x){
  jsonlite::fromJSON(reticulate::import("json")$dumps(x), simplifyVector = FALSE)
}


# Tables in the assets of the Google Cloud project, also inside folders
sev_ee_assets <- function(config, folders = 50){

  if(is.null(config$geeProject)) stop("Write your Google Cloud project in the Setup page first.", call. = FALSE)

  data <- reticulate::import("ee", convert = FALSE)$data
  todo <- paste0("projects/", config$geeProject, "/assets")
  out  <- character()

  while(length(todo) > 0 && folders > 0){
    x       <- sev_ee_json(data$listAssets(todo[1]))$assets
    type    <- vapply(x, function(a) a$type %||% "", "")
    id      <- vapply(x, function(a) a$id %||% a$name, "")
    out     <- c(out, id[type == "TABLE"])
    todo    <- c(todo[-1], id[type == "FOLDER"])
    folders <- folders - 1
  }
  return(sort(out))
}


# Fields of the first fires of an asset, as a list of columns
sev_ee_asset_sample <- function(asset, n = 100){

  first <- reticulate::import("ee", convert = FALSE)$FeatureCollection(asset)$limit(as.integer(n))
  x     <- sev_ee_json(first$select(list(".*"), NULL, FALSE)$getInfo())$features
  rows  <- lapply(x, function(f) f$properties)
  names <- unique(unlist(lapply(rows, names)))

  out <- lapply(names, function(nm) unlist(lapply(rows, function(r) if(is.null(r[[nm]]) || length(r[[nm]]) != 1) NA else r[[nm]])))
  return(stats::setNames(out, names))
}


# Number of fires in each fire year of an asset. Months are counted in Earth Engine, because
# a fire year can start in any of them. NULL if there are too many fires to count quickly.
sev_ee_asset_years <- function(dataset, config, most = 1e5){

  fires <- ee$FeatureCollection(dataset$asset)
  if(!is.null(config$region)){
    r     <- unname(config$region)
    fires <- fires$filterBounds(ee$Geometry$BBox(r[1], r[2], r[3], r[4]))
  }
  if(fires$size()$getInfo() > most) return(NULL)
  return(sev_count_years(sev_gee_months(fires, dataset)$getInfo(), config$fireYearStart))
}


sev_gee_months <- function(fires, dataset){

  field  <- dataset$dateField
  format <- dataset$dateFormat

  fires$filter(ee$Filter$notNull(list(field)))$map(ee_utils_pyfunc(function(f){
    f    <- ee$Feature(f)
    date <- f$get(field)
    f$set("severus_month", sev_gee_date(date, format, "YYYY-MM"))
  }))$aggregate_histogram("severus_month")
}


# From fires by month, list("2020-02" = 3), to fires by fire year
sev_count_years <- function(months, fireYearStart = 1){
  name  <- gsub("/", "-", names(months), fixed = TRUE)
  ok    <- grepl("^[0-9]{4}-[0-9]{2}$", name)
  if(!any(ok)) return(NULL)
  year  <- sev_fire_year(as.Date(paste0(name[ok], "-01")), fireYearStart)
  total <- tapply(as.numeric(unlist(months))[ok], year, sum)
  data.frame(year = as.integer(names(total)), n = as.numeric(total))
}


sev_app_is_public <- function(dataset) any(vapply(SEV_APP_PUBLIC, function(p) identical(dataset$asset, p$asset), TRUE))


# Years for the lists of the app: those that have fires, if it is quick to know them
sev_app_years <- function(dataset, config, connected = FALSE){

  if(is.null(dataset)) return(NULL)
  if(!is.null(dataset$file)){
    year <- stats::na.omit(sev_file_fires(dataset, config)$fire_year)
    if(length(year) == 0) return(NULL)
    n <- table(year)
    return(data.frame(year = as.integer(names(n)), n = as.numeric(n)))
  }
  for(p in SEV_APP_PUBLIC) if(identical(dataset$asset, p$asset)) return(data.frame(year = p$first:(p$last %||% sev_last_year()), n = NA))
  if(!connected) return(NULL)
  sev_ee_asset_years(dataset, config)
}


# Fires that can go to the map without asking
SEV_APP_QUICK_FIRES <- 3000


sev_last_year <- function() as.integer(format(Sys.Date(), "%Y")) - 1L


# Names for the list, with the number of fires. Without years, all since the first images.
sev_app_year_choices <- function(years){
  if(is.null(years)) return(rev(1984:(sev_last_year() + 1L)))
  years <- years[order(-years$year), ]
  stats::setNames(years$year, ifelse(is.na(years$n), years$year, sprintf("%d (%s)", years$year, sev_app_count(years$n, "fire"))))
}


# "3,211 fires in 8 years, from 2017 to 2024."
sev_app_total <- function(years){
  if(is.null(years) || nrow(years) == 0) return(NULL)
  r <- range(years$year)
  if(anyNA(years$n)) return(sprintf("Years %d to %d.", r[1], r[2]))
  paste0(sev_app_count(sum(years$n), "fire"), " in ", sev_app_count(nrow(years), "year"), if(r[1] < r[2]) sprintf(", from %d to %d", r[1], r[2]) else sprintf(", %d", r[1]), ".")
}


# Fires of each year, with those that were chosen in another colour. Years without fires are
# gaps. `most` is the number of fires of one year that can be brought to the map.
sev_app_year_columns <- function(years, chosen = NULL, most = formals(sev_fires_get)$maxFires){

  if(is.null(years) || nrow(years) == 0) return(NULL)
  total <- shiny::div(sev_app_total(years))
  if(anyNA(years$n)) return(shiny::div(class = "years", total))

  all <- min(years$year):max(years$year)
  n   <- years$n[match(all, years$year)]
  n[is.na(n)] <- 0
  on  <- all %in% suppressWarnings(as.integer(chosen))
  big <- all[on & n > most]

  shiny::div(
    class = "years", total,
    if(length(all) > 1) shiny::div(
      style = sprintf("max-width: %.2frem", 1.625 * length(all)),   # the years at the ends are below their columns
      shiny::div(class = "columns", role = "img", `aria-label` = paste("Fires of each year:", paste(all, n, sep = ": ", collapse = ", ")),
                 lapply(seq_along(all), function(i) shiny::div(
                   class = paste("year", if(on[i]) "chosen"), `data-tip` = sprintf("%d: %s", all[i], sev_app_count(n[i], "fire")),
                   shiny::div(class = if(n[i] == 0) "none", style = sprintf("height: %.0f%%", 100 * n[i] / max(n)))))),
      shiny::div(class = "ends", shiny::span(all[1]), shiny::span(all[length(all)]))),
    if(any(on)) shiny::div(sprintf("%s in the years chosen below, before small ones are left out.", sev_app_count(sum(n[on]), "fire"))),
    if(length(big) > 0) shiny::div(class = "warn", sprintf("The map can show up to %s fires of one year, and %s has more. Use a larger smallest size, or a region.",
                                                           format(most, big.mark = ","), paste(big, collapse = ", "))))
}


# What was found in a file or asset, and what to do next
sev_app_found <- function(x, what = "file"){
  if(length(x$fields) == 0) return(c(sprintf("The %s was read", what), "It has no fields. Give a date to each fire in the calendar."))
  c(sprintf("%s found in the %s", sev_app_count(length(x$fields), "field"), what),
    if(nzchar(x$date)) sprintf("The dates seem to be in \"%s\". Look below at how they are read, and use these fires.", x$date)
    else paste0("No field with dates was recognised. Choose it below", if(what == "file") ", or give a date to each fire in the calendar." else "."))
}


# What the app says about the public datasets
SEV_APP_PUBLIC <- list(
  GlobFire = list(asset = "JRC/GWIS/GlobFire/v2/FinalPerimeters", first = 2001, last = 2020,
                  text = "All the world, 2001 to 2020. Made from MODIS burned area pixels of 500 m, so dates and limits are not precise. Set a region in the Setup page: there are many fires."),
  MTBS     = list(asset = "USFS/GTAC/MTBS/burned_area_boundaries/v1", first = 1984, last = NULL,
                  text = "United States, large fires since 1984, with limits drawn from Landsat images. The last years can be missing.")
)


## Fields of a file or asset ----

# The most likely fields for the date, name and area of each fire. `x` is a list of columns.
sev_app_fields <- function(x){

  fields <- names(x)
  none   <- list(fields = character(), date = "", format = "", id = "", area = "", sample = list())
  if(length(fields) == 0) return(none)

  # The date field has a good name, or more dates than the others. Many datasets also have
  # the end of the fire: the start is known by its name, or because its dates come first
  guess  <- lapply(x, sev_guess_dates)
  share  <- vapply(guess, function(g) g$share, 0)
  dates  <- share >= 0.5
  likely <- grepl("date|data|fecha|datum|ignition|start", fields, ignore.case = TRUE)
  start  <- grepl("start|ignition|^ig_|initial|begin|inici", fields, ignore.case = TRUE)
  end    <- grepl("^end|end$|_end|final|last|contain|control|exting|_fin$|_fim$|updat|modif|creat", fields, ignore.case = TRUE)
  when   <- vapply(seq_along(x), function(i) if(dates[i]) sev_app_middle_date(x[[i]], guess[[i]]$format) else NA_real_, 0)
  best   <- order(!(likely & dates), !(start & dates), end, -round(share, 1), when)[1]
  found  <- dates[best]

  # Areas are only used if the name says that they are in hectares
  id   <- c(grep("^(fire_?)?id$|fire_?id$|event_?id$|^cod|_id$", fields, ignore.case = TRUE, value = TRUE),
            grep("(^|_)name$", fields, ignore.case = TRUE, value = TRUE))
  area <- grep("(^|_)ha$|hect|area_?ha$", fields, ignore.case = TRUE, value = TRUE)
  area <- area[vapply(area, function(f) !anyNA(suppressWarnings(as.numeric(stats::na.omit(as.character(x[[f]]))))), logical(1))]

  return(list(fields = fields, date = if(found) fields[best] else "", format = if(found) guess[[best]]$format else "",
              id = c(id, "")[1], area = c(area, "")[1], dates = fields[dates],
              sample = lapply(x, function(v) utils::head(v[!is.na(v)], 1000))))
}


sev_app_middle_date <- function(values, format){
  date <- tryCatch(sev_parse_date(values, if(nzchar(format)) format), error = function(e) NULL)
  as.numeric(stats::median(as.numeric(date), na.rm = TRUE))
}


# A dataset can have the start and the end of each fire, or the day when it was changed
sev_app_other_dates <- function(field, dates){
  others <- setdiff(dates, field)
  if(length(others) == 0) return(NULL)
  sprintf("%s also %s dates. Choose the field with the day when each fire started.", paste(others, collapse = ", "), if(length(others) == 1) "has" else "have")
}


sev_app_values <- function(v) if(is.numeric(v)) format(v, scientific = FALSE, trim = TRUE, digits = 15) else as.character(v)


# How the dates are read, so swapped days and months are seen before anything is calculated
sev_app_date_note <- function(values, dateFormat = NULL, asset = FALSE){

  if(length(values) == 0) return(list(ok = NA, text = "This field is empty in the first fires."))
  text <- sev_app_values(values)
  date <- tryCatch(sev_parse_date(values, dateFormat), error = function(e) as.Date(rep(NA, length(values))))

  # Files can have both, but Earth Engine needs the format
  if(asset && is.null(dateFormat) && any(grepl("^[0-9]{4}/", text))){
    return(list(ok = FALSE, text = "Choose the format 2024/08/31 in the list."))
  }
  if(all(is.na(date))){
    part <- if(is.null(dateFormat) && all(grepl("^[0-9]{2}[-/.][0-9]{2}[-/.][0-9]{4}", text))) " Choose if the day or the month comes first."
    return(list(ok = FALSE, text = paste0("Not read as dates: ", paste(utils::head(unique(text), 3), collapse = ", "), ".",
                                          part %||% " Choose another field or format.")))
  }

  # A day after 12 shows that day and month are not swapped
  i    <- which(!is.na(date))
  i    <- c(i[as.integer(format(date[i], "%d")) > 12], i)[1]
  note <- sprintf("%s is read as %s.", text[i], sev_app_day(date[i]))
  if(length(unique(stats::na.omit(date))) > 1){
    note <- sprintf("%s The first %s go from %s to %s.", note, sev_app_count(length(date), "fire"),
                    sev_app_day(min(date, na.rm = TRUE)), sev_app_day(max(date, na.rm = TRUE)))
  }
  if(anyNA(date)) return(list(ok = FALSE, text = sprintf("%s But %d are not read, for example %s.", note, sum(is.na(date)), text[is.na(date)][1])))

  n <- sev_app_january(date)
  if(n > 0) return(list(ok = NA, january = n, text = sprintf("%s Of these, %d are on 1 January. In some datasets this means that the day is not known.", note, n)))
  return(list(ok = TRUE, text = note))
}


sev_app_day <- function(x) paste(as.integer(format(x, "%d")), month.name[as.integer(format(x, "%m"))], format(x, "%Y"))


# How many fires are on 1 January, if there are too many to be a coincidence
sev_app_january <- function(date){
  n <- sum(format(date, "%m-%d") == "01-01", na.rm = TRUE)
  if(n >= 3 && n >= 0.1 * length(date)) n else 0
}


# These dates as sev_dataset() needs them: "{year}-01-01 00:00:00". Files only need the day.
sev_app_no_january <- function(values, dateFormat, asset){
  if(!asset) return("{year}-01-01")
  date <- sev_parse_date(values, dateFormat)
  i    <- which(format(date, "%m-%d") == "01-01")
  unique(mapply(function(text, year) sub(year, "{year}", text, fixed = TRUE), sev_app_values(values[i]), format(date[i], "%Y"), USE.NAMES = FALSE))
}


# A short code with letters from the name of a dataset, as "ICNF" from "icnf_fires_2024"
sev_app_code <- function(name, used = NULL){
  word <- strsplit(gsub("[^A-Za-z]+", " ", trimws(name)), " ")[[1]]
  word <- word[nzchar(word)]
  code <- if(length(word) == 0) "F" else
          toupper(if(length(word) == 1 || nchar(word[1]) >= 3) substr(word[1], 1, 4) else substr(paste(substr(word, 1, 1), collapse = ""), 1, 4))
  # Another letter at the end if it is in use
  code <- c(code, paste0(substr(code, 1, 3), LETTERS), paste0(substr(code, 1, 3), rep(LETTERS, each = 26), LETTERS))
  code[!(code %in% used)][1]
}
