# These tests describe calculations without running them: no connection and no quota

test_that("fires are selected with the field names of the dataset", {
  local_offline_ee()
  graph <- ee_graph(sev_fires_filter("a/b", 2024, 10, "ignition", "season", "hectares",
                                     idField = "code", region = c(147, -38, 150, -35),
                                     excludeDates = c("{year}-01-01", "1900-01-01")))
  for(x in c("a/b", "ignition", "season", "hectares", "code", "2024-01-01", "1900-01-01")){
    expect_match(graph, x, fixed = TRUE)
  }
})

test_that("the year comes from the ignition date when there is no year field", {
  local_offline_ee()
  text <- ee_graph(sev_fires_filter("a/b", 2024, dateField = "day", fireYearStart = 7))
  expect_match(text, "2024-07-01", fixed = TRUE)
  expect_match(text, "2025-06-30", fixed = TRUE)

  time <- ee_graph(sev_fires_filter("a/b", 2024, dateField = "day", dateFormat = "time"))
  expect_match(time, "1704067200000", fixed = TRUE)

  other <- ee_graph(sev_fires_filter("a/b", 2024, dateField = "day", dateFormat = "dd/MM/yyyy"))
  expect_match(other, "dd/MM/yyyy", fixed = TRUE)
})

test_that("a task is described with the settings of the project", {
  local_offline_ee()
  config <- test_config(driveFolder = "my-folder")
  task   <- sev_task_get(test_tasks(config, burntAreaDataset = "Beta"), taskID = 1)
  out    <- capture_export(task, config)

  expect_equal(out$folder, "my-folder")
  expect_equal(out$crs, "EPSG:32755")
  expect_equal(out$crsTransform, c(20, 0, 0, 0, -20, 0))
  expect_equal(out$formatOptions$noData, -2147483648)
  expect_match(ee_graph(out$image), "Image.unmask.*-2147483648|-2147483648.*Image.unmask")
  expect_match(out$description, "^SEV_RBR_NBR_S2MSI_BT2024_R003P003_32755_[0-9]{8}_v03$")

  graph <- ee_graph(out$image)
  expect_match(graph, "projects/p/assets/beta", fixed = TRUE)
  expect_match(graph, "ignition", fixed = TRUE)
  expect_match(graph, "COPERNICUS/S2_SR_HARMONIZED", fixed = TRUE)
  expect_match(graph, "GOOGLE/CLOUD_SCORE_PLUS/V1/S2_HARMONIZED", fixed = TRUE)
})

test_that("every sensor can be described", {
  local_offline_ee()
  config <- test_config()
  years  <- c(S2MSI = 2022, L5TM = 2005, L7ETM = 2010, L8OLI = 2018, L9OLI = 2024, LTH = 2018)
  for(sat in names(years)){
    task <- sev_task_get(test_tasks(config, satCode = sat, referenceYear = years[[sat]]), taskID = 1)
    out  <- capture_export(task, config)
    expect_gt(nchar(ee_graph(out$image)), 1000)
    expect_equal(out$crsTransform[1], if(sat == "S2MSI") 20 else 30)
  }
  modis <- sev_task_get(test_tasks(config, satCode = "MOD", modisProduct = "MOD09A1"), taskID = 1)
  expect_equal(capture_export(modis, config)$crsTransform[1], 500)
})

test_that("merged Landsat uses the satellites that have images in those years", {
  local_offline_ee()
  config <- test_config()
  graph  <- function(year){
    task <- sev_task_get(test_tasks(config, satCode = "LTH", referenceYear = year), taskID = 1)
    ee_graph(sev_gee_severity(task, ee$FeatureCollection("a/b"), config))
  }
  uses <- function(g) vapply(c("LT05", "LE07", "LC08", "LC09"),
                             function(x) grepl(x, g, fixed = TRUE), logical(1), USE.NAMES = FALSE)
  expect_equal(uses(graph(2005)), c(TRUE, TRUE, FALSE, FALSE))
  expect_equal(uses(graph(2018)), c(FALSE, TRUE, TRUE, FALSE))
  expect_equal(uses(graph(2026)), c(FALSE, FALSE, TRUE, TRUE))
})

test_that("each fire is calculated from its own ignition date", {
  local_offline_ee()
  for(loop in c("iterate", "map")){
    config <- test_config(fireLoop = loop)
    task   <- sev_task_get(test_tasks(config), taskID = 1)
    graph  <- ee_graph(sev_gee_severity(task, ee$FeatureCollection("a/b"), config,
                                        c("DELTA", "RDT", "RBR")))
    # The date is read from each feature inside the loop, and shifted from there
    expect_match(graph, if(loop == "iterate") "List.iterate" else "Collection.map", fixed = TRUE)
    expect_match(graph, "fire_date", fixed = TRUE)
    expect_match(graph, "Date.advance", fixed = TRUE)
    for(x in c("DELTA", "RDT", "RBR", "DATE", "NPRE", "NPOST")) expect_match(graph, x, fixed = TRUE)
  }
})

test_that("missing settings stop a task before anything is submitted", {
  no_asset <- test_config(datasets = sev_dataset("Alpha", code = "A"))
  first    <- function(config, ...) sev_task_get(test_tasks(config, ...), taskID = 1)

  expect_error(sev_gee_process_task(first(no_asset), no_asset), "no Google Earth Engine asset")
  expect_error(sev_gee_process_task(first(test_config(), satCode = "L7ETM", referenceYear = 2025),
                                    test_config()), "no images")
})

test_that("large areas use an equal-area projection that Earth Engine reads", {
  local_offline_ee()
  wide <- test_config(crs = "auto", region = c(-125, 32, -102, 49))
  task <- sev_task_get(test_tasks(wide), taskID = 1)
  expect_match(capture_export(task, wide)$crs, "^PROJCS.*Lambert_Azimuthal_Equal_Area")
})

test_that("mask options reach the calculation", {
  local_offline_ee()
  graph <- function(sat, ...){
    config <- test_config(...)
    ee_graph(sev_gee_severity(sev_task_get(test_tasks(config, satCode = sat), taskID = 1),
                              ee$FeatureCollection("a/b"), config))
  }
  expect_match(graph("S2MSI", s2ClearScore = 0.73), "0.73", fixed = TRUE)
  expect_match(graph("S2MSI", s2CloudMask = "qa60"), "QA60", fixed = TRUE)
  expect_false(identical(graph("L8OLI"), graph("L8OLI", maskDilated = FALSE)))
  expect_false(identical(graph("L8OLI"), graph("L8OLI", maskSnow = TRUE)))
})

test_that("metadata records the Earth Engine version in use", {
  local_offline_ee()
  config <- test_config()
  meta   <- sev_meta_build(sev_task_get(test_tasks(config), taskID = 1), config)
  expect_match(meta$Value[meta$Parameter == "CalculationPlatforms"],
               "Earth Engine API [0-9]+[.][0-9]+")
})

test_that("pixels at the limit of a fire are opaque before fires are joined", {
  local_offline_ee()
  graph <- ee_graph(sev_gee_clip(ee$Image(5), ee$Geometry$Rectangle(list(0, 0, 1, 1))))
  # The mask comes from the covered pixels, as 0 or 1
  expect_match(graph, "Image.gt", fixed = TRUE)
  expect_match(graph, "Image.updateMask", fixed = TRUE)
})

test_that("snow is masked with both Sentinel-2 cloud masks", {
  local_offline_ee()
  for(mask in c("csplus", "qa60")) for(snow in c(TRUE, FALSE)){
    graph <- ee_graph(sev_get_mask_fun("S2MSI", config = test_config(s2CloudMask = mask, maskSnow = snow))(ee$Image("a")))
    expect_equal(grepl("SCL", graph), snow)
  }
})

test_that("the window before the fire is limited only for composites", {
  local_offline_ee()
  graph <- function(...){
    config <- test_config()
    ee_graph(sev_gee_severity(sev_task_get(test_tasks(config, ...), taskID = 1), ee$FeatureCollection("a/b"), config))
  }
  expect_match(graph(satCode = "MOD", modisProduct = "MOD13Q1"), "Number.min", fixed = TRUE)
  expect_false(grepl("Number.min", graph(), fixed = TRUE))
})
