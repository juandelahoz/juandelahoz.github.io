# Turn data/citations.bib (the same file your CV uses) into data/publications.yml,
# which the Publications tab reads.
#
# Run it from the website folder whenever you change citations.bib:
#   Rscript scripts/bib_to_yml.R
# or, in RStudio, open this file and click "Source".
#
# Needs only the 'yaml' package (installed with rmarkdown).

library(yaml)

bib_file <- "data/citations.bib"
out_file <- "data/publications.yml"

# Entries in the .bib that should NOT appear on the website.
exclude <- c("dummypaper", "dummypaper2", "delahoz2024ml")

# How each keyword in the .bib is shown as a topic button.
topic_labels <- c(
  "psychiatric genetics" = "Psychiatric genetics",
  "psychiatry"           = "Psychiatry",
  "covid"                = "COVID-19",
  "bioinformatics"       = "Bioinformatics",
  "aggenomics"           = "Plant genomics"
)

# ---- Reading the .bib ----------------------------------------------------------

# Split the file into entries, respecting nested braces.
read_bib <- function(path) {
  txt <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  starts <- gregexpr("@[A-Za-z]+\\s*\\{", txt)[[1]]
  entries <- list()
  for (s in starts) {
    open <- regexpr("\\{", substring(txt, s)) + s - 1
    depth <- 0
    i <- open
    repeat {
      ch <- substr(txt, i, i)
      if (ch == "{") depth <- depth + 1
      if (ch == "}") depth <- depth - 1
      if (depth == 0) break
      i <- i + 1
    }
    body <- substr(txt, open + 1, i - 1)
    key <- trimws(sub(",.*", "", body))
    entries[[key]] <- parse_fields(sub("^[^,]*,", "", body))
  }
  entries
}

# Read "name = {value}" pairs; keeps the first value when a field is repeated.
parse_fields <- function(body) {
  fields <- list()
  i <- 1
  n <- nchar(body)
  while (i <= n) {
    rest <- substring(body, i)
    m <- regexpr("[A-Za-z_-]+\\s*=\\s*", rest)
    if (m == -1) break
    name <- tolower(trimws(sub("\\s*=\\s*$", "", regmatches(rest, m))))
    j <- i + m - 1 + attr(m, "match.length")
    first <- substr(body, j, j)
    if (first == "{") {
      depth <- 0
      k <- j
      repeat {
        ch <- substr(body, k, k)
        if (ch == "{") depth <- depth + 1
        if (ch == "}") depth <- depth - 1
        if (depth == 0) break
        k <- k + 1
      }
      value <- substr(body, j + 1, k - 1)
      i <- k + 1
    } else {
      # unbraced value, e.g. month = sep
      end <- regexpr(",|$", substring(body, j))
      value <- substr(body, j, j + end - 2)
      i <- j + end
    }
    if (is.null(fields[[name]])) fields[[name]] <- trimws(value)
  }
  fields
}

# ---- Cleaning LaTeX ------------------------------------------------------------

latex_to_text <- function(x) {
  accents <- c(
    "\\{\\\\'a\\}" = "á", "\\{\\\\'e\\}" = "é", "\\{\\\\'i\\}" = "í", "\\{\\\\'o\\}" = "ó",
    "\\{\\\\'u\\}" = "ú", "\\{\\\\~n\\}" = "ñ", "\\{\\\\\"u\\}" = "ü", "\\{\\\\\"o\\}" = "ö",
    "\\{\\\\'A\\}" = "Á", "\\{\\\\'E\\}" = "É"
  )
  for (p in names(accents)) x <- gsub(p, accents[[p]], x)
  x <- gsub("\\\\&", "&", x)
  x <- gsub("--", "–", x, fixed = TRUE)
  x <- gsub("[{}]", "", x)
  x <- gsub("\\s+", " ", x)
  trimws(x)
}

# ---- Authors ------------------------------------------------------------------

# "Last, First" becomes "First Last"; names written as "First Last" stay as they are.
# Names wrapped in \textbf{} are shown in bold (that is you, or your consortium).
format_authors <- function(author_field) {
  parts <- trimws(strsplit(author_field, "\\s+and\\s+")[[1]])
  out <- vapply(parts, function(a) {
    bold <- grepl("\\\\textbf\\{", a)
    a <- sub("\\\\textbf\\{(.*)\\}", "\\1", a)
    a <- latex_to_text(a)
    if (a == "others") return("et al.")
    if (a == "...") return("…")
    star <- startsWith(a, "*")
    a <- sub("^\\*", "", a)
    if (grepl(",", a)) {
      bits <- trimws(strsplit(a, ",")[[1]])
      a <- paste(bits[2], bits[1])
    }
    if (star) a <- paste0(a, "\\*")   # escaped so Markdown shows a literal *
    if (bold) a <- paste0("**", a, "**")
    a
  }, character(1), USE.NAMES = FALSE)
  out <- out[out != ""]
  paste(out, collapse = ", ")
}

# First author (or co-first, marked with *) when the first listed name is you,
# or when your own name carries a *.
is_first_author <- function(author_field) {
  parts <- trimws(strsplit(author_field, "\\s+and\\s+")[[1]])
  me <- grep("\\\\textbf\\{[^}]*De la Hoz", parts)
  length(me) > 0 && (me[1] == 1 || grepl("\\*", parts[me[1]]))
}

# ---- Status and venue -----------------------------------------------------------

publication_status <- function(journal) {
  j <- tolower(journal)
  if (startsWith(j, "under review")) return("Under review")
  if (startsWith(j, "accepted"))     return("Accepted")
  if (startsWith(j, "prep"))         return("In preparation")
  "Published"
}

format_venue <- function(f) {
  journal <- latex_to_text(f$journal %||% "")
  status <- publication_status(journal)
  name <- trimws(sub("^[^:]*:", "", journal))   # "Accepted: JAMA Psychiatry" -> "JAMA Psychiatry"
  if (status == "Published") {
    v <- paste0("*", journal, "*")
    if (!is.null(f$volume)) {
      v <- paste0(v, " ", f$volume)
      if (!is.null(f$number)) v <- paste0(v, "(", f$number, ")")
    }
    if (!is.null(f$pages)) v <- paste0(v, ": ", latex_to_text(f$pages))
    return(v)
  }
  if (grepl(":", journal)) return(paste0(status, ", *", name, "*"))
  status
}

`%||%` <- function(a, b) if (is.null(a)) b else a

# ---- Build the list -------------------------------------------------------------

bib <- read_bib(bib_file)
bib <- bib[!names(bib) %in% exclude]

pubs <- lapply(names(bib), function(key) {
  f <- bib[[key]]
  keywords <- trimws(strsplit(f$keywords %||% "", ",")[[1]])
  topics <- unname(topic_labels[keywords[keywords %in% names(topic_labels)]])
  link <- f$doi %||% f$url %||% ""
  list(
    key     = key,
    title   = latex_to_text(f$title),
    year    = as.integer(f$year),
    authors = format_authors(f$author),
    venue   = format_venue(f),
    status  = publication_status(latex_to_text(f$journal %||% "")),
    topics  = as.list(topics),
    first   = if (is_first_author(f$author)) "true" else "false",
    path    = link
  )
})

# Newest first; within a year, the order of the .bib file.
order_idx <- order(-vapply(pubs, `[[`, integer(1), "year"), seq_along(pubs))
pubs <- pubs[order_idx]

header <- paste0(
  "# Made by scripts/bib_to_yml.R from data/citations.bib on ", Sys.Date(), ".\n",
  "# Do not edit by hand: edit citations.bib and run the script again.\n"
)
writeLines(c(header, as.yaml(pubs)), out_file, useBytes = TRUE)
message("Wrote ", length(pubs), " publications to ", out_file)
