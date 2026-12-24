skip_if_not_installed("shiny")
skip_if_not_installed("bslib")

local_mocked_bindings(sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE, logins = NULL))

start <- as.POSIXct("2026-12-23 10:00:00", tz = "UTC")

jobs_table <- function(status, stage = "export", progress = 0, finished = NA){
  data.frame(jobID = seq_along(status), status = status, stage = stage, progress = progress, finished = finished, indicators = "RBR,RDT", error = NA)
}

test_that("each step of the work has its text, and how much is ready", {

  step <- function(...) sev_app_progress(..., started = start)$step
  j    <- jobs_table(c("done", "running", "ready", "done"), progress = c(1, 0.5, 0, 1), finished = c("2026-12-23 10:05:00", NA, NA, "2026-12-22 09:00:00"))
  b    <- data.frame(jobID = 2, status = c("downloaded", "submitted"), geeState = c("COMPLETED", "RUNNING"))

  # The job of yesterday does not count
  x <- sev_app_progress(j, b, start)
  expect_equal(x$step, "Google Earth Engine is calculating")
  expect_true(x$gee)
  expect_match(as.character(sev_app_run_bar(x$step, gee = x$gee)), "gee-icon.*<svg.*Google Earth Engine is calculating")
  expect_no_match(as.character(sev_app_run_bar("Joining the batches")), "gee-icon")
  expect_match(as.character(sev_app_has_started("Jobs to do: 1.", folder = "D:/my data")), 'sev_app("D:/my data")', fixed = TRUE)
  expect_equal(x$detail, "1 of 3 jobs done, 1 of 2 batches ready")
  expect_equal(x$share, 0.5)

  expect_equal(step(j, b, quiet = TRUE), "Connecting to Google")
  expect_equal(step(j, b, stopping = TRUE), "Stopping after this step")
  b$geeState[2] <- "READY"
  expect_match(step(j, b), "waiting in its queue")
  b$geeState[2] <- NA
  expect_match(step(j, b), "Sent to Google")
  b$status[2] <- "exported"
  expect_equal(step(j, b), "Downloading the files")
  b$status[2] <- "downloaded"
  j$stage[2]  <- "merge"
  expect_equal(step(j, b), "Joining the batches")
  j$stage[2]  <- "metadata"
  expect_equal(step(j, b), "Writing the descriptions")
  expect_equal(step(jobs_table("ready")), "Reading the fires")
  expect_equal(sev_app_progress(NULL)$share, 0)
})

test_that("the time so far is easy to read", {
  expect_equal(sev_app_elapsed(start, start + 30), "less than 1 min")
  expect_equal(sev_app_elapsed(start, start + 12 * 60), "12 min")
  expect_equal(sev_app_elapsed(start, start + 65 * 60), "1 h 05 min")
  expect_equal(sev_app_elapsed(NULL), "")

  log <- withr::local_tempfile(lines = c("Started: 2026-12-23 10:00:00 UTC", "i Batch 1 sent (2 fires)"))
  expect_equal(sev_app_started(log), start)
  expect_equal(sev_app_last_line(log), "Batch 1 sent (2 fires)")
  expect_null(sev_app_started(withr::local_tempfile(lines = "x")))
  expect_null(sev_app_started("nothing.log"))
  expect_null(sev_app_last_line("nothing.log"))
})

test_that("the end says what is ready, what failed and what is left", {

  day <- "2026-12-23 11:00:00"
  r <- sev_app_result(jobs_table(c("done", "done"), finished = day), start)
  expect_equal(r$title, "Finished")
  expect_equal(r$text, "4 products (2 jobs) ready.")
  expect_true(r$products && r$ok)

  r <- sev_app_result(jobs_table(c("done", "failed", "waiting"), finished = c(day, day, NA)), start)
  expect_equal(r$title, "Finished, with problems")
  expect_match(paste(r$text, collapse = " "), "1 job failed.*1 job waiting")

  j <- jobs_table("failed", finished = day)
  j$error <- "Too many fires"
  expect_equal(sev_app_result(j, start)$text, "1 job failed: Too many fires")

  r <- sev_app_result(jobs_table("waiting"), start)
  expect_equal(r$title, "Nothing was calculated")
  expect_false(r$products)

  r <- sev_app_result(jobs_table("ready"), start)
  expect_match(paste(r$text, collapse = " "), "quota")
  r <- sev_app_result(jobs_table("running"), start, stopped = TRUE)
  expect_equal(r$title, "Stopped")
  expect_no_match(paste(r$text, collapse = " "), "quota")

  r <- sev_app_result(jobs_table("ready"), start, failure = "The login has expired")
  expect_equal(r$text[1], "The login has expired")
  expect_match(as.character(sev_app_ended(r)), "See the messages")
})

# The windows that the page opens, in order
watch_windows <- function(env = parent.frame()){
  seen <- new.env()
  seen$title <- character()
  testthat::local_mocked_bindings(showModal = function(ui, ...) seen$title <- c(seen$title, sub('.*<h4 class="modal-title">([^<]*)<.*', "\\1", gsub("\n", "", as.character(ui)))),
                                  .package = "shiny", .env = env)
  seen
}

test_that("a run is seen from the start to the end", {

  config <- job_config()
  fake_google()
  sev_job_add(job_tasks(config), config = config)
  on   <- FALSE
  log  <- sev_background_log(config, "background")
  seen <- watch_windows()
  local_mocked_bindings(
    sev_job_running = function(...) on,
    sev_job_run_background = function(...){ on <<- TRUE; writeLines(paste0("Started: ", sev_now(), " UTC"), log) }, .package = "severus")

  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Plan", maxShare = 90)
    session$elapse(3000)
    expect_null(working())
    session$setInputs(runJobs = 1)
    expect_equal(seen$title, c("Starting", "The work has started"))
    expect_match(output$runBar$html, "Connecting to Google|Reading the fires")
    expect_match(output$runBar$html, "See jobs")
    expect_match(output$runBar$html, "You can close this page")
    expect_error(output$nextStep, class = "shiny.silent.error")   # only one of the two
    expect_match(output$runStatus$html, "Running")

    # The process ends
    run_quiet_config <- config
    on <<- FALSE
    sev_job_run(config = run_quiet_config, verbose = FALSE)
    on <<- FALSE
    session$elapse(6000)
    expect_equal(utils::tail(seen$title, 1), "Finished")
    expect_no_match(output$runBar$html %||% "", "run-bar")
    expect_match(output$nextStep$html, "next-step")
  })
})

test_that("a run that started before the page is seen, and one that cannot start says why", {

  config <- job_config()
  fake_google()
  sev_job_add(job_tasks(config), config = config)
  log  <- sev_background_log(config, "background")
  seen <- watch_windows()
  on   <- TRUE
  writeLines(c(paste0("Started: ", sev_now(), " UTC")), log)
  local_mocked_bindings(sev_job_running = function(...) on,
                        sev_job_run_background = function(...) writeLines(c("Started: 2026-12-23 10:00:00 UTC", "FAILED: The Earth Engine login has expired."), log), .package = "severus")

  shiny::testServer(sev_app_server(config), {
    session$setInputs(page = "Jobs", maxShare = 90)
    session$elapse(3000)
    expect_match(output$runBar$html, "run-bar")
    expect_length(seen$title, 0)
    cat("Stopped. Run again to continue.\n", file = log, append = TRUE)
    on <<- FALSE
    session$elapse(6000)
    expect_equal(seen$title, "Stopped")

    session$setInputs(runJobs = 1)
    session$elapse(3000)
    expect_equal(utils::tail(seen$title, 2), c("Starting", "The work stopped with an error"))
  })
})

test_that("following a fire has its progress, also after the page is loaded again", {

  config <- job_config()
  log    <- sev_background_log(config, "monitor")
  writeLines(c("Started: 2026-12-23 10:00:00 UTC", "i Fire 1, month 3: burned area"), log)
  alive  <- TRUE
  dir    <- withr::local_tempdir()
  saveRDS(list(rasters = data.frame(file = c("a", "b"))), file.path(dir, "last-result.rds"))
  state  <- new.env()
  state$monitor <- list(process = list(is_alive = function() alive, get_exit_status = function() 0L), log = log, started = Sys.time(), fires = 2, folder = dir, ended = FALSE)
  seen   <- watch_windows()

  shiny::testServer(sev_app_server(config, state = state), {
    session$setInputs(page = "Fires")
    session$elapse(3000)
    expect_match(output$runBar$html, "Following 2 fires")
    expect_match(output$runBar$html, "Fire 1, month 3")
    alive <<- FALSE
    session$elapse(3500)
    expect_equal(seen$title, "Finished")
  })
  expect_true(state$monitor$ended)

  # The window is shown once
  shiny::testServer(sev_app_server(config, state = state), {
    session$setInputs(page = "Fires")
    session$elapse(3500)
    expect_length(seen$title, 1)
  })
})

test_that("the bar has the parts of the work, and marks the ones that ended when only one job is left", {
  bar <- function(x) as.character(sev_app_run_bar(x$step, x$detail, x$share, gee = x$gee, stage = x$stage, alone = x$alone))
  j   <- jobs_table(c("done", "running"), stage = c("done", "merge"), progress = 1, finished = c("2026-12-23 10:05:00", NA))
  x   <- sev_app_progress(j, NULL, start)
  expect_equal(x$stage, "merge")
  expect_false(x$gee)
  expect_equal(lengths(regmatches(bar(x), gregexpr('<li class="done">', bar(x)))), 3)
  expect_match(bar(x), 'class="now" aria-current="step">\\s*Join the batches')

  # Other jobs can be in other parts
  j$status[1] <- "ready"
  expect_no_match(bar(sev_app_progress(j, NULL, start)), 'class="done"')
  expect_no_match(bar(sev_app_progress(j, NULL, start, quiet = TRUE)), "stages")

  # Fires of a file are read on this computer, and those of an asset at Google
  j <- cbind(jobs_table("ready"), burntAreaDataset = "Mine")
  expect_false(sev_app_progress(j, files = "Mine")$gee)
  expect_true(sev_app_progress(j)$gee)
  expect_match(bar(sev_app_progress(j)), "Read the fires.*gee-icon.*Google calculates")
})
