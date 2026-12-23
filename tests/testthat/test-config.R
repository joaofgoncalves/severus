test_that("settings have no fixed region, account or dataset", {
  config <- sev_config()
  expect_null(config$region)
  expect_null(config$geeProject)
  expect_length(config$datasets, 0)
  expect_equal(config$crs, "auto")
})

test_that("invalid settings are refused", {
  expect_error(sev_config(projectCode = "A_B"), "projectCode")
  expect_error(sev_config(productVersion = "v 3"), "productVersion")
  expect_error(sev_config(fireYearStart = 13), "1 to 12")
  expect_error(sev_config(eecuQuota = -5), "positive")
  expect_error(sev_config(crs = 999999), "Unknown EPSG")
  expect_error(sev_config(region = c(10, 5, 11, 4)), "no area")
  expect_error(sev_config(region = c(500000, 4000000, 600000, 4100000)), "degrees")
  expect_error(sev_config(datasets = list(1)), "sev_dataset")
})

test_that("dataset names and codes cannot be repeated or break file names", {
  a <- sev_dataset("Alpha", code = "A")
  expect_error(sev_config(datasets = list(a, a)), "own name")
  expect_error(sev_config(datasets = list(a, sev_dataset("Other", code = "A"))), "own code")
  expect_error(sev_dataset("Alpha", code = "A1"), "letters only")
})

test_that("settings survive being saved and read back", {
  path   <- withr::local_tempfile(fileext = ".yml")
  config <- test_config(fireYearStart = 7, eecuQuota = 150,
                        contactAddress = "Rua S\u00e3o Jo\u00e3o, 1")

  sev_config_write(config, path)
  expect_equal(sev_config_read(path), config)

  expect_error(sev_config_write(config, path), "already exists")
  cat("notASetting: 1\n", file = path, append = TRUE)
  expect_error(sev_config_read(path), "notASetting")
})

test_that("settings with repeated datasets are never saved, and the error says how to correct them", {
  path   <- withr::local_tempfile(fileext = ".yml")
  config <- sev_config(datasets = sev_dataset("Alpha", code = "A"))
  config$datasets$Beta <- sev_dataset("Beta", code = "A")
  expect_error(sev_config_write(config, path), "Alpha and Beta have the code A")
  expect_false(file.exists(path))

  writeLines(c("datasets:", "- {name: Alpha, code: A}", "- {name: Beta, code: A}"), path)
  expect_error(sev_config_read(path), "Open its folder in sev_app")
  writeLines("fireYearStart: 13", path)
  expect_error(sev_config_read(path), "cannot be used.*1 to 12.*Correct the file")
})

test_that("active settings can be changed and restored", {
  old <- sev_config_set(sev_config(projectCode = "ABC"))
  withr::defer(sev_config_set(old))
  expect_equal(sev_config_get()$projectCode, "ABC")
  expect_error(sev_config_set(list()), "sev_config")
})

test_that("the setup check reports what is missing", {
  local_mocked_bindings(sev_python_status = function() {
    list(python = TRUE, python_path = "C:/a {b}/python", ee = FALSE,
         ee_version = NA, login = FALSE)
  })
  out <- sev_setup(sev_config(projectDir = "no-such-folder"), quiet = TRUE)
  expect_true(out$ok[out$check == "Python"])
  expect_false(out$ok[out$check == "Earth Engine login"])
  expect_false(out$ok[out$check == "Project folder"])

  # Paths with braces must not break the printed messages
  expect_message(sev_setup(sev_config()), "Python")
})

test_that("the setup check looks at the storage in use", {
  local_mocked_bindings(sev_python_status = function() list(python = TRUE, python_path = "python", ee = TRUE, ee_version = "1", login = TRUE),
                        sev_has_package = function(x) x != "googledrive")
  drive <- sev_setup(sev_config(), quiet = TRUE)
  expect_false(drive$ok[drive$check == "Google Drive support"])
  cloud <- sev_setup(sev_config(storage = "gcs", bucket = "my-bucket"), quiet = TRUE)
  expect_true(cloud$ok[cloud$check == "Google Cloud Storage"])
  expect_false("Google Drive support" %in% cloud$check)
})

test_that("logins saved by rgee are listed, and an unknown name is reported", {
  dir <- withr::local_tempdir()
  for(nm in c("work", "home", "empty")) dir.create(file.path(dir, nm))
  file.create(file.path(dir, c("work", "home"), "credentials"), file.path(dir, "work", "abc123_some_one@example.com"))
  logins <- sev_saved_logins(dir)
  expect_equal(logins[order(logins$name), ], data.frame(name = c("home", "work"), email = c("", "some_one@example.com")), ignore_attr = TRUE)
  expect_null(sev_saved_logins(file.path(dir, "no-such-folder")))

  local_mocked_bindings(sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE, logins = logins),
                        .package = "severus")
  row <- function(user) subset(sev_setup(sev_config(geeUser = user), quiet = TRUE), check == "Earth Engine login")
  expect_true(row("work")$ok)
  expect_true(row(NULL)$ok)
  expect_false(row("wrok")$ok)
  expect_match(row("wrok")$detail, "no saved login with the name 'wrok'. Saved: ")
  expect_false(any(grepl("example.com", sev_setup(sev_config(geeUser = "work"), quiet = TRUE)$detail)))
})

test_that("the Python installed by rgee::ee_install() is found", {
  seen <- NULL
  local_mocked_bindings(py_discover_config = function(...){ seen <<- Sys.getenv("RETICULATE_PYTHON"); stop("not found") }, .package = "reticulate")
  withr::local_envvar(RETICULATE_PYTHON = NA, EARTHENGINE_PYTHON = "/from/rgee/python")
  expect_false(sev_python_status()$python)
  expect_equal(seen, "/from/rgee/python")
})
