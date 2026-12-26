# The app with stand-ins for Google that are slow on purpose, to see what the page says while R
# works, and to make man/figures/app.jpg. It does not connect to Google. Run it from the package
# folder:
#
#   source("dev/app-demo.R"); app_demo()
#
# Jobs only seem to run: no product is made.
#
# slow: 1 for the usual times, 0 for no waiting
# fail: "login", to see the window to sign in to Google (the sign-in then works after 8 seconds);
#       "connect" or "shapes", to see an error there
# datasets: burned areas that the project already has, to start in the Plan page

app_demo <- function(port = 4321, slow = 1, fail = "", folder = file.path(tempdir(), "my-project"), datasets = list()){

  pkgload::load_all(quiet = TRUE)
  wait  <- function(seconds) Sys.sleep(seconds * slow)
  stopp <- function(where, text) if(fail == where) stop(text, call. = FALSE)
  on    <- new.env()
  on$connected <- FALSE
  on$started   <- NULL

  # A run of job 1 in 40 seconds: what is written in the database, and when
  since <- function() if(is.null(on$started)) Inf else as.numeric(difftime(Sys.time(), on$started, units = "secs"))
  run   <- function(config){
    job   <- function(...) function(con) sev_db_set(con, "jobs", 1, ...)
    batch <- function(id, ...) function(con) sev_db_set(con, "batches", id, ...)
    now   <- function() format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")
    steps <- list(
      list(1,  function(con) sev_db_log(con, "Reading the fires", jobID = 1, stage = "prepare")),
      list(1,  job(status = "running", stage = "prepare")),
      list(7,  job(stage = "export", nFires = 860, areaHa = 180600, nBatches = 3, eecuEstimate = 11)),
      list(7,  function(con) for(i in 1:3) DBI::dbExecute(con, "INSERT INTO batches (batchID, jobID, number, status, geeState, nFires) VALUES (?, 1, ?, 'submitted', 'READY', 287)", params = list(i, i))),
      list(12, batch(1, geeState = "RUNNING")),
      list(20, batch(1, geeState = "COMPLETED", status = "downloaded")),
      list(20, batch(2, geeState = "RUNNING")),
      list(27, batch(2, geeState = "COMPLETED", status = "exported")),
      list(27, batch(3, geeState = "COMPLETED", status = "downloaded")),
      list(27, job(stage = "download")),
      list(32, batch(2, status = "downloaded")),
      list(32, job(stage = "merge")),
      list(36, job(stage = "metadata")),
      list(39, function(con) sev_db_set(con, "jobs", 1, status = "done", stage = "done", eecuUsed = 9.4, finished = now())))
    lapply(steps, function(x) later::later(function() sev_db(config, x[[2]]), x[[1]]))
  }

  # Annual catalogue: more fires in dry years. Shapes are irregular, in the south-east of Australia.
  total <- data.frame(year = c(2015:2019, 2021:2024), n = c(420, 180, 610, 350, 1240, 95, 260, 540, 860))
  fires <- function(year, from, n){
    set.seed(year + from)
    x <- stats::runif(n, 146.2, 149.4)
    y <- stats::runif(n, -37.4, -35.2)
    r <- exp(stats::rnorm(n, log(0.008), 0.6))
    shape <- lapply(seq_len(n), function(i){
      a <- seq(0, 2 * pi, length.out = 25)[-25]
      d <- r[i] * (1 + 0.35 * sin(a * sample(2:4, 1) + stats::runif(1, 0, 6)) + stats::runif(24, -0.12, 0.12))
      p <- cbind(x[i] + 1.25 * d * cos(a), y[i] + d * sin(a))
      sf::st_polygon(list(rbind(p, p[1, ])))
    })
    out <- sf::st_sf(fire_id = sprintf("%d-%04d", year, from + seq_len(n)), fire_date = as.character(as.Date(sprintf("%d-01-05", year)) + sample(0:350, n, TRUE)),
                     area_ha = NA_real_, geometry = sf::st_sfc(shape, crs = 4326))
    out$area_ha <- as.numeric(sf::st_area(out)) / 1e4
    out
  }
  connect <- function(...){
    if(!on$connected){
      wait(3)
      stopp("connect", "Could not connect to Google with project 'my-project'. Not signed up for Earth Engine or project is not registered.")
      if(fail == "login" && !isTRUE(on$signed)) sev_login_stop(paste("The Earth Engine login has expired.", SEV_LOGIN_IN_APP))
      on$connected <- TRUE
    }
    invisible(TRUE)
  }

  testthat::local_mocked_bindings(
    sev_python_status    = function(){ wait(3); list(python = TRUE, python_path = "C:/python/python.exe", ee = TRUE, ee_version = "1.7.4", login = TRUE, logins = NULL) },
    sev_is_connected     = function() on$connected,
    sev_ensure_connected = connect,
    sev_connect          = connect,
    sev_app_signin       = function(user, log){
      start <- Sys.time()
      alive <- function() difftime(Sys.time(), start, units = "secs") < 8 * slow
      list(is_alive = function(){ if(!alive()) on$signed <- TRUE; alive() }, kill = function() NULL, get_exit_status = function() 0L)
    },
    sev_ee_assets        = function(...){ wait(3); paste0("projects/my-project/assets/", c("annual_fires", "fires_2024", "roads")) },
    sev_ee_asset_sample  = function(...){ wait(3); list(fire_id = sprintf("2015-%04d", 1:100), start_date = as.character(as.Date("2015-01-05") + seq(0, 297, 3)), area_ha = 1:100, cause = "unknown") },
    sev_ee_asset_years   = function(...){ wait(4); total },
    sev_task_fires       = function(task, ...) list(year = sev_reference_year(task)),
    sev_ee_size          = function(fires){ wait(1); total$n[total$year == fires$year] },
    sev_ee_shapes        = function(fires, from, n){
      wait(2)
      if(from > 0) stopp("shapes", "Google took too long to answer. Try again in some minutes.")
      fires(fires$year, from, min(n, total$n[total$year == fires$year] - from))
    },
    sev_ee_count         = function(task, config){ wait(1.5); n <- total$n[total$year == sev_reference_year(task)]; list(n = n, areaHa = 210 * n) },
    sev_job_running      = function(...) since() < 40,
    sev_job_run_background = function(..., config){
      wait(2)
      on$started <- Sys.time()
      writeLines(paste0("Started: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC"), " UTC"), sev_background_log(config, "background"))
      run(config)
    },
    sev_eecu_usage       = function(config, ...){ wait(3); sev_usage_list(format(Sys.Date(), "%Y-%m"), 312.4, config$eecuQuota) },
    .package = "severus")

  # Its own list of recent projects, with two more and one that was deleted
  withr::local_envvar(R_USER_CONFIG_DIR = file.path(tempdir(), "settings"))
  others <- file.path(dirname(folder), c("old-study", "tasmania-2020", "one-large-fire"))
  for(i in 2:3){
    dir.create(others[i], showWarnings = FALSE)
    data <- list(sev_dataset("Annual fires", "AF", file = "fires.gpkg"), sev_dataset("MODIS burned area", "MB", file = "modis.gpkg"))[seq_len(4 - i)]
    sev_config_write(sev_config(projectDir = others[i], datasets = data), file.path(others[i], "severus.yml"), overwrite = TRUE)
  }
  for(i in 1:3) sev_recent_add(others[i], Sys.time() - c(40, 6, 1)[i] * 86400)

  dir.create(folder, showWarnings = FALSE)
  config <- sev_config(projectDir = folder, geeProject = "my-project", eecuQuota = 1000, region = c(146, -37.6, 149.6, -35), datasets = datasets)
  sev_app(config, port = port, launch.browser = FALSE)
}
