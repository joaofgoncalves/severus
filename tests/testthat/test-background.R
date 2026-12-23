
test_that("running jobs can be asked to stop, and go on later", {
  config <- job_config()
  expect_false(sev_job_running(config))
  expect_false(sev_job_stop(config))          # nothing to stop

  g <- fake_google()
  g$state <- function(name) "RUNNING"         # it would wait for a long time
  testthat::local_mocked_bindings(sev_wait = function(seconds, config){
    file.create(sev_stop_path(config))
  })
  sev_job_add(job_tasks(config), config = config)
  sev_job_run(config = config, verbose = FALSE)

  expect_false(file.exists(sev_stop_path(config)))
  sent <- length(g$exports)
  expect_gt(sent, 0)

  g$state <- function(name) "COMPLETED"
  run_quiet(config = config)
  expect_equal(unique(sev_job_list(config = config)$status), "done")
  expect_length(g$exports, sent)              # nothing was sent twice
})


test_that("jobs that run in another process are seen and asked to stop", {
  skip_if_not_installed("callr")
  skip_on_cran()
  config <- job_config()
  sev_job_list(config = config)               # makes the database
  p <- callr::r_bg(function(path){ filelock::lock(path); Sys.sleep(60) }, list(paste0(sev_db_path(config), ".lock")))
  withr::defer(p$kill())
  for(i in 1:100) if(sev_job_running(config)) break else Sys.sleep(0.1)

  expect_true(sev_job_running(config))
  expect_error(sev_job_run_background(config = config), "already running")
  expect_error(run_quiet(config = config), "Another session")
  expect_true(sev_job_stop(config))
  expect_true(file.exists(sev_stop_path(config)))
})


test_that("a process in the background writes why it failed", {
  skip_if_not_installed("callr")
  skip_on_cran()
  config <- job_config()
  log <- sev_background_log(config, "test")
  p <- sev_background(function(args) stop("No access"), list(config = config), log)
  p$wait(20000)
  expect_equal(p$get_exit_status(), 1)
  expect_equal(sev_app_failure(log), "No access")

  p <- sev_background(function(args) cat(args$config$projectDir), list(config = config), log)
  p$wait(20000)
  expect_equal(p$get_exit_status(), 0)
  expect_null(sev_app_failure(log))
})
