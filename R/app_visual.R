## ----------------------------------------------------------------------------------- ##
## REGION ON THE MAP AND TIME WINDOWS ----
## ----------------------------------------------------------------------------------- ##


## Region ----

# Draws a box on the map: drag, or click two corners (also with a finger). The four numbers of
# the page have the region, and the map only shows them.
sev_app_js <- function() "
  // The title of the browser tab follows the work. At the end it stays until the next click.
  $(document).on('shiny:connected', function(){
    Shiny.addCustomMessageHandler('sevTitle', function(x){
      document.title = x.text;
      if(x.ended) $(document).one('click', function(){ document.title = 'severus'; });
    });
  });
  function sevDraw(mapId, inputId){
    var widget = HTMLWidgets.find('#' + mapId);
    if(!widget || !widget.getMap()) return;
    var map = widget.getMap(), el = map.getContainer(), start = null, box = null;
    if(el.sevStop) el.sevStop();
    map.dragging.disable();
    el.style.cursor = 'crosshair';
    function far(e){ return map.latLngToContainerPoint(start).distanceTo(e.containerPoint) > 6; }
    function down(e){ L.DomEvent.preventDefault(e.originalEvent); if(!start) start = e.latlng; }
    function move(e){
      if(!start) return;
      var b = L.latLngBounds(start, e.latlng);
      if(box) box.setBounds(b); else box = L.rectangle(b, {color: '#A63C17', weight: 2}).addTo(map);
    }
    function up(e){
      if(!start || !far(e)) return;
      var b = L.latLngBounds(start, e.latlng);
      stop();
      Shiny.setInputValue(inputId, [b.getWest(), b.getSouth(), b.getEast(), b.getNorth()], {priority: 'event'});
    }
    function key(e){ if(e.key === 'Escape') stop(); }
    function stop(){
      map.off('mousedown', down).off('mousemove', move).off('mouseup', up);
      document.removeEventListener('keydown', key);
      if(box) map.removeLayer(box);
      map.dragging.enable();
      el.style.cursor = '';
      el.sevStop = null;
    }
    el.sevStop = stop;
    map.on('mousedown', down).on('mousemove', move).on('mouseup', up);
    document.addEventListener('keydown', key);
  }
"


# Box from the map, as the package needs it. Maps repeat the world, so longitudes can be out
# of range, and a box can cross the 180 degree meridian.
sev_app_box <- function(west, south, east, north, digits = 3){
  if(east - west >= 360){
    west <- -180
    east <- 180
  }else{
    west <- round(sev_wrap_lon(west), digits)
    east <- round(sev_wrap_lon(east), digits)
    if(east == -180) east <- 180
  }
  c(xmin = west, ymin = round(max(south, -90), digits), xmax = east, ymax = round(min(north, 90), digits))
}


# Box around fires, a little larger
sev_app_fires_box <- function(fires){
  b <- sev_lonlat_box(fires[!sf::st_is_empty(fires), ])
  if(b[["xmin"]] > b[["xmax"]]) b[["xmax"]] <- b[["xmax"]] + 360
  sev_app_box(floor(b[["xmin"]] * 100) / 100, floor(b[["ymin"]] * 100) / 100, ceiling(b[["xmax"]] * 100) / 100, ceiling(b[["ymax"]] * 100) / 100)
}


# Box around the shapes of any file, such as the limits of a country or a park. The file is only
# read: it does not go to the project, and its shapes are not fires.
sev_app_file_region <- function(path, name = basename(path)){

  if(grepl("[.]zip$", name, ignore.case = TRUE)){
    dir <- tempfile("region")
    on.exit(unlink(dir, recursive = TRUE), add = TRUE)
    path <- sev_app_unzip(path, dir)
  }
  sev_app_file_parts(path, needed = c("shx", "prj"))

  x <- sev_read_shapes(path)
  if(!inherits(x, "sf") || all(sf::st_is_empty(x))) stop("The file has no shapes.", call. = FALSE)
  x   <- x[!sf::st_is_empty(x), ]
  box <- sev_app_fires_box(x)
  if(box[["xmin"]] == box[["xmax"]] || box[["ymin"]] == box[["ymax"]]) stop("The shapes of this file have no area, so there is no box around them.", call. = FALSE)
  return(list(name = basename(name), n = nrow(x), box = box))
}


# The four numbers of the page: a region, NULL if they are empty, or an error
sev_app_region <- function(input){
  box <- c(input$xmin, input$ymin, input$xmax, input$ymax)
  if(length(box) == 0 || all(is.na(box))) return(NULL)
  if(length(box) < 4 || anyNA(box)) stop("Fill in the four limits of the region, or none.", call. = FALSE)
  sev_check_bbox(box)
}


sev_app_show_region <- function(map, region, move = TRUE){
  map <- leaflet::removeShape(map, "region")
  if(is.null(region)) return(map)
  east <- region[["xmax"]] + if(region[["xmin"]] > region[["xmax"]]) 360 else 0
  map  <- leaflet::addRectangles(map, region[["xmin"]], region[["ymin"]], east, region[["ymax"]], layerId = "region",
                                 color = "#A63C17", weight = 2, fillOpacity = 0.12)
  if(move) map <- leaflet::fitBounds(map, region[["xmin"]], region[["ymin"]], east, region[["ymax"]])
  return(map)
}


sev_app_region_note <- function(region){
  if(is.null(region)) return("No region: all the fires of the dataset are used.")
  lat    <- (region[["ymin"]] + region[["ymax"]]) / 2
  width  <- sev_box_width(region) * 111.32 * cos(lat * pi / 180)
  height <- (region[["ymax"]] - region[["ymin"]]) * 110.57
  sprintf("About %s km wide and %s km high.", format(signif(width, 2), big.mark = ","), format(signif(height, 2), big.mark = ","))
}


## What was selected ----

# A file or a fire that was selected, always in the same form: an icon, the name in large letters
# and what is known about it. Yellow means selected, here and on the map, and nothing else is
# yellow. It is written again when the selection changes, and then its colour flashes.
sev_app_choice <- function(icon, name, facts = NULL, label = "Selected", action = NULL){
  shiny::div(
    class = "choice",
    shiny::span(class = "choice-icon", `aria-hidden` = "true", shiny::icon(icon)),
    shiny::div(class = "choice-text",
               shiny::div(class = "choice-label", label),
               shiny::div(class = "choice-line", shiny::span(class = "choice-name", name), lapply(facts, shiny::span))),
    action)
}


# In the same place while nothing is selected, to say how to do it
sev_app_no_choice <- function(icon, text){
  shiny::div(class = "choice none", shiny::span(class = "choice-icon", `aria-hidden` = "true", shiny::icon(icon)), shiny::div(class = "choice-text", text))
}


sev_app_fire_facts <- function(fire){
  c(if(is.na(fire$fire_date)) "It has no date, so it cannot be followed" else paste("Started on", fire$fire_date),
    paste(format(round(fire$area_ha), big.mark = ",", trim = TRUE), "ha"))
}


## Coordinate system ----

# What the coordinate system will be, or why it cannot be used
sev_app_crs_note <- function(crs, region = NULL, files = FALSE){

  crs <- trimws(crs %||% "")
  if(crs %in% c("", "auto")){
    if(is.null(region)){
      if(files) return(list(ok = TRUE, text = "It will be chosen from the location of the fires."))
      return(list(ok = NA, text = "With a file, it is chosen from the fires. With an Earth Engine asset, set the region first, or choose a code."))
    }
    x <- sev_crs_choose(region)
    return(list(ok = TRUE, text = if(is.na(x$code)) "This region is large, so it gets its own equal-area projection." else
      sprintf("This region gets %s (EPSG:%s).", sub("^WGS 84 / ", "", sf::st_crs(as.integer(x$code))$Name), x$code)))
  }
  code <- tryCatch(sev_check_crs(crs), error = function(e) NULL)
  if(is.null(code)) return(list(ok = FALSE, text = "This EPSG code is not known."))
  x <- sf::st_crs(as.integer(code))
  if(isTRUE(sf::st_is_longlat(x))) return(list(ok = FALSE, text = paste0(x$Name, " is in degrees. Choose one in metres.")))
  return(list(ok = TRUE, text = paste0(x$Name, ".")))
}


SEV_APP_CRS <- c("Automatic (recommended)" = "auto", "World, equal area (EPSG:6933)" = "6933", "Europe, equal area (EPSG:3035)" = "3035",
                 "United States, equal area (EPSG:5070)" = "5070", "Australia, equal area (EPSG:3577)" = "3577")


## Time windows ----

# Periods before and after one fire, with the same function as the calculation
sev_app_windows <- function(fireDate, satCode, postFireRef, preFireRef, config){

  tmp   <- sev_with(config, datasets = list(example = sev_dataset("example", code = "X")), crs = 4326)
  tasks <- sev_task_generate(satCode = satCode, modisProduct = if(satCode %in% c("MOD", "MYD")) sev_app_modis(satCode, "NBR") else NA,
                             baseIndex = "NBR", severityIndicator = "RBR", burntAreaDataset = "example", referenceYear = 2020,
                             postFireRef = sort(as.numeric(postFireRef)), preFireRef = preFireRef, config = tmp)

  out <- lapply(seq_len(nrow(tasks)), function(i){
    task <- sev_task_get(tasks, i)
    d    <- sev_window_dates(task, fireDate)
    data.frame(name = sev_app_window_name(sev_post_fire_ref(task), preFireRef),
               preStart = d$pre[1], preEnd = d$pre[2], postStart = d$post[1], postEnd = d$post[2])
  })
  return(do.call(rbind, out))
}


sev_app_window_name <- function(end, length) sprintf("Months %d to %d", as.integer(end - length + 1), as.integer(end))


# Longest time after the fire in the lists. In R there is no limit.
SEV_APP_MAX_MONTHS <- 120

# Ends of the windows for the list: fewer as the time after the fire grows
sev_app_months <- function(){
  m    <- c(seq(3, 24, 3), seq(30, 60, 6), seq(72, SEV_APP_MAX_MONTHS, 12))
  year <- m / 12
  stats::setNames(m, paste0(m, " months", ifelse(year %% 1 == 0, sprintf(" (%d %s)", as.integer(year), ifelse(year == 1, "year", "years")), "")))
}


# Ways to divide the work, with the one of the settings
sev_app_batches <- function(batches = "auto"){
  n <- sort(unique(c(1, 2, 4, 8, 16, 32, suppressWarnings(as.integer(batches)))))
  c("Automatic (recommended)" = "auto", "One batch, with all the fires" = "1", stats::setNames(as.character(n[-1]), paste(n[-1], "batches")))
}


# Months of 30 days are shorter than the ones of the calendar. It is seen in long windows.
sev_app_drift <- function(fireDate, postFireRef){
  m <- max(as.integer(postFireRef))
  if(m < 24) return(NULL)
  same <- seq(as.Date(fireDate), by = paste(m, "months"), length.out = 2)[2]
  sprintf(" Months count as 30 days, so %d months end %d days before %s.", m, as.integer(same - (as.Date(fireDate) + 30 * m)), same)
}


# Jobs of a plan that cannot start yet
sev_app_waiting <- function(plan, today = sev_today()){
  day  <- plan$completeOn[plan$ok]
  wait <- day > as.character(today)
  if(!any(wait)) return(NULL)
  now <- if(all(wait)) "None can start now" else paste(sum(!wait), "can start now")
  sprintf(" %s, and %d will wait until %s.", now, sum(wait), if(sum(wait) == 1) paste("the window ends, on", day[wait]) else paste("the windows end, the first on", min(day[wait])))
}


# One line for each window: before the fire, the fire, and after it
sev_app_window_plot <- function(w, fireDate, today = Sys.Date()){

  from  <- min(w$preStart)
  total <- as.numeric(max(w$postEnd) - from)
  at    <- function(d) 100 * as.numeric(d - from) / total
  span  <- function(a, b, class) shiny::div(class = paste("span", class), style = sprintf("left: %.2f%%; width: %.2f%%", at(a), max(at(b) - at(a), 0.6)))

  shiny::div(
    class = "windows",
    shiny::div(class = "keys", shiny::span(class = "key pre"), "Before the fire", shiny::span(class = "key post"), "After the fire",
               shiny::span(class = "key fire"), "Ignition"),
    lapply(seq_len(nrow(w)), function(i) shiny::div(
      class = "window",
      shiny::strong(w$name[i]),
      shiny::div(class = "track", `aria-hidden` = "true", span(w$preStart[i], w$preEnd[i], "pre"), span(w$postStart[i], w$postEnd[i], "post"),
                 shiny::div(class = "fire", style = sprintf("left: %.2f%%", at(fireDate)))),
      shiny::div(class = "detail", sprintf("%s to %s, compared with %s to %s.", w$postStart[i], w$postEnd[i], w$preStart[i], w$preEnd[i]),
                 if(w$postEnd[i] > today) " This window has not ended yet."))))
}


## Lists of satellites and indices ----

sev_app_satellites <- function(){
  s     <- sev_sensors()
  s     <- s[!duplicated(s$satCode), ]
  years <- ifelse(is.na(s$end) | s$end > Sys.Date(), paste("since", format(s$start, "%Y")), paste(format(s$start, "%Y"), "to", format(s$end, "%Y")))
  name  <- sprintf("%s: %s, %d m, %s", s$satCode, s$name, as.integer(s$resolution), years)
  group <- ifelse(grepl("^S2", s$satCode), "Sentinel-2", ifelse(grepl("^HLS", s$satCode), "Landsat and Sentinel-2 together",
           ifelse(s$resolution <= 30, "Landsat", "Large pixels, for very large fires")))
  lapply(split(seq_len(nrow(s)), factor(group, unique(group))), function(i) as.list(stats::setNames(s$satCode[i], name[i])))
}


sev_app_indices <- function(config){
  code <- setdiff(sev_task_values(config)$baseIndex, NA)
  name <- vapply(code, function(x) sev_index_name(x, config) %||% x, "")
  stats::setNames(code, ifelse(name == code, code, paste0(code, ": ", name)))
}


SEV_APP_INDICATORS <- c("RBR: Relativized Burn Ratio" = "RBR", "RDT: relativized delta (as RdNBR)" = "RDT", "DELTA: before minus after (as dNBR)" = "DELTA")
