# rc_diff.R
# Compare a draft dictionary with the baseline and rate the risk of each change
# for a project that may already hold data.

rc_short <- function(x, n = 80L) {
  x <- gsub("\r?\n", " ", x)
  ifelse(nchar(x, allowNA = TRUE) > n, paste0(substring(x, 1L, n - 3L), "..."), x)
}

rc_norm_space <- function(x) {
  x <- gsub("\u00a0", " ", x, fixed = TRUE)
  trimws(gsub("\\s+", " ", x, perl = TRUE))
}

# approved_deletions from a spec.json: a list of {"field": "x", "reason": "..."}
# (or {"fields": ["x", "y"], "reason": "..."}). Returns data frame (field, reason).
rc_read_approved_deletions <- function(path) {
  rc_refuse_data_file(path)
  if (!file.exists(path)) rc_stop("File not found: ", path, " (current folder: ", getwd(), ")")
  sp <- jsonlite::fromJSON(path, simplifyVector = FALSE)
  ad <- sp$approved_deletions
  out <- data.frame(field = character(0), reason = character(0), stringsAsFactors = FALSE)
  if (is.null(ad) || length(ad) == 0) return(out)
  if (!is.null(names(ad)) && any(names(ad) %in% c("field", "fields"))) ad <- list(ad)
  for (e in ad) {
    if (is.character(e)) {
      flds <- e
      why <- ""
    } else {
      flds <- as.character(unlist(c(e[["field"]], e[["fields"]])))
      why <- if (is.null(e[["reason"]])) "" else as.character(e[["reason"]])[1]
    }
    flds <- trimws(flds[nzchar(trimws(flds))])
    if (length(flds) > 0) out <- rbind(out, data.frame(field = flds, reason = why, stringsAsFactors = FALSE))
  }
  out
}

# approved: data frame (field, reason) of deletions the person asked for
# (spec.json approved_deletions); they become a gated warning, not critical.
rc_diff_dictionaries <- function(old, new, project = NULL, approved = NULL) {
  fnd <- rc_findings()
  add <- fnd$add
  pf <- if (is.null(project)) character(0) else project$protected_forms
  dsf <- if (is.null(project)) character(0) else project$data_safe_forms
  if (is.null(project)) fnd$skip("Protected and data-safe forms (no project_settings.json given)")
  appr <- if (is.null(approved)) character(0) else approved$field
  ch <- list()
  rec <- function(field, form, change, old_v, new_v, risk) {
    ch[[length(ch) + 1L]] <<- data.frame(field = field, form = form, change = change,
                                         old = rc_short(old_v), new = rc_short(new_v),
                                         risk = risk, stringsAsFactors = FALSE)
  }
  of <- old$field_name
  nf <- new$field_name
  oforms <- unique(old$form_name)
  nforms <- unique(new$form_name)
  rows_new <- function(f) new$.row[match(f, nf)]

  for (fr in setdiff(oforms, nforms)) {
    add("critical", "DIFF-FORM-REMOVED", NA, fr, "Form removed. If the project has data, that data stops being available in the project. Export data first and confirm with the PI.")
    rec("", fr, "form removed", fr, "", "critical")
    if (fr %in% pf) add("critical", "DIFF-PROTECTED", NA, fr, "A protected form was removed.")
  }
  for (fr in setdiff(nforms, oforms)) rec("", fr, "form added", "", fr, "none")

  removed <- setdiff(of, nf)
  added <- setdiff(nf, of)
  for (f in removed) {
    i <- match(f, of)
    frm <- old$form_name[i]
    cand <- added[new$form_name[match(added, nf)] == frm &
                    new$field_label[match(added, nf)] == old$field_label[i]]
    extra <- if (length(cand) > 0) paste0(" It may have been renamed to ", cand[1], "; renaming loses the link to existing data.") else ""
    if (f %in% appr && length(cand) == 0) {
      why <- approved$reason[match(f, appr)]
      add("warning", "DIFF-REMOVED-APPROVED", NA, f,
          paste0("Requested deletion from form '", frm, "'", if (nzchar(why)) paste0(" (", why, ")") else "",
                 ". Gate: before submitting, REDCap's Draft Mode change summary must show that this field holds no data; if it does, stop and ask the PI."))
      rec(f, frm, "field removed (requested)", "", "", "warning")
    } else {
      add("critical", "DIFF-REMOVED", NA, f, paste0("Field removed from form '", frm, "'. Existing data in this field will no longer be available.", extra,
                                                    if (f %in% appr) " (Listed in approved_deletions, but it looks like a rename, so it stays critical.)" else ""))
      rec(f, frm, "field removed", "", "", "critical")
    }
    if (frm %in% pf) add("critical", "DIFF-PROTECTED", NA, f, paste0("Field removed from protected form '", frm, "'."))
  }
  for (f in added) {
    frm <- new$form_name[match(f, nf)]
    rec(f, frm, "field added", "", new$field_type[match(f, nf)], "none")
    if (frm %in% pf) add("critical", "DIFF-PROTECTED", rows_new(f), f, paste0("Field added to protected form '", frm, "'."))
  }

  cols <- setdiff(RC_API_HEADERS, "field_name")
  for (f in intersect(of, nf)) {
    i <- match(f, of)
    j <- match(f, nf)
    r <- new$.row[j]
    touched <- FALSE
    for (cl in cols) {
      a <- gsub("\r\n", "\n", old[[cl]][i])
      b <- gsub("\r\n", "\n", new[[cl]][j])
      if (identical(a, b)) next
      touched <- TRUE
      if (grepl(RC_ESCAPE_PATTERN, b, perl = TRUE) && !grepl(RC_ESCAPE_PATTERN, a, perl = TRUE)) {
        add("critical", "DIFF-ENCODING", r, f, paste0("'", cl, "' now contains <U+...> codes in place of special characters (accented letters, non-breaking spaces). The draft was written with the wrong text encoding; rebuild it rather than uploading."))
        rec(f, new$form_name[j], paste(cl, "(encoding damage)"), a, b, "critical")
        next
      }
      if (identical(rc_norm_space(a), rc_norm_space(b))) {
        add("warning", "DIFF-WHITESPACE", r, f, paste0("Only spaces changed in '", cl, "' (for example non-breaking spaces became ordinary spaces). Usually unintended: keep the baseline text unless this change was asked for."))
        rec(f, new$form_name[j], paste(cl, "(spaces only)"), a, b, "warning")
        next
      }
      if (cl == "form_name") {
        add("warning", "DIFF-FORM-MOVED", r, f, paste0("Field moved from form '", a, "' to '", b, "'. Existing values move with it; check form status and longitudinal mapping."))
        rec(f, b, "moved to another form", a, b, "warning")
      } else if (cl == "field_type") {
        if (old$form_name[i] %in% dsf) {
          add("critical", "DIFF-TYPE", r, f, paste0("Field type changed from ", a, " to ", b, " on data-safe form '", old$form_name[i],
                                                    "'. Data-safe forms allow no type changes; make a new field instead."))
          rec(f, new$form_name[j], "field type (data-safe form)", a, b, "critical")
        } else if (all(c(a, b) %in% c("radio", "dropdown"))) {
          add("suggestion", "DIFF-TYPE", r, f, paste0("Field type changed from ", a, " to ", b, ". Safe for existing data if the choice codes are unchanged."))
          rec(f, new$form_name[j], "field type", a, b, "suggestion")
        } else if (all(c(a, b) %in% c("text", "notes"))) {
          add("warning", "DIFF-TYPE", r, f, paste0("Field type changed from ", a, " to ", b, ". Check validation and length of existing values."))
          rec(f, new$form_name[j], "field type", a, b, "warning")
        } else {
          add("critical", "DIFF-TYPE", r, f, paste0("Field type changed from ", a, " to ", b, ". Existing values may not fit the new type."))
          rec(f, new$form_name[j], "field type", a, b, "critical")
        }
      } else if (cl == "select_choices_or_calculations") {
        t_old <- old$field_type[i]
        t_new <- new$field_type[j]
        if (t_old %in% RC_CHOICE_TYPES && t_new %in% RC_CHOICE_TYPES) {
          co <- rc_parse_choices(a)
          cn <- rc_parse_choices(b)
          gone <- setdiff(co$code, cn$code)
          if (length(gone) > 0) {
            add("critical", "DIFF-CODES", r, f, paste0("Choice code(s) removed: ", paste(gone, collapse = ", "), ". Records holding these values will show no answer."))
          }
          both <- intersect(co$code, cn$code)
          relabel <- both[co$label[match(both, co$code)] != cn$label[match(both, cn$code)]]
          ds <- old$form_name[i] %in% dsf
          if (length(relabel) > 0) {
            add(if (ds) "critical" else "warning", "DIFF-CODE-LABEL", r, f,
                paste0("Label changed for code(s) ", paste(relabel, collapse = ", "), ". If the meaning changed, existing answers now read differently; make a new field instead.",
                       if (ds) paste0(" Form '", old$form_name[i], "' is data-safe, so recoding is blocked.") else ""))
          }
          new_codes <- setdiff(cn$code, co$code)
          risk <- if (length(gone) > 0 || (ds && length(relabel) > 0)) "critical" else if (length(relabel) > 0) "warning" else "none"
          rec(f, new$form_name[j], paste0("choices", if (length(new_codes) > 0) paste0(" (added ", paste(new_codes, collapse = ", "), ")") else ""), a, b, risk)
        } else if (t_new == "calc") {
          add("warning", "DIFF-CALC", r, f, paste0("Calculation changed. Stored values change only when records are recalculated: when a form is saved, or when ",
                                                   "Data Quality rule H's fix is run, which rewrites stored values to what the formula gives now. Test on an existing record; ",
                                                   "see build_patterns.md 'Data Quality rule H' before anyone runs rule H."))
          rec(f, new$form_name[j], "calculation", a, b, "warning")
        } else {
          rec(f, new$form_name[j], "choices/labels column", a, b, "suggestion")
        }
      } else if (cl == "text_validation_type_or_show_slider_number") {
        add("warning", "DIFF-VALIDATION", r, f, paste0("Validation changed from '", a, "' to '", b, "'. Existing values may fail the new validation."))
        rec(f, new$form_name[j], "validation", a, b, "warning")
      } else if (cl %in% c("text_validation_min", "text_validation_max")) {
        rec(f, new$form_name[j], sub("text_validation_", "validation ", cl), a, b, "suggestion")
      } else if (cl == "field_label") {
        add("suggestion", "DIFF-LABEL", r, f, "Label changed. If the question now means something different, make a new field instead.")
        rec(f, new$form_name[j], "label", a, b, "suggestion")
      } else if (cl == "branching_logic") {
        rec(f, new$form_name[j], "branching logic", a, b, "suggestion")
      } else if (cl == "identifier") {
        rec(f, new$form_name[j], "identifier flag", a, b, "suggestion")
      } else if (cl == "field_annotation") {
        calc_old <- c(rc_tag_args(a, "@CALCTEXT"), rc_tag_args(a, "@CALCDATE"))
        calc_new <- c(rc_tag_args(b, "@CALCTEXT"), rc_tag_args(b, "@CALCDATE"))
        if (!identical(calc_old, calc_new) && length(calc_new) > 0) {
          add("warning", "DIFF-CALC", r, f, paste0("@CALCTEXT/@CALCDATE formula changed. Stored values change only when records are recalculated: when a form is saved, ",
                                                   "or possibly when Data Quality rule H's fix is run (reported to rewrite finished text; known_behavior.md KB-009). ",
                                                   "Test on an existing record; see build_patterns.md 'Data Quality rule H'."))
          rec(f, new$form_name[j], "annotation (@CALCTEXT/@CALCDATE formula)", a, b, "warning")
        } else {
          rec(f, new$form_name[j], "annotation / action tags", a, b, "suggestion")
        }
      } else {
        rec(f, new$form_name[j], cl, a, b, "none")
      }
    }
    if (touched && (old$form_name[i] %in% pf || new$form_name[j] %in% pf)) {
      add("critical", "DIFF-PROTECTED", r, f, "Field in a protected form was changed.")
    }
  }

  common <- intersect(of, nf)
  if (!identical(of[of %in% common], nf[nf %in% common])) {
    fnd$note("The order of existing fields changed. Order changes are safe for data but change how forms look.")
  }
  if (!is.null(project) && identical(tolower(project$project_status), "production")) {
    fnd$note("The project is in production: these changes go through Draft Mode. Critical items may need administrator review and can affect existing data.")
  }
  changes <- if (length(ch) == 0) {
    data.frame(field = character(0), form = character(0), change = character(0),
               old = character(0), new = character(0), risk = character(0),
               stringsAsFactors = FALSE)
  } else do.call(rbind, ch)
  list(findings = fnd, changes = changes,
       summary = c(fields_old = length(of), fields_new = length(nf),
                   added = length(added), removed = length(removed),
                   forms_old = length(oforms), forms_new = length(nforms)))
}

rc_diff_md <- function(res, old_name, new_name, label_old = "Old", label_new = "New") {
  s <- res$summary
  info <- c(paste0(label_old, ": ", old_name), paste0(label_new, ": ", new_name),
            sprintf("Fields: %d -> %d (added %d, removed %d). Forms: %d -> %d.",
                    s[["fields_old"]], s[["fields_new"]], s[["added"]], s[["removed"]],
                    s[["forms_old"]], s[["forms_new"]]))
  md <- rc_report_md(paste0("Dictionary changes (", label_old, " -> ", label_new, ")"), info, res$findings)
  ch <- res$changes
  tbl <- c("", "## All changes", "")
  if (nrow(ch) == 0) {
    tbl <- c(tbl, "No differences.")
  } else {
    tbl <- c(tbl, "| Field | Form | Change | Old | New | Risk |", "|---|---|---|---|---|---|")
    for (k in seq_len(nrow(ch))) {
      tbl <- c(tbl, sprintf("| %s | %s | %s | %s | %s | %s |",
                            rc_md_escape(ch$field[k]), rc_md_escape(ch$form[k]),
                            rc_md_escape(ch$change[k]), rc_md_escape(ch$old[k]),
                            rc_md_escape(ch$new[k]), ch$risk[k]))
    }
  }
  # keep the RESULT line last
  lines <- strsplit(md, "\n", fixed = TRUE)[[1]]
  result <- lines[length(lines)]
  paste(c(lines[-length(lines)], tbl, "", result), collapse = "\n")
}
