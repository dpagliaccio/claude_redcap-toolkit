#!/usr/bin/env Rscript
# Close-out check for a project workspace: change folders against CHANGELOG.md,
# blank test sheets, notes that still say "not ready", agent notes in the
# wrong place, and a baseline older than the last upload. Reads file names and
# Markdown notes only.
#
# Usage:
#   Rscript status.R [--workspace .] [--report drafts/<cs>/status.md]
# Exit status: 0 (findings are warnings or suggestions), 2 could not run.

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
  if (!is.null(args$help)) {
    rc_print("Usage: Rscript status.R [--workspace FOLDER] [--report FILE]\n")
    return(0L)
  }
  ws <- rc_arg(args, "workspace", ".")
  st <- rc_workspace_status(ws)
  info <- c(paste0("Workspace: ", normalizePath(ws, mustWork = FALSE)),
            paste0("Toolkit scripts: v", RC_TOOLKIT_VERSION))
  md <- strsplit(rc_report_md("Workspace status (close-out check)", info, st$findings), "\n", fixed = TRUE)[[1]]
  out <- c(md[-length(md)], rc_status_md(st, ws), md[length(md)])
  rc_emit(paste(out, collapse = "\n"), args)
  if (rc_counts(st$findings$get())[["critical"]] > 0) 1L else 0L
}

rc_run_cli(main)
