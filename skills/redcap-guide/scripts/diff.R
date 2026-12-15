#!/usr/bin/env Rscript
# Compare a draft data dictionary with the baseline and rate each change's
# risk for a project that may already hold data.
#
# Usage:
#   Rscript diff.R --old baseline/<file>.csv --new drafts/<changeset>/DataDictionary.csv
#                  [--project project_settings.json] [--spec drafts/<cs>/spec.json]
#                  [--label-old Baseline] [--label-new Draft]
#                  [--report drafts/<cs>/diff_vs_baseline.md]
# --spec: deletions listed in the spec's approved_deletions are a gated warning
#         (DIFF-REMOVED-APPROVED) instead of critical; anything else removed stays critical.
# Labels default to "Old" and "New" (e.g. at close-out: --label-old Draft --label-new Live).
# Exit status: 0 no critical changes, 1 critical changes, 2 could not run.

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
  old_p <- rc_arg(args, "old")
  new_p <- rc_arg(args, "new")
  if (!is.null(args$help) || is.null(old_p) || is.null(new_p)) {
    rc_print("Usage: Rscript diff.R --old OLD.csv --new NEW.csv [--project project_settings.json] [--spec drafts/<cs>/spec.json] [--label-old Baseline --label-new Draft] [--report drafts/<cs>/diff_vs_baseline.md]\n")
    return(2L)
  }
  project <- rc_read_project(rc_arg(args, "project"))
  old <- rc_read_dictionary(old_p)
  new <- rc_read_dictionary(new_p)
  approved <- if (is.null(rc_arg(args, "spec"))) NULL else rc_read_approved_deletions(rc_arg(args, "spec"))
  res <- rc_diff_dictionaries(old, new, project, approved)
  res$findings <- rc_accept(res$findings, project)
  rc_emit(rc_diff_md(res, basename(old_p), basename(new_p),
                     rc_arg(args, "label-old", "Old"), rc_arg(args, "label-new", "New")), args)
  if (rc_counts(res$findings$get())[["critical"]] > 0) 1L else 0L
}

rc_run_cli(main)
