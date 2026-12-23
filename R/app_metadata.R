## ----------------------------------------------------------------------------------- ##
## FILE METADATA IN THE PAGE PRODUCTS ----
## ----------------------------------------------------------------------------------- ##


# Fields of the metadata in groups, with the text of each one in the page. Fields that are
# not here appear at the end, in "Other".
SEV_APP_METADATA <- list(
  "Product" = c(
    ProductType           = "Type",
    ProductName           = "Name",
    ProductStatus         = "Status",
    VersionNumber         = "Version",
    VersionFullNumber     = "Full version number",
    SpatialResolution     = "Pixel size",
    CoordRefSystem        = "Coordinate system",
    ScaleFactor           = "Scale",
    NoDataValue           = "No-data value"),
  "Project and contact" = c(
    ProjectAcronym        = "Project code",
    ProjectName           = "Project",
    ProjectWebsite        = "Website",
    ContactEntity         = "Contact",
    ContactAddress        = "Address",
    ContactEmail          = "Email"),
  "Burned areas" = c(
    BurntAreaDataset      = "Dataset",
    BurntAreaDatasetURL   = "Source",
    IgnitionDates         = "Ignition dates",
    Region                = "Region",
    ReferenceYear         = "Year",
    FireYear              = "Months of the year",
    NumberOfFires         = "Number of fires",
    FirstFireDate         = "First fire",
    LastFireDate          = "Last fire",
    MinFireSize           = "Smallest fire",
    OverlappingFires      = "Fires that overlap"),
  "Satellite images" = c(
    SatCollectionData     = "Satellite",
    SatProcLevel          = "Level",
    SatColVersion         = "Collection",
    CloudMaskUsed         = "Clouds removed",
    CloudMaskMethod       = "Cloud mask",
    OtherCorrections      = "Other corrections"),
  "Index and severity" = c(
    BaseIndex             = "Index",
    BaseIndexFormula      = "Formula of the index",
    SeverityIndicator     = "Severity indicator",
    SeverityIndicatorForm = "Formula of the indicator"),
  "Time windows" = c(
    TemporalResolution    = "Length",
    CompAggMeasure        = "Composite",
    PreFireType           = "Before the fire",
    PreFireRefPeriod      = "Length before",
    PostFireType          = "After the fire",
    PostFireRefPeriod     = "Period after",
    ControlArea           = "Unburned area",
    WindowsCompleteOn     = "Complete on"),
  "Calculation" = c(
    CalculationDate       = "Date",
    CalculationPlatforms  = "Software",
    ProcessingUsed        = "Processing used"))


# Metadata of a product in groups, side by side when there is space
sev_app_metadata <- function(path){

  if(length(path) != 1 || !nzchar(path)) return(shiny::div(class = "empty", "The metadata of the chosen product appears here."))
  file <- paste0(path, ".meta.csv")
  if(!file.exists(file)) return(shiny::div(class = "empty", "This file has no metadata of its own. See the severity files of the same job."))

  m <- tryCatch(utils::read.csv(file, colClasses = "character", na.strings = NULL, fileEncoding = "UTF-8"), error = function(e) NULL)
  if(is.null(m) || ncol(m) < 2) return(shiny::div(class = "empty", "The metadata file could not be read: ", basename(file)))
  value  <- stats::setNames(trimws(m[[ncol(m)]]), m[[1]])
  noInfo <- !any(nzchar(value[names(value) %in% names(SEV_META_DETAILS)]))
  value  <- value[nzchar(value) & value != "N/A"]

  groups <- SEV_APP_METADATA
  other  <- setdiff(names(value), unlist(lapply(groups, names)))
  if(length(other) > 0) groups$Other <- stats::setNames(other, other)

  sections <- lapply(names(groups), function(g){
    fields <- groups[[g]][names(groups[[g]]) %in% names(value)]
    hint   <- if(g == "Project and contact" && noInfo) shiny::p(
      class = "help mt-2", "No project or contact details. Write them in Setup, under \"Project and contact details for the metadata\". ",
      sev_app_go("Setup", "Go to Setup", "btn-link btn-sm p-0 align-baseline"))
    if(length(fields) == 0 && is.null(hint)) return(NULL)
    shiny::tags$section(
      shiny::h3(g),
      shiny::tags$dl(lapply(names(fields), function(f) shiny::div(
        shiny::tags$dt(fields[[f]], if(fields[[f]] != f) shiny::span(class = "field", f)),
        shiny::tags$dd(class = if(grepl("Form", f)) "formula", sev_app_metadata_value(f, value[[f]]))))),
      hint)
  })
  shiny::tagList(
    shiny::p(class = "help", shiny::HTML("Also saved next to the product, in files that end in <b>.meta.txt</b>, <b>.meta.csv</b> and <b>.meta.json</b>.")),
    shiny::div(class = "meta", sections))
}


# Web addresses can be opened, and a provisional product is easy to see
sev_app_metadata_value <- function(field, value){
  if(grepl("^https?://[^[:space:]]+$", value)){
    shiny::tags$a(value, href = value, target = "_blank", rel = "noopener")
  }else if(field == "ProductStatus"){
    shiny::span(class = if(startsWith(value, "Provisional")) "warn" else "ok", value)
  }else value
}
