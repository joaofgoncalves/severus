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
    expect_match(output$productMeta$html, "Satellite images.*Landsat|Satellite images.*Sentinel")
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

test_that("all finished jobs are removed after a question, and their products stay in the app", {
  config <- app_project()
  file <- sev_app_products(config)
  expect_equal(nrow(file), 2)
  # Another two jobs: one failed, and one to do
  sev_db(config, function(con) for(s in c("failed", "ready")) DBI::dbExecute(con, sprintf(
    "INSERT INTO jobs (jobUID, status, satCode, baseIndex, indicators, burntAreaDataset, referenceYear, preFireRef, postFireRef) SELECT '%s', '%s', satCode, baseIndex, indicators, burntAreaDataset, 2017, preFireRef, postFireRef FROM jobs WHERE jobID = 1", s, s)))

  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Jobs", maxShare = 90, jobs_rows_selected = NULL)
    session$elapse(3000)
    expect_equal(finished(), 1)
    expect_match(output$jobsSelected, "Select jobs in the table")
    session$setInputs(jobs_rows_selected = c(1, 3))
    expect_equal(output$jobsSelected, "2 jobs selected.")

    # Nothing is removed before the answer, and a job that ends meanwhile is not included
    session$setInputs(removeFinished = 1)
    expect_equal(nrow(sev_job_list(config = config)), 3)
    sev_db(config, function(con) DBI::dbExecute(con, "UPDATE jobs SET status = 'done' WHERE status = 'ready'"))
    session$elapse(3000)
    session$setInputs(removeYes = 1)
    expect_equal(sev_job_list(config = config)$status, c("failed", "done"))

    # The files are kept, and still shown
    session$elapse(3000)
    expect_true(all(file.exists(file$path)))
    expect_setequal(basename(products()$path), basename(file$path))
    expect_true(all(is.na(products()$jobID)))
    session$setInputs(product = products()$path[1], productFire = "")
    expect_null(productFires())
    expect_match(output$productMap, "addRasterImage")
  })
})

test_that("questions about many jobs are short, and say what is lost", {
  expect_equal(sev_app_ids(4), "Job 4")
  expect_equal(sev_app_ids(1:300), "Jobs 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 and 290 more")
  html <- as.character(sev_app_remove_window(1:12, 12, all = TRUE))
  for(x in c("Remove all finished jobs \\(12\\)", "product files are kept", "cannot be undone", "uses quota", "Remove 12 jobs")) expect_match(html, x)
  html <- as.character(sev_app_remove_window(3, 0))
  expect_match(html, "Remove 1 job from the list")
  expect_match(as.character(sev_app_remove_window(1:12, 12, all = TRUE)), "and 2 more. Jobs that wait", fixed = TRUE)
  expect_no_match(html, "product files")
})

test_that("long tables have pages, also when they start short", {
  t <- sev_app_table(data.frame(a = 1:3), "none")$x$options
  expect_equal(unlist(t$lengthMenu[[1]]), c(10, 20, 50, 100, -1))
  expect_equal(t$pageLength, 20)
  expect_match(t$dom, "lf")
  expect_match(as.character(t$drawCallback), "recordsTotal <= 10")
})

test_that("the maps of fires work with few, many and no fires", {
  few <- sev_fires_read(shapes(fire_date = c("2019-02-03", NA, "2019-12-26")))
  # The background stays below the raster, and the one that was chosen is kept
  calls <- function(m) stats::setNames(m$x$calls, vapply(m$x$calls, function(x) x$method, ""))
  m     <- sev_app_fire_map(few)
  tiles <- Filter(function(x) x$method == "addProviderTiles", m$x$calls)
  expect_equal(vapply(tiles, function(x) x$args[[4]]$zIndex, 0), c(0, 0))
  expect_false(calls(m)$addLayersControl$args[[3]]$autoZIndex)
  expect_equal(calls(m)$hideGroup$args[[1]], "Images")
  expect_equal(calls(sev_app_fire_map(few, "Images"))$hideGroup$args[[1]], "Map")
  expect_equal(sev_app_background(NULL), "Map")
  expect_equal(sev_app_background("Images"), "Images")
  expect_equal(sev_app_background(c("Map", "Images")), "Map")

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

test_that("a project with two datasets of the same code is corrected and opened", {
  local_mocked_bindings(sev_python_status = function() list(python = FALSE, python_path = NA, ee = FALSE, ee_version = NA, login = FALSE, logins = NULL),
                        .package = "severus")
  top  <- normalizePath(withr::local_tempdir(), winslash = "/")
  bad  <- file.path(top, "bad")
  file <- file.path(bad, "severus.yml")
  dir.create(bad)
  text <- c("projectCode: XYZ", "projectDir: '.'", "datasets:", "- {name: fires, code: EF, asset: users/a/fires}", "- {name: fires_all, code: EF, asset: users/a/fires}")
  writeLines(text, file)
  kept <- NULL

  shiny::testServer(sev_app_server(sev_config(projectDir = file.path(top, "one")), function(x) kept <<- x), {
    session$setInputs(browseProject = 1, browsePath = bad, browseUse = 1)
    expect_null(kept)                             # asks first
    expect_equal(readLines(file), text)
    session$setInputs(repair1 = "fires_all", repairProject = 1)
    expect_equal(names(kept$datasets), "fires_all")
    expect_equal(kept$projectCode, "XYZ")
    expect_equal(kept$projectDir, bad)
  })
  expect_equal(names(sev_config_read(file)$datasets), "fires_all")
  expect_equal(readLines(file.path(bad, "severus-old.yml")), text)

  # The window: the last one is proposed for the same data, and all of them for others
  data <- list(sev_dataset("fires", code = "EF", asset = "a"), sev_dataset("fires_all", code = "EF", asset = "a"))
  html <- as.character(sev_app_repair_window(data))
  expect_match(html, "value=\"fires_all\" checked")
  expect_match(html, "fires (FIRE), fires_all (EF)", fixed = TRUE)
  data[[2]]$asset <- "b"
  expect_match(as.character(sev_app_repair_window(data)), "value=\"\" checked")
  expect_equal(vapply(sev_app_repair(data, c(EF = "")), function(x) x$code, ""), c("FIRE", "EF"))

  # From R: the folder is enough, and one that needs a correction is opened by the app
  start <- sev_app_start(bad)
  expect_equal(start$config$projectDir, bad)
  expect_null(start$open)
  writeLines(text, file)
  expect_equal(sev_app_start(file)$open, bad)
  expect_equal(sev_app_start(file)$config$projectDir, bad)
  expect_error(sev_app_start(file.path(top, "nothing")), "no project")
})

test_that("a dataset cannot take the code of another one", {
  config <- app_project()
  code   <- config$datasets[[1]]$code
  config$projectDir <- normalizePath(withr::local_tempdir(), winslash = "/")
  told   <- NULL
  local_mocked_bindings(showNotification = function(ui, ...) told <<- c(told, ui), .package = "shiny")
  shiny::testServer(sev_app_server(config), {
    now$asset <- list(path = "users/a/b", sample = data.frame(date = "2020-08-01"), fields = "date", date = "date")
    session$setInputs(fireSource = "asset", fireAsset = "", fireName = "Other", fireCode = code, dateField = "date", dateFormat = "auto", idField = "", areaField = "")
    now$asset <- list(path = "users/a/b", sample = data.frame(date = "2020-08-01"), fields = "date", date = "date")
    local_mocked_bindings(sev_ee_asset_sample = function(...) data.frame(date = "2020-08-01"), sev_is_connected = function() TRUE, sev_ensure_connected = function(...) NULL, .package = "severus")
    session$setInputs(fireAsset = "users/a/b", fireCode = code, useFires = 1)
    expect_match(paste(told, collapse = " "), "already used by the dataset")
    expect_length(now$config$datasets, length(config$datasets))
  })
  expect_equal(sev_app_code("effis"), "EFFI")
  expect_equal(sev_app_code("effis", "EFFI"), "EFFA")
  expect_equal(sev_app_code("effis", c("EFFI", paste0("EFF", LETTERS))), "EFFAA")
})

test_that("the version is chosen in Setup, checked, and shown in Plan", {
  config <- app_project()
  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Setup", projectCode = "SEV", productVersion = "v03", productVersionFull = "v3.0.0")
    session$elapse(3000)
    expect_match(output$versionNote$html, "with this version|jobs of this project")
    session$setInputs(productVersion = "7", productVersionFull = "")
    expect_match(output$versionNote$html, "should be v04, not v07")
    session$setInputs(productVersion = "v4")
    expect_match(output$versionNote$html, "A new version.*_v04.tif.*Save to use it")
    session$setInputs(productVersionFull = "v3.0.0")
    expect_match(output$versionNote$html, "does not start with")
    session$setInputs(productVersion = "final")
    expect_match(output$versionNote$html, "The version must be.*two digits.*in the full version number")
    expect_no_match(output$versionNote$html, "productVersion")

    session$setInputs(dataset = names(config$datasets)[1], satCode = "L8OLI", baseIndex = "NBR", indicators = "RBR", years = "2019", postFireRef = "3", minFireSize = 1, window = 3, provisional = FALSE)
    session$elapse(500)
    expect_match(output$planSummary$html, "_v03.tif")
  })
  expect_equal(sev_app_versions(config)[["v04 (next)"]], "v04")
})

test_that("the file metadata is shown in groups", {
  # Every field has a group and a text
  fields <- unlist(lapply(SEV_APP_METADATA, names), use.names = FALSE)
  expect_setequal(fields, sev_meta_template(sev_config())$Parameter)
  expect_false(any(duplicated(fields)))

  file <- file.path(withr::local_tempdir(), "product.tif")
  html <- function() as.character(sev_app_metadata(file))
  expect_match(html(), "no metadata of its own")
  expect_match(as.character(sev_app_metadata("")), "chosen product")

  meta <- sev_meta_fill(sev_meta_template(sev_config(projectName = "S\u00e3o <b>", projectWebsite = "https://example.org")),
                        list(BaseIndexFormula = "(NIR - SWIR2) / (NIR + SWIR2)", ProductStatus = "Provisional: not ended", BurntAreaDatasetURL = "N/A"))
  sev_meta_write(rbind(meta, data.frame(Parameter = "MyField", Value = "42")), file)
  expect_match(html(), "S\u00e3o &lt;b&gt;")
  expect_match(html(), 'href="https://example.org"', fixed = TRUE)
  expect_match(html(), 'class="warn">Provisional', fixed = TRUE)
  expect_match(html(), "<h3>Other</h3>.*MyField.*42")
  expect_no_match(html(), "No project or contact details|N/A|<h3>Burned areas")   # empty groups are left out

  writeLines("not a table", paste0(file, ".meta.csv"))
  expect_match(html(), "could not be read")
})

test_that("project and contact details are written in Setup, for new and old products", {
  config <- app_project()
  file   <- sev_app_products(config)$path
  for(f in file) sev_meta_write(sev_meta_template(sev_config()), f)
  value  <- function(x) vapply(file, function(f){ m <- sev_meta_read(f); m$Value[m$Parameter == x] }, "", USE.NAMES = FALSE)
  shiny::testServer(sev_app_server(config), {
    setup_inputs(session, config)
    session$setInputs(page = "Setup", projectName = "", projectWebsite = "", contactEntity = "", contactAddress = "", contactEmail = "")
    session$elapse(3000)
    expect_no_match(output$detailsNote$html, "updateMeta")
    session$setInputs(product = file[1])
    expect_match(output$productMeta$html, "No project or contact details.*Go to Setup")

    session$setInputs(projectName = " My study ", projectWebsite = "example.org", contactEmail = "nobody")
    expect_match(output$detailsNote$html, "full address of the website.*not look like an email.*Save to use them")
    session$setInputs(projectWebsite = "https://example.org", contactEmail = "me@example.org", saveConfig = 1)
    expect_equal(now$config$projectName, "My study")
    expect_null(now$config$contactEntity)
    expect_equal(sev_config_read(file.path(now$config$projectDir, "severus.yml"))$contactEmail, "me@example.org")

    # Old products only change after a question
    expect_match(output$detailsNote$html, "2 products in this project is different.*updateMeta")
    session$setInputs(updateMeta = 1)
    expect_equal(value("ProjectName"), c("", ""))
    session$setInputs(updateMetaYes = 1)
    expect_equal(value("ProjectName"), rep("My study", 2))
    expect_equal(value("ContactEntity"), c("", ""))
    expect_no_match(output$detailsNote$html, "updateMeta")
    expect_match(output$productMeta$html, "My study")

    # What is removed from the page can also be removed from them
    session$setInputs(contactEmail = "", saveConfig = 2)
    session$setInputs(updateMeta = 2, updateMetaYes = 2)
    expect_equal(value("ContactEmail"), c("", ""))
  })
  # Pages without these fields do not remove them
  expect_equal(sev_app_config(list(fireYearStart = 1, s2ClearScore = 0.6, storage = "drive"), sev_config(contactEntity = "Us"))$contactEntity, "Us")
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

test_that("the region is the box around the shapes of a file", {
  dir   <- normalizePath(withr::local_tempdir(), winslash = "/")
  parks <- sf::st_transform(sf::st_sf(name = c("a", "b"), geometry = sf::st_sfc(square(147, -37, 0.1), square(148.5, -36, 0.1), crs = 4326)), 32755)
  file  <- file.path(dir, "my parks.gpkg")
  sf::st_write(parks, file, quiet = TRUE)

  # Another projection, a little larger than the shapes
  x <- sev_app_file_region(file)
  expect_equal(x[c("name", "n")], list(name = "my parks.gpkg", n = 2L))
  b <- sev_lonlat_box(parks)
  expect_true(all(x$box[1:2] <= b[1:2] & x$box[3:4] >= b[3:4]))
  expect_equal(x$box, b, tolerance = 0.03)

  # Lines are enough, also across the 180 degree meridian
  line <- file.path(dir, "line.geojson")
  sf::st_write(sf::st_sf(id = 1:2, geometry = sf::st_sfc(sf::st_linestring(rbind(c(178, -18), c(179.5, -17))), sf::st_linestring(rbind(c(-179.5, -17), c(-178, -16))), crs = 4326)), line, quiet = TRUE)
  expect_equal(unname(sev_app_file_region(line)$box), c(178, -18, -178, -16))

  # A shapefile needs its projection, but not its table
  shp <- file.path(dir, "parks.shp")
  sf::st_write(parks, shp, quiet = TRUE)
  zip <- file.path(dir, "parks.zip")
  withr::with_dir(dir, utils::zip(zip, list.files(pattern = "^parks[.]"), flags = "-q"))
  if(file.exists(zip)) expect_equal(sev_app_file_region(zip)[c("n", "box")], x[c("n", "box")])
  unlink(file.path(dir, "parks.dbf"))
  expect_equal(sev_app_file_region(shp)$box, x$box)
  unlink(file.path(dir, "parks.prj"))
  expect_error(sev_app_file_region(shp), "Missing: .prj")

  point <- file.path(dir, "point.geojson")
  sf::st_write(sf::st_sf(id = 1, geometry = sf::st_sfc(sf::st_point(c(10, 20)), crs = 4326)), point, quiet = TRUE)
  expect_error(sev_app_file_region(point), "no area")

  config <- job_config()
  sent   <- list()
  local_mocked_bindings(updateNumericInput = function(session, inputId, label, value, ...) sent[[inputId]] <<- value, .package = "shiny")
  shiny::testServer(sev_app_server(config), {
    setup_inputs(session, config)
    session$setInputs(regionBrowse = 1, browseGo = dir)
    expect_match(output$browser$html, "my parks.gpkg")
    session$setInputs(browseGo = file)
    expect_equal(unlist(sent), x$box)
    # It is not a file of fires, and stays where it is
    expect_null(now$upload)
    expect_false(dir.exists(file.path(config$projectDir, "fires")))

    # The name is there while the region is the one of the file
    expect_null(output$regionFrom$html)
    session$setInputs(xmin = sent$xmin, ymin = sent$ymin, xmax = sent$xmax, ymax = sent$ymax)
    session$elapse(400)
    expect_match(output$regionFrom$html, "my parks.gpkg.*box around its 2 shapes")
    session$setInputs(xmin = 140)
    session$elapse(400)
    expect_null(output$regionFrom$html)

    # A problem does not change the region
    session$setInputs(regionBrowse = 2, browseGo = point)
    expect_equal(unlist(sent), x$box)
    # Sent by the browser, with another name on this computer
    session$setInputs(regionFile = data.frame(name = "sent.geojson", datapath = line))
    expect_equal(sent$xmax, -178)
    expect_equal(now$area$name, "sent.geojson")

    # The other window still chooses fires
    session$setInputs(browseFires = 1)
    expect_false(now$browse$region)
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

test_that("the names in a KML file are used, and not the numbers that GDAL can add", {
  expect_equal(sev_app_kml_id(c("a", "b", "c"), "id"), "Name")
  expect_equal(sev_app_kml_id(c("a", "a", "c"), "id"), "id")
  expect_equal(sev_app_kml_id(c("a", NA, ""), "id"), "id")
  expect_equal(sev_app_kml_id(NULL, ""), "")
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

  # The start of the fire and not its end, by the name or because it comes first
  f <- sev_app_fields(list(FDate = c(1.21e12, 1.31e12), IDate = c(1.2e12, 1.3e12), Id = 1:2))
  expect_equal(f[c("date", "dates")], list(date = "IDate", dates = c("FDate", "IDate")))
  expect_equal(sev_app_fields(list(date_end = "2019-08-04", fire_date = "2019-08-01"))$date, "fire_date")
  expect_equal(sev_app_fields(list(updated = "2019-01-01", date_modified = "2019-01-01", start_date = "2019-08-01"))$date, "start_date")
  expect_equal(sev_app_fields(list(data_fim = "04/08/2019", data_inicio = "31/07/2019"))$date, "data_inicio")
  expect_equal(sev_app_fields(list(calendar_date = "2019-08-01", end_date = "2019-08-04"))$date, "calendar_date")
  expect_match(sev_app_other_dates("IDate", f$dates), "^FDate also has dates")
  expect_null(sev_app_other_dates("IDate", "IDate"))
  expect_equal(sev_app_fields(list())$date, "")

  expect_match(sev_app_date_note(c("03/04/2019", "05/06/2019"), "dd/MM/yyyy")$text, "3 April 2019")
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
  said <- character()
  local_mocked_bindings(showNotification = function(ui, ...) said <<- c(said, paste(as.character(ui), collapse = "")), .package = "shiny")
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
    expect_match(said[length(said)], "EECU-hours.*For 1 job")
    session$setInputs(years = "2019")
    session$elapse(500)
    expect_false(grepl("EECU", output$planSummary$html))
    # A satellite without images in that year
    session$setInputs(satCode = "L9OLI")
    session$elapse(500)
    expect_match(output$planSummary$html, "1 cannot be calculated")
    session$setInputs(countPlan = 2)
    expect_match(said[length(said)], "None of these jobs can be calculated yet")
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
    expect_match(output$firePicked$html, "location-dot.*Selected fire.*Fire b.*Started on 2019-08-20.* ha.*Follow this fire")
    expect_equal(picked()$fire_id, "b")
    session$setInputs(fireMap_shape_click = list(id = "c"))
    expect_match(output$firePicked$html, "no date")
    expect_false(grepl("Follow this fire", output$firePicked$html))
    expect_null(output$monChosen$html)
    session$setInputs(monFires = c("a", "b"))
    expect_match(output$monChosen$html, "Fires to follow.*2 fires.*a, b")
    session$setInputs(monFires = "b", monMonths = 12, monStep = 3, monIndicators = c("RBR", "RDT"))
    expect_match(output$monChosen$html, "Fire to follow.*Fire b.*2019-08-20")
    expect_match(output$monSummary$html, "8 rasters: 4 periods")

    # The expected cost has the ring, when there is one
    session$setInputs(monSat = "L8OLI", monIndex = "NBR", monControl = FALSE)
    expect_match(output$monSummary$html, "Up to about [0-9.]+ EECU-hours[.]")
    session$setInputs(monControl = TRUE, monGap = 100, monWidth = 500, monExclude = TRUE, monWater = TRUE)
    expect_match(output$monSummary$html, "EECU-hours, with [0-9,]+ ha of unburned ring")
    session$setInputs(monWidth = -5)
    expect_match(output$monSummary$html, "distances in metres")
  })
})

test_that("other fires on the map take the selection away, and it needs a date", {
  config <- sev_config(projectDir = withr::local_tempdir())
  fires  <- sev_fires_read(shapes(id = c("a", "b", "c"), day = c("2019-02-03", "2019-08-20", "2019-12-26")), dateField = "day", idField = "id")
  marked <- list()
  local_mocked_bindings(sev_app_show_picked = function(map, fire = NULL) marked[[length(marked) + 1]] <<- fire$fire_id %||% "none")
  shiny::testServer(sev_app_server(config), {
    now$fires <- fires
    session$flushReact()
    session$setInputs(fireMap_shape_click = list(id = "a"))
    session$setInputs(fireMap_marker_click = list(id = "b"))
    expect_equal(utils::tail(marked, 2), list("a", "b"))
    now$fires <- fires[2:3, ]
    session$flushReact()
    expect_equal(utils::tail(marked, 1), list("none"))
    expect_match(output$firePicked$html, "Click a fire")

    # Without dates the map has the numbers of the calendars, and nothing to follow
    undated <- fires
    undated$fire_date <- as.Date(NA)
    now$fires <- undated
    session$setInputs(fireMap_shape_click = list(id = "a"))
    expect_null(output$firePicked$html)
    expect_null(picked())
  })
})

test_that("the selected fire is marked on the map, without catching clicks", {
  fires <- sev_fires_read(shapes(id = c("a<b>", "b", "c"), day = c("2019-02-03", "2019-08-20", "2019-12-26")), dateField = "day", idField = "id")
  calls <- function(m) vapply(m$x$calls, function(x) x$method, "")
  m     <- sev_app_show_picked(leaflet::leaflet(), fires[1, ])
  expect_equal(calls(m), c("clearGroup", "addPolygons", "addPolygons", "addMarkers"))
  expect_false(m$x$calls[[2]]$args[[4]]$interactive)
  pin <- m$x$calls[[4]]$args
  expect_false(pin[[6]]$interactive)
  expect_match(pin[[3]]$iconUrl$data, "^data:image/svg")
  expect_no_match(paste(unlist(pin[[11]]), collapse = ""), "<b>", fixed = TRUE)
  # The pin is inside the fire
  expect_true(sf::st_intersects(sf::st_sfc(sf::st_point(c(pin[[2]], pin[[1]])), crs = 4326), fires[1, ], sparse = FALSE)[1, 1])

  expect_equal(calls(sev_app_show_picked(leaflet::leaflet())), "clearGroup")
  none <- fires[1, ]
  sf::st_geometry(none) <- sf::st_sfc(sf::st_polygon(), crs = 4326)
  expect_equal(calls(sev_app_show_picked(leaflet::leaflet(), none)), "clearGroup")
})

test_that("what was selected always has the same form", {
  html <- as.character(sev_app_choice("file-circle-check", "a<b>.gpkg", c("One", "Two"), "Selected file"))
  expect_match(html, "class=\"choice\".*fa-file-circle-check.*Selected file.*choice-name\">a&lt;b&gt;.gpkg<.*One.*Two")
  expect_match(as.character(sev_app_no_choice("location-dot", "Click")), "choice none.*fa-location-dot.*Click")
  expect_equal(sev_app_some(1:12), "1, 2, 3, 4, 5, 6, 7, 8, 9, 10 and 2 more")
  expect_equal(sev_app_ids(3), "Job 3")
  expect_equal(sev_app_ids(1:2), "Jobs 1, 2")
})

test_that("products say how to read their values", {
  name <- function(layer, index) sprintf("SEV_%s_%s_S2MSI_MF2024_R003P006_32755_20261223_v03.tif", layer, index)
  expect_match(sev_app_meaning(name("RBR", "NBR")), "Higher values are more severe")
  expect_match(sev_app_meaning(name("DELTA", "TCTB")), "lower values are more severe")
  expect_match(sev_app_meaning(name("DELTA", "BAI")), "Higher values are more severe")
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


test_that("the page says how dates are read, and what cannot be read", {

  # A day after 12 is shown, with the first and last dates
  x <- sev_app_date_note(c("03/04/2019", "26/12/2019", "05/01/2019"), "dd/MM/yyyy")
  expect_true(x$ok)
  expect_equal(x$text, "26/12/2019 is read as 26 December 2019. The first 3 fires go from 5 January 2019 to 26 December 2019.")

  x <- sev_app_date_note(c("2019-12-26", "someday"))
  expect_false(x$ok)
  expect_match(x$text, "1 are not read, for example someday")

  # Files can have slashes, but Earth Engine needs the format
  expect_true(sev_app_date_note("2024/08/31")$ok)
  expect_match(sev_app_date_note("2024/08/31", asset = TRUE)$text, "Choose the format")
  expect_true(sev_app_date_note("2024/08/31", "yyyy/MM/dd", asset = TRUE)$ok)
  expect_equal(sev_app_fields(list(day = c("2024/08/31", "2024/09/01")))$format, "yyyy/MM/dd")
})

test_that("fires of 1 January can be left out, if there are many", {

  day <- c(rep("2000-01-01 00:00:00", 3), "2000-08-03 10:00:00", "2001-01-01 00:00:00")
  x   <- sev_app_date_note(day)
  expect_true(is.na(x$ok))
  expect_match(x$text, "4 are on 1 January")
  expect_equal(sev_app_no_january(day, NULL, asset = TRUE), "{year}-01-01 00:00:00")
  expect_equal(sev_app_no_january(day, NULL, asset = FALSE), "{year}-01-01")
  expect_equal(sev_app_no_january(c("01/01/2020", "02/03/2020"), "dd/MM/yyyy", asset = TRUE), "01/01/{year}")
  expect_null(sev_app_date_note(c("2000-01-01", "2000-03-01", "2000-04-01"))$january)

  input <- list(fireSource = "asset", fireAsset = "projects/p/assets/f", dateField = "day", dateFormat = "auto", fireName = "F", fireCode = "F")
  asset <- list(sample = list(day = day))
  expect_null(sev_app_dataset(input, NULL, asset)$excludeDates)
  input$noJanuary <- TRUE
  expect_equal(sev_app_dataset(input, NULL, asset)$excludeDates, "{year}-01-01 00:00:00")
  # The box of another field, with no such dates, is not used
  asset$sample$day <- c("2000-05-01", "2000-06-01")
  expect_null(sev_app_dataset(input, NULL, asset)$excludeDates)
})


test_that("the fires of the map go to the plan, and the datasets of the project are listed", {
  config <- job_config()
  sent   <- list()
  local_mocked_bindings(
    updateSelectizeInput = function(session, inputId, label = NULL, choices = NULL, selected = NULL, ...) sent[[inputId]] <<- selected,
    updateNumericInput   = function(session, inputId, label = NULL, value = NULL, ...) sent[[inputId]] <<- value,
    updateSelectInput    = function(session, inputId, label = NULL, choices = NULL, selected = NULL) sent[[inputId]] <<- selected, .package = "shiny")
  local_mocked_bindings(nav_select = function(id, selected = NULL, ...) sent[[id]] <<- selected, .package = "bslib")

  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Fires", showDataset = names(config$datasets)[1], showYear = "2016", showSize = 25)
    expect_match(output$datasets$html, names(config$datasets)[1])
    expect_match(output$datasets$html, "ready to use in the Plan page")
    expect_equal(as.character(output$mapTitle$html %||% output$mapTitle), "Map")
    session$setInputs(planFires = 1)
    expect_equal(sent[c("dataset", "years", "minFireSize", "page", "planType")],
                 list(dataset = names(config$datasets)[1], years = "2016", minFireSize = 25, page = "Plan", planType = "Catalogue"))
  })
})

test_that("the map can show several years, and the same years go to the plan", {
  dir    <- withr::local_tempdir()
  square <- function(x) sf::st_polygon(list(rbind(c(x, 40), c(x + .02, 40), c(x + .02, 40.02), c(x, 40.02), c(x, 40))))
  shapes <- sf::st_sf(day = c("2018-07-01", "2019-08-02", "2019-08-20", "2021-06-01"), geometry = sf::st_sfc(lapply(c(1, 2, 3, 4), square), crs = 4326))
  sf::st_write(shapes, file.path(dir, "f.gpkg"), quiet = TRUE)
  config <- sev_config(datasets = sev_dataset("F", code = "F", file = "f.gpkg", dateField = "day"), projectDir = dir)
  sent   <- list()
  local_mocked_bindings(updateSelectizeInput = function(session, inputId, ..., selected = NULL) sent[[inputId]] <<- selected, .package = "shiny")

  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Fires", showDataset = "F", showSize = 0)
    expect_equal(sent$showYear, c(2018, 2019, 2021))
    session$setInputs(showYear = c("2019", "2018"), showFires = 1)
    expect_equal(sort(as.character(now$fires$fire_date)), c("2018-07-01", "2019-08-02", "2019-08-20"))
    expect_equal(now$shown, "F, 2018, 2019")
    session$setInputs(showYear = c("2018", "2019", "2021"), showFires = 2)
    expect_equal(now$shown, "F, all years")
    session$setInputs(showSize = 1e6, showFires = 3)
    expect_equal(nrow(now$fires), 0)
    session$setInputs(planFires = 1)
    expect_equal(sent$years, c("2018", "2019", "2021"))
  })
})

test_that("time windows can be up to 10 years", {
  expect_equal(unname(sev_app_months()), c(3, 6, 9, 12, 15, 18, 21, 24, 30, 36, 42, 48, 54, 60, 72, 84, 96, 108, 120))
  expect_equal(names(sev_app_months())[c(1, 4, 9, 19)], c("3 months", "12 months (1 year)", "30 months", "120 months (10 years)"))
  expect_null(sev_app_drift("2010-08-01", c("3", "12")))
  expect_match(sev_app_drift("2010-08-01", c("3", "120")), "120 months end 53 days before 2020-08-01")

  # The same season of the year before the fire, also after 10 years
  config <- sev_config(projectDir = withr::local_tempdir())
  w <- sev_app_windows(as.Date("2010-08-01"), "LTH", c("12", "120"), 3, config)
  expect_true(all(w$preEnd <= as.Date("2010-08-01")))
  expect_equal(format(w$preEnd, "%m-%d"), format(w$postEnd, "%m-%d"))
  expect_equal(w$postEnd[2], as.Date("2010-08-01") + 3600)

  p <- data.frame(ok = c(TRUE, TRUE, FALSE), completeOn = c("2020-01-01", "2028-06-10", "2029-01-01"))
  expect_equal(sev_app_waiting(p, as.Date("2026-12-23")), " 1 can start now, and 1 will wait until the window ends, on 2028-06-10.")
  expect_match(sev_app_waiting(p[2, ], as.Date("2026-12-23")), "None can start now")
  expect_null(sev_app_waiting(p[1, ], as.Date("2026-12-23")))
})

test_that("only whole months up to 120 are accepted", {
  config <- job_config()
  shiny::testServer(sev_app_server(config), {
    session$setInputs(dataset = names(config$datasets)[1], satCode = "L8OLI", baseIndex = "NBR", indicators = "RBR", years = "2016",
                      postFireRef = c("3", "121"), minFireSize = 1, window = 3, provisional = FALSE)
    session$elapse(500)
    expect_match(planned(), "from 1 to 120 months")
    session$setInputs(postFireRef = c("3", "120"))
    session$elapse(500)
    expect_equal(planned()$postFireRef, c(3, 120))
    expect_equal(sev_app_plan_rows(planned(), today = as.Date("2024-01-01"))$Ready, c("Yes", "Waits"))
    expect_equal(sev_app_plan_rows(planned(), provisional = TRUE, today = as.Date("2024-01-01"))$Ready, c("Yes", "Yes"))
  })
})


test_that("the number of batches is chosen in the plan, and never makes a second job", {
  config <- job_config()
  expect_equal(unname(sev_app_batches()), c("auto", "1", "2", "4", "8", "16", "32"))
  expect_true("12" %in% sev_app_batches(12))
  shiny::testServer(sev_app_server(config), {
    session$setInputs(dataset = names(config$datasets)[1], satCode = "L8OLI", baseIndex = "NBR", indicators = "RBR", years = "2016",
                      postFireRef = "3", minFireSize = 1, window = 3, provisional = FALSE, batches = "4")
    session$elapse(500)
    session$setInputs(addJobs = 1)
    saved <- function() jsonlite::fromJSON(sev_db(config, function(con) sev_db_get(con, "SELECT config FROM jobs"))$config)$batches
    expect_equal(saved(), 4)
    session$setInputs(batches = "1", addJobs = 2)
    expect_equal(saved(), 1)
    session$setInputs(batches = "auto", addJobs = 3)
    expect_equal(saved(), "auto")
    expect_equal(nrow(sev_job_list(config = config)), 1)
    expect_false(grepl("One batch can use", output$planSummary$html))
    session$setInputs(batches = "1")
    expect_match(output$planSummary$html, "One batch can use several times more")     # also before the fires are counted
    now$counted <- transform(sev_job_plan(tasks(), config = now$config), nFires = 300, eecuEstimate = 2); session$flushReact()
    expect_match(output$planSummary$html, "too complex")
    now$counted <- transform(now$counted, nFires = 1); session$flushReact()
    expect_false(grepl("One batch can use", output$planSummary$html))
  })
})

test_that("an expired login opens a window to sign in, and the app connects afterwards", {
  config <- app_project()
  config$geeProject <- "my-project"
  shown  <- list()
  fake   <- function(alive, status = 0L) list(is_alive = function() alive, kill = function() alive <<- FALSE, get_exit_status = function() status)
  fakeLogin <- new.env()
  fakeLogin$state <- "expired"
  fakeLogin$works <- FALSE
  local_mocked_bindings(showModal = function(ui, ...) shown[[length(shown) + 1]] <<- as.character(ui), removeModal = function(...) shown[[length(shown) + 1]] <<- "closed",
                        .package = "shiny")
  # A computer with a browser: servers without a screen get the steps for R, tested at the end
  local_mocked_bindings(sev_is_connected = function() FALSE, sev_login_mode = function() "localhost",
                        sev_ensure_connected = function(...) if(fakeLogin$state == "expired") sev_login_stop(paste("The Earth Engine login has expired.", SEV_LOGIN_IN_APP)),
                        sev_app_signin = function(user, log){
                          if(fakeLogin$works){ fakeLogin$state <- "ok"; return(fake(FALSE, 0L)) }
                          writeLines("FAILED: the port is taken", log)
                          fake(FALSE, 1L)
                        },
                        .package = "severus")

  shiny::testServer(sev_app_server(config), {
    session$setInputs(connectNow = 1)
    expect_false(now$online)
    expect_match(shown[[1]], "Sign in to Google again.*login has expired.*signInStart")
    expect_no_match(shown[[1]], "Close this page")

    # The login fails: the reason, the button again, and the way with R
    session$setInputs(signInStart = 1)
    expect_match(shown[[2]], "Waiting for you to sign in")
    session$elapse(1100)
    expect_match(shown[[3]], "not completed. the port is taken.*severus::sev_connect.*Try again")
    expect_null(now$signIn)

    # It works: the window closes and the app is connected
    fakeLogin$works <- TRUE
    session$setInputs(signInStart = 2)
    session$elapse(1100)
    expect_equal(shown[[length(shown)]], "closed")
    expect_true(now$online)
  })

  # On a server the login needs the console: the steps, without a button
  text <- as.character(sev_app_signin_window("The Earth Engine login has expired.", config, mode = "notebook"))
  expect_match(text, "Close this page.*severus::sev_connect.*severus::sev_app")
  expect_no_match(text, "signInStart")
})
