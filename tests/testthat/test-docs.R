# The README and the guides must follow the package. They are only in the source folder.

docs_file <- function(...){
  path <- testthat::test_path("..", "..", ...)
  # An installed package can have the README, but not the guides
  skip_if(!all(file.exists(c(path, testthat::test_path("..", "..", "vignettes")))), "not in the source folder")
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

test_that("functions of other packages in the README and the guides exist", {
  files <- c(docs_file("README.md"), list.files(docs_file("vignettes"), "[.]Rmd$", full.names = TRUE))
  text  <- unlist(lapply(files, readLines, encoding = "UTF-8", warn = FALSE))
  calls <- unique(unlist(regmatches(text, gregexpr("(rgee|reticulate)::[A-Za-z_]+", text))))
  expect_gt(length(calls), 4)
  for(call in strsplit(calls, "::")) expect_true(call[2] %in% getNamespaceExports(call[1]), label = paste(call, collapse = "::"))
})

test_that("no document has private details", {
  files <- c(docs_file("README.md"), docs_file("NEWS.md"), docs_file("CLAUDE.md"),
             list.files(docs_file("vignettes"), "[.]Rmd$", full.names = TRUE))
  private <- c(email           = "[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+[.][A-Za-z]{2,}",
               userFolder      = "([A-Za-z]:[/\\\\]+Users|/home|/Users)[/\\\\]+[A-Za-z0-9]",
               loginCode       = "4/[01][A-Za-z0-9_-]{20,}",
               token           = "ya29[.]|1//[A-Za-z0-9_-]{20,}|AIza[A-Za-z0-9_-]{20,}",
               key             = "PRIVATE KEY|private_key",
               projectNumber   = "\\b[0-9]{11,12}\\b",
               # Google makes IDs such as word-word-123456
               projectID       = "\\b[a-z]+-[a-z]+-[0-9]{6}\\b")
  for(file in files) for(type in names(private)){
    # example.org is reserved for examples: nobody has an address there
    text <- gsub("\\b[a-z]+@example[.]org\\b", "", readLines(file, encoding = "UTF-8", warn = FALSE))
    expect_equal(grep(private[[type]], text, value = TRUE), character(), label = paste(basename(file), type))
  }
  # The patterns find what they should
  bad <- c("me@example.org", "C:/Users/someone", paste0("4/1", strrep("a", 30)), paste0("AIza", strrep("b", 30)),
           "BEGIN PRIVATE KEY", "123456789012", "happy-river-123456")
  expect_true(all(mapply(grepl, private, bad)))
})

test_that("the package has one author", {
  authors <- eval(parse(text = read.dcf(docs_file("DESCRIPTION"), "Authors@R")))
  expect_equal(format(authors, include = c("given", "family")), "Joao Goncalves")
})

test_that("links and pictures of the README exist", {
  readme <- docs_file("README.md")
  text   <- paste(readLines(readme, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  link   <- gsub("^\\]\\(|\\)$", "", unlist(regmatches(text, gregexpr("\\]\\([^)]+\\)", text))))
  local  <- sub("#.*$", "", link[!grepl("^(https?:|#)", link)])
  expect_gt(length(local), 5)
  expect_equal(local[!file.exists(file.path(dirname(readme), local))], character())

  # Links to a title of the same page, as GitHub writes them
  title <- grep("^#+ ", strsplit(text, "\n")[[1]], value = TRUE)
  title <- gsub(" ", "-", gsub("[^a-z0-9 -]", "", tolower(sub("^#+ ", "", title))))
  expect_equal(setdiff(sub("^#", "", grep("^#", link, value = TRUE)), title), character())
  # The app opens this one
  expect_true("guides" %in% title)
})

test_that("the README names all the steps of the app and all the guides", {
  text <- paste(readLines(docs_file("README.md"), encoding = "UTF-8", warn = FALSE), collapse = "\n")
  for(page in c("Setup", "Fires", "Plan", "Jobs", "Products")) expect_match(text, paste0("**", page, ".**"), fixed = TRUE)
  for(guide in list.files(docs_file("vignettes"), "[.]Rmd$")) expect_match(text, paste0("vignettes/", guide), fixed = TRUE)
})
