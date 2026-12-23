first <- function(...) sev_task_get(test_tasks(...), taskID = 1)

test_that("windows are counted from each ignition date, one year apart", {
  w <- sev_window_dates(first(referenceYear = 2019, postFireRef = 3), "2019-08-20")
  expect_equal(w$post, as.Date("2019-08-20") + c(1, 90))
  expect_equal(w$pre, as.Date(c("2018-08-21", "2018-11-18")))

  # Two fires get the same number of days after fire
  a <- sev_window_dates(first(postFireRef = 12), "2024-02-03")
  b <- sev_window_dates(first(postFireRef = 12), "2024-12-26")
  expect_equal(a$post - as.Date("2024-02-03"), b$post - as.Date("2024-12-26"))
})

test_that("the pre-fire window is before the fire for any number of months", {
  days <- as.Date("2023-01-01") + 0:800
  for(post in c(3, 12, 13, 15, 24, 26, 36, 60)){
    task <- first(postFireRef = post)
    pre  <- lapply(days, function(d) sev_window_dates(task, d)$pre)
    expect_true(all(mapply(function(p, d) p[2] <= d, pre, days)))
  }
})

test_that("a fixed pre-fire window has its length in months", {
  w <- sev_window_dates(first(preFireType = "fixed", preFireRef = 3, postFireRef = 6), "2020-05-10")
  expect_equal(as.numeric(diff(w$pre)), 90)
  expect_equal(w$pre[2], as.Date("2020-05-10"))
})

test_that("tasks without images or bands are refused", {
  config <- test_config()
  check  <- function(..., today = as.Date("2026-12-23")) sev_task_check(first(...), config, today = today)

  expect_true(check(referenceYear = 2023)$ok)
  expect_false(check(satCode = "L9OLI", referenceYear = 2015)$ok)
  expect_false(check(satCode = "L7ETM", referenceYear = 2025)$ok)
  expect_match(check(satCode = "MOD", modisProduct = "MOD13Q1", baseIndex = "MIRBI")$problems, "bands")
  expect_match(check(satCode = "LTH", referenceYear = 1984)$warnings, "no data")
})

test_that("open time windows are reported, using the date of the last fire", {
  config <- test_config()
  task   <- first(referenceYear = 2026, postFireRef = 3)
  all    <- sev_task_check(task, config, today = as.Date("2026-12-23"))
  early  <- sev_task_check(task, config, fireDates = c("2026-02-01", "2026-06-15"),
                           today = as.Date("2026-12-23"))
  expect_true(all$ok)
  expect_match(all$warnings, "not complete until 2027-04-05")
  expect_length(early$warnings, 0)
  expect_equal(early$completeOn, as.Date("2026-06-15") + 95)
})

test_that("only indices and satellites that can be calculated are offered", {
  values <- sev_task_values(test_config())
  expect_true("L9OLI" %in% values$satCode)
  expect_false(any(c("L8TIRS", "MCD") %in% values$satCode))
  for(index in values$baseIndex){
    expect_true(is.function(sev_get_index_fun(index, "S2MSI")))
  }
})

test_that("metadata describes the method that was used", {
  config <- test_config(s2ClearScore = 0.7, maskSnow = TRUE)
  meta   <- function(...) {
    m <- sev_meta_build(first(config = config, ...), config)
    stats::setNames(as.list(m$Value), m$Parameter)
  }
  s2 <- meta(postFireRef = 15)
  expect_match(s2$CloudMaskMethod, "Cloud Score.*0.7.*snow")
  expect_match(s2$PreFireType, "2 year")
  expect_equal(s2$OtherCorrections, "None")
  lth <- meta(satCode = "LTH")
  expect_match(lth$CloudMaskMethod, "next to clouds")
  expect_match(lth$OtherCorrections, "Gaps.*Roy")
})


## New satellites and indices ----

test_that("every satellite can be calculated, with bands that exist in its images", {
  local_offline_ee()
  sensors <- sev_sensors()
  bands   <- strsplit(sensors$bands, " ")
  expect_true(all(unlist(bands) %in% SEV_BANDS))
  expect_true(all(unique(sensors$satCode) %in% names(SEV_EECU_RATE)))

  for(i in seq_len(nrow(sensors))) for(member in sev_sensor_members(sensors$satCode[i])){
    modis <- if(!is.na(sensors$modisProduct[i])) sensors$modisProduct[i]
    s     <- sev_gee_sensor(member, "L2A", modis, "NBR", config = test_config())
    graph <- ee_graph(s$images)
    for(b in bands[[i]]) expect_match(graph, paste0("\"", b, "\""), fixed = TRUE, info = paste(member, b))
    expect_type(ee_graph(s$images$map(ee_utils_pyfunc(s$steps[[1]]))), "character")
  }
})

test_that("bands of VIIRS are chosen by wavelength, not by name", {
  bands <- sev_sensor_data("VNP13A1")$bands
  expect_equal(bands[["SWIR2"]], "SWIR3_reflectance")
  expect_equal(bands[["SWIR1"]], "SWIR2_reflectance")
  expect_equal(sev_sensor_data("HLSS30")$bands[["NIR"]], "B8A")
})

test_that("joined satellites use those with images at the time", {
  expect_equal(sev_sensor_members("HLS", as.Date("2014-01-01"), as.Date("2015-01-01")), "HLSL30")
  expect_equal(sev_sensor_members("HLS", as.Date("2019-01-01"), as.Date("2020-01-01")), c("HLSL30", "HLSS30"))
  expect_equal(sev_sensor_members("VIIRS", as.Date("2019-01-01"), as.Date("2020-01-01")), "VNP13A1")
})

test_that("masks of HLS follow the settings", {
  local_offline_ee()
  value <- function(...){
    fun <- sev_get_mask_fun("HLSL30", config = test_config(...))
    g   <- ee_graph(fun(ee$Image("NASA/HLS/HLSL30/v002/a")$rename("QA")))
    c(cloud = 10, dilated = 14, snow = 26, all = 30)[vapply(c(10, 14, 26, 30), function(x) grepl(sprintf("constantValue\": ?%d[^0-9]", x), g), logical(1))]
  }
  expect_named(value(), "dilated")
  expect_named(value(maskDilated = FALSE), "cloud")
  expect_named(value(maskSnow = TRUE), "all")
})

test_that("checks know what the new satellites cannot do", {
  config <- test_config()
  check  <- function(...) sev_task_check(first(...), config, today = as.Date("2026-12-23"))
  expect_true(check(satCode = "HLS", referenceYear = 2020)$ok)
  expect_true(check(satCode = "VIIRS", referenceYear = 2020)$ok)
  expect_match(check(satCode = "HLS", procLevel = "L1C", referenceYear = 2020)$problems, "surface reflectance")
  expect_match(check(satCode = "VIIRS", baseIndex = "TCTB", referenceYear = 2020)$problems[1], "not available")
  expect_false(check(satCode = "HLSS30", referenceYear = 2014)$ok)
})

# The formula in the metadata must be the one that was calculated
test_that("formulas in the metadata are the ones of the calculation", {
  local_offline_ee()
  bands <- stats::setNames(c(0.03, 0.05, 0.07, 0.09, 0.12, 0.2, 0.25, 0.27, 0.3, 0.31, 0.22, 0.13), SEV_BANDS)
  names <- c(as.list(bands), stats::setNames(as.list(bands), toupper(SEV_BANDS)), L = 0.5)

  for(sat in c("S2MSI", "L5TM", "L7ETM", "L8OLI", "HLSS30", "MOD", "VNP13A1")) for(index in SEV_INDICES){
    fun <- tryCatch(sev_get_index_fun(index, sat, "MOD09A1", test_config()), error = function(e) NULL)
    if(is.null(fun)) next
    graph <- jsonlite::fromJSON(ee_graph(fun(ee$Image(1)$rename("x"))), simplifyVector = FALSE)
    text  <- unlist(graph)
    calc  <- unname(text[grepl("NIR|SWIR", text) & grepl("[*/+-]", text)])
    if(length(calc) == 0) next                       # normalizedDifference
    meta  <- sub(";.*", "", sev_index_formula(index, sat, test_config()))
    expect_equal(sev_formula_value(meta, names), sev_formula_value(calc[1], names), info = paste(sat, index))
  }
})

test_that("Landsat 5 and 7 joined with Landsat 8 use its tasseled cap", {
  local_offline_ee()
  g <- function(harmonize) ee_graph(sev_gee_sensor("L5TM", "L2A", NULL, "TCTG", harmonize, test_config())$steps[[if(harmonize) 4 else 3]](ee$Image(1)))
  expect_match(g(TRUE), "BLUE * -0.2941", fixed = TRUE)
  expect_match(g(FALSE), "BLUE * -0.1603", fixed = TRUE)
})


test_that("an index of the user is checked and calculated", {
  local_offline_ee()
  mine <- sev_index("NBRT", "(NIR - 1.5e0 * SWIR2 ** 2) / (NIR + pow(SWIR2, 2))", "My index")
  expect_error(sev_index("NBR", "NIR / Red"), "already has")
  expect_error(sev_index("my_index", "NIR / Red"), "capital letters")
  expect_error(sev_index("X", "NIR / RED"), "Unknown band.*RED")
  expect_error(sev_index("X", "NIR / (Red"), "cannot be calculated")
  expect_error(sev_index("X", "system(NIR)"), "Unknown")
  expect_error(sev_index("X", "1 + 2"), "no bands")

  config <- test_config(indices = mine)
  expect_true("NBRT" %in% sev_task_values(config)$baseIndex)
  expect_equal(sev_index_name("NBRT", config), "My index")
  graph <- ee_graph(sev_get_index_fun("NBRT", "S2MSI", config = config)(ee$Image("a")))
  expect_match(graph, "1.5e0 * SWIR2 ** 2", fixed = TRUE)

  # Bands are checked for each satellite
  config <- test_config(indices = sev_index("REI", "RE1 / Red"))
  task   <- function(sat) sev_task_get(test_tasks(config, satCode = sat, baseIndex = "REI", referenceYear = 2020), taskID = 1)
  expect_true(sev_task_check(task("S2MSI"), config)$ok)
  expect_match(sev_task_check(task("L8OLI"), config)$problems, "does not have the bands for REI: RE1")
})

test_that("an index of the user is kept in the settings file and in the job", {
  path   <- withr::local_tempfile(fileext = ".yml")
  config <- job_config(indices = list(sev_index("AAA", "NIR / Red"), sev_index("BBB", "NIR / Green")))
  sev_config_write(config, path)
  expect_equal(sev_config_read(path)$indices, config$indices)

  sev_job_add(job_tasks(config, baseIndex = "AAA"), config = config)
  other <- job_config(projectDir = config$projectDir, indices = sev_index("AAA", "Red / NIR"))
  job   <- sev_db(other, function(con) sev_db_get(con, "SELECT * FROM jobs"))
  expect_equal(sev_job_config(as.list(job), other)$indices$AAA$formula, "NIR / Red")
})

test_that("the post-fire window cannot start before the fire", {
  expect_error(first(preFireRef = 3, postFireRef = 1), "would start before the fire")
  expect_error(first(preFireRef = c(3, 6), postFireRef = c(3, 6)), "would start before the fire")
  task <- first(preFireRef = 3, postFireRef = 3)
  task$postFireRef <- 1
  expect_match(sev_task_check(task, test_config())$problems, "would start before the fire")
})

test_that("composites of the pre-fire window end before the fire", {
  days <- as.Date("2019-01-01") + seq(0, 400, 9)
  for(product in c("MOD09A1", "MOD13Q1")) for(type in c("moving", "fixed")) for(post in c(3, 12, 24)){
    task <- first(satCode = "MOD", modisProduct = product, preFireType = type, postFireRef = post)
    end  <- do.call(c, lapply(days, function(d) sev_window_dates(task, d)$pre[2]))
    # The end is not included, and the last image can start on the day before
    expect_true(all(end - 1 + sev_composite_days("MOD", product) - 1 < days))
  }
  # Daily images are not affected, and neither are windows that are far from the fire
  a <- sev_window_dates(first(preFireType = "fixed"), "2019-08-20")
  expect_equal(a$pre[2], as.Date("2019-08-20"))
  b <- sev_window_dates(first(satCode = "MOD", modisProduct = "MOD13Q1", postFireRef = 3), "2019-08-20")
  expect_equal(b$pre[2], sev_window_dates(first(postFireRef = 3), "2019-08-20")$pre[2])
  # The window keeps its length, so it always has an image
  d <- sev_window_dates(first(satCode = "MOD", modisProduct = "MOD13Q1", preFireType = "fixed", preFireRef = 1), "2019-08-20")
  expect_equal(as.numeric(diff(d$pre)), 30)
})

test_that("the MODIS product does not change the tasks of other satellites", {
  tasks <- test_tasks(test_config(), satCode = c("S2MSI", "MOD"), modisProduct = c("MOD09A1", "MOD13Q1"),
                      severityIndicator = "RBR")
  expect_equal(tasks$satCode, c("S2MSI", "MOD", "MOD"))
  expect_equal(tasks$modisProduct, c(NA, "MOD09A1", "MOD13Q1"))
  expect_equal(sev_composite_days("S2MSI", "MOD13Q1"), 1)
})
