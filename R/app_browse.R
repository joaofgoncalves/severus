
## ----------------------------------------------------------------------------------- ##
## WINDOW TO CHOOSE FOLDERS AND FILES ----
## ----------------------------------------------------------------------------------- ##


# The app shows its own window, because those of each system can open behind the browser and
# do not exist when R is on a server.


SEV_BROWSE_FILES <- "[.](gpkg|geojson|json|kml|shp|zip)$"


# One way to write paths, with / and without it at the end, except D:/
sev_browse_path <- function(path){
  path <- gsub("\\", "/", trimws(path %||% ""), fixed = TRUE)
  path <- gsub("^\"|\"$", "", path)   # Windows copies paths with quotes
  if(!nzchar(path)) stop("Write or choose a folder.", call. = FALSE)
  if(grepl("^[A-Za-z]:$", path)) path <- paste0(path, "/")
  if(!file.exists(path)) stop("This does not exist: ", path, call. = FALSE)
  normalizePath(path, winslash = "/", mustWork = FALSE)
}


sev_browse_join <- function(dir, name) paste0(sub("/$", "", dir), "/", name)


# The first folder that exists, from the one in the page upwards
sev_browse_start <- function(path){
  path <- normalizePath(if(is.null(path) || !nzchar(trimws(path))) "." else trimws(path), winslash = "/", mustWork = FALSE)
  while(!dir.exists(path)){
    if(dirname(path) == path) return(normalizePath(".", winslash = "/"))
    path <- dirname(path)
  }
  return(path)
}


# Folders, and files with polygons. Hidden ones are left out.
sev_browse_list <- function(dir, files = FALSE){
  name   <- list.files(dir)
  name   <- name[!grepl("^[$]|^System Volume Information$", name)]
  path   <- sev_browse_join(dir, name)[seq_along(name)]
  folder <- dir.exists(path)
  out    <- data.frame(name = name, path = path, folder = folder)
  out    <- out[folder | (files & grepl(SEV_BROWSE_FILES, name, ignore.case = TRUE)), ]
  out[order(!out$folder, tolower(out$name)), ]
}


# Where to start: the folders of the user and the disks
sev_browse_places <- function(){

  tidy <- function(x) normalizePath(x, winslash = "/", mustWork = FALSE)
  if(.Platform$OS.type == "windows"){
    disks <- paste0(LETTERS[-(1:2)], ":/")
    disks <- disks[dir.exists(disks)]
    out   <- c(stats::setNames(c(Sys.getenv("USERPROFILE"), path.expand("~")), c("Home", "Documents")), stats::setNames(disks, sub("/", "", disks)))
  }else{
    out   <- c(Home = path.expand("~"), Computer = "/", Disks = if(dir.exists("/Volumes")) "/Volumes")
  }
  out[] <- tidy(out)
  out[dir.exists(out) & !duplicated(out)]
}


# Folders from the disk to this one, to go back with a click
sev_browse_crumbs <- function(dir){
  all <- dir
  while(dirname(all[1]) != all[1]) all <- c(dirname(all[1]), all)
  name <- basename(all)
  name[1] <- if(nzchar(name[1])) name[1] else sub("(.)/$", "\\1", all[1])   # "D:", and "/" on other systems
  stats::setNames(all, name)
}


## Recent projects ----

# A small text file in the settings folder of R for this user, with one project in each line: the
# time and the folder. It only helps to find projects, so a problem with it is never an error.

SEV_RECENT_MOST <- 15


sev_recent_file <- function() file.path(tools::R_user_dir("severus", "config"), "recent-projects.txt")


sev_recent <- function(){
  none <- data.frame(folder = character(), opened = character())
  tryCatch({
    x <- readLines(sev_recent_file(), encoding = "UTF-8", warn = FALSE)
    x <- x[grepl("^[0-9: -]{19}\t.", x)]
    data.frame(folder = substring(x, 21), opened = substr(x, 1, 19))
  }, error = function(e) none, warning = function(w) none)
}


sev_recent_write <- function(x){
  tryCatch({
    dir.create(dirname(sev_recent_file()), showWarnings = FALSE, recursive = TRUE)
    con <- file(sev_recent_file(), open = "wb")
    on.exit(close(con))
    writeLines(enc2utf8(paste(x$opened, x$folder, sep = "\t")), con, useBytes = TRUE)
  }, error = function(e) NULL, warning = function(w) NULL)
  return(invisible(NULL))
}


# Windows does not distinguish D:/Fires and d:/fires
sev_same_folder <- function(a, b) if(.Platform$OS.type == "windows") tolower(a) == tolower(b) else a == b


# The project that was opened or saved goes to the top
sev_recent_add <- function(folder, time = Sys.time()){
  folder <- normalizePath(folder, winslash = "/", mustWork = FALSE)
  x      <- sev_recent()
  x      <- rbind(data.frame(folder = folder, opened = format(time, "%Y-%m-%d %H:%M:%S")), x[!sev_same_folder(x$folder, folder), ])
  sev_recent_write(utils::head(x, SEV_RECENT_MOST))
}


sev_recent_remove <- function(folder){
  x <- sev_recent()
  sev_recent_write(x[!sev_same_folder(x$folder, folder), ])
}


# "today at 10:20", "yesterday at 18:05", "5 December 2026"
sev_app_when <- function(time, now = Sys.time()){
  time <- as.POSIXct(time, format = "%Y-%m-%d %H:%M:%S")
  if(is.na(time)) return("")
  days <- as.integer(as.Date(format(now, "%Y-%m-%d")) - as.Date(format(time, "%Y-%m-%d")))
  if(days %in% 0:1) return(paste(c("today", "yesterday")[days + 1], "at", format(time, "%H:%M")))
  paste(as.integer(format(time, "%d")), month.name[as.integer(format(time, "%m"))], format(time, "%Y"))
}


sev_has_project <- function(dir) file.exists(sev_browse_join(dir, "severus.yml"))


# Datasets and jobs of a project, without opening it or changing its files. NULL without a project.
sev_browse_about <- function(dir){

  if(!sev_has_project(dir)) return(NULL)
  data <- tryCatch(unlist(lapply(yaml::read_yaml(sev_browse_join(dir, "severus.yml"))$datasets, function(d) d$name)), error = function(e) NULL)
  n    <- tryCatch(sev_browse_jobs(sev_browse_join(dir, "severus.sqlite")), error = function(e) NA)
  on   <- isTRUE(tryCatch(sev_job_running(list(projectDir = dir)), error = function(e) FALSE))
  # A job that was started stays as running in the list if the work stopped
  jobs <- c(done = "done", running = if(on) "running" else "not finished", ready = "to do", waiting = "waiting", failed = "failed", cancelled = "cancelled")
  if(!anyNA(n)) n <- n[intersect(names(jobs), names(n))]

  list(datasets = if(length(data) == 0) "No burned areas yet" else paste(c(utils::head(data, 3), if(length(data) > 3) paste(length(data) - 3, "more")), collapse = ", "),
       jobs     = if(anyNA(n)) "its jobs cannot be read now" else if(sum(n) == 0) "no jobs" else paste0(sev_app_count(sum(n), "job"), ": ", paste(n, jobs[names(n)], collapse = ", ")),
       running  = on)
}


# Number of jobs of each status, only for reading
sev_browse_jobs <- function(path){
  if(!file.exists(path)) return(NULL)
  con <- DBI::dbConnect(RSQLite::SQLite(), path, flags = RSQLite::SQLITE_RO, synchronous = NULL)
  on.exit(DBI::dbDisconnect(con))
  RSQLite::sqliteSetBusyHandler(con, 500)   # the jobs can be writing
  x <- DBI::dbGetQuery(con, "SELECT status, COUNT(*) AS n FROM jobs GROUP BY status")
  stats::setNames(x$n, x$status)
}


# The list at the top of the window. `current` is the project that is open.
sev_recent_page <- function(recent, current = NULL, now = Sys.time()){

  if(nrow(recent) == 0) return(NULL)
  click <- function(input) sprintf("Shiny.setInputValue('%s', this.dataset.path, {priority: 'event'})", input)

  row <- function(folder, opened){
    about <- sev_browse_about(folder)
    open  <- !is.null(current) && sev_same_folder(folder, current)
    shiny::div(
      class = "recent-row",
      shiny::tags$button(
        type = "button", class = if(is.null(about)) "recent gone" else "recent", `data-path` = folder, onclick = click("recentOpen"), disabled = if(is.null(about) || open) NA,
        shiny::span(class = "recent-name", shiny::strong(basename(folder)),
                    if(open) shiny::span(class = "tag", "Open now"), if(isTRUE(about$running)) shiny::span(class = "tag now", "Jobs running")),
        shiny::span(class = "recent-when", sev_app_when(opened, now)),
        shiny::span(class = "recent-path", folder),
        shiny::span(class = "recent-about", if(is.null(about)) "Not found. It was moved or deleted, or its disk is not connected." else paste0(about$datasets, "; ", about$jobs))),
      shiny::tags$button(type = "button", class = "forget", `data-path` = folder, onclick = click("recentForget"),
                         title = "Take out of this list. The folder does not change.", `aria-label` = paste("Take", basename(folder), "out of this list"), "\u00d7"))
  }

  shiny::tagList(
    shiny::h3(class = "browse-title", "Recent projects"),
    shiny::div(class = "recents", Map(row, recent$folder, recent$opened, USE.NAMES = FALSE)),
    shiny::h3(class = "browse-title", "Or look for a folder"))
}


## Window ----

sev_browse_window <- function(files, unsaved = FALSE, region = FALSE){
  shiny::modalDialog(
    title = if(region) "Choose a file with the area of interest" else if(files) "Choose the file with the burned areas" else "Choose the project folder", size = "l", easyClose = TRUE,
    if(region) shiny::p(class = "help", "The region is the box around all the shapes of the file, for example a country, a park or a study area. The file is only read, and its shapes are not used as fires."),
    if(unsaved) shiny::p(class = "note warn", "The Setup page has changes that are not saved. They are lost if you open another project."),
    if(!files) shiny::uiOutput("recent"),
    shiny::uiOutput("browser"),
    footer = shiny::tagList(
      shiny::modalButton("Cancel"),
      if(!files) shiny::actionButton("browseUse", "Use this folder", class = "btn-primary")))
}


# What happens with the folder that is open in the window
sev_browse_note <- function(dir, current = NULL){
  about <- sev_browse_about(dir)
  if(!is.null(current) && sev_same_folder(dir, current)) return(shiny::p(class = "note ok", shiny::strong("This project is open now."), sprintf("%s; %s.", about$datasets, about$jobs)))
  if(!is.null(about)) return(shiny::p(class = "note ok", shiny::strong("This folder has a project."), sprintf("%s; %s. It opens with its settings.", about$datasets, about$jobs)))
  if(dirname(dir) == dir) return(shiny::p(class = "note", "This is a whole disk. Choose or create a folder for the project."))
  shiny::p(class = "note", "There is no project here. A new one can start in this folder, which gets the settings, the list of jobs and the products.")
}


sev_browse_page <- function(dir, files, places, current = NULL){

  to <- function(path, ..., class = "btn btn-sm btn-outline-secondary"){
    shiny::tags$button(type = "button", class = class, `data-path` = path, ...,
                       onclick = "Shiny.setInputValue('browseGo', this.dataset.path, {priority: 'event'})")
  }
  x      <- sev_browse_list(dir, files)
  most   <- 1000
  show   <- utils::head(x, most)
  own    <- show$folder & sev_has_project(show$path)
  crumbs <- sev_browse_crumbs(dir)
  what   <- if(files) "item" else "folder"

  shiny::tagList(
    shiny::div(class = "actions", to(dirname(dir), "Up one folder", disabled = if(dirname(dir) == dir) NA), lapply(names(places), function(nm) to(places[[nm]], nm))),
    shiny::tags$nav(class = "crumbs", `aria-label` = "Folder", lapply(seq_along(crumbs), function(i){
      if(i == length(crumbs)) shiny::strong(`aria-current` = "true", names(crumbs)[i]) else to(crumbs[[i]], names(crumbs)[i], class = NULL)
    })),
    shiny::div(class = "path-row", shiny::textInput("browsePath", shiny::span(class = "visually-hidden", "Path of the folder"), dir),
               shiny::actionButton("browseOpen", "Go", class = "btn-outline-secondary")),
    if(nrow(x) > 12) shiny::tags$input(type = "search", class = "form-control form-control-sm browse-find", `aria-label` = "Find in this folder",
                                       oninput = "sevFind(this)",
                                       placeholder = if(nrow(x) > most) paste("Find in the first", sev_app_count(most, what)) else sprintf("Find in this folder (%s)", sev_app_count(nrow(x), what))),
    shiny::div(
      class = "browse-list",
      if(nrow(x) == 0) shiny::div(class = "empty", if(files) "There are no folders or files with polygons here." else "There are no folders here."),
      lapply(seq_len(nrow(show)), function(i){
        to(show$path[i], shiny::icon(if(show$folder[i]) "folder" else "file"), show$name[i], if(own[i]) shiny::span(class = "tag", "Project"), class = NULL)
      }),
      shiny::div(class = "empty nothing", hidden = NA, "Nothing here with that name."),
      if(nrow(x) > most) shiny::p(class = "help", sprintf("Only the first %s of %s are shown. For the others, write the path above.", format(most, big.mark = ","), sev_app_count(nrow(x), what)))),
    if(!files) sev_browse_note(dir, current),
    if(!files) shiny::div(class = "path-row", shiny::textInput("browseNew", "New folder here (optional)", placeholder = "Name"),
                          shiny::actionButton("browseMake", "Create", class = "btn-outline-secondary")))
}


sev_browse_css <- function() "
  .browse-title { font-size: 0.95rem; font-weight: 600; margin: 1rem 0 0.5rem; }
  .modal-dialog:has(#browser) { margin-top: 1.5rem; margin-bottom: 1.5rem; }
  .modal-content:has(#browser) { max-height: calc(100vh - 3rem); } .modal-content:has(#browser) .modal-body { min-height: 0; overflow-y: auto; }
  .modal-content:has(#browser) .modal-header { padding-bottom: 0.75rem; } .modal-content:has(#browser) .modal-body { padding-top: 0.5rem; padding-bottom: 0.5rem; }
  .modal-content:has(#browser) .browse-title:first-child { margin-top: 0; }
  .browse-list { height: 32vh; } .browse-list:has(> .empty:first-child) { height: auto; min-height: 0; }
  .recents { max-height: 17.5rem; overflow: auto; border: 1px solid #d8d0ca; border-radius: 6px; }
  .recent-row { display: flex; align-items: stretch; border-bottom: 1px solid #ece6e1; } .recent-row:last-child { border-bottom: 0; }
  .recent { flex: 1; min-width: 0; display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 0 1rem; padding: 0.5rem 0.75rem; border: 0; background: none; text-align: left; color: inherit; }
  .recent:not(:disabled):hover, .recent:focus-visible { background: #f3ece7; } .recent:disabled { cursor: default; } .recent.gone strong { color: #5c5550; font-weight: 500; }
  .recent-path, .recent-about, .recent-when { font-size: 0.8rem; color: #5c5550; } .recent-path, .recent-about { grid-column: 1 / -1; overflow-wrap: anywhere; }
  .forget { flex: none; width: 2.5rem; border: 0; background: none; color: #5c5550; font-size: 1.2rem; line-height: 1; } .forget:hover, .forget:focus-visible { background: #f3ece7; color: #A3202B; }
  .tag { display: inline-block; margin-left: 0.5rem; padding: 0 0.45rem; border-radius: 1rem; background: #eef3f0; color: #2F6B4A; font-size: 0.75rem; font-weight: 600; }
  .tag.now { background: #fdf3ee; color: #A63C17; }
  .crumbs { display: flex; flex-wrap: wrap; align-items: center; margin: 0.75rem 0 0.35rem; overflow-wrap: anywhere; }
  .crumbs button { padding: 0; border: 0; background: none; color: #A63C17; text-decoration: underline; }
  .crumbs button::after { content: '/'; display: inline-block; padding: 0 0.4rem; color: #8a7d74; }
  .crumbs + .path-row label { display: none; } .browse-find { margin-bottom: 0.5rem; }
  .browse-list + .note { margin: 0 0 1rem; }
"


# Enter does the same as the button, and the list is filtered while writing
sev_browse_js <- function() "
  $(document).on('keydown', '#browsePath, #browseNew', function(e){
    if(e.key !== 'Enter') return;
    e.preventDefault();
    if(this.id === 'browsePath') return Shiny.setInputValue('browseGo', this.value, {priority: 'event'});
    Shiny.setInputValue('browseNew', this.value);
    document.getElementById('browseMake').click();
  });
  function sevFind(el){
    var text = el.value.trim().toLowerCase(), found = 0, list = el.parentNode.querySelector('.browse-list');
    list.querySelectorAll('button').forEach(function(b){
      b.hidden = !b.dataset.path.split('/').pop().toLowerCase().includes(text);
      if(!b.hidden) found++;
    });
    list.querySelector('.nothing').hidden = found > 0;
  }
"
