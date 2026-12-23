skip_if_not_installed("shiny")
skip_if_not_installed("bslib")
skip_if_not_installed("DT")
skip_if_not_installed("leaflet")

# Looking for Python takes some seconds, and only test-config.R needs the real one
local_mocked_bindings(sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE, logins = NULL))

# A project with one finished job, two fires and real small rasters
app_project <- function(env = parent.frame()){
  config <- job_config(env = env)
  fake_google(env = env)
  sev_job_add(job_tasks(config), config = config)
  run_quiet(config = config)
  config
}

setup_inputs <- function(session, config){
  session$setInputs(projectDir = config$projectDir, geeProject = "my-project", geeUser = "", eecuQuota = 1000,
                    xmin = NA, ymin = NA, xmax = NA, ymax = NA, crs = "32755", fireYearStart = "7", s2ClearScore = 0.7,
                    maskSnow = TRUE, projectCode = "ABC", storage = "drive", driveFolder = "here", bucket = "")
}

test_that("the pages can be built", {
  html <- as.character(sev_app_ui(sev_config(projectDir = tempdir())))
  for(page in c("Setup", "Fires", "Plan", "Jobs", "Usage", "Products")) expect_match(html, page, fixed = TRUE)
})

test_that("settings are saved from the page and read again", {
  config <- job_config()
  shiny::testServer(sev_app_server(config), {
    setup_inputs(session, config)
    session$setInputs(saveConfig = 1)
    expect_equal(now$config$fireYearStart, 7)
  })
  saved <- sev_config_read(file.path(config$projectDir, "severus.yml"))
  expect_equal(saved[c("projectCode", "crs", "maskSnow", "s2ClearScore", "geeProject", "eecuQuota")],
               sev_config(projectCode = "ABC", crs = 32755, maskSnow = TRUE, s2ClearScore = 0.7, geeProject = "my-project",
                          eecuQuota = 1000)[c("projectCode", "crs", "maskSnow", "s2ClearScore", "geeProject", "eecuQuota")],
               ignore_attr = TRUE)
  expect_named(saved$datasets, names(config$datasets))
})

test_that("a file can be uploaded, checked and used, and the plan added to jobs", {
  config <- sev_config(projectDir = withr::local_tempdir())
  dir    <- withr::local_tempdir()
  sf::st_write(shapes(code = c("x", "y", "z"), start_day = c("03/02/2019", "20/08/2019", "26/12/2019")),
               file.path(dir, "my fires.shp"), quiet = TRUE)
  zip <- file.path(dir, "fires.zip")
  withr::with_dir(dir, utils::zip(zip, list.files(pattern = "my fires"), flags = "-q"))
  skip_if(!file.exists(zip), "zip is not available")

  shiny::testServer(sev_app_server(config), {
    session$setInputs(fireSource = "file", fireFile = data.frame(name = "fires.zip", datapath = zip))
    expect_setequal(now$upload$fields, c("code", "start_day"))
    expect_equal(now$upload[c("date", "format")], list(date = "start_day", format = "dd/MM/yyyy"))
    session$setInputs(dateField = "start_day", idField = "code", areaField = "", dateFormat = "dd/MM/yyyy",
                      fireName = "Mine", fireCode = "MI", useFires = 1)
    expect_equal(now$fires$fire_date, as.Date(c("2019-02-03", "2019-08-20", "2019-12-26")))
    expect_match(output$fireChecks$html, "No problems found")

    session$setInputs(dataset = "Mine", satCode = c("L8OLI", "MOD"), baseIndex = "NBR", indicators = c("DELTA", "RBR"), years = "2019",
                      postFireRef = c("3", "6"), minFireSize = 1, window = 3, provisional = FALSE)
    session$elapse(500)
    expect_equal(nrow(planned()), 4)
    expect_true(all(planned()$ok))
    expect_match(output$planSummary$html, "4 jobs, 8 files")
    expect_equal(sev_app_plan_rows(planned())$Window, rep(c("Months 1 to 3", "Months 4 to 6"), 2))
    session$setInputs(addJobs = 1)
    expect_equal(sev_job_list(config = now$config)$indicators, rep("DELTA,RBR", 4))
  })
})

test_that("jobs and their messages are shown, and problems do not stop the app", {
  config <- app_project()
  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Jobs", maxShare = 90)
    session$elapse(3000)
    expect_equal(sev_app_job_rows(jobs())$Status, "Done")
    expect_match(output$runStatus$html, "Nothing to run")
    expect_match(output$jobs, "Indicators")
    expect_equal(sev_app_job_rows(jobs())$Indicators, "DELTA, RBR")
    expect_match(output$usageJobs$html, "L8OLI")
    session$setInputs(cancelJob = 1)          # nothing selected
    expect_match(output$jobLog$html, "Job 1")
    session$setInputs(jobs_rows_selected = 1, downloadJob = 1)
    expect_match(sev_job_list(config = config)$status, "running")
    session$setInputs(removeJob = 1, removeYes = 1)   # still running
    expect_equal(nrow(sev_job_list(config = config)), 1)
    session$setInputs(cancelJob = 2)                  # asks first
    expect_match(sev_job_list(config = config)$status, "running")
    session$setInputs(cancelYes = 1)
    expect_equal(sev_job_list(config = config)$status, "cancelled")
    session$setInputs(removeYes = 2)
    expect_equal(nrow(sev_job_list(config = config)), 0)
  })
})

test_that("products are listed and can be put on a map", {
  config <- app_project()
  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Products", product = sev_app_products(config)$path[1], productFire = "")
    expect_match(output$productPath$html, "SEV_")
    expect_match(output$productMeta$html, "How it was made")
    expect_match(output$productMap, "addRasterImage")
    session$setInputs(productFire = productFires()$id[2])
    expect_match(output$productMap, "addRasterImage")
  })
  p <- sev_app_products(config)
  expect_gt(nrow(p), 0)
  f <- sev_job_fires(1, config = config)
  m <- sev_app_raster_map(p$path[1], unlist(f[1, c("xmin", "xmax", "ymin", "ymax")]))
  expect_s3_class(m, "leaflet")
})

test_that("the maps of fires work with few, many and no fires", {
  few <- sev_fires_read(shapes(fire_date = c("2019-02-03", NA, "2019-12-26")))
  expect_s3_class(sev_app_fire_map(few), "leaflet")
  expect_s3_class(sev_app_fire_map(few[0, ]), "leaflet")
  expect_s3_class(sev_app_fire_map(few[rep(1:3, 600), ]), "leaflet")
})

test_that("jobs stop when asked, and the account is not in the log of the app", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  expect_false(sev_job_running(config))
  lock <- sev_run_lock(config)
  # In the same process the lock can be taken again: only the file for stopping is tested
  filelock::unlock(lock)
  file.create(sev_stop_path(config))
  start <- Sys.time()
  sev_wait(30, config)
  expect_lt(as.numeric(Sys.time() - start, units = "secs"), 2)
  run_quiet(config = config)
  expect_false(file.exists(sev_stop_path(config)))

  path <- withr::local_tempfile(lines = c("some text", "FAILED: No access", "to the project"))
  expect_equal(sev_app_failure(path), "No access to the project")
  expect_null(sev_app_failure("nothing"))

  log <- c("-- rgee 1.1.8 --", " v user: someone@example.com", "\033[32mv\033[39m Job 1: Batch 1 sent (2 fires)")
  expect_equal(sev_app_text_lines(log), "v Job 1: Batch 1 sent (2 fires)")
})


test_that("files of a followed fire come after the catalogue, severity first", {
  config <- app_project()
  dir <- file.path(config$projectDir, "monitor", "7")
  dir.create(dir, recursive = TRUE)
  file.create(file.path(dir, sprintf("SEV_%s_NBR_S2MSI_F7_R003P003_32755_20261223_v03.tif", c("NPOST", "RBR", "RBRcontrol", "RBRadjusted"))))

  p <- sev_app_products(config)
  expect_equal(unique(p$group), c("Catalogue", "Fire 7"))
  f <- p[p$group == "Fire 7", ]
  expect_equal(f$name, paste0(c("RBR", "RBR", "NPOST", "RBR"), " of NBR, S2MSI, F7, R003P003", c("", ", adjusted", "", ", control")))
  expect_match(p$name[1], "^RBR")
})


## Choose folders and files ----

test_that("folders and files with polygons are listed", {
  dir <- normalizePath(withr::local_tempdir(), winslash = "/")
  for(nm in c("b folder", "A", ".hidden", "$RECYCLE.BIN")) dir.create(file.path(dir, nm))
  file.create(file.path(dir, c("fires.GPKG", "fires.shp", "fires.dbf", "notes.txt")))
  expect_equal(sev_browse_list(dir)$name, c("A", "b folder"))
  expect_equal(sev_browse_list(dir, files = TRUE)$name, c("A", "b folder", "fires.GPKG", "fires.shp"))
  expect_equal(nrow(sev_browse_list(file.path(dir, "A"))), 0)
  expect_equal(sev_browse_start(file.path(dir, "A", "not", "yet")), file.path(dir, "A"))
  expect_true(all(dir.exists(sev_browse_places())))

  expect_equal(sev_browse_path(paste0('"', dir, '/A"')), file.path(dir, "A"))
  expect_error(sev_browse_path(file.path(dir, "nothing")), "does not exist")
  expect_equal(sev_browse_join("D:/", "x"), "D:/x")
  if(.Platform$OS.type == "windows") expect_equal(sev_browse_path(gsub("/", "\\\\", file.path(dir, "A"))), file.path(dir, "A"))
})

test_that("the project folder is chosen in the window, and a project that exists is opened", {
  local_mocked_bindings(sev_python_status = function() list(python = FALSE, python_path = NA, ee = FALSE, ee_version = NA, login = FALSE, logins = NULL),
                        .package = "severus")
  top    <- normalizePath(withr::local_tempdir(), winslash = "/")
  config <- sev_config(projectDir = file.path(top, "one"))
  other  <- sev_config(projectDir = ".", projectCode = "XYZ")
  dir.create(file.path(top, "one"))
  dir.create(file.path(top, "two"))
  sev_config_write(other, file.path(top, "two", "severus.yml"))
  kept <- NULL

  shiny::testServer(sev_app_server(config, function(x) kept <<- x), {
    setup_inputs(session, config)
    session$setInputs(browseProject = 1)
    expect_equal(now$browse$dir, file.path(top, "one"))
    session$setInputs(browseGo = top)
    expect_match(output$browser$html, "data-path=\"[^\"]*/two\"")

    # A new folder
    session$setInputs(browseNew = "a/b", browseMake = 1)
    expect_equal(now$browse$dir, top)
    session$setInputs(browseNew = "new one", browseMake = 2)
    expect_equal(now$browse$dir, file.path(top, "new one"))
    session$setInputs(browsePath = file.path(top, "new one"), browseUse = 1)
    expect_null(kept)

    # Another project is not replaced when saving, but opened from the window
    session$setInputs(projectDir = file.path(top, "two"), saveConfig = 1)
    expect_equal(sev_config_read(file.path(top, "two", "severus.yml"))$projectCode, "XYZ")
    session$setInputs(connect = 1)
    expect_equal(now$config$projectDir, file.path(top, "one"))
    session$setInputs(browsePath = file.path(top, "two"), browseUse = 2)
    expect_equal(kept$projectCode, "XYZ")
    expect_equal(kept$projectDir, file.path(top, "two"))
  })
})

test_that("a shapefile is chosen in the window without a zip", {
  config <- sev_config(projectDir = normalizePath(withr::local_tempdir(), winslash = "/"))
  dir    <- normalizePath(withr::local_tempdir(), winslash = "/")
  shp    <- file.path(dir, "my fires.shp")
  sf::st_write(shapes(code = c("x", "y", "z"), start_day = c("03/02/2019", "20/08/2019", "26/12/2019")), shp, quiet = TRUE)
  file.create(file.path(dir, c("my fires.txt", "other.dbf")))

  shiny::testServer(sev_app_server(config), {
    session$setInputs(fireSource = "file", browseFires = 1, browseGo = dir)
    expect_match(output$browser$html, "my fires.shp")
    session$setInputs(browseGo = shp)
    expect_equal(now$upload$path, "fires/my_fires.shp")
    expect_match(output$fireChosen$html, "my_fires.shp")
    expect_equal(now$upload[c("date", "format")], list(date = "start_day", format = "dd/MM/yyyy"))
    expect_setequal(tools::file_ext(list.files(file.path(config$projectDir, "fires"))), c("shp", "shx", "dbf", "prj"))

    # A file that is already in the project is not copied or changed
    own    <- file.path(config$projectDir, "fires", "my_fires.shp")
    before <- tools::md5sum(own)
    session$setInputs(browseGo = own)
    expect_equal(now$upload$path, "fires/my_fires.shp")
    expect_equal(tools::md5sum(own), before)

    # Without one of its files
    unlink(file.path(dir, "my fires.dbf"))
    session$setInputs(browseGo = shp)
    expect_null(now$upload)
    session$setInputs(browseGo = file.path(dir, "my fires.txt"))
    expect_null(now$upload)
  })
})

test_that("an unknown login does not start a new one", {
  connected <- 0
  local_mocked_bindings(
    sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE,
                                        logins = data.frame(name = "work", email = "a@example.com")),
    sev_connect = function(...){ connected <<- connected + 1; TRUE }, .package = "severus")
  config <- job_config()
  shiny::testServer(sev_app_server(config), {
    setup_inputs(session, config)
    session$setInputs(geeUser = "wrok", connect = 1)
    expect_equal(connected, 0)
    session$setInputs(geeUser = "work", connect = 2)
    expect_equal(connected, 1)
  })
  expect_equal(names(sev_app_logins("work", data.frame(name = "work", email = "a@example.com"))), c("Last one used", "work (a@example.com)"))
  expect_equal(names(sev_app_logins("old", data.frame(name = "work", email = ""))), c("Last one used", "work", "old (not saved)"))
})

test_that("every field of the app has its help", {
  html  <- as.character(sev_app_ui(sev_config(projectDir = tempdir())))
  tag   <- unlist(regmatches(html, gregexpr("<(input|select|textarea|div)[^>]*(shiny-input-(text|number|checkboxgroup|radiogroup|checkbox|select|date)|js-range-slider)[^>]*>|<select[^>]*>|<input[^>]*type=\"(file|checkbox)\"[^>]*>", html)))
  field <- unique(sub('.* id="([^"]+)".*', "\\1", tag[grepl(' id="', tag)]))
  # The four limits have one text for all
  expect_gt(length(field), 30)
  expect_setequal(setdiff(field, names(SEV_APP_HELP)), c("xmin", "ymin", "xmax", "ymax"))
  expect_false(anyDuplicated(names(SEV_APP_HELP)) > 0)
  expect_true(all(nchar(SEV_APP_HELP) > 25 & nchar(SEV_APP_HELP) < 280))
  # and the text is in the page
  for(id in c("projectDir", "region", "satCode", "postFireRef", "cancelJob")) expect_match(html, substr(SEV_APP_HELP[[id]], 1, 40), fixed = TRUE)
})

test_that("the next step follows the project", {
  config <- sev_config(projectDir = tempdir())
  page   <- function(...) sev_app_next(...)$page
  jobs   <- function(...) data.frame(status = c(...))
  expect_equal(page(config), "Setup")
  config$geeProject <- "p"
  expect_equal(page(config), "Fires")
  config <- sev_config(projectDir = tempdir(), geeProject = "p", datasets = sev_dataset("a", code = "A"))
  expect_equal(page(config), "Plan")
  expect_match(sev_app_next(config, jobs("ready", "done"))$text, "^1 job to do")
  expect_match(sev_app_next(config, jobs("ready", "running"), running = TRUE)$text, "^2 jobs in progress")
  expect_match(sev_app_next(config, jobs("failed", "done"), 3)$text, "failed")
  expect_equal(page(config, jobs("done"), 3), "Products")
  expect_match(sev_app_next(config, jobs("waiting"))$text, "waiting")
})

test_that("the region comes from the map, the fires or the numbers", {
  expect_equal(sev_app_box(147.12345, -38, 150, -35), c(xmin = 147.123, ymin = -38, xmax = 150, ymax = -35))
  # Across the 180 degree meridian, in another copy of the world, and all of it
  expect_equal(unname(sev_app_box(170, -20, 190, -10)), c(170, -20, -170, -10))
  expect_equal(unname(sev_app_box(-213, -38, -210, -35)), c(147, -38, 150, -35))
  expect_equal(unname(sev_app_box(-400, -95, 200, 95)), c(-180, -90, 180, 90))
  expect_equal(unname(sev_app_box(170, 0, 180, 5)), c(170, 0, 180, 5))

  expect_match(sev_app_crs_note("auto", c(xmin = 147, ymin = -38, xmax = 150, ymax = -35))$text, "EPSG:32755")
  expect_true(is.na(sev_app_crs_note("auto")$ok))
  expect_true(sev_app_crs_note("auto", files = TRUE)$ok)
  expect_equal(sev_app_crs_note("4326")$ok, FALSE)
  expect_equal(sev_app_crs_note("abc")$ok, FALSE)
  expect_true(all(vapply(setdiff(SEV_APP_CRS, "auto"), function(x) sev_app_crs_note(x)$ok, logical(1))))

  config <- job_config()
  sent   <- list()
  local_mocked_bindings(updateNumericInput = function(session, inputId, label, value, ...) sent[[inputId]] <<- value, .package = "shiny")
  shiny::testServer(sev_app_server(config), {
    setup_inputs(session, config)
    session$setInputs(regionDrawn = c(147, -38, 150, -35))
    expect_equal(unlist(sent), c(xmin = 147, ymin = -38, xmax = 150, ymax = -35))
    session$setInputs(regionMap_bounds = list(north = 10, east = 190, south = -5, west = 170), regionView = 1)
    expect_equal(unlist(sent), c(xmin = 170, ymin = -5, xmax = -170, ymax = 10))
    session$setInputs(regionClear = 1)
    expect_true(all(is.na(unlist(sent))))

    session$setInputs(xmin = 147, ymin = -38, xmax = 150, ymax = -35)
    session$elapse(400)
    expect_equal(box()[["xmin"]], 147)
    expect_match(output$regionNote$html, "km wide")
    expect_match(output$unsaved$html, "not saved")
    session$setInputs(xmax = NA)
    session$elapse(400)
    expect_match(output$regionNote$html, "four limits")
  })
})

test_that("a file without dates gets one for each fire, from the calendar", {
  config <- sev_config(projectDir = normalizePath(withr::local_tempdir(), winslash = "/"), geeProject = "p")
  path   <- file.path(withr::local_tempdir(), "drawn.geojson")
  sf::st_write(shapes(Name = c("a", "b", "c")), path, quiet = TRUE)

  shiny::testServer(sev_app_server(config), {
    session$setInputs(fireSource = "file", browseFires = 1, browseGo = path)
    expect_equal(now$upload$date, "")
    expect_equal(now$upload$id, "Name")
    session$setInputs(dateField = "", idField = "Name", areaField = "", fireName = "Drawn", fireCode = "D")
    expect_equal(nrow(now$fires), 3)
    expect_match(output$dateNote$html, "fireDate3")
    # All fires need theirs
    session$setInputs(fireDate1 = as.Date("2020-02-10"), fireDate2 = as.Date("2021-03-11"), useFires = 1)
    expect_length(now$config$datasets, 0)
    session$setInputs(fireDate3 = as.Date("2021-08-12"), useFires = 2)
    expect_equal(now$fires$fire_date, as.Date(c("2020-02-10", "2021-03-11", "2021-08-12")))
    expect_equal(now$fires$fire_id, c("a", "b", "c"))
    expect_true(all(now$fires$area_ha > 0))
  })

  # The page still has the fields of another file when a new one is chosen
  shiny::testServer(sev_app_server(config), {
    session$setInputs(fireSource = "file", dateField = "started", idField = "code", browseFires = 1, browseGo = path)
    session$setInputs(dateField = "")
    expect_equal(now$fires$fire_id, c("a", "b", "c"))
  })
  # The settings were saved, and the dataset is ready for the next time
  saved <- sev_config_read(file.path(config$projectDir, "severus.yml"))
  expect_equal(saved$datasets$Drawn$file, "fires/drawn_dated.gpkg")
  expect_equal(sev_app_years(saved$datasets$Drawn, saved), data.frame(year = c(2020L, 2021L), n = c(1, 2)))
  expect_equal(names(sev_app_year_choices(sev_app_years(saved$datasets$Drawn, saved))), c("2021 (2 fires)", "2020 (1 fire)"))
})

test_that("shapes without any field, and KML files, can be used", {
  config <- sev_config(projectDir = normalizePath(withr::local_tempdir(), winslash = "/"))
  dir    <- withr::local_tempdir()
  plain  <- file.path(dir, "plain.geojson")
  sf::st_write(shapes(x = 1:3)["geometry"], plain, quiet = TRUE)
  up <- sev_app_upload(plain, "plain.geojson", config)
  expect_equal(up$date, "")
  expect_equal(sev_app_undated(up, config)$fire_id, c("1", "2", "3"))

  skip_if(!any(c("KML", "LIBKML") %in% sf::st_drivers()$name[sf::st_drivers()$write]), "no KML in this GDAL")
  kml <- file.path(dir, "earth.kml")
  sf::st_write(shapes(Name = c("a", "b", "c")), kml, quiet = TRUE)
  up <- sev_app_upload(kml, "earth.kml", config)
  expect_equal(up$date, "")
  expect_equal(sev_app_undated(up, config)$fire_id, c("a", "b", "c"))
})

test_that("fields are recognised, with other date formats", {
  f <- sev_app_fields(list(OBJECTID = 1:3, GlobalCode = 20190101:20190103, DHInicio = c("2019-08-01 10:00:00", NA, "2019-08-03 11:00:00"),
                           Fire_ID = 11:13, area_ha = c("10.5", "20", "3")))
  expect_equal(f[c("id", "area")], list(id = "Fire_ID", area = "area_ha"))
  f <- sev_app_fields(list(code = 20190101:20190103, start_date = c("2019-08-01", NA, "2019-08-03"), acres = 1:3))
  expect_equal(f[c("date", "format", "area")], list(date = "start_day", format = "", area = "") |> replace("date", "start_date"))
  f <- sev_app_fields(list(IDate = c(1.2e12, 1.3e12), Id = 1:2))
  expect_equal(f[c("date", "format", "id")], list(date = "IDate", format = "time", id = "Id"))
  expect_equal(sev_app_fields(list(when = c("20190803", "20190804")))$format, "yyyyMMdd")
  expect_equal(sev_app_fields(list(name = "a", all_missing = NA))$date, "")
  expect_equal(sev_app_fields(list())$date, "")

  expect_match(sev_app_date_note(c("03/04/2019", "05/06/2019"), "dd/MM/yyyy")$text, "03 April 2019")
  expect_match(sev_app_date_note("03/04/2019")$text, "day or the month")
  expect_match(sev_app_date_note(1.2e12, "time")$text, "January 2008")
  expect_true(is.na(sev_app_date_note(NULL)$ok))
})

test_that("assets are listed, and their fields and years are found", {
  config <- job_config()
  config$datasets <- list()
  asked  <- character()
  local_mocked_bindings(
    sev_is_connected = function() FALSE, sev_ensure_connected = function(...) asked <<- c(asked, "connect"),
    sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE,
                                        logins = data.frame(name = "work", email = "")),
    sev_ee_assets = function(config, ...) c("projects/p/assets/annual_fires", "projects/p/assets/roads"),
    sev_ee_asset_sample = function(asset, ...) list(IDate = c(1.2e12, 1.3e12), Id = 1:2, ha = c(5, 20)),
    sev_ee_asset_years = function(dataset, config, ...){ asked <<- c(asked, "years"); data.frame(year = 2019:2020, n = c(3, 7)) })

  shiny::testServer(sev_app_server(config), {
    session$setInputs(fireSource = "asset", getAssets = 1)
    expect_length(now$assets, 2)
    session$setInputs(fireAsset = "projects/p/assets/annual_fires")
    expect_equal(now$asset[c("date", "format", "id", "area")], list(date = "IDate", format = "time", id = "Id", area = "ha"))
    session$setInputs(dateField = "IDate", dateFormat = "time", idField = "Id", areaField = "ha", fireName = "Annual", fireCode = "AN")
    expect_match(output$dateNote$html, "January 2008")
    session$setInputs(useFires = 1)
    d <- now$config$datasets$Annual
    expect_equal(d[c("asset", "dateField", "dateFormat", "idField", "areaField")],
                 list(asset = "projects/p/assets/annual_fires", dateField = "IDate", dateFormat = "time", idField = "Id", areaField = "ha"))
    expect_equal(years("Annual")$n, c(3, 7))
    years("Annual")
    expect_equal(sum(asked == "years"), 1)

    # With a login that does not exist there is no connection, which would wait in the console
    now$online         <- FALSE
    now$config$geeUser <- "wrong"
    before <- sum(asked == "connect")
    session$setInputs(getAssets = 2)
    expect_equal(sum(asked == "connect"), before)
  })
  # Public datasets need no question
  expect_equal(range(sev_app_years(sev_dataset_public("GlobFire"), config)$year), c(2001, 2020))
  expect_null(sev_app_years(sev_dataset("x", code = "X", asset = "a/b"), config))
})

test_that("months become fire years", {
  months <- list("2020-02" = 3, "2020-08" = 2, "2021/03" = 4, "null" = 9)
  expect_equal(sev_count_years(months), data.frame(year = 2020:2021, n = c(5, 4)))
  expect_equal(sev_count_years(months, 7), data.frame(year = 2019:2020, n = c(3, 6)))
  expect_null(sev_count_years(list("null" = 1)))
})

test_that("settings of the folder that are different are not replaced without asking", {
  config <- job_config()
  expect_true(sev_app_own(config))
  file <- file.path(config$projectDir, "severus.yml")
  sev_config_write(config, file)
  expect_true(sev_app_own(config))
  other <- sev_with(config, projectCode = "OTHER")
  expect_false(sev_app_own(other))

  path <- file.path(withr::local_tempdir(), "a.geojson")
  sf::st_write(shapes(day = c("2019-02-03", "2019-08-20", "2019-12-26")), path, quiet = TRUE)
  before <- readLines(file)
  shiny::testServer(sev_app_server(other), {
    session$setInputs(fireSource = "file", browseFires = 1, browseGo = path)
    session$setInputs(dateField = "day", dateFormat = "auto", idField = "", areaField = "", fireName = "New", fireCode = "N", useFires = 1)
    expect_true("New" %in% names(now$config$datasets))
  })
  expect_equal(readLines(file), before)
})

test_that("the time windows of an example fire are those of the calculation", {
  config <- sev_config()
  w <- sev_app_windows(as.Date("2024-08-15"), "S2MSI", c("12", "3"), 3, config)
  expect_equal(w$name, c("Months 1 to 3", "Months 10 to 12"))
  real <- sev_with(config, datasets = list(x = sev_dataset("x", code = "X")), crs = 32755)
  task <- sev_task_get(sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "x",
                                         referenceYear = 2024, postFireRef = 12, config = real), taskID = 1)
  d <- sev_window_dates(task, "2024-08-15")
  expect_equal(c(w$preStart[2], w$preEnd[2]), d$pre)
  expect_equal(c(w$postStart[2], w$postEnd[2]), d$post)
  html <- as.character(sev_app_window_plot(w, as.Date("2024-08-15"), today = as.Date("2025-01-01")))
  expect_equal(lengths(gregexpr("not ended yet", html)), 1)

  expect_equal(sev_app_periods(as.Date("2020-01-10"), 24, 3), "8 rasters: 8 periods of 3 months, from 2020-01-10 to 2021-12-30.")
  expect_match(sev_app_periods(as.Date("2020-01-10"), 24, 3, today = as.Date("2020-05-01")), "^1 raster: .* 7 periods have not ended yet")
})

test_that("the plan says what is missing, and forgets a cost of another plan", {
  config <- job_config()
  fake_google()
  local_mocked_bindings(sev_is_connected = function() TRUE, sev_ee_asset_years = function(...) NULL)
  shiny::testServer(sev_app_server(config), {
    session$setInputs(dataset = names(config$datasets)[1], satCode = "L8OLI", baseIndex = "NBR", indicators = "RBR", years = NULL,
                      postFireRef = "3", minFireSize = 1, window = 3, provisional = FALSE)
    session$elapse(500)
    expect_match(output$planSummary$html, "at least one fire year")
    session$setInputs(years = "2020")
    session$elapse(500)
    expect_false(grepl("EECU", output$planSummary$html))
    session$setInputs(countPlan = 1)
    expect_match(output$planSummary$html, "EECU-hours")
    session$setInputs(years = "2019")
    session$elapse(500)
    expect_false(grepl("EECU", output$planSummary$html))
    # A satellite without images in that year
    session$setInputs(satCode = "L9OLI")
    session$elapse(500)
    expect_match(output$planSummary$html, "1 cannot be calculated")
    # Only the others are added
    session$setInputs(satCode = c("L8OLI", "L9OLI"), addJobs = 1)
    expect_equal(sev_job_list(config = config)$satCode, "L8OLI")
  })
})

test_that("a fire is chosen on the map to be followed", {
  config <- sev_config(projectDir = withr::local_tempdir())
  shiny::testServer(sev_app_server(config), {
    now$fires <- sev_fires_read(shapes(id = c("a", "b", "c"), day = c("2019-02-03", "2019-08-20", NA)), dateField = "day", idField = "id")
    session$flushReact()
    expect_match(output$firePicked$html, "Click a fire")
    session$setInputs(fireMap_shape_click = list(id = "b"))
    expect_match(output$firePicked$html, "Follow this fire")
    session$setInputs(fireMap_shape_click = list(id = "c"))
    expect_match(output$firePicked$html, "no date")
    expect_false(grepl("Follow this fire", output$firePicked$html))
    session$setInputs(monFires = "b", monMonths = 12, monStep = 3, monIndicators = c("RBR", "RDT"))
    expect_match(output$monSummary$html, "8 rasters: 4 periods")
  })
})

test_that("products say how to read their values", {
  name <- function(layer, index) sprintf("SEV_%s_%s_S2MSI_MF2024_R003P006_32755_20261223_v03.tif", layer, index)
  expect_match(sev_app_meaning(name("RBR", "NBR")), "Higher values are more severe")
  expect_match(sev_app_meaning(name("RBR", "BAI")), "lower values are more severe")
  expect_match(sev_app_meaning(name("DATE", "NBR")), "Ignition date")
  expect_match(sev_app_meaning(name("NPOST", "NBR")), "clear images after")
  expect_null(sev_app_meaning("other.tif"))
  expect_null(sev_app_meaning(name("XYZ", "NBR")))
})

test_that("the folder of a product is opened with the program of each system", {
  opened <- NULL
  local_mocked_bindings(browseURL = function(url, browser, ...) opened <<- list(url, browser), .package = "utils")
  dir <- withr::local_tempdir()
  sev_open_folder(dir)
  expect_equal(opened[[1]], dir)
  expect_equal(is.null(opened[[2]]), .Platform$OS.type == "windows")
  expect_error(sev_open_folder(file.path(dir, "none")), "does not exist")
})
