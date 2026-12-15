# rc_validate.R
# Rule checks for a REDCap data dictionary. Sourced via rc_load_all().
# Check IDs are stable: tests and the review checklist refer to them.

# Possible identifiers (HIPAA Safe Harbor categories, 45 CFR 164.514(b)(2)).
# Matched against "field name + label" with underscores turned into spaces.
RC_IDENT_PATTERNS <- list(
  "name" = "\\b(first|last|middle|full|legal|maiden|nick) ?name\\b|\\b(fname|lname)\\b|\\bname of (the )?(participant|subject|patient|child|parent|guardian|contact)\\b|\\b(participant|subject|patient|parent|guardian|contact|emergency) name\\b",
  "address or geography" = "\\baddress\\b|\\bstreet\\b|\\bcity\\b|\\btown\\b|\\bcounty\\b|\\bzip\\b|zip ?code|\\bpostal\\b|\\bgps\\b|\\blatitude\\b|\\blongitude\\b|\\bgeocode",
  "telephone or fax" = "phone|\\bcell\\b|mobile number|\\bfax\\b|\\btel\\b",
  "email address" = "e-?mail",
  "social security number" = "\\bssn\\b|social security",
  "medical record number" = "\\bmrn\\b|medical record",
  "health plan number" = "insurance (id|number)|medicaid|medicare|health plan|beneficiary|member (id|number)",
  "account, certificate or license number" = "account (number|no)\\b|licen[cs]e (number|no)\\b|driver'?s licen[cs]e|certificate number",
  "vehicle or device identifier" = "license plate|\\bvin\\b|serial number|device id",
  "web address or IP address" = "\\burl\\b|web ?site|\\bip ?address",
  "biometric or photo" = "photo|fingerprint|voice ?print|biometric|face image|full[- ]face",
  "date of birth" = "\\bdob\\b|date of birth|birth ?date|birthday",
  "signature" = "signature"
)

RC_IDENT_VALIDATIONS <- c(email = "email address", phone = "telephone or fax",
                          zipcode = "address or geography",
                          ssn = "social security number",
                          mrn_10d = "medical record number",
                          mrn_generic = "medical record number",
                          signature = "signature")

rc_compared_values <- function(s, f) {
  pat <- paste0("\\[", f, "(?::value)?\\]\\s*(?:=|<>|!=)\\s*['\"]?([^'\"\\s\\)\\]\\[,]+)")
  mm <- regmatches(s, gregexpr(pat, s, perl = TRUE))[[1]]
  if (length(mm) == 0) return(character(0))
  unique(sub(pat, "\\1", mm, perl = TRUE))
}

# Position of the ")" that closes the "(" at position pos (quotes respected), NA if none.
rc_match_paren <- function(s, pos) {
  ch <- strsplit(s, "", fixed = TRUE)[[1]]
  depth <- 0L
  q <- ""
  esc <- FALSE
  for (i in seq.int(pos, length(ch))) {
    x <- ch[i]
    if (nzchar(q)) {
      if (esc) esc <- FALSE else if (x == "\\") esc <- TRUE else if (x == q) q <- ""
      next
    }
    if (x == "'" || x == "\"") { q <- x; next }
    if (x == "(") depth <- depth + 1L
    if (x == ")") {
      depth <- depth - 1L
      if (depth == 0L) return(i)
    }
  }
  NA_integer_
}

rc_strip_parens <- function(s) {
  s <- trimws(s)
  while (nchar(s) >= 2 && startsWith(s, "(") && identical(rc_match_paren(s, 1L), nchar(s))) {
    s <- trimws(substr(s, 2L, nchar(s) - 1L))
  }
  s
}

# Split at top-level commas (outside quotes and parentheses).
rc_split_top <- function(s) {
  ch <- strsplit(s, "", fixed = TRUE)[[1]]
  depth <- 0L
  q <- ""
  start <- 1L
  out <- character(0)
  esc <- FALSE
  for (i in seq_along(ch)) {
    x <- ch[i]
    if (nzchar(q)) {
      if (esc) esc <- FALSE else if (x == "\\") esc <- TRUE else if (x == q) q <- ""
      next
    }
    if (x == "'" || x == "\"") { q <- x; next }
    if (x == "(") depth <- depth + 1L
    else if (x == ")") depth <- depth - 1L
    else if (x == "," && depth == 0L) {
      out <- c(out, substr(s, start, i - 1L))
      start <- i + 1L
    }
  }
  c(out, substr(s, start, nchar(s)))
}

# A formula that is one if(condition, if_true, if_false): its three parts; else NULL.
rc_outer_if <- function(expr) {
  s <- rc_strip_parens(expr)
  m <- regexpr("^if\\s*\\(", s, ignore.case = TRUE, perl = TRUE)
  if (m != 1L) return(NULL)
  open <- attr(m, "match.length")
  close <- rc_match_paren(s, open)
  if (is.na(close) || close != nchar(s)) return(NULL)
  parts <- rc_split_top(substr(s, open + 1L, close - 1L))
  if (length(parts) != 3L) return(NULL)
  list(cond = trimws(parts[1]), yes = trimws(parts[2]), no = trimws(parts[3]))
}

# Logic compared as text: no outer parentheses, quotes and case unified,
# != written as <>, no spaces.
rc_logic_norm <- function(s) {
  s <- rc_strip_parens(s)
  s <- tolower(gsub("\"", "'", s, fixed = TRUE))
  s <- gsub("!=", "<>", s, fixed = TRUE)
  s <- gsub("\\s+", "", s, perl = TRUE)
  gsub("'(-?[0-9]+(?:\\.[0-9]+)?)'", "\\1", s, perl = TRUE)  # [x]='1' and [x]=1 compare equal
}

rc_blank_literal <- function(s) trimws(s) %in% c("''", "\"\"")

rc_minmax_ok <- function(val, vtype) {
  if (!nzchar(val)) return(TRUE)
  if (grepl("^\\[.*\\]$", val)) return(TRUE)
  if (tolower(val) %in% c("today", "now")) return(TRUE)
  ymd <- "\\d{4}-\\d{2}-\\d{2}"
  dmy <- "\\d{2}-\\d{2}-\\d{4}"
  if (startsWith(vtype, "date_")) {
    return(grepl(paste0("^(", ymd, "|", dmy, ")$"), val, perl = TRUE))
  }
  if (startsWith(vtype, "datetime_seconds_")) {
    return(grepl(paste0("^(", ymd, "|", dmy, ") \\d{2}:\\d{2}:\\d{2}$"), val, perl = TRUE))
  }
  if (startsWith(vtype, "datetime_")) {
    return(grepl(paste0("^(", ymd, "|", dmy, ") \\d{2}:\\d{2}$"), val, perl = TRUE))
  }
  if (vtype == "time") return(grepl("^\\d{2}:\\d{2}$", val, perl = TRUE))
  if (vtype == "integer") return(grepl("^-?\\d+$", val, perl = TRUE))
  if (startsWith(vtype, "number")) return(grepl("^-?\\d+([.,]\\d+)?$", val, perl = TRUE))
  TRUE
}

rc_minmax_order_bad <- function(mn, mx, vtype) {
  if (!nzchar(mn) || !nzchar(mx)) return(FALSE)
  if (vtype == "integer" || startsWith(vtype, "number")) {
    a <- suppressWarnings(as.numeric(sub(",", ".", mn, fixed = TRUE)))
    b <- suppressWarnings(as.numeric(sub(",", ".", mx, fixed = TRUE)))
    return(!is.na(a) && !is.na(b) && a > b)
  }
  ymd <- "^\\d{4}-\\d{2}-\\d{2}"
  if (grepl(ymd, mn, perl = TRUE) && grepl(ymd, mx, perl = TRUE)) return(mn > mx)
  FALSE
}

rc_read_events <- function(path) {
  df <- rc_read_csv(path)
  h <- rc_norm_header(names(df))
  names(df) <- h
  if (!"unique_event_name" %in% h) {
    rc_stop("The events file needs a 'unique_event_name' column. Columns found: ",
            paste(h, collapse = ", "))
  }
  df$unique_event_name <- trimws(df$unique_event_name)
  df
}

rc_read_mapping <- function(path) {
  df <- rc_read_csv(path)
  h <- rc_norm_header(names(df))
  names(df) <- h
  fcol <- intersect(c("form", "form_name", "instrument"), h)
  if (length(fcol) == 0 || !"unique_event_name" %in% h) {
    rc_stop("The instrument-event mapping file needs 'unique_event_name' and ",
            "'form' columns. Columns found: ", paste(h, collapse = ", "))
  }
  df$form <- trimws(df[[fcol[1]]])
  df$unique_event_name <- trimws(df$unique_event_name)
  df
}

rc_read_fdl <- function(path) {
  df <- rc_read_csv(path)
  names(df) <- rc_norm_header(names(df))
  miss <- setdiff(c("form_name", "control_condition"), names(df))
  if (length(miss) > 0) {
    rc_stop("The form display logic file needs form_name and control_condition columns. Columns found: ",
            paste(names(df), collapse = ", "))
  }
  df$.row <- seq_len(nrow(df)) + 1L
  df
}

# Repeating instruments and events: REDCap's API layout (event_name,
# form_name, custom_form_label), as written by read_project_xml.R. A blank
# form_name means the whole event repeats; a blank event_name (classic
# projects) means the form repeats wherever it is used.
rc_read_repeating <- function(path) {
  df <- rc_read_csv(path)
  h <- rc_norm_header(names(df))
  names(df) <- h
  ecol <- intersect(c("event_name", "unique_event_name"), h)
  fcol <- intersect(c("form_name", "form", "instrument"), h)
  if (length(fcol) == 0) {
    rc_stop("The repeating setup file needs a form_name column (and event_name for longitudinal projects). Columns found: ",
            paste(h, collapse = ", "))
  }
  data.frame(event_name = if (length(ecol) > 0) trimws(df[[ecol[1]]]) else rep("", nrow(df)),
             form_name = trimws(df[[fcol[1]]]),
             custom_form_label = if ("custom_form_label" %in% h) df$custom_form_label else rep("", nrow(df)),
             stringsAsFactors = FALSE)
}

# Keep only the findings that are not in the baseline's findings. A finding
# matches when severity, check, field and message agree (row numbers in the
# message ignored). Returns a findings object with $unchanged counts.
rc_findings_key <- function(f) {
  paste(f$severity, f$check, f$field, gsub("\\brows? [0-9][0-9, ]*", "rows ", f$message, perl = TRUE), sep = "\r")
}

rc_new_findings <- function(fnd, fnd_old, old_name = "the baseline") {
  f <- fnd$get()
  o <- fnd_old$get()
  cnt <- table(rc_findings_key(o))
  cnt <- stats::setNames(as.integer(cnt), names(cnt))
  kn <- rc_findings_key(f)
  same <- logical(nrow(f))
  for (i in seq_len(nrow(f))) {
    k <- kn[i]
    if (!is.na(cnt[k]) && cnt[k] > 0L) {
      same[i] <- TRUE
      cnt[k] <- cnt[k] - 1L
    }
  }
  out <- rc_findings()
  for (x in fnd$notes()) out$note(x)
  for (x in fnd$skipped()) out$skip(x)
  keep <- f[!same, , drop = FALSE]
  for (i in seq_len(nrow(keep))) out$add(keep$severity[i], keep$check[i], keep$row[i], keep$field[i], keep$message[i])
  gone <- sum(cnt)
  out$note(sprintf("Compared with %s: %d finding(s) are the same as in the baseline and are not listed; %d baseline finding(s) no longer appear. Run without --old to see everything.",
                   old_name, sum(same), gone))
  out$unchanged <- rc_counts(f[same, , drop = FALSE])
  if (!is.null(fnd$accepted)) out$accepted <- fnd$accepted
  out
}

rc_validate_dictionary <- function(dd, nm, project = NULL, events = NULL,
                                   mapping = NULL, fdl = NULL, fdl_old = NULL,
                                   extra_logic = NULL, repeating = NULL, xml = NULL) {
  fnd <- rc_findings()
  add <- fnd$add
  n <- nrow(dd)
  if (n == 0) {
    add("critical", "DD-EMPTY", NA, "", "The dictionary has no fields.")
    return(fnd)
  }
  enc <- attr(dd, "encoding_note")
  if (!is.null(enc) && nzchar(enc)) fnd$note(enc)
  extra <- attr(dd, "extra_columns")
  if (!is.null(extra) && extra > 0) {
    fnd$note(sprintf("The file has %d extra column(s) after the 18 REDCap columns; they were ignored.", extra))
  }
  if (is.null(project)) {
    fnd$skip("Protected forms, enabled modules and missing data codes (no project_settings.json given)")
  }

  fn <- trimws(dd$field_name)
  ft <- trimws(dd$field_type)
  forms <- trimws(dd$form_name)
  rows <- dd$.row
  vt <- trimws(dd$text_validation_type_or_show_slider_number)
  mdc <- unique(c(if (is.null(project)) character(0) else project$missing_data_codes,
                  if (is.null(xml)) character(0) else xml$missing_codes))
  max_len <- if (is.null(project)) 26L else project$max_variable_length
  allowed_text_val <- c(RC_TEXT_VALIDATIONS,
                        if (is.null(project)) character(0) else project$extra_validation_types)
  is_choice <- ft %in% RC_CHOICE_TYPES
  choices <- lapply(seq_len(n), function(i) {
    if (is_choice[i]) rc_parse_choices(dd$select_choices_or_calculations[i]) else NULL
  })
  ufrm <- unique(forms[nzchar(forms)])
  complete_fields <- paste0(ufrm, "_complete")
  known_fields <- c(fn, complete_fields)
  codes_of <- function(f) {
    if (f %in% complete_fields) return(c("0", "1", "2"))
    i <- match(f, fn)
    if (is.na(i)) return(NULL)
    if (ft[i] %in% RC_CHOICE_TYPES) return(choices[[i]]$code)
    if (ft[i] %in% c("yesno", "truefalse")) return(c("0", "1"))
    NULL
  }

  # repeating setup: which forms can have more than one instance
  rep_forms <- character(0)
  rep_events <- character(0)
  if (!is.null(repeating)) {
    rep_forms <- unique(repeating$form_name[nzchar(repeating$form_name)])
    rep_events <- unique(repeating$event_name[!nzchar(repeating$form_name) & nzchar(repeating$event_name)])
  }
  form_repeats <- function(frm) {
    if (frm %in% rep_forms) return(TRUE)
    if (length(rep_events) == 0) return(FALSE)
    if (is.null(mapping)) return(NA)
    any(mapping$form == frm & mapping$unique_event_name %in% rep_events)
  }
  form_of <- function(g) if (g %in% complete_fields) sub("_complete$", "", g) else forms[match(g, fn)]
  instance_check <- function(refs, r, f, what) {
    if (is.null(repeating)) return(invisible(NULL))
    if (nrow(refs$instance_field) + nrow(refs$form_instance) == 0) return(invisible(NULL))
    chk <- rbind(data.frame(name = refs$instance_field$field,
                            frm = unname(vapply(refs$instance_field$field, form_of, character(1))),
                            q = refs$instance_field$qualifier, stringsAsFactors = FALSE),
                 data.frame(name = paste0(refs$form_instance$smart, ":", refs$form_instance$form, recycle0 = TRUE),
                            frm = refs$form_instance$form, q = refs$form_instance$qualifier,
                            stringsAsFactors = FALSE))
    for (k in seq_len(nrow(chk))) {
      frm <- chk$frm[k]
      if (is.na(frm) || !frm %in% ufrm) next
      if (identical(form_repeats(frm), FALSE)) {
        add("warning", "REPEAT-INSTANCE", r, f,
            paste0(what, " uses [", chk$name[k], "][", chk$q[k], "], but form '", frm,
                   "' is not a repeating instrument and is not on a repeating event (repeating setup). ",
                   "A non-repeating form has only one instance, so the instance part cannot select another entry; check the intent."))
      }
    }
    invisible(NULL)
  }

  # --- variable names -------------------------------------------------------
  for (i in seq_len(n)) {
    f <- fn[i]
    r <- rows[i]
    if (!nzchar(f)) {
      add("critical", "NAME-FORMAT", r, "", "Variable name is blank.")
      next
    }
    if (!grepl("^[a-z][a-z0-9_]*$", f)) {
      add("critical", "NAME-FORMAT", r, f,
          "Variable names must start with a lowercase letter and contain only lowercase letters, digits and underscores.")
    } else {
      if (endsWith(f, "_")) add("critical", "NAME-FORMAT", r, f, "Variable names must not end with an underscore.")
      if (grepl("___", f, fixed = TRUE)) {
        add("critical", "NAME-FORMAT", r, f,
            "Variable names must not contain three underscores in a row (REDCap uses ___ for checkbox export columns).")
      }
    }
    len <- nchar(f, allowNA = TRUE)
    if (!is.na(len) && len > 100) {
      add("critical", "NAME-LENGTH-MAX", r, f, sprintf("Variable name has %d characters; REDCap's limit is 100.", len))
    } else if (!is.na(len) && len > max_len) {
      add("warning", "NAME-LENGTH-WARN", r, f,
          sprintf("Variable name has %d characters; keep to %d or fewer (REDCap warns above 26; some statistics software truncates long names).", len, max_len))
    }
  }
  dups <- unique(fn[duplicated(fn) & nzchar(fn)])
  for (d in dups) {
    add("critical", "NAME-DUPLICATE", rows[fn == d][2], d,
        paste0("Variable name is used more than once (rows ", paste(rows[fn == d], collapse = ", "), ")."))
  }
  reserved <- c(paste0(ufrm, "_complete"), paste0(ufrm, "_timestamp"),
                "redcap_event_name", "redcap_repeat_instrument",
                "redcap_repeat_instance", "redcap_data_access_group",
                "redcap_survey_identifier")
  for (i in which(fn %in% reserved)) {
    add("critical", "NAME-RESERVED", rows[i], fn[i],
        "This name is reserved by REDCap for an export column (form status, survey timestamp or event/repeat/DAG columns).")
  }
  for (i in which(startsWith(fn, "redcap_") & !(fn %in% reserved))) {
    add("warning", "NAME-RESERVED", rows[i], fn[i], "Avoid names starting with redcap_; REDCap uses that prefix for its own columns.")
  }

  # --- forms ----------------------------------------------------------------
  for (i in which(!nzchar(forms))) add("critical", "FORM-FORMAT", rows[i], fn[i], "Form Name is blank.")
  for (g in ufrm) {
    r <- rows[match(g, forms)]
    if (!grepl("^[a-z][a-z0-9_]*$", g)) {
      add("critical", "FORM-FORMAT", r, g, "Form names must start with a lowercase letter and contain only lowercase letters, digits and underscores.")
    }
    len <- nchar(g, allowNA = TRUE)
    if (!is.na(len) && len > 64) {
      add("critical", "FORM-LENGTH", r, g, sprintf("Form name has %d characters; the limit is 64.", len))
    } else if (!is.na(len) && len > 50) {
      add("warning", "FORM-LENGTH", r, g, sprintf("Form name has %d characters; keep to 50 or fewer.", len))
    }
  }
  rl <- rle(forms)
  split_forms <- setdiff(unique(rl$values[duplicated(rl$values)]), "")
  for (g in split_forms) {
    starts <- cumsum(c(1L, rl$lengths))[seq_along(rl$values)]
    second <- starts[rl$values == g][2]
    add("critical", "FORM-SPLIT", rows[second], g,
        "The rows of this form are not together. All fields of a form must be in one block of rows.")
  }

  # --- record ID ------------------------------------------------------------
  if (ft[1] != "text") {
    add("warning", "RECORD-ID", rows[1], fn[1], "The first field is the record ID; it should be a text field.")
  }
  if (!rc_blank(dd$branching_logic[1])) {
    add("critical", "RECORD-ID", rows[1], fn[1], "The record ID field must not have branching logic.")
  }

  # --- field types, choices, validation, flags ------------------------------
  for (i in seq_len(n)) {
    f <- fn[i]
    r <- rows[i]
    t <- ft[i]
    sc <- dd$select_choices_or_calculations[i]
    if (!t %in% RC_FIELD_TYPES) {
      add("critical", "TYPE-INVALID", r, f, paste0("Unknown field type '", t, "'."))
    } else if (t == "sql") {
      add("warning", "TYPE-SQL", r, f, "sql fields can only be created or changed by a REDCap administrator.")
    }

    if (t %in% RC_CHOICE_TYPES) {
      ch <- choices[[i]]
      if (nrow(ch) == 0) {
        add("critical", "CHOICES-MISSING", r, f, paste0(t, " fields need choices ('code, label | code, label')."))
      } else {
        if (any(!ch$has_comma)) {
          add("critical", "CHOICES-FORMAT", r, f, "Each choice must be 'code, label', with choices separated by ' | '.")
        }
        badc <- unique(ch$code[!grepl("^[A-Za-z0-9._-]+$", ch$code)])
        if (length(badc) > 0) {
          add("critical", "CHOICES-CODE", r, f,
              paste0("Choice codes may contain only letters, digits, '.', '_' or '-': ", paste0("'", badc, "'", collapse = ", ")))
        }
        dupc <- unique(ch$code[duplicated(ch$code)])
        if (length(dupc) > 0) {
          add("critical", "CHOICES-DUPLICATE", r, f, paste0("Duplicate choice code(s): ", paste(dupc, collapse = ", ")))
        }
        if (any(ch$has_comma & !nzchar(ch$label))) {
          add("warning", "CHOICES-LABEL", r, f, "A choice has a code but no label.")
        }
        if (t == "checkbox" && any(grepl("[.-]", ch$code))) {
          add("suggestion", "CHOICES-CODE", r, f, "Checkbox codes become part of export column names (field___code); whole numbers are simplest.")
        }
      }
    } else if (t == "calc") {
      if (rc_blank(sc)) add("critical", "CALC-MISSING", r, f, "Calculated field has no formula.")
    } else if (t %in% c("slider", "sql")) {
      # slider labels or SQL live in this column
    } else if (!rc_blank(sc) && !(t == "text" && grepl("^[A-Z][A-Z0-9_]*:\\S", trimws(sc), perl = TRUE))) {
      # (text fields may hold an ontology setting such as BIOPORTAL:ICD10 here)
      add("warning", "CHOICES-UNUSED", r, f, paste0(t, " fields ignore the Choices column; remove the text."))
    }

    v <- vt[i]
    if (nzchar(v)) {
      if (t == "text") {
        if (!v %in% allowed_text_val) {
          add("warning", "VALID-TYPE", r, f,
              paste0("'", v, "' is not one of REDCap's standard validation types. If it is a custom type on your server, add it to extra_validation_types in project_settings.json."))
        }
      } else if (t == "slider") {
        if (v != "number") add("critical", "VALID-WRONG-FIELD", r, f, "For sliders this column may only be 'number' (shows the selected number).")
      } else if (t == "file") {
        if (v != "signature") add("warning", "VALID-WRONG-FIELD", r, f, "For file fields the only validation the toolkit knows is 'signature'.")
      } else if (t == "dropdown") {
        if (v != "autocomplete") add("critical", "VALID-WRONG-FIELD", r, f, "For dropdowns this column may only be 'autocomplete'.")
      } else {
        add("critical", "VALID-WRONG-FIELD", r, f, paste0(t, " fields cannot have a validation type."))
      }
    }
    mn <- trimws(dd$text_validation_min[i])
    mx <- trimws(dd$text_validation_max[i])
    if (nzchar(mn) || nzchar(mx)) {
      if (!((t == "text" && nzchar(v)) || t == "slider")) {
        add("warning", "VALID-MINMAX-NOVALID", r, f, "Min/max only work on text fields that have a validation type, or on sliders.")
      } else if (t == "text") {
        for (val in c(mn, mx)) {
          if (!rc_minmax_ok(val, v)) {
            add("warning", "VALID-MINMAX-FORMAT", r, f, paste0("Min/max value '", val, "' does not match validation type ", v, "."))
          }
        }
        if (rc_minmax_order_bad(mn, mx, v)) {
          add("critical", "VALID-MINMAX-ORDER", r, f, paste0("Min (", mn, ") is greater than max (", mx, "); no value can pass."))
        }
      }
    }

    if (!dd$identifier[i] %in% c("", "y", "Y")) add("critical", "FLAG-VALUE", r, f, "'Identifier?' must be y or blank.")
    if (!dd$required_field[i] %in% c("", "y", "Y")) add("critical", "FLAG-VALUE", r, f, "'Required Field?' must be y or blank.")
    if (!dd$matrix_ranking[i] %in% c("", "y", "Y")) add("critical", "FLAG-VALUE", r, f, "'Matrix Ranking?' must be y or blank.")
    if (dd$required_field[i] %in% c("y", "Y") && t %in% c("calc", "descriptive")) {
      add("warning", "REQUIRED-NOT-INPUT", r, f, paste0(t, " fields cannot be answered, so 'Required Field?' does nothing here; remove it."))
    }
    if (!trimws(dd$custom_alignment[i]) %in% c("", "RV", "RH", "LV", "LH")) {
      add("critical", "ALIGN-VALUE", r, f, "Custom Alignment must be RV, RH, LV, LH or blank.")
    }
    qn <- dd$question_number[i]
    if (!is.na(nchar(qn, allowNA = TRUE)) && nchar(qn, allowNA = TRUE) > 10) {
      add("warning", "QNUM-LENGTH", r, f, "Question numbers longer than 10 characters are cut off.")
    }
    if (rc_blank(dd$field_label[i])) add("warning", "LABEL-EMPTY", r, f, "Field label is blank.")
    if (grepl(RC_ESCAPE_PATTERN, paste(dd$field_label[i], sc, dd$field_note[i], dd$section_header[i],
                                       dd$field_annotation[i], dd$branching_logic[i]), perl = TRUE)) {
      add("critical", "ENCODING-ESCAPE", r, f, "Text contains <U+...> codes where special characters should be (accented letters, non-breaking spaces). The file was written with the wrong text encoding; rebuild it with toolkit 0.1.4 or later rather than uploading.")
    }
    blob <- tolower(paste(dd$field_label[i], dd$field_note[i], dd$section_header[i], sc))
    if (grepl("<script|javascript:", blob, fixed = FALSE)) {
      add("warning", "HTML-SCRIPT", r, f, "Contains <script> or javascript:. REDCap strips or blocks scripts in labels; use an approved external module instead.")
    }
  }

  # --- matrix groups --------------------------------------------------------
  mg <- trimws(dd$matrix_group_name)
  for (g in unique(mg[nzchar(mg)])) {
    idx <- which(mg == g)
    r <- rows[idx[1]]
    if (!grepl("^[a-z0-9_]+$", g) || nchar(g) > 60) {
      add("critical", "MATRIX-FORMAT", r, g, "Matrix group names use lowercase letters, digits and underscores, up to 60 characters.")
    }
    if (any(!ft[idx] %in% c("radio", "checkbox"))) {
      add("critical", "MATRIX-TYPE", r, g, "Matrix fields must be radio or checkbox.")
    } else if (length(unique(ft[idx])) > 1) {
      add("critical", "MATRIX-TYPE", r, g, "A matrix group cannot mix radio and checkbox fields.")
    }
    if (any(diff(idx) != 1L) || length(unique(forms[idx])) > 1) {
      add("critical", "MATRIX-SPLIT", r, g, "Fields of a matrix group must be in consecutive rows of one form.")
    }
    sigs <- vapply(idx, function(k) {
      ch <- rc_parse_choices(dd$select_choices_or_calculations[k])
      paste(ch$code, ch$label, sep = "=", collapse = "|")
    }, character(1))
    if (length(unique(sigs)) > 1) {
      add("critical", "MATRIX-CHOICES", r, g, "All fields in a matrix group must have exactly the same choices.")
    }
  }

  # [x] without an event name reads the current event (longitudinal projects)
  ev_of_form <- if (!is.null(mapping) && nrow(mapping) > 0) split(mapping$unique_event_name, mapping$form) else NULL
  record_id_field <- fn[1]
  cross_event_check <- function(i, used, what) {
    if (is.null(ev_of_form)) return(invisible(NULL))
    frm <- forms[i]
    ev_here <- ev_of_form[[frm]]
    if (is.null(ev_here)) return(invisible(NULL))
    for (g in setdiff(used, c(fn[i], record_id_field))) {
      gf <- form_of(g)
      if (is.na(gf) || gf == frm) next
      ev_g <- ev_of_form[[gf]]
      if (is.null(ev_g)) next
      if (length(intersect(ev_here, ev_g)) == 0) {
        add("warning", "LOGIC-OTHER-EVENT", rows[i], fn[i],
            paste0(what, " uses [", g, "] without an event name, but form '", gf, "' is on none of the events where form '", frm,
                   "' is (", rc_list_some(ev_here, 4L), "). [", g, "] reads the current event, so it is always blank here. ",
                   "Name the event: [event_name][", g, "]."))
      }
    }
    invisible(NULL)
  }

  # --- logic, calculations, piping, action tags -----------------------------
  smart_known <- gsub("^\\[|\\]$", "", nm$smart_variables)
  event_set <- if (is.null(events)) NULL else unique(events$unique_event_name)
  branch_adj <- list()
  calc_adj <- list()
  ev_refs <- data.frame(row = integer(0), field = character(0), event = character(0),
                        ref = character(0), stringsAsFactors = FALSE)

  pbe <- if (is.null(xml)) "" else rc_av(xml$options, "PreventBranchingEraseValues")
  pbe_note <- if (identical(pbe, "1")) paste0(" (this project has PreventBranchingEraseValues = 1, which changes what REDCap does with values hidden by branching; ",
                                             "the prompt in KB-001 was seen with 0, so test it)") else ""

  check_expr <- function(i, s, what, r = rows[i], f = fn[i]) {
    sc <- rc_scan(s)
    if (nzchar(sc$problem)) add("critical", "LOGIC-BRACKETS", r, f, paste0(what, ": ", sc$problem, "."))
    refs <- rc_parse_refs(s)
    for (u in setdiff(refs$fields, known_fields)) {
      add("critical", "LOGIC-FIELD", r, f, paste0(what, " refers to [", u, "], which is not in the dictionary."))
    }
    if (nrow(refs$cb) > 0) {
      for (k in seq_len(nrow(refs$cb))) {
        cf <- refs$cb$field[k]
        cc <- refs$cb$code[k]
        j <- match(cf, fn)
        if (is.na(j)) next
        if (ft[j] == "checkbox") {
          if (!(cc %in% c(choices[[j]]$code, mdc))) {
            add("critical", "LOGIC-CHECKBOX-CODE", r, f, paste0(what, " uses [", cf, "(", cc, ")] but ", cf, " has no choice code ", cc, "."))
          }
        } else {
          add("warning", "LOGIC-CHECKBOX-CODE", r, f, paste0(what, " uses [", cf, "(", cc, ")]; the (code) form is for checkbox fields."))
        }
      }
    }
    for (u in setdiff(refs$smart, smart_known)) {
      add("warning", "LOGIC-SMARTVAR", r, f, paste0(what, " uses [", u, "], which is not on the saved smart variable list (", nm$version, ")."))
    }
    if (length(refs$events) > 0) {
      if (is.null(event_set)) {
        fnd$skip("Event names used in logic ([event][field]); give --events to check them")
      } else {
        for (u in setdiff(refs$events, event_set)) {
          add("critical", "LOGIC-EVENT", r, f, paste0(what, " refers to event [", u, "], which is not in the events file."))
        }
      }
      if (nrow(refs$event_field) > 0) {
        ev_refs <<- rbind(ev_refs, data.frame(row = r, field = f, event = refs$event_field$event,
                                              ref = refs$event_field$field, stringsAsFactors = FALSE))
      }
    }
    instance_check(refs, r, f, what)
    for (u in setdiff(rc_functions_used(s), nm$functions)) {
      add("warning", "LOGIC-FUNCTION", r, f, paste0(what, " uses ", u, "(), which is not on the saved special function list (", nm$version, ")."))
    }
    for (g in intersect(refs$fields, known_fields)) {
      codes <- codes_of(g)
      if (is.null(codes)) next
      bad <- setdiff(rc_compared_values(s, g), c(codes, mdc))
      if (length(bad) > 0) {
        add("warning", "LOGIC-IMPOSSIBLE-VALUE", r, f,
            paste0(what, " compares [", g, "] with ", paste0("'", bad, "'", collapse = ", "),
                   ", which is not one of its codes (", paste(codes, collapse = ", "), ")."))
      }
    }
    refs
  }

  n_calc_safe <- 0L
  for (i in seq_len(n)) {
    f <- fn[i]
    r <- rows[i]
    if (!nzchar(f)) next
    bl <- dd$branching_logic[i]
    if (!rc_blank(bl)) {
      refs <- check_expr(i, bl, "Branching logic")
      if (f %in% refs$fields_here) add("critical", "LOGIC-SELF", r, f, "Branching logic refers to the field itself, so the field can never be shown.")
      branch_adj[[f]] <- setdiff(refs$fields_here, f)
      cross_event_check(i, refs$fields_here, "Branching logic")
    }
    calc_refs <- character(0)
    is_calc <- FALSE
    formulas <- list()
    if (ft[i] == "calc" && !rc_blank(dd$select_choices_or_calculations[i])) {
      refs <- check_expr(i, dd$select_choices_or_calculations[i], "Calculation")
      calc_refs <- c(calc_refs, refs$fields_here)
      is_calc <- TRUE
      formulas[[length(formulas) + 1L]] <- list(kind = "calc", text = dd$select_choices_or_calculations[i])
      cross_event_check(i, refs$fields_here, "Calculation")
    }
    ann <- dd$field_annotation[i]
    for (tag in c("@CALCTEXT", "@CALCDATE")) {
      for (a in rc_tag_args(ann, tag)) {
        refs <- check_expr(i, a, tag)
        calc_refs <- c(calc_refs, refs$fields_here)
        is_calc <- TRUE
        formulas[[length(formulas) + 1L]] <- list(kind = tag, text = a)
        cross_event_check(i, refs$fields_here, tag)
      }
    }
    for (a in rc_tag_args(ann, "@IF")) check_expr(i, a, "@IF")
    if (is_calc) {
      if (f %in% calc_refs) add("critical", "CALC-CIRCULAR", r, f, "The calculation refers to the field itself.")
      calc_adj[[f]] <- unique(setdiff(calc_refs, f))
      if (!rc_blank(bl)) {
        hid <- intersect(rc_action_tags(ann)$upper, c("@HIDDEN", "@HIDDEN-SURVEY", "@HIDDEN-FORM"))
        # how each formula behaves while the branching hides the field
        cls <- vapply(formulas, function(fm) {
          if (fm$kind == "@CALCDATE") return("calcdate")
          oi <- rc_outer_if(fm$text)
          if (is.null(oi)) return("noif")
          if (rc_blank_literal(oi$yes) && !rc_blank_literal(oi$no)) return("othercond")  # if([x]='', '', f([x]))
          if (!rc_blank_literal(oi$no)) return("else")
          if (identical(rc_logic_norm(oi$cond), rc_logic_norm(bl))) "safe" else "othercond"
        }, character(1))
        else_txt <- vapply(formulas, function(fm) {
          oi <- if (fm$kind == "@CALCDATE") NULL else rc_outer_if(fm$text)
          if (is.null(oi)) "" else oi$no
        }, character(1))
        if (length(hid) > 0 && all(cls == "safe")) {
          add("warning", "CALC-BRANCHING", r, f,
              paste0("Calculated field with ", paste(hid, collapse = ", "), " and branching logic, in the tested safe pattern (outer if() with the branching condition and ''; KB-008). ",
                     if ("@HIDDEN" %in% hid) "The field is hidden everywhere, so the branching adds nothing: remove it." else
                       "Keep the branching only if the field must show conditionally where it is not hidden.", pbe_note))
        } else if (length(hid) > 0) {
          add("critical", "CALC-BRANCHING", r, f,
              paste0("Hidden calculated field (", paste(hid, collapse = ", "), ") with branching logic, and the formula does not return '' whenever the branching is false. ",
                     "The field gets a value while hidden, which raises REDCap's erase prompt (seen live: known_behavior.md KB-001). Remove the branching and put the ",
                     "condition inside the formula, if(<condition>, <formula>, '') (KB-008)", pbe_note, "."))
        } else if (any(cls == "else")) {
          e <- else_txt[cls == "else"][1]
          add("critical", "CALC-BRANCHING", r, f,
              paste0("Calculated field with branching logic whose formula returns ", rc_short(e, 40L), " when its if() condition is false. ",
                     "Whenever the branching hides the field it gets a value, so REDCap's erase prompt is certain (KB-001). ",
                     "Make the false branch '' and use the branching condition as the if() condition (KB-008: then no prompt, also on existing records)", pbe_note, "."))
        } else if (any(cls == "noif")) {
          add("critical", "CALC-BRANCHING", r, f,
              paste0("Calculated field with branching logic, and the formula has no outer if() that returns '' when the branching is false. The field can hold a value ",
                     "while hidden, which raises REDCap's erase prompt (KB-001). Wrap it: if(<branching condition>, <formula>, '') (KB-008)", pbe_note, "."))
        } else if (any(cls == "calcdate")) {
          add("critical", "CALC-BRANCHING", r, f,
              paste0("@CALCDATE field with branching logic. @CALCDATE cannot hold an if(): the field gets a date whenever its input date has one, also while hidden (KB-001). ",
                     "Remove the branching, or use @CALCTEXT with if(<branching condition>, ..., ''). If the input date is always blank whenever the branching is false, ",
                     "record that as an accepted finding", pbe_note, "."))
        } else if (any(cls == "othercond")) {
          add("warning", "CALC-BRANCHING", r, f,
              paste0("Calculated field with branching logic; the formula's outer if() returns '' in one branch, but its condition is not the branching condition. ",
                     "Check that it returns '' whenever the branching hides the field; the tested pattern is if(<branching condition>, <formula>, '') (KB-008)", pbe_note, "."))
        } else {
          n_calc_safe <- n_calc_safe + 1L
        }
      }
    }
    # piping in labels, notes and section headers (quotes here are HTML or apostrophes)
    pipe_txt <- paste(dd$field_label[i], dd$field_note[i], dd$section_header[i])
    prefs <- rc_parse_refs(pipe_txt, strip_quotes = FALSE)
    for (u in setdiff(prefs$fields, known_fields)) {
      add("warning", "LABEL-PIPE", r, f, paste0("Text contains [", u, "]. If this is piping, that field does not exist; if it is plain text in brackets, ignore."))
    }
    instance_check(prefs, r, f, "Label, note or section header")
  }

  if (n_calc_safe > 0) {
    fnd$note(sprintf("%d calculated field(s) keep branching logic and return '' whenever it is false (the live-tested pattern without an erase prompt: known_behavior.md KB-008).", n_calc_safe))
  }
  if (is.null(ev_of_form)) fnd$skip("[x] references without an event name across events (needs --mapping or --xml for a longitudinal project)")

  for (cy in rc_find_cycles(branch_adj)) {
    nodes <- unique(strsplit(cy, " -> ", fixed = TRUE)[[1]])
    first <- nodes[1]
    logic <- dd$branching_logic[match(nodes, fn)]
    if (any(grepl("(=|<>|!=)\\s*(''|\"\")", logic, perl = TRUE))) {
      add("warning", "LOGIC-CIRCULAR", rows[match(first, fn)], first,
          paste0("Fields depend on each other: ", cy, ". Fine for 'answer one or the other' designs that test for blanks; check each can still be shown."))
    } else {
      add("critical", "LOGIC-CIRCULAR", rows[match(first, fn)], first,
          paste0("Circular branching logic: ", cy, ". These fields can never be shown."))
    }
  }
  calc_cycles <- rc_find_cycles(calc_adj)
  for (cy in calc_cycles) {
    first <- sub(" .*$", "", cy)
    add("critical", "CALC-CIRCULAR", rows[match(first, fn)], first, paste0("Circular calculation: ", cy, "."))
  }
  if (length(calc_cycles) == 0 && length(calc_adj) > 0) {
    depth <- rc_chain_depth(calc_adj)
    referenced <- unique(unlist(calc_adj, use.names = FALSE))
    heads <- names(depth)[depth >= 3L & !(names(depth) %in% referenced)]
    for (h in heads) {
      add("suggestion", "CALC-CHAIN", rows[match(h, fn)], h,
          sprintf("This calculation sits on a chain of %d calculated fields. Chains across forms or events update only when each form is saved or Data Quality rule H runs; test the chain.", depth[[h]]))
    }
  }

  # --- action tags ----------------------------------------------------------
  norm_mod <- function(x) tolower(trimws(sub("\\s*\\(v[^)]*\\)\\s*$", "", x)))
  enabled <- if (is.null(project)) NULL else project$modules_enabled
  all_known <- c(nm$builtin_tags, nm$module_tags$tag)
  for (i in seq_len(n)) {
    ann <- dd$field_annotation[i]
    if (rc_blank(ann)) next
    f <- fn[i]
    r <- rows[i]
    tags <- rc_action_tags(ann)
    for (tg in tags$upper) {
      if (tg %in% nm$builtin_tags) next
      j <- match(tg, nm$module_tags$tag)
      if (is.na(j)) j <- match(sub("_[0-9]+$", "_", tg), nm$module_tags$tag)
      if (!is.na(j)) {
        mod <- nm$module_tags$module[j]
        if (is.null(enabled)) {
          add("warning", "TAG-MODULE", r, f, paste0(tg, " comes from the external module '", mod, "'. It works only if that module is enabled in this project; record enabled modules in project_settings.json."))
        } else if (!(norm_mod(mod) %in% norm_mod(enabled))) {
          add("critical", "TAG-MODULE", r, f, paste0(tg, " comes from the external module '", mod, "', which is not listed as enabled for this project."))
        }
      } else {
        dist <- utils::adist(tg, all_known)[1, ]
        if (length(dist) > 0 && min(dist) <= max(1, floor(nchar(tg) / 5))) {
          add("critical", "TAG-UNKNOWN", r, f, paste0(tg, " is not on the server's action tag list (", nm$version, "); did you mean ", all_known[which.min(dist)], "? REDCap ignores unknown tags."))
        } else {
          add("warning", "TAG-UNKNOWN", r, f, paste0(tg, " is not on the server's action tag list (", nm$version, "). If it is meant as a tag, REDCap will ignore it; if it is a note, ignore this."))
        }
      }
    }
    for (tg in tags$lower) {
      if (toupper(sub("_[0-9]+$", "_", tg)) %in% all_known) {
        add("warning", "TAG-LOWERCASE", r, f, paste0("Action tags must be uppercase: write ", toupper(tg), "."))
      }
    }
    if (dd$required_field[i] %in% c("y", "Y")) {
      hide <- intersect(tags$upper, c("@HIDDEN", "@HIDDEN-SURVEY", "@HIDDEN-FORM",
                                      "@READONLY", "@READONLY-SURVEY", "@READONLY-FORM"))
      if (length(hide) > 0) {
        add("warning", "REQUIRED-HIDDEN", r, f, paste0("Required, but ", paste(hide, collapse = ", "),
            " stops people from answering it. Remove one of the two, or test in a development copy how REDCap handles the combination."))
      }
    }
    if (all(c("@CHARLIMIT", "@WORDLIMIT") %in% tags$upper)) {
      add("critical", "TAG-CONFLICT", r, f, "@CHARLIMIT and @WORDLIMIT cannot be used on the same field.")
    }
    if ("@CALCTEXT" %in% tags$upper && ft[i] != "text") {
      add("critical", "TAG-CONFLICT", r, f, "@CALCTEXT works on Text Box fields only.")
    }
    if ("@CALCDATE" %in% tags$upper && !(ft[i] == "text" && grepl("^(date|datetime)", vt[i]))) {
      add("critical", "TAG-CONFLICT", r, f, "@CALCDATE needs a text field with date or datetime validation.")
    }
    if ("@IF" %in% tags$upper && any(grepl("@CALC(TEXT|DATE)", rc_tag_args(ann, "@IF")))) {
      add("warning", "TAG-CONFLICT", r, f, "REDCap advises against putting @CALCTEXT or @CALCDATE inside @IF.")
    }
  }

  # --- dates and identifiers ------------------------------------------------
  ident_on <- is.null(project) || !identical(project$identifier_check, "off")
  if (!ident_on) {
    fnd$note("Identifier keyword checks (IDENT-POSSIBLE, IDENT-FREE-TEXT) are off: project_settings.json has identifier_check = \"off\". The reason belongs in project_conventions.md; the reviewer still reads labels for participant identifiers.")
  }
  n_notes_unflagged <- 0L
  for (i in seq_len(n)) {
    f <- fn[i]
    r <- rows[i]
    t <- ft[i]
    txt <- gsub("_", " ", tolower(paste(f, rc_strip_html(dd$field_label[i]))))
    if (t == "text" && !nzchar(vt[i]) &&
        grepl("\\bdate\\b|\\bdob\\b|\\bbirthday\\b|\\bdt\\b", txt, perl = TRUE)) {
      add("warning", "DATE-NO-VALIDATION", r, f, "Looks like a date but has no date validation; add date_ymd/date_mdy/date_dmy so values are stored consistently.")
    }
    if (ident_on && t %in% c("text", "notes", "file") && !(dd$identifier[i] %in% c("y", "Y"))) {
      hits <- names(RC_IDENT_PATTERNS)[vapply(RC_IDENT_PATTERNS, function(p) grepl(p, txt, perl = TRUE), logical(1))]
      if (nzchar(vt[i]) && vt[i] %in% names(RC_IDENT_VALIDATIONS)) hits <- c(hits, RC_IDENT_VALIDATIONS[[vt[i]]])
      hits <- unique(hits)
      if (length(hits) > 0) {
        add("warning", "IDENT-POSSIBLE", r, f,
            paste0("May be an identifier (", paste(hits, collapse = "; "), "). 'Identifier?' is blank; set it to y unless the field cannot identify a person."))
      } else if (t == "notes") {
        n_notes_unflagged <- n_notes_unflagged + 1L
      }
    }
  }
  if (n_notes_unflagged > 0) {
    add("suggestion", "IDENT-FREE-TEXT", NA, "",
        sprintf("%d notes (free-text) field(s) are not flagged as identifiers. Free text can capture names or places; add a field note telling people not to enter identifying details, or flag them.", n_notes_unflagged))
  }

  # --- longitudinal structure -----------------------------------------------
  if (!is.null(mapping)) {
    for (u in setdiff(unique(mapping$form), ufrm)) {
      add("critical", "STRUCT-MAP-FORM", NA, u, paste0("The mapping file uses form '", u, "', which is not in the dictionary."))
    }
    for (u in setdiff(ufrm, unique(mapping$form))) {
      add("warning", "STRUCT-FORM-UNMAPPED", rows[match(u, forms)], u, "This form is not assigned to any event, so no data can be entered in it.")
    }
    if (!is.null(event_set)) {
      for (u in setdiff(unique(mapping$unique_event_name), event_set)) {
        add("critical", "STRUCT-MAP-EVENT", NA, u, paste0("The mapping file uses event '", u, "', which is not in the events file."))
      }
      for (u in setdiff(event_set, unique(mapping$unique_event_name))) {
        add("warning", "STRUCT-EVENT-EMPTY", NA, u, "This event has no forms assigned.")
      }
    } else {
      fnd$skip("Events in the mapping file (no --events file given)")
    }
    if (nrow(ev_refs) > 0) {
      for (k in seq_len(nrow(ev_refs))) {
        g <- ev_refs$ref[k]
        frm <- forms[match(g, fn)]
        ev <- ev_refs$event[k]
        if (is.na(frm)) next
        if (ev %in% mapping$unique_event_name &&
            !any(mapping$form == frm & mapping$unique_event_name == ev)) {
          add("warning", "STRUCT-EVENT-FIELD", ev_refs$row[k], ev_refs$field[k],
              paste0("Logic uses [", ev, "][", g, "], but form '", frm, "' is not assigned to event '", ev, "'."))
        }
      }
    }
  } else {
    fnd$skip("Form-event mapping (no --mapping file given; skip for classic projects)")
  }

  # --- repeating setup ------------------------------------------------------
  if (!is.null(repeating)) {
    for (u in setdiff(rep_forms, ufrm)) {
      add("warning", "REPEAT-FORM", NA, u, paste0("The repeating setup lists form '", u, "', which is not in this dictionary (deleted or renamed?). Update the repeating setup in REDCap."))
    }
    if (!is.null(event_set)) {
      for (u in setdiff(unique(repeating$event_name[nzchar(repeating$event_name)]), event_set)) {
        add("warning", "REPEAT-EVENT", NA, u, paste0("The repeating setup uses event '", u, "', which is not in the events file."))
      }
    }
    if (!is.null(mapping)) {
      rr <- repeating[nzchar(repeating$form_name) & nzchar(repeating$event_name), , drop = FALSE]
      for (k in seq_len(nrow(rr))) {
        if (rr$form_name[k] %in% ufrm &&
            !any(mapping$form == rr$form_name[k] & mapping$unique_event_name == rr$event_name[k])) {
          add("warning", "REPEAT-MAP", NA, rr$form_name[k],
              paste0("Form '", rr$form_name[k], "' repeats on event '", rr$event_name[k], "' but is not assigned to that event."))
        }
      }
    }
    if (length(rep_forms) + length(rep_events) == 0) {
      fnd$note("Repeating setup: no repeating instruments or events.")
    } else {
      fnd$note(paste0("Repeating setup: ", length(rep_forms), " repeating form(s)",
                      if (length(rep_forms) > 0) paste0(" (", rc_list_some(rep_forms, 10L), ")") else "",
                      if (length(rep_events) > 0) paste0("; repeating event(s): ", rc_list_some(rep_events, 10L)) else "",
                      ". Statements about repeating forms in project_conventions.md must agree with this."))
    }
  } else {
    fnd$skip("Repeating setup and [x][instance] references (no --xml or --repeating file given)")
  }

  # --- form display logic ---------------------------------------------------
  fdl_xml <- !is.null(fdl) && identical(attr(fdl, "source"), "xml")
  if (!is.null(fdl)) {
    fl <- intersect(c("apply_to_data_entry", "apply_to_survey_autocontinue", "apply_to_mycap_tasks"), names(fdl))
    has_ev <- "event_name" %in% names(fdl)
    if (has_ev && !is.null(project) && identical(project$longitudinal, "no")) {
      add("critical", "FDL-COLUMNS", NA, "", "The form display logic file has an event_name column, but project_settings.json says the project is classic; REDCap rejects event_name in classic projects.")
    }
    if (length(fl) < 3) {
      fnd$note("The form display logic file does not have all three apply_to_* columns; compare its headers with a fresh download from REDCap.")
    }
    for (k in seq_len(nrow(fdl))) {
      r <- fdl$.row[k]
      frm <- trimws(fdl$form_name[k])
      cond <- fdl$control_condition[k]
      if (!frm %in% ufrm) {
        if (fdl_xml) add("warning", "FDL-FORM", r, frm, "The current form display logic (project XML) names this form, which is not in this dictionary (deleted or renamed?). Update the conditions after upload.")
        else add("critical", "FDL-FORM", r, frm, "Form display logic names a form that is not in the dictionary.")
      }
      if (rc_blank(cond)) {
        add("critical", "FDL-LOGIC", r, frm, "control_condition is blank.")
      } else {
        refs <- check_expr(NA_integer_, cond, paste0(if (fdl_xml) "Current form display logic (project XML) for " else "Form display logic for ", frm), r = r, f = frm)
        own <- intersect(refs$fields_here, fn[forms == frm])
        if (length(own) > 0) {
          add("warning", "FDL-SELF", r, frm, paste0("The condition uses field(s) on the form it controls (", paste(own, collapse = ", "),
              "). If the condition turns false, the form can lock itself; check the Form Display Logic options for forms that already hold data."))
        }
      }
      if (length(fl) > 0) {
        flags <- vapply(fl, function(cl) trimws(fdl[[cl]][k]), character(1))
        bad <- flags[!flags %in% c("y", "n")]
        if (length(bad) > 0) {
          add("critical", "FDL-FLAG", r, frm, paste0("Flags must be lowercase y or n; REDCap reads anything else as n: ",
              paste0(names(bad), " = '", bad, "'", collapse = ", "), "."))
        }
        if (length(fl) == 3 && all(flags == "n")) {
          add("critical", "FDL-FLAG", r, frm, "All three apply_to_* flags are n; REDCap rejects the row.")
        }
      }
      if (has_ev) {
        ev <- trimws(fdl$event_name[k])
        if (nzchar(ev)) {
          if (is.null(event_set)) {
            fnd$skip("Event names in the form display logic file (no --events file given)")
          } else if (!ev %in% event_set) {
            add("critical", "FDL-EVENT", r, frm, paste0("Event '", ev, "' is not in the events file."))
          } else if (!is.null(mapping) && !any(mapping$form == frm & mapping$unique_event_name == ev)) {
            add("warning", "FDL-EVENT", r, frm, paste0("Form '", frm, "' is not assigned to event '", ev, "'."))
          }
        }
      }
    }
    if (length(fl) > 0) {
      cond_key <- trimws(fdl$control_condition)
      flag_key <- do.call(paste, c(lapply(fl, function(cl) trimws(fdl[[cl]])), sep = "/"))
      for (cnd in unique(cond_key[duplicated(cond_key) & nzchar(cond_key)])) {
        idx <- which(cond_key == cnd)
        if (length(unique(flag_key[idx])) > 1) {
          add("warning", "FDL-MERGE", fdl$.row[idx[2]], trimws(fdl$form_name[idx[2]]),
              "Rows with identical condition text are merged into one condition, and REDCap keeps the first row's flags. Word the conditions differently if their flags must differ.")
        }
      }
    }
    if (!is.null(fdl_old)) {
      fdl_key <- function(d) paste(trimws(d$form_name), if ("event_name" %in% names(d)) trimws(d$event_name) else "", sep = "|")
      for (g in setdiff(unique(fdl_key(fdl_old)), unique(fdl_key(fdl)))) {
        add("warning", "FDL-DROPPED", NA, strsplit(g, "|", fixed = TRUE)[[1]][1],
            "This form has form display logic in the baseline file but not in the draft. An upload replaces all conditions, so it would lose its logic.")
      }
    } else {
      fnd$skip("Comparison with the baseline form display logic (no --fdl-old file given)")
    }
    if (fdl_xml) {
      fnd$note(sprintf("The project's current form display logic (%d row(s) from the project XML) was checked against this dictionary.", nrow(fdl)))
    } else {
      fnd$note("Uploading a form display logic file replaces all existing conditions and takes effect at once, also in production (it is not part of Draft Mode).")
    }
  }

  # --- other logic (e.g. survey auto-continue), checked like branching -------
  if (!is.null(extra_logic) && nrow(extra_logic) > 0) {
    for (k in seq_len(nrow(extra_logic))) {
      if (!rc_blank(extra_logic$logic[k])) {
        check_expr(NA_integer_, extra_logic$logic[k], extra_logic$where[k], r = NA_integer_, f = extra_logic$label[k])
      }
    }
  }

  # --- references from the rest of the project (project XML) ----------------
  if (!is.null(xml) && nrow(xml$refs) > 0) {
    xr <- xml$refs
    n_logic <- 0L
    for (k in seq_len(nrow(xr))) {
      w <- xr$where[k]
      txt <- xr$text[k]
      if (xr$kind[k] == "logic") {
        n_logic <- n_logic + 1L
        check_expr(NA_integer_, txt, w, r = NA_integer_, f = sub(" [a-z_]+$", "", w))
      } else if (xr$kind[k] == "text") {
        pr <- rc_parse_refs(txt, strip_quotes = FALSE)
        for (u in setdiff(pr$fields, known_fields)) {
          add("warning", "XML-PIPE", NA, w, paste0(w, " pipes [", u, "], which is not in this dictionary. If the field was deleted or renamed, update this text in REDCap."))
        }
        instance_check(pr, NA_integer_, w, w)
      } else if (xr$kind[k] == "field") {
        for (u in setdiff(rc_xml_field_names(txt), known_fields)) {
          add("warning", "XML-FIELD", NA, w, paste0(w, " uses field '", u, "', which is not in this dictionary. If it was deleted or renamed, update the setting in REDCap."))
        }
      } else if (xr$kind[k] == "forms") {
        for (u in setdiff(rc_xml_form_names(txt), ufrm)) {
          add("warning", "XML-FORM", NA, w, paste0(w, " uses form '", u, "', which is not in this dictionary."))
        }
      }
    }
    fnd$note(sprintf("Checked %d place(s) outside the dictionary that use fields (alerts, survey settings, reports, dashboards, PDF snapshots, e-Consent, project settings) from %s.",
                     nrow(xr), xml$source))
  } else if (is.null(xml)) {
    fnd$skip("Fields used by alerts, reports, survey settings and other project settings (no --xml given)")
  }

  # --- protected forms present ----------------------------------------------
  if (!is.null(project) && length(project$protected_forms) > 0) {
    missing_pf <- setdiff(project$protected_forms, ufrm)
    for (u in missing_pf) {
      add("critical", "PROTECTED-MISSING", NA, u, "A protected form listed in project_settings.json is not in this dictionary. Protected forms must not be removed.")
    }
    np <- length(intersect(project$protected_forms, ufrm))
    if (length(ufrm) > 1 && np >= 0.8 * length(ufrm)) {
      add("warning", "PROTECTED-ALL", NA, "protected_forms",
          sprintf("protected_forms covers %d of %d forms. Protection blocks every change to those forms (diff.R rates any added, changed or removed field as critical). For 'no data-destroying changes', list the forms in data_safe_forms instead and keep protected_forms for forms that must not change at all (e.g. consent).",
                  np, length(ufrm)))
    }
  }

  req <- dd$required_field %in% c("y", "Y")
  if (any(req)) {
    tab <- table(factor(forms[req], levels = ufrm))
    tab <- tab[tab > 0]
    fnd$note(paste0(sum(req), " required field(s): ", paste0(names(tab), " ", as.integer(tab), collapse = ", "), "."))
  } else {
    fnd$note("No fields are marked required.")
  }
  n_ident <- sum(dd$identifier %in% c("y", "Y"))
  fnd$note(sprintf("%d field(s) are flagged as identifiers.", n_ident))
  fnd$skip("Meaning of labels and choices, item wording, scoring rules, consent text, and match to the study plan (redcap-reviewer checks these)")
  fnd
}
