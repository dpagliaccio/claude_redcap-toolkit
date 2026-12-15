#!/usr/bin/env Rscript
# Convert the three REDCap help pages (saved as PDF or text) into the toolkit's
# reference files for a given REDCap version. See
# skills/redcap-guide/references/updating_references.md.
#
# Usage (from the toolkit folder):
#   Rscript tools/convert_reference_pages.R --version 17.8.1 \
#     --action-tags action_tag_explain.pdf \
#     --smart-variables smart_variable_explain.pdf \
#     --special-functions special_functions_explanation.pdf
#
# PDFs are read with the 'pdftotext' program (poppler) if installed, otherwise
# with the R package 'pdftools' if installed. Text files are read as they are.
# Writes *_v<version>.md and redcap_names_v<version>.json into
# skills/redcap-guide/references/ and leaves older versions in place.

local({
  a <- commandArgs(trailingOnly = FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", a[grep("^--file=", a)]), fixed = TRUE)  # Rscript writes spaces in paths as ~+~
  if (length(f) == 0) stop("Run this script with Rscript.")
  d <- dirname(normalizePath(f[1]))
  assign("RC_SCRIPT_DIR", normalizePath(file.path(d, "..", "skills", "redcap-guide", "scripts")),
         envir = globalenv())
})
source(file.path(RC_SCRIPT_DIR, "rc_lib.R"))

read_page <- function(path) {
  if (!file.exists(path)) rc_stop("File not found: ", path)
  if (grepl("\\.pdf$", path, ignore.case = TRUE)) {
    exe <- Sys.which("pdftotext")
    if (nzchar(exe)) {
      out <- tempfile(fileext = ".txt")
      status <- system2(exe, c("-layout", shQuote(path), shQuote(out)))
      if (status != 0) rc_stop("pdftotext failed on ", path)
      return(readLines(out, warn = FALSE, encoding = "UTF-8"))
    }
    if (requireNamespace("pdftools", quietly = TRUE)) {
      pages <- pdftools::pdf_text(path)
      return(unlist(strsplit(paste(pages, collapse = "\n"), "\n", fixed = TRUE)))
    }
    rc_stop("Cannot read PDFs here: install poppler (pdftotext) or the R package pdftools, ",
            "or save the page as a .txt file, or ask Claude to convert the PDFs.")
  }
  readLines(path, warn = FALSE, encoding = "UTF-8")
}

drop_page_furniture <- function(lines) {
  # browser print headers/footers: "12/11/26, 10:30 PM  REDCap" and "https://... 3/14"
  lines[!grepl("^\\s*(\\d+/\\d+/\\d+, .*REDCap|https?://\\S+\\s+\\d+/\\d+)\\s*$", lines)]
}

parse_action_tags <- function(lines) {
  lines <- drop_page_furniture(lines)
  start <- grep("All available action tags", lines, fixed = TRUE)
  if (length(start) > 0) lines <- lines[(start[1] + 1L):length(lines)]
  tags <- list()
  cur <- 0L
  for (ln in lines) {
    m <- regmatches(ln, regexec("^\\s{0,20}(@[A-Z][A-Z0-9_-]*)(\\s{2,}(.*))?$", ln))[[1]]
    if (length(m) > 0) {
      cur <- length(tags) + 1L
      tags[[cur]] <- list(tag = m[2], desc = trimws(if (length(m) >= 4) m[4] else ""), module = "")
      next
    }
    e <- regmatches(ln, regexec("This action tag is provided by an external module:\\s*(.+?)\\s*\\((v[^)]+)\\)", ln, perl = TRUE))[[1]]
    if (length(e) > 0 && cur > 0L) {
      if (!nzchar(tags[[cur]]$module)) tags[[cur]]$module <- paste0(e[2], " (", e[3], ")")
      next
    }
    if (cur > 0L && nzchar(trimws(ln))) tags[[cur]]$desc <- paste(tags[[cur]]$desc, trimws(ln))
  }
  tags
}

parse_smart_variables <- function(lines) {
  txt <- paste(drop_page_furniture(lines), collapse = "\n")
  m <- regmatches(txt, gregexpr("\\[[a-z]+(-[a-z0-9]+)+(:[^\\]]*)?\\]", txt, perl = TRUE))[[1]]
  sort(unique(paste0(sub(":.*$", "", sub("\\]$", "", m)), "]")))
}

parse_functions <- function(lines) {
  lines <- drop_page_furniture(lines)
  m <- regmatches(lines, regexec("^\\s{0,4}([a-z_]+)\\s?\\(", lines))
  f <- vapply(m, function(x) if (length(x) >= 2) x[2] else "", character(1))
  sort(unique(f[nzchar(f)]))
}

write_text_page <- function(lines, out, title, page, version) {
  lines <- drop_page_furniture(lines)
  txt <- gsub("\n{3,}", "\n\n", paste(sub("\\s+$", "", lines), collapse = "\n"))
  writeLines(c(paste0("# ", title, " on our REDCap server (v", version, ")"), "",
               paste0("Source: the server's own page (", page, "), saved ", format(Sys.Date()),
                      ". Internal reference; the text is REDCap's. Re-save after every REDCap upgrade."),
               "", "```text", trimws(txt), "```"), out, useBytes = TRUE)
}

main <- function() {
  args <- rc_parse_args(commandArgs(trailingOnly = TRUE))
  ver <- rc_arg(args, "version")
  at <- rc_arg(args, "action-tags")
  sv <- rc_arg(args, "smart-variables")
  sf <- rc_arg(args, "special-functions")
  if (is.null(ver) || is.null(at) || is.null(sv) || is.null(sf)) {
    rc_print("Usage: Rscript tools/convert_reference_pages.R --version X.Y.Z --action-tags FILE --smart-variables FILE --special-functions FILE\n")
    return(2L)
  }
  if (!grepl("^[0-9]+\\.[0-9]+\\.[0-9]+$", ver)) rc_stop("--version should look like 17.6.7")
  ref <- normalizePath(file.path(RC_SCRIPT_DIR, "..", "references"))
  tags <- parse_action_tags(read_page(at))
  if (length(tags) == 0) rc_stop("No action tags found; check the action tag file.")
  core <- Filter(function(t) !nzchar(t$module), tags)
  mods <- Filter(function(t) nzchar(t$module), tags)
  p1 <- file.path(ref, paste0("action_tags_v", ver, ".md"))
  writeLines(c(paste0("# Action tags built into REDCap on our server (v", ver, ")"), "",
               paste0("Source: the server's own Action Tags page (Design/action_tag_explain.php), saved ", format(Sys.Date()), ". Internal reference; the text is REDCap's."), "",
               sprintf("%d built-in tags. Tags provided by external modules are in action_tags_modules_v%s.md.", length(core), ver), "",
               unlist(lapply(core, function(t) c(paste0("### ", t$tag), t$desc, ""))), ""), p1, useBytes = TRUE)
  p2 <- file.path(ref, paste0("action_tags_modules_v", ver, ".md"))
  writeLines(c(paste0("# Action tags from external modules on our server (v", ver, ")"), "",
               "A module tag works only in projects where that module is enabled.", "",
               unlist(lapply(mods, function(t) c(paste0("### ", t$tag), paste0("Module: ", t$module), t$desc, ""))), ""), p2, useBytes = TRUE)
  sv_lines <- read_page(sv)
  sf_lines <- read_page(sf)
  write_text_page(sv_lines, file.path(ref, paste0("smart_variables_v", ver, ".md")), "Smart variables", "Design/smart_variable_explain.php", ver)
  write_text_page(sf_lines, file.path(ref, paste0("special_functions_v", ver, ".md")), "Special functions", "DataEntry/special_functions_explanation.php", ver)
  names_json <- list(
    redcap_version = ver, saved = format(Sys.Date()),
    note = "Names extracted from the server's own help pages. Module tags work only where that module is enabled. Smart variable list may include names that appear only in examples.",
    action_tags_builtin = sort(unique(vapply(core, function(t) t$tag, character(1)))),
    action_tags_external_modules = do.call(rbind, lapply(mods, function(t) data.frame(tag = t$tag, module = t$module, stringsAsFactors = FALSE))),
    smart_variables = parse_smart_variables(sv_lines),
    special_functions = parse_functions(sf_lines))
  p3 <- file.path(ref, paste0("redcap_names_v", ver, ".json"))
  writeLines(jsonlite::toJSON(names_json, pretty = TRUE, auto_unbox = TRUE, dataframe = "rows"), p3, useBytes = TRUE)
  rc_print(sprintf("Wrote files for v%s: %d built-in tags, %d module tags, %d smart variables, %d functions.\n",
              ver, length(core), length(mods), length(names_json$smart_variables), length(names_json$special_functions)))
  rc_print("Compare these counts with the previous version (v17.6.7: 72 built-in tags, 61 module tags, 81 smart variables, 43 functions). Large drops mean the conversion missed something.\n")
  0L
}

rc_run_cli(main)
