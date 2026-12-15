#!/usr/bin/env Rscript
# Check a Survey Settings CSV draft (design columns only may change) and any
# form CSS files.
#
# Usage:
#   Rscript check_settings.R --new drafts/<changeset>/SurveySettings.csv
#                            [--old baseline/<file>_SurveySettings_<date>.csv]
#   Rscript check_settings.R --css drafts/<changeset>/form_css/<form>.css
# --new and --css can be combined; --css can name one file or a folder.
# Behavior changes (/redcap-survey-behavior): pass --planned with the
# behavior_changes.json used to build the draft; changes listed there are
# expected, any other behavior change is critical. --dict (and --project,
# --events, --mapping) also checks auto-continue logic and email piping.
# The report ends with "Settings across surveys": a table of settings that
# differ between surveys in the --new file. To review the current file, run
# with --new <baseline Survey Settings CSV> alone.
# --report FILE also saves the report (inside drafts/ only).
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
  new_p <- rc_arg(args, "new")
  css_p <- rc_arg(args, "css")
  if (!is.null(args$help) || (is.null(new_p) && is.null(css_p))) {
    rc_print("Usage: Rscript check_settings.R --new DRAFT.csv [--old BASELINE.csv] [--css FILE_OR_FOLDER]\n",
        "       [--planned behavior_changes.json] [--dict DICTIONARY.csv] [--project project_settings.json]\n",
        "       [--events FILE] [--mapping FILE] [--report FILE]\n", sep = "")
    return(2L)
  }
  planned <- NULL
  project <- rc_read_project(rc_arg(args, "project"))
  if (!is.null(new_p)) {
    new <- rc_read_settings(new_p)
    old <- if (is.null(rc_arg(args, "old"))) NULL else rc_read_settings(rc_arg(args, "old"))
    if (!is.null(rc_arg(args, "planned"))) {
      rc_refuse_data_file(rc_arg(args, "planned"))
      ch <- jsonlite::fromJSON(paste(readLines(rc_arg(args, "planned"), warn = FALSE, encoding = "UTF-8"), collapse = "\n"),
                               simplifyVector = FALSE)
      planned <- rc_planned_cells(ch, new$form_name)
    }
    dd <- NULL
    nm <- NULL
    if (!is.null(rc_arg(args, "dict"))) {
      dd <- rc_read_dictionary(rc_arg(args, "dict"))
      nm <- rc_load_names(rc_find_names_file(if (is.null(project)) NULL else project$redcap_version))
    }
    events <- if (is.null(rc_arg(args, "events"))) NULL else rc_read_events(rc_arg(args, "events"))
    mapping <- if (is.null(rc_arg(args, "mapping"))) NULL else rc_read_mapping(rc_arg(args, "mapping"))
    fnd <- rc_check_settings(new, old, planned, project, dd, nm, events, mapping)
  } else {
    fnd <- rc_findings()
  }
  if (!is.null(css_p)) {
    files <- if (dir.exists(css_p)) list.files(css_p, pattern = "\\.css$", full.names = TRUE) else css_p
    for (p in files) {
      rc_refuse_data_file(p)
      txt <- paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
      rc_check_css(txt, paste0("Form CSS ", basename(p)), fnd, basename(p))
    }
  }
  fnd <- rc_accept(fnd, project)
  info <- c(if (!is.null(new_p)) paste0("Survey Settings draft: ", basename(new_p)),
            if (!is.null(rc_arg(args, "old"))) paste0("Baseline: ", basename(rc_arg(args, "old"))),
            if (!is.null(css_p)) paste0("CSS: ", css_p))
  md <- strsplit(rc_report_md("Script checks: survey settings and CSS", info, fnd), "\n", fixed = TRUE)[[1]]
  if (!is.null(new_p)) {
    # keep the RESULT line last
    changes_md <- if (is.null(old)) character(0) else rc_behavior_changes_md(rc_behavior_changes(new, old, planned))
    md <- c(md[-length(md)], changes_md, rc_settings_summary(new), md[length(md)])
  }
  rc_emit(paste(md, collapse = "\n"), args)
  if (rc_counts(fnd$get())[["critical"]] > 0) 1L else 0L
}

rc_run_cli(main)
