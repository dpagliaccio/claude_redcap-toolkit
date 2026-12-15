#!/usr/bin/env Rscript
# Build a REDCap data dictionary CSV from a JSON spec.
#
# Usage:
#   Rscript build.R --spec drafts/<changeset>/spec.json
#                   --out drafts/<changeset>/DataDictionary.csv
#                   [--base baseline/<file>.csv] [--project project_settings.json]
# --base overrides the spec's "base" (patch mode only).
# The output must be inside a folder named drafts/.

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
  spec_path <- rc_arg(args, "spec")
  out <- rc_arg(args, "out")
  if (!is.null(args$help) || is.null(spec_path) || is.null(out)) {
    rc_print("Usage: Rscript build.R --spec spec.json --out drafts/<changeset>/DataDictionary.csv [--base FILE] [--project project_settings.json]\n")
    return(2L)
  }
  if (!rc_path_in_drafts(out)) rc_stop("--out must be inside a drafts/ folder.")
  if (!dir.exists(dirname(out))) rc_stop("Folder does not exist: ", dirname(out))
  project <- rc_read_project(rc_arg(args, "project"))
  protected <- if (is.null(project)) character(0) else project$protected_forms
  spec <- rc_read_spec(spec_path)
  base <- NULL
  base_path <- rc_arg(args, "base", if (is.character(spec$base)) spec$base else NULL)
  if (spec$mode == "patch") {
    if (is.null(base_path)) rc_stop("Patch mode needs a base dictionary: set \"base\" in the spec or pass --base.")
    base <- rc_read_dictionary(base_path)
  }
  res <- rc_build(spec, base, protected)
  rc_write_dictionary(res$dd, out)
  rc_print("Built ", out, "\n")
  rc_print("Mode: ", spec$mode, if (!is.null(base)) paste0(" (base: ", base_path, ")") else "", "\n")
  rc_print("Steps:\n", paste0("  - ", res$log, collapse = "\n"), "\n")
  if (!is.null(base)) {
    rc_print(sprintf("Fields: %d (was %d) | Forms: %d (was %d)\n", nrow(res$dd), nrow(base),
                length(unique(res$dd$form_name)), length(unique(base$form_name))))
  } else {
    rc_print(sprintf("Fields: %d | Forms: %d\n", nrow(res$dd), length(unique(res$dd$form_name))))
  }
  if (length(protected) > 0) rc_print("Protected forms left unchanged: ", paste(protected, collapse = ", "), "\n")
  rc_print("Next: run validate.R on the new file, and diff.R against the baseline.\n")
  0L
}

rc_run_cli(main)
