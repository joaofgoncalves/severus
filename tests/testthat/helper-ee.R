# Start the Earth Engine library without connecting to Google, using the function list
# that it ships for its own tests. Calculations can be described, but not run.
local_offline_ee <- function(env = parent.frame()){

  testthat::skip_on_cran()

  # Do not let reticulate download Python just for the tests
  withr::local_envvar(RETICULATE_USE_MANAGED_VENV = "no", .local_envir = env)
  testthat::skip_if_not(reticulate::py_available(initialize = TRUE) &&
                          reticulate::py_module_available("ee"),
                        "Earth Engine for Python is not installed")

  offline <- tryCatch(reticulate::import("ee.apitestcase")$ApiTestCase(),
                      error = function(e) testthat::skip("No offline mode in this version"))
  offline$InitializeApi()
  options(severus.offline = TRUE)

  withr::defer(rgee::ee$Reset(), envir = env)
  return(invisible(offline))
}

# Description of a calculation, as sent to Google
ee_graph <- function(x) x$serialize()

# Run a task without exporting: returns the arguments of the export call. The list of
# fires, which normally comes from Google, is given here.
capture_export <- function(..., fireTable = test_fires()){

  out <- NULL
  testthat::local_mocked_bindings(
    ee_image_to_drive = function(...){
      out <<- list(...)
      list(start = function() NULL)
    },
    sev_fires_table = function(...) fireTable,
    .package = "severus"
  )
  sev_gee_process_task(...)
  return(out)
}

# Three fires: two are close together
test_fires <- function(){
  data.frame(id = c("a", "b", "c"), fireDate = as.Date(c("2019-02-03", "2019-08-20", "2019-12-26")),
             areaHa = c(20, 300, 1500),
             xmin = c(600010, 601000, 700000), ymin = c(6000010, 6000500, 6100000),
             xmax = c(600500, 603000, 705000), ymax = c(6000400, 6002500, 6104000),
             fireID = c("A-1", "B-2", "C-3"))
}
