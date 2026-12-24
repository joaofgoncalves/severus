skip_if_not_installed("shiny")
skip_if_not_installed("bslib")

local_mocked_bindings(sev_python_status = function() list(python = TRUE, python_path = "p", ee = TRUE, ee_version = "1", login = TRUE, logins = NULL))

html <- function(x) paste(as.character(x), collapse = "")

# A box that is kept instead of shown. `flush` is when the page has the results.
fake_box <- function(connected = TRUE, env = parent.frame()){
  b <- new.env()
  b$shown <- list()
  local_mocked_bindings(
    showNotification   = function(ui, ..., id = NULL, duration = 5, type = "default"){
      b$shown[[length(b$shown) + 1]] <- html(ui)
      b$id   <- id
      b$stay <- is.null(duration)
    },
    removeNotification = function(id, ...) b$removed <- id,
    .package = "shiny", .env = env)
  session <- list(onFlushed = function(fun, once) b$flush <- fun)
  b$work  <- sev_app_work(session, function() connected)
  b$last  <- function() b$shown[[length(b$shown)]]
  b
}


test_that("the app only uses steps that have a text, and all of them", {
  code <- paste(deparse(body(sev_app_server)), collapse = "\n")
  for(s in names(SEV_APP_STEPS)){
    expect_match(code, sprintf("\"%s\"", s), fixed = TRUE, info = s)
    expect_length(SEV_APP_STEPS[[s]], 3)
    expect_lt(nchar(SEV_APP_STEPS[[s]][[1]]), 40)
  }
  used <- unlist(regmatches(code, gregexpr("(?<=work\\$step\\(\")[a-z]+", code, perl = TRUE)))
  expect_true(all(used %in% names(SEV_APP_STEPS)))
  expect_true("shapes" %in% used)
})

test_that("the logo of Earth Engine is only next to what is done at Google", {
  expect_true(all(sev_app_at_google(c("connect", "shapes", "cost"))))
  expect_false(any(sev_app_at_google(c("save", "draw"))))

  google <- html(sev_app_where(TRUE, busy = TRUE))
  here   <- html(sev_app_where(FALSE))
  expect_match(google, "gee-icon"); expect_match(google, "busy"); expect_match(google, "Google Earth Engine:")
  expect_match(here, "computer-icon"); expect_no_match(here, "gee-icon|busy"); expect_match(here, "This computer:")

  expect_match(html(sev_app_source(list(asset = "projects/p/assets/fires"))), "gee-icon.*Asset projects/p/assets/fires")
  expect_match(html(sev_app_source(list(asset = SEV_APP_PUBLIC[[1]]$asset))), "Public dataset")
  expect_match(html(sev_app_source(list(file = "fires.gpkg"))), "computer-icon.*File fires.gpkg")

  # Buttons
  expect_match(html(sev_app_button("countPlan", "Count", gee = TRUE, busy = "Counting...")), 'data-busy="Counting...".*gee-icon')
  expect_match(html(sev_app_button("showFires", "Show", gee = "input.a == 1")), 'data-display-if="input.a == 1"')
  expect_no_match(html(sev_app_button("planFires", "Plan these fires")), "gee-icon|data-busy")
})

test_that("without the file of the logo there is a cloud", {
  local_mocked_bindings(system.file = function(...) "", .package = "base")
  expect_match(html(sev_app_gee_icon()), "gee-icon.*<svg.*#4285F4")
})

test_that("the box has what was done, what is going on and what comes next", {
  x <- html(sev_app_working("Loading Fires", c("save", "count", "shapes", "draw"), at = 3, took = c(save = 0.2, count = 4.4), share = 0.4, note = "2024: 400 of 860 fires", seconds = 65))
  expect_match(x, 'data-from="65".*1 min 05 s')
  expect_equal(lengths(regmatches(x, gregexpr('<li class="done">', x))), 2)
  expect_match(x, 'class="now".*Download the shapes.*2024: 400 of 860 fires.*width: 40%.*class="later".*draw the map')
  expect_match(x, "Count the fires of each year</span>.*>4 s<")
  expect_no_match(x, ">0 s<")                        # too short to be of interest
  expect_match(x, "R is waiting for Google")
  expect_match(x, "for-map")
  expect_match(html(sev_app_working("Saving", c("save", "connect"))), "In severus.yml.*R is working")
})

test_that("results and errors have the same form", {
  expect_match(html(sev_app_said(c("Title", "Line"))), "said done.*<strong>Title</strong>.*<div>Line</div>")
  expect_no_match(html(sev_app_said("Only this")), "<strong>")
  x <- html(sev_app_said("Too slow", "error", ready = "Settings saved"))
  expect_match(x, 'said error.*role="alert".*Too slow.*class="ready".*Settings saved')
})

test_that("the time left is only given when it is more than a guess", {
  expect_equal(sev_app_seconds(8.7), "8 s")
  expect_equal(sev_app_seconds(125), "2 min 05 s")
  expect_equal(sev_app_left(10, 0.5), "about 10 s left")
  expect_equal(sev_app_left(100, 0.25), "about 5 min left")
  expect_null(sev_app_left(1, 0.5))
  expect_null(sev_app_left(10, 0.01))
  expect_null(sev_app_left(10, 1))
  expect_null(sev_app_left(10, 0.9))                 # almost ready
  expect_null(sev_app_left(10, NULL))
})

test_that("there is one box, and it closes when the page has the results", {

  b <- fake_box()
  b$work$begin("Loading Fires", c("save", "count"))
  expect_match(b$last(), "Loading Fires.*Save the settings.*Count the fires")
  expect_true(b$stay)
  first <- b$id

  # Work inside other work adds its steps
  b$work$step("count")
  b$work$begin("Loading", c("shapes", "draw"))
  expect_match(b$last(), "Loading Fires.*Count the fires.*Download the shapes.*draw the map")
  b$work$step("shapes", "2023", c(0, 0.25))
  b$work$progress(list(done = 100, total = 200, what = "fire"))
  expect_match(b$last(), "2023: 100 of 200 fires.*width: 12%")
  b$work$step("shapes", "2024", c(0.25, 1))
  expect_match(b$last(), "2024.*width: 25%")
  b$work$tell("200 fires")
  b$work$finish()
  expect_null(b$flush)

  b$work$step("draw")
  b$work$finish()
  expect_match(b$last(), "said working")              # still open: the map is not ready
  b$flush()
  expect_match(b$last(), "said done.*200 fires")
  expect_false(b$stay)
  expect_equal(b$id, first)

  # The next one has another box
  b$work$tell("Saved")
  expect_equal(b$removed, first)
  expect_false(b$id == first)
})

test_that("steps that were not needed go away", {
  b <- fake_box()
  b$work$begin("Loading", c("count", "shapes", "draw"))
  b$work$step("draw")
  expect_match(b$last(), "Count the fires.*draw the map")
  expect_no_match(b$last(), "Download the shapes")
})

test_that("connecting is a step only when there is no connection", {
  b <- fake_box(connected = FALSE)
  b$work$begin("Saving and counting", c("save", "count"))
  expect_match(b$last(), "Save the settings.*Connect to Google Earth Engine.*Count the fires")
  b <- fake_box(connected = TRUE)
  b$work$begin("Saving and counting", c("save", "count"))
  expect_no_match(b$last(), "Connect to Google")
  b$work$step("connect")                              # another project was opened
  expect_match(b$last(), "Connect to Google")
})

test_that("an error says where it stopped, and stays until it is closed", {
  b <- fake_box()
  b$work$begin("Loading", c("count", "shapes"))
  b$work$tell("Fires is ready")
  b$work$step("shapes")
  b$work$fail("Too slow")
  b$work$finish()
  b$flush()
  expect_match(b$last(), "said error.*Stopped at: Download the shapes.*Too slow.*ready.*Fires is ready")
  expect_true(b$stay)

  # Without a box that is open
  b$work$fail("Choose an asset first.")
  expect_match(b$last(), "said error.*Choose an asset first.")
  expect_no_match(b$last(), "Stopped at")
})

test_that("nothing is left when there is nothing to say", {
  b <- fake_box()
  b$work$begin("Saving", "save")
  id <- b$id
  b$work$finish()
  b$flush()
  expect_equal(b$removed, id)
})

test_that("the package says how much is ready, and nothing changes without the app", {

  config <- test_config()
  sent   <- list()
  local_mocked_bindings(
    sev_ensure_connected = function(...) NULL,
    sev_task_fires = function(...) list(),
    sev_ee_size    = function(...) 450,
    sev_ee_shapes  = function(fires, from, n){
      n <- min(n, 450 - from)
      sf::st_sf(fire_id = as.character(from + seq_len(n)), fire_date = "2024-08-01", area_ha = 20,
                geometry = sf::st_sfc(rep(list(square(148, -36)), n), crs = 4326))
    },
    sev_ee_count   = function(...) list(n = 10, areaHa = 100))

  listen <- function(expr) withCallingHandlers(expr, sev_progress = function(p) sent[[length(sent) + 1]] <<- c(p$done, p$total))
  fires  <- listen(sev_fires_get("Alpha", 2024, config = config))
  expect_equal(nrow(fires), 450)
  expect_equal(sent, list(c(0, 450), c(200, 450), c(400, 450), c(450, 450)))
  expect_equal(sev_fires_get("Alpha", 2024, config = config), fires)

  sent <- list()
  plan <- listen(sev_job_plan(test_tasks(config, postFireRef = c(3, 6)), count = TRUE, config = config))
  expect_equal(sent, list(c(0, 2), c(1, 2), c(2, 2)))
  expect_equal(plan$nFires, c(10, 10))
  sent <- list()
  listen(sev_job_plan(test_tasks(config), config = config))
  expect_length(sent, 0)
})

test_that("the bar at the top says if there is a connection", {
  off <- html(sev_app_connection(FALSE))
  expect_match(off, "connectNow.*Connect")
  expect_match(html(sev_app_connection(TRUE, "my-project")), "with the project my-project.*Connected")
  expect_match(html(sev_page_setup(sev_config())), "Looking at this computer")
})

test_that("another project is not calculated with the connection of the first one", {

  to  <- character()
  local_mocked_bindings(
    sev_is_connected     = function() TRUE,
    sev_connect          = function(config, ...) to <<- c(to, config$geeProject),
    sev_ensure_connected = function(...) NULL,
    sev_ee_assets        = function(config) paste0("projects/", config$geeProject, "/assets/fires"))
  state <- new.env()
  state$login <- list(geeProject = "one", geeUser = NULL)

  same <- sev_app_server(sev_config(projectDir = withr::local_tempdir(), geeProject = "one"), state = state)
  shiny::testServer(same, {
    expect_true(now$online)
    session$setInputs(getAssets = 1)
    expect_equal(now$assets, "projects/one/assets/fires")
  })
  expect_length(to, 0)

  other <- sev_app_server(sev_config(projectDir = withr::local_tempdir(), geeProject = "two"), state = state)
  shiny::testServer(other, {
    expect_false(now$online)
    session$setInputs(getAssets = 1)
    expect_true(now$online)
  })
  expect_equal(to, "two")
  expect_equal(state$login$geeProject, "two")
})

test_that("the fires of an asset are counted, loaded and shown, with where they came from", {

  local_mocked_bindings(
    sev_is_connected = function() TRUE, sev_ensure_connected = function(...) NULL,
    sev_ee_asset_sample = function(...) data.frame(id = 1:2, fire_date = "2024-08-01", area_ha = 20),
    sev_ee_asset_years  = function(...) data.frame(year = 2022:2024, n = c(3, 5, 2)),
    sev_fires_get = function(dataset, referenceYear, ...){ sev_progress(2, 2); shapes(fire_id = 1:3, fire_date = as.Date(paste0(referenceYear, "-08-01")), area_ha = 20, date_quality = NA_character_) })
  said <- character()
  local_mocked_bindings(showNotification = function(ui, ...) said <<- c(said, html(ui)), .package = "shiny")

  shiny::testServer(sev_app_server(sev_config(projectDir = withr::local_tempdir(), geeProject = "p")), {
    session$setInputs(fireSource = "asset", fireAsset = "projects/p/assets/fires", fireName = "Fires", fireCode = "F", showSize = 10)
    expect_match(said[length(said)], "3 fields found")
    session$setInputs(dateField = "fire_date", idField = "id", areaField = "area_ha", useFires = 1)
    session$flushReact()
    expect_true(any(grepl("Count the fires of each year.*Download the shapes of the fires.*draw the map", said)))
    expect_match(said[length(said)], "Fires is ready to use in the Plan page.*10 fires in 3 years.*3 fires on the map: 2024")
    expect_true(now$origin$gee)
    expect_match(html(output$fireChecks$html), "From Google Earth Engine")
    session$setInputs(showDataset = "Fires", showYear = c("2022", "2023"))
    expect_match(html(output$datasetYears$html), "10 fires in 3 years.*2022: 3.*8 fires in the years chosen")
  })
})

test_that("the fires of each year are columns, and too many are announced", {
  years <- data.frame(year = c(2018, 2020), n = c(400, 6000))
  x <- html(sev_app_year_columns(years, "2020", most = 5000))
  expect_match(x, "2019: 0")                          # no gap in time
  expect_match(x, "chosen")
  expect_match(x, "5,000")
  expect_no_match(html(sev_app_year_columns(years, "2018", most = 5000)), "5,000")
})
