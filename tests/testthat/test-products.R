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

test_that("metadata has all the settings that change the values", {
  value <- function(config, ..., dataset = "Beta"){
    meta <- sev_meta_build(sev_task_get(test_tasks(config, burntAreaDataset = dataset, ...), taskID = 1), config)
    stats::setNames(meta$Value, meta$Parameter)
  }
  a <- value(test_config())
  expect_equal(a[["Region"]], "West 147, south -38, east 150, north -35")
  expect_equal(a[["FireYear"]], "January to December")
  expect_match(a[["IgnitionDates"]], "Field ignition, read as year-month-day; left out .*[{]year[}]-01-01 00:00:00")
  expect_match(a[["OverlappingFires"]], "most recent")
  expect_equal(a[["SatColVersion"]], "COPERNICUS/S2_SR_HARMONIZED")
  expect_equal(a[["ControlArea"]], "")

  b <- value(test_config(region = NULL, fireYearStart = 7, maskSnow = TRUE, maskDilated = FALSE), satCode = "L8OLI", dataset = "Alpha")
  expect_equal(b[["Region"]], "Not limited")
  expect_equal(b[["FireYear"]], "July to June of the next year")
  expect_match(b[["CloudMaskMethod"]], "next to clouds kept; snow removed")
  expect_match(value(test_config(), satCode = "L8OLI")[["CloudMaskMethod"]], "snow not removed")

  # Merged satellites have the collections of those years
  expect_equal(value(test_config(), satCode = "LTH", referenceYear = 2018)[["SatColVersion"]],
               "LANDSAT/LE07/C02/T1_L2; LANDSAT/LC08/C02/T1_L2")
  expect_equal(value(test_config(), satCode = "MOD", modisProduct = "MOD09A1", referenceYear = 2020)[["SatColVersion"]], "MODIS/061/MOD09A1")
})

test_that("the collections of the metadata are those of the calculation", {
  local_offline_ee()
  for(i in seq_len(nrow(sev_sensors()))){
    s <- sev_sensors()[i, ]
    for(member in sev_sensor_members(s$satCode)) for(level in if(member %in% c("MOD", "MYD") || !is.null(sev_sensor_data(member))) "L2A" else c("L2A", "L1C")){
      graph <- ee_graph(sev_gee_collection(member, level, s$modisProduct))
      expect_match(graph, paste0('"', sev_collection_id(member, level, s$modisProduct), '"'), fixed = TRUE)
    }
  }
})

test_that("extra layers and old files have the metadata of this version", {
  config <- test_config()
  meta   <- sev_meta_build(sev_task_get(test_tasks(config), taskID = 1), config)
  value  <- function(m, x) m$Value[m$Parameter == x]
  days   <- sev_meta_layer(meta, "DATE", "NBR")
  expect_match(value(days, "ProductName"), "Ignition date")
  expect_equal(value(days, "SeverityIndicator"), "N/A")
  expect_match(value(days, "ScaleFactor"), "None")
  expect_equal(value(days, "CloudMaskMethod"), value(meta, "CloudMaskMethod"))
  expect_equal(value(sev_meta_layer(meta, "PRE", "NBR"), "ProductName"), "NBR before the fire")
  expect_equal(value(sev_meta_layer(meta, "PRE", "NBR"), "ScaleFactor"), value(meta, "ScaleFactor"))
  expect_equal(sev_meta_layer(meta, "RBR", "NBR"), meta)

  old <- rbind(meta[!(meta$Parameter %in% c("Region", "ControlArea")), ], data.frame(Parameter = "Mine", Value = "42"))
  new <- sev_meta_current(old, config)
  expect_equal(new$Parameter, c(meta$Parameter, "Mine"))
  expect_equal(value(new, "CloudMaskMethod"), value(meta, "CloudMaskMethod"))
  expect_equal(value(new, "Region"), "")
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

test_that("project and contact details are written in products that exist", {
  dir   <- withr::local_tempdir()
  file  <- file.path(dir, c("products/a.tif", "products/b.tif", "monitor/1/c.tif"))
  for(d in unique(dirname(file))) dir.create(d, recursive = TRUE)
  first <- sev_meta_fill(sev_meta_template(sev_config(contactAddress = "Old street")), list(ReferenceYear = 2019, BaseIndex = "NA"))
  for(f in file) sev_meta_write(first, f)
  writeLines("other,columns", file.path(dir, "products", "d.tif.meta.csv"))   # not from this package

  expect_error(sev_meta_update(config = sev_config(projectDir = dir)), "no project or contact details")
  config <- sev_config(projectDir = dir, projectName = "Fires of S\u00e3o Jo\u00e3o", contactEmail = "me@example.org")
  expect_setequal(sev_meta_different(config), file)
  expect_equal(sev_meta_update(file[1], config = config), file[1])
  expect_setequal(sev_meta_update(config = config), file[2:3])
  expect_length(sev_meta_update(config = config), 0)

  new   <- sev_meta_fill(first, list(ProjectName = config$projectName, ContactEmail = "me@example.org"))
  for(f in file){
    expect_equal(sev_meta_read(f), new)   # the address stays
    expect_equal(jsonlite::fromJSON(paste0(f, ".meta.json")), new)
    expect_match(paste(readLines(paste0(f, ".meta.txt"), encoding = "UTF-8"), collapse = "\n"), "Fires of S\u00e3o Jo\u00e3o")
  }
  expect_equal(readLines(file.path(dir, "products", "d.tif.meta.csv")), "other,columns")

  # Fields are only made empty when asked
  sev_meta_update(empty = TRUE, config = config)
  value <- function(x) new$Value[match(x, new$Parameter)]
  new   <- sev_meta_read(file[1])
  expect_equal(value(c("ProjectName", "ContactAddress", "ContactEmail")), c(config$projectName, "", "me@example.org"))
  expect_equal(value("BaseIndex"), "NA")
  expect_error(sev_meta_update(file.path(dir, "nothing.tif"), config = config), "no metadata file")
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

  # Projections without an EPSG code
  equal <- "+proj=laea +lat_0=-36 +lon_0=147 +datum=WGS84 +units=m"
  expect_match(terra::crs(sev_project(path, crs = equal, writeData = FALSE), proj = TRUE), "+proj=laea +lat_0=-36", fixed = TRUE)
  expect_error(sev_project(path, crs = equal), "outPath")
  new <- file.path(dir, "equal.tif")
  sev_project(path, crs = equal, outPath = new)
  expect_true(file.exists(new))
})
