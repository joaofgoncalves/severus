test_that("files with other names, formats and projections give the same fires", {
  dir  <- withr::local_tempdir()
  days <- as.Date(c("2019-02-03", "2019-08-20", "2019-12-26"))

  a <- file.path(dir, "a.gpkg")
  sf::st_write(shapes(code = c("x", "y", "z"), ignition = days), a, quiet = TRUE)
  b <- file.path(dir, "b.shp")
  sf::st_write(shapes(FID_1 = c("x", "y", "z"), DATA_INI = format(days, "%d/%m/%Y"), crs = 32755), b, quiet = TRUE)
  c <- file.path(dir, "c.geojson")
  sf::st_write(shapes(name = c("x", "y", "z"), start = paste(days, "14:30:00")), c, quiet = TRUE)

  fires <- list(
    sev_fires_read(a, dateField = "ignition", idField = "code"),
    sev_fires_read(b, dateField = "data_ini", idField = "fid_1", dateFormat = "dd/MM/yyyy"),
    sev_fires_read(c, dateField = "start", idField = "name"))

  for(f in fires){
    expect_equal(f$fire_id, c("x", "y", "z"))
    expect_equal(f$fire_date, days)
    expect_equal(f$fire_year, rep(2019L, 3))
    expect_equal(f$area_ha, fires[[1]]$area_ha, tolerance = 1e-4)
    expect_equal(sf::st_crs(f), sf::st_crs(4326))
  }
})

test_that("date formats are understood, and bad dates become empty", {
  day <- as.Date("2020-11-03")
  expect_equal(sev_parse_date(c("2020-11-03", " 2020-11-03 10:00", "2020/11/03")), rep(day, 3))
  expect_equal(sev_parse_date("03.11.2020", "dd.MM.yyyy"), day)
  expect_equal(sev_parse_date("20201103", "yyyyMMdd"), day)
  expect_equal(sev_parse_date("11/03/2020 22:15", "MM/dd/yyyy HH:mm"), day)
  expect_equal(sev_parse_date(1604361600000, "time"), day)
  expect_equal(sev_parse_date(as.POSIXct("2020-11-03", tz = "UTC")), day)
  expect_true(all(is.na(sev_parse_date(c("unknown", "", NA, "2020-13-45")))))
  # Never guess: these could be read as the years 26 and 19
  expect_true(all(is.na(sev_parse_date(c("26/12/2019", "26-12-2019", "20191226")))))
  expect_true(is.na(sev_parse_date("26/12/19", "dd/MM/yyyy")))
})

test_that("a date format is only suggested when it is certain", {
  expect_equal(sev_guess_dates(c("26/12/2019", "03/04/2019", NA))$format, "dd/MM/yyyy")
  expect_equal(sev_guess_dates(c("12.26.2019", "03.04.2019"))$format, "MM.dd.yyyy")
  expect_equal(sev_guess_dates(c("03/04/2019", "05/06/2019")), list(share = 1, format = ""))
  expect_equal(sev_guess_dates(c("2019-12-26 10:00", "x")), list(share = 0.5, format = ""), ignore_attr = TRUE)
  expect_equal(sev_guess_dates(as.Date("2019-12-26"))$share, 1)
  expect_equal(sev_guess_dates(c("23651804", "abc"))$share, 0)
  expect_equal(sev_guess_dates(1:3)$share, 0)
  expect_equal(sev_guess_dates(c("2019/12/26", "2019/12/27 10:00"))$format, "yyyy/MM/dd")
})

test_that("area is right at any latitude", {
  geom <- sf::st_sfc(square(10, 0, 0.1), square(10, 60, 0.1), square(-150, 68, 0.1), crs = 4326)
  f <- sev_fires_read(sf::st_sf(fire_date = "2020-01-05", geometry = geom))
  # Reference: area of the cell on the WGS 84 ellipsoid
  cell <- function(lat, d = 0.1){
    a <- 6378137; e <- 0.0818191908426
    q <- function(p) sin(p) / (2 * (1 - e^2 * sin(p)^2)) + log((1 + e * sin(p)) / (1 - e * sin(p))) / (4 * e)
    r <- pi / 180
    a^2 * (1 - e^2) * (d * r) * (q((lat + d) * r) - q(lat * r)) / 1e4
  }
  expect_equal(f$area_ha, c(cell(0), cell(60), cell(68)), tolerance = 1e-3)
})

test_that("shapes are repaired, and those that cross 180 degrees are split", {
  bow   <- sf::st_polygon(list(rbind(c(148, -36), c(148.1, -35.9), c(148.1, -36), c(148, -35.9), c(148, -36))))
  cross <- sf::st_polygon(list(rbind(c(179.9, -17), c(-179.9, -17), c(-179.9, -16.8), c(179.9, -16.8), c(179.9, -17))))
  line  <- sf::st_linestring(rbind(c(148, -36), c(149, -36)))
  geom  <- sf::st_sfc(bow, cross, line, crs = 4326)
  f     <- sev_fires_read(sf::st_sf(fire_date = "2020-05-05", geometry = geom))

  expect_true(all(sf::st_is_valid(f)))
  expect_equal(sf::st_is_empty(f), c(FALSE, FALSE, TRUE))
  expect_equal(f$area_ha[1], 5000, tolerance = 0.1)   # two triangles of 9 x 11 km / 4
  expect_lt(f$area_ha[2], 60000)
  expect_gt(f$area_ha[2], 40000)
  expect_equal(sev_crs_choose(f[2, ])$code, "32701")
  table <- sev_fires_table_file(f[2, ], "EPSG:32701")
  expect_lt(table$xmax - table$xmin, 25000)

  # What was changed is kept, and reported
  expect_equal(f$shape_quality[1:2], c("repaired", "split"))
  out <- sev_fires_check(f)
  expect_equal(out$fires[grepl("not valid", out$check)], f$fire_id[1])
  expect_equal(out$fires[grepl("180 degree", out$check)], f$fire_id[2])
  expect_equal(unique(out$type[grepl("not valid|180 degree", out$check)]), "warning")
  expect_equal(unique(sev_fires_read(shapes(fire_date = "2020-05-05"))$shape_quality), "valid")

  # Longitudes from 0 to 360 pass the meridian without being split
  east <- sf::st_sf(fire_date = "2020-05-05", geometry = sf::st_sfc(square(200, -17), crs = 4326))
  expect_equal(sev_fires_read(east)$shape_quality, "valid")
})

test_that("problems are reported before anything is run", {
  bad <- shapes(fire_date = c("2019-02-03", NA, "2035-01-01"), q = c("approximate", "exact", "exact"))
  f   <- sev_fires_read(bad, dateQuality = "q")
  out <- sev_fires_check(f)
  expect_setequal(out$check[out$type == "error"], c("No ignition date", "Date in the future"))
  expect_true("Approximate date" %in% out$check)

  good <- sev_fires_read(shapes(fire_date = c("2019-02-03", "2019-08-20", "2019-12-26")))
  expect_equal(nrow(sev_fires_check(good)), 0)

  twice <- sev_fires_read(rbind(shapes(fire_date = "2019-02-03"), shapes(fire_date = "2019-02-03"))[c(1, 4), ])
  expect_match(sev_fires_check(twice)$check, "Repeated")
  over <- sf::st_sf(fire_date = c("2019-02-03", "2019-10-01"), geometry = sf::st_sfc(square(148, -36), square(148.01, -36), crs = 4326))
  expect_match(sev_fires_check(sev_fires_read(over))$check, "Overlap")

  many <- sf::st_sf(fire_date = rep(c("2019-01-01", "2019-07-15"), 10),
                    geometry = sf::st_sfc(lapply(1:20, function(i) square(140 + i / 10, -36)), crs = 4326))
  expect_match(sev_fires_check(sev_fires_read(many))$check, "1 January")
})

test_that("clear messages for wrong input", {
  s <- shapes(day = "2019-02-03")
  expect_error(sev_fires_read(s, dateField = "date"), "The fields are: day")
  expect_error(sev_fires_read("nothing.gpkg"), "not found")
  expect_error(sev_fires_read(shapes(day = "26/12/2019"), dateField = "day"), "first value is \"26/12/2019\"")
  expect_error(sev_fires_read(sf::st_set_crs(s, NA), dateField = "day"), "coordinate system")
  expect_error(sev_fires_check(s), "sev_fires_read")
  expect_error(sev_dataset("A", "A", asset = "x", file = "y"), "not both")
  expect_error(sev_dataset_public("EFFIS"), "path")
})

file_config <- function(..., env = parent.frame()){
  dir <- withr::local_tempdir(.local_envir = env)
  sf::st_write(shapes(code = c("x", "y", "z"), day = c("03/02/2019", "20/08/2019", "26/12/2019")),
               file.path(dir, "fires.gpkg"), quiet = TRUE)
  sev_config(datasets = sev_dataset("Survey", code = "SV", file = "fires.gpkg", dateField = "day",
                                    idField = "code", dateFormat = "dd/MM/yyyy"),
             projectDir = dir, batchWidth = 50000, ...)
}

file_task <- function(config, year = 2019, ...){
  sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "Survey",
                    referenceYear = year, postFireRef = 3, config = config, ...)
}

test_that("a file is enough to run a job: region, projection and dates come from it", {
  config <- file_config()
  tasks  <- file_task(config)
  expect_equal(tasks$crsCode, "32755")

  task  <- sev_task_get(tasks, taskID = 1)
  fires <- sev_task_fires_file(task, config)
  expect_equal(fires$fire_id, c("x", "y", "z"))
  expect_equal(nrow(sev_task_fires_file(task, file_config(region = c(147, -37, 149, -35)))), 2)
  expect_equal(nrow(sev_task_fires_file(sev_task_get(file_task(config, minFireSize = 1e4), taskID = 1), config)), 0)

  # Fire years that start in July: two fires belong to 2019 and one to 2018
  july <- file_config(fireYearStart = 7)
  expect_equal(sev_task_fires_file(sev_task_get(file_task(july), taskID = 1), july)$fire_id, c("y", "z"))
  expect_equal(sev_task_fires_file(sev_task_get(file_task(july, 2018), taskID = 1), july)$fire_id, "x")

  # Only the calls to Google are replaced
  table <- sev_fires_table_file(fires, "EPSG:32755")
  g     <- fake_google(fires = table)
  sev_job_add(tasks, config = config)
  out <- run_quiet(config = config)
  expect_equal(out[c("status", "nFires", "nBatches")], data.frame(status = "done", nFires = 3L, nBatches = 2L))
})

test_that("fires of a file travel with the request, each with its own date", {
  local_offline_ee()
  config <- file_config()
  task   <- sev_task_get(file_task(config), taskID = 1)
  fc     <- sev_batch_fires(task, c("x", "z"), 30, config)
  graph  <- ee_graph(fc)
  expect_match(graph, "2019-02-03", fixed = TRUE)
  expect_match(graph, "2019-12-26", fixed = TRUE)
  expect_no_match(graph, "2019-08-20", fixed = TRUE)
  expect_error(sev_batch_fires(task, "other", 30, config), "has changed")
  expect_error(sev_batch_fires(task, "x", 30, config, dates = "2019-02-04"), "has changed")
  expect_no_error(sev_batch_fires(task, c("z", "x"), 30, config, dates = c("2019-12-26", "2019-02-03")))

  image <- sev_gee_severity(task, fc, config)
  expect_match(ee_graph(image), "Date.advance", fixed = TRUE)
})

test_that("very detailed shapes are simplified to fit in a request", {
  local_offline_ee()
  angle <- seq(0, 2 * pi, length.out = 60001)
  ring  <- cbind(148 + 0.1 * cos(angle), -36 + 0.1 * sin(angle))
  ring[60001, ] <- ring[1, ]
  f     <- sev_fires_read(sf::st_sf(fire_date = "2019-05-05", geometry = sf::st_sfc(sf::st_polygon(list(ring)), crs = 4326)))
  expect_gt(nchar(sev_geojson(f)), 1e6)
  expect_lt(nchar(ee_graph(sev_fires_to_ee(f, 20, maxMB = 0.5))), 0.7e6)
})

test_that("uploads are split in parts, joined, verified and cleaned", {
  local_offline_ee()
  assets <- character()
  calls  <- character()
  f      <- sev_fires_read(shapes(fire_date = c("2019-02-03", "2019-08-20", "2019-12-26"), text = strrep("a", 2000)), keep = "text")
  local_mocked_bindings(
    sev_ensure_connected = function(...) TRUE,
    sev_asset_exists     = function(asset) asset %in% assets,
    sev_table_to_asset   = function(fc, asset){ assets <<- c(assets, asset); calls <<- c(calls, asset); asset },
    sev_ee_status        = function(ids) data.frame(id = ids, state = "COMPLETED", error = NA, eecu = 0),
    .package = "severus")

  # The size of the asset cannot be read offline, so the final comparison stops here
  name <- "projects/p/assets/fires"
  suppressWarnings(try(sev_asset_upload(f, name, partMB = 0.004, verbose = FALSE), silent = TRUE))
  expect_equal(calls, c(paste0(name, "_part", 1:2), name))
  expect_error(sev_asset_upload(f, name, verbose = FALSE), "already exists")
  expect_error(sev_asset_upload(f, "fires", verbose = FALSE), "must be like")
})

test_that("fires can be looked at by year and identifier", {
  config <- file_config()
  expect_equal(sev_fires_get("Survey", 2019, config = config)$fire_id, c("x", "y", "z"))
  expect_equal(sev_fires_get("Survey", 2019, fireID = "y", config = config)$fire_date, as.Date("2019-08-20"))
  expect_equal(nrow(sev_fires_get("Survey", 2018, config = config)), 0)

  # Broken polygons of an asset come as the whole world
  box <- function(x1, y1, x2, y2) sf::st_polygon(list(rbind(c(x1, y1), c(x2, y1), c(x2, y2), c(x1, y2), c(x1, y1))))
  f   <- sf::st_sf(area_ha = c(20, Inf, 30), geometry = sf::st_sfc(box(1, 1, 2, 2), box(-180, -90, 180, 90), box(-180, -90, 180, 90), crs = 4326))
  expect_equal(sev_fires_broken(f), c(FALSE, TRUE, TRUE))
  expect_equal(sev_fires_broken(f[0, ]), logical(0))
})

test_that("public datasets are ready to use", {
  config <- sev_config(datasets = list(sev_dataset_public("GlobFire"), sev_dataset_public("MTBS"),
                                       sev_dataset_public("EFFIS", file = "ba.shp", code = "EF")))
  expect_named(config$datasets, c("GlobFire", "MTBS", "EFFIS"))
  expect_equal(config$datasets$EFFIS$code, "EF")
})

test_that("the day of a date with time is the one that is written", {
  x <- data.frame(d = as.POSIXct(c("2020-08-01 00:30:00", "2019-12-26 08:00:00"), tz = "Australia/Sydney"))
  expect_equal(sev_parse_date(x$d), as.Date(c("2020-08-01", "2019-12-26")))
  withr::local_timezone("Europe/Lisbon")
  expect_equal(sev_parse_date(as.POSIXct("2020-08-01 00:30:00")), as.Date("2020-08-01"))
  expect_equal(sev_parse_date(as.POSIXct("2020-08-01 23:30:00", tz = "UTC")), as.Date("2020-08-01"))
})

test_that("unknown dates are left out in both calendar years of a fire year", {
  expect_equal(sev_exclude_dates("{year}-01-01", 2019, 1), "2019-01-01")
  expect_setequal(sev_exclude_dates("{year}-01-01", 2019, 7), c("2019-01-01", "2020-01-01"))
  expect_length(sev_exclude_dates(NULL, 2019, 7), 0)

  dir  <- withr::local_tempdir()
  path <- file.path(dir, "f.gpkg")
  sf::st_write(shapes(code = c("a", "b", "c"), day = c("2019-08-20", "2020-01-01", "2020-01-02")), path, quiet = TRUE)
  config <- sev_config(projectDir = dir, crs = 32755, fireYearStart = 7, datasets = sev_dataset(
    "F", code = "F", file = path, dateField = "day", idField = "code", excludeDates = "{year}-01-01"))
  task <- sev_task_get(sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "F",
                                         referenceYear = 2019, postFireRef = 3, config = config), taskID = 1)
  expect_setequal(sev_task_fires_file(task, config)$fire_id, c("a", "c"))
})

test_that("unknown dates can be written in any format", {
  day <- as.Date("2019-01-01")
  expect_equal(sev_exclude_days(c("2019-01-01", "2019-01-01 00:00:00", "01/01/2019"), "dd/MM/yyyy"), rep(day, 3))
  expect_equal(sev_exclude_days(c("20190101", "2019-01-01"), "yyyyMMdd"), rep(day, 2))
  expect_equal(sev_exclude_days("2019-01-01", "time"), day)
  # Day and month are not changed: 2 January is not 1 February
  expect_equal(sev_exclude_days("02/01/2019", "dd/MM/yyyy"), as.Date("2019-01-02"))
  expect_length(sev_exclude_days(character(), "dd/MM/yyyy"), 0)

  dir <- withr::local_tempdir()
  sf::st_write(shapes(code = c("a", "b", "c"), day = c("20/08/2019", "01/01/2019", "02/01/2019")), file.path(dir, "f.gpkg"), quiet = TRUE)
  for(text in c("{year}-01-01", "01/01/{year}")){
    config <- sev_config(projectDir = dir, crs = 32755, datasets = sev_dataset(
      "F", code = "F", file = "f.gpkg", dateField = "day", idField = "code", dateFormat = "dd/MM/yyyy", excludeDates = text))
    task <- sev_task_get(sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "F",
                                           referenceYear = 2019, postFireRef = 3, config = config), taskID = 1)
    expect_setequal(sev_task_fires_file(task, config)$fire_id, c("a", "c"))
  }
  expect_error(sev_dataset("F", "F", file = "f.gpkg", excludeDates = "{year}"), "cannot be read as dates")
  expect_error(sev_dataset("F", "F", asset = "a/b", excludeDates = as.Date("2019-01-01")), "must be text")
})

test_that("times in files do not change the day, in any time zone", {
  days <- c("2020-08-01T00:00:00Z", "2020-08-01T23:30:00Z", "2020-08-01T00:30:00", "2020-08-01T23:30:00")
  path <- withr::local_tempfile(fileext = ".geojson")
  poly <- '{"type":"Feature","properties":{"id":"%s","day":"%s"},"geometry":{"type":"Polygon","coordinates":[[[148,-36],[148.1,-36],[148.1,-35.9],[148,-35.9],[148,-36]]]}}'
  for(day in days) for(zone in c("America/Los_Angeles", "Europe/Lisbon", "Australia/Sydney")){
    writeLines(sprintf('{"type":"FeatureCollection","features":[%s]}', sprintf(poly, "a", day)), path)
    got <- withr::with_timezone(zone, sev_fires_read(path, dateField = "day", idField = "id"))
    expect_equal(got$fire_date, as.Date("2020-08-01"), info = paste(day, zone))
  }
  # The time zone of the session does not change
  withr::with_timezone("Asia/Tokyo", { sev_read_shapes(path); expect_equal(Sys.getenv("TZ"), "Asia/Tokyo") })
})

test_that("the limits of the region follow the parallels", {
  dir <- withr::local_tempdir()
  at  <- function(x, y) sf::st_polygon(list(cbind(x + c(0, 0.1, 0.1, 0, 0), y + c(0, 0, 0.1, 0.1, 0))))
  f   <- sf::st_sf(code = c("Crete", "Tunisia", "north", "outside"), day = "2020-08-01",
                   geometry = sf::st_sfc(at(24, 35.2), at(9, 36), at(15, 60.5), at(15, 34), crs = 4326))
  sf::st_write(f, file.path(dir, "f.gpkg"), quiet = TRUE)
  config <- sev_config(projectDir = dir, region = c(-10, 35, 40, 60), datasets = sev_dataset(
    "F", code = "F", file = "f.gpkg", dateField = "day", idField = "code"))
  task <- sev_task_get(sev_task_generate(satCode = "L8OLI", baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "F",
                                         referenceYear = 2020, postFireRef = 3, config = config), taskID = 1)
  expect_setequal(sev_task_fires_file(task, config)$fire_id, c("Crete", "Tunisia"))
  expect_true(sf::sf_use_s2())
})

test_that("longitudes from 0 to 360 are the same place", {
  at <- function(x) sf::st_sf(id = "a", day = "2020-08-01", geometry = sf::st_sfc(
    sf::st_polygon(list(cbind(x + c(0, 0.1, 0.1, 0, 0), -16 + c(0, 0, 0.1, 0.1, 0)))), crs = 4326))
  a <- sev_fires_read(at(185), dateField = "day", idField = "id")
  b <- sev_fires_read(at(-175), dateField = "day", idField = "id")
  expect_equal(as.numeric(sf::st_bbox(a)), as.numeric(sf::st_bbox(b)))
  expect_equal(a$area_ha, b$area_ha)
})


# The table of the guide "severus" and of sev_dataset()
test_that("all the date formats of the guide are read, in files and in assets", {

  accepted <- list(c("2024-08-31", NA), c("2024-08-31 14:30:00", NA), c("2024-08-31T14:30:00Z", NA), c("2024/08/31", "yyyy/MM/dd"),
                   c("31/08/2024", "dd/MM/yyyy"), c("08/31/2024", "MM/dd/yyyy"), c("31-08-2024", "dd-MM-yyyy"), c("31.08.2024", "dd.MM.yyyy"),
                   c("20240831", "yyyyMMdd"), c("31/08/2024 14:30", "dd/MM/yyyy"), c("2024/08/31 14:30:00", "yyyy/MM/dd"), c("1725062400000", "time"))
  for(x in accepted){
    format <- if(!is.na(x[2])) x[2]
    expect_equal(sev_parse_date(x[1], format), as.Date("2024-08-31"), info = x[1])
    # The list of the app finds the format by itself
    if(!identical(format, "time")) expect_equal(sev_guess_dates(x[1])$format, if(is.na(x[2])) "" else x[2], info = x[1])
  }
  for(x in list(c("31/08/24", "dd/MM/yyyy"), c("31 Aug 2024", "dd MMM yyyy"), c("2024", NA))){
    expect_true(is.na(sev_parse_date(x[1], if(!is.na(x[2])) x[2])), info = x[1])
  }
})

test_that("text after the date is removed in Earth Engine, that would not read it", {
  local_offline_ee()
  graph <- function(format, ...) as.character(sev_gee_date(ee$String("x"), format, ...)$serialize())
  expect_match(graph("dd/MM/yyyy"), "String.slice")
  expect_match(graph("dd/MM/yyyy"), "Date.parse")
  expect_no_match(graph("dd MMMM yyyy"), "String.slice")
  expect_no_match(graph(NULL), "Date.parse")
  expect_match(graph("time", "YYYY-MM"), "YYYY-MM")
})
