test_that("jobs join the indicators, and the same job is not added twice", {
  config <- job_config()
  tasks  <- job_tasks(config, postFireRef = c(3, 6))
  expect_equal(sev_job_add(tasks, config = config), 1:2)
  jobs <- sev_job_list(config = config)
  expect_equal(jobs$indicators, rep("DELTA,RBR", 2))
  expect_equal(jobs$status, rep("ready", 2))
  expect_message(ids <- sev_job_add(tasks, config = config), "same as job 1")
  expect_length(ids, 0)

  # Other masks give another product
  expect_equal(sev_job_add(tasks[1:2, ], config = test_config(projectDir = config$projectDir, maskSnow = TRUE)), 3)
  expect_error(sev_job_add(job_tasks(config, satCode = "L9OLI"), config = config), "no images")
})

test_that("a job runs from the list of fires to products with metadata", {
  g      <- fake_google()
  config <- job_config(extraLayers = "NPOST")
  sev_job_add(job_tasks(config), config = config)
  out <- run_quiet(config = config)

  expect_equal(out$status, "done")
  expect_equal(out$nFires, 3)
  expect_equal(out$nBatches, 2)
  expect_equal(out$eecuUsed, 1)
  expect_length(g$exports, 2)

  prod <- sev_job_products(1, config)
  expect_equal(prod$layer, c("DELTA", "RBR", "NPOST"))
  expect_true(all(prod$exists))
  expect_match(basename(prod$path[2]), "^SEV_RBR_NBR_L8OLI_A2019_R003P003_32755_[0-9]{8}_v03.tif$")

  # Each fire has the value of its own date
  r <- terra::rast(prod$path[1])
  f <- test_fires()
  v <- terra::extract(r, cbind((f$xmin + f$xmax) / 2, (f$ymin + f$ymax) / 2))[, 1]
  expect_equal(v, as.numeric(f$fireDate) + 1)

  meta <- read.csv(paste0(prod$path[2], ".meta.csv"))
  get  <- function(x) meta$Value[meta$Parameter == x]
  expect_equal(get("ProductStatus"), "Complete")
  expect_equal(get("NumberOfFires"), "3")
  expect_equal(get("LastFireDate"), "2019-12-26")
  expect_match(get("ProcessingUsed"), "^1 EECU-hours")
  expect_length(list.files(file.path(config$projectDir, "work")), 0)
})

test_that("broken polygons are skipped and reported", {
  bad <- rbind(test_fires(), data.frame(id = "bad", fireDate = as.Date("2019-05-01"), areaHa = Inf,
                                        xmin = -Inf, ymin = -Inf, xmax = Inf, ymax = Inf, fireID = "bad"))
  g      <- fake_google(fires = bad)
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  out <- run_quiet(config = config)
  expect_equal(out$status, "done")
  expect_equal(out$nFires, 3)
  expect_true(any(grepl("1 fires skipped.*bad", sev_job_log(1, config = config)$message)))
})

test_that("unmasked snow is reported where it is likely", {
  south <- test_fires()
  south[c("ymin", "ymax")] <- south[c("ymin", "ymax")] - 1.2e6
  expect_lt(max(sev_fires_latitude(south, "EPSG:32755")), -45)

  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  fake_google(fires = south)
  run_quiet(config = config)
  expect_true(any(grepl("maskSnow", sev_job_log(1, config = config)$message)))

  expect_null(sev_snow_note(-36, "L8OLI", NA, config))
  expect_null(sev_snow_note(60, "VIIRS", NA, config))
  expect_null(sev_snow_note(60, "MOD", "MOD13Q1", config))
  expect_match(sev_snow_note(c(30, 60), "MOD", "MOD09A1", config), "45 degrees")
  config$maskSnow <- TRUE
  expect_null(sev_snow_note(60, "L8OLI", NA, config))
})

test_that("a crash at any point does not repeat an export", {
  reference <- NULL
  for(point in c("none", "fires", "before sending", "after sending", "status", "download", "merge", "metadata")){

    local({
      crashed <- FALSE
      stop_at <- function(p, name){
        if(p == point && !crashed){ crashed <<- TRUE; crash() }
      }
      g      <- fake_google(fail = stop_at)
      config <- job_config()
      merge  <- sev_merge_batches
      meta   <- sev_meta_write
      local_mocked_bindings(
        sev_merge_batches = function(...){ stop_at("merge", ""); merge(...) },
        sev_meta_write    = function(...){ stop_at("metadata", ""); meta(...) }, .package = "severus")

      sev_job_add(job_tasks(config), config = config)
      first <- tryCatch({ run_quiet(config = config); "ended" }, crash = function(e) "crash")
      expect_equal(first, if(point == "none") "ended" else "crash", info = point)

      out <- run_quiet(config = config)
      expect_equal(out$status, "done", info = point)
      expect_length(g$exports, 2)
      expect_equal(length(unique(vapply(g$exports, function(x) paste(sort(x$fires$id), collapse = ""), ""))), 2, info = point)

      values <- terra::values(terra::rast(sev_job_products(1, config)$path))
      if(is.null(reference)) reference <<- values
      expect_equal(values, reference, info = point)
    })
  }
})

test_that("problems are tried again, and one job does not stop the others", {
  n <- 0
  g <- fake_google(fail = function(point, name){
    if(point == "download" && grepl("P003", name)){ n <<- n + 1; if(n <= 2) stop("connection lost") }
    if(point == "download" && grepl("P006", name)) stop("disk is full")
  })
  config <- job_config()
  sev_job_add(job_tasks(config, postFireRef = c(6, 3)), config = config)
  out <- run_quiet(config = config)

  expect_equal(out$status, c("failed", "done"))
  expect_match(out$error[1], "disk is full")
  expect_true(any(grepl("connection lost", sev_job_log(2, config = config)$message)))

  # Only the download is repeated
  before <- length(g$exports)
  g$fail <- function(point, name) NULL
  sev_job_retry(1, config = config)
  expect_equal(run_quiet(config = config)$status, c("done", "done"))
  expect_length(g$exports, before)
})

test_that("a batch that is too large is split, and only that batch", {
  g <- fake_google()
  g$state <- function(name) if(grepl("B0001|B0002", name) && length(g$exports) <= 2 && nrow(
    Filter(function(x) x$name == name, g$exports)[[1]]$fires) > 1) "FAILED:Computation is too complex." else "COMPLETED"
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  out <- run_quiet(config = config)
  expect_equal(out$status, "done")
  expect_equal(out$nBatches, 3)
  expect_length(g$exports, 4)
  expect_equal(out$eecuUsed, 2)       # the failed export was also paid
  expect_equal(sort(sev_job_fires(1, config)$id), c("a", "b", "c"))
})

test_that("other failures are sent again once, and then reported", {
  g <- fake_google()
  g$state <- function(name) "FAILED:Internal error"
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  out <- run_quiet(config = config)
  expect_equal(out$status, "failed")
  expect_match(out$error, "2 of 2 batches failed.*Internal error")
  expect_length(g$exports, 4)
})

test_that("jobs wait for the time windows, unless they are provisional", {
  recent <- test_fires()
  recent$fireDate <- Sys.Date() - c(400, 200, 20)
  g      <- fake_google(fires = recent)
  config <- job_config()
  year   <- as.integer(format(Sys.Date(), "%Y")) - 1L
  sev_job_add(job_tasks(config, referenceYear = year), config = config)
  sev_job_add(job_tasks(config, referenceYear = year, baseIndex = "NDVI"), provisional = TRUE, config = config)
  out <- run_quiet(config = config)

  expect_equal(out$status, c("waiting", "done"))
  expect_gt(as.Date(out$completeOn[1]), Sys.Date())
  meta <- read.csv(paste0(sev_job_products(2, config)$path[1], ".meta.csv"))
  expect_match(meta$Value[meta$Parameter == "ProductStatus"], "Provisional")
  expect_true(all(sev_job_products(2, config)$provisional))
})

test_that("the quota stops new exports and warns once", {
  g      <- fake_google()
  config <- job_config(eecuQuota = 100, geeProject = "my-project")
  g$used <- 85
  sev_job_add(job_tasks(config, postFireRef = c(3, 6)), config = config)
  expect_equal(run_quiet(config = config)$status, c("done", "done"))
  expect_equal(sum(grepl("80% used", sev_job_log(config = config)$message)), 1)

  g$used <- 100
  sev_job_add(job_tasks(config, postFireRef = 9), config = config)
  out <- run_quiet(config = config)
  expect_equal(out$status[3], "running")
  expect_length(g$exports, 4)

  # The next month it continues
  g$used <- 0
  expect_equal(run_quiet(config = config)$status[3], "done")
})

test_that("cancelled jobs stop the exports and can continue", {
  g <- fake_google()
  g$state <- function(name) "RUNNING"
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  sev_job_sync(config = config, verbose = FALSE)
  expect_equal(sev_job_batches(1, config)$status, rep("submitted", 2))

  sev_job_cancel(1, config)
  expect_length(g$cancelled, 2)
  expect_equal(run_quiet(config = config)$status, "cancelled")

  g$state <- function(name) "COMPLETED"
  sev_job_retry(1, config = config)
  expect_equal(run_quiet(config = config)$status, "done")
})

test_that("only one session runs the jobs, and others can look", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  lock <- sev_run_lock(config)
  other <- callr::r(function(path){
    is.null(filelock::lock(path, timeout = 0))
  }, list(paste0(sev_db_path(config), ".lock")))
  expect_true(other)
  expect_equal(nrow(sev_job_list(config = config)), 1)
  filelock::unlock(lock)
  expect_equal(run_quiet(config = config)$status, "done")
})

test_that("jobs keep their own settings", {
  g      <- fake_google()
  config <- job_config(s2ClearScore = 0.65, region = c(147, -38, 150, -35))
  sev_job_add(job_tasks(config, satCode = "S2MSI", burntAreaDataset = "Beta"), config = config)
  later  <- test_config(projectDir = config$projectDir, s2ClearScore = 0.9, datasets = list(), driveFolder = "new")

  job  <- sev_db(later, function(con) sev_db_job(con, 1))
  used <- sev_job_config(job, later)
  expect_equal(used$s2ClearScore, 0.65)
  expect_equal(used$datasets$Beta, config$datasets$Beta)
  expect_equal(used$region, config$region)
  expect_equal(used$driveFolder, "new")

  run_quiet(config = later)
  meta <- read.csv(paste0(sev_job_products(1, later)$path[1], ".meta.csv"))
  expect_match(meta$Value[meta$Parameter == "CloudMaskMethod"], "0.65")
})

test_that("jobs can be edited before they start, and removed after", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  sev_job_edit(1, postFireRef = 6, severityIndicator = "RBR", note = "changed", config = config)
  out <- sev_job_list(config = config)
  expect_equal(out[c("postFireRef", "indicators", "note")], data.frame(postFireRef = 6L, indicators = "RBR", note = "changed"))
  expect_error(sev_job_edit(1, baseIndex = "XYZ", config = config), "baseIndex")
  expect_error(sev_job_edit(1, wrong = 1, config = config), "by name")
  expect_error(sev_job_edit(1, satCode = "L9OLI", config = config), "no images")

  run_quiet(config = config)
  expect_error(sev_job_edit(1, postFireRef = 3, config = config), "has started")
  path <- sev_job_products(1, config)$path
  sev_job_remove(1, config)
  expect_equal(nrow(sev_job_list(config = config)), 0)
  expect_true(file.exists(path))
  expect_error(sev_job_remove(1, config), "no job 1")
})

test_that("jobs go to CSV and back", {
  config <- job_config()
  sev_job_add(job_tasks(config, postFireRef = c(3, 12), satCode = "MOD", modisProduct = "MOD09A1"), config = config)
  path   <- withr::local_tempfile(fileext = ".csv")
  sev_job_export(path, config)

  other  <- job_config()
  expect_equal(sev_job_import(path, config = other), 1:2)
  cols   <- c("satCode", "modisProduct", "baseIndex", "indicators", "referenceYear", "postFireRef", "minFireSize", "preFireType")
  expect_equal(sev_job_list(config = other)[cols], sev_job_list(config = config)[cols])
})

test_that("expected cost comes from past jobs when there are any", {
  g      <- fake_google(cost = 2)
  config <- job_config()
  expect_equal(sev_eecu_estimate("L8OLI", 10, 1000, config)$basis, "general value")
  sev_job_add(job_tasks(config), config = config)
  run_quiet(config = config)
  done <- sev_job_list(config = config)
  est  <- sev_eecu_estimate("L8OLI", done$nFires, done$areaHa, config)
  expect_equal(est$eecu, 4)
  expect_match(est$basis, "1 past")
  expect_equal(sev_job_plan(job_tasks(config), count = TRUE, config = config)$eecuEstimate, 4)
})

test_that("only the files of an export are recognised, also when it is split", {
  files <- c("A_B0001_T1.tif", "A_B0001_T1-0000000000-0000032768.tif", "A_B0001_T10.tif", "A_B0001_T1.txt", "x/A_B0001_T1.tif")
  expect_equal(sev_is_part(files, "A_B0001_T1"), c(TRUE, TRUE, FALSE, FALSE, TRUE))
})

test_that("monthly use adds all pages and is not zero when there are no values", {
  pages <- list(
    list(timeSeries = list(list(points = list(list(value = list(doubleValue = 3600)), list(value = list(int64Value = "1800"))))), nextPageToken = "b"),
    list(timeSeries = list(list(points = list(list(value = list(doubleValue = 1800)))))))
  i <- 0
  local_mocked_bindings(sev_google_api = function(url, config, ...){ i <<- i + 1; pages[[i]] }, .package = "severus")
  use <- sev_eecu_usage(sev_config(geeProject = "my-project", eecuQuota = 8))
  expect_equal(use[c("used", "left", "share")], list(used = 2, left = 6, share = 0.25))

  local_mocked_bindings(sev_google_api = function(url, config, ...) list(), .package = "severus")
  expect_true(is.na(sev_eecu_usage(sev_config(geeProject = "my-project"))$used))
})


## Found in the review before version 1.0.0 ----

centre_dates <- function(config, fires){
  r <- terra::rast(sev_job_products(1, config)$path[1])
  v <- terra::extract(r, cbind((fires$xmin + fires$xmax) / 2, (fires$ymin + fires$ymax) / 2))[, 1]
  as.Date(v - 1, origin = "1970-01-01")
}

test_that("a job that starts again never uses its older exports", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config, severityIndicator = "RBR"), config = config)
  run_quiet(config = config)

  # The dates are corrected, and the connection is lost while sending
  fixed <- test_fires()
  fixed$fireDate <- fixed$fireDate + 10
  local_mocked_bindings(sev_ee_fires = function(task, config) fixed, .package = "severus")
  n <- 0
  g$fail <- function(point, name) if(point == "before sending" && n < 1){ n <<- n + 1; stop("connection lost") }
  sev_job_retry(1, from = "prepare", config = config)

  expect_equal(run_quiet(config = config)$status, "done")
  expect_equal(centre_dates(config, fixed), fixed$fireDate)
  expect_length(g$exports, 4)
})

test_that("jobs with the same product name keep their own files", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config, satCode = "MOD", modisProduct = c("MOD09A1", "MOD13Q1")), config = config)
  sev_job_add(job_tasks(config, minFireSize = 500), config = config)
  sev_job_add(job_tasks(config, minFireSize = 5), config = config)
  run_quiet(config = config)
  p <- sev_job_products(config = config)
  expect_equal(anyDuplicated(p$path), 0)
  expect_true(all(file.exists(p$path)))
  expect_match(basename(p$path[p$jobID == 2]), "_J2[.]tif$")
  expect_false(any(grepl("_J1", basename(p$path))))
  meta <- function(id) read.csv(paste0(p$path[p$jobID == id][1], ".meta.csv"))
  expect_true(any(grepl("MOD09A1", meta(1)$Value)))
  expect_true(any(grepl("MOD13Q1", meta(2)$Value)))
})

test_that("a provisional product stays provisional when its files are collected later", {
  recent <- test_fires()
  recent$fireDate <- Sys.Date() - c(400, 200, 20)
  fake_google(fires = recent)
  config <- job_config()
  sev_job_add(job_tasks(config, referenceYear = as.integer(format(Sys.Date(), "%Y")) - 1L), provisional = TRUE, config = config)
  run_quiet(config = config)
  # As if the exports were sent long ago
  sev_db(config, function(con) DBI::dbExecute(con, "UPDATE jobs SET completeOn = date('now', '-1 day')"))
  sev_db(config, function(con) DBI::dbExecute(con, "UPDATE batches SET submitted = '2020-01-01 00:00:00'"))
  sev_job_retry(1, from = "download", config = config)
  run_quiet(config = config)
  expect_true(all(sev_job_products(1, config)$provisional))
})

test_that("a job runs when the exports of another one fill the queue", {
  many <- do.call(rbind, lapply(1:6, function(i){
    f <- test_fires()[1, ]
    f$id <- paste0("f", i)
    f[c("xmin", "xmax")] <- f[c("xmin", "xmax")] + (i - 1) * 60000
    f
  }))
  g      <- fake_google(fires = many)
  config <- job_config()
  sev_job_add(job_tasks(config, postFireRef = c(3, 6)), config = config)
  g$state <- function(name) "RUNNING"
  sev_job_sync(jobID = 1, config = config, verbose = FALSE)
  g$state <- function(name) "COMPLETED"
  out <- run_quiet(jobID = 2, maxActive = 5, config = config)
  expect_equal(out$status[2], "done")
})

test_that("exports are never paid twice", {
  # Accepted, but the answer is lost and the export is not in the list yet
  g      <- fake_google()
  config <- job_config()
  n <- k <- 0
  g$fail <- function(point, name) if(point == "after sending" && n < 1){ n <<- n + 1; stop("Read timed out") }
  find   <- sev_ee_find
  local_mocked_bindings(sev_ee_find = function(names){
    k <<- k + 1
    if(k == 1) stats::setNames(rep(NA_character_, length(names)), names) else find(names)
  }, .package = "severus")
  sev_job_add(job_tasks(config), config = config)
  expect_equal(run_quiet(config = config)$status, "done")
  expect_length(g$exports, 2)

  # Cancelled when the exports had already ended
  g      <- fake_google()
  config <- job_config()
  g$state <- function(name) "RUNNING"
  sev_job_add(job_tasks(config), config = config)
  sev_job_sync(config = config, verbose = FALSE)
  g$state <- function(name) "COMPLETED"
  sev_job_cancel(1, config)
  sev_job_retry(1, config = config)
  out <- run_quiet(config = config)
  expect_equal(out$status, "done")
  expect_length(g$exports, 2)
  expect_equal(out$eecuUsed, 1)

  # The request to cancel did not arrive, and the exports are still running
  g      <- fake_google()
  config <- job_config()
  g$state <- function(name) "RUNNING"
  sev_job_add(job_tasks(config), config = config)
  sev_job_sync(config = config, verbose = FALSE)
  sev_job_cancel(1, config)
  sev_job_retry(1, config = config)
  sev_job_sync(config = config, verbose = FALSE)
  g$state <- function(name) "COMPLETED"
  out <- run_quiet(config = config)
  expect_equal(out$status, "done")
  expect_equal(out$eecuUsed, 1)
  expect_length(g$exports, 2)
})

test_that("a cancelled job can be tried again when the state of its exports was not known", {
  g      <- fake_google()
  config <- job_config()
  g$state <- function(name) "RUNNING"
  sev_job_add(job_tasks(config), config = config)
  sev_job_sync(config = config, verbose = FALSE)
  sev_job_cancel(1, config)
  g$state <- function(name) if(grepl("_T1$", name)) "CANCELLED" else "COMPLETED"
  sev_job_retry(1, config = config)
  expect_equal(run_quiet(config = config)$status, "done")
  expect_length(g$exports, 4)
})

test_that("exports that are too old for the list of Earth Engine are not paid again", {
  g      <- fake_google()
  config <- job_config()
  g$state <- function(name) "RUNNING"
  sev_job_add(job_tasks(config), config = config)
  sev_job_sync(config = config, verbose = FALSE)
  g$state <- function(name) "UNKNOWN"
  sev_job_cancel(1, config)
  sev_job_retry(1, config = config)
  expect_equal(run_quiet(config = config)$status, "done")
  expect_length(g$exports, 2)
})

test_that("a job keeps its products when making them again fails on another day", {
  fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  run_quiet(config = config)
  old <- sev_job_products(1, config)$path

  # On the next day the merge fails in the middle
  today <- "20300101"
  merge <- sev_merge_batches
  bad   <- TRUE
  local_mocked_bindings(
    sev_ymd_date = function(...) today,
    sev_merge_batches = function(files, paths, ...){
      if(bad){ writeLines("half", paths[1]); stop("disk full") }
      merge(files, paths, ...)
    }, .package = "severus")
  sev_job_retry(1, from = "download", config = config)
  run_quiet(config = config)
  expect_equal(sev_job_products(1, config)$path, old)
  expect_true(all(file.exists(old)))
  half <- list.files(file.path(config$projectDir, "products"), "20300101.*tif$", full.names = TRUE)
  expect_length(half, 1)

  # It works one day later: nothing half written is left
  today <- "20300102"
  bad   <- FALSE
  sev_job_retry(1, config = config)
  expect_equal(run_quiet(config = config)$status, "done")
  expect_match(basename(sev_job_products(1, config)$path), "20300102")
  expect_false(file.exists(half))
  expect_true(all(file.exists(old)))
})

test_that("files of a removed job are not replaced", {
  fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  run_quiet(config = config)
  old <- sev_job_products(1, config)$path
  sum <- tools::md5sum(old)
  sev_job_remove(1, config)
  sev_job_add(job_tasks(config, minFireSize = 500), config = config)
  run_quiet(config = config)
  expect_equal(tools::md5sum(old), sum)
  expect_match(basename(sev_job_products(config = config)$path), "_J2[.]tif$")
  # A job replaces its own
  sev_job_retry(2, from = "download", config = config)
  run_quiet(config = config)
  expect_false(any(grepl("_J2_J2", sev_job_products(config = config)$path)))
  expect_length(list.files(file.path(config$projectDir, "products"), "[.]tif$"), 2 * length(old))
})

test_that("jobs of version 0.3.0 with an automatic projection are recognised", {
  dir <- withr::local_tempdir()
  sf::st_write(sf::st_sf(id = 1:2, day = "2020-02-10", geometry = sf::st_sfc(square(-8, 40), square(-7.9, 40), crs = 4326)),
               file.path(dir, "p.gpkg"), quiet = TRUE)
  config <- sev_config(projectDir = dir, datasets = sev_dataset("P", code = "P", file = "p.gpkg", dateField = "day", idField = "id"))
  tasks  <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "P",
                              referenceYear = 2020, postFireRef = 3, config = config)
  sev_job_add(tasks, config = config)
  sev_db(config, function(con) DBI::dbExecute(con, "UPDATE jobs SET config = json_remove(config, '$.crsResolved')"))
  sev_job_add(tasks, config = config)
  expect_equal(nrow(sev_job_list(config = config)), 1)
})

test_that("a batch that failed is sent as another export, with another name", {
  g      <- fake_google()
  config <- job_config()
  g$state <- function(name) if(grepl("_T1$", name)) "FAILED:Internal error" else "COMPLETED"
  sev_job_add(job_tasks(config), config = config)
  expect_equal(run_quiet(config = config)$status, "done")
  names <- vapply(g$exports, function(x) x$name, "")
  expect_equal(anyDuplicated(names), 0)
  expect_equal(sum(grepl("_T2$", names)), 2)
})

test_that("a batch that is cancelled while it is sent is also stopped", {
  g      <- fake_google()
  config <- job_config()
  done   <- FALSE
  g$fail <- function(point, name) if(point == "before sending" && !done){ done <<- TRUE; sev_job_cancel(1, config) }
  g$state <- function(name) "CANCELLED"
  sev_job_add(job_tasks(config), config = config)
  expect_equal(run_quiet(config = config)$status, "cancelled")
  expect_equal(sev_job_batches(1, config)$status, rep("cancelled", 2))
  expect_length(g$exports, 1)
  expect_length(g$cancelled, 1)
})

test_that("a second connection problem does not stop the other jobs", {
  g      <- fake_google()
  config <- job_config()
  n <- k <- 0
  g$fail <- function(point, name) if(point == "before sending" && n < 1){ n <<- n + 1; stop("connection lost") }
  find   <- sev_ee_find
  local_mocked_bindings(sev_ee_find = function(names){ k <<- k + 1; if(k == 1) stop("connection lost") else find(names) },
                        .package = "severus")
  sev_job_add(job_tasks(config, postFireRef = c(3, 6)), config = config)
  expect_equal(run_quiet(config = config)$status, c("done", "done"))
})

test_that("an export with missing files is not accepted", {
  g      <- fake_google(fires = test_fires()[1:2, ])
  config <- job_config()
  dir    <- withr::local_tempdir()
  whole  <- sev_store_list
  k      <- 0
  local_mocked_bindings(sev_store_list = function(name, config){
    r    <- terra::rast(whole(name, config)$id)
    e    <- as.vector(terra::ext(r))
    mid  <- e[[1]] + floor((e[[2]] - e[[1]]) / 60) * 30
    path <- file.path(dir, paste0(name, c("-0000000000-0000000000.tif", "-0000000000-0000032768.tif")))
    terra::writeRaster(terra::crop(r, terra::ext(e[[1]], mid, e[[3]], e[[4]])), path[1], overwrite = TRUE, datatype = "INT4S")
    terra::writeRaster(terra::crop(r, terra::ext(mid, e[[2]], e[[3]], e[[4]])), path[2], overwrite = TRUE, datatype = "INT4S")
    k   <<- k + 1
    out <- data.frame(name = basename(path), id = path, size = file.size(path))
    if(k == 1) out[1, ] else out
  }, .package = "severus")
  sev_job_add(job_tasks(config), config = config)
  expect_equal(run_quiet(config = config)$status, "done")
  expect_true(any(grepl("only .*% of its area", sev_job_log(1, config = config)$message)))
  expect_equal(centre_dates(config, test_fires()[1:2, ]), test_fires()$fireDate[1:2])
})

test_that("fires keep the identifier of the dataset, also in projects of version 0.3.0", {
  fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  # The table as it was
  sev_db(config, function(con){
    DBI::dbExecute(con, "ALTER TABLE fires DROP COLUMN fireID")
    DBI::dbExecute(con, "PRAGMA user_version = 1")
  })
  run_quiet(config = config)
  expect_setequal(sev_job_fires(1, config)$fireID, c("A-1", "B-2", "C-3"))
})

test_that("an automatic projection is the one in the name, with several files", {
  dir  <- withr::local_tempdir()
  file <- function(x, y, name){
    s <- sf::st_sf(id = 1:2, day = "2020-02-10", geometry = sf::st_sfc(square(x, y), square(x + 0.1, y), crs = 4326))
    sf::st_write(s, file.path(dir, name), quiet = TRUE)
    file.path(dir, name)
  }
  config <- sev_config(projectDir = dir, datasets = list(
    sev_dataset("P", code = "P", file = file(-8, 40, "p.gpkg"), dateField = "day", idField = "id"),
    sev_dataset("G", code = "G", file = file(22, 38, "g.gpkg"), dateField = "day", idField = "id")))
  tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = c("P", "G"),
                             referenceYear = 2020, postFireRef = 3, config = config)
  sev_job_add(tasks, config = config)
  for(id in 1:2){
    job  <- sev_db(config, function(con) sev_db_job(con, id))
    used <- sev_task_crs(sev_job_task(job), sev_job_config(job, config))
    expect_equal(used, sev_crs_resolve(config)$wkt)
    expect_match(used, "Lambert Azimuthal")
  }
})

test_that("jobs that cannot be calculated have no number of fires and no cost", {
  fake_google()
  config <- job_config()
  tasks  <- rbind(job_tasks(config), transform(job_tasks(config), satCode = "L9OLI"))
  plan   <- sev_job_plan(tasks, count = TRUE, config = config)
  expect_equal(plan$ok, c(TRUE, FALSE))
  expect_equal(is.na(plan$nFires), c(FALSE, TRUE))
  expect_equal(is.na(plan$eecuEstimate), c(FALSE, TRUE))
})

test_that("the number of batches is a setting of the job, and gives the same products", {
  g      <- fake_google()
  config <- job_config()
  run <- function(n){
    cfg <- sev_with(config, batches = n, projectDir = withr::local_tempdir(.local_envir = parent.frame(2)))
    sev_job_add(job_tasks(cfg), config = cfg)
    out <- run_quiet(config = cfg)
    list(n = out$nBatches, r = terra::values(terra::rast(sev_job_products(1, cfg)$path[1])))
  }
  one   <- run(1)
  three <- run(8)
  auto  <- run("auto")
  expect_equal(c(one$n, three$n, auto$n), c(1, 3, 2))
  expect_equal(one$r, three$r)
  expect_equal(one$r, auto$r)
})

test_that("another number of batches never makes a second job", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  expect_message(ids <- sev_job_add(job_tasks(config), config = sev_with(config, batches = 1)), "new batches")
  expect_length(ids, 0)
  expect_message(sev_job_add(job_tasks(config), config = sev_with(config, batches = 1)), "same as job 1")
  expect_equal(run_quiet(config = config)$nBatches, 1)

  # A job that started keeps its batches, and is not paid again
  expect_message(ids <- sev_job_add(job_tasks(config), config = sev_with(config, batches = 3)), "same as job 1")
  expect_length(ids, 0)
  expect_equal(sev_job_list(config = config)$nBatches, 1)
  expect_length(g$exports, 1)
})

test_that("jobs of earlier versions, without a number of batches, are automatic", {
  g      <- fake_google()
  config <- job_config()
  sev_job_add(job_tasks(config), config = config)
  sev_db(config, function(con){
    old <- jsonlite::fromJSON(sev_db_job(con, 1)$config, simplifyVector = FALSE)
    old$batches <- NULL
    sev_db_set(con, "jobs", 1, config = as.character(jsonlite::toJSON(old, auto_unbox = TRUE, null = "null", digits = NA)))
  })
  expect_message(ids <- sev_job_add(job_tasks(config), config = config), "is the same")
  expect_length(ids, 0)
  expect_equal(run_quiet(config = config)$nBatches, 2)
})
