test_that("file names keep the product convention", {
  config <- test_config(projectCode = "ABC", productVersion = "v07")
  task   <- sev_task_get(test_tasks(config, burntAreaDataset = "Beta", postFireRef = 6), taskID = 1)
  expect_equal(sev_task_filename(task, config), "ABC_RBR_NBR_S2MSI_BT2024_R003P006_32755_v07")

  fixed <- sev_task_get(test_tasks(config, preFireType = "fixed"), taskID = 1)
  expect_match(sev_task_filename(fixed, config), "_S003P003_")
})

test_that("small text helpers work", {
  expect_equal(sev_pad_number(c(7, 123, 1234)), c("007", "123", "1234"))
  expect_equal(sev_replace_crs_code("a_32755_b.tif", 32755, 3577), "a_3577_b.tif")
})

test_that("metadata describes the product with the user's details", {
  config <- test_config(projectName = "Fires of S\u00e3o Jo\u00e3o", contactEmail = "me@example.org")
  task   <- sev_task_get(test_tasks(config, burntAreaDataset = "Beta", postFireRef = 6), taskID = 1)
  meta   <- sev_meta_build(task, config)
  value  <- function(x) meta$Value[meta$Parameter == x]

  expect_equal(value("ProjectName"), config$projectName)
  expect_equal(value("ContactEntity"), "")
  expect_equal(value("CoordRefSystem"), "WGS 84 / UTM zone 55S (EPSG:32755)")
  expect_equal(value("BurntAreaDatasetURL"), "https://example.org")
  expect_match(value("CalculationDate"), "UTC$")
  expect_match(value("PostFireRefPeriod"), "91 to 180 days")
  expect_equal(value("VersionNumber"), "v03")
  expect_equal(value("SeverityIndicatorForm"),
               "RBR = (NBR_prefire - NBR_postfire) / (NBR_prefire + 1.001)")
})

test_that("metadata files hold the same content in the three formats", {
  path <- file.path(withr::local_tempdir(), "product.tif")
  meta <- sev_meta_template(test_config(projectName = "S\u00e3o Jo\u00e3o"))
  sev_meta_write(meta, path)

  csv  <- read.csv(paste0(path, ".meta.csv"), fileEncoding = "UTF-8", na.strings = NULL)
  json <- jsonlite::fromJSON(paste0(path, ".meta.json"))
  expect_equal(csv, meta)
  expect_equal(json, meta)
  expect_match(readLines(paste0(path, ".meta.txt"), encoding = "UTF-8")[4], "S\u00e3o Jo\u00e3o")
})

test_that("every index and satellite has a name and formula", {
  vals <- sev_task_values()
  for(x in vals$baseIndex) expect_type(sev_index_name(x), "character")
  for(x in vals$baseIndex) expect_type(sev_index_formula(x, "S2MSI"), "character")
  for(x in c(vals$satCode, "L9OLI")) expect_type(sev_sat_name(x), "character")
})

test_that("zeros become no-data", {
  path <- withr::local_tempfile(fileext = ".tif")
  r <- terra::rast(nrows = 2, ncols = 2, xmin = 0, xmax = 60, ymin = 0, ymax = 60,
                   crs = "EPSG:32755", vals = c(0, 5, -3, 0))
  terra::writeRaster(r, path, datatype = "INT4S")

  sev_raster_zeros_to_na(path, datatype = "INT4S")
  expect_equal(terra::values(terra::rast(path))[, 1], c(NA, 5, -3, NA))
})

test_that("products can be projected to any coordinate system", {
  dir  <- withr::local_tempdir()
  path <- file.path(dir, "SEV_RBR_32755_v03.tif")
  r <- terra::rast(terra::ext(500000, 500600, 6000000, 6000600), resolution = 30,
                   crs = "EPSG:32755", vals = 1:400)
  terra::writeRaster(r, path, datatype = "INT4S")

  out <- sev_project(path, crs = 3577, method = "near", datatype = "INT4S")
  expect_true(file.exists(file.path(dir, "SEV_RBR_3577_v03.tif")))
  expect_equal(terra::crs(out, describe = TRUE)$code, "3577")
  expect_true(all(stats::na.omit(terra::values(out)) %in% 1:400))
  expect_equal(terra::values(terra::rast(path))[, 1], 1:400)

  # A name without the code would overwrite the original
  plain <- file.path(dir, "plain.tif")
  file.copy(path, plain)
  expect_error(sev_project(plain, crs = 3577), "outPath")
})
