# rc_lib.R
# Shared functions for the REDCap dictionary toolkit.
# Requires base R (>= 4.1) and the jsonlite package. Nothing else.
#
# Safety: these functions read REDCap *metadata* files only (data dictionary,
# Survey Settings, events, instrument-event mapping, NDA definitions). They
# refuse any file whose name contains "_DATA_" (REDCap's name for participant
# data exports) and never print cell contents of a file they cannot recognise.

# The toolkit version comes from the VERSION file at the top of the toolkit
# folder, so scripts and CHANGELOG cannot disagree.
RC_TOOLKIT_VERSION <- local({
  d <- get0("RC_SCRIPT_DIR", envir = globalenv(), ifnotfound = ".")
  cand <- c(file.path(d, "..", "..", "..", "VERSION"),
            file.path(Sys.getenv("HOME"), ".claude", "redcap-toolkit", "VERSION"))
  v <- "unknown"
  for (p in cand) {
    if (file.exists(p)) {
      v <- trimws(readLines(p, n = 1L, warn = FALSE))
      break
    }
  }
  v
})

RC_DISPLAY_HEADERS <- c(
  "Variable / Field Name", "Form Name", "Section Header", "Field Type",
  "Field Label", "Choices, Calculations, OR Slider Labels", "Field Note",
  "Text Validation Type OR Show Slider Number", "Text Validation Min",
  "Text Validation Max", "Identifier?",
  "Branching Logic (Show field only if...)", "Required Field?",
  "Custom Alignment", "Question Number (surveys only)", "Matrix Group Name",
  "Matrix Ranking?", "Field Annotation")

RC_API_HEADERS <- c(
  "field_name", "form_name", "section_header", "field_type", "field_label",
  "select_choices_or_calculations", "field_note",
  "text_validation_type_or_show_slider_number", "text_validation_min",
  "text_validation_max", "identifier", "branching_logic", "required_field",
  "custom_alignment", "question_number", "matrix_group_name",
  "matrix_ranking", "field_annotation")

RC_FIELD_TYPES <- c("text", "notes", "dropdown", "radio", "checkbox", "calc",
                    "file", "descriptive", "slider", "yesno", "truefalse",
                    "sql")

RC_CHOICE_TYPES <- c("dropdown", "radio", "checkbox")

# Validation types for text fields that ship with REDCap. Admins can disable
# some and add custom ones; list extras in project_settings.json
# ("extra_validation_types").
RC_TEXT_VALIDATIONS <- c(
  "date_dmy", "date_mdy", "date_ymd",
  "datetime_dmy", "datetime_mdy", "datetime_ymd",
  "datetime_seconds_dmy", "datetime_seconds_mdy", "datetime_seconds_ymd",
  "time", "time_hh_mm_ss", "time_mm_ss",
  "email", "integer", "number", "number_1dp", "number_2dp", "number_3dp",
  "number_4dp", "number_comma_decimal", "number_1dp_comma_decimal",
  "number_2dp_comma_decimal", "number_3dp_comma_decimal",
  "number_4dp_comma_decimal", "phone", "phone_australia", "zipcode",
  "postalcode_australia", "postalcode_canada", "postalcode_french",
  "postalcode_germany", "ssn", "alpha_only", "vmrn", "mrn_10d",
  "mrn_generic")

RC_SEVERITIES <- c("critical", "warning", "suggestion")

# ---------------------------------------------------------------------------
# Basics
# ---------------------------------------------------------------------------

rc_stop <- function(...) stop(paste0(...), call. = FALSE)

# Print text as UTF-8 bytes, whatever R's locale, so reports never show
# special characters as <U+00E9>-style codes. One trailing newline is dropped
# (writeLines adds its own).
rc_print <- function(...) {
  x <- paste0(...)
  x <- sub("\n$", "", x)
  writeLines(enc2utf8(x), con = stdout(), useBytes = TRUE)
}

rc_script_dir <- function() {
  d <- get0("RC_SCRIPT_DIR", envir = globalenv(), ifnotfound = NULL)
  if (is.null(d)) rc_stop("RC_SCRIPT_DIR is not set. Run the scripts with Rscript.")
  d
}

rc_parse_args <- function(args) {
  out <- list()
  i <- 1L
  while (i <= length(args)) {
    a <- args[i]
    if (!startsWith(a, "--")) rc_stop("Unexpected argument: ", a)
    key <- substring(a, 3L)
    if (grepl("=", key, fixed = TRUE)) {
      kv <- strsplit(key, "=", fixed = TRUE)[[1]]
      out[[kv[1]]] <- paste(kv[-1], collapse = "=")
      i <- i + 1L
    } else if (i < length(args) && !startsWith(args[i + 1L], "--")) {
      out[[key]] <- args[i + 1L]
      i <- i + 2L
    } else {
      out[[key]] <- TRUE
      i <- i + 1L
    }
  }
  out
}

rc_arg <- function(args, key, default = NULL) {
  v <- args[[key]]
  if (is.null(v) || isTRUE(v) && !is.character(v)) return(default)
  v
}

rc_blank <- function(x) is.na(x) | !nzchar(trimws(x))

rc_refuse_data_file <- function(path) {
  if (grepl("_DATA_", basename(path), fixed = TRUE)) {
    rc_stop("Refusing to read '", basename(path), "': the name contains _DATA_, ",
            "which is how REDCap names participant data exports. ",
            "The toolkit works with metadata files only.")
  }
  invisible(TRUE)
}

# Run a CLI main() with clean error handling and exit codes:
# 0 = no critical findings, 1 = critical findings, 2 = could not run.
rc_run_cli <- function(main) {
  if (!requireNamespace("jsonlite", quietly = TRUE)) {
    rc_print("ERROR: the R package 'jsonlite' is not installed. Install it with install.packages(\"jsonlite\") (ask before installing on shared machines).")
    quit(save = "no", status = 2L)
  }
  if (.Platform$OS.type == "windows" && getRversion() < "4.2.0") {
    rc_print("NOTE: R before 4.2 on Windows may change special characters when writing files; R 4.2 or later is recommended.")
  }
  if (!rc_utf8_locale()) {
    rc_print("NOTE: no UTF-8 locale is available; files and reports are still written as UTF-8.")
  }
  status <- tryCatch(main(), error = function(e) {
    rc_print("ERROR: ", conditionMessage(e))
    2L
  })
  if (!is.numeric(status)) status <- 0L
  quit(save = "no", status = as.integer(status))
}

# TRUE when a path is inside a drafts/ folder (outputs may only go there).
# Paths with ".." segments are refused; an existing parent folder is resolved
# to its real path first, so "drafts/../x" style tricks cannot pass.
rc_path_in_drafts <- function(path, folders = "drafts") {
  p <- gsub("\\\\", "/", path)
  if (grepl("(^|/)\\.\\.(/|$)", p)) return(FALSE)
  d <- dirname(path)
  full <- if (dir.exists(d)) file.path(normalizePath(d, winslash = "/"), basename(path)) else normalizePath(path, winslash = "/", mustWork = FALSE)
  grepl(paste0("(^|/)(", paste(folders, collapse = "|"), ")/"), gsub("\\\\", "/", full))
}

# Print a report. With --report FILE, also save it as UTF-8 (inside drafts/
# or history/ only, e.g. close-out reports), so agents keep script output without shell redirects. The
# "Saved report" line comes first so the RESULT line stays last.
rc_emit <- function(text, args) {
  rp <- rc_arg(args, "report")
  if (!is.null(rp)) {
    rc_refuse_data_file(rp)
    if (!rc_path_in_drafts(rp, c("drafts", "history"))) rc_stop("--report must be inside a drafts/ or history/ folder.")
    if (!rc_path_in_drafts(rp) && file.exists(rp)) rc_stop("history/ keeps closed changes: --report will not replace ", rp, ". Choose a new file name.")
    if (!dir.exists(dirname(rp))) rc_stop("Folder does not exist: ", dirname(rp))
    con <- file(rp, open = "wb")
    on.exit(close(con))
    writeLines(enc2utf8(sub("\n$", "", text)), con, sep = "\n", useBytes = TRUE)
    rc_print("Saved report: ", rp, "\n")
  }
  rc_print(text)
}

# ---------------------------------------------------------------------------
# Reading files
# ---------------------------------------------------------------------------

rc_strip_bom <- function(x) {
  x <- sub("^\ufeff", "", x)
  sub("^\u00ef\u00bb\u00bf", "", x)
}

# Read a CSV with every column as character, blanks kept as "".
# Returns the data frame with attribute "encoding_note" if the file was not
# valid UTF-8 and was re-read as Latin-1.
rc_read_csv <- function(path) {
  rc_refuse_data_file(path)
  if (!file.exists(path)) {
    rc_stop("File not found: ", path, " (current folder: ", getwd(),
            "). Run the scripts from the project workspace folder, the one that holds project_settings.json.")
  }
  problems <- character(0)
  df <- withCallingHandlers(
    utils::read.csv(path, colClasses = "character", check.names = FALSE,
                    na.strings = character(0), stringsAsFactors = FALSE,
                    encoding = "UTF-8", strip.white = FALSE),
    warning = function(w) {
      problems <<- c(problems, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
  serious <- grep("EOF|quoted|invalid|embedded nul", problems, value = TRUE)
  if (length(serious) > 0) {
    rc_stop("Could not read '", basename(path), "' cleanly (", serious[1],
            "). Re-download the file from REDCap instead of saving it from Excel.")
  }
  names(df) <- rc_strip_bom(names(df))
  note <- ""
  for (j in seq_along(df)) {
    x <- df[[j]]
    bad <- !validUTF8(x)
    if (any(bad)) {
      x[bad] <- iconv(x[bad], from = "latin1", to = "UTF-8")
      df[[j]] <- x
      note <- "Some text was not valid UTF-8 and was read as Latin-1. Re-download the file from REDCap if characters look wrong."
    }
  }
  attr(df, "encoding_note") <- note
  df
}

rc_norm_header <- function(x) tolower(gsub("\\s+", " ", trimws(x)))

# Read a REDCap data dictionary (display or API headers). Returns a data frame
# with API column names plus .row (the spreadsheet row number; header = row 1).
rc_read_dictionary <- function(path) {
  df <- rc_read_csv(path)
  hdr <- rc_norm_header(names(df))
  if (length(hdr) < 18L) {
    rc_stop("'", basename(path), "' has ", length(hdr), " columns; a REDCap ",
            "data dictionary has 18. Is this the right file?")
  }
  first18 <- hdr[1:18]
  if (identical(first18, rc_norm_header(RC_DISPLAY_HEADERS))) {
    fmt <- "display"
  } else if (identical(first18, RC_API_HEADERS)) {
    fmt <- "api"
  } else {
    rc_stop("'", basename(path), "' does not have REDCap data dictionary ",
            "headers in the expected order (first column 'Variable / Field Name' ",
            "or 'field_name'). Download the dictionary again from REDCap.")
  }
  extra <- if (ncol(df) > 18L) ncol(df) - 18L else 0L
  enc_note <- attr(df, "encoding_note")
  df <- df[, 1:18, drop = FALSE]
  names(df) <- RC_API_HEADERS
  df$.row <- seq_len(nrow(df)) + 1L
  # drop rows that are completely empty (e.g. trailing ",,,," rows after saving in Excel)
  empty <- Reduce(`&`, lapply(df[RC_API_HEADERS], rc_blank))
  if (length(empty) == nrow(df) && any(empty)) df <- df[!empty, , drop = FALSE]
  attr(df, "header_format") <- fmt
  attr(df, "extra_columns") <- extra
  attr(df, "encoding_note") <- if (is.null(enc_note)) "" else enc_note
  df
}

# Write a data frame as a UTF-8 CSV (every value quoted, quotes doubled).
# Written byte for byte, so special characters (accents, non-breaking spaces)
# survive even when R runs in a "C" locale, where write.csv would turn them
# into literal text such as <U+00E9>.
rc_write_csv_utf8 <- function(df, path) {
  q <- function(x) {
    x <- as.character(x)
    x[is.na(x)] <- ""
    x <- enc2utf8(x)
    paste0("\"", gsub("\"", "\"\"", x, fixed = TRUE), "\"")
  }
  header <- paste(q(names(df)), collapse = ",")
  body <- if (nrow(df) > 0) do.call(paste, c(unname(lapply(df, q)), sep = ",")) else character(0)
  con <- file(path, open = "wb")
  on.exit(close(con))
  writeLines(c(header, body), con, sep = "\n", useBytes = TRUE)
  invisible(path)
}

rc_write_dictionary <- function(dd, path) {
  out <- dd[, RC_API_HEADERS, drop = FALSE]
  names(out) <- RC_DISPLAY_HEADERS
  rc_write_csv_utf8(out, path)
}

# Text with <U+00E9>-style codes: the sign of a file written in the wrong encoding.
RC_ESCAPE_PATTERN <- "<U\\+[0-9A-Fa-f]{4,6}>"

# Use a UTF-8 character locale when the session has none (e.g. LANG unset,
# Sys.getlocale() == "C"), so text is read, compared and printed correctly.
rc_utf8_locale <- function() {
  if (isTRUE(l10n_info()[["UTF-8"]])) return(invisible(TRUE))
  for (loc in c("en_US.UTF-8", "C.UTF-8", "en_GB.UTF-8", "UTF-8")) {
    ok <- suppressWarnings(Sys.setlocale("LC_CTYPE", loc))
    if (!is.null(ok) && nzchar(ok)) return(invisible(TRUE))
  }
  invisible(FALSE)
}

# project_settings.json (written by /redcap-setup). Missing file -> NULL.
rc_read_project <- function(path) {
  if (is.null(path)) return(NULL)
  if (!file.exists(path)) {
    rc_stop("Project settings file not found: ", path, " (current folder: ", getwd(),
            "). Start Claude Code in the project workspace folder, or leave out --project.")
  }
  p <- jsonlite::fromJSON(path, simplifyVector = TRUE)
  as_chr <- function(x) if (is.null(x)) character(0) else as.character(unlist(x))
  out <- list(
    redcap_version = if (is.null(p$redcap_version)) NULL else as.character(p$redcap_version),
    project_status = if (is.null(p$project_status)) "" else as.character(p$project_status),
    protected_forms = as_chr(p$protected_forms),
    # NULL means "not recorded"; character(0) means "none enabled"
    modules_enabled = if (is.null(p$modules_enabled)) NULL else as_chr(p$modules_enabled),
    missing_data_codes = rc_missing_codes(as_chr(p$missing_data_codes)),
    extra_validation_types = as_chr(p$extra_validation_types),
    max_variable_length = if (is.null(p$max_variable_length)) 26L else as.integer(p$max_variable_length),
    nda_matching = if (is.null(p$nda_matching)) "" else as.character(p$nda_matching),
    longitudinal = if (is.null(p$longitudinal)) "" else as.character(p$longitudinal),
    econsent_forms = as_chr(p$econsent_forms),
    extra_theme_ids = as_chr(p$extra_theme_ids),
    # "off" skips the identifier keyword checks (e.g. projects that hold staff records only)
    identifier_check = if (is.null(p$identifier_check)) "on" else tolower(as.character(p$identifier_check)),
    # forms where only data-destroying changes are blocked (protected_forms blocks every change)
    data_safe_forms = as_chr(p$data_safe_forms),
    toolkit_version = if (is.null(p$toolkit_version)) "" else as.character(p$toolkit_version),
    # alerts to participants: who counts as staff (lab rule: staff in CC, staff email-failure address)
    staff_email_domains = sub("^@", "", tolower(trimws(as_chr(p$staff_email_domains)))),
    staff_email_fields = tolower(trimws(as_chr(p$staff_email_fields))),
    accepted_findings = rc_accepted_table(p$accepted_findings)
  )
  out
}

# accepted_findings in project_settings.json: a list of
# {check, field, reason, decided_by, date}. Returns a data frame.
rc_accepted_table <- function(x) {
  cols <- c("check", "field", "reason", "decided_by", "date", "severity")
  empty <- as.data.frame(stats::setNames(replicate(length(cols), character(0), simplify = FALSE), cols), stringsAsFactors = FALSE)
  if (is.null(x) || length(x) == 0) return(empty)
  if (!is.data.frame(x)) {
    x <- tryCatch(as.data.frame(do.call(rbind, lapply(x, function(e) unlist(e[intersect(names(e), cols)]))),
                                stringsAsFactors = FALSE), error = function(e) NULL)
    if (is.null(x)) return(empty)
  }
  for (cl in cols) {
    x[[cl]] <- if (cl %in% names(x)) ifelse(is.na(x[[cl]]), "", trimws(as.character(x[[cl]]))) else rep("", nrow(x))
  }
  x[, cols, drop = FALSE]
}

# Move findings the team accepted (accepted_findings in project_settings.json,
# matched on check and field) out of the counted findings. They are listed in
# the report under "Accepted findings (not counted)". Entries without a check
# or a reason are not applied. A critical finding is accepted only by an entry
# that says "severity": "critical", so a warning accepted earlier that has
# become critical is counted again. note_unused: list entries that matched
# nothing (only validate.R, which produces most of the checks).
rc_accept <- function(fnd, project, note_unused = FALSE) {
  acc <- if (is.null(project)) NULL else project$accepted_findings
  if (is.null(acc) || nrow(acc) == 0) return(fnd)
  okrow <- nzchar(acc$check) & nzchar(acc$reason)
  f <- fnd$get()
  key_f <- paste(f$check, f$field, sep = "\r")
  key_a <- paste(acc$check, acc$field, sep = "\r")
  j0 <- match(key_f, key_a[okrow])
  acc_sev <- tolower(acc$severity[okrow])[j0]
  hit <- !is.na(j0) & (f$severity != "critical" | (!is.na(acc_sev) & acc_sev == "critical"))
  esc <- !is.na(j0) & !hit
  out <- rc_findings()
  for (x in fnd$notes()) out$note(x)
  for (x in fnd$skipped()) out$skip(x)
  keep <- f[!hit, , drop = FALSE]
  for (i in seq_len(nrow(keep))) out$add(keep$severity[i], keep$check[i], keep$row[i], keep$field[i], keep$message[i])
  if (any(!okrow)) {
    out$add("warning", "SETTINGS-ACCEPTED", NA, "accepted_findings",
            sprintf("%d accepted_findings entr%s in project_settings.json lack a check or a reason and were not applied.",
                    sum(!okrow), if (sum(!okrow) == 1) "y" else "ies"))
  }
  if (any(esc)) {
    out$note(paste0("Accepted as a warning but now critical, so counted again (accept it as critical only if that is the decision): ",
                    paste(f$check[esc], f$field[esc], collapse = "; "), "."))
  }
  a <- f[hit, , drop = FALSE]
  accok <- acc[okrow, , drop = FALSE]
  j <- j0[hit]
  a$reason <- accok$reason[j]
  a$decided_by <- accok$decided_by[j]
  a$date <- accok$date[j]
  out$accepted <- a
  unused <- acc[okrow & !key_a %in% key_f, , drop = FALSE]
  if (note_unused && nrow(unused) > 0) {
    out$note(paste0("Accepted findings that no longer occur (remove them from project_settings.json if the matter is closed): ",
                    paste(unused$check, unused$field, collapse = "; "), "."))
  }
  if (!is.null(fnd$unchanged)) out$unchanged <- fnd$unchanged
  out
}

# Warn when this computer's toolkit is older than the one the workspace was
# last used with (project_settings.json toolkit_version).
rc_check_toolkit_version <- function(fnd, project) {
  wv <- if (is.null(project)) "" else project$toolkit_version
  iv <- RC_TOOLKIT_VERSION
  ok <- function(v) length(v) == 1 && grepl("^[0-9]+(\\.[0-9]+)*$", v)
  if (!ok(wv) || !ok(iv)) return(invisible(NULL))
  cmp <- utils::compareVersion(iv, wv)
  if (cmp < 0) {
    fnd$add("warning", "TOOLKIT-OLD", NA, "toolkit_version",
            paste0("This computer has toolkit v", iv, ", but the workspace was last used with v", wv,
                   ". Update the toolkit here (git pull in the toolkit folder, then bash install.sh) before changing anything; older versions miss checks and workflows."))
  } else if (cmp > 0) {
    fnd$note(paste0("Toolkit v", iv, " is newer than the workspace's toolkit_version (v", wv, "); /redcap-closeout updates it."))
  }
  invisible(NULL)
}

# Missing data codes: an array of codes (["UNK", "NASK"]). Also accepts
# REDCap's own "UNK, Unknown | NASK, Not asked" text.
rc_missing_codes <- function(x) {
  if (length(x) == 0) return(character(0))
  if (any(grepl("[,|]", x))) return(rc_parse_choices(paste(x, collapse = " | "))$code)
  trimws(x)
}

rc_find_names_file <- function(version = NULL) {
  ref <- file.path(rc_script_dir(), "..", "references")
  files <- list.files(ref, pattern = "^redcap_names_v[0-9.]+\\.json$", full.names = TRUE)
  if (length(files) == 0) rc_stop("No redcap_names_v*.json file found in ", ref)
  vers <- sub("^redcap_names_v([0-9.]+)\\.json$", "\\1", basename(files))
  note <- ""
  if (!is.null(version) && version %in% vers) {
    pick <- files[vers == version][1]
  } else {
    ord <- order(numeric_version(vers), decreasing = TRUE)
    pick <- files[ord[1]]
    if (!is.null(version)) {
      note <- paste0("No name list for REDCap ", version, "; used v",
                     vers[ord[1]], ". Update the references (see updating_references.md).")
    }
  }
  attr(pick, "note") <- note
  pick
}

rc_load_names <- function(path) {
  n <- jsonlite::fromJSON(path, simplifyVector = TRUE)
  mods <- n$action_tags_external_modules
  if (is.null(mods) || length(mods) == 0) {
    mods <- data.frame(tag = character(0), module = character(0), stringsAsFactors = FALSE)
  }
  list(
    version = as.character(n$redcap_version),
    builtin_tags = toupper(as.character(n$action_tags_builtin)),
    module_tags = data.frame(tag = toupper(as.character(mods$tag)),
                             module = as.character(mods$module),
                             stringsAsFactors = FALSE),
    smart_variables = tolower(as.character(n$smart_variables)),
    functions = tolower(as.character(n$special_functions))
  )
}

# ---------------------------------------------------------------------------
# Findings
# ---------------------------------------------------------------------------

rc_findings <- function() {
  env <- new.env()
  env$rows <- list()
  env$skipped <- character(0)
  env$notes <- character(0)
  add <- function(severity, check, row = NA_integer_, field = "", message) {
    if (!severity %in% RC_SEVERITIES) rc_stop("Bad severity: ", severity)
    env$rows[[length(env$rows) + 1L]] <- data.frame(
      severity = severity, check = check, row = as.integer(row)[1],
      field = as.character(field)[1], message = message,
      stringsAsFactors = FALSE)
    invisible(NULL)
  }
  skip <- function(what) env$skipped <- unique(c(env$skipped, what))
  note <- function(what) env$notes <- unique(c(env$notes, what))
  get <- function() {
    if (length(env$rows) == 0) {
      return(data.frame(severity = character(0), check = character(0),
                        row = integer(0), field = character(0),
                        message = character(0), stringsAsFactors = FALSE))
    }
    f <- do.call(rbind, env$rows)
    f[order(match(f$severity, RC_SEVERITIES), f$row, f$check), , drop = FALSE]
  }
  list(add = add, skip = skip, note = note, get = get,
       skipped = function() env$skipped, notes = function() env$notes)
}

rc_counts <- function(f) {
  vapply(RC_SEVERITIES, function(s) sum(f$severity == s), integer(1))
}

rc_md_escape <- function(x) {
  x <- gsub("\r?\n", " ", x)
  gsub("|", "\\|", x, fixed = TRUE)
}

rc_report_md <- function(title, info, fnd) {
  f <- fnd$get()
  k <- rc_counts(f)
  lines <- c(paste0("# ", title), "", info, "",
             sprintf("Summary: %d critical, %d warning, %d suggestion",
                     k[["critical"]], k[["warning"]], k[["suggestion"]]), "")
  for (s in RC_SEVERITIES) {
    sub <- f[f$severity == s, , drop = FALSE]
    if (nrow(sub) == 0) next
    lines <- c(lines, paste0("## ", tools_title(s)), "",
               "| Row | Field | Check | Finding |", "|---|---|---|---|")
    for (i in seq_len(nrow(sub))) {
      r <- if (is.na(sub$row[i])) "" else as.character(sub$row[i])
      lines <- c(lines, sprintf("| %s | %s | %s | %s |", r,
                                rc_md_escape(sub$field[i]), sub$check[i],
                                rc_md_escape(sub$message[i])))
    }
    lines <- c(lines, "")
  }
  if (length(fnd$notes()) > 0) {
    lines <- c(lines, "## Notes", "", paste0("- ", fnd$notes()), "")
  }
  if (length(fnd$skipped()) > 0) {
    lines <- c(lines, "## Not checked by script", "", paste0("- ", fnd$skipped()), "")
  }
  if (!is.null(fnd$accepted) && nrow(fnd$accepted) > 0) {
    a <- fnd$accepted
    lines <- c(lines, "## Accepted findings (not counted)", "",
               "| Severity | Field | Check | Reason | Decided by | Date |", "|---|---|---|---|---|---|")
    for (i in seq_len(nrow(a))) {
      lines <- c(lines, sprintf("| %s | %s | %s | %s | %s | %s |", a$severity[i], rc_md_escape(a$field[i]), a$check[i],
                                rc_md_escape(a$reason[i]), rc_md_escape(a$decided_by[i]), rc_md_escape(a$date[i])))
    }
    lines <- c(lines, "")
  }
  if (!is.null(fnd$unchanged)) {
    u <- fnd$unchanged
    lines <- c(lines, sprintf("UNCHANGED FROM BASELINE (not listed): critical=%d warning=%d suggestion=%d",
                              u[["critical"]], u[["warning"]], u[["suggestion"]]))
  }
  lines <- c(lines, sprintf("RESULT: critical=%d warning=%d suggestion=%d",
                            k[["critical"]], k[["warning"]], k[["suggestion"]]))
  paste(lines, collapse = "\n")
}

tools_title <- function(s) paste0(toupper(substring(s, 1, 1)), substring(s, 2))

rc_findings_json <- function(fnd) {
  f <- fnd$get()
  out <- list(findings = f, skipped = I(fnd$skipped()), notes = I(fnd$notes()),
              counts = as.list(rc_counts(f)))
  if (!is.null(fnd$unchanged)) out$unchanged_from_baseline <- as.list(fnd$unchanged)
  if (!is.null(fnd$accepted) && nrow(fnd$accepted) > 0) out$accepted <- fnd$accepted
  jsonlite::toJSON(out,
                   auto_unbox = TRUE, pretty = TRUE, dataframe = "rows")
}

# ---------------------------------------------------------------------------
# Parsing helpers
# ---------------------------------------------------------------------------

rc_parse_choices <- function(s) {
  empty <- data.frame(code = character(0), label = character(0),
                      has_comma = logical(0), stringsAsFactors = FALSE)
  if (rc_blank(s)) return(empty)
  parts <- trimws(strsplit(s, "|", fixed = TRUE)[[1]])
  parts <- parts[nzchar(parts)]
  if (length(parts) == 0) return(empty)
  has_comma <- grepl(",", parts, fixed = TRUE)
  code <- ifelse(has_comma, trimws(sub(",.*$", "", parts)), parts)
  label <- ifelse(has_comma, trimws(sub("^[^,]*,", "", parts)), "")
  data.frame(code = code, label = label, has_comma = has_comma,
             stringsAsFactors = FALSE)
}

# Walk a logic string once, tracking quotes. Returns the string with the
# contents of quoted text removed (quotes kept) and the first structural
# problem found ("" if none).
rc_scan <- function(s) {
  if (rc_blank(s)) return(list(stripped = "", problem = ""))
  ch <- strsplit(s, "", fixed = TRUE)[[1]]
  out <- character(length(ch))
  k <- 0L
  q <- ""
  paren <- 0L
  brack <- 0L
  problem <- ""
  i <- 1L
  n <- length(ch)
  while (i <= n) {
    x <- ch[i]
    if (nzchar(q)) {
      if (x == "\\") { i <- i + 2L; next }
      if (x == q) { q <- ""; k <- k + 1L; out[k] <- x }
    } else {
      k <- k + 1L
      out[k] <- x
      if (x == "'" || x == "\"") {
        q <- x
      } else if (x == "(") {
        paren <- paren + 1L
      } else if (x == ")") {
        paren <- paren - 1L
        if (paren < 0L && !nzchar(problem)) problem <- "a closing ) has no opening ("
      } else if (x == "[") {
        brack <- brack + 1L
      } else if (x == "]") {
        brack <- brack - 1L
        if (brack < 0L && !nzchar(problem)) problem <- "a closing ] has no opening ["
      }
    }
    i <- i + 1L
  }
  if (!nzchar(problem)) {
    if (nzchar(q)) problem <- "a quote is not closed"
    else if (paren != 0L) problem <- "parentheses are not balanced"
    else if (brack != 0L) problem <- "square brackets are not balanced"
  }
  list(stripped = paste(out[seq_len(k)], collapse = ""), problem = problem)
}

# References in logic / calculations / piping.
# Returns list(fields, events, smart, cb (data.frame field, code),
#              event_field (data.frame event, field)).
# strip_quotes = FALSE for labels and messages, where quotes are HTML or
# apostrophes rather than text values in logic.
rc_parse_refs <- function(s, strip_quotes = TRUE) {
  empty_df2 <- function(a, b) {
    d <- data.frame(character(0), character(0), stringsAsFactors = FALSE)
    names(d) <- c(a, b)
    d
  }
  # fields: every field referenced; fields_here: fields referenced in the
  # current event and instance (not qualified by another event or instance),
  # used for self-reference and cycle checks.
  # instance_field: fields followed by an instance ([f][2], [f][last-instance]);
  # form_instance: smart variables with a form ([form-url:f][new-instance]).
  res <- list(fields = character(0), fields_here = character(0),
              events = character(0), smart = character(0),
              cb = empty_df2("field", "code"),
              event_field = empty_df2("event", "field"),
              instance_field = empty_df2("field", "qualifier"),
              form_instance = data.frame(smart = character(0), form = character(0), qualifier = character(0),
                                         stringsAsFactors = FALSE))
  if (rc_blank(s)) return(res)
  s2 <- if (strip_quotes) rc_scan(s)$stripped else s
  m <- gregexpr("\\[[^\\[\\]]*\\]", s2, perl = TRUE)[[1]]
  if (m[1] == -1) return(res)
  st <- as.integer(m)
  en <- st + attr(m, "match.length") - 1L
  tok <- trimws(substring(s2, st + 1L, en - 1L))
  n <- length(tok)
  kind <- character(n)
  base <- character(n)
  code <- character(n)
  sarg <- character(n)
  for (i in seq_len(n)) {
    t <- tok[i]
    if (grepl("^[0-9]+$", t)) { kind[i] <- "instance"; next }
    b <- sub(":.*$", "", t)
    if (grepl("-", b, fixed = TRUE)) {
      kind[i] <- "smart"
      base[i] <- tolower(b)
      if (grepl(":", t, fixed = TRUE)) sarg[i] <- trimws(sub("^[^:]*:([^:]*).*$", "\\1", t))
      next
    }
    mm <- regmatches(b, regexec("^([A-Za-z][A-Za-z0-9_]*)(\\(([^)]*)\\))?$", b))[[1]]
    if (length(mm) == 0) { kind[i] <- "other"; next }
    kind[i] <- "name"
    base[i] <- mm[2]
    code[i] <- if (length(mm) >= 4 && !is.na(mm[4])) mm[4] else ""
  }
  is_event <- logical(n)
  for (i in seq_len(n)) {
    if (i < n && kind[i] == "name" && code[i] == "" &&
        st[i + 1L] == en[i] + 1L && kind[i + 1L] == "name") {
      is_event[i] <- TRUE
    }
  }
  fld <- kind == "name" & !is_event
  res$fields <- unique(base[fld])
  qual <- logical(n)
  for (i in which(fld)) {
    if (i > 1L && st[i] == en[i - 1L] + 1L &&
        (is_event[i - 1L] || (kind[i - 1L] == "smart" && base[i - 1L] != "event-name" &&
                              endsWith(base[i - 1L], "event-name")))) {
      qual[i] <- TRUE
    }
    if (i < n && st[i + 1L] == en[i] + 1L &&
        (kind[i + 1L] == "instance" || (kind[i + 1L] == "smart" &&
                                        base[i + 1L] != "current-instance" &&
                                        endsWith(base[i + 1L], "-instance")))) {
      qual[i] <- TRUE
    }
  }
  res$fields_here <- unique(base[fld & !qual])
  is_inst <- function(j) {
    j <= n && (kind[j] == "instance" ||
                 (kind[j] == "smart" && endsWith(base[j], "-instance") && base[j] != "current-instance"))
  }
  inst_q <- function(j) if (kind[j] == "instance") tok[j] else base[j]
  ifl <- list()
  for (i in which(fld)) {
    if (i < n && st[i + 1L] == en[i] + 1L && is_inst(i + 1L)) ifl[[length(ifl) + 1L]] <- c(base[i], inst_q(i + 1L))
  }
  if (length(ifl) > 0) {
    m <- do.call(rbind, ifl)
    res$instance_field <- unique(data.frame(field = m[, 1], qualifier = m[, 2], stringsAsFactors = FALSE))
  }
  sfl <- list()
  for (i in which(kind == "smart" & nzchar(sarg))) {
    if (i < n && st[i + 1L] == en[i] + 1L && is_inst(i + 1L)) sfl[[length(sfl) + 1L]] <- c(base[i], sarg[i], inst_q(i + 1L))
  }
  if (length(sfl) > 0) {
    m <- do.call(rbind, sfl)
    res$form_instance <- unique(data.frame(smart = m[, 1], form = m[, 2], qualifier = m[, 3], stringsAsFactors = FALSE))
  }
  res$events <- unique(base[is_event])
  res$smart <- unique(base[kind == "smart"])
  cbi <- fld & nzchar(code)
  if (any(cbi)) {
    res$cb <- unique(data.frame(field = base[cbi], code = code[cbi], stringsAsFactors = FALSE))
  }
  ev_idx <- which(is_event)
  if (length(ev_idx) > 0) {
    res$event_field <- unique(data.frame(event = base[ev_idx], field = base[ev_idx + 1L],
                                         stringsAsFactors = FALSE))
  }
  res
}

rc_functions_used <- function(s) {
  if (rc_blank(s)) return(character(0))
  s2 <- rc_scan(s)$stripped
  s2 <- gsub("\\[[^\\[\\]]*\\]", " ", s2, perl = TRUE)
  s2 <- gsub("@[A-Za-z][A-Za-z0-9_-]*", " ", s2, perl = TRUE)
  m <- regmatches(s2, gregexpr("[A-Za-z_][A-Za-z0-9_]*\\s*\\(", s2, perl = TRUE))[[1]]
  if (length(m) == 0) return(character(0))
  f <- tolower(sub("\\s*\\($", "", m, perl = TRUE))
  setdiff(unique(f), c("and", "or"))
}

# Text inside the parentheses of each use of an action tag, e.g. @CALCTEXT(...)
rc_tag_args <- function(annotation, tag) {
  out <- character(0)
  if (rc_blank(annotation)) return(out)
  m <- gregexpr(paste0(tag, "\\s*\\("), annotation, perl = TRUE)[[1]]
  if (m[1] == -1) return(out)
  ch <- strsplit(annotation, "", fixed = TRUE)[[1]]
  n <- length(ch)
  ml <- attr(m, "match.length")
  for (k in seq_along(m)) {
    start <- m[k] + ml[k]
    depth <- 1L
    q <- ""
    i <- start
    while (i <= n) {
      x <- ch[i]
      if (nzchar(q)) {
        if (x == "\\") { i <- i + 2L; next }
        if (x == q) q <- ""
      } else if (x == "'" || x == "\"") {
        q <- x
      } else if (x == "(") {
        depth <- depth + 1L
      } else if (x == ")") {
        depth <- depth - 1L
        if (depth == 0L) {
          out <- c(out, if (i > start) paste(ch[start:(i - 1L)], collapse = "") else "")
          break
        }
      }
      i <- i + 1L
    }
  }
  out
}

# Action tags in an annotation. Returns list(upper = tags as written in
# uppercase form, lower = tokens written with lowercase letters).
rc_action_tags <- function(annotation) {
  res <- list(upper = character(0), lower = character(0))
  if (rc_blank(annotation)) return(res)
  m <- regmatches(annotation,
                  gregexpr("(?<![A-Za-z0-9._%+-])@[A-Za-z][A-Za-z0-9_-]*",
                           annotation, perl = TRUE))[[1]]
  if (length(m) == 0) return(res)
  m <- sub("-+$", "", m)
  is_upper <- m == toupper(m)
  res$upper <- unique(m[is_upper])
  res$lower <- unique(m[!is_upper])
  res
}

rc_find_cycles <- function(adj) {
  nodes <- names(adj)
  state <- stats::setNames(integer(length(nodes)), nodes)
  cycles <- character(0)
  visit <- function(v, path) {
    state[v] <<- 1L
    p <- c(path, v)
    for (w in adj[[v]]) {
      if (identical(w, v) || !(w %in% nodes)) next
      if (state[[w]] == 1L) {
        idx <- match(w, p)
        cycles <<- c(cycles, paste(c(p[idx:length(p)], w), collapse = " -> "))
      } else if (state[[w]] == 0L) {
        visit(w, p)
      }
    }
    state[v] <<- 2L
  }
  for (v in nodes) if (state[[v]] == 0L) visit(v, character(0))
  unique(cycles)
}

# Longest chain of calculated fields (counted in fields) starting at each node.
rc_chain_depth <- function(adj) {
  nodes <- names(adj)
  memo <- stats::setNames(rep(NA_integer_, length(nodes)), nodes)
  depth <- function(v, seen) {
    if (!is.na(memo[[v]])) return(memo[[v]])
    kids <- intersect(setdiff(adj[[v]], v), nodes)
    kids <- setdiff(kids, seen)
    d <- 1L
    for (w in kids) d <- max(d, 1L + depth(w, c(seen, v)))
    memo[v] <<- d
    d
  }
  vapply(nodes, function(v) depth(v, character(0)), integer(1))
}

rc_strip_html <- function(x) gsub("<[^>]*>", " ", x)

rc_or <- function(a, b) if (is.null(a)) b else a

# Load the other rc_*.R modules that sit next to this file.
rc_load_all <- function() {
  for (f in c("rc_validate.R", "rc_build.R", "rc_diff.R", "rc_settings.R", "rc_nda.R", "rc_xml.R", "rc_status.R", "rc_refs.R", "rc_alerts.R")) {
    source(file.path(rc_script_dir(), f), local = globalenv())
  }
  invisible(TRUE)
}
