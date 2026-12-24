skip_if_not_installed("shiny")
skip_if_not_installed("bslib")
skip_if_not_installed("DT")
skip_if_not_installed("leaflet")

local_mocked_bindings(sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE, logins = NULL))

# Each test starts with an empty list
own_list <- function(env = parent.frame()) withr::local_envvar(R_USER_CONFIG_DIR = withr::local_tempdir(.local_envir = env), .local_envir = env)

tmp_folder <- function(env = parent.frame()) normalizePath(withr::local_tempdir(.local_envir = env), winslash = "/")

new_project <- function(dir, ...){
  dir.create(dir, showWarnings = FALSE)
  sev_config_write(sev_config(projectDir = dir, ...), file.path(dir, "severus.yml"))
  dir
}


test_that("recent projects are kept, with the last one first", {
  own_list()
  top <- tmp_folder()
  expect_equal(nrow(sev_recent()), 0)
  expect_null(sev_recent_page(sev_recent()))

  for(nm in c("one", "two", "Jo\u00e3o e os fogos")) dir.create(file.path(top, nm))
  sev_recent_add(file.path(top, "one"), as.POSIXct("2026-12-01 10:00:00"))
  sev_recent_add(file.path(top, "Jo\u00e3o e os fogos"), as.POSIXct("2026-12-02 10:00:00"))
  sev_recent_add(file.path(top, "two"), as.POSIXct("2026-12-03 10:00:00"))
  expect_equal(basename(sev_recent()$folder), c("two", "Jo\u00e3o e os fogos", "one"))

  # Opened again: once in the list, with the new time
  sev_recent_add(paste0(file.path(top, "one"), "/"), as.POSIXct("2026-12-04 10:00:00"))
  expect_equal(basename(sev_recent()$folder), c("one", "two", "Jo\u00e3o e os fogos"))
  expect_equal(sev_recent()$opened[1], "2026-12-04 10:00:00")
  if(.Platform$OS.type == "windows"){
    sev_recent_add(toupper(file.path(top, "one")))
    expect_equal(nrow(sev_recent()), 3)
  }

  # Taking it out of the list does not change the folder
  sev_recent_remove(file.path(top, "two"))
  expect_false("two" %in% basename(sev_recent()$folder))
  expect_true(dir.exists(file.path(top, "two")))

  for(i in 1:20) sev_recent_add(file.path(top, paste0("p", i)))
  expect_equal(nrow(sev_recent()), SEV_RECENT_MOST)
  expect_equal(basename(sev_recent()$folder[1]), "p20")
})


test_that("a problem with the list of recent projects is never an error", {
  own_list()
  dir.create(dirname(sev_recent_file()), recursive = TRUE)
  writeLines(c("not a project", "2026-12-04 10:00:00\tD:/x", "", "\t"), sev_recent_file())
  expect_equal(sev_recent(), data.frame(folder = "D:/x", opened = "2026-12-04 10:00:00"))

  # The settings folder cannot be made, because there is a file with its name
  file <- withr::local_tempfile(lines = "a")
  withr::local_envvar(R_USER_CONFIG_DIR = file)
  expect_silent(sev_recent_add(tempdir()))
  expect_silent(expect_equal(nrow(sev_recent()), 0))
})


test_that("the time of a project is easy to read", {
  now <- as.POSIXct("2026-12-24 01:00:00")
  expect_equal(sev_app_when("2026-12-24 00:10:00", now), "today at 00:10")
  expect_equal(sev_app_when("2026-12-23 18:05:00", now), "yesterday at 18:05")
  expect_equal(sev_app_when("2026-12-05 18:05:00", now), "5 December 2026")
  expect_equal(sev_app_when("what", now), "")
})


test_that("a project is described without changing it", {
  config <- job_config()
  dir    <- config$projectDir
  expect_null(sev_browse_about(dir))
  sev_config_write(config, file.path(dir, "severus.yml"))
  expect_equal(sev_browse_about(dir)$jobs, "no jobs")

  sev_job_add(job_tasks(config), config = config)
  sev_db(config, function(con) sev_db_set(con, "jobs", 1, status = "failed"))
  before <- tools::md5sum(list.files(dir, full.names = TRUE))
  about  <- sev_browse_about(dir)
  expect_equal(tools::md5sum(list.files(dir, full.names = TRUE)), before)
  expect_equal(about$datasets, paste(vapply(config$datasets, function(d) d$name, ""), collapse = ", "))
  expect_match(about$jobs, "1 failed")
  expect_false(about$running)
  sev_db(config, function(con) sev_db_set(con, "jobs", 1, status = "running"))
  expect_match(sev_browse_about(dir)$jobs, "1 not finished")
  local_mocked_bindings(sev_job_running = function(...) TRUE)
  expect_match(sev_browse_about(dir)$jobs, "1 running")
  expect_true(sev_browse_about(dir)$running)

  # Jobs that cannot be read are not the same as no jobs
  writeLines("not a database", file.path(dir, "severus.sqlite"))
  expect_match(sev_browse_about(dir)$jobs, "cannot be read")
  writeLines("a: [", file.path(dir, "severus.yml"))
  expect_equal(sev_browse_about(dir)$datasets, "No burned areas yet")
})


test_that("the window shows projects, the way to the folder and what will happen", {
  top <- tmp_folder()
  a   <- new_project(file.path(top, "a"))
  dir.create(file.path(top, "b"))
  recent <- data.frame(folder = file.path(top, c("a", "gone")), opened = "2026-12-04 10:00:00")

  page <- as.character(sev_recent_page(recent, current = a))
  expect_match(page, "Open now")
  expect_match(page, "Not found")
  expect_equal(lengths(regmatches(page, gregexpr(" disabled", page))), 2)   # it is open, and it does not exist
  expect_no_match(as.character(sev_recent_page(recent[1, ])), " disabled")

  expect_equal(names(sev_browse_crumbs("D:/a/b")), if(.Platform$OS.type == "windows") c("D:", "a", "b") else names(sev_browse_crumbs("D:/a/b")))
  expect_equal(unname(utils::tail(sev_browse_crumbs(a), 2)), c(top, a))
  expect_true(all(dir.exists(sev_browse_crumbs(a))))

  page <- as.character(sev_browse_page(top, FALSE, c(Home = top)))
  expect_equal(lengths(regmatches(page, gregexpr(">Project<", page))), 1)
  expect_match(page, "no project here")
  expect_no_match(page, "browse-find")
  expect_match(as.character(sev_browse_page(a, FALSE, c(Home = top))), "has a project")
  expect_match(as.character(sev_browse_page(a, FALSE, c(Home = top), current = a)), "open now")

  # A disk has nothing above it
  disk <- unname(sev_browse_crumbs(top)[1])
  expect_match(as.character(sev_browse_page(disk, FALSE, c(Home = top))), "disabled[^>]*>Up one folder")
  expect_match(as.character(sev_browse_note(disk)), "whole disk")

  # Many folders can be filtered
  for(i in 1:13) dir.create(file.path(top, "b", i))
  expect_match(as.character(sev_browse_page(file.path(top, "b"), FALSE, c(Home = top))), "Find in this folder (13 folders)", fixed = TRUE)
})


test_that("a recent project opens with one click", {
  own_list()
  top    <- tmp_folder()
  config <- sev_config(projectDir = file.path(top, "one"))
  two    <- new_project(file.path(top, "two"), projectCode = "XYZ")
  dir.create(config$projectDir)
  sev_recent_add(two)
  kept  <- NULL
  state <- new.env()

  shiny::testServer(sev_app_server(config, function(x) kept <<- x, state), {
    session$setInputs(projectDir = config$projectDir)
    session$setInputs(browseProject = 1)
    expect_match(output$recent$html, "two")
    expect_match(output$browser$html, "no project here")

    # The folder was deleted meanwhile
    session$setInputs(recentOpen = file.path(top, "gone"))
    expect_null(kept)

    session$setInputs(recentOpen = two)
    expect_equal(kept$projectCode, "XYZ")
    expect_equal(kept$projectDir, two)
    expect_equal(state$said, c("two is open", "No burned areas yet; no jobs."))

    session$setInputs(browseProject = 2)
    expect_match(output$recent$html, "Open now")
    session$setInputs(recentForget = two)
    expect_null(output$recent$html)
    expect_true(file.exists(file.path(two, "severus.yml")))
  })
})


test_that("the window also opens when there is no folder in the page, and saving adds the project", {
  own_list()
  config <- sev_config(projectDir = file.path(tmp_folder(), "new"))
  shiny::testServer(sev_app_server(config), {
    session$setInputs(projectDir = "", browseProject = 1)
    expect_false(is.null(now$browse))
    expect_equal(nrow(sev_recent()), 0)
    session$setInputs(projectDir = config$projectDir, geeProject = "my-project", geeUser = "", eecuQuota = 1000, xmin = NA, ymin = NA, xmax = NA, ymax = NA, crs = "32755",
                      fireYearStart = "7", s2ClearScore = 0.7, maskSnow = TRUE, projectCode = "ABC", storage = "drive", driveFolder = "here", bucket = "", saveConfig = 1)
    expect_equal(sev_recent()$folder, normalizePath(config$projectDir, winslash = "/"))
  })
})
