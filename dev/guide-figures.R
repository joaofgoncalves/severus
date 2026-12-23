# Figures of vignettes/follow.Rmd, from the results of guide-fires.R. Run it from the package
# folder. Nothing is calculated in Google Earth Engine.
#
# folder: where the results are

guide_figures <- function(folder){

  names  <- c(Greece      = "Greece: conifer forest and shrubs",
              Brazil      = "Brazil: savanna",
              Canada_snow = "Canada: boreal forest",
              SouthAfrica = "South Africa: shrubs and grass")
  color  <- c(burned = "#B5451B", control = "#2A6FBB")
  ink    <- "grey25"
  read   <- function(name) readRDS(file.path(folder, paste0(name, ".rds")))
  values <- function(m, area){
    s <- m$stats[m$stats$layer == "RBR" & m$stats$area == area, ]
    s <- s[order(s$month), ]
    s[s$n == 0, c("median", "p25", "p75")] <- NA
    s
  }

  grDevices::png("vignettes/figures/regions.png", 1500, 1100, res = 170)
  graphics::par(mfrow = c(2, 2), mar = c(3.6, 3.8, 2.4, 0.8), mgp = c(2.3, 0.7, 0), cex = 0.8,
                col.axis = ink, col.lab = ink, col.main = ink, fg = "grey60")
  for(i in seq_along(names)){
    m <- read(names(names)[i])
    graphics::plot(NA, xlim = c(3, 24), ylim = c(-0.2, 0.6), xaxt = "n", las = 1, bty = "l",
                   xlab = "Months after the fire", ylab = "RBR", main = names[[i]], font.main = 1)
    graphics::axis(1, seq(3, 24, 3))
    graphics::abline(h = 0, col = "grey75")

    if(names(names)[i] == "Canada_snow"){
      t <- values(read("Canada"), "burned")
      graphics::lines(t$month, t$median, type = "b", pch = 1, lwd = 1.5, lty = 2, col = "grey50")
      graphics::text(15.5, -0.1, "Burned, snow not masked", col = "grey40", cex = 0.85)
    }
    for(a in rev(names(color))){
      t <- values(m, a)
      x <- t$month + if(a == "burned") 0 else 0.25
      graphics::segments(x, t$p25, x, t$p75, lwd = 5, lend = 1, col = grDevices::adjustcolor(color[[a]], 0.3))
      graphics::lines(x, t$median, type = "b", pch = 19, lwd = 2, col = color[[a]])
    }
    if(i == 1){
      graphics::legend("topright", c("Burned", "Unburned ring"), col = color, lwd = 2, pch = 19, bty = "n", text.col = ink)
    }
  }
  grDevices::dev.off()

  # Maps of the first fire. Positive values are severity, so there is only one direction.
  r <- read("Greece")$rasters
  r <- r[r$layer == "RBR" & r$area == "burned" & r$month %in% c(3, 12, 24), ]
  r <- r[order(r$month), ]
  x <- terra::rast(r$path) / 10000
  names(x) <- paste(r$month, "months")
  color <- grDevices::hcl.colors(100, "Oranges", rev = TRUE)
  grDevices::png("vignettes/figures/maps.png", 1500, 520, res = 170)
  graphics::layout(matrix(1:3, 1), widths = c(1, 1, 1.25))
  for(i in 1:3){
    terra::plot(x[[i]], range = c(0, 0.6), fill_range = TRUE, axes = FALSE, box = FALSE, legend = i == 3, col = color,
                main = names(x)[i], font.main = 1, col.main = ink, mar = c(0.5, 0.5, 2.5, if(i == 3) 6 else 0.5))
  }
  grDevices::dev.off()

  # The README has the same maps
  file.copy("vignettes/figures/maps.png", "man/figures/severity.png", overwrite = TRUE)
}
