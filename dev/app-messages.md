# What the app says while it works: design note

Written for version 1.1.0, December 2026. The author asked for it after seeing that **Use these
fires** stopped the page for a while without saying why.

## The problem

R does one thing at a time. While it waits for Google, the page cannot answer, and the app had
different ways to say so: a line at the bottom of the page, a window, a grey map, or nothing. A user
could not tell a slow answer from an app that is stuck.

## Rules

1. **Where it is done is always visible.** The logo of Earth Engine marks everything that is done at
   Google: buttons that ask something, steps, sources of data, and the state of the connection. A
   computer marks what is done where R is running. Nothing else has the logo, or it stops meaning
   something.
2. **A ring that turns around the mark means that it is going on.** Without a ring, it is a
   source or a place.
3. **One box, always in the same corner.** It lists all the steps from the start, so the user knows
   what to expect: those that ended with their time, the one of now with the reason or how much is
   ready, and those that come next. The same box then gives the result.
4. **The box closes when the page has the results**, and not when the function ends. The checks and
   the map are made after it.
5. **Time left is only given if it can be calculated**, from the parts that are ready. Without that,
   the text says "some seconds" and the clock runs.
6. **Errors say where it stopped, why, and what was done before.** They stay until they are closed.
7. **A button that was pressed says so at once**, and does nothing until R is free. A second click would do the
   work again.
8. **Data from Google say when they were read**, because they are not read again by themselves.

Work of minutes or hours (**Run**, **Start**) goes to another R process, with the bar at the top
of all pages. The bar uses the same marks, and lists the parts of the work.

## Pieces

All are in `R/app_work.R`, with their style and the little JavaScript they need.

| Piece | What it is |
|---|---|
| `SEV_APP_STEPS` | Every step: its text, if it is at Google, and what to expect. New steps go here |
| `attempt(expr, title, steps)` | In the server. Opens the box, runs, shows errors, closes it |
| `work$step(id)`, `tell(...)` | Go to a step; what the result says. The first text is the title |
| `sev_progress(done, total)` | In the functions of the package. It says how much is ready |
| `sev_app_where()`, `sev_app_waiting_line()`, `sev_app_source()` | The mark, alone or with a line of text |
| `sev_app_button(gee = , busy = )` | Button with the logo, and its text while R works |
| `sev_app_connection()` | The state of the connection, in the bar at the top |
| `sev_app_signin_window()` | What to do when the login is missing or has expired: a button where R and the browser are on the same computer, numbered steps with the lines for R on a server |

Details that are not obvious:

- `showNotification()` reaches the browser while R is busy, but outputs do not. So the box is a
  notification that is written again at each step, and the clock runs in the browser.
- `sev_progress()` is a signal, not a message or a function that is passed on. Functions of the
  package do not know the app, and nothing changes in R code.
- Work can start inside other work: **Use these fires** also shows them. The second one adds its
  steps to the box that is open.
- Steps that were not needed leave the list. *Connect* is only there when there is no connection.
- A notification that is closing cannot be used again, so each box has a new number.

## Alternatives that were not used

- **Another R process for each question** (`shiny::ExtendedTask`). The page would stay free, but
  each process needs its own connection, which takes as long as many of the questions, and answers
  could arrive in another order. The app is a thin layer, and this would not be thin.
- **`shiny::withProgress()`**. It has one line of text and a bar, no list of steps, and no result.
- **A window in the middle**. It hides the page, and most waits are of some seconds.

## Check it without Google

`dev/app-demo.R` opens the app with stand-ins that are slow on purpose. It can also fail on purpose.
The pictures of the README and of the first guide come from it.
