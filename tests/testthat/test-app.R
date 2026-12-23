skip_if_not_installed("shiny")
skip_if_not_installed("bslib")
skip_if_not_installed("DT")
skip_if_not_installed("leaflet")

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
                      postFireRef = c("3", "6"), minFireSize = 1, window = 3, provisional = FALSE, previewPlan = 1)
    expect_equal(nrow(now$plan), 4)
    expect_true(all(now$plan$ok))
    expect_match(output$planTable$html, "4 jobs, 4 ready")
    expect_equal(sev_app_plan_rows(now$plan)$Window, rep(c("Months 1 to 3", "Months 4 to 6"), 2))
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
    session$setInputs(cancelJob = 2)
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
