#!/usr/bin/env Rscript
# Find every place a field or a phrase is used, in the data dictionary and the
# project's other metadata files. Use it before deleting or renaming a field,
# or changing what a field holds, and whenever a text search is needed.
#
# Usage:
#   Rscript find_refs.R --dict FILE [--xml PROJECT.REDCap.xml]
#                       [--settings SurveySettings.csv] [--fdl FormDisplayLogic.csv]
#                       (--field a,b,c | --text "phrase" | both)
#                       [--report drafts/<cs>/find_refs.md]
# At least one of --dict and --xml is needed. Exit status: 0, or 2 could not run.

local({
  a <- commandArgs(trailingOnly = FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", a[grep("^--file=", a)]), fixed = TRUE)  # Rscript writes spaces in paths as ~+~
  if (length(f) == 0) stop("Run this script with Rscript.")
  assign("RC_SCRIPT_DIR", dirname(normalizePath(f[1])), envir = globalenv())
})
source(file.path(RC_SCRIPT_DIR, "rc_lib.R"))
rc_load_all()

main <- function() {
  args <- rc_parse_args(commandArgs(trailingOnly = TRUE))
  fl <- rc_arg(args, "field")
  tx <- rc_arg(args, "text")
  if (!is.null(args$help) || (is.null(fl) && is.null(tx)) ||
      (is.null(rc_arg(args, "dict")) && is.null(rc_arg(args, "xml")))) {
    rc_print("Usage: Rscript find_refs.R --dict FILE [--xml PROJECT.REDCap.xml] [--settings FILE] [--fdl FILE] (--field a,b,c | --text \"phrase\") [--report FILE]\n")
    return(2L)
  }
  fields <- if (is.null(fl)) character(0) else unique(trimws(strsplit(fl, ",", fixed = TRUE)[[1]]))
  fields <- fields[nzchar(fields)]
  phrases <- if (is.null(tx) || !nzchar(trimws(tx))) character(0) else tx
  dd <- if (is.null(rc_arg(args, "dict"))) NULL else rc_read_dictionary(rc_arg(args, "dict"))
  xml <- if (is.null(rc_arg(args, "xml"))) NULL else rc_read_project_xml(rc_arg(args, "xml"))
  settings <- NULL
  if (!is.null(rc_arg(args, "settings"))) {
    # only a Survey Settings file: it must have form_name and REDCap's survey setting columns
    settings <- rc_read_settings(rc_arg(args, "settings"))
    known <- c(RC_SURVEY_DESIGN_COLUMNS, names(RC_SURVEY_BEHAVIOR_TIERS))
    if (sum(names(settings) %in% known) < 3) {
      rc_stop("'", basename(rc_arg(args, "settings")), "' does not look like a Survey Settings CSV (too few survey setting columns). Nothing was searched.")
    }
  }
  fdl <- if (is.null(rc_arg(args, "fdl"))) NULL else rc_read_fdl(rc_arg(args, "fdl"))
  places <- rc_refs_places(dd, xml, settings, fdl)
  hits <- rc_find_refs(places, fields, phrases)
  files <- c(rc_arg(args, "dict"), rc_arg(args, "xml"), rc_arg(args, "settings"), rc_arg(args, "fdl"))
  info <- c(paste0("Files searched: ", paste(basename(files), collapse = ", ")),
            sprintf("Places searched: %d | Toolkit scripts: v%s", nrow(places), RC_TOOLKIT_VERSION))
  rc_emit(rc_refs_md(hits, fields, phrases, dd, info), args)
  0L
}

rc_run_cli(main)
