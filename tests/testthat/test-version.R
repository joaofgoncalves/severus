test_that("version numbers follow the rules, in any usual form", {
  value <- function(...) unlist(sev_config(...)[c("productVersion", "productVersionFull")], use.names = FALSE)
  expect_equal(value(), c("v03", "v3.0.0"))
  for(v in list(4, "4", "v4", "V04", "v04")) expect_equal(value(productVersion = v), c("v04", "v4.0.0"))
  expect_equal(value(productVersion = "v12", productVersionFull = "12.1.3"), c("v12", "v12.1.3"))

  for(v in list("v00", "v3.1.0", "v 3", "three", "v100", 4.5, NA, "")) expect_error(sev_config(productVersion = v), "productVersion")
  for(v in c("v3", "v3.1", "3.1.0-beta")) expect_error(sev_config(productVersionFull = v), "major.minor.patch")
  expect_error(sev_config(productVersion = "v04", productVersionFull = "v3.1.0"), "does not start with")
})

test_that("a version is compared with those of the project", {
  dir   <- withr::local_tempdir()
  check <- function(v) sev_version_check(sev_config(productVersion = v, projectDir = dir))
  expect_true(check(7)$ok)
  expect_match(check(7)$message, "no other products")
  expect_false(file.exists(file.path(dir, "severus.sqlite")))   # only looks

  dir.create(file.path(dir, "products"))
  file.create(file.path(dir, "products", c("SEV_RBR_NBR_L8OLI_A2019_R003P003_32755_20261223_v02.tif", "SEV_RBR_NBR_L8OLI_A2019_R003P003_32755_20261223_v04.tif",
                                           "SEV_RBR_NBR_L8OLI_A2019_R003P003_32755_20261223_v04_J3.tif", "SEV_RBR_NBR_L8OLI_A2019_R003P003_32755_20261223_v09.tif.meta.csv", "other_v08.tif")))
  expect_equal(check(4)$known, c(v02 = 1L, v04 = 2L))
  expect_equal(check(4)$following, "v05")
  expect_equal(vapply(c(2, 3, 4, 5, 6), function(v) check(v)$ok, TRUE), c(FALSE, FALSE, TRUE, TRUE, FALSE))
  expect_match(check(6)$message, "next one should be v05, not v06")
  expect_match(check(2)$message, "newer version, v04. Use v02 only to complete the 1 file")
  expect_match(check(3)$message, "no files of v03")
})

test_that("a new version gives new jobs, and jobs that exist keep theirs", {
  config <- test_config(projectDir = withr::local_tempdir())
  tasks  <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = names(config$datasets)[1],
                              referenceYear = 2019, postFireRef = 3, config = config)
  suppressMessages(sev_job_add(tasks, config = config))
  expect_equal(names(sev_version_check(config)$known), "v03")

  change <- function(v) sev_config(projectCode = config$projectCode, datasets = unname(config$datasets), crs = config$crs, region = config$region,
                                   projectDir = config$projectDir, productVersion = v)
  expect_no_match(cli::cli_fmt(sev_job_add(tasks, config = change(4))), "should be")
  expect_match(paste(cli::cli_fmt(sev_job_add(tasks, config = change(6))), collapse = " "), "should be v05")
  jobs <- sev_db(config, function(con) sev_db_get(con, "SELECT * FROM jobs"))
  expect_equal(vapply(seq_len(nrow(jobs)), function(i) sev_job_config(as.list(jobs[i, ]), config)$productVersion, ""), c("v03", "v04", "v06"))
})
