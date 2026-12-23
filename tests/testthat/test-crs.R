label <- function(...) sev_crs_choose(c(...))$label

test_that("compact regions get their UTM zone, anywhere", {
  expect_equal(label(-9.6, 36.9, -6.1, 42.2), "32629")      # Iberia
  expect_equal(label(147, -38, 150, -35), "32755")          # south-east Australia
  expect_equal(label(-123, 38, -121, 40), "32610")          # California
  expect_equal(label(179.2, -18.5, 179.9, -17), "32760")    # Fiji
  expect_equal(label(-62, -4, -60, -2), "32720")            # Amazon
})

test_that("regions across the 180 degree meridian are not read as the whole world", {
  expect_equal(label(179, -19, -179, -16), "32701")
  expect_equal(label(175, -19, -175, -16), "LAEA")
  expect_match(sf::st_crs(sev_crs_choose(c(175, -19, -175, -16))$wkt)$proj4string,
               "lon_0=(-)?180")
  expect_equal(sev_box_width(sev_check_bbox(c(179, -19, -179, -16))), 2)

  pts <- sf::st_sfc(sf::st_point(c(179.5, -17)), sf::st_point(c(-179.5, -18)), crs = 4326)
  box <- sev_lonlat_box(pts)
  expect_equal(unname(box), c(179.5, -18, -179.5, -17))
})

test_that("wide and polar regions get an equal-area projection centred on them", {
  west <- sev_crs_choose(c(-125, 32, -102, 49))
  expect_equal(west$label, "LAEA")
  expect_true(is.na(west$code))
  expect_match(sf::st_crs(west$wkt)$proj4string, "lat_0=40.5 +lon_0=-113.5", fixed = TRUE)
  expect_equal(label(20, 84, 23, 86), "LAEA")
})

test_that("shapes in any coordinate system can be used", {
  box <- sf::st_as_sfc(sf::st_bbox(c(xmin = 147, ymin = -38, xmax = 150, ymax = -35), crs = 4326))
  expect_equal(sev_crs_choose(sf::st_transform(box, 3577))$label, "32755")
  expect_error(sev_crs_choose(sf::st_sfc(crs = 4326)), "no shapes")
  expect_error(sev_crs_choose(sf::st_sfc(sf::st_point(c(1, 1)))), "no coordinate system")
})

test_that("EPSG codes are accepted in the usual forms", {
  expect_equal(sev_check_crs(32755), "32755")
  expect_equal(sev_check_crs("epsg:32755"), "32755")
  expect_error(sev_check_crs("WGS84"), "EPSG code")
})
