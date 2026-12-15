#!/usr/bin/env Rscript
# Apply survey behavior changes (Save & Return, return codes, editing completed
# responses, auto-continue, limits, expiration, confirmation emails, ...) to a
# copy of the baseline Survey Settings CSV. Only behavior columns can change;
# design columns are refused (they go through /redcap-style).
#
# Usage:
#   Rscript apply_behavior.R --base baseline/<Project>_SurveySettings_<date>.csv
#                            --changes drafts/<changeset>/behavior_changes.json
#                            --out drafts/<changeset>/SurveySettings.csv
#
# behavior_changes.json:
#   {
#     "description": "Allow diaries to be finished later",
#     "surveys": {"daily_diary": {"save_and_return": "Y", "save_and_return_code_bypass": "N"}},
#     "reasons": {"daily_diary": "Participants were losing partly finished diaries"}
#   }
# To combine with styling, run apply_settings.R first and pass its output as --base.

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
  base_p <- rc_arg(args, "base")
  ch_p <- rc_arg(args, "changes")
  out <- rc_arg(args, "out")
  if (!is.null(args$help) || is.null(base_p) || is.null(ch_p) || is.null(out)) {
    rc_print("Usage: Rscript apply_behavior.R --base BASELINE.csv --changes behavior_changes.json --out drafts/<changeset>/SurveySettings.csv\n")
    return(2L)
  }
  if (!rc_path_in_drafts(out)) rc_stop("--out must be inside a drafts/ folder.")
  if (!dir.exists(dirname(out))) rc_stop("Folder does not exist: ", dirname(out))
  rc_refuse_data_file(ch_p)
  changes <- jsonlite::fromJSON(paste(readLines(ch_p, warn = FALSE, encoding = "UTF-8"), collapse = "\n"),
                                simplifyVector = FALSE)
  base <- rc_read_settings(base_p)
  res <- rc_apply_behavior(base, changes)
  rc_write_settings(res$settings, out)
  rc_print("Wrote ", out, "\n")
  rc_print("Changed:\n", paste0("  - ", res$log, collapse = "\n"), "\n")
  rc_print("Next: run check_settings.R --new ", out, " --old <baseline> --planned ", ch_p, " --dict <dictionary> --project project_settings.json\n")
  0L
}

rc_run_cli(main)
