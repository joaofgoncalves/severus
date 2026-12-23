# A square of `size` degrees
square <- function(x, y, size = 0.02){
  sf::st_polygon(list(cbind(x + c(0, size, size, 0, 0), y + c(0, 0, size, size, 0))))
}

# Three fires in south-east Australia: two close together, ignition dates months apart
shapes <- function(..., crs = 4326){
  geom <- sf::st_sfc(square(148.00, -36), square(148.05, -36), square(149.5, -36.5), crs = 4326)
  sf::st_transform(sf::st_sf(..., geometry = geom), crs)
}
