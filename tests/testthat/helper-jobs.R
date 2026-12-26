# A stand-in for Google: receives exports, reports their state and gives small files.
# `fail(point)` is called at each step, and can stop there.
fake_google <- function(fires = test_fires(), cost = 0.5, fail = function(point, name) NULL,
                        env = parent.frame()){

  g <- new.env()
  g$exports <- list()    # everything that was accepted, and would be paid
  g$fail    <- fail
  g$state   <- function(name) "COMPLETED"
  g$used    <- 0

  make_file <- function(e, path){
    res  <- e$resolution
    ext  <- sev_fires_extent(e$fires, res)
    r    <- terra::rast(terra::ext(ext[c("xmin", "xmax", "ymin", "ymax")]), resolution = res,
                        crs = "EPSG:32755", nlyrs = 3 + length(e$indicators))
    names(r) <- c(e$indicators, "DATE", "NPRE", "NPOST")
    vals <- matrix(NA_real_, terra::ncell(r), terra::nlyr(r))
    xy   <- terra::xyFromCell(r, seq_len(terra::ncell(r)))
    for(i in order(e$fires$fireDate)){
      f   <- e$fires[i, ]
      cel <- xy[, 1] >= f$xmin & xy[, 1] <= f$xmax & xy[, 2] >= f$ymin & xy[, 2] <= f$ymax
      day <- as.numeric(as.Date(f$fireDate))
      vals[cel, ] <- rep(c(day + seq_along(e$indicators), day, 4, 5), each = sum(cel))
    }
    terra::values(r) <- vals
    terra::writeRaster(r, path, datatype = "INT4S", overwrite = TRUE)
  }

  files <- withr::local_tempdir(.local_envir = env)

  testthat::local_mocked_bindings(
    sev_ensure_connected = function(...) invisible(TRUE),
    sev_ee_fires = function(task, config){ g$fail("fires", ""); fires },
    sev_ee_count = function(task, config) list(n = nrow(fires), areaHa = sum(fires$areaHa)),
    sev_ee_submit = function(task, indicators, fires, name, requestID, config){
      g$fail("before sending", name)
      # Earth Engine refuses the same request number (seen on 23 December 2026)
      if(any(vapply(g$exports, function(x) x$request == requestID, logical(1)))){
        stop("A different Operation was already started with the given request_id.")
      }
      id <- paste0("GEE", length(g$exports) + 1)
      g$exports[[id]] <- list(name = name, request = requestID, fires = fires, indicators = indicators,
                              resolution = sev_spatial_resolution(task))
      g$fail("after sending", name)
      id
    },
    sev_ee_status = function(ids){
      g$fail("status", "")
      state <- vapply(ids, function(i) g$state(g$exports[[i]]$name), "")
      data.frame(id = ids, state = sub(":.*", "", state),
                 error = ifelse(grepl(":", state), sub(".*:", "", state), NA), eecu = cost)
    },
    sev_ee_find = function(names){
      all <- vapply(g$exports, function(x) x$name, "")
      stats::setNames(as.character(names(g$exports))[match(names, all)], names)
    },
    sev_ee_cancel = function(ids) g$cancelled <- c(g$cancelled, ids),
    sev_eecu_usage = function(config, now) sev_usage_list("2026-12", g$used, config$eecuQuota),
    sev_store_list = function(name, config){
      e <- Filter(function(x) x$name == name, g$exports)
      if(length(e) == 0) return(data.frame(name = character(), id = character(), size = numeric()))
      path <- file.path(files, paste0(name, ".tif"))
      if(!file.exists(path)) make_file(e[[1]], path)
      data.frame(name = basename(path), id = path, size = file.size(path))
    },
    sev_store_get = function(file, path, config){
      g$fail("download", file$name)
      g$downloads <- c(g$downloads, file$name)
      file.copy(file$id, path, overwrite = TRUE)
      path
    },
    .package = "severus", .env = env
  )
  return(g)
}

# Settings with their own folder, and small batches: the three test fires make two
job_config <- function(..., env = parent.frame()){
  test_config(projectDir = withr::local_tempdir(.local_envir = env), batchFires = 2, batchWidth = 50000, ...)
}

job_tasks <- function(config, ...){
  args <- list(config = config, satCode = "L8OLI", referenceYear = 2019, severityIndicator = c("DELTA", "RBR"))
  new  <- list(...)
  args[names(new)] <- new
  # RBR is for the burn ratios
  if(is.null(new$severityIndicator) && !all(args$baseIndex %in% SEV_RELATIVE_INDICES)) args$severityIndicator <- "DELTA"
  do.call(test_tasks, args)
}

run_quiet <- function(..., config) sev_job_run(..., config = config, wait = 0, verbose = FALSE)

# Stop like a crash: not an error, so the engine cannot catch it
crash <- function() stop(structure(class = c("crash", "condition"), list(message = "crash", call = NULL)))
