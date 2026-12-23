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

  withr::defer(rgee::ee$Reset(), envir = env)
  return(invisible(offline))
}

# Description of a calculation, as sent to Google
ee_graph <- function(x) x$serialize()

# Run a task without exporting: returns the arguments of the export call
capture_export <- function(...){

  out <- NULL
  testthat::local_mocked_bindings(
    ee_image_to_drive = function(...){
      out <<- list(...)
      list(start = function() NULL)
    },
    .package = "severus"
  )
  sev_gee_process_task(...)
  return(out)
}
