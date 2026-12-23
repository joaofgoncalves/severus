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
                                        xmin = -Inf, ymin = -Inf, xmax = Inf, ymax = Inf))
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
