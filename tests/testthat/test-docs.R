# The README and the guides must follow the package. They are only in the source folder.

docs_file <- function(...){
  path <- testthat::test_path("..", "..", ...)
  skip_if(!all(file.exists(path)), "not in the source folder")
  path
}

# R code of a document, block by block
docs_code <- function(path){
  x     <- readLines(path, encoding = "UTF-8", warn = FALSE)
  start <- grep("^```(r|\\{r.*\\})\\s*$", x)
  end   <- grep("^```\\s*$", x)
  lapply(start, function(i) x[seq_len(min(end[end > i]) - i - 1) + i])
}

# Calls to functions of the package, also inside other calls
docs_calls <- function(x){
  if(is.call(x)){
    name <- x[[1]]
    if(is.call(name) && length(name) == 3 && identical(name[[2]], as.name("severus"))) name <- name[[3]]
    own  <- if(is.name(name) && startsWith(as.character(name), "sev_")) list(list(name = as.character(name), args = setdiff(names(x), "")))
    return(c(own, unlist(lapply(as.list(x), docs_calls), recursive = FALSE)))
  }
  if(is.expression(x)) return(unlist(lapply(as.list(x), docs_calls), recursive = FALSE))
  NULL
}

test_that("the code of the README and the guides uses functions and arguments that exist", {
  files <- c(docs_file("README.md"), list.files(docs_file("vignettes"), "[.]Rmd$", full.names = TRUE))
  n <- 0
  for(file in files) for(code in docs_code(file)){
    for(call in docs_calls(parse(text = code))){
      where <- paste0(basename(file), ": ", call$name)
      expect_true(call$name %in% getNamespaceExports("severus"), label = paste(where, "is exported"))
      args <- names(formals(getExportedValue("severus", call$name)))
      if(!("..." %in% args)) expect_equal(setdiff(as.character(call$args), args), character(), label = paste(where, "arguments that do not exist"))
      n <- n + 1
    }
  }
  expect_gt(n, 40)
})

test_that("links and pictures of the README exist, and it has no private details", {
  readme <- docs_file("README.md")
  text   <- paste(readLines(readme, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  link   <- gsub("^\\]\\(|\\)$", "", unlist(regmatches(text, gregexpr("\\]\\([^)]+\\)", text))))
  local  <- link[!grepl("^(https?:|#)", link)]
  expect_gt(length(local), 5)
  expect_equal(local[!file.exists(file.path(dirname(readme), local))], character())

  # Links to a title of the same page, as GitHub writes them
  title <- grep("^#+ ", strsplit(text, "\n")[[1]], value = TRUE)
  title <- gsub(" ", "-", gsub("[^a-z0-9 -]", "", tolower(sub("^#+ ", "", title))))
  expect_equal(setdiff(sub("^#", "", grep("^#", link, value = TRUE)), title), character())
  # The app opens this one
  expect_true("guides" %in% title)
  expect_false(grepl("[A-Za-z0-9._]+@[A-Za-z0-9.]+[.][a-z]{2,}|C:/Users/", text))
})

test_that("the README names all the steps of the app and all the guides", {
  text <- paste(readLines(docs_file("README.md"), encoding = "UTF-8", warn = FALSE), collapse = "\n")
  for(page in c("Setup", "Fires", "Plan", "Jobs", "Products")) expect_match(text, paste0("**", page, ".**"), fixed = TRUE)
  for(guide in list.files(docs_file("vignettes"), "[.]Rmd$")) expect_match(text, paste0("vignettes/", guide), fixed = TRUE)
})
