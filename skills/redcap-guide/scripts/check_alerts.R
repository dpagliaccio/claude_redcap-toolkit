#!/usr/bin/env Rscript
# Check email alerts against the lab rule for emails to participants: a staff
# member in CC, and a staff address in "Email to send email-failure errors".
# Reads alert settings only (an Alerts & Notifications CSV or the metadata-only
# Project XML), never data.
#
# Usage:
#   Rscript check_alerts.R --alerts drafts/<cs>/alerts.csv   (draft to upload: findings are critical)
#   Rscript check_alerts.R --xml baseline/<Project>.REDCap.xml (alerts already in REDCap: findings are warnings)
#          [--project project_settings.json] [--dict <dictionary>.csv] [--report FILE]
# project_settings.json: staff_email_domains (e.g. ["nyspi.columbia.edu"]) and
# staff_email_fields (fields that hold staff addresses) decide who counts as staff.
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
  ap <- rc_arg(args, "alerts")
  xp <- rc_arg(args, "xml")
  if (!is.null(args$help) || (is.null(ap) && is.null(xp))) {
    rc_print("Usage: Rscript check_alerts.R (--alerts ALERTS.csv | --xml PROJECT.REDCap.xml) [--project project_settings.json] [--dict DICTIONARY.csv] [--report FILE]\n")
    return(2L)
  }
  project <- rc_read_project(rc_arg(args, "project"))
  dd <- if (is.null(rc_arg(args, "dict"))) NULL else rc_read_dictionary(rc_arg(args, "dict"))
  if (!is.null(ap)) {
    al <- rc_read_alerts_csv(ap)
    res <- rc_check_alerts(al, project, dd, severity = "critical")
    src <- paste0("Alerts CSV (draft): ", basename(ap))
  } else {
    al <- rc_alerts_from_xml(rc_read_project_xml(xp))
    res <- rc_check_alerts(al, project, dd, severity = "warning")
    src <- paste0("Alerts in the Project XML (already in REDCap): ", basename(xp))
  }
  if (is.null(project)) res$findings$skip("Who counts as staff (no project_settings.json: every typed address counts as staff, no staff fields)")
  fnd <- rc_accept(res$findings, project)
  info <- c(src, paste0("Toolkit scripts: v", RC_TOOLKIT_VERSION))
  md <- strsplit(rc_report_md("Script checks: email alerts", info, fnd), "\n", fixed = TRUE)[[1]]
  rc_emit(paste(c(md[-length(md)], rc_alerts_md(res), md[length(md)]), collapse = "\n"), args)
  if (rc_counts(fnd$get())[["critical"]] > 0) 1L else 0L
}

rc_run_cli(main)
