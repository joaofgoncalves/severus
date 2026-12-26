
## ----------------------------------------------------------------------------------- ##
## APP ----
## ----------------------------------------------------------------------------------- ##


#' Open the severus app
#'
#' An app in the browser to choose the settings, read and check fires, plan and run jobs,
#' follow the quota, and see the products. It uses the same functions and the same project
#' folder as R code, so both can be used together.
#'
#' @param config The folder of a project, or settings created with [sev_config()]. By default,
#' `severus.yml` in the working folder if it exists, or the settings of the session.
#' @param ... Arguments of [shiny::runApp()], such as `port` or `launch.browser`.
#'
#' @return Nothing. The app runs until it is closed.
#'
#' @details
#' A line at the top says what the next step is, and the "?" next to each field explains it.
#' The guide [Use the app](https://joaogoncalves.cc/severus/articles/app.html) has the five steps.
#'
#' The logo of Google Earth Engine marks everything that is done at Google. While the app waits
#' for an answer, the page does nothing else, and a box in the corner shows the steps, how much is
#' ready and the time.
#'
#' Jobs run in another R process: closing the browser, the app or R does not stop them. The
#' computer must stay on, awake and connected. While they run, a bar at the top of every page
#' shows the step and how much is ready, and a window says when they finished.
#'
#' To see the jobs again after closing the app, open it with the project folder, as in
#' `sev_app("my-folder")`, or use **Browse** in the Setup page, which lists the recent projects.
#' If the computer was turned off, use **Run** again: work that was sent to Earth Engine is
#' found there, and is not paid twice.
#'
#' The list of recent projects has only the folders and when they were open. It is a text file on
#' this computer, in `tools::R_user_dir("severus", "config")`, and can be deleted at any time.
#'
#' The app never asks for passwords. Use [sev_connect()] in R once before, to save the login.
#'
#' The app is meant for your own computer. Anyone who can open it can use your account.
#'
#' @examples
#' \dontrun{
#' sev_app()
#'
#' # A project that exists
#' sev_app("my-folder")
#' }
#'
#' @export
#'

sev_app <- function(config = NULL, ...){

  needed  <- c("shiny", "bslib", "DT", "leaflet", "callr")
  missing <- needed[!vapply(needed, sev_has_package, logical(1))]
  if(length(missing) > 0){
    stop("The app needs other packages. Run install.packages(c(",
         paste0("\"", missing, "\"", collapse = ", "), ")).", call. = FALSE)
  }

  start  <- sev_app_start(config)
  config <- start$config
  config$projectDir <- normalizePath(config$projectDir, winslash = "/", mustWork = FALSE)

  old <- options(shiny.maxRequestSize = 500 * 1024^2)
  on.exit(options(old), add = TRUE)

  # The settings are kept here, so the page can be loaded again with those of another project
  state <- new.env()
  state$config <- config
  state$open   <- start$open
  if(is.null(start$open) && sev_has_project(config$projectDir)) sev_recent_add(config$projectDir)
  keep  <- function(config) state$config <- config

  shiny::runApp(shiny::shinyApp(
    ui     = function(request) sev_app_ui(state$config),
    server = function(input, output, session) sev_app_server(state$config, keep, state)(input, output, session)), ...)
}


# Settings to start with. `open` is a folder that needs an answer before it is opened.
sev_app_start <- function(config = NULL){

  if(is.null(config) && !file.exists("severus.yml")) return(list(config = sev_config_get()))
  if(!is.null(config) && !is.character(config)) return(list(config = config))

  folder <- if(is.null(config)) "." else if(basename(config) == "severus.yml") dirname(config) else config
  file   <- file.path(folder, "severus.yml")
  if(!file.exists(file)){
    stop("There is no project in ", folder, ". Use sev_app() to choose the folder of a new project.", call. = FALSE)
  }
  folder <- normalizePath(folder, winslash = "/")
  if(length(sev_same_code(sev_config_values(file)$datasets)) > 0) {
    # If the question is cancelled, the page stays in this folder
    new <- sev_config_get()
    new$projectDir <- folder
    return(list(config = new, open = folder))
  }

  new <- sev_config_read(file)
  if(!is.null(config)) new$projectDir <- folder
  return(list(config = new))
}


## ----------------------------------------------------------------------------------- ##
## PAGES ----
## ----------------------------------------------------------------------------------- ##


sev_app_ui <- function(config){

  theme <- bslib::bs_theme(version = 5, primary = "#A63C17", success = "#2F6B4A", warning = "#8A5A00",
                           danger = "#A3202B", "border-radius" = "6px", "font-size-base" = "0.95rem",
                           "navbar-bg" = "#2B2420")

  bslib::page_navbar(
    title = "severus", id = "page", theme = theme, fillable = FALSE, lang = "en",
    header = shiny::tagList(
      shiny::tags$head(shiny::tags$style(shiny::HTML(paste(sev_app_css(), sev_app_work_css(), sev_browse_css()))), shiny::tags$script(shiny::HTML(paste(sev_app_js(), sev_app_work_js(), sev_browse_js())))),
      shiny::uiOutput("runBar"),
      shiny::uiOutput("nextStep")),
    bslib::nav_panel("Setup",    sev_page_setup(config)),
    bslib::nav_panel("Fires",    sev_page_fires(config)),
    bslib::nav_panel("Plan",     sev_page_plan(config)),
    bslib::nav_panel("Jobs",     sev_page_jobs()),
    bslib::nav_panel("Usage",    sev_page_usage(config)),
    bslib::nav_panel("Products", sev_page_products()),
    bslib::nav_spacer(),
    bslib::nav_item(shiny::uiOutput("connection", inline = TRUE)),
    bslib::nav_item(shiny::tags$a("Guides", href = "https://joaogoncalves.cc/severus/articles/", target = "_blank", rel = "noopener", class = "nav-link"))
  )
}


sev_app_css <- function() "
  .container-fluid { max-width: 1320px; }
  .navbar { position: sticky; top: 0; z-index: 1030; }
  .card, .card-body, .tab-content { overflow: visible !important; }
  .shiny-input-container { width: 100% !important; }
  .help { color: #5c5550; font-size: 0.875rem; margin: 0 0 0.75rem; }
  .note { font-size: 0.875rem; margin: -0.5rem 0 1.25rem; overflow-wrap: anywhere; }
  @media (min-width: 992px) { .stay { position: sticky; top: 4.5rem; width: 100%; flex: none; } }
  .actions { display: flex; flex-wrap: wrap; gap: 0.5rem; margin: 0.5rem 0; align-items: center; }
  .check-row { display: flex; gap: 0.6rem; padding: 0.35rem 0; border-bottom: 1px solid #e8e2dd; }
  .check-row .state { width: 4.5rem; flex: none; font-weight: 600; }
  .ok { color: #2F6B4A; } .bad { color: #A3202B; } .warn { color: #8A5A00; }
  .check-row .detail { color: #5c5550; overflow-wrap: anywhere; }
  .empty { padding: 1.5rem; text-align: center; color: #5c5550; background: #f7f4f1; border-radius: 6px; }
  .big { font-size: 1.7rem; font-weight: 600; font-variant-numeric: tabular-nums; }
  .bar { position: relative; height: 1.1rem; background: #ece6e1; border-radius: 6px; overflow: hidden; }
  .bar > div { height: 100%; }
  .selectize-input .item { max-width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  table.dataTable td { vertical-align: top; white-space: nowrap; }
  table.dataTable td:last-child { white-space: normal; min-width: 14rem; }
  .table-top, .table-end { display: flex; flex-wrap: wrap; gap: 0.5rem 1.5rem; align-items: center; justify-content: space-between; margin: 0.5rem 0; }
  .table-top label { margin: 0; }
  .table-top select { width: auto; display: inline-block; }
  .few .table-top, .few .table-end { display: none; }
  .table-actions { border-top: 1px solid #e8e2dd; background: #fff; }
  @media (min-width: 768px) and (min-height: 600px) { .table-actions { position: sticky; bottom: 0; z-index: 2; } }
  .selection { gap: 0.5rem 1rem; font-size: 0.875rem; color: #5c5550; }
  .narrow { max-width: 27rem; }
  .path-row { display: flex; gap: 0.5rem; align-items: flex-end; margin-bottom: 1rem; }
  .path-row .form-group { margin-bottom: 0; flex: 1; min-width: 0; }
  .card-body .path-row + .help.help { margin-top: -1.75rem; }
  .accordion-body .shiny-html-output > .help.help { margin: -0.5rem 0 1.25rem; }
  .path-row .btn { flex: none; padding-top: 0.375rem; padding-bottom: 0.375rem; }
  .browse-list { min-height: 11rem; overflow: auto; border: 1px solid #d8d0ca; border-radius: 6px; margin-bottom: 1rem; }
  .browse-list button:not([hidden]) { display: block; } .browse-list button { width: 100%; padding: 0.35rem 0.75rem; border: 0; background: none; text-align: left; overflow-wrap: anywhere; }
  .browse-list button:hover, .browse-list button:focus-visible { background: #f3ece7; }
  .browse-list i { width: 1.4rem; color: #8a7d74; }
  .choice { display: flex; flex-wrap: wrap; gap: 0.5rem 0.85rem; align-items: center; margin: 0.75rem 0; padding: 0.65rem 0.85rem; background: #FFF8DC; border: 1px solid #DDB62F;
            border-radius: 6px; animation: sev-choice 1.6s ease-out; }
  .choice-icon { flex: none; display: inline-grid; place-items: center; width: 2.4rem; height: 2.4rem; border-radius: 50%; background: #2B2420; color: #FFD23F; font-size: 1.15rem; }
  .choice-text { flex: 1 1 9rem; min-width: 0; line-height: 1.35; overflow-wrap: anywhere; }
  .choice-label { font-size: 0.8rem; color: #5c5550; }
  .choice-name { font-size: 1.15rem; font-weight: 700; }
  .choice-line { display: flex; flex-wrap: wrap; gap: 0 1.25rem; align-items: baseline; font-variant-numeric: tabular-nums; }
  #firePicked .choice, #monChosen .choice { min-height: 4.6rem; margin: 0; }   /* the map does not move after a click */
  #firePicked:empty { margin-bottom: -1.5rem; }   /* not hidden, or shiny would never fill it */
  .choice.none { background: none; border: 1px dashed #b5aaa2; color: #5c5550; animation: none; } .choice.none .choice-icon { background: #ece6e1; color: #5c5550; }
  .picked-halo { animation: sev-halo 1.6s ease-out; } .picked-pin { animation: sev-pin 0.45s ease-in; }
  .leaflet-tooltip.picked-name { padding: 0.15rem 0.5rem; background: #2B2420; border-color: #2B2420; color: #fff; font-weight: 700; } .leaflet-tooltip-top.picked-name::before { border-top-color: #2B2420; }
  @keyframes sev-choice { from { background: #FFD23F; box-shadow: 0 0 0 0.4rem rgba(255,210,63,0.55); } }
  @keyframes sev-halo { from { stroke-width: 40px; stroke-opacity: 0.35; } }
  @keyframes sev-pin { from { margin-top: -6rem; opacity: 0; } }
  @media (prefers-reduced-motion: reduce) { .picked-halo, .picked-pin { animation: none; } }
  pre.log { max-height: 20rem; overflow: auto; white-space: pre-wrap; font-size: 0.82rem; }
  .tip { width: 1.15rem; height: 1.15rem; margin-left: 0.35rem; padding: 0; border: 1px solid #8a7d74; border-radius: 50%; background: none;
         color: #5c5550; font-size: 0.72rem; line-height: 1; vertical-align: 0.1em; cursor: help; }
  .tip:hover, .tip:focus-visible { background: #A63C17; border-color: #A63C17; color: #fff; }
  .tooltip-inner { max-width: 19rem; text-align: left; font-size: 0.875rem; }
  .next-step { display: flex; flex-wrap: wrap; gap: 0.35rem 0.75rem; align-items: center; margin: 1rem 0; padding: 0.6rem 0.9rem;
               background: #f7f4f1; border-radius: 6px; }
  .info { display: flex; gap: 0.6rem; margin: 0 0 1rem; padding: 0.6rem 0.75rem; background: #eef3f0; border-radius: 6px; font-size: 0.875rem; }
  .info p:last-child { margin-bottom: 0; }
  .i { flex: none; display: inline-block; width: 1.25rem; height: 1.25rem; border-radius: 50%; background: #2F6B4A; color: #fff; font-size: 0.8rem;
       font-weight: 700; font-style: italic; font-family: Georgia, serif; line-height: 1.25rem; text-align: center; }
  .helper .accordion-button { background: #eef3f0; color: inherit; box-shadow: none; gap: 0.6rem; }
  .run-bar { margin: 1rem 0; padding: 0.75rem 0.9rem; background: #fdf3ee; border: 1px solid #e3b9a6; border-radius: 6px; }
  .run-bar .help { margin: 0; }
  .run-line { display: flex; flex-wrap: wrap; gap: 0.35rem 0.75rem; align-items: center; }
  .meta-top { display: flex; flex-wrap: wrap; gap: 0.25rem 1rem; align-items: center; justify-content: space-between; }
  .meta-top label { display: flex; gap: 0.5rem; align-items: center; font-size: 0.875rem; font-weight: 400; color: #5c5550; cursor: pointer; }
  .meta-top input { margin: 0; }
  @media (min-width: 768px) { .meta { columns: 2; column-gap: 2.5rem; } }
  @media (min-width: 1200px) { .meta { columns: 3; } }
  .meta section { break-inside: avoid; margin-bottom: 1.5rem; }
  .meta h3 { font-size: 1rem; font-weight: 600; margin: 0; padding-bottom: 0.4rem; border-bottom: 2px solid #d8d0ca; }
  .meta dl { margin: 0; }
  .meta dl > div { display: grid; grid-template-columns: 8.5rem minmax(0, 1fr); gap: 0 1rem; padding: 0.35rem 0; border-bottom: 1px solid #ece6e1; font-size: 0.875rem; }
  .meta dt { font-weight: 400; color: #5c5550; }
  .meta dd { margin: 0; overflow-wrap: anywhere; font-variant-numeric: tabular-nums; }
  .meta .formula, .meta .field { font-family: ui-monospace, Consolas, Menlo, monospace; font-size: 0.8rem; }
  .meta .field { display: none; font-size: 0.72rem; } .show-fields .meta .field { display: block; }
  @media (max-width: 575px) { .meta dl > div { grid-template-columns: 1fr; } }
  .bar.thin { height: 0.5rem; margin: 0.6rem 0 0.4rem; }
  .windows .keys { font-size: 0.875rem; color: #5c5550; margin-bottom: 0.5rem; }
  .windows .key { display: inline-block; width: 0.9rem; height: 0.7rem; margin: 0 0.35rem 0 0; border-radius: 3px; }
  .windows .key ~ .key { margin-left: 1rem; }
  .windows .window { margin-bottom: 0.75rem; }
  .windows .track { position: relative; height: 1rem; margin: 0.25rem 0; background: #f1ece8; border-radius: 4px; }
  .windows .span { position: absolute; top: 0; bottom: 0; border-radius: 4px; }
  .windows .pre { background: #6F8F7B; } .windows .post { background: #C4511F; }
  .windows .fire { position: absolute; top: -0.2rem; bottom: -0.2rem; width: 3px; margin-left: -1px; background: #2B2420; }
  .windows .key.fire { position: static; width: 3px; margin-left: 1rem; vertical-align: middle; }
  .windows .detail { font-size: 0.875rem; color: #5c5550; font-variant-numeric: tabular-nums; }
"


sev_page_setup <- function(config){

  region <- config$region
  label  <- sev_app_label
  crs    <- as.character(config$crs)
  bslib::layout_columns(
    col_widths = bslib::breakpoints(sm = 12, lg = c(7, 5)),
    bslib::card(
      bslib::card_header("Project"),
      shiny::div(class = "path-row",
                 shiny::textInput("projectDir", label("Project folder", "projectDir"), config$projectDir),
                 shiny::actionButton("browseProject", "Browse...", class = "btn-outline-secondary")),
      shiny::p(class = "help", "Browse shows your recent projects, and opens any folder that has one."),
      shiny::textInput("geeProject", label("Google Cloud project", "geeProject"), config$geeProject, placeholder = "my-project-123"),
      shiny::selectInput("geeUser", label("Google login saved on this computer", "geeUser"), sev_app_logins(config$geeUser), config$geeUser %||% ""),
      shiny::numericInput("eecuQuota", label("Processing quota per month, in EECU-hours (optional)", "eecuQuota"), config$eecuQuota, min = 1),
      bslib::accordion(
        open = if(is.null(region)) FALSE else "Region and coordinate system",
        bslib::accordion_panel(
          "Region and coordinate system",
          shiny::p("Region of the fires (optional)", sev_app_tip("region")),
          shiny::div(class = "actions",
                     shiny::tags$button(type = "button", class = "btn btn-outline-secondary btn-sm", onclick = "sevDraw('regionMap', 'regionDrawn')", "Draw on the map"),
                     shiny::actionButton("regionBrowse", "Use a file...", class = "btn-outline-secondary btn-sm"),
                     shiny::actionButton("regionView", "Use the visible part", class = "btn-outline-secondary btn-sm"),
                     shiny::actionButton("regionFires", "Use the fires", class = "btn-outline-secondary btn-sm"),
                     shiny::actionButton("regionClear", "Clear", class = "btn-outline-secondary btn-sm")),
          shiny::p(class = "help", "To draw, drag over the map or click two corners. With a file, the region is the box around its shapes. Or write the limits in degrees."),
          shiny::conditionalPanel(
            "!/^(localhost|127[.]0[.]0[.]1)$/.test(location.hostname)",
            shiny::fileInput("regionFile", label("Or send a file from your computer", "regionFile"), accept = c(".gpkg", ".geojson", ".json", ".kml", ".zip"))),
          leaflet::leafletOutput("regionMap", height = 300),
          bslib::layout_columns(
            col_widths = 3, class = "mt-3",
            shiny::numericInput("xmin", "West",  region[["xmin"]] %||% NA, -180, 180, "any"),
            shiny::numericInput("ymin", "South", region[["ymin"]] %||% NA, -90, 90, "any"),
            shiny::numericInput("xmax", "East",  region[["xmax"]] %||% NA, -180, 180, "any"),
            shiny::numericInput("ymax", "North", region[["ymax"]] %||% NA, -90, 90, "any")),
          shiny::uiOutput("regionFrom", `aria-live` = "polite"),
          shiny::uiOutput("regionNote"),
          shiny::selectizeInput("crs", label("Coordinate system of the products", "crs"),
                                c(SEV_APP_CRS, if(!(crs %in% SEV_APP_CRS)) crs), crs, options = list(create = TRUE)),
          shiny::uiOutput("crsNote"),
          shiny::selectInput("fireYearStart", label("Fire year starts in", "fireYearStart"), stats::setNames(1:12, month.name), config$fireYearStart)),
        bslib::accordion_panel(
          "Names and version of the products",
          shiny::textInput("projectCode", label("Code at the start of file names", "projectCode"), config$projectCode),
          shiny::selectizeInput("productVersion", label("Version of the products", "productVersion"), sev_app_versions(config), config$productVersion,
                                options = list(create = TRUE)),
          shiny::textInput("productVersionFull", label("Full version number, for the metadata", "productVersionFull"), config$productVersionFull),
          shiny::uiOutput("versionNote")),
        bslib::accordion_panel(
          "Project and contact details for the metadata",
          shiny::p(class = "help", "Written in the metadata files next to each product. All are optional. These files go with the products when you share them, so leave empty what should not be public."),
          shiny::textInput("projectName", label("Name of the project", "projectName"), config$projectName),
          shiny::textInput("projectWebsite", label("Website of the project", "projectWebsite"), config$projectWebsite, placeholder = "https://example.org"),
          shiny::textInput("contactEntity", label("Person or institution to contact", "contactEntity"), config$contactEntity),
          shiny::textInput("contactAddress", label("Address", "contactAddress"), config$contactAddress),
          shiny::textInput("contactEmail", label("Email", "contactEmail"), config$contactEmail, placeholder = "contact@example.org"),
          shiny::uiOutput("detailsNote")),
        bslib::accordion_panel(
          "Clouds",
          shiny::sliderInput("s2ClearScore", label("Sentinel-2: how clear a pixel must be", "s2ClearScore"), 0.3, 0.9, config$s2ClearScore, 0.05),
          shiny::checkboxInput("maskSnow", label("Remove snow", "maskSnow"), config$maskSnow)),
        bslib::accordion_panel(
          "Storage",
          shiny::selectInput("storage", label("Exports go to", "storage"), c("Google Drive" = "drive", "Google Cloud Storage" = "gcs"), config$storage),
          shiny::textInput("driveFolder", label("Folder", "driveFolder"), config$driveFolder),
          shiny::conditionalPanel("input.storage == 'gcs'", shiny::textInput("bucket", label("Bucket", "bucket"), config$bucket)))),
      shiny::uiOutput("unsaved"),
      shiny::div(class = "actions",
                 sev_app_button("connect", "Save and connect", "btn-primary", gee = TRUE, busy = "Connecting..."),
                 shiny::actionButton("saveConfig", "Only save", class = "btn-outline-secondary"))),
    bslib::card(bslib::card_header("Checks"), shiny::tagAppendChild(shiny::uiOutput("checks"), sev_app_looking()))
  )
}


sev_page_fires <- function(config){

  label <- sev_app_label
  bslib::layout_columns(
    col_widths = bslib::breakpoints(sm = 12, lg = c(4, 8)),
    shiny::div(
      bslib::card(
        bslib::card_header("1. Choose the burned areas"),
        shiny::radioButtons("fireSource", label("Where are they?", "fireSource"),
                            c("File on this computer" = "file", "Earth Engine asset" = "asset", "Public dataset" = "public")),
        shiny::conditionalPanel(
          "input.fireSource == 'file'",
          shiny::p(class = "help", "GeoPackage, GeoJSON, KML or shapefile, also zipped. It is copied to the project folder."),
          shiny::actionButton("browseFires", "Browse...", class = "btn-outline-secondary"),
          shiny::uiOutput("fireChosen", `aria-live` = "polite")),
        # R can be on another computer, such as a server
        shiny::conditionalPanel(
          "input.fireSource == 'file' && !/^(localhost|127[.]0[.]0[.]1)$/.test(location.hostname)",
          shiny::fileInput("fireFile", label("Or send a file from your computer", "fireFile"), accept = c(".gpkg", ".geojson", ".json", ".kml", ".zip"))),
        shiny::conditionalPanel(
          "input.fireSource == 'asset'",
          shiny::selectizeInput("fireAsset", label("Asset", "fireAsset"), character(),
                                options = list(create = TRUE, placeholder = "projects/my-project/assets/fires", maxOptions = 1000)),
          shiny::div(class = "actions", sev_app_button("getAssets", "Get my list of assets", gee = TRUE, busy = "Asking Google..."))),
        shiny::conditionalPanel(
          "input.fireSource == 'public'",
          shiny::selectInput("firePublic", label("Dataset", "firePublic"), names(SEV_APP_PUBLIC)),
          shiny::uiOutput("publicText")),
        shiny::conditionalPanel(
          "input.fireSource != 'public'",
          shiny::uiOutput("fireFields"),
          shiny::textInput("fireName", label("Name of the dataset", "fireName"), "Fires"),
          shiny::textInput("fireCode", label("Code for file names (letters)", "fireCode"), "F")),
        shiny::div(class = "actions", sev_app_button("useFires", "Use these fires", "btn-primary", gee = "input.fireSource == 'asset'", busy = "Loading the fires...")),
        shiny::uiOutput("datasets")),
      bslib::card(
        bslib::card_header("2. Check them on the map (optional)"),
        shiny::conditionalPanel("!input.showDataset", shiny::p(class = "help", "First choose the burned areas above, with \"Use these fires\".")),
        shiny::conditionalPanel(
          "input.showDataset",
          sev_app_info(shiny::p("This only shows the fires: nothing is calculated here."),
                       shiny::p(shiny::strong("Plan these fires"), " takes this dataset, year and smallest size to the Plan page. You can still change them there.")),
          shiny::selectInput("showDataset", label("Dataset", "showDataset"), names(config$datasets)),
          shiny::uiOutput("datasetYears"),
          shiny::selectizeInput("showYear", label("Fire years", "showYear"), sev_app_year_choices(NULL), sev_last_year(), multiple = TRUE),
          shiny::numericInput("showSize", label("Smallest fire, in hectares", "showSize"), 10, min = 0),
          shiny::div(class = "actions",
                     sev_app_button("showFires", "Show on the map", busy = "Loading the fires..."),
                     sev_app_button("planFires", "Plan these fires", "btn-primary"))))),
    shiny::div(
      class = "stay",
      bslib::card(full_screen = TRUE, bslib::card_header(shiny::uiOutput("mapTitle")),
                  # Above the map, because the box with results covers what is below it
                  shiny::uiOutput("firePicked", `aria-live` = "polite"), leaflet::leafletOutput("fireMap", height = 460)),
      bslib::card(bslib::card_header("Checks of the fires"), shiny::uiOutput("fireChecks")))
  )
}


sev_page_plan <- function(config){

  sat   <- sev_app_satellites()
  base  <- sev_app_indices(config)
  label <- sev_app_label

  bslib::navset_card_tab(
    id = "planType",
    bslib::nav_panel(
      "Catalogue",
      shiny::p(class = "help", "One product for all the fires of each year, satellite and time window. Every fire uses its own ignition date."),
      bslib::layout_columns(
        col_widths = bslib::breakpoints(sm = 12, md = 6),
        shiny::selectInput("dataset", label("Dataset", "dataset"), names(config$datasets)),
        shiny::selectizeInput("years", label("Fire years", "years"), sev_app_year_choices(NULL), multiple = TRUE,
                              options = list(placeholder = "Choose one or more", plugins = list("remove_button"))),
        shiny::selectizeInput("satCode", label("Satellites", "satCode"), sat, "S2MSI", multiple = TRUE, options = list(plugins = list("remove_button"))),
        shiny::selectizeInput("baseIndex", label("Spectral index", "baseIndex"), base, "NBR", multiple = TRUE, options = list(plugins = list("remove_button"))),
        shiny::selectizeInput("postFireRef", label("Time windows that end after", "postFireRef"), sev_app_months(), c(3, 6, 9, 12), multiple = TRUE,
                              options = list(create = TRUE, createFilter = "^([1-9]|[1-9][0-9]|1[01][0-9]|120)$", plugins = list("remove_button"))),
        shiny::numericInput("window", label("Length of each window, in months", "window"), 3, min = 1, max = 12),
        shiny::div(
          shiny::checkboxGroupInput("indicators", label("Severity indicators", "indicators"), SEV_APP_INDICATORS, SEV_APP_INDICATORS),
          shiny::uiOutput("indicatorNote", `aria-live` = "polite")),
        shiny::div(
          shiny::numericInput("minFireSize", label("Smallest fire, in hectares", "minFireSize"), 10, min = 0),
          shiny::checkboxInput("provisional", label("Do not wait for windows to end (provisional)", "provisional"), FALSE)),
        shiny::selectizeInput("batches", label("Divide the work in batches", "batches"), sev_app_batches(config$batches), as.character(config$batches),
                              options = list(create = TRUE, createFilter = "^[1-9][0-9]{0,3}$"))),
      bslib::accordion(
        open = FALSE, class = "helper",
        bslib::accordion_panel(
          "Help: which dates do these windows cover?", icon = shiny::span(class = "i", `aria-hidden` = "true", "i"),
          shiny::p("An example, to understand the windows that you chose above. It does not change the plan."),
          shiny::p("Choose a day on which a fire could have started. Each line is one window: the images of the period after the fire (orange) are compared with those of the same season before it (green)."),
          shiny::dateInput("exampleDate", label("Example: a fire that started on", "exampleDate"), Sys.Date() - 730, max = Sys.Date(), format = "yyyy-mm-dd"),
          shiny::uiOutput("windows"))),
      shiny::uiOutput("planSummary"),
      shiny::div(class = "actions",
                 shiny::actionButton("addJobs", "Add to jobs", class = "btn-primary"),
                 sev_app_button("countPlan", "Count fires and cost", gee = TRUE, busy = "Counting...")),
      DT::DTOutput("plan", fill = FALSE)),
    bslib::nav_panel(
      "Follow a fire",
      shiny::p(class = "help", "One severity raster for each period after the fire. First show the fires on the map, in the Fires page."),
      shiny::uiOutput("monChosen", `aria-live` = "polite"),
      bslib::layout_columns(
        col_widths = bslib::breakpoints(sm = 12, md = 6),
        shiny::selectizeInput("monFires", label("Fires", "monFires"), character(), multiple = TRUE, options = list(placeholder = "Choose one or more")),
        shiny::selectInput("monSat", label("Satellite", "monSat"), sat, "S2MSI"),
        shiny::selectInput("monIndex", label("Spectral index", "monIndex"), base, "NBR"),
        shiny::div(
          shiny::selectizeInput("monIndicators", label("Severity indicators", "monIndicators"), SEV_APP_INDICATORS, "RBR", multiple = TRUE),
          shiny::uiOutput("monIndicatorNote", `aria-live` = "polite")),
        shiny::numericInput("monMonths", label("Months to follow (up to 120)", "monMonths"), 24, min = 3, max = SEV_APP_MAX_MONTHS),
        shiny::numericInput("monStep", label("Length of each period, in months", "monStep"), 3, min = 1)),
      bslib::accordion(
        open = FALSE,
        bslib::accordion_panel(
          "Optional extras",
          shiny::p(class = "help", "These do not change the severity rasters."),
          shiny::checkboxInput("monStats", label("Table of metrics", "monStats"), FALSE),
          shiny::checkboxInput("monControl", label("Compare with an unburned ring around the fire", "monControl"), FALSE),
          shiny::conditionalPanel(
            "input.monControl",
            bslib::layout_columns(
              col_widths = 6,
              shiny::numericInput("monGap", label("Distance from the fire, in metres", "monGap"), 100, min = 0),
              shiny::numericInput("monWidth", label("Width of the ring, in metres", "monWidth"), 500, min = 10)),
            shiny::checkboxInput("monExclude", label("Leave the other fires on the map out of the ring", "monExclude"), FALSE),
            shiny::checkboxInput("monWater", label("Leave permanent water out of the ring", "monWater"), FALSE),
            shiny::checkboxInput("monAdjust", label("Also save rasters minus the change of the ring", "monAdjust"), FALSE)))),
      shiny::uiOutput("monSummary"),
      shiny::div(class = "actions", sev_app_button("startMonitor", "Start", "btn-primary", gee = TRUE)),
      shiny::uiOutput("monStatus"))
  )
}


sev_page_jobs <- function(){
  shiny::div(
    bslib::card(
      bslib::card_header("Jobs"),
      shiny::uiOutput("runStatus"),
      shiny::div(class = "actions",
                 sev_app_button("runJobs", "Run", "btn-primary", gee = TRUE),
                 shiny::actionButton("stopJobs", "Stop", class = "btn-outline-secondary"),
                 shiny::tags$a(sev_app_gee_icon(), "See the exports in Earth Engine", href = "https://code.earthengine.google.com/tasks", target = "_blank", rel = "noopener")),
      shiny::div(class = "narrow", shiny::sliderInput(
        "maxShare", sev_app_label("Stop sending work when this part of the quota is used", "maxShare"), 10, 100, 90, 5, post = "%")),
      shiny::uiOutput("jobsEmpty"),
      DT::DTOutput("jobs", fill = FALSE),
      shiny::div(
        class = "table-actions",
        shiny::div(class = "actions selection",
                   shiny::textOutput("jobsSelected", inline = TRUE),
                   shiny::actionLink("selectJobs", "Select all"),
                   shiny::actionLink("selectNone", "Select none")),
        shiny::div(class = "actions",
                   sev_app_button("retryJob", "Try again"),
                   sev_app_button("downloadJob", "Download again"),
                   sev_app_button("cancelJob", "Cancel"),
                   sev_app_button("removeJob", "Remove from the list", "btn-danger"),
                   sev_app_button("removeFinished", "Remove all finished", "btn-danger")))),
    bslib::card(bslib::card_header("Messages"), shiny::uiOutput("jobLog"))
  )
}


sev_page_usage <- function(config){
  bslib::card(
    bslib::card_header("Processing quota this month"),
    shiny::uiOutput("usage"),
    shiny::div(class = "actions", sev_app_button("updateUsage", "Read from Google", "btn-primary", gee = TRUE, busy = "Asking Google...")),
    shiny::p(class = "help", "Google counts all the work of the Cloud project, not only this package. Values can take some minutes to appear."),
    shiny::uiOutput("usageJobs")
  )
}


sev_page_products <- function(){
  shiny::tagList(bslib::layout_columns(
    col_widths = bslib::breakpoints(sm = 12, lg = c(4, 8)),
    bslib::card(
      bslib::card_header("Files"),
      shiny::selectizeInput("product", sev_app_label("Product", "product"), character(), options = list(maxOptions = 2000)),
      shiny::selectizeInput("productFire", sev_app_label("Go to fire", "productFire"), character(), options = list(placeholder = "The largest")),
      shiny::uiOutput("productMeaning"),
      shiny::div(class = "actions",
                 shiny::downloadButton("getProduct", "Save a copy", class = "btn-outline-secondary"),
                 # The folder is on the computer where R is running
                 shiny::conditionalPanel("/^(localhost|127[.]0[.]0[.]1)$/.test(location.hostname)",
                                         shiny::actionButton("openFolder", "Open the folder", class = "btn-outline-secondary"))),
      shiny::uiOutput("productPath")),
    shiny::div(
      bslib::card(full_screen = TRUE, bslib::card_header("Map"), leaflet::leafletOutput("productMap", height = 560)),
      shiny::uiOutput("monitorPlot"))
  ),
  bslib::card(
    bslib::card_header(class = "meta-top", "File metadata", shiny::tags$label(
      shiny::tags$input(type = "checkbox", class = "form-check-input", autocomplete = "off",
                        onclick = "this.closest('.card').classList.toggle('show-fields', this.checked)"),
      "Show the field names used in the files")),
    shiny::uiOutput("productMeta")))
}


## ----------------------------------------------------------------------------------- ##
## SERVER ----
## ----------------------------------------------------------------------------------- ##


# `keep` saves the settings outside the page, for when it is loaded again. `state` holds the
# process that follows a fire, for the same reason.
sev_app_server <- function(start, keep = function(config) NULL, state = new.env()){
  function(input, output, session){

    # Another project can have been opened after connecting. The connection is then another one.
    login      <- function(config) config[c("geeProject", "geeUser")]
    same_login <- function(saved, config) !is.null(saved) && identical(saved, login(config))

    now <- shiny::reactiveValues(config = start, fires = NULL, upload = NULL, plan = NULL,
                                 usage = NULL, checks = 0, signIn = NULL, monitor = state$monitor, run = NULL, shown = NULL, setup = 0, browse = NULL, recent = NULL,
                                 online = same_login(state$login, start) && sev_is_connected(), own = sev_app_own(start))

    # The cost of a plan depends on the settings
    shiny::observeEvent(now$config, now$counted <- NULL)

    # What R is doing, always in the same box. See app_work.R.
    work <- sev_app_work(session, function() shiny::isolate(now$online))
    tell <- function(...) work$tell(...)

    # Run something and show the error, if there is one, instead of stopping the app. With a
    # title and steps, for what takes time, the box says what is happening.
    attempt <- function(expr, title = NULL, steps = NULL){
      if(!is.null(title)){
        work$begin(title, steps)
        on.exit(work$finish())
      }
      tryCatch(withCallingHandlers(expr, sev_progress = function(p) work$progress(p)), error = function(e){
        text <- sev_app_text(conditionMessage(e))
        if(nzchar(text)) work$fail(text)
        # A login that is missing or has expired can be renewed here
        if(inherits(e, "sev_login")) shiny::showModal(sev_app_signin_window(text, now$config))
        NULL
      })
    }


    ## Sign in to Google ----

    # The browser opens from another R process, which waits for the person. The page follows it.
    shiny::observeEvent(input$signInStart, {
      log        <- tempfile(fileext = ".log")
      now$signIn <- list(process = sev_app_signin(now$config$geeUser, log), log = log, started = Sys.time())
      shiny::showModal(sev_app_signin_waiting())
    })
    shiny::observeEvent(input$signInCancel, {
      if(!is.null(now$signIn)) now$signIn$process$kill()
      now$signIn <- NULL
      shiny::removeModal()
    })
    shiny::observe({
      s <- now$signIn
      shiny::req(s)
      late <- difftime(Sys.time(), s$started, units = "secs") > SEV_APP_SIGNIN_WAIT
      if(s$process$is_alive() && !late) return(shiny::invalidateLater(1000))
      if(s$process$is_alive()) s$process$kill()
      now$signIn <- NULL
      why <- if(late) "No answer came from the browser." else sev_background_failure(s$log)
      if(late || !identical(s$process$get_exit_status(), 0L)){
        return(shiny::showModal(sev_app_signin_window(paste("The login was not completed.", why), now$config, again = TRUE)))
      }
      shiny::removeModal()
      shiny::isolate(attempt({ online(); tell("Connected to Google Earth Engine", "With the new login. Repeat what you were doing.") }, "Connecting to Google", "connect"))
    })


    ## Choose a folder or a file ----

    # `region` is for a file that only gives the limits of the region
    browse <- function(files, from, region = FALSE){
      own        <- now$config$projectDir
      now$browse <- list(files = files, region = region, dir = sev_browse_start(from), places = c(if(files && dir.exists(own)) c(`This project` = own), sev_browse_places()))
      if(!files) now$recent <- sev_recent()
      # Without a folder in the page, `unsaved()` has no answer
      changed <- !files && !isFALSE(tryCatch(unsaved(), error = function(e) FALSE))
      shiny::showModal(sev_browse_window(files, unsaved = changed, region = region))
    }
    # Folder of the project that is open, if it was saved
    current <- function() if(now$own && sev_has_project(now$config$projectDir)) now$config$projectDir
    shiny::observeEvent(input$browseProject, browse(FALSE, input$projectDir))
    shiny::observeEvent(input$browseFires,   browse(TRUE,  now$browsed %||% dirname(now$config$projectDir)))
    shiny::observeEvent(input$regionBrowse,  browse(TRUE,  now$browsed %||% dirname(now$config$projectDir), region = TRUE))

    output$browser <- shiny::renderUI({
      shiny::req(now$browse)
      sev_browse_page(now$browse$dir, now$browse$files, now$browse$places, current())
    })
    output$recent <- shiny::renderUI({
      shiny::req(now$recent)
      sev_recent_page(now$recent, current())
    })
    shiny::observeEvent(input$recentOpen, attempt(open_project(sev_browse_path(input$recentOpen))))
    shiny::observeEvent(input$recentForget, {
      sev_recent_remove(input$recentForget)
      now$recent <- sev_recent()
    })
    # The button says what it does
    shiny::observe({
      shiny::req(now$browse, !now$browse$files)
      shiny::updateActionButton(session, "browseUse", label = if(sev_has_project(now$browse$dir) && !identical(now$browse$dir, current())) "Open this project" else "Use this folder")
    })

    # A folder is opened, and a file is chosen
    go <- function(path) attempt({
      path <- sev_browse_path(path)
      if(dir.exists(path)){
        now$browse$dir <- path
      }else{
        if(!isTRUE(now$browse$files) || !grepl(SEV_BROWSE_FILES, path, ignore.case = TRUE)) stop("Choose a ", if(isTRUE(now$browse$files)) "GeoPackage, GeoJSON, KML or shapefile." else "folder.")
        now$browsed <- dirname(path)
        shiny::removeModal()
        if(isTRUE(now$browse$region)) choose_region(path, basename(path)) else choose_fires(path, basename(path))
      }
    })
    shiny::observeEvent(input$browseGo,   go(input$browseGo))
    shiny::observeEvent(input$browseOpen, go(input$browsePath))

    shiny::observeEvent(input$browseMake, attempt({
      name <- trimws(input$browseNew %||% "")
      if(!nzchar(name) || grepl("[/\\\\:*?\"<>|]", name)) stop("Write a name for the folder, without / \\ : * ? \" < > |")
      path <- sev_browse_join(now$browse$dir, name)
      if(!dir.exists(path) && !dir.create(path, showWarnings = FALSE)) stop("The folder could not be created here.")
      now$browse$dir <- path
    }))

    shiny::observeEvent(input$browseUse, attempt({
      path     <- sev_browse_path(input$browsePath)
      settings <- file.path(path, "severus.yml")
      if(!dir.exists(path)) stop("Choose a folder.")
      if((path != now$config$projectDir || !now$own) && file.exists(settings)) return(open_project(path))
      shiny::updateTextInput(session, "projectDir", value = path)
      shiny::removeModal()
      if(!file.exists(settings)) tell("A new project can start in this folder", "It is created when you save the settings.")
    }))

    # All pages start again with the settings of the project
    open_project <- function(path){
      file <- file.path(path, "severus.yml")
      data <- sev_config_values(file)$datasets
      if(length(sev_same_code(data)) > 0){
        now$repair <- path
        return(shiny::showModal(sev_app_repair_window(data)))
      }
      config <- sev_config_read(file)
      config$projectDir <- path
      now$config <- config
      now$own    <- TRUE
      keep(config)
      sev_recent_add(path)
      about      <- sev_browse_about(path)
      state$said <- c(paste(basename(path), "is open"), sprintf("%s; %s.", about$datasets, about$jobs))
      shiny::removeModal()
      session$reload()
    }

    # The app could save datasets with the same code, and then the project did not open
    shiny::observeEvent(input$repairProject, attempt({
      file <- file.path(now$repair, "severus.yml")
      vals <- sev_config_values(file)
      code <- names(sev_same_code(vals$datasets))
      keep <- vapply(seq_along(code), function(i) input[[paste0("repair", i)]] %||% "", "")
      vals$datasets <- sev_app_repair(vals$datasets, stats::setNames(keep, code))
      config <- do.call(sev_config, vals)
      file.copy(file, file.path(now$repair, "severus-old.yml"), overwrite = TRUE)
      sev_config_write(config, file, overwrite = TRUE)
      open_project(now$repair)
    }))
    if(!is.null(state$open)){
      path       <- state$open
      state$open <- NULL
      shiny::observeEvent(TRUE, attempt(open_project(path)), once = TRUE)
    }


    # The page was loaded again with another project
    if(!is.null(state$said)){
      said       <- state$said
      state$said <- NULL
      session$onFlushed(function() do.call(tell, as.list(said)), once = TRUE)
    }


    ## Next step ----

    # Kept in a value, so the page only changes when the step changes
    nextStep <- shiny::reactiveVal()
    shiny::observe(nextStep(sev_app_next(now$config, jobs(), nrow(products()), running())))
    output$nextStep <- shiny::renderUI({
      s <- nextStep()
      shiny::req(s, !isTRUE(now$run$active))   # the bar with the progress takes its place
      shiny::div(class = "next-step", shiny::strong(sprintf("Step %d of 5", s$number)), shiny::span(s$text),
                 if(!identical(input$page, s$page)) sev_app_go(s$page, paste("Go to", s$page)))
    })
    shiny::observeEvent(input$goTo, bslib::nav_select("page", input$goTo))


    # Connect if needed, but only with the name of a saved login. sev_connect() stops if it has expired.
    check_login <- function(config){
      py <- sev_python_status()
      if(!py$login) sev_login_stop("There is no saved Earth Engine login on this computer. Sign in to Google, in the window that opened.")
      if(!sev_login_ok(config$geeUser, py$logins)) sev_login_stop(sev_login_text(config$geeUser, py$logins))
    }
    online <- function(){
      other <- !is.null(state$login) && !same_login(state$login, now$config)
      if(other || (!now$online && !sev_is_connected())){
        work$step("connect")
        check_login(now$config)
      }
      if(other) sev_connect(now$config, drive = FALSE) else sev_ensure_connected(now$config, drive = FALSE)
      state$login <- login(now$config)
      now$online  <- TRUE
    }

    output$connection <- shiny::renderUI(sev_app_connection(now$online, now$config$geeProject))
    shiny::outputOptions(output, "connection", suspendWhenHidden = FALSE)   # on a phone it is inside the menu
    shiny::observeEvent(input$connectNow, {
      if(is.null(now$config$geeProject)) return(bslib::nav_select("page", "Setup"))
      attempt({ online(); tell("Connected to Google Earth Engine", paste("With the project", now$config$geeProject)) }, "Connecting to Google", "connect")
    })


    ## Setup ----

    # The settings of the page. Those of another project are never replaced by mistake.
    read_page <- function(){
      new <- sev_app_config(input, now$config)
      if(new$projectDir != now$config$projectDir && file.exists(file.path(new$projectDir, "severus.yml"))){
        stop("That folder already has a project with its own settings. Use Browse to open it.")
      }
      new
    }
    save_config <- function(config){
      now$config <- config
      dir.create(config$projectDir, showWarnings = FALSE, recursive = TRUE)
      file <- file.path(config$projectDir, "severus.yml")
      # A file that cannot be read may still have something to recover
      if(file.exists(file) && is.null(tryCatch(sev_config_read(file), error = function(e) NULL))){
        file.copy(file, file.path(config$projectDir, "severus-old.yml"), overwrite = TRUE)
      }
      sev_config_write(config, file, overwrite = TRUE)
      keep(config)
      now$own <- TRUE
      sev_recent_add(config$projectDir)
    }

    shiny::observeEvent(input$saveConfig, attempt({
      save_config(read_page())
      tell("Settings saved", paste("In", file.path(now$config$projectDir, "severus.yml")))
    }))

    shiny::observeEvent(input$connect, {
      attempt({
        save_config(read_page())
        work$step("connect")
        check_login(now$config)
        if(isTRUE(sev_connect(now$config, drive = now$config$storage == "drive"))){
          state$login <- login(now$config)
          now$online  <- TRUE
          tell("Connected to Google Earth Engine", paste("Settings saved in", file.path(now$config$projectDir, "severus.yml")))
        }
        work$step("checks")
      }, "Connecting to Google", c("save", "connect", "checks"))
      now$setup <- now$setup + 1
    })

    # TRUE, FALSE, or text if something in the page is not right
    unsaved <- shiny::reactive({
      shiny::req(input$projectDir)
      new <- tryCatch(sev_app_config(input, now$config), error = function(e) sev_app_text(conditionMessage(e)))
      if(is.character(new)) new else !sev_app_same(new, now$config)
    })
    output$unsaved <- shiny::renderUI({
      if(is.character(unsaved())) shiny::p(class = "note bad", unsaved())
      else if(unsaved()) shiny::p(class = "note warn", "There are changes that are not saved.")
    })

    # Version of the products, compared with those of the project
    output$versionNote <- shiny::renderUI({
      jobs()
      v <- tryCatch({
        n <- sev_version_numbers(input$productVersion, if(nzchar(trimws(input$productVersionFull %||% ""))) input$productVersionFull)
        sev_version_check(sev_with(now$config, productVersion = n$short, productVersionFull = n$full))
      }, error = function(e) sev_app_text(conditionMessage(e)))
      if(is.character(v)) return(note(list(ok = FALSE, text = v)))
      new <- v$version != now$config$productVersion
      shiny::tagList(
        note(list(ok = if(v$ok) TRUE else NA, text = v$message)),
        note(list(ok = TRUE, text = sprintf("Files will be called %s_RBR_NBR_..._%s_%s.tif", input$projectCode %||% "SEV", sev_ymd_date(), v$version))),
        if(new) note(list(ok = TRUE, text = "Save to use it. It is only for new jobs, which are calculated again and use quota. Jobs and files that exist keep their version.")))
    })
    # The full number starts with the same number
    shiny::observeEvent(input$productVersion, {
      v <- sev_version_text(input$productVersion)
      if(grepl("^v[0-9]{2}$", v) && !identical(sev_version_major(input$productVersionFull %||% ""), sev_version_major(v))){
        shiny::updateTextInput(session, "productVersionFull", value = sprintf("v%d.0.0", sev_version_major(v)))
      }
    }, ignoreInit = TRUE)

    # Project and contact details: for new products, and also for those that exist
    different <- shiny::reactive({
      now$details
      products()
      sev_meta_different(now$config, empty = TRUE)   # the files say the same as the page
    })
    output$detailsNote <- shiny::renderUI({
      new   <- vapply(SEV_META_DETAILS, function(x) trimws(input[[x]] %||% ""), "")
      saved <- vapply(SEV_META_DETAILS, function(x) now$config[[x]] %||% "", "")
      n     <- if(identical(new, saved)) length(different()) else 0
      shiny::tagList(
        if(nzchar(new[["ProjectWebsite"]]) && !grepl("^https?://[^[:space:]]+$", new[["ProjectWebsite"]]))
          note(list(ok = NA, text = "Write the full address of the website, for example https://example.org.")),
        if(nzchar(new[["ContactEmail"]]) && !grepl("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", new[["ContactEmail"]]))
          note(list(ok = NA, text = "This does not look like an email address.")),
        if(!identical(new, saved)) note(list(ok = TRUE, text = "Save to use them in new products. After that, you can also write them in the products that you already have.")),
        if(n > 0) shiny::tagList(
          note(list(ok = NA, text = sprintf("The metadata of %s in this project is different from these details.", sev_app_count(n, "product")))),
          shiny::div(class = "actions", shiny::actionButton("updateMeta", "Write them there too", class = "btn-outline-secondary btn-sm"))))
    })
    shiny::observeEvent(input$updateMeta, {
      details <- sev_meta_details(now$config, empty = TRUE)
      shiny::showModal(shiny::modalDialog(
        title = sprintf("Change the metadata of %s?", sev_app_count(length(different()), "product")),
        shiny::p("These details replace the ones in the metadata files:"),
        shiny::tags$dl(lapply(names(details), function(nm) shiny::tagList(shiny::tags$dt(nm), shiny::tags$dd(if(nzchar(details[[nm]])) details[[nm]] else "(empty)")))),
        shiny::p(class = "help", "The rasters and the rest of the metadata do not change, and nothing is calculated again."),
        footer = shiny::tagList(shiny::modalButton("Cancel"), shiny::actionButton("updateMetaYes", "Change", class = "btn-primary"))))
    })
    shiny::observeEvent(input$updateMetaYes, {
      shiny::removeModal()
      done <- attempt(sev_meta_update(empty = TRUE, config = now$config), "Writing the metadata", "metadata")
      if(!is.null(done)) tell(paste("Metadata changed in", sev_app_count(length(done), "product")))
      now$details <- (now$details %||% 0) + 1
    })

    # Python is only looked at when the app opens and after connecting, because it takes some
    # seconds. The page is shown first.
    session$onFlushed(function() now$setup <- shiny::isolate(now$setup) + 1, once = TRUE)
    python <- shiny::reactive(if(now$setup > 0) sev_python_status())
    setup  <- shiny::reactive(if(!is.null(python())) sev_setup_table(now$config, python()))
    output$checks <- shiny::renderUI({
      x <- setup()
      if(is.null(x)) return(sev_app_looking())
      lapply(seq_len(nrow(x)), function(i){
        here <- if(!x$ok[i]) SEV_APP_CHECKS[x$check[i]] else NA
        sev_app_check(x$check[i], x$ok[i], if(is.na(here)) x$detail[i] else here)
      })
    })

    # The list of logins is only filled again if it changes
    logins <- shiny::reactiveVal()
    shiny::observe(logins(python()$logins))
    shiny::observeEvent(logins(), {
      user <- input$geeUser %||% ""
      shiny::updateSelectInput(session, "geeUser", choices = sev_app_logins(user, logins()), selected = user)
    })


    ## Region ----

    # The numbers have the region: buttons change them, and the map shows them
    region <- shiny::debounce(shiny::reactive(tryCatch(sev_app_region(input), error = function(e) sev_app_text(conditionMessage(e)))), 300)
    box    <- shiny::reactive(if(is.character(region())) NULL else region())
    set_region <- function(b) for(nm in c("xmin", "ymin", "xmax", "ymax")){
      shiny::updateNumericInput(session, nm, value = if(is.null(b)) NA else b[[nm]])
    }

    output$regionMap <- leaflet::renderLeaflet(sev_app_show_region(sev_app_base_map(), shiny::isolate(box())))
    shiny::observeEvent(box(), sev_app_show_region(leaflet::leafletProxy("regionMap"), box()), ignoreNULL = FALSE, ignoreInit = TRUE)

    shiny::observeEvent(input$regionDrawn, {
      b <- as.numeric(input$regionDrawn)
      set_region(sev_app_box(b[1], b[2], b[3], b[4]))
    })
    shiny::observeEvent(input$regionView, attempt({
      b <- input$regionMap_bounds
      if(is.null(b)) stop("Move the map first.")
      set_region(sev_app_box(b$west, b$south, b$east, b$north))
    }))
    shiny::observeEvent(input$regionFires, attempt({
      f <- now$fires
      if(is.null(f) || all(sf::st_is_empty(f))) stop("Show some fires on the map of the Fires page first.")
      set_region(sev_app_fires_box(f))
    }))
    shiny::observeEvent(input$regionClear, set_region(NULL))

    # The box around the shapes of a file, which is only read
    choose_region <- function(path, name) attempt({
      now$area <- sev_app_file_region(path, name)
      set_region(now$area$box)
      tell(paste("Region set from", now$area$name), "Save the settings to keep it.")
    }, "Reading the file", "region")
    shiny::observeEvent(input$regionFile, choose_region(input$regionFile$datapath, input$regionFile$name))

    # Only while the numbers are still those of the file
    output$regionFrom <- shiny::renderUI({
      a <- now$area
      if(is.null(a) || !isTRUE(all.equal(unname(a$box), unname(box())))) return(NULL)
      sev_app_choice("file-circle-check", a$name, paste("The region is the box around its", if(a$n == 1) "shape." else paste0(sev_app_count(a$n, "shape"), ".")), "Region from the file")
    })

    note <- function(x) shiny::p(class = paste("note", if(is.na(x$ok)) "warn" else if(x$ok) "help" else "bad"), x$text)
    output$regionNote <- shiny::renderUI({
      r <- region()
      note(if(is.character(r)) list(ok = FALSE, text = r) else list(ok = TRUE, text = sev_app_region_note(r)))
    })
    output$crsNote <- shiny::renderUI({
      d <- now$config$datasets
      note(sev_app_crs_note(input$crs, box(), length(d) > 0 && all(vapply(d, function(x) !is.null(x$file), logical(1)))))
    })


    ## Fires ----

    choose_fires <- function(path, name) attempt({
      now$upload <- NULL
      now$upload <- sev_app_upload(path, name, now$config)
      title      <- gsub("[_ ]+", " ", tools::file_path_sans_ext(basename(name)))
      shiny::updateTextInput(session, "fireName", value = title)
      shiny::updateTextInput(session, "fireCode", value = sev_app_code(title, used_codes()))
      do.call(tell, as.list(sev_app_found(now$upload, "file")))
    }, "Reading the file", "file")
    shiny::observeEvent(input$fireFile, choose_fires(input$fireFile$datapath, input$fireFile$name))

    output$fireChosen <- shiny::renderUI({
      if(is.null(now$upload)) return(shiny::p(class = "help", "No file yet."))
      sev_app_choice("file-circle-check", basename(now$upload$path), paste("In the project folder:", now$upload$path), "Selected file")
    })

    used_codes <- function() vapply(unname(now$config$datasets), function(x) x$code, "")

    # Tables of the Google Cloud project
    get_assets <- function() attempt({
      online()
      work$step("assets")
      before     <- now$assets
      now$assets <- sev_ee_assets(now$config)
      if(length(now$assets) == 0) tell("Your project has no tables", "You can write the path of another asset.")
      else tell(paste(sev_app_count(length(now$assets), "table"), "in your project"), "Choose one in the list, or write the path of another asset.")
      # The same list is not sent again: it would undo what was chosen while R was waiting
      if(!identical(before, now$assets)) shiny::updateSelectizeInput(session, "fireAsset", choices = c("Choose an asset" = "", now$assets), selected = input$fireAsset %||% "")
    }, "Asking for your assets", "assets")
    shiny::observeEvent(input$getAssets, get_assets())
    shiny::observeEvent(input$fireSource, if(input$fireSource == "asset" && now$online && is.null(now$assets)) get_assets())

    shiny::observeEvent(input$fireAsset, {
      now$asset <- NULL
      if(!nzchar(input$fireAsset)) return()
      now$asset <- attempt({
        online()
        work$step("fields")
        new <- c(list(path = input$fireAsset), sev_app_fields(sev_ee_asset_sample(input$fireAsset)))
        do.call(tell, as.list(sev_app_found(new, "asset")))
        new
      }, paste("Reading", basename(input$fireAsset)), "fields")
      if(is.null(now$asset)) return()
      title <- gsub("[_ ]+", " ", basename(input$fireAsset))
      shiny::updateTextInput(session, "fireName", value = title)
      shiny::updateTextInput(session, "fireCode", value = sev_app_code(title, used_codes()))
    })

    output$publicText <- shiny::renderUI({
      shiny::req(input$firePublic)
      shiny::p(class = "help", SEV_APP_PUBLIC[[input$firePublic]]$text)
    })

    # What is known about the file or asset that was chosen
    found <- shiny::reactive(switch(input$fireSource %||% "", file = now$upload, asset = now$asset))

    output$fireFields <- shiny::renderUI({
      f <- found()
      if(is.null(f)) return(NULL)
      label <- sev_app_label
      asset <- identical(input$fireSource, "asset")
      shiny::tagList(
        shiny::selectInput("dateField", label("Field with the ignition date", "dateField"),
                           c(stats::setNames("", if(asset) "(choose)" else "(the file has no dates)"), f$fields), f$date),
        shiny::conditionalPanel("input.dateField != ''", shiny::selectizeInput(
          "dateFormat", label("How dates are written", "dateFormat"),
          c("2024-08-31 (automatic)" = "auto", "2024/08/31" = "yyyy/MM/dd", "31/08/2024" = "dd/MM/yyyy", "08/31/2024" = "MM/dd/yyyy", "31-08-2024" = "dd-MM-yyyy",
            "31.08.2024" = "dd.MM.yyyy", "20240831" = "yyyyMMdd", "Number of Earth Engine (time)" = "time",
            if(!(f$format %in% c("", "yyyy/MM/dd", "dd/MM/yyyy", "MM/dd/yyyy", "dd-MM-yyyy", "dd.MM.yyyy", "yyyyMMdd", "time"))) f$format),
          if(nzchar(f$format)) f$format else "auto", options = list(create = TRUE))),
        shiny::uiOutput("dateNote"),
        shiny::selectInput("idField", label("Field that identifies each fire", "idField"), c("(none)" = "", f$fields), f$id),
        shiny::selectInput("areaField", label("Field with the area in hectares", "areaField"), c("(calculate)" = "", f$fields), f$area))
    })

    # How dates are read, or a calendar for each fire if there are none
    undated <- shiny::reactive({
      shiny::req(identical(input$fireSource, "file"), now$upload, identical(input$dateField, "") || length(now$upload$fields) == 0)
      # Only a new file or field changes this, and not the settings
      x <- attempt(sev_app_undated(now$upload, shiny::isolate(now$config), input$idField))
      shiny::req(x)
    })
    shiny::observeEvent(undated(), {
      now$fires  <- undated()
      now$origin <- NULL
    })

    output$dateNote <- shiny::renderUI({
      f <- found()
      shiny::req(f)
      field <- input$dateField %||% ""
      if(nzchar(field) && field %in% f$fields){
        asset <- identical(input$fireSource, "asset")
        x     <- sev_app_date_note(f$sample[[field]], sev_app_format(input$dateFormat), asset)
        # Numbers of an asset cannot be compared with a day
        ask   <- !is.null(x$january) && !(asset && is.numeric(f$sample[[field]]))
        other <- sev_app_other_dates(field, f$dates)
        return(shiny::tagList(note(x), if(!is.null(other)) note(list(ok = NA, text = other)), if(ask) shiny::checkboxInput("noJanuary", sev_app_label("Leave out fires of 1 January", "noJanuary"), FALSE)))
      }
      if(!identical(input$fireSource, "file")) return(NULL)
      x <- undated()
      if(nrow(x) > SEV_APP_MAX_DATES){
        return(note(list(ok = FALSE, text = sprintf("The file has %d fires without dates. Add a field with the ignition date of each fire to the file.", nrow(x)))))
      }
      shiny::tagList(
        shiny::p(if(nrow(x) == 1) "When did the fire start?" else "When did each fire start? The numbers are on the map.", sev_app_tip("fireDates")),
        # Empty calendars, so a date is never accepted by mistake. shiny gives a warning for that.
        lapply(seq_len(nrow(x)), function(i) suppressWarnings(shiny::dateInput(
          paste0("fireDate", i), sprintf("Fire %s, %s ha", x$fire_id[i], format(round(x$area_ha[i]), big.mark = ",")), value = NA,
          min = "1984-01-01", max = Sys.Date(), format = "yyyy-mm-dd", startview = "decade"))))
    })

    shiny::observeEvent(input$useFires, attempt({

      source <- input$fireSource
      new <- if(identical(input$fireSource, "file") && !is.null(now$upload) && !nzchar(input$dateField %||% "")){
        x    <- undated()
        if(nrow(x) > SEV_APP_MAX_DATES) stop("Add a field with the ignition date of each fire to the file.")
        date <- lapply(seq_len(nrow(x)), function(i) input[[paste0("fireDate", i)]])
        if(any(vapply(date, function(d) length(d) != 1 || is.na(d), logical(1)))) stop("Choose the ignition date of each fire in the calendar.")
        sev_app_dated(x, do.call(c, date), now$upload, input, now$config)
      }else{
        sev_app_dataset(input, now$upload, now$asset)
      }
      fires <- if(!is.null(new$file)) sev_file_fires(new, now$config)   # read it now, to find problems

      config <- now$config
      config$datasets[[new$name]] <- new
      same   <- sev_same_code(config$datasets)[[new$code]]
      if(length(same) > 1){
        stop(sprintf("The code %s is already used by the dataset %s. Write another code (%s is free), or use the name %s to replace that dataset.",
                     new$code, setdiff(same, new$name)[1], sev_app_code(new$name, used_codes()), setdiff(same, new$name)[1]))
      }
      now$newest <- new$name
      work$step("save")
      if(now$own) save_config(config) else now$config <- config
      tell(paste(new$name, "is ready to use in the Plan page"), if(!now$own) "Save the settings to keep it.")
      if(!is.null(fires)){
        work$step("draw")
        now$fires  <- fires
        now$shown  <- paste0(new$name, ", all years")
        now$origin <- list(gee = FALSE, text = sprintf("From %s, at %s.", new$file, format(Sys.time(), "%H:%M")))
        tell(paste(sev_app_count(nrow(fires), "fire"), "on the map."))
      }else if(source == "asset" && now$online){
        # The last year goes to the map, if it is known to be quick
        y <- years(new$name)
        tell(sev_app_total(y))
        y <- y[which.max(y$year), ]
        if(isTRUE(y$n <= SEV_APP_QUICK_FIRES)) show_fires(new$name, y$year, input$showSize %||% 10)
        else tell("To see them on the map, choose the years below and use Show on the map.")
      }else tell("To see the fires on the map, choose the years below and use Show on the map.")
    }, paste("Loading", if(identical(input$fireSource, "public")) input$firePublic else trimws(input$fireName %||% "the fires")),
       switch(input$fireSource, file = c("file", "save", "draw"), asset = c("save", "count", "shapes", "draw"), "save")))

    output$datasets <- shiny::renderUI({
      d <- now$config$datasets
      shiny::req(length(d) > 0)
      shiny::tagList(
        shiny::h6(class = "mt-3", "In this project, ready to use in the Plan page:"),
        lapply(d, function(x) shiny::div(class = "check-row", shiny::div(shiny::strong(x$name), sprintf("(%s)", x$code), sev_app_source(x)))))
    })

    shiny::observe({
      n    <- names(now$config$datasets)
      last <- now$newest %||% utils::tail(n, 1)
      shiny::updateSelectInput(session, "showDataset", choices = n, selected = last)
      shiny::updateSelectInput(session, "dataset", choices = n, selected = last)
    })

    # Years with fires. Answers are kept, because assets are read from Earth Engine.
    known <- state$known %||% new.env()
    state$known <- known
    years <- function(name){
      d <- now$config$datasets[[name %||% ""]]
      if(is.null(d)) return(NULL)
      key <- paste(jsonlite::toJSON(unclass(d), null = "null"), paste(now$config$region, collapse = " "), now$config$fireYearStart, now$online)
      if(is.null(known[[key]])){
        ask <- function() tryCatch(sev_app_years(d, now$config, now$online), error = function(e) NULL)
        known[[key]] <- list(if(now$online && is.null(d$file) && !sev_app_is_public(d)) attempt(ask(), paste("Looking at", name), "count") else ask())
      }
      known[[key]][[1]]
    }
    shiny::observe({
      # All the years of a file are on the map
      y    <- years(input$showDataset)
      last <- max(y$year, if(is.null(y)) sev_last_year())
      file <- shiny::isolate(now$config$datasets[[input$showDataset %||% ""]]$file)
      shiny::updateSelectizeInput(session, "showYear", choices = sev_app_year_choices(y), selected = if(is.null(file) || is.null(y)) last else y$year)
    })
    shiny::observe({
      y    <- years(input$dataset)
      kept <- intersect(shiny::isolate(input$years), if(is.null(y)) 1984:9999 else y$year)
      shiny::updateSelectizeInput(session, "years", choices = sev_app_year_choices(y),
                                  selected = if(length(kept) > 0) kept else if(!is.null(y)) max(y$year))
    })

    show_fires <- function(name, year, size){
      if(is.na(size)) size <- 0
      d     <- now$config$datasets[[name]]
      gee   <- is.null(d$file)
      year  <- sort(as.integer(year))
      steps <- c(if(gee) "shapes" else "file", "draw")
      attempt({
        if(gee) online()
        start <- Sys.time()
        # Years with more fires take longer
        n     <- years(name)$n[match(year, years(name)$year)]
        if(length(n) == 0 || anyNA(n)) n <- rep(1, length(year))
        ends  <- c(0, cumsum(n) / sum(n))
        all   <- lapply(seq_along(year), function(i){
          if(gee) work$step("shapes", year[i], ends[c(i, i + 1)])
          sev_fires_get(name, year[i], minFireSize = size, config = now$config)
        })
        took   <- sev_app_seconds(difftime(Sys.time(), start, units = "secs"))
        broken <- sum(vapply(all, function(x) as.numeric(attr(x, "broken") %||% 0), 0))
        all    <- all[vapply(all, nrow, 1L) > 0]
        f      <- if(length(all) == 0) sev_no_fires() else do.call(rbind, all)

        # The page makes the checks and the map after this
        work$step("draw")
        now$fires  <- f
        which      <- paste0(if(setequal(year, years(name)$year) && length(year) > 1) "all years" else paste(year, collapse = ", "), if(size > 0) sprintf(", fires of %s ha or more", format(size)))
        now$shown  <- paste0(name, ", ", which)
        now$origin <- list(gee = gee, text = sprintf("From %s, at %s.", if(gee) paste("Google Earth Engine, in", took) else d$file, format(Sys.time(), "%H:%M")))
        if(nrow(f) == 0) tell("There are no fires in these years", if(size > 0) sprintf("None of %s ha or more. Try other years or a smaller size.", format(size)))
        else tell(sprintf("%s on the map: %s.", sev_app_count(nrow(f), "fire"), which))
        if(broken > 0) tell(paste(sev_app_count(broken, "fire"), "with a broken polygon left out. Jobs leave them out too."))
      }, paste("Loading", name), steps)
    }
    shiny::observeEvent(input$showFires, {
      shiny::req(input$showDataset, input$showYear)
      show_fires(input$showDataset, input$showYear, input$showSize)
    })
    # Buttons have the logo only when they ask something to Google
    shiny::observe({
      d <- now$config$datasets[[input$showDataset %||% ""]]
      shiny::updateActionButton(session, "showFires", icon = if(!is.null(d) && is.null(d$file)) sev_app_gee_icon() else character())
    })
    output$datasetYears <- shiny::renderUI({
      d <- now$config$datasets[[input$showDataset %||% ""]]
      shiny::req(d)
      y <- years(input$showDataset)
      shiny::tagList(sev_app_source(d), sev_app_year_columns(y, input$showYear),
                     if(is.null(y) && is.null(d$file) && !now$online) shiny::p(class = "help", "The number of fires of each year is shown after connecting."))
    })
    output$mapTitle <- shiny::renderUI(if(is.null(now$shown)) "Map" else paste("Map:", now$shown))

    # Year and size go to the Plan page with the dataset
    shiny::observeEvent(input$planFires, {
      shiny::req(input$showDataset, input$showYear)
      shiny::updateSelectInput(session, "dataset", selected = input$showDataset)
      shiny::updateSelectizeInput(session, "years", choices = sev_app_year_choices(years(input$showDataset)), selected = input$showYear)
      if(!is.na(input$showSize)) shiny::updateNumericInput(session, "minFireSize", value = input$showSize)
      bslib::nav_select("page", "Plan")
      bslib::nav_select("planType", "Catalogue")
    })

    output$fireMap <- leaflet::renderLeaflet(sev_app_fire_map(now$fires, sev_app_background(shiny::isolate(input$fireMap_groups))))

    # A click on a fire
    shiny::observeEvent(now$fires, now$picked <- NULL, ignoreNULL = FALSE)
    shiny::observeEvent(input$fireMap_shape_click,  now$picked <- input$fireMap_shape_click$id)
    shiny::observeEvent(input$fireMap_marker_click, now$picked <- input$fireMap_marker_click$id)
    # Without any date, the map is only to find the calendar of each fire
    canPick <- shiny::reactive(!is.null(now$fires) && !all(is.na(now$fires$fire_date)))
    picked  <- shiny::reactive({
      i <- if(canPick()) match(now$picked %||% "", now$fires$fire_id) else NA
      if(!is.na(i)) now$fires[i, ]
    })
    shiny::observeEvent(picked(), sev_app_show_picked(leaflet::leafletProxy("fireMap"), picked()), ignoreNULL = FALSE, ignoreInit = TRUE)
    output$firePicked <- shiny::renderUI({
      if(!canPick()) return(NULL)
      f <- picked()
      if(is.null(f)) return(sev_app_no_choice("location-dot", "Click a fire on the map to select it. You can then follow it over time."))
      sev_app_choice("location-dot", paste("Fire", f$fire_id), sev_app_fire_facts(f), "Selected fire",
                     if(!is.na(f$fire_date)) shiny::actionButton("followFire", "Follow this fire", class = "btn-primary btn-sm"))
    })
    shiny::observeEvent(input$followFire, {
      fill_monitor(now$picked)
      bslib::nav_select("page", "Plan")
      bslib::nav_select("planType", "Follow a fire")
    })

    output$fireChecks <- shiny::renderUI({
      if(is.null(now$fires)) return(shiny::div(class = "empty", "Choose a dataset to see its fires."))
      f <- now$fires
      p <- sev_fires_check(f)
      shiny::tagList(
        shiny::div(shiny::strong(sprintf("%s, %s ha.", sev_app_count(nrow(f), "fire"), format(round(sum(f$area_ha)), big.mark = ","))),
                   if(!is.null(now$origin)) shiny::div(class = "source", sev_app_where(now$origin$gee, small = TRUE), now$origin$text)),
        if(nrow(p) == 0) sev_app_check("Dates and shapes", TRUE, "No problems found."),
        lapply(seq_len(nrow(p)), function(i){
          sev_app_check(p$check[i], if(p$type[i] == "error") FALSE else NA, sprintf("%s: %s", sev_app_count(p$n[i], "fire"), p$fires[i]))
        }))
    })

    # Fires with date and shape, the largest first
    fill_monitor <- function(selected = NULL){
      f <- now$fires[!is.na(now$fires$fire_date) & !sf::st_is_empty(now$fires), ]
      f <- f[order(-f$area_ha), ]
      choices <- stats::setNames(f$fire_id, sprintf("%s, %s, %s ha", f$fire_id, f$fire_date, format(round(f$area_ha), trim = TRUE)))
      shiny::updateSelectizeInput(session, "monFires", choices = choices, selected = selected, server = TRUE)
      if(nrow(f) > 0) shiny::updateDateInput(session, "exampleDate", value = f$fire_date[1])
    }
    shiny::observeEvent(now$fires, fill_monitor())


    ## Plan ----

    tasks <- function(){
      if(is.null(input$dataset) || input$dataset == "") stop("Choose the burned areas first, in the Fires page.")
      if(length(input$years) == 0) stop("Choose at least one fire year.")
      if(length(input$satCode) == 0) stop("Choose at least one satellite.")
      if(length(input$baseIndex) == 0) stop("Choose at least one spectral index.")
      if(length(input$postFireRef) == 0) stop("Choose at least one time window.")
      if(length(input$indicators) == 0) stop("Choose at least one severity indicator.")
      if(is.na(input$window) || is.na(input$minFireSize)) stop("Write the length of the windows and the smallest fire.")
      month <- suppressWarnings(as.numeric(input$postFireRef))
      if(anyNA(month) || any(month < 1 | month > SEV_APP_MAX_MONTHS | month %% 1 != 0)) stop("Time windows can end from 1 to ", SEV_APP_MAX_MONTHS, " months after the fire.")
      sev_app_tasks(input, now$config)
    }

    # RBR and RDT are for the burn ratios: say which indices only get DELTA
    output$indicatorNote    <- shiny::renderUI(indicator_note(input$baseIndex, input$indicators))
    output$monIndicatorNote <- shiny::renderUI(indicator_note(input$monIndex, input$monIndicators))
    indicator_note <- function(index, indicators){
      text <- sev_app_indicator_note(index, indicators, now$config)
      if(!is.null(text)) note(list(ok = NA, text = text))
    }

    # The plan follows the page. It is a table, or a text with what is missing.
    plan <- shiny::debounce(shiny::reactive({
      tryCatch(sev_job_plan(tasks(), config = now$config), error = function(e) sev_app_text(conditionMessage(e)))
    }), 400)

    # With the number of fires and the cost, if they were asked for this plan
    planned <- shiny::reactive({
      p <- plan()
      if(is.data.frame(p) && identical(p[SEV_JOB_FIELDS], now$counted[SEV_JOB_FIELDS])) now$counted else p
    })

    shiny::observeEvent(input$countPlan, {
      now$counted <- attempt({
        t <- tasks()
        online()
        work$step("cost")
        p <- sev_job_plan(t, count = TRUE, config = now$config)
        if(all(is.na(p$nFires))) tell("None of these jobs can be calculated yet", "The table says why, in Notes.")
        else tell(sprintf("About %s EECU-hours", signif(sum(p$eecuEstimate, na.rm = TRUE), 2)),
                  sprintf("For %s. The number of fires and the cost of each one are in the table.", sev_app_count(sum(!is.na(p$nFires)), "job")))
        p
      }, "Counting fires and cost", "cost")
    })

    output$planSummary <- shiny::renderUI({
      p <- planned()
      if(is.character(p)) return(shiny::p(class = "note warn mt-3", p))
      files <- sum(lengths(strsplit(p$indicators, ",")))
      shiny::tagList(shiny::p(class = "mt-3", shiny::strong(sprintf("%s, %s.", sev_app_count(nrow(p), "job"), sev_app_count(files, "file"))),
               if(any(!p$ok)) shiny::span(class = "bad", sprintf(" %d cannot be calculated: see the notes.", sum(!p$ok))),
               if(!isTRUE(input$provisional)) sev_app_waiting(p),
               if(identical(input$batches, "1") && !isTRUE(all((p$nFires %||% NA) == 1))) shiny::span(class = "warn",
                 " One batch can use several times more of the quota than Automatic, and it is not always faster.",
                 if(any(p$nFires > SEV_MANY_FIRES, na.rm = TRUE)) sprintf("With more than %d fires it can also be too complex for Google. It is then divided in two.", SEV_MANY_FIRES)),
               if(!is.null(p$eecuEstimate)) sprintf(" About %s EECU-hours. Real cost can be several times higher or lower.", signif(sum(p$eecuEstimate, na.rm = TRUE), 2))),
        plan_names(p))
    })
    # The name of the first file, where the version can be seen before anything is calculated
    plan_names <- function(p){
      file  <- tryCatch(basename(sev_product_paths(as.list(p[1, ]), now$config)[1]), error = function(e) NULL)
      check <- tryCatch(sev_version_check(now$config), error = function(e) list(ok = TRUE))
      if(is.null(file)) return(NULL)
      shiny::p(class = "note", "Name of the first file: ", shiny::tags$code(file), shiny::br(),
               sprintf("The version is %s. ", now$config$productVersion), if(!check$ok) shiny::span(class = "warn", check$message, " "),
               "To change it, open \"Names and version of the products\" in Setup. ", sev_app_go("Setup", "Go to Setup", "btn-link btn-sm p-0 align-baseline"))
    }
    shiny::observe({
      p <- planned()
      n <- if(is.data.frame(p)) sum(p$ok) else 0
      shiny::updateActionButton(session, "addJobs", label = if(n > 0) paste("Add", sev_app_count(n, "job")) else "Add to jobs", disabled = n == 0)
    })

    output$plan <- DT::renderDT({
      p <- planned()
      shiny::req(is.data.frame(p))
      sev_app_table(sev_app_plan_rows(p, isTRUE(input$provisional)), selection = "none")
    })

    output$windows <- shiny::renderUI({
      shiny::req(input$exampleDate, length(input$satCode) > 0, length(input$postFireRef) > 0, !is.na(input$window))
      if(min(as.numeric(input$postFireRef)) < input$window) return(note(list(ok = FALSE, text = "A window cannot be longer than its last month.")))
      w <- sev_app_windows(input$exampleDate, input$satCode[1], input$postFireRef, input$window, now$config)
      shiny::tagList(
        sev_app_window_plot(w, input$exampleDate),
        shiny::p(class = "help", "Before and after are always in the same season, so its changes do not look like damage. The period before is never after the fire.", sev_app_drift(input$exampleDate, input$postFireRef)))
    })

    shiny::observeEvent(input$addJobs, {
      n <- attempt({
        t  <- tasks()
        p  <- sev_job_plan(t, config = now$config)
        if(!any(p$ok)) stop("None of these can be calculated. See the notes in the table.")
        # The others are left out, as the button says
        t  <- t[sev_job_key(t) %in% sev_job_key(p[p$ok, ]), ]
        divide <- sev_check_batches(input$batches %||% now$config$batches) %||% "auto"
        length(sev_job_add(t, provisional = input$provisional, config = sev_with(now$config, batches = divide)))
      })
      if(!is.null(n)){
        if(n == 0) tell("These jobs are already in the list", "Another number of batches is used if they have not started.")
        else tell(paste(sev_app_count(n, "job"), "added"), "Use Run in the Jobs page.")
        now$checks <- now$checks + 1
      }
    })


    ## Follow a fire ----

    output$monChosen <- shiny::renderUI({
      f <- now$fires[now$fires$fire_id %in% input$monFires, ]
      if(is.null(now$fires) || nrow(f) == 0) return(NULL)
      if(nrow(f) == 1) return(sev_app_choice("location-dot", paste("Fire", f$fire_id), sev_app_fire_facts(f), "Fire to follow"))
      sev_app_choice("location-dot", sev_app_count(nrow(f), "fire"), sev_app_some(f$fire_id), "Fires to follow")
    })

    output$monSummary <- shiny::renderUI({
      f <- now$fires[now$fires$fire_id %in% input$monFires, ]
      if(is.null(now$fires) || nrow(f) == 0) return(shiny::p(class = "note warn mt-3", "Choose at least one fire."))
      shiny::req(input$monMonths >= input$monStep, input$monStep >= 1)
      cost <- tryCatch(sev_monitor_plan(f, input$monSat, input$monIndex, input$monMonths, input$monStep, control = ring(),
                                        modisProduct = modis(), config = now$config), error = function(e) conditionMessage(e))
      shiny::tagList(
        shiny::p(class = "mt-3 mb-1", sev_app_periods(f$fire_date, input$monMonths, input$monStep, length(input$monIndicators))),
        if(is.character(cost)) note(list(ok = NA, text = cost)) else shiny::p(class = "help", sev_app_monitor_cost(cost)))
    })
    modis <- function() if(input$monSat %in% c("MOD", "MYD")) sev_app_modis(input$monSat, input$monIndex) else NA
    ring  <- function(){
      if(!isTRUE(input$monControl)) return(NULL)
      sev_control_ring(input$monGap, input$monWidth, exclude = if(isTRUE(input$monExclude)) now$fires, water = isTRUE(input$monWater))
    }

    shiny::observeEvent(input$startMonitor, attempt({
      if(length(input$monFires) == 0) stop("Choose at least one fire.")
      if(is.na(input$monMonths) || input$monMonths > SEV_APP_MAX_MONTHS) stop("Follow a fire for up to ", SEV_APP_MAX_MONTHS, " months.")
      if(!is.null(now$monitor) && now$monitor$process$is_alive()) stop("Wait for the current one to finish.")
      fires  <- now$fires[now$fires$fire_id %in% input$monFires, ]
      folder <- file.path(now$config$projectDir, "monitor")
      log    <- sev_background_log(now$config, "monitor")
      shown  <- sev_app_indicators(input$monIndex, input$monIndicators, now$config)
      if(length(shown) == 0) stop(input$monIndex, " is only calculated with DELTA: add it to the severity indicators.")
      args   <- list(fires = fires, satCode = input$monSat, modisProduct = modis(), baseIndex = input$monIndex, indicators = shown,
                     months = input$monMonths, step = input$monStep, stats = input$monStats || input$monControl,
                     control = ring(),
                     adjust = input$monControl && input$monAdjust, folder = folder, config = now$config)
      p <- sev_background(function(args){
        out <- do.call(severus::sev_monitor_fire, args)
        saveRDS(out, file.path(args$folder, "last-result.rds"))
      }, args, log)
      now$monitor <- state$monitor <- list(process = p, log = log, started = Sys.time(), fires = nrow(fires), folder = folder, ended = FALSE)
      shiny::showModal(sev_app_has_started(
        paste0("Following ", sev_app_count(nrow(fires), "fire"), "."),
        "The bar at the top of the page shows what is happening. If you close the app, the new rasters are in the Products page when you open it again.", now$config$projectDir))
    }))

    output$monStatus <- shiny::renderUI({
      m <- now$monitor
      if(is.null(m)) return(NULL)
      if(m$process$is_alive()) shiny::invalidateLater(3000)
      shiny::tagList(shiny::h6(class = "mt-3", "Messages"), shiny::pre(class = "log", sev_app_log(m$log)))
    })


    ## Jobs ----

    # Read the database again when it changes
    jobs <- shiny::reactivePoll(2000, session,
      checkFunc = function(){
        db <- sev_db_path(now$config)
        paste(c(as.numeric(file.mtime(c(db, paste0(db, "-wal")))), now$config$projectDir, now$checks), collapse = " ")
      },
      valueFunc = function(){
        if(!file.exists(sev_db_path(now$config))) return(NULL)
        sev_job_list(config = now$config)
      })

    running <- shiny::reactive({
      shiny::invalidateLater(3000)
      now$checks
      sev_job_running(now$config)
    })

    output$runStatus <- shiny::renderUI({
      j <- jobs()
      n <- if(is.null(j)) 0 else sum(j$status %in% c("ready", "waiting", "running"))
      if(isTRUE(now$run$active)) shiny::p(class = "ok", "Running. The bar at the top of the page shows the progress.")
      else if(n > 0){
        cost <- sum(j$eecuEstimate[j$status %in% c("ready", "waiting", "running")], na.rm = TRUE)
        shiny::p(sprintf("Not running. %s to do.", sev_app_count(n, "job")), if(cost > 0) sprintf(" About %s EECU-hours.", signif(cost, 2)))
      }
      else shiny::p(class = "help", "Nothing to run.")
    })
    shiny::observe({
      j  <- jobs()
      on <- isTRUE(now$run$active)
      shiny::updateActionButton(session, "runJobs",  label = if(on) "Running..." else "Run", disabled = on || is.null(j) || !any(j$status %in% c("ready", "waiting", "running")))
      shiny::updateActionButton(session, "stopJobs", disabled = !on)
    })


    ## Progress of the work ----

    # The bar at the top. These values only change when there is something new to show.
    working   <- shiny::reactiveVal()
    following <- shiny::reactiveVal()
    runLog    <- function() file.path(now$config$projectDir, "work", "background.log")
    title     <- function(text, ended = FALSE) session$sendCustomMessage("sevTitle", list(text = text, ended = ended))

    # A run is also seen when it started before this page was opened
    shiny::observe({
      on  <- running()
      run <- shiny::isolate(now$run)
      if(on && !isTRUE(run$active)) now$run <- list(active = TRUE, started = sev_app_started(runLog()))
      if(!on && isTRUE(run$active)){
        now$run <- list(active = FALSE)
        jobs    <- tryCatch(sev_job_list(config = shiny::isolate(now$config)), error = function(e) NULL)
        stopped <- grepl("Stopped. Run again", shiny::isolate(sev_app_log(runLog())), fixed = TRUE)
        result  <- sev_app_result(jobs, run$started, failure = shiny::isolate(sev_app_failure(runLog())), stopped = stopped)
        title(paste(result$title, "- severus"), ended = TRUE)
        shiny::showModal(sev_app_ended(result))
      }
    })

    shiny::observe({
      now$checks
      run <- now$run
      if(!isTRUE(run$active)) return(working(NULL))
      shiny::invalidateLater(5000)
      j <- jobs()
      x <- tryCatch({
        last  <- sev_db(now$config, function(con) sev_db_get(con, "SELECT MAX(time) AS time FROM log")$time)
        quiet <- is.na(last) || (!is.null(run$started) && last < format(run$started, "%Y-%m-%d %H:%M:%S", tz = "UTC"))
        files <- Filter(function(d) !is.null(d$file), now$config$datasets)
        sev_app_progress(j, sev_job_batches(config = now$config), run$started, quiet, file.exists(sev_stop_path(now$config)), files = names(files))
      }, error = function(e) NULL)   # the database can be in use
      if(!is.null(x)) working(c(x, elapsed = sev_app_elapsed(run$started)))
    })

    shiny::observe({
      m <- now$monitor
      if(is.null(m) || m$ended) return(following(NULL))
      if(m$process$is_alive()){
        shiny::invalidateLater(3000)
        return(following(list(step = paste("Following", sev_app_count(m$fires, "fire")), elapsed = sev_app_elapsed(m$started),
                              detail = sev_app_last_line(m$log) %||% "connecting to Google")))
      }
      m$ended     <- TRUE
      now$monitor <- state$monitor <- m
      ok     <- identical(m$process$get_exit_status(), 0L)
      n      <- if(ok) tryCatch(nrow(readRDS(file.path(m$folder, "last-result.rds"))$rasters), error = function(e) 0) else 0
      result <- list(title = if(!ok) "The work stopped with an error" else if(n > 0) "Finished" else "Nothing was calculated", products = n > 0, ok = ok,
                     text = if(!ok) sev_app_failure(m$log) %||% "See the messages." else if(n > 0) sprintf("%s ready.", sev_app_count(n, "raster")) else
                       "No period has ended yet, or there are no images. See the messages.")
      title(paste(result$title, "- severus"), ended = TRUE)
      shiny::showModal(sev_app_ended(result, page = "Plan"))
    })
    shiny::observe(shiny::updateActionButton(session, "startMonitor", disabled = !is.null(following())))

    output$runBar <- shiny::renderUI({
      w <- working()
      f <- following()
      shiny::tagList(
        if(!is.null(w)) sev_app_run_bar(w$step, w$detail, w$share, w$elapsed, here = identical(input$page, "Jobs"), gee = w$gee, stage = w$stage,
                                         alone = isTRUE(w$alone)),
        if(!is.null(f)) sev_app_run_bar(f$step, f$detail, elapsed = f$elapsed, page = "Plan", here = identical(input$page, "Plan"), gee = TRUE))
    })
    shiny::observe({
      w <- working()
      if(!is.null(w)) title(if(w$share > 0) sprintf("%.0f%% - severus", 100 * w$share) else "Running - severus")
      else if(!is.null(following())) title("Running - severus")
    })

    output$jobsEmpty <- shiny::renderUI({
      j <- jobs()
      if(is.null(j) || nrow(j) == 0) shiny::div(class = "empty", "There are no jobs yet. Add them in the Plan page.")
    })

    # The table is made again only for another project, or when the first job is added
    listed <- shiny::reactiveVal(NULL)
    shiny::observe({
      j <- jobs()
      listed(if(!is.null(j) && nrow(j) > 0) now$config$projectDir)
    })
    output$jobs <- DT::renderDT({
      shiny::req(listed())
      sev_app_table(sev_app_job_rows(shiny::isolate(jobs())), selection = "multiple", example = "failed, 2018, NBR...")
    })
    # The table is updated without losing the page, the order and the selection
    table <- DT::dataTableProxy("jobs")
    shiny::observeEvent(jobs(), {
      j <- jobs()
      shiny::req(j)
      DT::replaceData(table, sev_app_job_rows(j), resetPaging = FALSE, clearSelection = "none", rownames = FALSE)
    })

    selected <- function(){
      j <- jobs()
      i <- input$jobs_rows_selected
      if(is.null(j) || length(i) == 0) stop("Select one or more jobs in the table first.")
      j$jobID[i]
    }
    # All pages, but only what the search finds
    shiny::observeEvent(input$selectJobs, DT::selectRows(table, input$jobs_rows_all))
    shiny::observeEvent(input$selectNone, DT::selectRows(table, NULL))
    output$jobsSelected <- shiny::renderText({
      n <- length(input$jobs_rows_selected)
      if(n == 0) "Select jobs in the table to use the buttons." else paste(sev_app_count(n, "job"), "selected.")
    })

    shiny::observeEvent(input$runJobs, {
      shiny::showModal(sev_app_starting())
      ok <- attempt({ sev_job_run_background(maxShare = input$maxShare / 100, wait = 20, config = now$config); TRUE })
      if(is.null(ok)) return(shiny::removeModal())
      now$run <- list(active = TRUE, started = sev_app_started(runLog()) %||% Sys.time())
      # If it has already ended, the window with the result comes next
      if(sev_job_running(now$config)) shiny::showModal(sev_app_has_started(
        paste0("Jobs to do: ", sum(jobs()$status %in% c("ready", "running")), ". The first messages can take a minute, while it connects to Google."), folder = now$config$projectDir))
      now$checks <- now$checks + 1
    })
    shiny::observeEvent(input$stopJobs, { attempt(sev_job_stop(now$config)); now$checks <- now$checks + 1 })
    shiny::observeEvent(input$retryJob, attempt({ sev_job_retry(selected(), config = now$config); tell("Ready", "Use Run to continue.") }))
    shiny::observeEvent(input$downloadJob, attempt({ sev_job_retry(selected(), from = "download", config = now$config); tell("Ready", "Use Run to continue.") }))

    # The jobs that the question is about: the table can change before the answer
    pending <- shiny::reactiveVal(NULL)

    shiny::observeEvent(input$cancelJob, attempt({
      id <- selected()
      pending(id)
      shiny::showModal(shiny::modalDialog(
        title = "Cancel these jobs?",
        shiny::div(class = "wait-line", sev_app_where(TRUE), shiny::div(paste0(sev_app_ids(id), ". The calculation stops at Google. Work that was already done still counts for the quota."))),
        footer = shiny::tagList(shiny::modalButton("Keep"), shiny::actionButton("cancelYes", "Cancel the jobs", class = "btn-danger"))))
    }))
    shiny::observeEvent(input$cancelYes, {
      shiny::removeModal()
      attempt({ sev_job_cancel(pending(), config = now$config); tell(paste(sev_app_count(length(pending()), "job"), "cancelled")) }, "Cancelling", "cancel")
    })

    shiny::observeEvent(input$removeJob, attempt({
      id <- selected()
      pending(id)
      shiny::showModal(sev_app_remove_window(id, sum(jobs()$status[jobs()$jobID %in% id] == "done")))
    }))

    finished <- shiny::reactive(jobs()$jobID[jobs()$status %in% "done"])
    shiny::observe({
      n <- length(finished())
      shiny::updateActionButton(session, "removeFinished", label = if(n > 0) sprintf("Remove all finished (%d)", n) else "Remove all finished", disabled = n == 0)
    })
    shiny::observeEvent(input$removeFinished, {
      shiny::req(length(finished()) > 0)
      pending(finished())
      shiny::showModal(sev_app_remove_window(finished(), length(finished()), all = TRUE))
    })
    shiny::observeEvent(input$removeYes, {
      shiny::removeModal()
      attempt({ sev_job_remove(pending(), config = now$config); tell(paste(sev_app_count(length(pending()), "job"), "removed from the list")) }, "Removing", "remove")
      # The rows move up, so the selection would be of other jobs
      DT::selectRows(table, NULL)
      now$checks <- now$checks + 1
    })

    output$jobLog <- shiny::renderUI({
      j <- jobs()
      shiny::req(j)
      id  <- j$jobID[input$jobs_rows_selected]
      log <- sev_job_log(if(length(id) > 0) id, n = 100, config = now$config)
      err <- if(!running()) sev_app_failure(file.path(now$config$projectDir, "work", "background.log"))
      shiny::tagList(
        shiny::p(class = "help", if(length(id) > 0) sev_app_ids(id) else "All jobs. Select some in the table to see only theirs."),
        if(!is.null(err)) shiny::p(shiny::strong(class = "bad", "The last run stopped: "), err),
        if(nrow(log) == 0) shiny::div(class = "empty", "No messages yet.") else
          shiny::pre(class = "log", paste(rev(sprintf("%s  Job %s  %s", log$time, log$jobID, log$message)), collapse = "\n")))
    })


    ## Usage ----

    shiny::observeEvent(input$updateUsage, {
      now$usage <- attempt({
        online()
        work$step("usage")
        c(sev_eecu_usage(now$config), at = format(Sys.time(), "%H:%M"))
      }, "Asking Google", "usage")
    })

    output$usage <- shiny::renderUI({
      if(is.null(now$usage)) return(shiny::div(class = "empty", "Read the value from Google to see it here."))
      shiny::tagList(sev_app_usage(now$usage), shiny::div(class = "source mb-2", sev_app_where(TRUE, small = TRUE), sprintf("From Google, at %s.", now$usage$at)))
    })

    output$usageJobs <- shiny::renderUI({
      j <- jobs()
      if(is.null(j) || !any(j$eecuUsed > 0, na.rm = TRUE)) return(NULL)
      s <- stats::aggregate(cbind(eecuUsed, nFires) ~ satCode, j[which(j$eecuUsed > 0), ], sum)
      shiny::tagList(shiny::h6("Used by the jobs of this project folder"),
                     shiny::tags$ul(lapply(seq_len(nrow(s)), function(i) shiny::tags$li(
                       sprintf("%s: %s EECU-hours, %s", s$satCode[i], signif(s$eecuUsed[i], 3), sev_app_count(s$nFires[i], "fire"))))))
    })


    ## Products ----

    products <- shiny::reactive({
      input$page
      now$monitor
      jobs()
      sev_app_products(now$config)
    })

    shiny::observe({
      p    <- products()
      keep <- shiny::isolate(input$product) %||% ""
      if(!(keep %in% p$path)) keep <- c(p$path, "")[1]
      choices <- lapply(split(p, factor(p$group, unique(p$group))), function(x) as.list(stats::setNames(x$path, x$name)))
      shiny::updateSelectizeInput(session, "product", choices = choices, selected = keep)
    })

    productFires <- shiny::reactive({
      p <- products()
      i <- match(input$product %||% "", p$path)
      if(is.na(i) || is.na(p$jobID[i])) return(NULL)
      f <- sev_job_fires(p$jobID[i], config = now$config)
      f[order(-f$areaHa), ]
    })

    shiny::observe({
      f <- productFires()
      choices <- if(is.null(f)) c("All" = "") else {
        c("The largest" = "", stats::setNames(f$id, sprintf("%s, %s, %s ha", ifelse(is.na(f$fireID), f$id, f$fireID), f$fireDate, format(round(f$areaHa), trim = TRUE))))
      }
      shiny::updateSelectizeInput(session, "productFire", choices = choices, server = TRUE)
    })

    output$productMap <- leaflet::renderLeaflet({
      background <- sev_app_background(shiny::isolate(input$productMap_groups))
      if(!nzchar(input$product %||% "") || !file.exists(input$product)) return(sev_app_base_map(background))
      f   <- productFires()
      box <- NULL
      if(!is.null(f) && nrow(f) > 0){
        i   <- if(nzchar(input$productFire %||% "")) match(input$productFire, f$id) else 1
        if(is.na(i)) i <- 1
        box <- unlist(f[i, c("xmin", "xmax", "ymin", "ymax")])
      }
      attempt(sev_app_raster_map(input$product, box, background)) %||% sev_app_base_map(background)
    })

    output$productMeaning <- shiny::renderUI({
      text <- if(nzchar(input$product %||% "")) sev_app_meaning(input$product)
      if(!is.null(text)) shiny::p(class = "help", text)
    })
    shiny::observeEvent(input$openFolder, attempt({
      if(!nzchar(input$product %||% "")) stop("There are no products yet.")
      sev_open_folder(dirname(input$product))
    }))

    output$productPath <- shiny::renderUI({
      if(is.null(input$product) || input$product == "") return(shiny::div(class = "empty", "Finished products appear here."))
      shiny::p(class = "help", style = "overflow-wrap: anywhere", input$product)
    })

    output$productMeta <- shiny::renderUI({
      now$details   # after changing the project and contact details
      sev_app_metadata(input$product %||% "")
    })

    output$getProduct <- shiny::downloadHandler(
      filename = function() basename(input$product),
      content  = function(file) file.copy(input$product, file))

    output$monitorPlot <- shiny::renderUI({
      products()
      if(is.null(sev_app_monitor(now$config, input$product))) return(NULL)
      bslib::card(bslib::card_header("Over time"), shiny::plotOutput("monitorLines", height = 320))
    })
    output$monitorLines <- shiny::renderPlot({
      m <- sev_app_monitor(now$config, input$product)
      shiny::req(m)
      sev_plot_monitor(m, fire = m$rasters$fire_id[match(basename(input$product), basename(m$rasters$path))])
    }, res = 100)
  }
}


## ----------------------------------------------------------------------------------- ##
## HELPERS OF THE APP ----
## ----------------------------------------------------------------------------------- ##


sev_app_count <- function(n, what){
  many <- if(grepl("ch$", what)) "es" else "s"
  paste0(format(n, big.mark = ",", trim = TRUE), " ", what, ifelse(n != 1, many, ""))
}


sev_app_some <- function(id, most = 10){
  more <- length(id) - most
  paste0(paste(utils::head(id, most), collapse = ", "), if(more > 0) sprintf(" and %d more", more))
}


sev_app_ids <- function(id, most = 10) paste(if(length(id) == 1) "Job" else "Jobs", sev_app_some(id, most))


# Longest wait for the person to sign in, in seconds
SEV_APP_SIGNIN_WAIT <- 300

# The login in another R process: this one would stop the page while it waits
sev_app_signin <- function(user, log){
  sev_background(function(args) utils::getFromNamespace("sev_login_renew", "severus")(args$user),
                 list(user = user, config = list(projectDir = tempdir())), log)
}

# Reason of a failure in the messages of a background process
sev_background_failure <- function(log){
  text <- if(file.exists(log)) readLines(log, warn = FALSE) else character()
  why  <- sub("^FAILED: ", "", grep("^FAILED: ", text, value = TRUE))
  if(length(why) == 0) "" else why[length(why)]
}


# What to do when the login is missing or has expired. Where R and the browser are on the same
# computer, a button does it. On a server a code has to be copied to R, so the steps are given.
sev_app_signin_window <- function(what, config, again = FALSE, mode = sev_login_mode()){

  what <- trimws(sub(SEV_LOGIN_IN_APP, "", what, fixed = TRUE))   # this is the window
  code <- function(x) shiny::tags$pre(class = "log", x)
  file <- file.path(config$projectDir, "severus.yml")
  r    <- c(if(file.exists(file)) sprintf("severus::sev_connect(severus::sev_config_read(\"%s\"))", file) else "severus::sev_connect()",
            sprintf("severus::sev_app(\"%s\")", config$projectDir))
  manual <- shiny::tags$ol(
    shiny::tags$li("Close this page and stop the app in R: press Esc in the console, or the Stop button of RStudio. Jobs that are running go on."),
    shiny::tags$li("Run this in the R console, and sign in when the browser opens or when R shows an address:", code(r[1])),
    shiny::tags$li("Open the app again:", code(r[2])))

  if(mode != "localhost"){
    return(shiny::modalDialog(
      title = "Sign in to Google again", shiny::p(what),
      shiny::p("Google asks for a new login from time to time. R is running on another computer, so the login needs a code that is copied to R:"),
      manual, shiny::p(class = "note", "Your settings, jobs and files are kept."),
      footer = shiny::modalButton("Close")))
  }

  shiny::modalDialog(
    title = "Sign in to Google again", shiny::p(what),
    shiny::p("Google asks for a new login from time to time. Your settings, jobs and files are kept."),
    shiny::tags$ol(
      shiny::tags$li(shiny::HTML("<strong>Sign in to Google</strong>, below, opens a tab in your browser.")),
      shiny::tags$li("Choose your Google account and allow access to Earth Engine."),
      shiny::tags$li("Come back to this page. It connects by itself, and you can repeat what you were doing.")),
    if(again) shiny::tags$details(shiny::tags$summary("If it does not work, do it in R"), manual),
    footer = shiny::tagList(shiny::modalButton("Not now"),
                            shiny::actionButton("signInStart", if(again) "Try again" else "Sign in to Google", class = "btn-primary")))
}

sev_app_signin_waiting <- function(){
  shiny::modalDialog(
    title = "Waiting for you to sign in",
    shiny::p("A tab opened in your browser. Choose your Google account and allow access to Earth Engine."),
    shiny::p(class = "note", "This page continues by itself when you finish. If no tab opened, look for a new window of the browser behind this one."),
    footer = shiny::actionButton("signInCancel", "Cancel"))
}


# Asks before jobs are removed, and says what is lost
sev_app_remove_window <- function(id, nDone = 0, all = FALSE){
  what <- sev_app_count(length(id), "job")
  shiny::modalDialog(
    title = if(all) sprintf("Remove all finished jobs (%d)?", length(id)) else sprintf("Remove %s from the list?", what),
    shiny::p(paste0(sev_app_ids(id), ".", if(all) " Jobs that wait, failed, were cancelled or still have to run stay in the list.")),
    shiny::tags$ul(
      if(nDone > 0) shiny::tags$li(shiny::strong("The product files are kept,"), " and stay in the Products page, but without the list to go to each fire."),
      shiny::tags$li("The messages, the list of fires and the cost of these jobs are deleted. This cannot be undone."),
      if(nDone > 0) shiny::tags$li("If you add the same job again, it is calculated again and uses quota.")),
    footer = shiny::tagList(shiny::modalButton("Keep"), shiny::actionButton("removeYes", paste("Remove", what), class = "btn-danger")))
}


# Messages without the colours of the terminal, and with the names that the page uses
sev_app_text <- function(x){
  x <- sev_google_reason(gsub("\033\\[[0-9;]*m", "", paste(x, collapse = " ")))
  x <- gsub("(^|[.] )productVersionFull", "\\1The full version number", x)
  x <- gsub("(^|[.] )productVersion", "\\1The version", x)
  gsub("productVersion", "the version", gsub("productVersionFull", "the full version number", x))
}


# Settings from the fields of the page
sev_app_config <- function(input, config){

  text <- function(x) if(is.null(x) || !nzchar(trimws(x))) NULL else trimws(x)
  box  <- sev_app_region(input)

  crs <- text(input$crs) %||% "auto"
  if(grepl("^[0-9]+$", crs)) crs <- as.integer(crs)

  new <- unclass(config)
  new$datasets <- unname(new$datasets)
  new[c("projectDir", "geeProject", "geeUser", "eecuQuota", "region", "crs", "fireYearStart", "s2ClearScore",
        "maskSnow", "projectCode", "productVersion", "productVersionFull", "storage", "driveFolder", "bucket")] <- list(
    normalizePath(text(input$projectDir) %||% ".", winslash = "/", mustWork = FALSE),
    text(input$geeProject), text(input$geeUser),
    if(!is.null(input$eecuQuota) && !is.na(input$eecuQuota)) input$eecuQuota,
    if(!is.null(box)) unname(box), crs, as.integer(input$fireYearStart), input$s2ClearScore,
    isTRUE(input$maskSnow), text(input$projectCode) %||% "SEV", text(input$productVersion) %||% config$productVersion,
    text(input$productVersionFull), input$storage, text(input$driveFolder) %||% "severus",
    if(identical(input$storage, "gcs")) text(input$bucket))
  for(nm in SEV_META_DETAILS) if(!is.null(input[[nm]])) new[nm] <- list(text(input[[nm]]))

  return(do.call(sev_config, new))
}


# Logins for the list of the page: names, and e-mails if they are known
sev_app_logins <- function(user, logins = NULL){
  out <- c("Last one used" = "")
  if(!is.null(logins) && nrow(logins) > 0){
    out <- c(out, stats::setNames(logins$name, ifelse(nzchar(logins$email), paste0(logins$name, " (", logins$email, ")"), logins$name)))
  }
  if(!is.null(user) && !(user %in% out)) out <- c(out, stats::setNames(user, if(is.null(logins)) user else paste(user, "(not saved)")))
  return(out)
}


# Keep the file in the project folder, and find its fields. `name` is the original name,
# because files sent by the browser have another one.
sev_app_upload <- function(path, name, config){

  dir    <- file.path(config$projectDir, "fires")
  # A file of the project stays where it is: copying a file to itself would empty it
  same   <- if(.Platform$OS.type == "windows") tolower else identity
  inside <- startsWith(same(path), same(paste0(sub("/$", "", config$projectDir), "/")))
  zip    <- grepl("[.]zip$", name, ignore.case = TRUE)
  name   <- gsub("[^A-Za-z0-9._-]", "_", basename(name))

  if(zip){
    path  <- sev_app_unzip(path, file.path(dir, sub("[.]zip$", "", name, ignore.case = TRUE)))
  }else{
    parts <- sev_app_file_parts(path, name)
    if(!inside){
      dir.create(dir, showWarnings = FALSE, recursive = TRUE)
      to <- file.path(dir, paste0(tools::file_path_sans_ext(name), ".", tools::file_ext(parts)))
      if(!all(file.copy(parts, to, overwrite = TRUE))) stop("The file could not be copied to ", dir)
      path <- file.path(dir, name)
    }
  }

  x <- sev_read_shapes(path)
  if(nrow(x) == 0) stop("The file has no shapes.")
  x <- sf::st_drop_geometry(x)
  if(startsWith(same(path), same(paste0(config$projectDir, "/")))) path <- substring(path, nchar(config$projectDir) + 2)
  fields <- sev_app_fields(as.list(x))
  if(grepl("[.]kml$", path, ignore.case = TRUE)) fields$id <- sev_app_kml_id(x$Name, fields$id)
  return(c(list(path = path), fields))
}


# Opens a zip in a folder, and gives the file with shapes
sev_app_unzip <- function(path, dir){
  files <- utils::unzip(path, list = TRUE)$Name
  if(any(grepl("(^|/)[.][.](/|$)|^/|^[A-Za-z]:", files))) stop("The zip file is not valid.")
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  utils::unzip(path, exdir = dir)
  path <- list.files(dir, "[.](shp|gpkg|geojson|kml)$", recursive = TRUE, full.names = TRUE, ignore.case = TRUE)
  if(length(path) != 1) stop("The zip file must have one file with polygons.")
  return(path)
}


# A shapefile has several files with the same name. The others have only one.
sev_app_file_parts <- function(path, name = path, needed = c("shx", "dbf", "prj")){
  if(!grepl("[.]shp$", name, ignore.case = TRUE)) return(path)
  # Only names are compared: Windows can write the same folder in two ways
  same  <- function(x) tolower(tools::file_path_sans_ext(basename(x)))
  all   <- list.files(dirname(path), full.names = TRUE)
  parts <- all[same(all) == same(path) &
                 tolower(tools::file_ext(all)) %in% c("shp", "shx", "dbf", "prj", "cpg")]
  lost  <- setdiff(needed, tolower(tools::file_ext(parts)))
  if(length(lost) > 0) stop("The shapefile is not complete. Missing: ", paste0(".", lost, collapse = ", "))
  return(parts)
}


# Some versions of GDAL add an "id" to KML files, made from the name of the file (earth.1).
# The names of the shapes say more, if each one has its own.
sev_app_kml_id <- function(names, id){
  if(length(names) > 0 && all(nzchar(names) & !is.na(names)) && !anyDuplicated(names)) "Name" else id
}


# Text of the date format field, as sev_dataset() needs it
sev_app_format <- function(x){
  x <- trimws(x %||% "")
  if(x %in% c("", "auto")) NULL else x
}


# Do two groups of settings give the same results?
sev_app_same <- function(a, b) isTRUE(all.equal(unclass(a), unclass(b), check.attributes = FALSE))


# Versions to choose from: those of the project, the next one, and the one in the settings
sev_app_versions <- function(config){
  v     <- tryCatch(sev_version_check(config), error = function(e) NULL)
  known <- names(v$known)
  all   <- sort(unique(c("v01", known, v$following, config$productVersion)))
  what  <- ifelse(all %in% known, "in this project", ifelse(length(known) > 0 & all == (v$following %||% ""), "next", ""))
  return(stats::setNames(all, ifelse(nzchar(what), sprintf("%s (%s)", all, what), all)))
}


# Asks what to do with datasets that have the same code
sev_app_repair_window <- function(datasets){

  same   <- sev_same_code(datasets)
  source <- function(name) for(x in datasets) if(x$name == name) return(x$file %||% x$asset)
  ask    <- lapply(seq_along(same), function(i){
    name  <- same[[i]]
    new   <- sev_app_repair(datasets, stats::setNames("", names(same)[i]))
    codes <- vapply(new, function(x) if(x$name %in% name) sprintf("%s (%s)", x$name, x$code) else "", "")
    from  <- vapply(name, source, "")
    label <- c(sprintf("Keep only %s, from %s", name, from), paste("Keep all, with other codes:", paste(codes[nzchar(codes)], collapse = ", ")))
    # The same data twice: the last one replaced the others
    shiny::radioButtons(paste0("repair", i), sprintf("The code %s is used by %s.", names(same)[i], paste(name, collapse = " and ")), width = "100%",
                        stats::setNames(c(name, ""), label), if(length(unique(from)) == 1) utils::tail(name, 1) else "")
  })
  shiny::modalDialog(
    title = "Two datasets have the same code",
    shiny::p("The code is part of the file names, so each dataset needs its own. Choose what to do, and the project opens."),
    ask,
    shiny::p(class = "help", "Jobs and products do not change, because each job has its own copy of its dataset. The settings as they are now stay in severus-old.yml."),
    footer = shiny::tagList(shiny::modalButton("Cancel"), shiny::actionButton("repairProject", "Correct and open", class = "btn-primary")))
}


# `keep` has, for each repeated code, the dataset to keep. With "", all stay: the last one
# keeps the code, and the others get new ones.
sev_app_repair <- function(datasets, keep){
  for(code in names(keep)){
    same <- sev_same_code(datasets)[[code]]
    name <- vapply(datasets, function(x) x$name, "")
    if(nzchar(keep[[code]])){
      datasets <- datasets[!(name %in% setdiff(same, keep[[code]]))]
    }else for(i in which(name %in% utils::head(same, -1))){
      datasets[[i]]$code <- sev_app_code(name[i], vapply(datasets, function(x) x$code, ""))
    }
  }
  return(datasets)
}


# Can the settings be saved without asking? Not if the folder has others
sev_app_own <- function(config){
  file <- file.path(config$projectDir, "severus.yml")
  if(!file.exists(file)) return(TRUE)
  saved <- tryCatch(sev_config_read(file), error = function(e) NULL)
  if(is.null(saved)) return(FALSE)
  saved$projectDir <- config$projectDir
  sev_app_same(saved, config)
}


## Files without dates ----

# With more fires than this, dates should be in the file and not written one by one
SEV_APP_MAX_DATES <- 20


# Shapes of a file without dates, with the standard fields
sev_app_undated <- function(upload, config, idField = upload$id){

  x  <- sev_read_shapes(sev_dataset_path(list(name = "file", file = upload$path), config))
  if(is.na(sf::st_crs(x))) stop("The shapes have no coordinate system.", call. = FALSE)
  # The page can still have a field of the last file
  if(!isTRUE((idField %||% "") %in% c("", names(x)))) idField <- upload$id
  id <- if(nzchar(idField %||% "")) as.character(x[[idField]]) else as.character(seq_len(nrow(x)))
  id[is.na(id) | id == ""] <- "unknown"

  out <- sf::st_sf(fire_id = make.unique(id, sep = "_"), fire_date = as.Date(rep(NA, nrow(x))), fire_year = NA_integer_,
                   date_quality = NA_character_, geometry = sev_clean_shapes(sf::st_geometry(x)))
  out$area_ha <- sev_area_ha(out)
  return(out[c("fire_id", "fire_date", "fire_year", "area_ha", "date_quality")])
}


# A copy of the file with the dates of the calendar. The original does not change.
sev_app_dated <- function(fires, dates, upload, input, config){

  path <- paste0("fires/", gsub("[^A-Za-z0-9._-]", "_", tools::file_path_sans_ext(basename(upload$path))), "_dated.gpkg")
  full <- file.path(config$projectDir, path)
  dir.create(dirname(full), showWarnings = FALSE, recursive = TRUE)
  fires$fire_date <- as.Date(dates)
  sf::st_write(fires[c("fire_id", "fire_date", "area_ha")], full, delete_dsn = file.exists(full), quiet = TRUE)

  sev_dataset(name = trimws(input$fireName %||% "Fires"), code = trimws(input$fireCode %||% "F"), file = path,
              dateField = "fire_date", idField = "fire_id", areaField = "area_ha")
}


# Expected cost of following fires
sev_app_monitor_cost <- function(plan){
  if(sum(plan$periods) == 0) return("There is nothing to calculate yet.")
  paste0("Up to about ", signif(sum(plan$eecu), 2), " EECU-hours",
         if(!all(is.na(plan$control_ha))) paste0(", with ", format(round(sum(plan$control_ha)), big.mark = ","), " ha of unburned ring"),
         ". Periods that you already have are not calculated again.")
}


# What will be made for the fires to follow, in words
sev_app_periods <- function(dates, months, step, nIndicators = 1, today = Sys.Date()){

  end   <- seq(step, months, step)
  ended <- vapply(dates, function(d) sum(as.Date(d, origin = "1970-01-01") + 30 * end <= today), 0)
  files <- sum(ended) * max(nIndicators, 1)
  total <- length(end) * length(dates)

  paste0(sev_app_count(files, "raster"), ": ", sev_app_count(length(end), "period"), " of ", sev_app_count(step, "month"),
         if(length(dates) == 1) sprintf(", from %s to %s", dates, dates + 30 * max(end)) else " for each fire", ".",
         if(sum(ended) < total) if(total - sum(ended) == 1) " 1 period has not ended yet, so it is left out." else sprintf(" %d periods have not ended yet, so they are left out.", total - sum(ended)))
}


# Open a folder in the file manager of the system
sev_open_folder <- function(path){
  if(!dir.exists(path)) stop("The folder does not exist: ", path, call. = FALSE)
  system <- Sys.info()[["sysname"]]
  utils::browseURL(path, browser = if(system == "Windows") NULL else if(system == "Darwin") "open" else "xdg-open")
}


sev_app_dataset <- function(input, upload, asset = NULL){

  if(identical(input$fireSource, "public")) return(sev_dataset_public(input$firePublic))

  text <- function(x) if(is.null(x) || !nzchar(trimws(x))) NULL else trimws(x)
  file <- identical(input$fireSource, "file")
  if(file && is.null(upload)) stop("Choose a file first.")
  if(!file && is.null(text(input$fireAsset))) stop("Choose an asset first.")
  if(is.null(text(input$dateField))) stop("Choose the field with the ignition date.")

  format  <- sev_app_format(input$dateFormat)
  values  <- (if(file) upload else asset)$sample[[input$dateField]]
  exclude <- if(isTRUE(input$noJanuary) && length(values) > 0 && !is.null(sev_app_date_note(values, format, !file)$january)){
    sev_app_no_january(values, format, asset = !file)
  }

  sev_dataset(name = text(input$fireName) %||% "Fires", code = text(input$fireCode) %||% "F",
              asset = if(!file) text(input$fireAsset), file = if(file) upload$path,
              dateField = text(input$dateField), idField = text(input$idField),
              areaField = text(input$areaField), dateFormat = format, excludeDates = exclude)
}


# MODIS product with the bands of an index: 500 m reflectance, unless the index needs others
sev_app_modis <- function(satCode, baseIndex){
  s <- sev_sensors()
  p <- stats::na.omit(s$modisProduct[s$satCode == satCode])
  p[grepl("09A1", p)][1]
}


# Satellites that need different options are put together in one table
sev_app_tasks <- function(input, config){
  out <- list()
  for(sat in input$satCode) for(index in input$baseIndex){
    indicators <- sev_app_indicators(index, input$indicators, config)
    if(length(indicators) == 0) stop(index, " is only calculated with DELTA: select it, or remove the index.")
    out[[length(out) + 1]] <- sev_task_generate(
      taskTable = if(length(out) > 0) out[[length(out)]], satCode = sat,
      modisProduct = if(sat %in% c("MOD", "MYD")) sev_app_modis(sat, index) else NA,
      baseIndex = index, severityIndicator = indicators, burntAreaDataset = input$dataset,
      referenceYear = as.integer(input$years), postFireRef = as.numeric(input$postFireRef),
      preFireRef = input$window, minFireSize = input$minFireSize, config = config)
  }
  return(out[[length(out)]])
}


# Indicators that an index is calculated with: RBR and RDT are for the burn ratios
sev_app_indicators <- function(index, indicators, config){
  if(isTRUE(config$anyIndicator) || index %in% SEV_RELATIVE_INDICES) indicators else intersect(indicators, "DELTA")
}


# One line for the page, when some of the indices chosen do not get all the indicators
sev_app_indicator_note <- function(index, indicators, config){
  other <- index[vapply(index, function(i) !setequal(sev_app_indicators(i, indicators, config), indicators), TRUE)]
  if(length(other) == 0) return(NULL)
  sprintf("RBR and RDT were designed for NBR and are only calculated with %s. %s: DELTA only.",
          paste(SEV_RELATIVE_INDICES, collapse = ", "), paste(other, collapse = ", "))
}


sev_app_plan_rows <- function(p, provisional = FALSE, today = sev_today()){
  wait <- !provisional & p$ok & p$completeOn > as.character(today)
  data.frame(Satellite = p$satCode, Index = p$baseIndex, Indicators = gsub(",", ", ", p$indicators), Year = p$referenceYear,
             Window = sprintf("Months %d to %d", p$postFireRef - p$preFireRef + 1, p$postFireRef),
             Ready = ifelse(!p$ok, "No", ifelse(wait %in% TRUE, "Waits", "Yes")), `Complete on` = p$completeOn, Fires = p$nFires %||% NA,
             `EECU-hours` = signif(as.numeric(p$eecuEstimate %||% NA), 2), Notes = p$message, check.names = FALSE)
}


sev_app_job_rows <- function(j){
  status <- c(ready = "To do", waiting = "Waiting", running = "Running", done = "Done", failed = "Failed", cancelled = "Cancelled")
  data.frame(Job = j$jobID, Status = ifelse(j$status %in% names(status), status[j$status], j$status),
             Progress = sprintf("%d%%", round(100 * j$progress)), Satellite = j$satCode, Index = j$baseIndex,
             Indicators = gsub(",", ", ", j$indicators), Dataset = j$burntAreaDataset, Year = j$referenceYear,
             Window = sprintf("Months %d to %d", j$postFireRef - j$preFireRef + 1, j$postFireRef),
             Fires = j$nFires, Batches = j$nBatches, `EECU-hours` = signif(ifelse(is.na(j$eecuUsed), 0, j$eecuUsed), 3),
             Notes = ifelse(!is.na(j$error), j$error, ifelse(j$status == "waiting", paste("Until", j$completeOn), "")), check.names = FALSE)
}


SEV_APP_PAGES <- c(10, 20, 50, 100)

# A table in pages. The search and the pages are hidden while all rows fit in the smallest
# page. This is decided each time it is drawn, because rows can be added later.
sev_app_table <- function(x, selection, example = "2018, NBR..."){
  few <- sprintf("function(){ var t = this.api(); $(t.table().container()).toggleClass('few', t.page.info().recordsTotal <= %d); }", min(SEV_APP_PAGES))
  DT::datatable(x, rownames = FALSE, selection = selection, class = "compact stripe", options = list(
    pageLength = 20, lengthMenu = list(c(SEV_APP_PAGES, -1), c(SEV_APP_PAGES, "All")), scrollX = TRUE, order = list(),
    dom = "<'table-top'lf>t<'table-end'ip>", drawCallback = DT::JS(few),
    language = list(lengthMenu = "Rows per page: _MENU_", search = "Search:", searchPlaceholder = example, zeroRecords = "Nothing was found.",
                    info = "_START_ to _END_ of _TOTAL_", infoEmpty = "0 rows", infoFiltered = "(from _MAX_)")))
}


sev_app_check <- function(name, ok, detail){
  class <- if(is.na(ok)) "warn" else if(ok) "ok" else "bad"
  shiny::div(class = "check-row",
             shiny::div(class = paste("state", class), if(is.na(ok)) "Look" else if(ok) "OK" else "Missing"),
             shiny::div(shiny::strong(name), shiny::div(class = "detail", detail)))
}


sev_app_usage <- function(u){
  if(is.na(u$used)) return(shiny::p("Google has no values for this month yet."))
  if(is.na(u$quota)) return(shiny::p(class = "big", sprintf("%.1f EECU-hours used", u$used)))
  color <- if(u$share >= 0.8) "#A3202B" else if(u$share >= 0.5) "#8A5A00" else "#2F6B4A"
  shiny::tagList(
    shiny::p(class = "big", sprintf("%.1f of %s EECU-hours used", u$used, format(u$quota, big.mark = ","))),
    shiny::div(class = "bar", role = "img", `aria-label` = sprintf("%.0f%% used", 100 * u$share),
               shiny::div(style = sprintf("width: %.1f%%; background: %s", min(100 * u$share, 100), color))),
    shiny::p(sprintf("%.0f%% used, %.1f left in %s.", 100 * u$share, u$left, u$month),
             if(u$share >= 1) shiny::strong(class = "bad", " The quota is finished: new work can fail or be charged.")
             else if(u$share >= 0.8) shiny::strong(class = "bad", " Little is left.")
             else if(u$share >= 0.5) shiny::strong(class = "warn", " More than half is used.")))
}


sev_app_log <- function(path, n = 40){
  if(!file.exists(path)) return("")
  x <- sev_app_text_lines(readLines(path, warn = FALSE, encoding = "UTF-8"))
  paste(utils::tail(x, n), collapse = "\n")
}


# Why the last process in the background failed, or NULL
sev_app_failure <- function(path){
  if(!file.exists(path)) return(NULL)
  x <- readLines(path, warn = FALSE, encoding = "UTF-8")
  i <- grep("^FAILED: ", x)
  if(length(i) == 0) return(NULL)
  sev_app_text(sub("^FAILED: ", "", x[i[1]:length(x)]))
}


# Only messages of this package: not the banner of rgee, which shows the account
sev_app_text_lines <- function(x){
  x <- gsub("\033\\[[0-9;]*m", "", x)
  x[nzchar(trimws(x)) & !grepl("rgee|user:|Python Path|GEE account|GD account|GCS|credentials|asset home|Initializing|Warning: ?|warnings.warn|deprecated asset|superseded by|^To make sure your code|^Learn more|^[^A-Za-z0-9]+$", x)]
}


## Maps ----

SEV_APP_BACKGROUNDS <- c("Map", "Images")

# The background always stays below the rasters: with autoZIndex, the control would put
# "Images" above them
sev_app_base_map <- function(background = "Map"){
  below <- leaflet::providerTileOptions(zIndex = 0)
  m <- leaflet::leaflet(options = leaflet::leafletOptions(worldCopyJump = TRUE))
  m <- leaflet::addProviderTiles(m, "OpenStreetMap", group = "Map", options = below)
  m <- leaflet::addProviderTiles(m, "Esri.WorldImagery", group = "Images", options = below)
  m <- leaflet::hideGroup(m, setdiff(SEV_APP_BACKGROUNDS, background))     # before the control, which reads what is visible
  m <- leaflet::addLayersControl(m, baseGroups = SEV_APP_BACKGROUNDS, position = "topright",
                                 options = leaflet::layersControlOptions(autoZIndex = FALSE))
  leaflet::setView(m, 0, 20, 2)
}


# The background chosen in a map, to keep it when the map is drawn again. `groups` is what
# leaflet says that is visible.
sev_app_background <- function(groups){
  chosen <- intersect(SEV_APP_BACKGROUNDS, unlist(groups))
  if(length(chosen) == 1) chosen else SEV_APP_BACKGROUNDS[1]
}


sev_app_fire_map <- function(fires, background = "Map"){

  m <- sev_app_base_map(background)
  if(is.null(fires)) return(m)
  fires <- fires[!sf::st_is_empty(fires), ]
  if(nrow(fires) == 0) return(m)

  label <- sprintf("%s: %s, %s ha", fires$fire_id, ifelse(is.na(fires$fire_date), "no date", as.character(fires$fire_date)),
                   format(round(fires$area_ha), big.mark = ",", trim = TRUE))
  color <- ifelse(is.na(fires$fire_date), "#A3202B", "#C4511F")

  # Without dates, the number is always seen, to find the calendar of each fire
  always <- all(is.na(fires$fire_date)) && nrow(fires) <= SEV_APP_MAX_DATES
  if(always) label <- fires$fire_id

  if(nrow(fires) > 1500){
    # Many fires: a point in each
    xy <- suppressWarnings(sf::st_coordinates(sf::st_centroid(sf::st_geometry(fires))))
    m  <- leaflet::addCircleMarkers(m, xy[, 1], xy[, 2], radius = 3, stroke = FALSE, fillColor = color, fillOpacity = 0.7, label = label, layerId = fires$fire_id)
  }else{
    m <- leaflet::addPolygons(m, data = sev_app_light_shapes(fires), color = color, weight = 1.5, fillOpacity = 0.35, label = label, layerId = fires$fire_id,
                              labelOptions = leaflet::labelOptions(permanent = always))
  }
  b <- as.numeric(sf::st_bbox(fires))
  leaflet::fitBounds(m, b[1], b[2], b[3], b[4])
}


# With fewer points, for the map
sev_app_light_shapes <- function(fires){
  shape <- suppressWarnings(sf::st_simplify(sf::st_geometry(fires), dTolerance = 20))
  shape[sf::st_is_empty(shape)] <- sf::st_geometry(fires)[sf::st_is_empty(shape)]
  sf::st_sf(geometry = shape)
}


# The same pin as next to the name of the fire, above the map
SEV_APP_PIN <- paste0("data:image/svg+xml,", utils::URLencode(paste0(
  "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 30 40'><path d='M15 39C8 28 2 22 2 14a13 13 0 0 1 26 0c0 8-6 14-13 25z' fill='#2B2420' stroke='#FFD23F' stroke-width='2'/>",
  "<circle cx='15' cy='14' r='5' fill='#FFD23F'/></svg>"), reserved = TRUE))


# Marks the selected fire: a pin with its name, and a dark line with a yellow one around it, to be
# seen on the map and on the images. They let clicks pass to the fires below.
sev_app_show_picked <- function(map, fire = NULL){

  map <- leaflet::clearGroup(map, "picked")
  if(is.null(fire) || all(sf::st_is_empty(fire))) return(map)

  shape <- sev_app_light_shapes(fire)
  xy    <- sf::st_coordinates(suppressWarnings(sf::st_point_on_surface(sf::st_geometry(fire))))
  line  <- function(map, color, weight, class) leaflet::addPolygons(map, data = shape, group = "picked", color = color, weight = weight, opacity = 1, fill = FALSE,
                                                                    options = leaflet::pathOptions(interactive = FALSE, className = class))
  map <- line(map, "#FFD23F", 9, "picked-halo")
  map <- line(map, "#2B2420", 2.5, "picked-line")
  leaflet::addMarkers(map, xy[1, 1], xy[1, 2], group = "picked", label = paste("Fire", fire$fire_id),
                      icon = leaflet::makeIcon(SEV_APP_PIN, iconWidth = 30, iconHeight = 40, iconAnchorX = 15, iconAnchorY = 40, className = "picked-pin"),
                      options = leaflet::markerOptions(interactive = FALSE, keyboard = FALSE),
                      labelOptions = leaflet::labelOptions(permanent = TRUE, direction = "top", offset = c(0, -40), className = "picked-name"))
}


# Part of a raster around a fire, or all of it, with at most half a million pixels
sev_app_raster_map <- function(path, box = NULL, background = "Map"){

  r <- terra::rast(path)
  if(!is.null(box)){
    pad <- max(box[2] - box[1], box[4] - box[3]) * 0.15 + 5 * terra::res(r)[1]
    r   <- terra::crop(r, terra::ext(box[1] - pad, box[2] + pad, box[3] - pad, box[4] + pad))
  }
  if(terra::ncell(r) > 5e5) r <- terra::spatSample(r, 5e5, "regular", as.raster = TRUE)

  name  <- sub("^[^_]+_([^_]+)_.*$", "\\1", basename(path))
  scale <- if(grepl("^(DATE|NPRE|NPOST)", name)) 1 else 10000
  r     <- r / scale
  m     <- sev_app_base_map(background)
  v     <- terra::values(r)[, 1]
  v     <- v[!is.na(v)]
  if(length(v) == 0) stop("There is no data in this part of the product.")

  lim <- if(scale == 1) range(v) else stats::quantile(v, c(0.02, 0.98), names = FALSE)
  if(lim[1] == lim[2]) lim <- lim + c(-1, 1) / scale
  r   <- terra::clamp(r, lim[1], lim[2])
  # A little wider, so rounding does not leave the extreme values without colour
  pal <- leaflet::colorNumeric("inferno", lim + c(-1, 1) * diff(lim) * 1e-4, na.color = "transparent", reverse = TRUE)
  fmt <- if(name == "DATE") leaflet::labelFormat(transform = function(x) x) else leaflet::labelFormat(digits = 2)

  m <- leaflet::addRasterImage(m, r, colors = pal, opacity = 0.9, method = "ngb", maxBytes = 16 * 1024^2)
  m <- leaflet::addLegend(m, "bottomright", pal = pal, values = lim, title = if(name == "DATE") "Date (days since 1970)" else name,
                          labFormat = fmt, opacity = 1)
  e <- as.vector(terra::ext(terra::project(terra::as.polygons(terra::ext(r), crs = terra::crs(r)), "EPSG:4326")))
  leaflet::fitBounds(m, e[[1]], e[[3]], e[[2]], e[[4]])
}


# "RBR of NBR, L8OLI, GF2020, R003P006" from the name of the file
sev_app_short_name <- function(path){
  x <- strsplit(sub("[.]tif$", "", basename(path)), "_", fixed = TRUE)
  vapply(x, function(p){
    if(length(p) < 6) paste(p, collapse = "_") else sprintf("%s of %s, %s, %s, %s", p[2], p[3], p[4], p[5], p[6])
  }, "")
}


# Files of the jobs and of the fires that were followed. Severity comes before the
# other layers (dates, number of images, index before and after the fire)
sev_app_products <- function(config){

  out <- data.frame(path = character(), name = character(), jobID = integer(), group = character())
  if(file.exists(sev_db_path(config))){
    p   <- sev_job_products(config = config)
    p   <- p[p$exists, ]
    out <- data.frame(path = p$path, name = sev_app_short_name(p$path), jobID = p$jobID, group = rep("Catalogue", nrow(p)))

    # Files of jobs that were removed from the list. Those that are being written are known.
    known <- basename(sev_job_rows("products", "productID", NULL, config)$path)
    f     <- list.files(file.path(config$projectDir, "products"), "_[RS][0-9]{3}P[0-9]{3}_.*[.]tif$", full.names = TRUE)
    f     <- f[!basename(f) %in% known]
    out   <- rbind(out, data.frame(path = f, name = sev_app_short_name(f), jobID = rep(NA_integer_, length(f)), group = rep("Catalogue", length(f))))
  }
  dir <- file.path(config$projectDir, "monitor")
  if(dir.exists(dir)){
    f    <- list.files(dir, "[.]tif$", recursive = TRUE, full.names = TRUE)
    name <- sev_app_short_name(f)
    area <- sub("^[A-Z0-9]+", "", sub(" .*", "", name))
    name <- paste0(sub("^([A-Z0-9]+)[a-z]*", "\\1", name), ifelse(area == "", "", paste0(", ", area)))
    out  <- rbind(out, data.frame(path = f, name = name, jobID = rep(NA_integer_, length(f)),
                                  group = sprintf("Fire %s", basename(dirname(f)))))
  }
  out   <- out[!duplicated(out$path), ]
  layer <- sub(" .*", "", out$name)
  return(out[order(match(out$group, unique(out$group)), grepl(", control$", out$name), match(layer, c("RBR", "RDT", "DELTA"), nomatch = 9)), ])
}


# Result with metrics that has this file
sev_app_monitor <- function(config, path){
  file <- file.path(config$projectDir, "monitor", "last-result.rds")
  if(is.null(path) || !nzchar(path) || !file.exists(file)) return(NULL)
  m <- readRDS(file)
  if(is.null(m$stats) || !(basename(path) %in% basename(m$rasters$path))) return(NULL)
  return(m)
}
