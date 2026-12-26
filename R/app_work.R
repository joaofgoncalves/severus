## ----------------------------------------------------------------------------------- ##
## WHAT THE APP IS DOING ----
## ----------------------------------------------------------------------------------- ##


# Everything that takes time is shown in the same way (design in dev/app-messages.md):
# * a mark says where it is done: the logo of Earth Engine for Google, a computer for this one;
# * a ring turns around the mark while it goes on;
# * a box, always in the same corner, has the steps, the time and, at the end, the result.


# All the steps: what is done, if it is done at Google, and what to expect. A test checks that
# the app uses no others.
SEV_APP_STEPS <- list(

  # At Google
  connect  = list("Connect to Google Earth Engine",       TRUE,  "Only needed once each time the app is opened. It takes some seconds."),
  assets   = list("Read the list of your assets",         TRUE,  "Only their names, also inside folders."),
  fields   = list("Read the first 100 fires",             TRUE,  "To find the fields with dates, names and areas."),
  count    = list("Count the fires of each year",         TRUE,  "It is asked once for each dataset, and can take longer for large ones."),
  shapes   = list("Download the shapes of the fires",     TRUE,  "They come in parts of 200 fires."),
  cost     = list("Count the fires of each job",          TRUE,  "One question for each job. No product is made."),
  usage    = list("Ask how much of the quota was used",   TRUE,  "Google adds the work of all your computers and scripts."),
  cancel   = list("Stop the calculations",                TRUE,  "What was already calculated still counts for the quota."),

  # On this computer
  save     = list("Save the settings",                    FALSE, "In severus.yml, in the project folder."),
  file     = list("Read the file",                        FALSE, "Shapes that are not valid are repaired."),
  region   = list("Find the limits of the shapes",        FALSE, "The file is only read. It is not copied to the project."),
  draw     = list("Check the fires and draw the map",     FALSE, "Dates, shapes and overlaps. Many fires take longer."),
  checks   = list("Look at this computer again",          FALSE, "Python, packages and saved logins."),
  metadata = list("Write the metadata files",             FALSE, "The rasters do not change."),
  remove   = list("Remove the jobs from the list",        FALSE, "Product files are kept.")
)


sev_app_at_google <- function(steps) vapply(steps, function(s) SEV_APP_STEPS[[s]][[2]], TRUE)


## Marks ----

# Logo of Earth Engine. The file can be removed (see inst/icons), and then it is a cloud.
sev_app_gee_icon <- function(...){
  file <- system.file("icons", "earthengine.svg", package = "severus")
  svg  <- if(nzchar(file)) readLines(file, warn = FALSE) else
    "<svg viewBox=\"0 0 24 24\" fill=\"#4285F4\" aria-hidden=\"true\"><path d=\"M7 19a5 5 0 0 1-.6-9.96A6.5 6.5 0 0 1 18.9 10.5 4.3 4.3 0 0 1 18 19Z\"/></svg>"
  shiny::tags$i(class = "gee-icon", ..., shiny::HTML(svg))
}


sev_app_computer_icon <- function(){
  shiny::tags$i(class = "computer-icon", shiny::HTML(
    "<svg viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"currentColor\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\" aria-hidden=\"true\"><rect x=\"3\" y=\"4\" width=\"18\" height=\"12\" rx=\"1.5\"/><path d=\"M8 20h8M12 16v4\"/></svg>"))
}


# Where something is done, or comes from. With `busy`, the ring turns.
sev_app_where <- function(gee = FALSE, busy = FALSE, small = FALSE){
  shiny::span(class = paste(c("where", if(isTRUE(gee)) "at-google", if(busy) "busy", if(small) "small"), collapse = " "),
              if(isTRUE(gee)) sev_app_gee_icon() else sev_app_computer_icon(),
              shiny::span(class = "visually-hidden", if(isTRUE(gee)) "Google Earth Engine:" else "This computer:"))
}


# Something that is going on, in one line, for a part of the page that is still empty
sev_app_waiting_line <- function(text, gee = FALSE){
  shiny::div(class = "wait-line", role = "status", sev_app_where(gee, busy = TRUE), shiny::span(text))
}


# The part of the Setup page with the checks, before Python is found
sev_app_looking <- function() sev_app_waiting_line("Looking at this computer: Python, packages and saved logins. It takes some seconds.")


# Where a dataset is: at Google or on this computer
sev_app_source <- function(dataset){
  gee <- is.null(dataset$file)
  shiny::div(class = "source", sev_app_where(gee, small = TRUE),
             shiny::span(if(!gee) paste("File", dataset$file) else paste(if(sev_app_is_public(dataset)) "Public dataset" else "Asset", dataset$asset)))
}


## The box ----

# "8 s", "1 min 05 s"
sev_app_seconds <- function(x){
  x <- max(0, floor(as.numeric(x)))
  if(x < 60) sprintf("%d s", as.integer(x)) else sprintf("%d min %02d s", as.integer(x %/% 60), as.integer(x %% 60))
}


# Time left, from the time that the first part took. Only when it can be more than a guess.
sev_app_left <- function(seconds, share){
  if(is.null(share) || share < 0.05 || share >= 1 || seconds < 2) return(NULL)
  left <- seconds * (1 - share) / share
  if(left < 5) return(NULL)
  paste("about", if(left < 90) sprintf("%d s", as.integer(5 * ceiling(left / 5))) else sprintf("%d min", as.integer(ceiling(left / 60))), "left")
}


# The box while something goes on. `at` is the step of now, and `took` the seconds of the
# others. The time is counted in the browser, so it moves while R is busy.
sev_app_working <- function(title, steps, at = 1, took = NULL, note = NULL, share = NULL, seconds = 0){

  gee  <- sev_app_at_google(steps)
  line <- function(i){
    s     <- SEV_APP_STEPS[[steps[i]]]
    state <- if(i < at) "done" else if(i == at) "now" else "later"
    time  <- took[steps[i]]
    shiny::tags$li(
      class = state,
      shiny::div(class = "step-line", shiny::span(s[[1]]), if(gee[i]) sev_app_gee_icon(),
                 if(state == "done" && !is.null(time) && !is.na(time) && time >= 1) shiny::span(class = "time", sev_app_seconds(time))),
      if(state == "now") shiny::div(class = "why", note %||% s[[3]]),
      if(state == "now" && !is.null(share)) shiny::div(class = "bar thin", shiny::div(style = sprintf("width: %.0f%%", 100 * min(share, 1)))))
  }

  shiny::div(
    class = paste("said working", if("draw" %in% steps) "for-map"),
    sev_app_where(gee[at], busy = TRUE),
    shiny::div(
      class = "said-text",
      shiny::div(class = "said-title", shiny::strong(role = "status", title), shiny::span(class = "time clock", `data-from` = round(seconds, 1), sev_app_seconds(seconds))),
      shiny::tags$ol(class = "steps", lapply(seq_along(steps), line)),
      shiny::p(class = "why", if(gee[at]) "The app is not stuck: R is waiting for Google." else "The app is not stuck: R is working.", " Other buttons answer when this ends.")))
}


# The box with a result. `kind` is "done", "error" or "note". The first text is the title.
# `ready` is what was done before an error.
sev_app_said <- function(text, kind = "done", ready = NULL){
  shiny::div(
    class = paste("said", kind),
    shiny::span(class = "sign", `aria-hidden` = "true", c(done = "\u2713", error = "!", note = "i")[[kind]]),
    shiny::div(class = "said-text", role = if(kind == "error") "alert" else "status",
               if(length(text) == 1) shiny::div(text) else shiny::tagList(shiny::strong(text[1]), lapply(text[-1], shiny::div)),
               if(length(ready) > 0) shiny::div(class = "ready", lapply(ready, shiny::div))))
}


# The work of one page. R does one thing at a time, so there is one box: work that starts inside
# other work adds its steps to it. It closes when the page has the results and not before,
# because the checks and the map are made last. `connected` says if there is a connection.
sev_app_work <- function(session, connected = function() TRUE){

  w      <- new.env()
  w$open <- FALSE
  w$box  <- 0
  show   <- function(ui, ...) shiny::showNotification(ui, ..., id = paste0("sevBox", w$box), session = session)
  hide   <- function() if(w$box > 0) shiny::removeNotification(paste0("sevBox", w$box), session = session)
  # Another number each time: a box that is closing cannot be used again
  renew  <- function(){ hide(); w$box <- w$box + 1 }
  since  <- function(time) as.numeric(difftime(Sys.time(), time, units = "secs"))
  draw   <- function() show(sev_app_working(w$title, w$steps, w$at, w$took, w$note, w$share, since(w$start)), duration = NULL, closeButton = FALSE)

  # Result and errors stay in the box. Errors, until they are closed or something else starts.
  result <- function(said, failed){
    if(length(failed) > 0)    show(sev_app_said(failed, "error", ready = said), duration = NULL, type = "error")
    else if(length(said) > 0) show(sev_app_said(said), duration = 10)
    else hide()
  }

  close <- function(){
    if(!w$open) return()
    w$open <- FALSE
    # Where it stopped is as important as why
    if(length(w$failed) > 0 && w$failedAt > 1) w$failed <- c(sprintf("Stopped at: %s", w$stopped), w$failed)
    result(w$said, w$failed)
  }

  go <- function(at){
    if(at == w$at) return()
    w$took[w$steps[w$at]] <- since(w$from)
    # Steps that were not needed
    skip <- setdiff(seq_len(at - 1), c(seq_len(w$at)))
    if(length(skip) > 0) w$steps <- w$steps[-skip]
    w$at   <- at - length(skip)
    w$from <- Sys.time()
  }

  list(
    begin = function(title, steps){
      if(!w$open){
        # Most of these need a connection, and only the first one has to wait for it
        google <- which(sev_app_at_google(steps))
        if(length(google) > 0 && !("connect" %in% steps) && !connected()) steps <- append(steps, "connect", google[1] - 1)
        renew()
        w$open  <- TRUE
        w$title <- title
        w$steps <- steps
        w$at    <- 1
        w$start <- w$from <- Sys.time()
        w$took  <- numeric()
        w$note  <- w$share <- w$said <- w$failed <- w$part <- NULL
        w$depth <- 0
        w$ending <- FALSE
      }else{
        w$steps <- c(w$steps, setdiff(steps, w$steps))
        at <- match(steps[1], w$steps)
        if(at > w$at) go(at)
        w$note <- w$share <- NULL
      }
      w$depth <- w$depth + 1
      draw()
    },

    # `part` is where one of several parts, such as years, starts and ends in all the step:
    # c(0.2, 0.5). `note` is then its name.
    step = function(id, note = NULL, part = NULL){
      if(!w$open) return(invisible())
      if(!(id %in% w$steps)) w$steps <- append(w$steps, id, w$at - (id == "connect"))
      go(match(id, w$steps))
      w$part  <- if(!is.null(part)) list(from = part[1], to = part[2], name = note)
      w$note  <- note
      w$share <- if(!is.null(part) && part[1] > 0) part[1]
      draw()
    },

    # From sev_progress(), in the functions of the package
    progress = function(p){
      if(!w$open) return(invisible())
      share   <- if(p$total > 0) p$done / p$total else 1
      if(!is.null(w$part)) share <- w$part$from + share * (w$part$to - w$part$from)
      w$share <- share
      w$note  <- paste(c(paste0(if(!is.null(w$part)) paste0(w$part$name, ": "), format(p$done, big.mark = ","), " of ", sev_app_count(p$total, p$what)),
                         sev_app_left(since(w$from), share)), collapse = ", ")
      draw()
    },

    tell = function(...){
      if(w$open) return(w$said <- c(w$said, ...))
      renew()
      result(c(...), NULL)
    },
    fail = function(text){
      if(!w$open){
        renew()
        return(result(NULL, text))
      }
      if(is.null(w$failed)){
        w$failedAt <- w$at
        w$stopped  <- SEV_APP_STEPS[[w$steps[w$at]]][[1]]
      }
      w$failed <- c(w$failed, text)
    },

    finish = function(){
      w$depth <- w$depth - 1
      if(w$depth > 0 || w$ending) return(invisible())
      w$ending <- TRUE
      session$onFlushed(close, once = TRUE)
    },
    open = function() w$open
  )
}


## Connection ----

# State of the connection, in the bar at the top of all pages
sev_app_connection <- function(online, project = NULL){
  meaning <- "This logo marks everything that is done at Google. The rest is done on the computer where R is running."
  if(online){
    return(bslib::tooltip(shiny::span(class = "connection on", tabindex = "0", sev_app_gee_icon(), "Connected"),
                          paste0("Connected to Google Earth Engine", if(!is.null(project)) paste(", with the project", project), ". ", meaning), placement = "bottom"))
  }
  bslib::tooltip(shiny::tags$button(type = "button", class = "connection", onclick = "Shiny.setInputValue('connectNow', Date.now(), {priority: 'event'})",
                                    sev_app_gee_icon(), "Connect"),
                 paste("Connect to Google Earth Engine with the saved settings. The app also does it by itself when it is needed.", meaning), placement = "bottom")
}


## Style and behaviour in the browser ----

sev_app_work_css <- function() "
  :root { --shiny-pulse-background: linear-gradient(120deg, transparent, #A63C17, #C4511F, transparent); --shiny-spinner-color: #A63C17; }
  .gee-icon, .computer-icon { flex: none; display: inline-flex; font-style: normal; }
  .gee-icon svg { width: 1.35rem; height: 1.35rem; }
  .computer-icon svg { width: 1.3rem; height: 1.3rem; color: #5c5550; }
  .btn .gee-icon svg { width: 1.05em; height: 1.05em; }
  .btn .gee-icon { vertical-align: -0.15em; margin-right: 0.4rem; }
  .btn-primary .gee-icon svg, .btn-danger .gee-icon svg { fill: currentColor; }
  a > .gee-icon svg { width: 1.05em; height: 1.05em; } a:has(> .gee-icon) { display: inline-flex; gap: 0.35rem; align-items: center; }

  .where { position: relative; flex: none; display: inline-grid; place-items: center; width: 2.5rem; height: 2.5rem; }
  .where.small { width: 1.5rem; height: 1.5rem; } .where.small svg { width: 1.05rem; height: 1.05rem; }
  .where.busy::before { content: ''; position: absolute; inset: 0; border: 3px solid #e8e2dd; border-top-color: #A63C17; border-radius: 50%; animation: sev-turn 1s linear infinite; }
  .where.at-google.busy::before { border-color: #dbe6fb; border-top-color: #4285F4; }
  @keyframes sev-turn { to { transform: rotate(360deg); } }
  @media (prefers-reduced-motion: reduce) { .where.busy::before { animation-duration: 4s; } }
  .recalculating.recalculating:has(> .wait-line), .recalculating.recalculating.recalculating > .wait-line { opacity: 1; }
  #connection { --shiny-fade-opacity: 1; }
  .wait-line { display: flex; gap: 0.75rem; align-items: center; color: #5c5550; }

  .btn[data-busy] { white-space: nowrap; }
  .btn[aria-busy=true] { pointer-events: none; font-size: 0; padding: 0 1.1rem; display: inline-flex; align-items: center; justify-content: center; }
  .btn[aria-busy=true] > .action-icon, .btn[aria-busy=true] > .gee-icon { display: none; }
  .busy-text { display: inline-flex; gap: 0.5rem; align-items: center; font-size: 0.95rem; }
  .btn-sm .busy-text { font-size: 0.83rem; }
  .busy-text .where { width: 1.4rem; height: 1.4rem; margin: -0.1rem 0; }
  .busy-text .where::before { border-width: 2px; }
  .busy-text .where .gee-icon { margin: 0; vertical-align: 0; } .busy-text .where svg { width: 0.75rem; height: 0.75rem; }
  .btn-primary .busy-text .where.busy::before { border-color: rgba(255,255,255,0.35); border-top-color: #fff; }

  /* The names are repeated because the theme also does it */
  #shiny-notification-panel#shiny-notification-panel#shiny-notification-panel { width: 28rem; max-width: 100%; right: 0; bottom: 0; padding: 0 1rem 1rem; }
  .shiny-notification.shiny-notification.shiny-notification { opacity: 1; margin: 0.5rem 0 0; padding: 0.9rem 1rem; color: #2B2420; background: #fff; border: 1px solid #d8d0ca; border-radius: 8px;
                        box-shadow: 0 6px 24px rgba(43,36,32,0.18); font-size: 0.9rem; }
  .shiny-notification.shiny-notification.shiny-notification-error { background: #fdf1f1; border-color: #dba6aa; }
  .shiny-notification.shiny-notification .shiny-notification-close { color: #5c5550; }
  .said { display: flex; gap: 0.85rem; align-items: flex-start; overflow-wrap: anywhere; }
  .said-text { flex: 1; min-width: 0; }
  .said .ready { position: relative; margin-top: 0.5rem; padding: 0.5rem 0 0 1.4rem; border-top: 1px solid #ecc9cc; }
  .said .ready::before { content: '\\2713'; position: absolute; left: 0; color: #2F6B4A; font-weight: 700; }
  .said.done .said-text, .said.error .said-text { padding-right: 1.25rem; align-self: center; }
  .said-title { display: flex; gap: 0.75rem; justify-content: space-between; align-items: baseline; }
  .said .time { flex: none; margin-left: auto; color: #5c5550; font-size: 0.8rem; font-variant-numeric: tabular-nums; }
  .sign { flex: none; display: inline-grid; place-items: center; width: 1.6rem; height: 1.6rem; border-radius: 50%; background: #2F6B4A; color: #fff; font-weight: 700; font-size: 0.9rem; }
  .error > .sign { background: #A3202B; } .note > .sign { background: #8A5A00; }
  .steps { list-style: none; margin: 0.5rem 0 0.6rem; padding: 0; }
  .steps li { position: relative; padding: 0.15rem 0 0.15rem 1.4rem; }
  .steps li::before { position: absolute; left: 0; top: 0.15rem; font-weight: 700; }
  .steps .done::before { content: '\\2713'; color: #2F6B4A; }
  .steps .now::before { content: ''; left: 0.15rem; top: 0.55rem; width: 0.55rem; height: 0.55rem; border-radius: 50%; background: #A63C17; }
  .steps .later::before { content: ''; left: 0.15rem; top: 0.55rem; width: 0.55rem; height: 0.55rem; border-radius: 50%; border: 1.5px solid #8a7d74; }
  .steps .now .step-line { font-weight: 600; } .steps .later { color: #5c5550; } .steps .later .gee-icon { opacity: 0.55; }
  .step-line { display: flex; gap: 0.4rem; align-items: center; } .step-line .gee-icon svg { width: 0.95rem; height: 0.95rem; }
  .why { margin: 0; color: #5c5550; font-size: 0.82rem; font-variant-numeric: tabular-nums; }
  .steps .bar.thin { margin: 0.35rem 0 0.2rem; } .steps .bar > div { background: #4285F4; transition: width 0.3s; }
  #fireMap { transition: opacity 0.2s; }
  body:has(.said.working.for-map) #fireMap { opacity: 0.35; }

  .connection { display: inline-flex; gap: 0.45rem; align-items: center; margin: 0.35rem 0.25rem; padding: 0.2rem 0.75rem; border: 1px solid rgba(255,255,255,0.35); border-radius: 1rem;
                background: none; color: #fff; font-size: 0.85rem; }
  .connection .gee-icon svg { width: 1.05rem; height: 1.05rem; }
  .connection:not(.on) .gee-icon { filter: grayscale(1) brightness(1.6); }
  .connection.on { background: #fff; border-color: #fff; color: #2B2420; }
  button.connection:hover, .connection:focus-visible { border-color: #fff; background: rgba(255,255,255,0.14); } .connection.on:focus-visible { background: #fff; outline: 2px solid #C4511F; }

  .source { display: flex; gap: 0.5rem; align-items: center; font-size: 0.875rem; color: #5c5550; overflow-wrap: anywhere; min-width: 0; }
  .years { margin: 0.25rem 0 1rem; font-size: 0.8rem; color: #5c5550; font-variant-numeric: tabular-nums; }
  .years .columns { display: flex; gap: 2px; align-items: flex-end; height: 3.5rem; border-bottom: 1px solid #d8d0ca; }
  .years .year { position: relative; flex: 1; max-width: 1.5rem; height: 100%; display: flex; align-items: flex-end; }
  .years .year > div { width: 100%; min-height: 2px; background: #cfc5bd; border-radius: 4px 4px 0 0; }
  .years .year.chosen > div { background: #C4511F; } .years .year:hover > div { filter: brightness(0.85); } .years .year > .none { min-height: 0; }
  .years .year:hover::after { content: attr(data-tip); position: absolute; bottom: calc(100% + 0.2rem); left: 50%; transform: translateX(-50%); z-index: 3; padding: 0.15rem 0.5rem;
                              background: #2B2420; color: #fff; border-radius: 4px; white-space: nowrap; pointer-events: none; }
  .years .year:nth-child(-n+4):hover::after { left: 0; transform: none; } .years .year:nth-last-child(-n+4):not(:first-child):hover::after { left: auto; right: 0; transform: none; }
  .years .ends { display: flex; justify-content: space-between; padding-top: 0.2rem; }

  .stages { display: flex; flex-wrap: wrap; gap: 0.2rem 1.1rem; margin: 0.55rem 0 0.1rem; padding: 0; list-style: none; font-size: 0.85rem; color: #5c5550; }
  .stages li { display: inline-flex; gap: 0.35rem; align-items: center; }
  .stages li::before { content: ''; width: 0.55rem; height: 0.55rem; border-radius: 50%; border: 1.5px solid #8a7d74; }
  .stages .now { color: #2B2420; font-weight: 600; } .stages .now::before { background: #A63C17; border-color: #A63C17; }
  .stages .done::before { content: '\\2713'; width: auto; height: auto; border: 0; color: #2F6B4A; font-weight: 700; line-height: 1; }
  .stages .gee-icon svg { width: 0.95rem; height: 0.95rem; }
"


# The clock of the box, and the buttons that were pressed. R answers nothing while it works, so
# both are done by the browser.
sev_app_work_js <- function() "
  setInterval(function(){
    document.querySelectorAll('.clock').forEach(function(el){
      if(!el.sevStart) el.sevStart = Date.now() - 1000 * parseFloat(el.dataset.from || 0);
      var s = Math.floor((Date.now() - el.sevStart) / 1000);
      el.textContent = s < 60 ? s + ' s' : Math.floor(s / 60) + ' min ' + ('0' + s % 60).slice(-2) + ' s';
    });
  }, 500);
  // Shiny adds this button again without what it does
  $(document).on('click', '[id^=shiny-notification-sevBox] > .shiny-notification-close', function(){
    Shiny.notifications.remove(this.parentNode.id.replace('shiny-notification-', ''));
  });
  // Pressed until R is free again. A second click would do the work twice.
  document.addEventListener('click', function(e){
    var b = e.target.closest && e.target.closest('.btn[aria-busy=true]');
    if(b){ e.stopPropagation(); e.preventDefault(); }
  }, true);
  $(document).on('click', '.btn[data-busy]', function(){
    if(this.getAttribute('aria-busy') === 'true') return;
    var logo = $(this).find('.gee-icon:visible').first().clone().removeAttr('data-display-if').removeAttr('style');
    // The same size, so nothing moves below
    this.style.minWidth = this.offsetWidth + 'px'; this.style.minHeight = this.offsetHeight + 'px';
    this.setAttribute('aria-busy', 'true');
    $('<span class=\"busy-text\"></span>')
      .append($('<span class=\"where busy\"></span>').toggleClass('at-google', logo.length > 0).append(logo))
      .append(document.createTextNode(this.dataset.busy)).appendTo(this);
  });
  $(document).on('shiny:idle shiny:disconnected', function(){
    setTimeout(function(){
      if(document.documentElement.classList.contains('shiny-busy')) return;
      $('.btn[aria-busy=true]').css({minWidth: '', minHeight: ''}).removeAttr('aria-busy').children('.busy-text').remove();
    }, 200);
  });
"
