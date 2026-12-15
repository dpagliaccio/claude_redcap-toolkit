#!/usr/bin/env Rscript
# Cross-check the NDA mapping against NDA definition files and the dictionary.
#
# Usage:
#   Rscript check_nda.R --mapping harmonization/nda_mapping.csv
#                       --dict drafts/<changeset>/DataDictionary.csv
#                       [--defs harmonization/nda] [--project project_settings.json] [--report FILE]
# --project: findings listed in accepted_findings are reported but not counted.
# Exit status: 0 no critical findings, 1 critical findings, 2 could not run.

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
  map_p <- rc_arg(args, "mapping")
  dict_p <- rc_arg(args, "dict")
  if (!is.null(args$help) || is.null(map_p) || is.null(dict_p)) {
    rc_print("Usage: Rscript check_nda.R --mapping nda_mapping.csv --dict DataDictionary.csv [--defs harmonization/nda] [--project project_settings.json] [--report FILE]\n")
    return(2L)
  }
  defs_dir <- rc_arg(args, "defs", file.path(dirname(map_p), "nda"))
  map <- rc_read_nda_mapping(map_p)
  dd <- rc_read_dictionary(dict_p)
  defs <- rc_read_nda_defs(defs_dir)
  fnd <- rc_check_nda(map, defs, dd)
  fnd <- rc_accept(fnd, rc_read_project(rc_arg(args, "project")))
  info <- c(paste0("Mapping: ", basename(map_p)), paste0("Dictionary: ", basename(dict_p)),
            sprintf("Definition files read: %d (%s)", length(defs),
                    if (length(defs) > 0) paste(names(defs), collapse = ", ") else "none"))
  rc_emit(rc_report_md("Script checks: NDA mapping", info, fnd), args)
  if (rc_counts(fnd$get())[["critical"]] > 0) 1L else 0L
}

rc_run_cli(main)
