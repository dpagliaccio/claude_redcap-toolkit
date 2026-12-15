# rc_settings.R
# Checks for a Survey Settings CSV draft and for form CSS files.
# Styling may change only the design columns below. Every other column
# controls survey behaviour or access and must stay as it is in the baseline.

RC_SURVEY_DESIGN_COLUMNS <- c(
  "title", "instructions", "acknowledgement", "survey_width_percent",
  "enhanced_choices", "text_size", "font_family", "custom_css", "theme",
  "theme_bg_page", "theme_text_buttons", "theme_text_title", "theme_bg_title",
  "theme_text_sectionheader", "theme_bg_sectionheader", "theme_text_question",
  "theme_bg_question", "question_auto_numbering", "question_by_section",
  "display_page_number", "hide_back_button", "show_required_field_text",
  "survey_show_font_resize", "text_to_speech", "text_to_speech_language",
  "survey_btn_text_prev_page", "survey_btn_text_next_page",
  "survey_btn_text_submit", "survey_btn_hide_submit", "repeat_survey_btn_text",
  "repeat_survey_btn_location")

# Allowed values for design columns, from the Survey Settings import help on
# our server (v17.6.7; see references/survey_settings_csv.md). Columns not
# listed take free text, or hex colors for theme_* columns.
RC_SURVEY_YN <- c("Y", "N")
RC_SURVEY_ALLOWED <- list(
  survey_width_percent = c("", "50", "60", "70", "80", "90", "100"),
  enhanced_choices = RC_SURVEY_YN,
  text_size = c("NORMAL", "LARGE", "VERY_LARGE"),
  font_family = c("", as.character(0:16)),
  theme = c("", as.character(1:10)),
  question_auto_numbering = RC_SURVEY_YN,
  question_by_section = RC_SURVEY_YN,
  display_page_number = RC_SURVEY_YN,
  hide_back_button = RC_SURVEY_YN,
  show_required_field_text = c("N", "Y", "ASTERISK_ONLY"),
  survey_show_font_resize = RC_SURVEY_YN,
  text_to_speech = c("N", "Y", "Y_INIT_OFF"),
  text_to_speech_language = c("", "pt-BR_IsabelaV3Voice", "en-GB_CharlotteV3Voice",
                              "en-GB_JamesV3Voice", "en-US_AllisonV3Voice",
                              "en-US_HenryV3Voice", "fr-CA_LouiseV3Voice",
                              "fr-FR_NicolasV3Voice", "fr-FR_ReneeV3Voice",
                              "de-DE_BirgitV3Voice", "de-DE_DieterV3Voice",
                              "it-IT_FrancescaV3Voice", "ja-JP_EmiV3Voice",
                              "ko-KR_JinV3Voice", "nl-NL_MerelV3Voice",
                              "es-ES_EnriqueV3Voice", "es-ES_LauraV3Voice",
                              "es-LA_SofiaV3Voice", "es-US_SofiaV3Voice"),
  survey_btn_hide_submit = RC_SURVEY_YN,
  repeat_survey_btn_location = c("HIDDEN", "BEFORE_SUBMIT", "AFTER_SUBMIT"))

RC_SURVEY_THEMES <- c("1" = "Flat White", "2" = "Slate and Khaki", "3" = "Colorful Pastel",
                      "4" = "Blue Skies", "5" = "Cappucino", "6" = "Red Brick",
                      "7" = "Grayscale", "8" = "Plum", "9" = "Forest Green",
                      "10" = "Sunny Day")

# Warn about any survey whose row sets a theme ID (built-in or not), so the
# person checks it before uploading. Checked on every row, changed or not.
rc_check_theme_ids <- function(new, fnd, project = NULL) {
  if (!"theme" %in% names(new)) return(invisible(NULL))
  confirmed <- if (is.null(project)) character(0) else project$extra_theme_ids
  colors <- grep("^theme_", names(new), value = TRUE)
  for (j in seq_len(nrow(new))) {
    th <- trimws(new$theme[j])
    if (is.na(th) || !nzchar(th)) next
    u <- new$form_name[j]
    if (!grepl("^[0-9]+$", th)) {
      fnd$add("critical", "SET-VALUE", NA, u, paste0("theme = '", th, "' is not a theme ID; use blank or a number."))
      next
    }
    if (!(th %in% names(RC_SURVEY_THEMES)) && !(th %in% confirmed)) {
      fnd$add("critical", "SET-THEME-ID", NA, u, paste0(
        "theme = ", th, " is not one of the built-in themes listed in our server's import help (1-10). It is probably a theme saved by one user or on another server, and the upload can fail or apply the wrong look. Leave theme blank and set the theme_* colors, or, if this ID is confirmed to upload on our server, add it to extra_theme_ids in project_settings.json."))
      next
    }
    what <- if (th %in% names(RC_SURVEY_THEMES)) {
      paste0("built-in theme ", th, " (", RC_SURVEY_THEMES[[th]], ")")
    } else {
      paste0("theme ID ", th, " (listed in extra_theme_ids as confirmed on our server)")
    }
    set_colors <- colors[vapply(colors, function(cl) nzchar(trimws(new[[cl]][j])), logical(1))]
    fnd$add("warning", "SET-THEME-ID", NA, u, paste0(
      "This survey sets ", what, ". Theme IDs can cause problems on upload: check the theme exists on this server",
      if (length(set_colors) > 0) paste0(" and how it combines with the colors this row also sets (", paste(set_colors, collapse = ", "), ")") else "",
      ", or leave theme blank and set the colors in the theme_* columns instead."))
  }
  invisible(NULL)
}

# "" if the value is allowed for the column, otherwise a short explanation.
rc_settings_value_problem <- function(col, value) {
  v <- if (is.na(value)) "" else trimws(value)
  allowed <- RC_SURVEY_ALLOWED[[col]]
  if (!is.null(allowed)) {
    if (v %in% allowed) return("")
    return(paste0(col, " = '", v, "' is not allowed; use one of: ",
                  paste(ifelse(nzchar(allowed), allowed, "(blank)"), collapse = ", "), "."))
  }
  if (startsWith(col, "theme_") && nzchar(v) && !grepl("^#?[0-9A-Fa-f]{6}$", v)) {
    return(paste0(col, " = '", v, "' is not a 6-digit hex color."))
  }
  ""
}

rc_read_settings <- function(path) {
  df <- rc_read_csv(path)
  names(df) <- trimws(names(df))
  if (!"form_name" %in% names(df)) {
    rc_stop("'", basename(path), "' has no form_name column; it does not look like a Survey Settings CSV.")
  }
  df
}

rc_check_css <- function(css, where, fnd, field = "") {
  if (rc_blank(css)) return(invisible(NULL))
  low <- tolower(css)
  if (grepl("<style|</style", low)) {
    fnd$add("critical", "CSS-STYLE-TAG", NA, field, paste0(where, ": remove <style> tags; REDCap expects plain CSS rules."))
  }
  if (grepl("<script|javascript:|expression\\(", low)) {
    fnd$add("critical", "CSS-SCRIPT", NA, field, paste0(where, ": contains script code; only CSS is allowed."))
  }
  if (grepl("@import|url\\(\\s*['\"]?https?:", low)) {
    fnd$add("warning", "CSS-EXTERNAL", NA, field, paste0(where, ": loads files from another site. Host images and fonts on approved storage, and check they load for participants."))
  }
  opens <- lengths(regmatches(css, gregexpr("{", css, fixed = TRUE)))
  closes <- lengths(regmatches(css, gregexpr("}", css, fixed = TRUE)))
  if (opens != closes) {
    fnd$add("critical", "CSS-BRACES", NA, field, paste0(where, ": { and } are not balanced."))
  }
  invisible(NULL)
}

# planned: data.frame(form, col, value) from rc_planned_cells(); behavior changes
# listed there (with the same value) are expected, all others are critical.
rc_check_settings <- function(new, old = NULL, planned = NULL, project = NULL, dd = NULL,
                              nm = NULL, events = NULL, mapping = NULL) {
  fnd <- rc_findings()
  add <- fnd$add
  if (is.null(old)) {
    fnd$skip("Comparison with baseline (no --old file given): behaviour columns not checked")
  } else {
    lost <- setdiff(names(old), names(new))
    gained <- setdiff(names(new), names(old))
    if (length(lost) > 0) add("critical", "SET-COLUMNS", NA, "", paste0("Columns missing from the draft: ", paste(lost, collapse = ", ")))
    if (length(gained) > 0) add("critical", "SET-COLUMNS", NA, "", paste0("Columns not in the baseline: ", paste(gained, collapse = ", ")))
    fo <- old$form_name
    fw <- new$form_name
    not_in_draft <- setdiff(fo, fw)
    if (length(not_in_draft) > 0) {
      fnd$note(paste0(length(not_in_draft), " survey(s) are not in the draft; REDCap keeps their current settings: ",
                      paste(utils::head(not_in_draft, 20), collapse = ", "), if (length(not_in_draft) > 20) ", ..." else "", "."))
    }
    for (u in setdiff(fw, fo)) add("critical", "SET-FORMS", NA, u, "Survey not in the baseline. Turning surveys on or off is not a styling change.")
    cols <- intersect(names(old), names(new))
    changed_design <- character(0)
    for (u in intersect(fo, fw)) {
      i <- match(u, fo)
      j <- match(u, fw)
      for (cl in setdiff(cols, "form_name")) {
        a <- gsub("\r\n", "\n", old[[cl]][i])
        b <- gsub("\r\n", "\n", new[[cl]][j])
        if (identical(a, b)) next
        if (cl %in% RC_SURVEY_DESIGN_COLUMNS) {
          changed_design <- c(changed_design, paste0(u, ": ", cl))
        } else {
          k <- if (is.null(planned)) integer(0) else which(planned$form == u & planned$col == cl)
          if (length(k) == 0) {
            add("critical", "SET-BEHAVIOR-CHANGED", NA, u, paste0("Behavior setting '", cl, "' changed but is not in the planned changes (behavior_changes.json). Styling drafts must not change it; behavior changes go through /redcap-survey-behavior."))
          } else if (!identical(planned$value[k[1]], b)) {
            add("critical", "SET-BEHAVIOR-UNPLANNED", NA, u, paste0("Behavior setting '", cl, "' is '", b, "' in the draft but '", planned$value[k[1]], "' in the planned changes."))
          }
          prob <- rc_behavior_value_problem(cl, b)
          if (nzchar(prob)) add("critical", "SET-VALUE", NA, u, paste0(prob, " REDCap's import needs a valid value in every column."))
        }
      }
    }
    if (length(changed_design) > 0) {
      fnd$note(paste0("Design settings changed (", length(changed_design), "): ",
                      paste(utils::head(changed_design, 40), collapse = "; "),
                      if (length(changed_design) > 40) "; ..." else ""))
    }
  }
  if (!is.null(planned) && nrow(planned) > 0 && !is.null(old)) {
    for (k in seq_len(nrow(planned))) {
      i <- match(planned$form[k], old$form_name)
      j <- match(planned$form[k], new$form_name)
      if (is.na(j) || is.na(i) || !planned$col[k] %in% names(new)) {
        add("warning", "SET-PLAN-MISSING", NA, planned$form[k], paste0("Planned change to '", planned$col[k], "' is not in the draft."))
      } else if (identical(old[[planned$col[k]]][i], new[[planned$col[k]]][j]) &&
                 !identical(new[[planned$col[k]]][j], planned$value[k])) {
        add("warning", "SET-PLAN-MISSING", NA, planned$form[k], paste0("Planned change to '", planned$col[k], "' was not applied."))
      }
    }
  }
  rc_check_behavior_rules(new, old, fnd, project, dd, nm, events, mapping)
  rc_check_theme_ids(new, fnd, project)
  for (j in seq_len(nrow(new))) {
    u <- new$form_name[j]
    hit <- names(new)[vapply(new, function(col) grepl(RC_ESCAPE_PATTERN, col[j], perl = TRUE), logical(1))]
    if (length(hit) > 0) {
      add("critical", "SET-ENCODING", NA, u, paste0("Column(s) ", paste(hit, collapse = ", "), " contain <U+...> codes in place of special characters; the file was written with the wrong text encoding. Rebuild it rather than uploading."))
    }
    if ("custom_css" %in% names(new)) rc_check_css(new$custom_css[j], paste0("Survey CSS for ", u), fnd, u)
    i_old <- if (is.null(old)) NA_integer_ else match(u, old$form_name)
    for (cl in setdiff(intersect(RC_SURVEY_DESIGN_COLUMNS, names(new)), "theme")) {
      v <- new[[cl]][j]
      if (!is.na(i_old) && cl %in% names(old) && identical(old[[cl]][i_old], v)) next
      prob <- rc_settings_value_problem(cl, v)
      if (!nzchar(prob)) next
      if (startsWith(cl, "theme_") && cl != "theme") {
        add("warning", "SET-COLOR-FORMAT", NA, u, prob)
      } else {
        add("critical", "SET-VALUE", NA, u, paste0(prob, " REDCap's import needs a valid value in every column."))
      }
    }
  }
  fnd
}

# ---------------------------------------------------------------------------
# Behavior columns: risk tiers and allowed values
# ---------------------------------------------------------------------------

# Every Survey Settings column that is not a design column (and not form_name),
# with a risk tier used in reports:
#   1 = flow, 2 = access and answers, 3 = data leaving REDCap or deleted.
RC_SURVEY_BEHAVIOR_TIERS <- c(
  end_survey_redirect_next_survey = 1L, end_survey_redirect_next_survey_logic = 1L,
  end_survey_redirect_redcap_share_before_next_survey = 1L, end_survey_redirect_url = 1L,
  stop_action_acknowledgement = 1L, offline_instructions = 1L, response_limit_custom_text = 1L,
  save_and_return = 2L, save_and_return_code_bypass = 2L, edit_completed_response = 2L,
  survey_auth_enabled_single = 2L, response_limit = 2L, response_limit_include_partials = 2L,
  survey_time_limit_days = 2L, survey_time_limit_hours = 2L, survey_time_limit_minutes = 2L,
  survey_expiration = 2L, repeat_survey_enabled = 2L, promis_skip_question = 2L,
  survey_enabled = 3L, confirmation_email_from_display = 3L, confirmation_email_from = 3L,
  confirmation_email_subject = 3L, confirmation_email_content = 3L,
  confirmation_email_attach_pdf = 3L, end_of_survey_pdf_download = 3L, view_results = 3L,
  min_responses_view_results = 3L, check_diversity_view_results = 3L,
  email_participant_field = 3L, stop_action_delete_response = 3L)
RC_TIER_LABEL <- c("1" = "1 flow", "2" = "2 access and answers", "3" = "3 data leaving REDCap or deleted")

RC_SURVEY_BEHAVIOR_ALLOWED <- list(
  survey_enabled = RC_SURVEY_YN, promis_skip_question = RC_SURVEY_YN,
  end_of_survey_pdf_download = RC_SURVEY_YN,
  view_results = c("N", "PLOTS_ONLY", "STATS_ONLY", "PLOTS_AND_STATS"),
  check_diversity_view_results = RC_SURVEY_YN, response_limit_include_partials = RC_SURVEY_YN,
  survey_auth_enabled_single = RC_SURVEY_YN, save_and_return = RC_SURVEY_YN,
  save_and_return_code_bypass = RC_SURVEY_YN, edit_completed_response = RC_SURVEY_YN,
  end_survey_redirect_next_survey = RC_SURVEY_YN,
  end_survey_redirect_redcap_share_before_next_survey = RC_SURVEY_YN,
  repeat_survey_enabled = RC_SURVEY_YN, stop_action_delete_response = RC_SURVEY_YN,
  confirmation_email_attach_pdf = RC_SURVEY_YN)
RC_SURVEY_INTEGER_COLS <- c("min_responses_view_results", "response_limit", "survey_time_limit_days",
                            "survey_time_limit_hours", "survey_time_limit_minutes")

rc_behavior_value_problem <- function(col, value) {
  v <- if (is.na(value)) "" else trimws(value)
  allowed <- RC_SURVEY_BEHAVIOR_ALLOWED[[col]]
  if (!is.null(allowed)) {
    if (v %in% allowed) return("")
    return(paste0(col, " = '", v, "' is not allowed; use one of: ", paste(allowed, collapse = ", "), "."))
  }
  if (col %in% RC_SURVEY_INTEGER_COLS && nzchar(v) && !grepl("^[0-9]+$", v)) {
    return(paste0(col, " = '", v, "' must be a whole number or blank."))
  }
  if (col == "survey_expiration" && nzchar(v) && !grepl("^\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}$", v, perl = TRUE)) {
    return(paste0("survey_expiration = '", v, "' must be blank or YYYY-MM-DD HH:MM:SS."))
  }
  ""
}

# ---------------------------------------------------------------------------
# Applying changes (styling or behavior) to a copy of the baseline
# ---------------------------------------------------------------------------

# A change value: a string, or {"file": "path"} to read the text from a file.
rc_change_value <- function(v, where) {
  if (is.list(v) && !is.null(v$file)) {
    p <- as.character(v$file)
    rc_refuse_data_file(p)
    if (!file.exists(p)) rc_stop(where, ": file not found: ", p)
    return(paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "\n"))
  }
  if (!is.character(v) || length(v) != 1) rc_stop(where, ": values must be strings (write numbers in quotes) or {\"file\": \"...\"}.")
  v
}

RC_CHANGE_KEYS <- c("all_surveys", "surveys", "description", "spec_version", "reasons", "notes")

# changes: list(all_surveys = list(col = value, ...),
#               surveys = list(<form_name> = list(col = value, ...)),
#               reasons = list(...), description = "...")
# kind "design": only design columns; kind "behavior": only behavior columns.
rc_apply_columns <- function(base, changes, kind) {
  allowed <- if (kind == "design") RC_SURVEY_DESIGN_COLUMNS else names(RC_SURVEY_BEHAVIOR_TIERS)
  check <- if (kind == "design") rc_settings_value_problem else rc_behavior_value_problem
  out <- base
  set_cols <- function(rows, vals, where) {
    bad <- setdiff(names(vals), allowed)
    if (length(bad) > 0) {
      rc_stop(where, ": only ", kind, " columns can be changed here; refused: ", paste(bad, collapse = ", "),
              if (kind == "design") ". Behavior settings go through /redcap-survey-behavior." else ". Design settings go through /redcap-style.",
              " See survey_settings_csv.md for the lists.")
    }
    for (cl in names(vals)) {
      if (!cl %in% names(out)) rc_stop(where, ": column '", cl, "' is not in the baseline Survey Settings file.")
      val <- rc_change_value(vals[[cl]], paste0(where, " ", cl))
      prob <- check(cl, val)
      if (nzchar(prob)) rc_stop(where, ": ", prob)
      out[rows, cl] <<- val
    }
  }
  extra <- setdiff(names(changes), RC_CHANGE_KEYS)
  if (length(extra) > 0) rc_stop("Unknown top-level key(s) in the changes file: ", paste(extra, collapse = ", "))
  log <- character(0)
  if (!is.null(changes$all_surveys)) {
    set_cols(seq_len(nrow(out)), changes$all_surveys, "all_surveys")
    log <- c(log, paste0("all surveys: ", paste(names(changes$all_surveys), collapse = ", ")))
  }
  if (!is.null(changes$surveys)) {
    for (fm in names(changes$surveys)) {
      i <- which(out$form_name == fm)
      if (length(i) == 0) {
        rc_stop("surveys: '", fm, "' is not in the baseline Survey Settings file. To make a new instrument a survey, enable it in REDCap first and download a fresh baseline.")
      }
      set_cols(i, changes$surveys[[fm]], paste0("surveys/", fm))
      log <- c(log, paste0(fm, ": ", paste(names(changes$surveys[[fm]]), collapse = ", ")))
    }
  }
  list(settings = out, log = log)
}

rc_apply_settings <- function(base, changes) rc_apply_columns(base, changes, "design")
rc_apply_behavior <- function(base, changes) rc_apply_columns(base, changes, "behavior")

# Planned cells from a changes file: data.frame(form, col, value). Survey-specific
# values override all_surveys values.
rc_planned_cells <- function(changes, forms) {
  rows <- list()
  add_vals <- function(fm, vals, where) {
    for (cl in names(vals)) {
      rows[[length(rows) + 1L]] <<- data.frame(form = fm, col = cl,
                                               value = rc_change_value(vals[[cl]], where),
                                               stringsAsFactors = FALSE)
    }
  }
  if (!is.null(changes$all_surveys)) for (fm in forms) add_vals(fm, changes$all_surveys, "all_surveys")
  if (!is.null(changes$surveys)) {
    for (fm in names(changes$surveys)) add_vals(fm, changes$surveys[[fm]], paste0("surveys/", fm))
  }
  if (length(rows) == 0) {
    return(data.frame(form = character(0), col = character(0), value = character(0), stringsAsFactors = FALSE))
  }
  d <- do.call(rbind, rows)
  d[!duplicated(d[c("form", "col")], fromLast = TRUE), , drop = FALSE]
}

# Behavior cells that differ between baseline and draft.
rc_behavior_changes <- function(new, old, planned = NULL) {
  out <- list()
  if (is.null(old)) return(NULL)
  cols <- intersect(intersect(names(new), names(old)), names(RC_SURVEY_BEHAVIOR_TIERS))
  for (u in intersect(old$form_name, new$form_name)) {
    i <- match(u, old$form_name)
    j <- match(u, new$form_name)
    for (cl in cols) {
      a <- gsub("\r\n", "\n", old[[cl]][i])
      b <- gsub("\r\n", "\n", new[[cl]][j])
      if (identical(a, b)) next
      pl <- "no"
      if (!is.null(planned)) {
        k <- which(planned$form == u & planned$col == cl)
        if (length(k) > 0) pl <- if (identical(planned$value[k[1]], b)) "yes" else "different value"
      }
      out[[length(out) + 1L]] <- data.frame(survey = u, setting = cl,
                                            tier = RC_TIER_LABEL[[as.character(RC_SURVEY_BEHAVIOR_TIERS[[cl]])]],
                                            old = a, new = b, planned = pl, stringsAsFactors = FALSE)
    }
  }
  if (length(out) == 0) return(NULL)
  do.call(rbind, out)
}

rc_behavior_changes_md <- function(ch) {
  if (is.null(ch) || nrow(ch) == 0) return(character(0))
  lines <- c("## Behavior changes", "", "| Survey | Setting | Tier | Old | New | Planned |", "|---|---|---|---|---|---|")
  short <- function(x) {
    x <- gsub("\\s+", " ", x, perl = TRUE)
    x <- ifelse(nzchar(x), x, "(blank)")
    ifelse(nchar(x) > 60, paste0(substring(x, 1, 57), "..."), x)
  }
  for (k in seq_len(nrow(ch))) {
    lines <- c(lines, sprintf("| %s | %s | %s | %s | %s | %s |", rc_md_escape(ch$survey[k]), ch$setting[k],
                              ch$tier[k], rc_md_escape(short(ch$old[k])), rc_md_escape(short(ch$new[k])), ch$planned[k]))
  }
  c(lines, "")
}

# Rules about how behavior settings fit together, plus checks of auto-continue
# logic and confirmation-email piping against the dictionary (when given).
rc_check_behavior_rules <- function(new, old, fnd, project = NULL, dd = NULL, nm = NULL,
                                    events = NULL, mapping = NULL) {
  add <- fnd$add
  econsent <- if (is.null(project)) character(0) else project$econsent_forms
  ident <- if (is.null(dd)) character(0) else dd$field_name[dd$identifier %in% c("y", "Y")]
  extra <- data.frame(where = character(0), label = character(0), logic = character(0), stringsAsFactors = FALSE)
  for (j in seq_len(nrow(new))) {
    u <- new$form_name[j]
    i_old <- if (is.null(old)) NA_integer_ else match(u, old$form_name)
    val <- function(cl) if (cl %in% names(new)) trimws(new[[cl]][j]) else ""
    changed <- function(cl) {
      if (!cl %in% names(new)) return(FALSE)
      is.na(i_old) || !(cl %in% names(old)) || !identical(old[[cl]][i_old], new[[cl]][j])
    }
    if (identical(val("save_and_return"), "N") &&
        (identical(val("save_and_return_code_bypass"), "Y") || identical(val("edit_completed_response"), "Y"))) {
      add("warning", "BEH-SAVE-RETURN", NA, u, "Return without a code, or editing completed responses, is on while Save & Return is off. In REDCap these are options of Save & Return; check the intended setting.")
    }
    if (identical(val("edit_completed_response"), "Y") && u %in% econsent) {
      add("critical", "BEH-ECONSENT-EDIT", NA, u, "Editing completed responses is on for an e-Consent survey (econsent_forms in project_settings.json). A signed consent must not be editable.")
    }
    if (changed("save_and_return_code_bypass") && identical(val("save_and_return_code_bypass"), "Y")) {
      add("warning", "BEH-CODE-BYPASS", NA, u, "Return without a code: anyone with this survey's link can reopen the response. Use only with participant-specific links or Survey Login.")
    }
    if (changed("edit_completed_response") && identical(val("edit_completed_response"), "Y")) {
      add("warning", "BEH-EDIT-COMPLETED", NA, u, "Participants will be able to change completed responses (changes are logged). Check that scores, alerts and data exports allow for this.")
    }
    if ((changed("view_results") || changed("min_responses_view_results")) && nzchar(val("view_results")) && !identical(val("view_results"), "N")) {
      mn <- suppressWarnings(as.integer(val("min_responses_view_results")))
      add("warning", "BEH-VIEW-RESULTS", NA, u, paste0("Participants will see aggregate results (", val("view_results"), ").",
          if (is.na(mn) || mn < 10) " The minimum number of responses is below REDCap's recommended 10." else ""))
    }
    if ((changed("end_of_survey_pdf_download") && identical(val("end_of_survey_pdf_download"), "Y")) ||
        (changed("confirmation_email_attach_pdf") && identical(val("confirmation_email_attach_pdf"), "Y"))) {
      add("warning", "BEH-PDF", NA, u, "A PDF copy of the responses leaves REDCap (download at the end, or attached to the confirmation email). Check this is allowed for this survey's content.")
    }
    if (changed("stop_action_delete_response") && identical(val("stop_action_delete_response"), "Y")) {
      add("warning", "BEH-STOP-DELETE", NA, u, "Responses ended by a Stop Action will not be saved. Check the protocol needs this (e.g. screen failures) and that no needed data is lost.")
    }
    if (changed("survey_enabled") && identical(val("survey_enabled"), "N")) {
      add("warning", "BEH-SURVEY-OFF", NA, u, "This survey will be turned off: participants can no longer open it, and staff must enter it as a form.")
    }
    if (changed("survey_auth_enabled_single") && identical(val("survey_auth_enabled_single"), "Y")) {
      add("suggestion", "BEH-LOGIN", NA, u, "Survey Login enforced: Survey Login must also be enabled and configured for the project (setup step).")
    }
    ex <- val("survey_expiration")
    if (changed("survey_expiration") && nzchar(ex)) {
      t <- suppressWarnings(as.POSIXct(ex, format = "%Y-%m-%d %H:%M:%S"))
      if (!is.na(t) && t < Sys.time()) {
        add("warning", "BEH-EXPIRED", NA, u, paste0("The expiration date ", ex, " is already past: the survey closes as soon as this is uploaded."))
      }
    }
    lg <- val("end_survey_redirect_next_survey_logic")
    if (nzchar(lg)) {
      extra[nrow(extra) + 1L, ] <- list(paste0("Auto-continue logic for ", u), paste0("auto-continue: ", u), lg)
    }
    if (length(ident) > 0) {
      for (cl in c("confirmation_email_subject", "confirmation_email_content")) {
        if (!changed(cl)) next
        hits <- intersect(rc_parse_refs(val(cl), strip_quotes = FALSE)$fields, ident)
        if (length(hits) > 0) {
          add("warning", "BEH-EMAIL-IDENT", NA, u, paste0(cl, " pipes identifier field(s) ", paste(hits, collapse = ", "),
              " into an email. Check the project's Protected Email Mode choice covers this."))
        }
      }
    }
  }
  if (nrow(extra) > 0) {
    if (is.null(dd) || is.null(nm)) {
      fnd$skip("Auto-continue logic (give --dict to check it against the dictionary)")
    } else {
      f <- rc_validate_dictionary(dd, nm, project, events, mapping, extra_logic = extra)$get()
      f <- f[f$field %in% extra$label, , drop = FALSE]
      for (k in seq_len(nrow(f))) add(f$severity[k], f$check[k], NA, sub("^auto-continue: ", "", f$field[k]), f$message[k])
    }
  }
  invisible(NULL)
}

rc_write_settings <- function(df, path) {
  rc_write_csv_utf8(df, path)
}


# ---------------------------------------------------------------------------
# Consistency summary: how settings vary across the surveys in one file
# ---------------------------------------------------------------------------

RC_SURVEY_FONTS <- c("16" = "Open Sans", "0" = "Arial Black", "1" = "Comic Sans",
                     "2" = "Courier New", "3" = "Georgia", "4" = "Lucida Console",
                     "5" = "Lucida Sans Unicode", "6" = "Palatino Linotype",
                     "7" = "Tahoma", "8" = "Times New Roman", "9" = "Trebuchet MS",
                     "10" = "Verdana", "11" = "Gill Sans", "12" = "Meiryo",
                     "13" = "Meiryo UI", "14" = "Hiragino Kaku Gothic Pro",
                     "15" = "MS PGothic")
# Defaults stated in the server's import help (only these two are marked there).
RC_SURVEY_DEFAULTS <- c(survey_width_percent = "", theme = "")
# Expected to differ by survey, so not compared.
RC_SURVEY_SKIP_SUMMARY <- c("form_name", "title", "instructions")
# Long text: compared as versions (A, B, ...) with a short preview.
RC_SURVEY_LONG_TEXT <- c("offline_instructions", "acknowledgement", "custom_css",
                         "response_limit_custom_text", "stop_action_acknowledgement",
                         "confirmation_email_subject", "confirmation_email_content",
                         "end_survey_redirect_next_survey_logic", "end_survey_redirect_url")

rc_settings_label <- function(col, v) {
  if (!nzchar(v)) return(if (col == "font_family") "(blank) = Arial" else "(blank)")
  if (col == "font_family" && v %in% names(RC_SURVEY_FONTS)) return(paste0(v, " (", RC_SURVEY_FONTS[[v]], ")"))
  if (col == "theme" && v %in% names(RC_SURVEY_THEMES)) return(paste0(v, " (", RC_SURVEY_THEMES[[v]], ")"))
  v
}

rc_list_forms <- function(f, max = 6L) {
  if (length(f) <= max) return(paste(f, collapse = ", "))
  paste0(paste(f[seq_len(max)], collapse = ", "), " (+", length(f) - max, " more)")
}

rc_settings_summary <- function(df) {
  out <- c("## Settings across surveys (for review)", "")
  n <- nrow(df)
  if (n < 2) return(c(out, "Only one survey in the file; nothing to compare.", ""))
  forms <- df$form_name
  vary <- character(0)
  texts <- character(0)
  same_nondefault <- character(0)
  n_design <- 0L
  n_behav <- 0L
  for (cl in setdiff(names(df), RC_SURVEY_SKIP_SUMMARY)) {
    v <- df[[cl]]
    v[is.na(v)] <- ""
    v <- gsub("\r\n", "\n", v)
    tab <- sort(table(v), decreasing = TRUE)
    vals <- names(tab)
    if (length(vals) == 1) {
      if (cl %in% names(RC_SURVEY_DEFAULTS) && vals != RC_SURVEY_DEFAULTS[[cl]]) {
        same_nondefault <- c(same_nondefault, sprintf("| %s | %s | %s |", cl,
          rc_md_escape(rc_settings_label(cl, vals)), rc_settings_label(cl, RC_SURVEY_DEFAULTS[[cl]])))
      }
      next
    }
    design <- cl %in% RC_SURVEY_DESIGN_COLUMNS
    if (design) n_design <- n_design + 1L else n_behav <- n_behav + 1L
    typ <- if (design) "design" else "behaviour"
    long <- cl %in% RC_SURVEY_LONG_TEXT || any(nchar(v, allowNA = TRUE) > 60, na.rm = TRUE)
    if (long) {
      lab <- if (length(vals) <= 26) LETTERS[seq_along(vals)] else paste0("V", seq_along(vals))
      others <- vapply(seq_along(vals)[-1], function(k) {
        paste0("version ", lab[k], ": ", rc_list_forms(forms[v == vals[k]]))
      }, character(1))
      vary <- c(vary, sprintf("| %s | %s | version A (%d) | %s |", cl, typ, as.integer(tab[[1]]),
                              rc_md_escape(paste(others, collapse = "; "))))
      preview <- vapply(vals, function(x) {
        x <- gsub("\\s+", " ", x, perl = TRUE)
        if (!nzchar(x)) return("(blank)")
        if (nchar(x) > 50) paste0(substring(x, 1, 47), "...") else x
      }, character(1))
      texts <- c(texts, paste0("- ", cl, ": ", rc_md_escape(paste(
        sprintf("%s (%d) \"%s\"", lab, as.integer(tab), preview), collapse = "; "))))
    } else {
      others <- vapply(vals[-1], function(x) {
        paste0(rc_settings_label(cl, x), ": ", rc_list_forms(forms[v == x]))
      }, character(1))
      vary <- c(vary, sprintf("| %s | %s | %s (%d) | %s |", cl, typ,
                              rc_md_escape(rc_settings_label(cl, vals[1])), as.integer(tab[[1]]),
                              rc_md_escape(paste(others, collapse = "; "))))
    }
  }
  out <- c(out, sprintf("%d surveys. %d setting(s) differ across surveys (%d design, %d behaviour). title and instructions are not compared; they are expected to differ.",
                        n, length(vary), n_design, n_behav), "")
  if (length(vary) > 0) {
    out <- c(out, "Check whether each difference is intended. \"Most common\" is this file's usual value, not necessarily REDCap's default.", "",
             "| Setting | Type | Most common (surveys) | Other values: surveys |", "|---|---|---|---|", vary, "")
  } else {
    out <- c(out, "All compared settings are the same in every survey.", "")
  }
  if (length(texts) > 0) out <- c(out, "Text versions:", "", texts, "")
  if (length(same_nondefault) > 0) {
    out <- c(out, "Same in every survey but different from REDCap's documented default:", "",
             "| Setting | Value | REDCap default |", "|---|---|---|", same_nondefault, "")
  }
  out
}
