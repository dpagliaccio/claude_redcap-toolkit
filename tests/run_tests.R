#!/usr/bin/env Rscript
# Script tests for the REDCap toolkit.
#
# Usage: Rscript run_tests.R
# Each fixture in fixtures/ is a small dictionary with one planted problem.
# The tests check that the scripts find each problem, find nothing serious in
# the clean dictionary, build dictionaries from specs, and refuse unsafe specs.
# Exit status: 0 all passed, 1 some failed, 2 could not run.

local({
  a <- commandArgs(trailingOnly = FALSE)
  f <- gsub("~+~", " ", sub("^--file=", "", a[grep("^--file=", a)]), fixed = TRUE)  # Rscript writes spaces in paths as ~+~
  if (length(f) == 0) stop("Run this script with Rscript.")
  d <- dirname(normalizePath(f[1]))
  assign("RC_TESTS_DIR", d, envir = globalenv())
  assign("RC_SCRIPT_DIR", normalizePath(file.path(d, "..", "skills", "redcap-guide", "scripts")),
         envir = globalenv())
})
if (!requireNamespace("jsonlite", quietly = TRUE)) {
  writeLines("ERROR: the R package 'jsonlite' is not installed.")
  quit(save = "no", status = 2L)
}
source(file.path(RC_SCRIPT_DIR, "rc_lib.R"))
rc_load_all()
rc_utf8_locale()

fx <- function(...) file.path(RC_TESTS_DIR, "fixtures", ...)
results <- data.frame(test = character(0), ok = logical(0), detail = character(0),
                      stringsAsFactors = FALSE)
record <- function(test, ok, detail = "") {
  results[nrow(results) + 1L, ] <<- list(test, isTRUE(ok), detail)
}
run <- function(test, expr) {
  tryCatch(expr, error = function(e) record(test, FALSE, paste("error:", conditionMessage(e))))
}

nm <- rc_load_names(rc_find_names_file("17.6.7"))
project <- rc_read_project(fx("project_settings_test.json"))

# --- unit tests of the parsers ---------------------------------------------
run("U01 references", {
  r <- rc_parse_refs("[baseline_arm_1][mood_total] > 2 and [cb(3)] = '1' and [event-name] = 'x' and [f][previous-instance] = '1' and [g:value] = '[not_a_field]'")
  ok <- setequal(r$fields, c("mood_total", "cb", "f", "g")) &&
    identical(r$events, "baseline_arm_1") &&
    setequal(r$smart, c("event-name", "previous-instance")) &&
    identical(r$cb$code, "3")
  record("U01 references", ok, paste("fields:", paste(r$fields, collapse = ","),
                                     "| events:", paste(r$events, collapse = ",")))
})
run("U02 quotes and brackets", {
  a <- rc_scan("if([a]='x)y', 1, 0)")$problem
  b <- rc_scan("([a]='1'")$problem
  c2 <- rc_scan("[a]=\"don't\"")$problem
  record("U02 quotes and brackets", a == "" && b != "" && c2 == "", paste0("'", a, "' / '", b, "' / '", c2, "'"))
})
run("U03 choices", {
  ch <- rc_parse_choices("1, Yes, really | 0, No")
  record("U03 choices", identical(ch$code, c("1", "0")) && identical(ch$label[1], "Yes, really"))
})
run("U04 tag arguments", {
  a <- rc_tag_args("@CALCTEXT(if([a]='(', 'x', 'y')) @HIDDEN", "@CALCTEXT")
  record("U04 tag arguments", identical(a, "if([a]='(', 'x', 'y')"), paste(a, collapse = " || "))
})
run("U05 action tags", {
  t <- rc_action_tags("email me@site.org @HIDDEN @default='1'")
  record("U05 action tags", identical(t$upper, "@HIDDEN") && identical(t$lower, "@default"))
})
run("U06 functions", {
  f <- rc_functions_used("if(isblankormissingcode([a]), 1, sum([b],[c])) and ([d]='x(')")
  record("U06 functions", setequal(f, c("if", "isblankormissingcode", "sum")), paste(f, collapse = ","))
})
run("U07 compared values", {
  v <- rc_compared_values("[sex]='4' or [sex] = 2 or [sex] <> \"3\" or [sex] >= 1 or [sex] = [other]", "sex")
  record("U07 compared values", setequal(v, c("4", "2", "3")), paste(v, collapse = ","))
})
run("U08 refuses data exports", {
  ok <- tryCatch({ rc_refuse_data_file("Study_DATA_2026-01-01_1200.csv"); FALSE }, error = function(e) TRUE)
  record("U08 refuses data exports", ok)
})

run("U09 references in other events or instances", {
  r <- rc_parse_refs("[previous-event-name][x] + [x][previous-instance] + [baseline_arm_1][x] + [y] + [event-name][z] + [w][current-instance]")
  ok <- setequal(r$fields, c("x", "y", "z", "w")) && setequal(r$fields_here, c("y", "z", "w"))
  record("U09 references in other events or instances", ok, paste("here:", paste(r$fields_here, collapse = ",")))
})
run("U10 unquoted comparison inside a function", {
  v <- rc_compared_values("if([sex]=1,1,0)", "sex")
  record("U10 unquoted comparison inside a function", identical(v, "1"), paste(v, collapse = ","))
})
run("U11 missing data codes in REDCap's own format", {
  v <- rc_missing_codes("UNK, Unknown | NASK, Not asked")
  record("U11 missing data codes in REDCap's own format", identical(v, c("UNK", "NASK")), paste(v, collapse = ","))
})

run("U12 special characters survive writing in a C locale", {
  dd <- rc_read_dictionary(fx("dd_clean.csv"))
  lab <- "Jim\u00e9nez\u00a0\"quoted\", with comma"
  dd$field_label[2] <- lab
  old <- Sys.getlocale("LC_CTYPE")
  suppressWarnings(Sys.setlocale("LC_CTYPE", "C"))
  tmp <- tempfile(fileext = ".csv")
  res <- tryCatch({ rc_write_dictionary(dd, tmp); "" }, error = function(e) conditionMessage(e))
  suppressWarnings(Sys.setlocale("LC_CTYPE", old))
  back <- rc_read_dictionary(tmp)
  no_codes <- !any(grepl("<U+", readLines(tmp, warn = FALSE, encoding = "UTF-8"), fixed = TRUE))
  record("U12 special characters survive writing in a C locale",
         res == "" && no_codes && identical(back$field_label[2], lab) && nrow(back) == nrow(dd),
         paste(res, "| read back:", back$field_label[2]))
})
run("U13 encoding damage is caught", {
  old <- rc_read_dictionary(fx("dd_clean.csv"))
  old$field_label[2] <- "Enrollment\u00a0date (Jim\u00e9nez)"
  bad <- old
  bad$field_label[2] <- "Enrollment<U+00A0>date (Jim<U+00E9>nez)"
  spaces <- old
  spaces$field_label[2] <- "Enrollment date (Jim\u00e9nez)"
  v <- rc_validate_dictionary(bad, nm)$get()
  d1 <- rc_diff_dictionaries(old, bad)$findings$get()
  d2 <- rc_diff_dictionaries(old, spaces)$findings$get()
  ok <- any(v$check == "ENCODING-ESCAPE" & v$severity == "critical") &&
    any(d1$check == "DIFF-ENCODING" & d1$severity == "critical") &&
    any(d2$check == "DIFF-WHITESPACE" & d2$severity == "warning")
  record("U13 encoding damage is caught", ok,
         paste(c(v$check, d1$check, d2$check), collapse = ","))
})

# --- clean dictionary --------------------------------------------------------
for (use_p in c(FALSE, TRUE)) {
  tid <- if (use_p) "C02 clean dictionary (with project settings)" else "C01 clean dictionary"
  run(tid, {
    dd <- rc_read_dictionary(fx("dd_clean.csv"))
    f <- rc_validate_dictionary(dd, nm, if (use_p) project else NULL)$get()
    bad <- f[f$severity %in% c("critical", "warning"), , drop = FALSE]
    record(tid, nrow(bad) == 0, if (nrow(bad) > 0) paste(bad$check, bad$field, collapse = "; ") else "")
  })
}

run("C03 empty trailing rows are ignored", {
  tmp <- tempfile(fileext = ".csv")
  writeLines(c(readLines(fx("dd_clean.csv")), strrep(",", 17), strrep(",", 17)), tmp)
  dd <- rc_read_dictionary(tmp)
  f <- rc_validate_dictionary(dd, nm)$get()
  record("C03 empty trailing rows are ignored", nrow(dd) == 18 && !any(f$severity %in% c("critical", "warning")),
         paste("rows:", nrow(dd), "|", paste(f$check, collapse = ",")))
})
run("C04 running total across events is not circular", {
  dd <- rc_read_dictionary(fx("dd_clean.csv"))
  extra <- dd[dd$field_name == "mood_total", , drop = FALSE]
  extra$field_name <- "mood_running"
  extra$field_label <- "Running total"
  extra$select_choices_or_calculations <- "[previous-event-name][mood_running] + [mood_total]"
  dd2 <- rbind(dd, extra)
  dd2$.row <- seq_len(nrow(dd2)) + 1L
  f <- rc_validate_dictionary(dd2, nm)$get()
  record("C04 running total across events is not circular",
         !any(f$check %in% c("CALC-CIRCULAR", "LOGIC-SELF")) && !any(f$severity == "critical"),
         paste(f$check, collapse = ","))
})

# --- planted problems ----------------------------------------------------------
expd <- utils::read.csv(file.path(RC_TESTS_DIR, "expected_findings.csv"), colClasses = "character",
                       na.strings = character(0))
for (k in seq_len(nrow(expd))) {
  e <- expd[k, ]
  tid <- paste(e$test_id, e$description)
  run(tid, {
    dd <- rc_read_dictionary(fx(e$fixture))
    ev <- if (nzchar(e$events)) rc_read_events(fx(e$events)) else NULL
    mp <- if (nzchar(e$mapping)) rc_read_mapping(fx(e$mapping)) else NULL
    pr <- if (e$use_project == "yes") project else NULL
    f <- rc_validate_dictionary(dd, nm, pr, ev, mp)$get()
    hit <- any(f$check == e$expect_check & f$severity == e$expect_severity)
    found <- if (nrow(f) > 0) paste(unique(paste0(f$check, "/", f$severity)), collapse = ", ") else "nothing"
    record(tid, hit, if (!hit) paste("found:", found) else "")
  })
}

# --- form display logic -------------------------------------------------------
run("F01 valid form display logic passes", {
  f <- rc_validate_dictionary(rc_read_dictionary(fx("dd_clean.csv")), nm, project,
                              fdl = rc_read_fdl(fx("fdl_ok.csv")))$get()
  bad <- f[f$severity %in% c("critical", "warning"), , drop = FALSE]
  record("F01 valid form display logic passes", nrow(bad) == 0, paste(bad$check, collapse = ","))
})
run("F02 form display logic problems are caught", {
  f <- rc_validate_dictionary(rc_read_dictionary(fx("dd_clean.csv")), nm, project,
                              fdl = rc_read_fdl(fx("fdl_bad.csv")))$get()
  has <- function(ch, sev) any(f$check == ch & f$severity == sev)
  ok <- has("FDL-FLAG", "critical") && has("FDL-FORM", "critical") && has("LOGIC-FIELD", "critical") &&
    has("FDL-MERGE", "warning") && has("FDL-SELF", "warning")
  record("F02 form display logic problems are caught", ok, paste(unique(paste0(f$check, "/", f$severity)), collapse = ", "))
})
run("F03 conditions missing from the draft are flagged", {
  f <- rc_validate_dictionary(rc_read_dictionary(fx("dd_clean.csv")), nm, project,
                              fdl = rc_read_fdl(fx("fdl_partial.csv")),
                              fdl_old = rc_read_fdl(fx("fdl_ok.csv")))$get()
  record("F03 conditions missing from the draft are flagged",
         any(f$check == "FDL-DROPPED" & f$field == "mood"), paste(f$check, collapse = ","))
})

# --- build ---------------------------------------------------------------------
run("B01 full spec builds a clean dictionary", {
  res <- rc_build(rc_read_spec(fx("spec_full.json")))
  tmp <- tempfile(fileext = ".csv")
  rc_write_dictionary(res$dd, tmp)
  dd <- rc_read_dictionary(tmp)
  f <- rc_validate_dictionary(dd, nm)$get()
  bad <- f[f$severity %in% c("critical", "warning"), , drop = FALSE]
  record("B01 full spec builds a clean dictionary", nrow(dd) == 7 && nrow(bad) == 0,
         paste("rows:", nrow(dd), "| problems:", paste(bad$check, collapse = ",")))
})
run("B02 patch spec applies to baseline", {
  base <- rc_read_dictionary(fx("dd_clean.csv"))
  res <- rc_build(rc_read_spec(fx("spec_patch.json")), base, project$protected_forms)
  dd <- res$dd
  ok <- nrow(dd) == nrow(base) + 2L &&
    identical(utils::tail(unique(dd$form_name), 1), "sleep") &&
    identical(dd$field_name[match("dem_age", dd$field_name) + 1L], "dem_education") &&
    !("dem_notes" %in% dd$field_name) &&
    identical(dd$field_label[dd$field_name == "dem_handedness"], "Dominant hand") &&
    identical(dd$field_name[match("mood_band", dd$field_name) + 1L], "mood_rating")
  tmp <- tempfile(fileext = ".csv")
  rc_write_dictionary(dd, tmp)
  f <- rc_validate_dictionary(rc_read_dictionary(tmp), nm, project)$get()
  bad <- f[f$severity %in% c("critical", "warning"), , drop = FALSE]
  record("B02 patch spec applies to baseline", ok && nrow(bad) == 0,
         paste("rows:", nrow(dd), "| problems:", paste(bad$check, collapse = ",")))
})
run("B03 patch on a protected form is refused", {
  base <- rc_read_dictionary(fx("dd_clean.csv"))
  msg <- tryCatch({ rc_build(rc_read_spec(fx("spec_patch_protected.json")), base, project$protected_forms); "" },
                  error = function(e) conditionMessage(e))
  record("B03 patch on a protected form is refused", grepl("protected", msg), msg)
})
run("B04 numeric choice code is refused", {
  msg <- tryCatch({ rc_build(rc_read_spec(fx("spec_bad_code.json"))); "" },
                  error = function(e) conditionMessage(e))
  record("B04 numeric choice code is refused", grepl("strings", msg), msg)
})
run("B05 output outside drafts/ is refused", {
  record("B05 output outside drafts/ is refused",
         !rc_path_in_drafts("baseline/x.csv") && rc_path_in_drafts("study/drafts/2026-01-01_x/DataDictionary.csv"))
})

# --- diff ------------------------------------------------------------------------
run("D01 diff rates risky changes", {
  res <- rc_diff_dictionaries(rc_read_dictionary(fx("dd_clean.csv")),
                              rc_read_dictionary(fx("dd_changed.csv")), project)
  f <- res$findings$get()
  has <- function(ch, sev) any(f$check == ch & f$severity == sev)
  ok <- has("DIFF-CODES", "critical") && has("DIFF-REMOVED", "critical") &&
    has("DIFF-TYPE", "critical") && has("DIFF-TYPE", "suggestion") &&
    has("DIFF-PROTECTED", "critical") && has("DIFF-LABEL", "suggestion")
  record("D01 diff rates risky changes", ok, paste(unique(paste0(f$check, "/", f$severity)), collapse = ", "))
})
run("D02 diff of identical files is empty", {
  d <- rc_read_dictionary(fx("dd_clean.csv"))
  res <- rc_diff_dictionaries(d, d, project)
  record("D02 diff of identical files is empty", nrow(res$changes) == 0 && nrow(res$findings$get()) == 0)
})

# --- survey settings -------------------------------------------------------------
run("S01 styling-only settings change passes", {
  f <- rc_check_settings(rc_read_settings(fx("settings_new_ok.csv")), rc_read_settings(fx("settings_old.csv")))$get()
  record("S01 styling-only settings change passes", !any(f$severity == "critical"),
         paste(f$check, collapse = ","))
})
run("S02 behaviour change, style tag and bad color are caught", {
  f <- rc_check_settings(rc_read_settings(fx("settings_new_bad.csv")), rc_read_settings(fx("settings_old.csv")))$get()
  ok <- any(f$check == "SET-BEHAVIOR-CHANGED") && any(f$check == "CSS-STYLE-TAG") && any(f$check == "SET-COLOR-FORMAT")
  record("S02 behaviour change, style tag and bad color are caught", ok, paste(f$check, collapse = ","))
})

run("S03 apply_settings changes only design columns", {
  base <- rc_read_settings(fx("settings_old.csv"))
  ch <- jsonlite::fromJSON(fx("settings_changes.json"), simplifyVector = FALSE)
  res <- rc_apply_settings(base, ch)
  tmp <- file.path(tempdir(), "drafts")
  dir.create(tmp, showWarnings = FALSE)
  out <- file.path(tmp, "SurveySettings.csv")
  rc_write_settings(res$settings, out)
  f <- rc_check_settings(rc_read_settings(out), base)$get()
  s <- rc_read_settings(out)
  ok <- identical(s$title[1], "Daily check-in") && identical(s$theme_bg_page[1], "F4F4F4") &&
    identical(s$save_and_return[1], base$save_and_return[1]) && !any(f$severity == "critical")
  record("S03 apply_settings changes only design columns", ok, paste(f$check, collapse = ","))
})
run("S04 apply_settings refuses behaviour columns", {
  base <- rc_read_settings(fx("settings_old.csv"))
  ch <- jsonlite::fromJSON(fx("settings_changes_bad.json"), simplifyVector = FALSE)
  msg <- tryCatch({ rc_apply_settings(base, ch); "" }, error = function(e) conditionMessage(e))
  record("S04 apply_settings refuses behaviour columns", grepl("design columns", msg), msg)
})

run("S05 apply_settings refuses values REDCap does not accept", {
  base <- rc_read_settings(fx("settings_old.csv"))
  msg <- tryCatch({ rc_apply_settings(base, list(all_surveys = list(text_size = "HUGE"))); "" },
                  error = function(e) conditionMessage(e))
  record("S05 apply_settings refuses values REDCap does not accept", grepl("not allowed", msg), msg)
})
run("S06 invalid design value in a draft is caught", {
  old <- rc_read_settings(fx("settings_old.csv"))
  new <- old
  new$font_family <- "99"
  f <- rc_check_settings(new, old)$get()
  record("S06 invalid design value in a draft is caught", any(f$check == "SET-VALUE" & f$severity == "critical"),
         paste(f$check, collapse = ","))
})
run("S07 surveys left out of a draft keep their settings", {
  old <- rc_read_settings(fx("settings_old.csv"))
  old2 <- rbind(old, old)
  old2$form_name[2] <- "sleep"
  fnd <- rc_check_settings(old2[1, , drop = FALSE], old2)
  f <- fnd$get()
  record("S07 surveys left out of a draft keep their settings",
         !any(f$severity == "critical") && any(grepl("sleep", fnd$notes(), fixed = TRUE)),
         paste(f$check, collapse = ","))
})

run("S08 theme IDs: built-in warn, unknown are critical unless confirmed", {
  old <- rc_read_settings(fx("settings_old.csv"))
  old$theme <- "4"
  new <- old
  new$theme <- "4"
  f1 <- rc_check_settings(new, old)$get()
  new$theme <- "23"
  f2 <- rc_check_settings(new, old)$get()
  new$theme <- ""
  f3 <- rc_check_settings(new, old)$get()
  pr <- project
  pr$extra_theme_ids <- "23"
  new4 <- new
  new4$theme <- "23"
  f4 <- rc_check_settings(new4, old, project = pr)$get()
  ok <- any(f1$check == "SET-THEME-ID" & f1$severity == "warning") &&
    any(f2$check == "SET-THEME-ID" & f2$severity == "critical" & grepl("not one of", f2$message)) &&
    !any(f3$check == "SET-THEME-ID") &&
    any(f4$check == "SET-THEME-ID" & f4$severity == "warning") && !any(f4$severity == "critical")
  record("S08 theme IDs: built-in warn, unknown are critical unless confirmed", ok,
         paste(c(f1$check, "|", f2$check, "|", f3$check, "|", f4$check), collapse = ","))
})

run("S09 settings that differ across surveys are summarised", {
  base <- rc_read_settings(fx("settings_old.csv"))
  df <- rbind(base, base, base)
  df$form_name <- c("mood", "sleep", "consent")
  df$text_size <- c("LARGE", "LARGE", "NORMAL")
  df$custom_css[3] <- "/* consent page */ #questiontable { font-size: 18px; }"
  df$survey_width_percent <- "80"
  md <- rc_settings_summary(df)
  ok <- any(grepl("^\\| text_size \\| design \\| LARGE \\(2\\) \\| NORMAL: consent \\|$", md)) &&
    any(grepl("custom_css", md) & grepl("version B: consent", md)) &&
    any(grepl("^\\| survey_width_percent \\| 80 \\|", md)) &&
    !any(grepl("^\\| title ", md))
  record("S09 settings that differ across surveys are summarised", ok, paste(md, collapse = " / "))
})

# --- survey behavior -----------------------------------------------------------
beh_base <- function() {
  b <- rc_read_settings(fx("settings_old.csv"))
  b$save_and_return_code_bypass <- "N"
  b$edit_completed_response <- "N"
  b$end_survey_redirect_next_survey_logic <- ""
  b
}
run("S10 apply_behavior changes behavior columns only", {
  base <- beh_base()
  res <- rc_apply_behavior(base, list(surveys = list(mood = list(save_and_return = "Y"))))
  msg <- tryCatch({ rc_apply_behavior(base, list(all_surveys = list(title = "x"))); "" },
                  error = function(e) conditionMessage(e))
  ok <- identical(res$settings$save_and_return[1], "Y") && identical(res$settings$title[1], base$title[1]) &&
    grepl("only behavior columns", msg)
  record("S10 apply_behavior changes behavior columns only", ok, msg)
})
run("S11 apply_behavior refuses values REDCap does not accept", {
  base <- beh_base()
  m1 <- tryCatch({ rc_apply_behavior(base, list(all_surveys = list(save_and_return = "maybe"))); "" },
                 error = function(e) conditionMessage(e))
  base$survey_expiration <- ""
  m2 <- tryCatch({ rc_apply_behavior(base, list(all_surveys = list(survey_expiration = "2027-01-01"))); "" },
                 error = function(e) conditionMessage(e))
  record("S11 apply_behavior refuses values REDCap does not accept",
         grepl("not allowed", m1) && grepl("YYYY-MM-DD HH:MM:SS", m2), paste(m1, "|", m2))
})
run("S12 planned behavior changes pass, unplanned ones are critical", {
  old <- beh_base()
  plan <- list(surveys = list(mood = list(save_and_return = "Y")))
  new <- rc_apply_behavior(old, plan)$settings
  pl <- rc_planned_cells(plan, new$form_name)
  f1 <- rc_check_settings(new, old, pl)$get()
  new2 <- new
  new2$survey_enabled <- "N"
  f2 <- rc_check_settings(new2, old, pl)$get()
  pl3 <- rc_planned_cells(list(surveys = list(mood = list(save_and_return = "N"))), new$form_name)
  f3 <- rc_check_settings(new, old, pl3)$get()
  ch <- rc_behavior_changes(new, old, pl)
  ok <- !any(f1$severity == "critical") &&
    any(f2$check == "SET-BEHAVIOR-CHANGED" & f2$severity == "critical") &&
    any(f3$check == "SET-BEHAVIOR-UNPLANNED") &&
    !is.null(ch) && identical(ch$planned[1], "yes") && grepl("^2 ", ch$tier[1])
  record("S12 planned behavior changes pass, unplanned ones are critical", ok,
         paste(c(f1$check, "|", f2$check, "|", f3$check), collapse = ","))
})
run("S13 behavior settings that do not fit together are flagged", {
  old <- beh_base()
  new <- old
  new$save_and_return <- "N"
  new$save_and_return_code_bypass <- "Y"
  new$edit_completed_response <- "Y"
  pr <- project
  pr$econsent_forms <- "mood"
  f <- rc_check_settings(new, old, rc_planned_cells(list(all_surveys = list(save_and_return_code_bypass = "Y",
                                                                             edit_completed_response = "Y")),
                                                    new$form_name), pr)$get()
  ok <- any(f$check == "BEH-SAVE-RETURN" & f$severity == "warning") &&
    any(f$check == "BEH-ECONSENT-EDIT" & f$severity == "critical") &&
    any(f$check == "BEH-CODE-BYPASS")
  record("S13 behavior settings that do not fit together are flagged", ok, paste(f$check, collapse = ","))
})
run("S14 auto-continue logic is checked against the dictionary", {
  old <- beh_base()
  new <- old
  new$end_survey_redirect_next_survey_logic <- "[no_such_field]='1'"
  pl <- rc_planned_cells(list(surveys = list(mood = list(end_survey_redirect_next_survey_logic = "[no_such_field]='1'"))),
                         new$form_name)
  f <- rc_check_settings(new, old, pl, project, rc_read_dictionary(fx("dd_clean.csv")), nm)$get()
  record("S14 auto-continue logic is checked against the dictionary",
         any(f$check == "LOGIC-FIELD" & f$field == "mood"), paste(f$check, f$field, collapse = ","))
})

# --- NDA mapping -----------------------------------------------------------------
run("N01 NDA mapping problems are caught", {
  f <- rc_check_nda(rc_read_nda_mapping(fx("nda_mapping_test.csv")), rc_read_nda_defs(fx("nda")),
                    rc_read_dictionary(fx("dd_clean.csv")))$get()
  has <- function(ch) any(f$check == ch)
  ok <- has("NDA-ELEMENT-UNKNOWN") && has("NDA-REASON") && has("NDA-VALUE-RANGE") &&
    has("NDA-REQUIRED-MISSING") && !any(f$field == "mood_01" & f$severity != "suggestion")
  record("N01 NDA mapping problems are caught", ok, paste(unique(f$check), collapse = ","))
})

# --- 0.3.0: instance references and repeating setup -------------------------------
run("U14 instance references", {
  r <- rc_parse_refs("[mood_total][previous-instance] + [x][2] + [form-url:demo][new-instance] + [y][current-instance]")
  ok <- nrow(r$instance_field) == 2 && setequal(r$instance_field$field, c("mood_total", "x")) &&
    identical(r$form_instance$form, "demo") && identical(r$form_instance$qualifier, "new-instance")
  record("U14 instance references", ok, paste(c(r$instance_field$field, "|", r$form_instance$form), collapse = ","))
})
run("U15 piping inside HTML attributes is read in labels", {
  lab <- "<a href=\"[form-url:demo][last-instance]\">Open</a>"
  a <- rc_parse_refs(lab, strip_quotes = FALSE)
  b <- rc_parse_refs(lab)
  record("U15 piping inside HTML attributes is read in labels",
         nrow(a$form_instance) == 1 && nrow(b$form_instance) == 0, paste(nrow(a$form_instance), nrow(b$form_instance)))
})
run("R01 repeating setup checks", {
  f <- rc_validate_dictionary(rc_read_dictionary(fx("dd_repeat.csv")), nm, project,
                              rc_read_events(fx("events_test.csv")), rc_read_mapping(fx("mapping_test.csv")),
                              repeating = rc_read_repeating(fx("repeating_test.csv")))$get()
  ri <- f[f$check == "REPEAT-INSTANCE", , drop = FALSE]
  ok <- nrow(ri) == 2 && all(ri$field == "dem_link") && all(ri$severity == "warning") &&
    any(f$check == "REPEAT-FORM" & f$field == "sleep") &&
    any(f$check == "REPEAT-EVENT" & f$field == "visit_9_arm_1") &&
    any(f$check == "REPEAT-MAP" & f$field == "enrollment") &&
    !any(f$field == "mood_prev" & f$severity %in% c("critical", "warning"))
  record("R01 repeating setup checks", ok, paste(unique(paste0(f$check, "/", f$field)), collapse = ", "))
})
run("R02 without a repeating setup the instance check is skipped, not guessed", {
  fnd <- rc_validate_dictionary(rc_read_dictionary(fx("dd_repeat.csv")), nm, project)
  f <- fnd$get()
  record("R02 without a repeating setup the instance check is skipped, not guessed",
         !any(f$check == "REPEAT-INSTANCE") && any(grepl("Repeating setup", fnd$skipped())), paste(f$check, collapse = ","))
})

# --- 0.3.0: calculated fields with branching, noise controls ------------------------
run("V01 only new findings with --old", {
  base <- rc_read_dictionary(fx("dd_clean.csv"))
  t13 <- rc_read_dictionary(fx("t13_identifier.csv"))
  t29 <- rc_read_dictionary(fx("t29_calc_branching_hidden.csv"))
  a <- rc_new_findings(rc_validate_dictionary(t29, nm), rc_validate_dictionary(t13, nm), "t13")
  same <- rc_new_findings(rc_validate_dictionary(t13, nm), rc_validate_dictionary(t13, nm), "t13")
  fa <- a$get()
  ok <- any(fa$check == "CALC-BRANCHING") && !any(fa$check == "IDENT-POSSIBLE") &&
    nrow(same$get()) == 0 && same$unchanged[["warning"]] >= 1 &&
    grepl("UNCHANGED FROM BASELINE", rc_report_md("x", "", same))
  record("V01 only new findings with --old", ok, paste(fa$check, collapse = ","))
})
run("V02 identifier keyword checks can be turned off", {
  pr <- project
  pr$identifier_check <- "off"
  fnd <- rc_validate_dictionary(rc_read_dictionary(fx("t13_identifier.csv")), nm, pr)
  f <- fnd$get()
  record("V02 identifier keyword checks can be turned off",
         !any(f$check %in% c("IDENT-POSSIBLE", "IDENT-FREE-TEXT")) && any(grepl("identifier_check", fnd$notes())),
         paste(f$check, collapse = ","))
})

# --- 0.3.0: Project XML --------------------------------------------------------------
xml <- tryCatch(rc_read_project_xml(fx("project_test.REDCap.xml")), error = function(e) e)
run("X01 Project XML is read", {
  if (inherits(xml, "error")) stop(conditionMessage(xml))
  f <- xml$fdl
  ok <- identical(xml$version, "17.6.10") && identical(xml$record_id_field, "record_id") &&
    nrow(xml$events) == 2 && nrow(xml$mapping) == 3 &&
    identical(xml$repeating$form_name, "mood") && identical(xml$repeating$event_name, "followup_arm_1") &&
    nrow(f) == 3 && identical(f$control_condition[1], "[consent_given] = '1'") &&
    identical(f$control_condition[3], "[enroll_date] <> \"\"") && identical(f$event_name[3], "") &&
    identical(f$apply_to_survey_autocontinue[3], "n") && identical(f$apply_to_data_entry[1], "y") &&
    identical(xml$missing_codes, c("NA", "UNK")) &&
    identical(rc_av(xml$options, "PreventBranchingEraseValues"), "0") &&
    identical(names(xml$surveys), "mood") && length(xml$alerts) == 1 &&
    identical(rc_av(xml$alerts[[1]], "alert_title"), "Left-handed & consented") &&
    rc_xml_longitudinal(xml) == "yes" && nrow(xml$refs) >= 8
  record("X01 Project XML is read", ok,
         paste("events", nrow(xml$events), "| fdl", nrow(f), "| codes", paste(xml$missing_codes, collapse = ","),
               "| refs", nrow(xml$refs)))
})
run("X02 a Project XML with records is refused", {
  txt <- paste(readLines(fx("project_test.REDCap.xml"), warn = FALSE), collapse = "\n")
  txt <- sub("</Study>", "</Study>\n<ClinicalData StudyOID=\"Project.ToolkitTest\"></ClinicalData>", txt, fixed = TRUE)
  msg <- tryCatch({ rc_parse_project_xml(txt, "test.xml"); "" }, error = function(e) conditionMessage(e))
  record("X02 a Project XML with records is refused", grepl("record data", msg), msg)
})
run("X03 fields used by alerts, reports and settings are checked", {
  if (inherits(xml, "error")) stop(conditionMessage(xml))
  dd <- rc_read_dictionary(fx("dd_clean.csv"))
  rp <- xml$repeating
  f1 <- rc_validate_dictionary(dd, nm, project, xml$events, xml$mapping, rc_xml_fdl_for_check(xml),
                               repeating = rp, xml = xml)$get()
  dd2 <- dd[dd$field_name != "dem_handedness", , drop = FALSE]
  f2 <- rc_validate_dictionary(dd2, nm, project, xml$events, xml$mapping, rc_xml_fdl_for_check(xml),
                               repeating = rp, xml = xml)$get()
  clean1 <- !any(f1$check %in% c("LOGIC-FIELD", "XML-FIELD", "XML-PIPE", "XML-FORM", "FDL-FORM", "REPEAT-INSTANCE"))
  ok <- clean1 && any(f2$check == "LOGIC-FIELD" & f2$severity == "critical" & grepl("^Alert", f2$field)) &&
    any(f2$check == "LOGIC-FIELD" & grepl("^Report", f2$field)) &&
    any(f2$check == "XML-FIELD" & grepl("fields$", f2$field))
  record("X03 fields used by alerts, reports and settings are checked", ok,
         paste(c(unique(f1$check), "|", unique(paste0(f2$check, "/", f2$field))), collapse = ","))
})
run("X04 drift between two XML files", {
  txt <- paste(readLines(fx("project_test.REDCap.xml"), warn = FALSE), collapse = "\n")
  old_txt <- sub("save_and_return=\"1\"", "save_and_return=\"0\"", txt, fixed = TRUE)
  old_txt <- sub("<redcap:PreventBranchingEraseValues>0<", "<redcap:PreventBranchingEraseValues>1<", old_txt, fixed = TRUE)
  old_txt <- sub("email_sent=\"1\"", "email_sent=\"0\"", old_txt, fixed = TRUE)
  old_txt <- gsub("<redcap:RepeatingInstrument [^>]*/>", "", old_txt)
  d <- rc_xml_drift(rc_parse_project_xml(txt, "new"), rc_parse_project_xml(old_txt, "old"))$get()
  ok <- any(d$check == "XML-DRIFT-SURVEY" & grepl("save_and_return", d$message)) &&
    any(d$check == "XML-DRIFT-OPTION" & d$field == "PreventBranchingEraseValues") &&
    any(d$check == "XML-DRIFT-REPEAT") && !any(d$check == "XML-DRIFT-ALERT")
  same <- rc_xml_drift(rc_parse_project_xml(txt, "a"), rc_parse_project_xml(txt, "b"))$get()
  record("X04 drift between two XML files", ok && nrow(same) == 0, paste(d$check, collapse = ","))
})
run("X05 Project XML compared with project_settings.json", {
  if (inherits(xml, "error")) stop(conditionMessage(xml))
  f <- rc_check_xml(xml, project, rc_read_dictionary(fx("dd_clean.csv")))$get()
  ok <- any(f$check == "XML-VERSION") && any(f$check == "XML-ECONSENT" & f$field == "mood") &&
    any(f$check == "XML-MISSING-CODES") && !any(f$check == "XML-DICT") && any(f$check == "XML-NAMES-VERSION")
  record("X05 Project XML compared with project_settings.json", ok, paste(f$check, collapse = ","))
})

# --- 0.3.0: close-out status and saved reports -------------------------------------
run("W01 close-out status", {
  ws <- file.path(tempfile("ws"))
  dir.create(file.path(ws, "drafts", "2026-12-01_a", ".claude", "agent-memory", "redcap-builder"), recursive = TRUE)
  dir.create(file.path(ws, "drafts", "2026-12-05_b"), recursive = TRUE)
  dir.create(file.path(ws, "history", "2026-11-01_c"), recursive = TRUE)
  dir.create(file.path(ws, "baseline"))
  writeLines("{}", file.path(ws, "project_settings.json"))
  writeLines(c("# Changelog", "", "| Date uploaded | Change folder | What changed | Uploaded by | Review result |",
               "|---|---|---|---|---|", "| 2026-12-02 | 2026-12-01_a | new form | DP | PASS |"), file.path(ws, "CHANGELOG.md"))
  writeLines("x", file.path(ws, "drafts", "2026-12-01_a", ".claude", "agent-memory", "redcap-builder", "MEMORY.md"))
  writeLines(c("| # | What to test | Expected | Result | Tested on |", "|---|---|---|---|---|", "| 1 | form opens | opens |  |  |"),
             file.path(ws, "drafts", "2026-12-01_a", "test_results.md"))
  writeLines(c("# Review: b", "", "## Result", "PASS WITH WARNINGS - fine."), file.path(ws, "drafts", "2026-12-05_b", "review_report.md"))
  writeLines(c("# Build notes", "Status: not ready, rebuild after the fix."), file.path(ws, "drafts", "2026-12-05_b", "build_notes.md"))
  writeLines("", file.path(ws, "baseline", "Study_DataDictionary_2026-11-15_1200.csv"))
  st <- rc_workspace_status(ws)
  f <- st$findings$get()
  has <- function(ch, fld) any(f$check == ch & f$field == fld)
  ok <- has("STATUS-NOT-MOVED", "2026-12-01_a") && has("STATUS-TESTS", "2026-12-01_a") &&
    has("STATUS-UNLOGGED", "2026-12-05_b") && has("STATUS-STALE-TEXT", "2026-12-05_b") &&
    has("STATUS-HISTORY-UNLOGGED", "2026-11-01_c") && any(f$check == "STATUS-MEMORY") &&
    any(f$check == "STATUS-BASELINE-OLD") && any(f$check == "STATUS-CHANGELOG") && nrow(st$table) == 3
  unlink(ws, recursive = TRUE)
  record("W01 close-out status", ok, paste(unique(paste0(f$check, "/", f$field)), collapse = ", "))
})
run("W02 reports are saved only inside drafts/", {
  d <- file.path(tempfile("ws"), "drafts")
  dir.create(d, recursive = TRUE)
  out <- file.path(d, "script_checks.md")
  capture.output(rc_emit("# Report\nRESULT: critical=0 warning=0 suggestion=0", list(report = out)))
  bad <- tryCatch({ capture.output(rc_emit("x", list(report = file.path(dirname(d), "baseline.md")))); FALSE },
                  error = function(e) TRUE)
  ok <- file.exists(out) && identical(readLines(out)[1], "# Report") && bad
  unlink(dirname(d), recursive = TRUE)
  record("W02 reports are saved only inside drafts/", ok)
})

# --- 0.4.0 -------------------------------------------------------------------------
run("CB01 calculated fields with branching: safe pattern vs erase prompt", {
  fnd <- rc_validate_dictionary(rc_read_dictionary(fx("dd_calc_branching.csv")), nm)
  f <- fnd$get()
  cbf <- f[f$check == "CALC-BRANCHING", , drop = FALSE]
  sev <- function(x) { s <- cbf$severity[cbf$field == x]; if (length(s) == 0) "none" else s[1] }
  ok <- sev("cb_safe") == "none" && sev("cb_else") == "critical" && sev("cb_other") == "warning" &&
    sev("cb_noif") == "critical" && sev("cb_date") == "critical" &&
    any(grepl("KB-008", fnd$notes())) && grepl("certain", cbf$message[cbf$field == "cb_else"][1])
  record("CB01 calculated fields with branching: safe pattern vs erase prompt", ok,
         paste(paste0(cbf$field, "=", cbf$severity), collapse = ", "))
})
run("CB03 hidden calculated field in the safe pattern", {
  dd <- rc_read_dictionary(fx("dd_calc_branching.csv"))
  j <- match("cb_safe", dd$field_name)
  dd$field_annotation[j] <- "@HIDDEN"
  k <- match("cb_noif", dd$field_name)
  dd$field_annotation[k] <- "@HIDDEN-SURVEY"
  f <- rc_validate_dictionary(dd, nm)$get()
  cbf <- f[f$check == "CALC-BRANCHING", , drop = FALSE]
  ok <- identical(cbf$severity[cbf$field == "cb_safe"], "warning") && identical(cbf$severity[cbf$field == "cb_noif"], "critical") &&
    grepl("adds nothing", cbf$message[cbf$field == "cb_safe"])
  record("CB03 hidden calculated field in the safe pattern", ok, paste(cbf$field, cbf$severity, collapse = ", "))
})
run("CB02 outer if() parsing", {
  a <- rc_outer_if(" ( if([a]='1', if([b]>2, 'x', 'y'), '') ) ")
  b <- rc_outer_if("if([a]='1', 1, '') + 1")
  e <- rc_outer_if("if([a]='it\\'s', 'x', '')")
  ok <- !is.null(a) && identical(a$cond, "[a]='1'") && identical(a$no, "''") && is.null(b) &&
    identical(rc_logic_norm("([a] != \"1\" AND [b]=2)"), rc_logic_norm("[a]<>1 and [b] = '2'")) &&
    !is.null(e) && identical(e$no, "''")
  record("CB02 outer if() parsing", ok)
})
run("EV01 [x] without an event name on another event", {
  dd <- rc_read_dictionary(fx("t29_calc_branching_hidden.csv"))
  sep_map <- data.frame(arm_num = "1", unique_event_name = c("baseline_arm_1", "followup_arm_1", "baseline_arm_1"),
                        form = c("enrollment", "mood", "demographics"), stringsAsFactors = FALSE)
  ev <- rc_read_events(fx("events_test.csv"))
  f1 <- rc_validate_dictionary(dd, nm, NULL, ev, sep_map)$get()
  f2 <- rc_validate_dictionary(dd, nm, NULL, ev, rc_read_mapping(fx("mapping_test.csv")))$get()
  ok <- any(f1$check == "LOGIC-OTHER-EVENT" & f1$field == "mood_total" & grepl("consent_given", f1$message)) &&
    !any(f2$check == "LOGIC-OTHER-EVENT")
  record("EV01 [x] without an event name on another event", ok,
         paste(f1$check[f1$check == "LOGIC-OTHER-EVENT"], f1$field[f1$check == "LOGIC-OTHER-EVENT"], collapse = ", "))
})
run("PR01 protecting every form is flagged", {
  pr <- project
  pr$protected_forms <- c("enrollment", "demographics", "mood")
  f <- rc_validate_dictionary(rc_read_dictionary(fx("dd_clean.csv")), nm, pr)$get()
  record("PR01 protecting every form is flagged", any(f$check == "PROTECTED-ALL"))
})
run("PR02 data-safe forms: new fields fine, type change and recode critical", {
  old <- rc_read_dictionary(fx("dd_clean.csv"))
  new <- old
  j <- match("dem_handedness", new$field_name)
  new$field_type[j] <- "radio"
  new$select_choices_or_calculations[j] <- "1, Right | 2, Left-handed or mixed | 3, Both"
  add <- new[j, , drop = FALSE]
  add$field_name <- "dem_extra"
  add$field_label <- "Extra question"
  new <- rbind(new, add)
  pr <- project
  pr$protected_forms <- character(0)
  pr$data_safe_forms <- "demographics"
  f <- rc_diff_dictionaries(old, new, pr)$findings$get()
  pr$data_safe_forms <- character(0)
  g <- rc_diff_dictionaries(old, new, pr)$findings$get()
  ok <- any(f$check == "DIFF-TYPE" & f$severity == "critical") && !any(f$check == "DIFF-PROTECTED") &&
    any(f$check == "DIFF-CODE-LABEL" & f$severity == "critical") &&
    !any(f$field == "dem_extra" & f$severity == "critical") &&
    any(g$check == "DIFF-TYPE" & g$severity == "suggestion") && any(g$check == "DIFF-CODE-LABEL" & g$severity == "warning")
  record("PR02 data-safe forms: new fields fine, type change and recode critical", ok, paste(f$check, f$severity, collapse = ", "))
})
run("AD01 approved deletions are a gated warning", {
  old <- rc_read_dictionary(fx("dd_clean.csv"))
  new <- old[!old$field_name %in% c("dem_notes", "dem_age"), , drop = FALSE]
  sp <- tempfile(fileext = ".json")
  writeLines('{"mode": "patch", "approved_deletions": [{"field": "dem_notes", "reason": "never used; no data"}]}', sp)
  ap <- rc_read_approved_deletions(sp)
  f <- rc_diff_dictionaries(old, new, project, ap)$findings$get()
  unlink(sp)
  ok <- any(f$check == "DIFF-REMOVED-APPROVED" & f$field == "dem_notes" & f$severity == "warning") &&
    !any(f$check == "DIFF-REMOVED" & f$field == "dem_notes") &&
    any(f$check == "DIFF-REMOVED" & f$field == "dem_age" & f$severity == "critical")
  record("AD01 approved deletions are a gated warning", ok, paste(f$check, f$field, collapse = ", "))
})
run("AC01 accepted findings are listed, not counted", {
  js <- tempfile(fileext = ".json")
  writeLines('{"accepted_findings": [{"check": "IDENT-POSSIBLE", "field": "participant_phone", "reason": "staff phone, not a participant", "decided_by": "DP", "date": "2026-12-15"}, {"check": "X-NO-REASON", "field": "x"}]}', js)
  pr <- rc_read_project(js)
  unlink(js)
  base <- rc_validate_dictionary(rc_read_dictionary(fx("t13_identifier.csv")), nm)
  acc <- rc_accept(base, pr)
  f <- acc$get()
  md <- rc_report_md("x", "", acc)
  crit <- rc_findings()
  crit$add("critical", "IDENT-POSSIBLE", 5L, "participant_phone", "now critical")
  still <- rc_accept(crit, pr)$get()
  ok <- !any(f$check == "IDENT-POSSIBLE") && nrow(acc$accepted) == 1 && grepl("Accepted findings (not counted)", md, fixed = TRUE) &&
    any(f$check == "SETTINGS-ACCEPTED") && nrow(still[still$severity == "critical", ]) == 1
  record("AC01 accepted findings are listed, not counted", ok, paste(f$check, collapse = ","))
})
run("VS01 toolkit older than the workspace", {
  f <- rc_findings()
  rc_check_toolkit_version(f, list(toolkit_version = "99.0.0"))
  g <- rc_findings()
  rc_check_toolkit_version(g, list(toolkit_version = "0.0.1"))
  record("VS01 toolkit older than the workspace",
         any(f$get()$check == "TOOLKIT-OLD") && nrow(g$get()) == 0 && length(g$notes()) == 1)
})
run("DF01 diff labels and calculated-text changes", {
  old <- rc_read_dictionary(fx("dd_clean.csv"))
  new <- old
  j <- match("mood_band", new$field_name)
  new$field_annotation[j] <- "@CALCTEXT(if([mood_total]>=7,'higher','lower')) @HIDDEN-SURVEY"
  res <- rc_diff_dictionaries(old, new, project)
  md1 <- rc_diff_md(res, "a.csv", "b.csv")
  md2 <- rc_diff_md(res, "a.csv", "b.csv", "Draft", "Live")
  f <- res$findings$get()
  ok <- grepl("Old: a.csv", md1, fixed = TRUE) && grepl("Live: b.csv", md2, fixed = TRUE) &&
    !grepl("Baseline:", md1, fixed = TRUE) && any(f$check == "DIFF-CALC" & f$field == "mood_band" & grepl("rule H", f$message))
  record("DF01 diff labels and calculated-text changes", ok)
})
run("FR01 find_refs kinds", {
  pl <- data.frame(source = "t", where = "w", item = "i",
                   text = "[a] = 'x' and [field-label:a] and \"a\" and [ev][a] and a___2", stringsAsFactors = FALSE)
  h <- rc_find_field(pl, "a")
  ok <- identical(h$kind, c("reference", "smart variable", "text", "reference", "text"))
  record("FR01 find_refs kinds", ok, paste(h$kind, collapse = ","))
})
run("FR02 find_refs across dictionary and XML", {
  if (inherits(xml, "error")) stop(conditionMessage(xml))
  pl <- rc_refs_places(rc_read_dictionary(fx("dd_clean.csv")), xml)
  h <- rc_find_refs(pl, c("consent_given", "mood_total"), "Please answer")
  cg <- h[h$target == "consent_given", , drop = FALSE]
  ok <- any(cg$source == "dictionary") && any(grepl("^Alert", cg$where)) && any(grepl("^Form display logic", cg$where)) &&
    any(grepl("^Record dashboard", cg$where)) &&
    any(h$target == "mood_total" & grepl("^Repeating setup", h$where)) &&
    any(h$target == "Please answer" & grepl("^Survey settings for mood", h$where)) &&
    grepl("RESULT: places=", rc_refs_md(h, c("consent_given", "mood_total"), "Please answer", NULL, ""), fixed = TRUE)
  record("FR02 find_refs across dictionary and XML", ok, paste(unique(paste(h$target, h$where)), collapse = " | "))
})
run("X06 survey logos: new attachment IDs are not drift, new content is", {
  txt <- paste(readLines(fx("project_test.REDCap.xml"), warn = FALSE), collapse = "\n")
  att <- function(id, content) paste0("<redcap:OdmAttachmentGroup><redcap:OdmAttachment ID=\"", id,
                                      "\" DocName=\"logo.png\" MimeType=\"image/png\"><![CDATA[", content,
                                      "]]></redcap:OdmAttachment></redcap:OdmAttachmentGroup>\n</GlobalVariables>")
  mk <- function(id, content) {
    t <- sub("</GlobalVariables>", att(id, content), txt, fixed = TRUE)
    rc_parse_project_xml(sub("theme=\"\"", paste0("logo=\"", id, "\" theme=\"\""), t, fixed = TRUE), id)
  }
  a <- mk("ATT1", "iVBORw0KGgoAAAANSUhEUg")
  b <- mk("ATT9", "iVBORw0KGgoAAAANSUhEUg")
  c2 <- mk("ATT5", "iVBORw0KGgoAAAANSUhEUgXYZ")
  same <- rc_xml_drift(b, a)$get()
  diff <- rc_xml_drift(c2, a)$get()
  ok <- length(a$attachments) == 1 && nrow(same) == 0 &&
    any(diff$check == "XML-DRIFT-SURVEY" & grepl("attached file changed", diff$message))
  record("X06 survey logos: new attachment IDs are not drift, new content is", ok, paste(c(same$message, diff$message), collapse = " | "))
})
run("W03 status: placeholders, toolkit version, open review folders", {
  ws <- file.path(tempfile("ws"))
  dir.create(file.path(ws, "drafts", "2026-12-10_review_baseline"), recursive = TRUE)
  writeLines('{"toolkit_version": "99.0.0", "redcap_version": "17.6.10"}', file.path(ws, "project_settings.json"))
  writeLines(c("# <PROJECT TITLE> (pid <PID>)", "Change folders: drafts/<YYYY-MM-DD>_<changeset>/"), file.path(ws, "CLAUDE.md"))
  writeLines(c("## Result", "PASS - fine."), file.path(ws, "drafts", "2026-12-10_review_baseline", "review_report.md"))
  f <- rc_workspace_status(ws)$findings$get()
  ph <- f$message[f$check == "STATUS-PLACEHOLDER"]
  ok <- length(ph) == 1 && grepl("<PROJECT TITLE>", ph) && grepl("<PID>", ph) && !grepl("YYYY", ph) &&
    any(f$check == "TOOLKIT-OLD") && any(f$check == "STATUS-REVIEW-OPEN") && any(f$check == "STATUS-NAMES-VERSION")
  unlink(ws, recursive = TRUE)
  record("W03 status: placeholders, toolkit version, open review folders", ok, paste(f$check, collapse = ","))
})
run("W04 reports may be saved in history/ too", {
  d <- file.path(tempfile("ws"), "history", "2026-12-01_a")
  dir.create(d, recursive = TRUE)
  out <- file.path(d, "closeout.md")
  capture.output(rc_emit("# Close-out\nRESULT: critical=0 warning=0 suggestion=0", list(report = out)))
  ok <- file.exists(out) && !rc_path_in_drafts(out) && rc_path_in_drafts(out, c("drafts", "history")) &&
    !rc_path_in_drafts("drafts/../x.md")
  unlink(dirname(dirname(d)), recursive = TRUE)
  record("W04 reports may be saved in history/ too", ok)
})

# --- 0.4.1: alerts that email participants ------------------------------------------
run("AL01 alerts CSV: staff CC and email-failure address for participant emails", {
  pr <- project
  pr$staff_email_domains <- "example.org"
  pr$staff_email_fields <- "coordinator_email"
  res <- rc_check_alerts(rc_read_alerts_csv(fx("alerts_test.csv")), pr, rc_read_dictionary(fx("dd_clean.csv")), "critical")
  f <- res$findings$get()
  at <- function(id) startsWith(f$field, paste0("Alert ", id, " "))
  ok <- any(f$check == "ALERT-STAFF-CC" & at("A-2") & f$severity == "critical" & grepl("BCC", f$message)) &&
    any(f$check == "ALERT-EMAIL-FAILED" & at("A-2") & f$severity == "critical") &&
    any(f$check == "ALERT-EMAIL-FAILED" & at("A-4") & f$severity == "warning") &&
    !any(f$check == "ALERT-STAFF-CC" & at("A-4")) &&
    any(f$check == "ALERT-RECIPIENT" & at("A-7") & f$severity == "suggestion") &&
    !any((at("A-1") | at("A-3") | at("A-5") | at("A-6")) & f$severity %in% c("critical", "warning")) &&
    nrow(res$summary) == 5
  record("AL01 alerts CSV: staff CC and email-failure address for participant emails", ok,
         paste(f$check, f$field, f$severity, collapse = "; "))
})
run("AL02 alerts already in REDCap (Project XML) are warnings", {
  if (inherits(xml, "error")) stop(conditionMessage(xml))
  f <- rc_check_alerts(rc_alerts_from_xml(xml), project, NULL, "warning")$findings$get()
  ok <- any(f$check == "ALERT-STAFF-CC" & f$severity == "warning") && any(f$check == "ALERT-EMAIL-FAILED" & f$severity == "warning") &&
    !any(f$severity == "critical")
  record("AL02 alerts already in REDCap (Project XML) are warnings", ok, paste(f$check, f$severity, collapse = "; "))
})
run("AL03 alert recipients are classified", {
  r <- rc_alert_recipients("[baseline_arm_1][contact_email]; Pi@Example.org, [survey-participant-email] x@sub.example.org y@other.net",
                           "coordinator_email", "example.org")
  ok <- identical(r$kind, c("participant", "staff", "participant", "staff", "external")) && identical(r$name[1], "contact_email")
  record("AL03 alert recipients are classified", ok, paste(r$kind, collapse = ","))
})
run("AL04 a file that is not an alerts CSV is refused", {
  msg <- tryCatch({ rc_read_alerts_csv(fx("dd_clean.csv")); "" }, error = function(e) conditionMessage(e))
  record("AL04 a file that is not an alerts CSV is refused", grepl("does not look like an Alerts", msg), msg)
})

# --- report ------------------------------------------------------------------------
rc_print("# Toolkit script tests\n")
rc_print(sprintf("Toolkit scripts v%s | R %s | jsonlite %s | text locale %s\n\n", RC_TOOLKIT_VERSION,
            paste(R.version$major, R.version$minor, sep = "."), as.character(utils::packageVersion("jsonlite")),
            Sys.getlocale("LC_CTYPE")))
rc_print("| Result | Test | Detail |\n|---|---|---|")
for (k in seq_len(nrow(results))) {
  rc_print(sprintf("| %s | %s | %s |", if (results$ok[k]) "PASS" else "FAIL",
              results$test[k], rc_md_escape(results$detail[k])))
}
n_fail <- sum(!results$ok)
rc_print(sprintf("\nTESTS: passed=%d failed=%d", sum(results$ok), n_fail))
quit(save = "no", status = if (n_fail > 0) 1L else 0L)
