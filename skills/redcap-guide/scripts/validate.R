#!/usr/bin/env Rscript
# Check a REDCap data dictionary against REDCap's rules and the saved name
# lists for your server's version.
#
# Usage:
#   Rscript validate.R --dict FILE [--project project_settings.json]
#                      [--xml baseline/<Project>.REDCap.xml]
#                      [--events FILE] [--mapping FILE] [--repeating FILE]
#                      [--fdl FormDisplayLogic.csv] [--fdl-old BASELINE_FDL.csv]
#                      [--old BASELINE_DICTIONARY.csv] [--names FILE]
#                      [--format md|json] [--report drafts/<cs>/script_checks.md]
#
# --xml       the metadata-only Project XML: supplies events, mapping and the
#             repeating setup (longitudinal projects), the current form display
#             logic, and the fields used by alerts, reports and survey settings.
#             Files given with --events/--mapping/--repeating/--fdl take priority.
# --old       list only findings that are new or changed compared with the
#             baseline dictionary (checked with the same files); unchanged ones
#             are counted, not listed.
# --report    also save the report (inside drafts/ or history/ only).
# With --project: findings listed in accepted_findings are reported but not
# counted, and a toolkit older than the workspace's toolkit_version is flagged.
# Exit status: 0 no critical findings, 1 critical findings (new or unchanged),
# 2 could not run.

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
  dict <- rc_arg(args, "dict")
  if (!is.null(args$help) || is.null(dict)) {
    rc_print("Usage: Rscript validate.R --dict FILE [--project project_settings.json] [--xml PROJECT.REDCap.xml] [--events FILE] [--mapping FILE] [--repeating FILE] [--fdl FILE] [--fdl-old FILE] [--old BASELINE.csv] [--names FILE] [--format md|json] [--report FILE]\n")
    return(if (is.null(dict)) 2L else 0L)
  }
  project <- rc_read_project(rc_arg(args, "project"))
  names_file <- rc_arg(args, "names")
  name_note <- ""
  if (is.null(names_file)) {
    names_file <- rc_find_names_file(if (is.null(project)) NULL else project$redcap_version)
    name_note <- attr(names_file, "note")
  }
  nm <- rc_load_names(names_file)
  dd <- rc_read_dictionary(dict)
  events <- if (is.null(rc_arg(args, "events"))) NULL else rc_read_events(rc_arg(args, "events"))
  mapping <- if (is.null(rc_arg(args, "mapping"))) NULL else rc_read_mapping(rc_arg(args, "mapping"))
  repeating <- if (is.null(rc_arg(args, "repeating"))) NULL else rc_read_repeating(rc_arg(args, "repeating"))
  fdl <- if (is.null(rc_arg(args, "fdl"))) NULL else rc_read_fdl(rc_arg(args, "fdl"))
  fdl_old <- if (is.null(rc_arg(args, "fdl-old"))) NULL else rc_read_fdl(rc_arg(args, "fdl-old"))
  xml <- if (is.null(rc_arg(args, "xml"))) NULL else rc_read_project_xml(rc_arg(args, "xml"))
  xml_info <- character(0)
  if (!is.null(xml)) {
    lg <- rc_xml_longitudinal(xml)
    longit <- lg == "yes" || (!is.null(project) && identical(project$longitudinal, "yes"))
    if (longit && nrow(xml$events) > 0) {
      if (is.null(events)) events <- xml$events
      if (is.null(mapping)) mapping <- xml$mapping
    }
    if (is.null(repeating)) repeating <- xml$repeating
    xml_fdl <- rc_xml_fdl_for_check(xml)
    if (is.null(fdl)) {
      fdl <- xml_fdl
    } else if (is.null(fdl_old) && !is.null(xml_fdl)) {
      fdl_old <- xml_fdl
    }
    xml_info <- sprintf("Project XML: %s (REDCap %s) | events %d | repeating rows %d | form display logic conditions %d",
                        basename(rc_arg(args, "xml")), xml$version, nrow(xml$events), nrow(xml$repeating), xml$n_fdl_conditions)
  }
  fnd <- rc_validate_dictionary(dd, nm, project, events, mapping, fdl, fdl_old,
                                repeating = repeating, xml = xml)
  if (nzchar(name_note)) fnd$note(name_note)
  fnd <- rc_accept(fnd, project, note_unused = TRUE)
  n_crit_unchanged <- 0L
  old_p <- rc_arg(args, "old")
  if (!is.null(old_p)) {
    old_dd <- rc_read_dictionary(old_p)
    # the baseline is checked with the baseline's form display logic, not the draft's
    old_fdl <- if (!is.null(fdl_old)) fdl_old else if (!is.null(xml)) rc_xml_fdl_for_check(xml) else NULL
    fnd_old <- rc_validate_dictionary(old_dd, nm, project, events, mapping, old_fdl, NULL,
                                      repeating = repeating, xml = xml)
    fnd_old <- rc_accept(fnd_old, project)
    fnd <- rc_new_findings(fnd, fnd_old, basename(old_p))
    n_crit_unchanged <- fnd$unchanged[["critical"]]
  }
  rc_check_toolkit_version(fnd, project)
  if (identical(rc_arg(args, "format"), "json")) {
    rc_emit(rc_findings_json(fnd), args)
  } else {
    info <- c(paste0("File: ", basename(dict)),
              if (!is.null(old_p)) paste0("Compared with baseline: ", basename(old_p), " (only new or changed findings are listed)"),
              sprintf("Fields: %d | Forms: %d | Header style: %s", nrow(dd),
                      length(unique(dd$form_name)), attr(dd, "header_format")),
              xml_info,
              sprintf("Name lists: REDCap v%s | Toolkit scripts: v%s", nm$version, RC_TOOLKIT_VERSION))
    rc_emit(rc_report_md("Script checks: data dictionary", info, fnd), args)
  }
  if (rc_counts(fnd$get())[["critical"]] + n_crit_unchanged > 0) 1L else 0L
}

rc_run_cli(main)
