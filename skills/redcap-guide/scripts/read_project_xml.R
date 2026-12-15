#!/usr/bin/env Rscript
# Summarize a REDCap Project XML file (the "metadata only" download from
# Project Setup > Other Functionality) and compare it with project_settings.json,
# a dictionary, or an older XML file (drift check). Refuses files that hold
# record data.
#
# Usage:
#   Rscript read_project_xml.R --xml baseline/<Project>.REDCap.xml
#          [--project project_settings.json] [--dict baseline/<dictionary>.csv]
#          [--old <older Project XML>]          (drift check: what changed)
#          [--out-dir drafts/<cs>]              (also write events.csv, mapping.csv,
#                                                repeating_setup.csv and
#                                                form_display_logic_from_xml.csv)
#          [--report drafts/<cs>/project_xml.md]
# Exit status: 0 no critical findings, 1 critical findings, 2 could not run.

local({
  a <- commandArgs(trailingOnly = FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", a[grep("^--file=", a)]), fixed = TRUE)  # Rscript writes spaces in paths as ~+~
  if (length(f) == 0) stop("Run this script with Rscript.")
  assign("RC_SCRIPT_DIR", dirname(normalizePath(f[1])), envir = globalenv())
})
source(file.path(RC_SCRIPT_DIR, "rc_lib.R"))
rc_load_all()

RC_XML_SHOW_OPTIONS <- c("SurveysEnabled", "RecordAutonumberingEnabled", "PreventBranchingEraseValues",
                         "HideFilledForms", "HideDisabledForms", "RequireChangeReason",
                         "DataResolutionWorkflowEnabled", "SchedulingEnabled", "RandomizationEnabled",
                         "MyCapEnabled", "ProtectedEmailMode", "ProtectedEmailModeTrigger",
                         "SurveyAuthEnabled", "SecondaryUniqueField", "SurveyInvitationEmailField",
                         "CustomRecordLabel")

main <- function() {
  args <- rc_parse_args(commandArgs(trailingOnly = TRUE))
  xml_p <- rc_arg(args, "xml")
  if (!is.null(args$help) || is.null(xml_p)) {
    rc_print("Usage: Rscript read_project_xml.R --xml PROJECT.REDCap.xml [--project project_settings.json] [--dict DICTIONARY.csv] [--old OLDER.xml] [--out-dir drafts/<cs>] [--report FILE]\n")
    return(2L)
  }
  x <- rc_read_project_xml(xml_p)
  project <- rc_read_project(rc_arg(args, "project"))
  dd <- if (is.null(rc_arg(args, "dict"))) NULL else rc_read_dictionary(rc_arg(args, "dict"))
  fnd <- rc_check_xml(x, project, dd)
  # lab rule for alerts that email participants (warnings: these alerts are already in REDCap)
  ares <- rc_check_alerts(rc_alerts_from_xml(x), project, dd, severity = "warning")
  af <- ares$findings$get()
  for (i in seq_len(nrow(af))) fnd$add(af$severity[i], af$check[i], af$row[i], af$field[i], af$message[i])
  for (n in ares$findings$notes()) fnd$note(n)
  old_p <- rc_arg(args, "old")
  if (!is.null(old_p)) {
    old <- rc_read_project_xml(old_p)
    d <- rc_xml_drift(x, old)
    f <- d$get()
    for (i in seq_len(nrow(f))) fnd$add(f$severity[i], f$check[i], f$row[i], f$field[i], f$message[i])
    for (n in d$notes()) fnd$note(n)
  }

  out_dir <- rc_arg(args, "out-dir")
  written <- character(0)
  if (!is.null(out_dir)) {
    if (!rc_path_in_drafts(file.path(out_dir, "x"))) rc_stop("--out-dir must be inside a drafts/ folder.")
    if (!dir.exists(out_dir)) rc_stop("Folder does not exist: ", out_dir)
    w <- function(df, name) {
      p <- file.path(out_dir, name)
      rc_write_csv_utf8(df, p)
      written <<- c(written, p)
    }
    if (nrow(x$events) > 0) {
      w(x$events[, c("event_name", "arm_num", "unique_event_name", "custom_event_label",
                     "day_offset", "offset_min", "offset_max")], "events.csv")
      w(x$mapping, "mapping.csv")
    }
    w(x$repeating, "repeating_setup.csv")
    fd <- x$fdl
    fd$condition_number <- NULL
    w(fd, "form_display_logic_from_xml.csv")
  }

  lg <- rc_xml_longitudinal(x)
  n_arm <- length(unique(x$events$arm_num))
  n_enabled <- sum(vapply(x$surveys, function(a) rc_av(a, "survey_enabled") %in% c("1", ""), logical(1)))
  info <- c(paste0("File: ", basename(xml_p), if (!is.null(old_p)) paste0(" | compared with: ", basename(old_p)) else ""),
            paste0("Project title: ", if (nzchar(x$title)) x$title else "(not in the file)"),
            sprintf("REDCap version in file: %s | Record ID field: %s | Toolkit scripts: v%s",
                    if (nzchar(x$version)) x$version else "not stated", x$record_id_field, RC_TOOLKIT_VERSION),
            sprintf("Forms: %d | Events: %d in %d arm(s) (longitudinal: %s) | Repeating rows: %d",
                    nrow(x$forms), nrow(x$events), n_arm, lg, nrow(x$repeating)),
            sprintf("Surveys: %d (enabled: %d) | e-Consent settings: %d | Form display logic conditions: %d (%d form/event rows)",
                    length(x$surveys), n_enabled, length(x$econsent), x$n_fdl_conditions, nrow(x$fdl)),
            sprintf("Alerts: %d | Reports: %d | Record dashboards: %d | PDF snapshots: %d | User roles: %d",
                    length(x$alerts), length(x$reports), length(x$dashboards), length(x$snapshots), length(x$roles)))
  md <- strsplit(rc_report_md("Project XML summary", info, fnd), "\n", fixed = TRUE)[[1]]
  result_line <- md[length(md)]
  md <- md[-length(md)]

  # project options
  opt <- RC_XML_SHOW_OPTIONS[RC_XML_SHOW_OPTIONS %in% names(x$options)]
  extra <- c("## Project options (from the XML)", "",
             "| Option (XML name) | Value |", "|---|---|",
             vapply(opt, function(k) sprintf("| %s | %s |", k, rc_md_escape(rc_av(x$options, k))), character(1)),
             sprintf("| MissingDataCodes | %s |", if (length(x$missing_codes) > 0) paste(x$missing_codes, collapse = ", ") else "(none)"),
             "")
  # repeating setup, by event
  extra <- c(extra, "## Repeating setup", "")
  if (nrow(x$repeating) == 0) {
    extra <- c(extra, "No repeating instruments or events.", "")
  } else {
    r <- x$repeating
    ev <- ifelse(nzchar(r$event_name), r$event_name, "(all)")
    extra <- c(extra, "| Event | Repeating forms (custom label) |", "|---|---|")
    for (e in unique(ev)) {
      s <- r[ev == e, , drop = FALSE]
      items <- ifelse(nzchar(s$form_name),
                      paste0(s$form_name, ifelse(nzchar(s$custom_form_label), paste0(" (", s$custom_form_label, ")"), "")),
                      "whole event repeats")
      extra <- c(extra, sprintf("| %s | %s |", e, rc_md_escape(paste(items, collapse = ", "))))
    }
    extra <- c(extra, "")
  }
  if (nrow(x$events) > 0) {
    extra <- c(extra, "## Events", "", "| Arm | Unique event name | Event | Forms |", "|---|---|---|---|")
    for (i in seq_len(nrow(x$events))) {
      e <- x$events$unique_event_name[i]
      extra <- c(extra, sprintf("| %s %s | %s | %s | %d |", x$events$arm_num[i], rc_md_escape(x$events$arm_name[i]), e,
                                rc_md_escape(x$events$event_name[i]), sum(x$mapping$unique_event_name == e)))
    }
    extra <- c(extra, "")
  }
  if (length(x$surveys) > 0) {
    ec <- vapply(x$econsent, rc_av, character(1), k = "survey_id")
    ec_edit <- vapply(x$econsent, rc_av, character(1), k = "allow_edit")
    extra <- c(extra, "## Surveys", "", "| Form | Enabled | Save & Return | e-Consent (allow edit) |", "|---|---|---|---|")
    for (s in x$surveys) {
      fm <- rc_av(s, "form_name")
      j <- match(fm, ec)
      extra <- c(extra, sprintf("| %s | %s | %s | %s |", fm, rc_av(s, "survey_enabled"), rc_av(s, "save_and_return"),
                                if (is.na(j)) "" else paste0("yes (", ec_edit[j], ")")))
    }
    extra <- c(extra, "")
  }
  extra <- c(extra, rc_alerts_md(ares))
  # suggested project_settings.json values
  sug <- list(redcap_version = x$version)
  if (lg != "unknown") sug$longitudinal <- lg
  act <- vapply(x$econsent, function(a) if (rc_av(a, "active") %in% c("1", "")) rc_av(a, "survey_id") else "", character(1))
  sug$econsent_forms <- I(unique(act[nzchar(act)]))
  sug$missing_data_codes <- I(x$missing_codes)
  extra <- c(extra, "## Values for project_settings.json (from the XML)", "",
             "Compare with project_settings.json and update it after checking with the person:", "", "```json",
             as.character(jsonlite::toJSON(sug, auto_unbox = TRUE, pretty = TRUE)), "```", "")
  if (length(written) > 0) {
    extra <- c(extra, "## Files written", "", paste0("- ", written),
               "", "These are for reading and for the scripts. To upload changes to REDCap, use REDCap's own download of each file as the starting point.", "")
  }
  rc_emit(paste(c(md, extra, result_line), collapse = "\n"), args)
  if (rc_counts(fnd$get())[["critical"]] > 0) 1L else 0L
}

rc_run_cli(main)
