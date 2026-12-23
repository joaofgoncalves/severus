first <- function(...) sev_task_get(test_tasks(...), taskID = 1)

test_that("windows are counted from each ignition date, one year apart", {
  w <- sev_window_dates(first(referenceYear = 2019, postFireRef = 3), "2019-08-20")
  expect_equal(w$post, as.Date("2019-08-20") + c(1, 90))
  expect_equal(w$pre, as.Date(c("2018-08-21", "2018-11-18")))

  # Two fires get the same number of days after fire
  a <- sev_window_dates(first(postFireRef = 12), "2024-02-03")
  b <- sev_window_dates(first(postFireRef = 12), "2024-12-26")
  expect_equal(a$post - as.Date("2024-02-03"), b$post - as.Date("2024-12-26"))
})

test_that("the pre-fire window is before the fire for any number of months", {
  days <- as.Date("2023-01-01") + 0:800
  for(post in c(3, 12, 13, 15, 24, 26, 36, 60)){
    pre <- lapply(days, function(d) sev_window_dates(first(postFireRef = post), d)$pre)
    expect_true(all(mapply(function(p, d) p[2] <= d, pre, days)))
  }
})

test_that("a fixed pre-fire window has its length in months", {
  w <- sev_window_dates(first(preFireType = "fixed", preFireRef = 3, postFireRef = 6), "2020-05-10")
  expect_equal(as.numeric(diff(w$pre)), 90)
  expect_equal(w$pre[2], as.Date("2020-05-10"))
})

test_that("tasks without images or bands are refused", {
  config <- test_config()
  check  <- function(..., today = as.Date("2026-12-23")) sev_task_check(first(...), config, today = today)

  expect_true(check(referenceYear = 2023)$ok)
  expect_false(check(satCode = "L9OLI", referenceYear = 2015)$ok)
  expect_false(check(satCode = "L7ETM", referenceYear = 2025)$ok)
  expect_match(check(satCode = "MOD", modisProduct = "MOD13Q1", baseIndex = "MIRBI")$problems, "bands")
  expect_match(check(satCode = "LTH", referenceYear = 1984)$warnings, "no data")
})

test_that("open time windows are reported, using the date of the last fire", {
  config <- test_config()
  task   <- first(referenceYear = 2026, postFireRef = 3)
  all    <- sev_task_check(task, config, today = as.Date("2026-12-23"))
  early  <- sev_task_check(task, config, fireDates = c("2026-02-01", "2026-06-15"),
                           today = as.Date("2026-12-23"))
  expect_true(all$ok)
  expect_match(all$warnings, "not complete until 2027-04-05")
  expect_length(early$warnings, 0)
  expect_equal(early$completeOn, as.Date("2026-06-15") + 95)
})

test_that("only indices and satellites that can be calculated are offered", {
  values <- sev_task_values(test_config())
  expect_true("L9OLI" %in% values$satCode)
  expect_false(any(c("L8TIRS", "MCD") %in% values$satCode))
  for(index in values$baseIndex){
    expect_true(is.function(sev_get_index_fun(index, "S2MSI")))
  }
})

test_that("metadata describes the method that was used", {
  config <- test_config(s2ClearScore = 0.7, maskSnow = TRUE)
  meta   <- function(...) {
    m <- sev_meta_build(first(config = config, ...), config)
    stats::setNames(as.list(m$Value), m$Parameter)
  }
  s2 <- meta(postFireRef = 15)
  expect_match(s2$CloudMaskMethod, "Cloud Score.*0.7.*snow")
  expect_match(s2$PreFireType, "2 year")
  expect_equal(s2$OtherCorrections, "None")
  lth <- meta(satCode = "LTH")
  expect_match(lth$CloudMaskMethod, "next to clouds")
  expect_match(lth$OtherCorrections, "Gaps.*Roy")
})
