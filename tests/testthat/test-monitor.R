# Stand-in for the calculation: the value depends on the month and on the area, so results
# can be predicted. Earth Engine is not used.
fake_images <- function(env = parent.frame(), value = function(month, area) 5000 - 100 * month - if(area == "control") 4000 else 0){
  force(env)
  g <- new.env()
  g$n <- 0
  local_mocked_bindings(
    sev_ensure_connected = function(...) TRUE,
    sev_monitor_image = function(task, area, resolution, indicators, water, config){
      list(month = sev_post_fire_ref(task), area = area, indicators = indicators)
    },
    sev_get_image = function(image, extent, crs, resolution, dir, ...){
      g$n   <- g$n + 1
      r     <- terra::rast(xmin = extent[["xmin"]], xmax = extent[["xmax"]], ymin = extent[["ymin"]], ymax = extent[["ymax"]],
                           resolution = resolution, crs = crs)
      shape <- terra::project(terra::vect(image$area), terra::crs(r))
      # The control is the area with a hole
      isControl <- length(unlist(sf::st_geometry(image$area), recursive = FALSE)[[1]]) > 1
      v     <- value(image$month, if(isControl) "control" else "burned")
      bands <- c(stats::setNames(rep(v, length(image$indicators)), image$indicators), PRE = 6000, POST = 6000 - v, NPRE = 3, NPOST = 4)
      terra::rast(lapply(names(bands), function(b){
        out <- terra::mask(terra::init(r, bands[[b]]), shape, touches = FALSE)
        names(out) <- b
        out
      }))
    }, .package = "severus", .env = env)
  g
}

one_fire <- function() sev_fires_read(shapes(code = c("A 1", "b", "c"), fire_date = "2019-08-20"), idField = "code")[1, ]

test_that("rasters are the main result, and extras do not change them", {
  fake_images()
  a <- withr::local_tempdir()
  b <- withr::local_tempdir()
  config <- sev_config(projectDir = a)

  plain <- sev_monitor_fire(one_fire(), "L8OLI", months = 6, step = 3, folder = a, verbose = FALSE, config = config)
  expect_null(plain$stats)
  expect_null(plain$controls)
  expect_setequal(plain$rasters$layer, c("RBR", "NPRE", "NPOST"))
  expect_equal(unique(plain$rasters$month), c(3, 6))
  # The day of the fire is not used: it can have images from before the fire
  expect_equal(plain$rasters$start[1], as.Date("2019-08-21"))
  expect_equal(plain$rasters$end[1], as.Date("2019-11-18"))

  full <- sev_monitor_fire(one_fire(), "L8OLI", months = 6, step = 3, folder = b, stats = TRUE, adjust = TRUE,
                           control = sev_control_ring(), verbose = FALSE, config = config)
  same <- merge(plain$rasters, full$rasters[full$rasters$area == "burned", ], by = c("month", "layer"))
  expect_equal(nrow(same), 6)
  for(i in seq_len(nrow(same))){
    expect_equal(terra::values(terra::rast(same$path.x[i])), terra::values(terra::rast(same$path.y[i])))
    expect_equal(basename(same$path.x[i]), basename(same$path.y[i]))
  }
})

test_that("metrics agree with the rasters, and the control is subtracted", {
  fake_images()
  dir <- withr::local_tempdir()
  m <- sev_monitor_fire(one_fire(), "L8OLI", months = 6, step = 3, folder = dir, stats = TRUE, adjust = TRUE,
                        classes = c(0.1, 0.3, 0.45), control = sev_control_ring(gap = 100, width = 500),
                        verbose = FALSE, config = sev_config(projectDir = dir))
  s <- m$stats[m$stats$layer == "RBR" & m$stats$area == "burned", ]
  expect_equal(s$median, c(0.47, 0.44))
  expect_equal(s$controlMedian, c(0.07, 0.04))
  expect_equal(s$adjMedian, c(0.40, 0.40))
  expect_true(all(s$valid > 0.99 & s$valid <= 1))
  expect_equal(s$n * 900 / 1e4, rep(m$fires$area_ha, 2), tolerance = 0.03)

  # All pixels are in one class
  expect_equal(s$class4_ha, c(s$n[1] * 0.09, 0))
  expect_equal(s$class3_ha, c(0, s$n[2] * 0.09))

  adj <- m$rasters$path[m$rasters$area == "adjusted"]
  expect_equal(unique(stats::na.omit(terra::values(terra::rast(adj[1]))[, 1])), 4000)
  expect_match(basename(adj), "RBRadjusted")
  meta <- read.csv(paste0(adj[1], ".meta.csv"))
  expect_true(any(grepl("0.07", unlist(meta))))
  expect_true(file.exists(file.path(dir, "metrics.csv")))

  withr::local_pdf(NULL)
  expect_equal(nrow(sev_plot_monitor(m)), 4)
  expect_no_error(sev_plot_monitor(m, "POST"))
  expect_error(sev_plot_monitor(m, "DELTA"), "no values")
})

test_that("periods and cost are known before anything is calculated", {
  g      <- fake_images()
  config <- sev_config(projectDir = withr::local_tempdir())
  fires  <- sev_fires_read(shapes(code = c("a", "b", "c"), fire_date = c("2019-08-20", as.character(Sys.Date() - 240), NA)), idField = "code")
  plan   <- sev_monitor_plan(fires, "L8OLI", months = 24, config = config)
  expect_equal(plan$fire_id, c("a", "b"))
  expect_equal(plan$periods, c(8, 2))
  expect_equal(plan$open, c(0, 6))
  expect_true(all(is.na(plan$control_ha)))
  expect_equal(plan$eecu[1], 8 * sev_eecu_general("L8OLI", 1, plan$area_ha[1]))

  ring <- sev_monitor_plan(fires[1, ], "L8OLI", months = 24, control = sev_control_ring(), config = config)
  expect_gt(ring$control_ha, 0)
  expect_gt(ring$eecu, plan$eecu[1])
  expect_equal(g$n, 0)
  expect_error(sev_monitor_plan(shapes(a = 1), "L8OLI"), "sev_fires_read")
  expect_error(sev_monitor_plan(fires[3, ], "L8OLI", config = config), "no fires")
  expect_error(sev_monitor_plan(fires, "L8OLI", months = 2, step = 3, config = config), "at least as long as step")
})

test_that("a small control is reported, also without metrics", {
  fake_images()
  dir <- withr::local_tempdir()
  run <- function(width, ...) sev_monitor_fire(one_fire(), "L8OLI", months = 3, folder = file.path(dir, width), verbose = FALSE,
                                               control = sf::st_sf(geometry = sf::st_sfc(square(148.1, -36, width), crs = 4326)),
                                               config = sev_config(projectDir = dir), ...)
  expect_message(run(0.001), "fewer than 100 pixels")
  expect_message(run(0.001, stats = TRUE), "fewer than 100 pixels")
  expect_no_message(run(0.02), message = "fewer than 100 pixels")
})

test_that("every raster has metadata, with the control it was compared with", {
  fake_images()
  dir <- withr::local_tempdir()
  m <- sev_monitor_fire(one_fire(), "L8OLI", months = 3, folder = dir, stats = TRUE, adjust = TRUE, verbose = FALSE,
                        control = sev_control_ring(gap = 60, width = 300, water = TRUE), config = sev_config(projectDir = dir))
  value <- function(path, x){
    meta <- read.csv(paste0(path, ".meta.csv"), na.strings = NULL)
    meta$Value[meta$Parameter == x]
  }
  expect_true(all(file.exists(paste0(m$rasters$path, ".meta.csv"))))
  file <- function(area, layer) m$rasters$path[m$rasters$area == area & m$rasters$layer == layer]
  expect_equal(value(file("burned", "RBR"), "ControlArea"), "N/A")
  expect_match(value(file("control", "RBR"), "ControlArea"), "Ring from 60 to 360 m outside the fire, .* ha; permanent water left out")
  expect_match(value(m$rasters$path[m$rasters$area == "adjusted"], "ControlArea"), "Ring from 60 to 360 m")
  expect_match(value(file("burned", "NPRE"), "ProductName"), "clear images before")
  expect_equal(value(file("burned", "PRE"), "ProductName"), "NBR before the fire")
})

test_that("running again only adds new periods", {
  g   <- fake_images()
  dir <- withr::local_tempdir()
  run <- function(months, ...) sev_monitor_fire(one_fire(), "L8OLI", months = months, folder = dir, verbose = FALSE, config = sev_config(projectDir = dir), ...)
  run(6)
  expect_equal(g$n, 2)
  run(6)
  expect_equal(g$n, 2)
  expect_equal(nrow(run(12)$rasters), 12)
  expect_equal(g$n, 4)
  # Metrics need the index before and after the fire: only that is added
  run(3, stats = TRUE)
  expect_equal(g$n, 5)
})

test_that("periods without images or that have not ended are left out", {
  fake_images()
  dir  <- withr::local_tempdir()
  fire <- one_fire()
  fire$fire_date <- Sys.Date() - 240
  m <- sev_monitor_fire(fire, "L8OLI", months = 24, folder = dir, verbose = FALSE, config = sev_config(projectDir = dir))
  expect_equal(unique(m$rasters$month), c(3, 6))
  p <- sev_monitor_fire(fire, "L8OLI", months = 24, folder = dir, provisional = TRUE, verbose = FALSE, config = sev_config(projectDir = dir))
  expect_equal(unique(p$rasters$month), c(3, 6, 9))

  old <- one_fire()
  old$fire_date <- as.Date("1990-01-01")
  expect_error(suppressMessages(sev_monitor_fire(old, "S2MSI", folder = file.path(dir, "old"), verbose = FALSE, config = sev_config(projectDir = dir))), "no complete periods")
})

test_that("a period that had not ended is calculated again when it ends", {
  g    <- fake_images()
  dir  <- withr::local_tempdir()
  fire <- one_fire()
  fire$fire_date <- Sys.Date() - 240
  run  <- function() sev_monitor_fire(fire, "L8OLI", months = 9, step = 9, folder = dir, provisional = TRUE, verbose = FALSE, config = sev_config(projectDir = dir))
  first <- run()
  expect_equal(g$n, 1)
  run()
  expect_equal(g$n, 1)   # same day

  # As if the file had been made 30 days ago
  old <- first$rasters$path
  file.rename(old, sub(format(sev_ymd_date()), format(Sys.Date() - 30, "%Y%m%d"), old))
  run()
  expect_equal(g$n, 2)
})

test_that("results made in different ways are not mixed", {
  fake_images()
  dir <- withr::local_tempdir()
  run <- function(fire = one_fire(), control = NULL, ...) sev_monitor_fire(fire, "L8OLI", months = 3, folder = dir, control = control, verbose = FALSE, config = sev_config(projectDir = dir, ...))
  run()
  run(control = sev_control_ring())            # adding a control is fine
  expect_no_error(run())
  expect_error(run(control = sev_control_ring(width = 900)), "another control")
  expect_error(run(maskSnow = TRUE), "calculation settings")
  later <- one_fire()
  later$fire_date <- later$fire_date + 1
  expect_error(run(later), "ignition date")
})

test_that("each fire has its own date and projection", {
  fake_images()
  dir <- withr::local_tempdir()
  f   <- sev_fires_read(sf::st_sf(id = c("spain", "peru"), fire_date = c("2019-02-10", "2019-11-05"),
                                  geometry = sf::st_sfc(square(-4, 40), square(-75, -10), crs = 4326)), idField = "id")
  m   <- sev_monitor_fire(f, "L8OLI", months = 3, folder = dir, verbose = FALSE, config = sev_config(projectDir = dir))
  r   <- m$rasters[m$rasters$layer == "RBR", ]
  expect_equal(r$start, f$fire_date + 1)
  expect_equal(vapply(r$path, function(p) terra::crs(terra::rast(p), describe = TRUE)$code, "", USE.NAMES = FALSE), c("32630", "32718"))
  expect_match(r$path[1], "_Fspain_")
  expect_match(r$path[2], "_Fperu_")
})

test_that("the control ring starts after the gap and has the right width", {
  fire <- one_fire()
  crs  <- sev_local_crs(fire)
  ring <- sf::st_transform(sev_control_area(fire, sev_control_ring(gap = 200, width = 500), 30), crs)
  body <- sf::st_transform(fire, crs)
  gap  <- as.numeric(sf::st_distance(ring, body))
  expect_equal(gap, 200, tolerance = 0.01)
  perimeter <- as.numeric(sf::st_length(sf::st_cast(sf::st_geometry(body), "MULTILINESTRING")))
  expect_equal(as.numeric(sf::st_area(ring)), perimeter * 500 + pi * (700^2 - 200^2), tolerance = 0.01)
  expect_equal(ring$fire_date, fire$fire_date)

  # With large pixels, the gap is at least one pixel
  wide <- sf::st_transform(sev_control_area(fire, sev_control_ring(gap = 0, width = 2000), 500), crs)
  expect_equal(as.numeric(sf::st_distance(wide, body)), 500, tolerance = 0.01)
})

test_that("other recent fires and a mask change the control", {
  fire  <- one_fire()
  all   <- sev_control_area(fire, sev_control_ring(width = 1000), 30)
  near  <- sev_fires_read(sf::st_sf(fire_date = c("2018-12-01", "2010-01-01"),
                                    geometry = sf::st_sfc(square(148.022, -36), square(148, -35.978), crs = 4326)))
  less  <- sev_control_area(fire, sev_control_ring(width = 1000, exclude = near), 30)
  expect_lt(less$area_ha, all$area_ha * 0.85)
  touch <- lengths(suppressMessages(sf::st_intersects(near, less))) > 0
  expect_equal(touch, c(FALSE, TRUE))   # the second is too old to matter

  half <- sf::st_sf(geometry = sf::st_sfc(square(147.9, -36.1, 0.11), crs = 4326))
  expect_lt(sev_control_area(fire, sev_control_ring(width = 1000, mask = half), 30)$area_ha, all$area_ha * 0.6)
  far  <- sf::st_sf(geometry = sf::st_sfc(square(10, 10), crs = 4326))
  expect_error(sev_control_area(fire, sev_control_ring(mask = far), 30), "Nothing is left")
  own  <- sev_control_area(fire, far, 30)
  expect_equal(own$fire_date, fire$fire_date)
})

test_that("large areas are divided in tiles on the same grid", {
  skip_if_not_installed("terra")
  local_offline_ee()
  calls <- list()
  truth <- terra::rast(xmin = 0, xmax = 9000, ymin = 0, ymax = 6000, resolution = 30, crs = "EPSG:32755", vals = 1:60000)
  img   <- ee$Image(1)$rename("RBR")
  local_mocked_bindings(sev_ee_pixels = function(image, extent, crs, resolution, path){
    calls[[length(calls) + 1]] <<- extent
    if(extent$xmax - extent$xmin > 5000) stop("Computation timed out.")
    terra::writeRaster(terra::crop(truth, terra::ext(extent$xmin, extent$xmax, extent$ymin, extent$ymax)), path)
  }, .package = "severus")
  img$bandNames <- function() list(getInfo = function() list("RBR"))
  fake <- list(unmask = function(...) list(toInt32 = function() img))
  out  <- sev_get_image(fake, c(xmin = 0, ymin = 0, xmax = 9000, ymax = 6000), "EPSG:32755", 30, withr::local_tempdir())
  expect_equal(length(calls), 3)
  expect_equal(terra::values(out)[, 1], terra::values(truth)[, 1])
})

test_that("clear messages for wrong input", {
  f <- one_fire()
  expect_error(sev_monitor_fire(shapes(a = 1), "L8OLI"), "sev_fires_read")
  expect_error(sev_monitor_fire(f, "L8OLI", adjust = TRUE), "control")
  expect_error(sev_monitor_fire(f, "L8OLI", months = 2, step = 3), "months")
  expect_error(sev_monitor_fire(f, "L8OLI", classes = c(0.3, 0.1)), "increasing")
  expect_error(sev_control_ring(width = -1), "metres")
})

test_that("files of another product or level are not used", {
  fake_images()
  dir <- withr::local_tempdir()
  run <- function(sat, ...) sev_monitor_fire(one_fire(), sat, months = 3, folder = dir, verbose = FALSE,
                                             config = sev_config(projectDir = dir), ...)
  run("MOD", modisProduct = "MOD09A1")
  expect_error(run("MOD", modisProduct = "MOD13Q1"), "another product or level of MOD")
  run("S2MSI")
  expect_error(run("S2MSI", procLevel = "L1C"), "another product or level of S2MSI")
  # Other satellites can share the folder
  expect_s3_class(run("L8OLI"), "sev_monitor")
  expect_s3_class(run("MOD", modisProduct = "MOD09A1"), "sev_monitor")

  # Folders of version 0.3.0 did not keep it, but the metadata of the files did
  path <- list.files(dir, "monitor.json", recursive = TRUE, full.names = TRUE)
  old  <- jsonlite::fromJSON(path)
  writeLines(jsonlite::toJSON(old[!grepl("product or level", names(old))], auto_unbox = TRUE), path)
  expect_error(run("MOD", modisProduct = "MOD13Q1"), "another product or level of MOD")
  expect_error(run("S2MSI", procLevel = "L1C"), "another product or level of S2MSI")
  expect_s3_class(run("MOD", modisProduct = "MOD09A1"), "sev_monitor")

  # And two products could be mixed in the same folder
  writeLines(jsonlite::toJSON(old[!grepl("product or level", names(old))], auto_unbox = TRUE), path)
  meta <- list.files(dir, "_MOD_.*meta[.]csv$", recursive = TRUE, full.names = TRUE)
  writeLines(gsub("MOD09A1", "MOD13Q1", readLines(meta[1])), sub("P003", "P006", meta[1]))
  expect_error(run("MOD", modisProduct = "MOD09A1"), "another product or level of MOD")
  expect_error(run("MOD", modisProduct = "MOD13Q1"), "another product or level of MOD")
})
