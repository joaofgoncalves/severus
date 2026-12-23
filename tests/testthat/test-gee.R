# These tests describe calculations without running them: no connection and no quota

test_that("fires are selected with the field names of the dataset", {
  local_offline_ee()
  graph <- ee_graph(sev_fires_filter("a/b", 2024, 10, "ignition", "season", "hectares",
                                     excludeDates = c("{year}-01-01", "1900-01-01")))
  for(x in c("a/b", "ignition", "season", "hectares", "2024-01-01", "1900-01-01")){
    expect_match(graph, x, fixed = TRUE)
  }
})

test_that("a task is described with the settings of the project", {
  local_offline_ee()
  config <- test_config(driveFolder = "my-folder")
  task   <- sev_task_get(test_tasks(config, burntAreaDataset = "Beta"), taskID = 1)
  out    <- capture_export(task, config)

  expect_equal(out$folder, "my-folder")
  expect_equal(out$crs, "EPSG:32755")
  expect_equal(out$scale, 20)
  expect_match(out$description, "^SEV_RBR_NBR_S2MSI_BT2024_R003P003_32755_[0-9]{8}_v03$")

  graph <- ee_graph(out$image)
  expect_match(graph, "projects/p/assets/beta", fixed = TRUE)
  expect_match(graph, "ignition", fixed = TRUE)
  expect_match(graph, "COPERNICUS/S2_SR_HARMONIZED", fixed = TRUE)
})

test_that("every sensor can be described", {
  local_offline_ee()
  config <- test_config()
  for(sat in c("S2MSI", "L5TM", "L7ETM", "L8OLI", "LTH")){
    task <- sev_task_get(test_tasks(config, satCode = sat), taskID = 1)
    expect_gt(nchar(ee_graph(capture_export(task, config)$image)), 1000)
  }
  modis <- sev_task_get(test_tasks(config, satCode = "MOD", modisProduct = "MOD09A1"), taskID = 1)
  expect_equal(capture_export(modis, config)$scale, 500)
})

test_that("missing settings stop a task before anything is submitted", {
  no_asset  <- test_config(datasets = sev_dataset("Alpha", code = "A"))
  no_region <- test_config(region = NULL)
  wide      <- test_config(crs = "auto", region = c(-125, 32, -102, 49))
  first     <- function(config) sev_task_get(test_tasks(config), taskID = 1)

  expect_error(sev_gee_process_task(first(no_asset), no_asset), "no Google Earth Engine asset")
  expect_error(sev_gee_process_task(first(no_region), no_region), "region")
  expect_error(sev_gee_process_task(first(wide), wide), "EPSG code")
})

test_that("metadata records the Earth Engine version in use", {
  local_offline_ee()
  config <- test_config()
  meta   <- sev_meta_build(sev_task_get(test_tasks(config), taskID = 1), config)
  expect_match(meta$Value[meta$Parameter == "CalculationPlatforms"],
               "Earth Engine API [0-9]+[.][0-9]+")
})
