test_that("fire years follow the start month", {
  season <- c("2019-06-30", "2019-07-01", "2020-01-04", "2020-06-30 23:00:00")

  expect_equal(sev_fire_year(season, 1), c(2019, 2019, 2020, 2020))
  expect_equal(sev_fire_year(season, 7), c(2018, 2019, 2019, 2019))
  expect_equal(sev_fire_year(season, 7, label = "end"), c(2019, 2020, 2020, 2020))
  expect_equal(sev_fire_year(season, 1, label = "end"), sev_fire_year(season, 1))
})

test_that("missing dates give NA and dates are accepted", {
  expect_equal(sev_fire_year(c(NA, "", "not a date"), 1), rep(NA_integer_, 3))
  expect_equal(sev_fire_year(as.Date("2020-02-29"), 3), 2019)
  expect_error(sev_fire_year("2020-01-01", 0), "1 to 12")
})

test_that("the start month comes from the active settings", {
  old <- sev_config_set(sev_config(fireYearStart = 7))
  withr::defer(sev_config_set(old))
  expect_equal(sev_fire_year("2020-01-04"), 2019)
})
