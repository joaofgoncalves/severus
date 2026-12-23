
## ----------------------------------------------------------------------------------- ##
## APP ----
## ----------------------------------------------------------------------------------- ##


#' Open the severus app
#'
#' An app in the browser to choose the settings, read and check fires, plan and run jobs,
#' follow the quota, and see the products. It uses the same functions and the same project
#' folder as R code, so both can be used together.
#'
#' @param config Settings to start with. By default, `severus.yml` in the working folder if
#' it exists, or the settings of the session.
#' @param ... Arguments of [shiny::runApp()], such as `port` or `launch.browser`.
#'
#' @return Nothing. The app runs until it is closed.
#'
#' @details
#' Jobs run in another R process: closing the browser or the app does not stop them.
#'
#' The app never asks for passwords. Use [sev_connect()] in R once before, to save the login.
#'
#' The app is meant for your own computer. Anyone who can open it can use your account.
#'
#' @examples
#' \dontrun{
#' sev_app()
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

  if(is.null(config)){
    config <- if(file.exists("severus.yml")) sev_config_read("severus.yml") else sev_config_get()
  }
  config$projectDir <- normalizePath(config$projectDir, winslash = "/", mustWork = FALSE)

  old <- options(shiny.maxRequestSize = 500 * 1024^2)
  on.exit(options(old), add = TRUE)

  # The settings are kept here, so the page can be loaded again with those of another project
  state <- new.env()
  state$config <- config
  keep  <- function(config) state$config <- config

  shiny::runApp(shiny::shinyApp(
    ui     = function(request) sev_app_ui(state$config),
    server = function(input, output, session) sev_app_server(state$config, keep)(input, output, session)), ...)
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
    header = shiny::tags$head(shiny::tags$style(shiny::HTML(sev_app_css()))),
    bslib::nav_panel("Setup",    sev_page_setup(config)),
    bslib::nav_panel("Fires",    sev_page_fires()),
    bslib::nav_panel("Plan",     sev_page_plan(config)),
    bslib::nav_panel("Jobs",     sev_page_jobs()),
    bslib::nav_panel("Usage",    sev_page_usage(config)),
    bslib::nav_panel("Products", sev_page_products())
  )
}


sev_app_css <- function() "
  .container-fluid { max-width: 1320px; }
  .navbar { position: sticky; top: 0; z-index: 1030; }
  .card, .card-body, .tab-content { overflow: visible !important; }
  .shiny-input-container { width: 100% !important; }
  .help { color: #5c5550; font-size: 0.875rem; margin: 0 0 0.75rem; }
  .actions { display: flex; flex-wrap: wrap; gap: 0.5rem; margin: 0.5rem 0; }
  .check-row { display: flex; gap: 0.6rem; padding: 0.35rem 0; border-bottom: 1px solid #e8e2dd; }
  .check-row .state { width: 4.5rem; flex: none; font-weight: 600; }
  .ok { color: #2F6B4A; } .bad { color: #A3202B; } .warn { color: #8A5A00; }
  .check-row .detail { color: #5c5550; overflow-wrap: anywhere; }
  .empty { padding: 1.5rem; text-align: center; color: #5c5550; background: #f7f4f1; border-radius: 6px; }
  .big { font-size: 1.7rem; font-weight: 600; font-variant-numeric: tabular-nums; }
  .bar { position: relative; height: 1.1rem; background: #ece6e1; border-radius: 6px; overflow: hidden; }
  .bar > div { height: 100%; }
  .selectize-input .item { max-width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  table.dataTable td { vertical-align: top; }
  .path-row { display: flex; gap: 0.5rem; align-items: flex-end; margin-bottom: 1rem; }
  .path-row .form-group { margin-bottom: 0; flex: 1; min-width: 0; }
  .path-row .btn { flex: none; padding-top: 0.375rem; padding-bottom: 0.375rem; }
  .browse-list { height: 40vh; min-height: 11rem; overflow: auto; border: 1px solid #d8d0ca; border-radius: 6px; margin-bottom: 1rem; }
  .browse-list button { display: block; width: 100%; padding: 0.35rem 0.75rem; border: 0; background: none; text-align: left; overflow-wrap: anywhere; }
  .browse-list button:hover, .browse-list button:focus-visible { background: #f3ece7; }
  .browse-list i { width: 1.4rem; color: #8a7d74; }
  .chosen { overflow-wrap: anywhere; }
  pre.log { max-height: 20rem; overflow: auto; white-space: pre-wrap; font-size: 0.82rem; }
"


sev_page_setup <- function(config){

  region <- config$region
  bslib::layout_columns(
    col_widths = bslib::breakpoints(sm = 12, lg = c(7, 5)),
    bslib::card(
      bslib::card_header("Project"),
      shiny::div(class = "path-row",
                 shiny::textInput("projectDir", "Project folder", config$projectDir),
                 shiny::actionButton("browseProject", "Browse...", class = "btn-outline-secondary")),
      shiny::p(class = "help", "Jobs, settings and products are saved here. Choose a folder with a project to open it."),
      shiny::textInput("geeProject", "Google Cloud project", config$geeProject),
      shiny::selectInput("geeUser", "Google login saved on this computer", sev_app_logins(config$geeUser), config$geeUser %||% ""),
      shiny::numericInput("eecuQuota", "Processing quota per month, in EECU-hours (optional)", config$eecuQuota, min = 1),
      bslib::accordion(
        open = FALSE,
        bslib::accordion_panel(
          "Region and coordinate system",
          shiny::p(class = "help", "Empty limits: all fires of the dataset. Degrees, for example -9.5, 36.9, -6.1, 42.2."),
          bslib::layout_columns(
            col_widths = 3,
            shiny::numericInput("xmin", "West",  region[["xmin"]] %||% NA),
            shiny::numericInput("ymin", "South", region[["ymin"]] %||% NA),
            shiny::numericInput("xmax", "East",  region[["xmax"]] %||% NA),
            shiny::numericInput("ymax", "North", region[["ymax"]] %||% NA)),
          shiny::textInput("crs", "Coordinate system: auto, or an EPSG code", as.character(config$crs)),
          shiny::selectInput("fireYearStart", "Fire year starts in", stats::setNames(1:12, month.name), config$fireYearStart)),
        bslib::accordion_panel(
          "Clouds and names",
          shiny::sliderInput("s2ClearScore", "Sentinel-2: how clear a pixel must be", 0.3, 0.9, config$s2ClearScore, 0.05),
          shiny::p(class = "help", "Higher values remove more clouds and shadows, and also more clear pixels."),
          shiny::checkboxInput("maskSnow", "Remove snow", config$maskSnow),
          shiny::textInput("projectCode", "Code at the start of file names", config$projectCode)),
        bslib::accordion_panel(
          "Storage",
          shiny::selectInput("storage", "Exports go to", c("Google Drive" = "drive", "Google Cloud Storage" = "gcs"), config$storage),
          shiny::textInput("driveFolder", "Folder", config$driveFolder),
          shiny::conditionalPanel("input.storage == 'gcs'", shiny::textInput("bucket", "Bucket", config$bucket)))),
      shiny::div(class = "actions",
                 shiny::actionButton("saveConfig", "Save settings", class = "btn-primary"),
                 shiny::actionButton("connect", "Connect to Google", class = "btn-outline-secondary"))),
    bslib::card(bslib::card_header("Checks"), shiny::uiOutput("checks"))
  )
}


sev_page_fires <- function(){
  bslib::layout_columns(
    col_widths = bslib::breakpoints(sm = 12, lg = c(4, 8)),
    bslib::card(
      bslib::card_header("Burned areas"),
      shiny::radioButtons("fireSource", "Where are they?", c("File on this computer" = "file", "Earth Engine asset" = "asset",
                                                           "Public dataset" = "public")),
      shiny::conditionalPanel(
        "input.fireSource == 'file'",
        shiny::p(class = "help", "GeoPackage, GeoJSON or shapefile, also zipped. It is copied to the project folder."),
        shiny::actionButton("browseFires", "Browse...", class = "btn-outline-secondary"),
        shiny::uiOutput("fireChosen")),
      # R can be on another computer, such as a server
      shiny::conditionalPanel(
        "input.fireSource == 'file' && !/^(localhost|127[.]0[.]0[.]1)$/.test(location.hostname)",
        shiny::fileInput("fireFile", "Or send a file from your computer", accept = c(".gpkg", ".geojson", ".json", ".zip"))),
      shiny::conditionalPanel("input.fireSource == 'asset'", shiny::textInput("fireAsset", "Asset", placeholder = "projects/my-project/assets/fires")),
      shiny::conditionalPanel("input.fireSource == 'public'", shiny::selectInput("firePublic", "Dataset", c("GlobFire", "MTBS"))),
      shiny::conditionalPanel(
        "input.fireSource != 'public'",
        shiny::uiOutput("fireFields"),
        shiny::textInput("dateFormat", "Date format, if it is not 2024-08-31", placeholder = "dd/MM/yyyy"),
        shiny::textInput("fireName", "Name of the dataset", "Fires"),
        shiny::textInput("fireCode", "Code for file names (letters)", "F")),
      shiny::div(class = "actions", shiny::actionButton("useFires", "Use these fires", class = "btn-primary")),
      shiny::hr(),
      shiny::selectInput("showDataset", "Look at", character()),
      shiny::numericInput("showYear", "Fire year", as.integer(format(Sys.Date(), "%Y")) - 1, min = 1984),
      shiny::numericInput("showSize", "Smallest fire, in hectares", 10, min = 0),
      shiny::div(class = "actions", shiny::actionButton("showFires", "Show on the map", class = "btn-outline-secondary"))),
    shiny::div(
      bslib::card(full_screen = TRUE, bslib::card_header("Map"), leaflet::leafletOutput("fireMap", height = 460)),
      bslib::card(bslib::card_header("Checks of the fires"), shiny::uiOutput("fireChecks")))
  )
}


sev_page_plan <- function(config){

  s    <- sev_sensors()
  sat  <- unique(s$satCode)
  names(sat) <- paste0(sat, ": ", s$name[match(sat, s$satCode)])
  base <- setdiff(sev_task_values(config)$baseIndex, NA)

  bslib::navset_card_tab(
    id = "planType",
    bslib::nav_panel(
      "Catalogue",
      shiny::p(class = "help", "One product for all the fires of each year, satellite and time window. Every fire uses its own ignition date."),
      bslib::layout_columns(
        col_widths = bslib::breakpoints(sm = 12, md = 6, lg = 4),
        shiny::selectInput("dataset", "Dataset", character()),
        shiny::selectizeInput("satCode", "Satellites", sat, "S2MSI", multiple = TRUE),
        shiny::selectizeInput("baseIndex", "Spectral index", base, "NBR", multiple = TRUE),
        shiny::selectizeInput("indicators", "Severity indicators", c("DELTA", "RDT", "RBR"), c("DELTA", "RDT", "RBR"), multiple = TRUE),
        shiny::selectizeInput("years", "Fire years", rev(1984:as.integer(format(Sys.Date(), "%Y"))), multiple = TRUE),
        shiny::selectizeInput("postFireRef", "Windows that end after (months)", seq(3, 36, 3), c(3, 6, 9, 12), multiple = TRUE),
        shiny::numericInput("minFireSize", "Smallest fire, in hectares", 10, min = 0),
        shiny::numericInput("window", "Length of each window, in months", 3, min = 1, max = 12),
        shiny::checkboxInput("provisional", "Do not wait for windows to end (provisional)", FALSE)),
      shiny::div(class = "actions",
                 shiny::actionButton("previewPlan", "Check the plan", class = "btn-outline-secondary"),
                 shiny::actionButton("countPlan", "Count fires and cost", class = "btn-outline-secondary"),
                 shiny::actionButton("addJobs", "Add to jobs", class = "btn-primary")),
      shiny::p(class = "help", "Counting asks Earth Engine for the fires. It uses very little quota and makes no products."),
      shiny::uiOutput("planTable")),
    bslib::nav_panel(
      "Follow a fire",
      shiny::p(class = "help", "One severity raster for each period after the fire. First show the fires on the map, in the Fires page."),
      bslib::layout_columns(
        col_widths = bslib::breakpoints(sm = 12, md = 6, lg = 4),
        shiny::selectizeInput("monFires", "Fires", character(), multiple = TRUE),
        shiny::selectInput("monSat", "Satellite", sat, "S2MSI"),
        shiny::selectInput("monIndex", "Spectral index", base, "NBR"),
        shiny::selectizeInput("monIndicators", "Severity indicators", c("DELTA", "RDT", "RBR"), "RBR", multiple = TRUE),
        shiny::numericInput("monMonths", "Months to follow", 24, min = 3),
        shiny::numericInput("monStep", "Length of each period, in months", 3, min = 1)),
      bslib::accordion(
        open = FALSE,
        bslib::accordion_panel(
          "Optional extras",
          shiny::p(class = "help", "These do not change the severity rasters."),
          shiny::checkboxInput("monStats", "Table of metrics", FALSE),
          shiny::checkboxInput("monControl", "Compare with an unburned ring around the fire", FALSE),
          shiny::conditionalPanel(
            "input.monControl",
            bslib::layout_columns(
              col_widths = 6,
              shiny::numericInput("monGap", "Distance from the fire, in metres", 100, min = 0),
              shiny::numericInput("monWidth", "Width of the ring, in metres", 500, min = 10)),
            shiny::checkboxInput("monAdjust", "Also save rasters minus the change of the ring", FALSE)))),
      shiny::div(class = "actions", shiny::actionButton("startMonitor", "Start", class = "btn-primary")),
      shiny::uiOutput("monStatus"))
  )
}


sev_page_jobs <- function(){
  shiny::div(
    bslib::card(
      bslib::card_header("Jobs"),
      shiny::uiOutput("runStatus"),
      shiny::div(class = "actions",
                 shiny::actionButton("runJobs", "Run", class = "btn-primary"),
                 shiny::actionButton("stopJobs", "Stop", class = "btn-outline-secondary")),
      shiny::sliderInput("maxShare", "Stop sending work when this part of the quota is used", 10, 100, 90, 5, post = "%"),
      shiny::uiOutput("jobsEmpty"),
      DT::DTOutput("jobs", fill = FALSE),
      shiny::div(class = "actions",
                 shiny::actionButton("retryJob", "Try again", class = "btn-outline-secondary"),
                 shiny::actionButton("downloadJob", "Download again", class = "btn-outline-secondary"),
                 shiny::actionButton("cancelJob", "Cancel", class = "btn-outline-secondary"),
                 shiny::actionButton("removeJob", "Remove from the list", class = "btn-outline-danger"))),
    bslib::card(bslib::card_header("Messages"), shiny::uiOutput("jobLog"))
  )
}


sev_page_usage <- function(config){
  bslib::card(
    bslib::card_header("Processing quota this month"),
    shiny::uiOutput("usage"),
    shiny::div(class = "actions", shiny::actionButton("updateUsage", "Read from Google", class = "btn-primary")),
    shiny::p(class = "help", "Google counts all the work of the Cloud project, not only this package. Values can take some minutes to appear."),
    shiny::uiOutput("usageJobs")
  )
}


sev_page_products <- function(){
  bslib::layout_columns(
    col_widths = bslib::breakpoints(sm = 12, lg = c(4, 8)),
    bslib::card(
      bslib::card_header("Files"),
      shiny::selectizeInput("product", "Product", character(), options = list(maxOptions = 2000)),
      shiny::selectizeInput("productFire", "Go to fire", character(), options = list(placeholder = "The largest")),
      shiny::div(class = "actions",
                 shiny::downloadButton("getProduct", "Save a copy", class = "btn-outline-secondary")),
      shiny::uiOutput("productPath"),
      shiny::uiOutput("productMeta")),
    shiny::div(
      bslib::card(full_screen = TRUE, bslib::card_header("Map"), leaflet::leafletOutput("productMap", height = 560)),
      shiny::uiOutput("monitorPlot"))
  )
}


## ----------------------------------------------------------------------------------- ##
## SERVER ----
## ----------------------------------------------------------------------------------- ##


# `keep` saves the settings outside the page, for when it is loaded again
sev_app_server <- function(start, keep = function(config) NULL){
  function(input, output, session){

    now <- shiny::reactiveValues(config = start, fires = NULL, upload = NULL, plan = NULL,
                                 usage = NULL, checks = 0, monitor = NULL, setup = 0, browse = NULL)

    # Run something and show the error, if there is one, instead of stopping the app
    attempt <- function(expr, wait = NULL){
      if(!is.null(wait)){
        id <- shiny::showNotification(wait, duration = NULL, closeButton = FALSE)
        on.exit(shiny::removeNotification(id))
      }
      tryCatch(expr, error = function(e){
        shiny::showNotification(sev_app_text(conditionMessage(e)), type = "error", duration = 12)
        NULL
      })
    }
    tell <- function(...) shiny::showNotification(paste0(...), type = "message", duration = 6)


    ## Choose a folder or a file ----

    browse <- function(files, from){
      now$browse <- list(files = files, dir = sev_browse_start(from), places = sev_browse_places())
      shiny::showModal(sev_browse_window(files))
    }
    shiny::observeEvent(input$browseProject, browse(FALSE, input$projectDir))
    shiny::observeEvent(input$browseFires,   browse(TRUE,  now$browsed %||% now$config$projectDir))

    output$browser <- shiny::renderUI({
      shiny::req(now$browse)
      sev_browse_page(now$browse$dir, now$browse$files, now$browse$places)
    })

    # A folder is opened, and a file is chosen
    go <- function(path) attempt({
      path <- sev_browse_path(path)
      if(dir.exists(path)){
        now$browse$dir <- path
      }else{
        if(!isTRUE(now$browse$files) || !grepl(SEV_BROWSE_FILES, path, ignore.case = TRUE)) stop("Choose a ", if(isTRUE(now$browse$files)) "GeoPackage, GeoJSON or shapefile." else "folder.")
        now$browsed <- dirname(path)
        shiny::removeModal()
        choose_fires(path, basename(path))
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
      if(path != now$config$projectDir && file.exists(settings)){
        config <- sev_config_read(settings)
        config$projectDir <- path
        now$config <- config
        keep(config)
        session$reload()   # all pages start again with these settings
      }else{
        shiny::updateTextInput(session, "projectDir", value = path)
      }
      shiny::removeModal()
    }))


    ## Setup ----

    # The settings of the page. Those of another project are never replaced by mistake.
    read_page <- function(){
      new <- sev_app_config(input, now$config)
      if(new$projectDir != now$config$projectDir && file.exists(file.path(new$projectDir, "severus.yml"))){
        stop("That folder already has a project with its own settings. Use Browse to open it.")
      }
      new
    }

    shiny::observeEvent(input$saveConfig, attempt({
      now$config <- read_page()
      dir.create(now$config$projectDir, showWarnings = FALSE, recursive = TRUE)
      sev_config_write(now$config, file.path(now$config$projectDir, "severus.yml"), overwrite = TRUE)
      keep(now$config)
      now$setup <- now$setup + 1
      tell("Settings saved in ", file.path(now$config$projectDir, "severus.yml"))
    }))

    shiny::observeEvent(input$connect, {
      done <- attempt({
        now$config <- read_page()
        py <- sev_python_status()
        if(!py$login) stop("There is no saved login. Close the app, use sev_connect() in R once, and open the app again.")
        # With another name, rgee would start a new login and wait for it in the console
        if(!sev_login_ok(now$config$geeUser, py$logins)) stop(sev_login_text(now$config$geeUser, py$logins))
        sev_connect(now$config, drive = now$config$storage == "drive")
      }, "Connecting to Google...")
      if(isTRUE(done)) tell("Connected.")
      now$setup <- now$setup + 1
    })

    setup <- shiny::reactive({
      now$setup
      sev_setup(now$config, quiet = TRUE)
    })
    output$checks <- shiny::renderUI({
      x <- setup()
      lapply(seq_len(nrow(x)), function(i) sev_app_check(x$check[i], x$ok[i], x$detail[i]))
    })

    # The list of logins is only filled again if it changes
    logins <- shiny::reactiveVal()
    shiny::observe(logins(attr(setup(), "logins")))
    shiny::observeEvent(logins(), {
      user <- input$geeUser %||% ""
      shiny::updateSelectInput(session, "geeUser", choices = sev_app_logins(user, logins()), selected = user)
    })


    ## Fires ----

    choose_fires <- function(path, name) attempt({
      now$upload <- NULL
      now$upload <- sev_app_upload(path, name, now$config)
      shiny::updateTextInput(session, "dateFormat", value = now$upload$format)
    }, "Reading the file...")
    shiny::observeEvent(input$fireFile, choose_fires(input$fireFile$datapath, input$fireFile$name))

    output$fireChosen <- shiny::renderUI({
      shiny::p(class = "help chosen", if(is.null(now$upload)) "No file yet." else paste("File:", now$upload$path))
    })

    output$fireFields <- shiny::renderUI({
      if(identical(input$fireSource, "asset")){
        return(shiny::tagList(
          shiny::textInput("dateField", "Field with the ignition date", "fire_date"),
          shiny::textInput("idField", "Field that identifies each fire (optional)"),
          shiny::textInput("areaField", "Field with the area in hectares (optional)")))
      }
      if(is.null(now$upload)) return(NULL)
      f    <- now$upload$fields
      none <- c("(none)" = "")
      shiny::tagList(
        shiny::selectInput("dateField", "Field with the ignition date", f, now$upload$date),
        shiny::selectInput("idField", "Field that identifies each fire", c(none, f)),
        shiny::selectInput("areaField", "Field with the area in hectares", c("(calculate)" = "", f)))
    })

    shiny::observeEvent(input$useFires, attempt({
      new <- sev_app_dataset(input, now$upload)
      if(!is.null(new$file)) sev_file_fires(new, now$config)   # read it now, to find problems
      all <- now$config$datasets
      all[[new$name]] <- new
      now$config$datasets <- all
      now$setup <- now$setup + 1
      now$newest <- new$name
      if(!is.null(new$file)){
        fires <- sev_file_fires(new, now$config)
        now$fires <- fires
        year <- stats::na.omit(fires$fire_year)
        if(length(year) > 0) shiny::updateNumericInput(session, "showYear", value = max(year))
      }
      tell("Dataset ", new$name, " is ready. Save the settings to keep it.")
    }, "Reading the fires..."))

    shiny::observe({
      n    <- names(now$config$datasets)
      last <- now$newest %||% utils::tail(n, 1)
      shiny::updateSelectInput(session, "showDataset", choices = n, selected = last)
      shiny::updateSelectInput(session, "dataset", choices = n, selected = last)
    })

    shiny::observeEvent(input$showFires, {
      shiny::req(input$showDataset)
      f <- attempt(sev_fires_get(input$showDataset, input$showYear, minFireSize = input$showSize, config = now$config), "Getting the fires...")
      if(is.null(f)) return()
      now$fires <- f
      if(nrow(f) == 0) tell("There are no fires in that year.")
    })

    output$fireMap <- leaflet::renderLeaflet(sev_app_fire_map(now$fires))

    output$fireChecks <- shiny::renderUI({
      if(is.null(now$fires)) return(shiny::div(class = "empty", "Choose a dataset to see its fires."))
      f <- now$fires
      p <- sev_fires_check(f)
      shiny::tagList(
        shiny::p(sprintf("%s, %s ha.", sev_app_count(nrow(f), "fire"), format(round(sum(f$area_ha)), big.mark = ","))),
        if(nrow(p) == 0) sev_app_check("Dates and shapes", TRUE, "No problems found."),
        lapply(seq_len(nrow(p)), function(i){
          sev_app_check(p$check[i], if(p$type[i] == "error") FALSE else NA, sprintf("%s: %s", sev_app_count(p$n[i], "fire"), p$fires[i]))
        }))
    })

    shiny::observeEvent(now$fires, {
      f <- now$fires[!is.na(now$fires$fire_date) & !sf::st_is_empty(now$fires), ]
      f <- f[order(-f$area_ha), ]
      choices <- stats::setNames(f$fire_id, sprintf("%s, %s, %s ha", f$fire_id, f$fire_date, format(round(f$area_ha), trim = TRUE)))
      shiny::updateSelectizeInput(session, "monFires", choices = choices, server = TRUE)
    })


    ## Plan ----

    tasks <- function(){
      if(is.null(input$dataset) || input$dataset == "") stop("Choose the fires first, in the Fires page.")
      if(length(input$years) == 0) stop("Choose at least one fire year.")
      sev_app_tasks(input, now$config)
    }

    shiny::observeEvent(input$previewPlan, now$plan <- attempt(sev_job_plan(tasks(), config = now$config)))
    shiny::observeEvent(input$countPlan, {
      now$plan <- attempt(sev_job_plan(tasks(), count = TRUE, config = now$config), "Counting fires in Earth Engine...")
    })

    output$planTable <- shiny::renderUI({
      if(is.null(now$plan)) return(NULL)
      p <- now$plan
      counted <- !all(is.na(p$nFires))
      shiny::tagList(
        shiny::p(shiny::strong(sprintf("%s, %d ready.", sev_app_count(nrow(p), "job"), sum(p$ok))),
                 if(counted) sprintf(" About %s EECU-hours. Real cost can be several times higher or lower.", signif(sum(p$eecuEstimate, na.rm = TRUE), 2))),
        DT::DTOutput("plan", fill = FALSE))
    })

    output$plan <- DT::renderDT({
      shiny::req(now$plan)
      sev_app_table(sev_app_plan_rows(now$plan), selection = "none")
    })

    shiny::observeEvent(input$addJobs, {
      n <- attempt({
        t  <- tasks()
        ok <- sev_job_plan(t, config = now$config)$ok
        if(!any(ok)) stop("None of these can be calculated. Use 'Check the plan' to see why.")
        length(sev_job_add(t, provisional = input$provisional, config = now$config))
      })
      if(!is.null(n)){
        tell(sev_app_count(n, "job"), " in the list. Use Run in the Jobs page.")
        now$checks <- now$checks + 1
      }
    })


    ## Follow a fire ----

    shiny::observeEvent(input$startMonitor, attempt({
      if(length(input$monFires) == 0) stop("Choose at least one fire.")
      if(!is.null(now$monitor) && now$monitor$process$is_alive()) stop("Wait for the current one to finish.")
      fires  <- now$fires[now$fires$fire_id %in% input$monFires, ]
      folder <- file.path(now$config$projectDir, "monitor")
      log    <- sev_background_log(now$config, "monitor")
      modis  <- if(input$monSat %in% c("MOD", "MYD")) sev_app_modis(input$monSat, input$monIndex) else NA
      args   <- list(fires = fires, satCode = input$monSat, modisProduct = modis, baseIndex = input$monIndex, indicators = input$monIndicators,
                     months = input$monMonths, step = input$monStep, stats = input$monStats || input$monControl,
                     control = if(input$monControl) sev_control_ring(input$monGap, input$monWidth),
                     adjust = input$monControl && input$monAdjust, folder = folder, config = now$config)
      p <- sev_background(function(args){
        out <- do.call(severus::sev_monitor_fire, args)
        saveRDS(out, file.path(args$folder, "last-result.rds"))
      }, args, log)
      now$monitor <- list(process = p, log = log, started = Sys.time())
    }))

    output$monStatus <- shiny::renderUI({
      m <- now$monitor
      if(is.null(m)) return(NULL)
      alive <- m$process$is_alive()
      if(alive) shiny::invalidateLater(2000)
      text  <- sev_app_log(m$log)
      ok    <- !alive && identical(m$process$get_exit_status(), 0L)
      shiny::tagList(
        shiny::p(class = if(alive) "" else if(ok) "ok" else "bad",
                 if(alive) "Working. You can leave this page." else if(ok) "Finished. See the Products page." else "Stopped with an error:"),
        shiny::pre(class = "log", text))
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
      stopping <- file.exists(sev_stop_path(now$config))
      if(running()) shiny::p(class = "ok", if(stopping) "Stopping after the current step..." else "Running. You can close this page: the jobs continue.")
      else if(n > 0) shiny::p(sprintf("Not running. %s to do.", sev_app_count(n, "job")))
      else shiny::p(class = "help", "Nothing to run.")
    })

    output$jobsEmpty <- shiny::renderUI({
      j <- jobs()
      if(is.null(j) || nrow(j) == 0) shiny::div(class = "empty", "There are no jobs yet. Add them in the Plan page.")
    })

    output$jobs <- DT::renderDT({
      j <- shiny::isolate(jobs())
      shiny::req(j, nrow(j) > 0)
      sev_app_table(sev_app_job_rows(j), selection = "multiple")
    })
    # The table is updated without losing the selection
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

    shiny::observeEvent(input$runJobs, {
      attempt(sev_job_run_background(maxShare = input$maxShare / 100, config = now$config), "Starting...")
      now$checks <- now$checks + 1
    })
    shiny::observeEvent(input$stopJobs, { attempt(sev_job_stop(now$config)); now$checks <- now$checks + 1 })
    shiny::observeEvent(input$retryJob, attempt({ sev_job_retry(selected(), config = now$config); tell("Ready. Use Run to continue.") }))
    shiny::observeEvent(input$downloadJob, attempt({ sev_job_retry(selected(), from = "download", config = now$config); tell("Ready. Use Run to continue.") }))
    shiny::observeEvent(input$cancelJob, attempt({ sev_job_cancel(selected(), config = now$config); tell("Cancelled.") }, "Cancelling..."))

    shiny::observeEvent(input$removeJob, attempt({
      id <- selected()
      shiny::showModal(shiny::modalDialog(
        title = "Remove from the list?",
        sprintf("Jobs %s and their messages are removed. Product files are kept.", paste(id, collapse = ", ")),
        footer = shiny::tagList(shiny::modalButton("Keep"), shiny::actionButton("removeYes", "Remove", class = "btn-danger"))))
    }))
    shiny::observeEvent(input$removeYes, {
      attempt(sev_job_remove(selected(), config = now$config))
      shiny::removeModal()
    })

    output$jobLog <- shiny::renderUI({
      j <- jobs()
      shiny::req(j)
      id  <- j$jobID[input$jobs_rows_selected]
      log <- sev_job_log(if(length(id) > 0) id, n = 100, config = now$config)
      err <- if(!running()) sev_app_failure(file.path(now$config$projectDir, "work", "background.log"))
      shiny::tagList(
        shiny::p(class = "help", if(length(id) > 0) paste("Jobs", paste(id, collapse = ", ")) else "All jobs. Select some in the table to see only theirs."),
        if(!is.null(err)) shiny::p(shiny::strong(class = "bad", "The last run stopped: "), err),
        if(nrow(log) == 0) shiny::div(class = "empty", "No messages yet.") else
          shiny::pre(class = "log", paste(rev(sprintf("%s  Job %s  %s", log$time, log$jobID, log$message)), collapse = "\n")))
    })


    ## Usage ----

    shiny::observeEvent(input$updateUsage, {
      now$usage <- attempt({ sev_ensure_connected(now$config, drive = FALSE); sev_eecu_usage(now$config) }, "Asking Google...")
    })

    output$usage <- shiny::renderUI({
      if(is.null(now$usage)) return(shiny::div(class = "empty", "Read the value from Google to see it here."))
      sev_app_usage(now$usage)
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
      if(!nzchar(input$product %||% "") || !file.exists(input$product)) return(sev_app_base_map())
      f   <- productFires()
      box <- NULL
      if(!is.null(f) && nrow(f) > 0){
        i   <- if(nzchar(input$productFire %||% "")) match(input$productFire, f$id) else 1
        if(is.na(i)) i <- 1
        box <- unlist(f[i, c("xmin", "xmax", "ymin", "ymax")])
      }
      attempt(sev_app_raster_map(input$product, box)) %||% sev_app_base_map()
    })

    output$productPath <- shiny::renderUI({
      if(is.null(input$product) || input$product == "") return(shiny::div(class = "empty", "Finished products appear here."))
      shiny::p(class = "help", style = "overflow-wrap: anywhere", input$product)
    })

    output$productMeta <- shiny::renderUI({
      path <- paste0(input$product, ".meta.csv")
      if(length(path) != 1 || !file.exists(path)) return(NULL)
      m <- utils::read.csv(path, colClasses = "character")
      m <- m[nzchar(m[[ncol(m)]]) & m[[ncol(m)]] != "N/A", ]
      bslib::accordion(open = FALSE, bslib::accordion_panel(
        "How it was made", shiny::tags$dl(lapply(seq_len(nrow(m)), function(i) shiny::tagList(
          shiny::tags$dt(m[[1]][i]), shiny::tags$dd(m[[ncol(m)]][i]))))))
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


sev_app_count <- function(n, what) paste0(format(n, big.mark = ","), " ", what, if(n != 1) "s")


# Messages without the colours of the terminal
sev_app_text <- function(x) gsub("\033\\[[0-9;]*m", "", paste(x, collapse = " "))


# Settings from the fields of the page
sev_app_config <- function(input, config){

  text <- function(x) if(is.null(x) || !nzchar(trimws(x))) NULL else trimws(x)
  box  <- c(input$xmin, input$ymin, input$xmax, input$ymax)
  if(sum(is.na(box)) %in% 1:3) stop("Fill in the four limits of the region, or none.")

  crs <- text(input$crs) %||% "auto"
  if(grepl("^[0-9]+$", crs)) crs <- as.integer(crs)

  new <- unclass(config)
  new$datasets <- unname(new$datasets)
  new[c("projectDir", "geeProject", "geeUser", "eecuQuota", "region", "crs", "fireYearStart", "s2ClearScore",
        "maskSnow", "projectCode", "storage", "driveFolder", "bucket")] <- list(
    normalizePath(text(input$projectDir) %||% ".", winslash = "/", mustWork = FALSE),
    text(input$geeProject), text(input$geeUser),
    if(!is.null(input$eecuQuota) && !is.na(input$eecuQuota)) input$eecuQuota,
    if(length(box) == 4 && !anyNA(box)) box, crs, as.integer(input$fireYearStart), input$s2ClearScore,
    isTRUE(input$maskSnow), text(input$projectCode) %||% "SEV", input$storage, text(input$driveFolder) %||% "severus",
    if(identical(input$storage, "gcs")) text(input$bucket))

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
    sub   <- file.path(dir, sub("[.]zip$", "", name, ignore.case = TRUE))
    files <- utils::unzip(path, list = TRUE)$Name
    if(any(grepl("(^|/)[.][.](/|$)|^/|^[A-Za-z]:", files))) stop("The zip file is not valid.")
    dir.create(dir, showWarnings = FALSE, recursive = TRUE)
    utils::unzip(path, exdir = sub)
    path <- list.files(sub, "[.](shp|gpkg|geojson)$", recursive = TRUE, full.names = TRUE, ignore.case = TRUE)
    if(length(path) != 1) stop("The zip file must have one shapefile.")
  }else{
    # A shapefile has several files with the same name
    parts <- path
    if(grepl("[.]shp$", name, ignore.case = TRUE)){
      all   <- list.files(dirname(path), full.names = TRUE)
      parts <- all[tolower(tools::file_path_sans_ext(all)) == tolower(tools::file_path_sans_ext(path)) &
                     tolower(tools::file_ext(all)) %in% c("shp", "shx", "dbf", "prj", "cpg")]
      lost  <- setdiff(c("shx", "dbf", "prj"), tolower(tools::file_ext(parts)))
      if(length(lost) > 0) stop("The shapefile is not complete. Missing: ", paste0(".", lost, collapse = ", "))
    }
    if(!inside){
      dir.create(dir, showWarnings = FALSE, recursive = TRUE)
      to <- file.path(dir, paste0(tools::file_path_sans_ext(name), ".", tools::file_ext(parts)))
      if(!all(file.copy(parts, to, overwrite = TRUE))) stop("The file could not be copied to ", dir)
      path <- file.path(dir, name)
    }
  }

  x      <- sev_read_shapes(path)
  fields <- setdiff(names(x), attr(x, "sf_column"))

  # The most likely date field: the one with most dates, and then the one with a good name
  guess  <- lapply(fields, function(f) sev_guess_dates(x[[f]]))
  likely <- grepl("date|data|fecha|datum|ignition|start", fields, ignore.case = TRUE)
  best   <- order(-vapply(guess, function(g) g$share, 0), -likely)[1]
  if(startsWith(same(path), same(paste0(config$projectDir, "/")))) path <- substring(path, nchar(config$projectDir) + 2)
  return(list(path = path, fields = fields, date = fields[best], format = guess[[best]]$format))
}


sev_app_dataset <- function(input, upload){

  if(identical(input$fireSource, "public")) return(sev_dataset_public(input$firePublic))

  text <- function(x) if(is.null(x) || !nzchar(trimws(x))) NULL else trimws(x)
  file <- identical(input$fireSource, "file")
  if(file && is.null(upload)) stop("Choose a file first.")
  if(!file && is.null(text(input$fireAsset))) stop("Write the name of the asset first.")

  sev_dataset(name = text(input$fireName) %||% "Fires", code = text(input$fireCode) %||% "F",
              asset = if(!file) text(input$fireAsset), file = if(file) upload$path,
              dateField = text(input$dateField) %||% "fire_date", idField = text(input$idField),
              areaField = text(input$areaField), dateFormat = text(input$dateFormat))
}


# MODIS product with the bands of an index: 500 m reflectance, unless the index needs others
sev_app_modis <- function(satCode, baseIndex){
  s <- sev_sensors()
  p <- stats::na.omit(s$modisProduct[s$satCode == satCode])
  p[grepl("09A1", p)][1]
}


# Satellites that need different options are put together in one table
sev_app_tasks <- function(input, config){
  out <- lapply(input$satCode, function(sat){
    sev_task_generate(satCode = sat, modisProduct = if(sat %in% c("MOD", "MYD")) sev_app_modis(sat, input$baseIndex) else NA,
                      baseIndex = input$baseIndex, severityIndicator = input$indicators, burntAreaDataset = input$dataset,
                      referenceYear = as.integer(input$years), postFireRef = as.numeric(input$postFireRef),
                      preFireRef = input$window, minFireSize = input$minFireSize, config = config)
  })
  return(do.call(rbind, out))
}


sev_app_plan_rows <- function(p){
  data.frame(Satellite = p$satCode, Index = p$baseIndex, Indicators = gsub(",", ", ", p$indicators), Year = p$referenceYear,
             Window = sprintf("Months %d to %d", p$postFireRef - p$preFireRef + 1, p$postFireRef),
             Ready = ifelse(p$ok, "Yes", "No"), `Complete on` = p$completeOn, Fires = p$nFires %||% NA,
             `EECU-hours` = signif(as.numeric(p$eecuEstimate %||% NA), 2), Notes = p$message, check.names = FALSE)
}


sev_app_job_rows <- function(j){
  status <- c(ready = "To do", waiting = "Waiting", running = "Running", done = "Done", failed = "Failed", cancelled = "Cancelled")
  data.frame(Job = j$jobID, Status = ifelse(j$status %in% names(status), status[j$status], j$status),
             Progress = sprintf("%d%%", round(100 * j$progress)), Satellite = j$satCode, Index = j$baseIndex,
             Indicators = gsub(",", ", ", j$indicators), Dataset = j$burntAreaDataset, Year = j$referenceYear,
             Window = sprintf("Months %d to %d", j$postFireRef - j$preFireRef + 1, j$postFireRef),
             Fires = j$nFires, `EECU-hours` = signif(ifelse(is.na(j$eecuUsed), 0, j$eecuUsed), 3),
             Notes = ifelse(!is.na(j$error), j$error, ifelse(j$status == "waiting", paste("Until", j$completeOn), "")), check.names = FALSE)
}


sev_app_table <- function(x, selection){
  DT::datatable(x, rownames = FALSE, selection = selection, class = "compact stripe",
                options = list(pageLength = 15, dom = if(nrow(x) > 15) "ftp" else "t", scrollX = TRUE, order = list()))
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

sev_app_base_map <- function(){
  m <- leaflet::leaflet(options = leaflet::leafletOptions(worldCopyJump = TRUE))
  m <- leaflet::addProviderTiles(m, "OpenStreetMap", group = "Map")
  m <- leaflet::addProviderTiles(m, "Esri.WorldImagery", group = "Images")
  m <- leaflet::addLayersControl(m, baseGroups = c("Map", "Images"), position = "topright")
  leaflet::setView(m, 0, 20, 2)
}


sev_app_fire_map <- function(fires){

  m <- sev_app_base_map()
  if(is.null(fires)) return(m)
  fires <- fires[!sf::st_is_empty(fires), ]
  if(nrow(fires) == 0) return(m)

  label <- sprintf("%s: %s, %s ha", fires$fire_id, ifelse(is.na(fires$fire_date), "no date", as.character(fires$fire_date)),
                   format(round(fires$area_ha), big.mark = ",", trim = TRUE))
  color <- ifelse(is.na(fires$fire_date), "#A3202B", "#C4511F")

  if(nrow(fires) > 1500){
    # Many fires: a point in each
    xy <- suppressWarnings(sf::st_coordinates(sf::st_centroid(sf::st_geometry(fires))))
    m  <- leaflet::addCircleMarkers(m, xy[, 1], xy[, 2], radius = 3, stroke = FALSE, fillColor = color, fillOpacity = 0.7, label = label)
  }else{
    shape <- suppressWarnings(sf::st_simplify(sf::st_geometry(fires), dTolerance = 20))
    shape[sf::st_is_empty(shape)] <- sf::st_geometry(fires)[sf::st_is_empty(shape)]
    m <- leaflet::addPolygons(m, data = sf::st_sf(geometry = shape), color = color, weight = 1.5, fillOpacity = 0.35, label = label)
  }
  b <- as.numeric(sf::st_bbox(fires))
  leaflet::fitBounds(m, b[1], b[2], b[3], b[4])
}


# Part of a raster around a fire, or all of it, with at most half a million pixels
sev_app_raster_map <- function(path, box = NULL){

  r <- terra::rast(path)
  if(!is.null(box)){
    pad <- max(box[2] - box[1], box[4] - box[3]) * 0.15 + 5 * terra::res(r)[1]
    r   <- terra::crop(r, terra::ext(box[1] - pad, box[2] + pad, box[3] - pad, box[4] + pad))
  }
  if(terra::ncell(r) > 5e5) r <- terra::spatSample(r, 5e5, "regular", as.raster = TRUE)

  name  <- sub("^[^_]+_([^_]+)_.*$", "\\1", basename(path))
  scale <- if(grepl("^(DATE|NPRE|NPOST)", name)) 1 else 10000
  r     <- r / scale
  m     <- sev_app_base_map()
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
