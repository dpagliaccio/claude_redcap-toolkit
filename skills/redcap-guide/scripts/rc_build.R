# rc_build.R
# Turn a JSON spec (written by redcap-builder) into a REDCap data dictionary CSV.
# Two modes:
#   "full"  - the spec lists every form and field in order.
#   "patch" - the spec lists operations applied to a base dictionary
#             (normally the latest file in baseline/).
# See references/spec_format.md for the format.

RC_SPEC_KEYS <- c(
  field_name = "field_name", field_type = "field_type",
  field_label = "field_label", section_header = "section_header",
  field_note = "field_note",
  validation = "text_validation_type_or_show_slider_number",
  validation_min = "text_validation_min", validation_max = "text_validation_max",
  identifier = "identifier", branching_logic = "branching_logic",
  required = "required_field", custom_alignment = "custom_alignment",
  question_number = "question_number", matrix_group_name = "matrix_group_name",
  matrix_ranking = "matrix_ranking", field_annotation = "field_annotation",
  choices = "select_choices_or_calculations",
  calculation = "select_choices_or_calculations",
  slider_labels = "select_choices_or_calculations")

RC_SPEC_OPS <- c("add_form", "add_fields", "update_field", "delete_field", "move_field")

rc_read_spec <- function(path) {
  rc_refuse_data_file(path)
  if (!file.exists(path)) rc_stop("Spec file not found: ", path)
  txt <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  spec <- tryCatch(jsonlite::fromJSON(txt, simplifyVector = FALSE),
                   error = function(e) rc_stop("The spec is not valid JSON: ", conditionMessage(e)))
  if (!is.list(spec) || is.null(spec$mode)) rc_stop("The spec needs a \"mode\": \"full\" or \"patch\".")
  if (!spec$mode %in% c("full", "patch")) rc_stop("\"mode\" must be \"full\" or \"patch\".")
  spec
}

rc_spec_value <- function(key, v, where) {
  if (is.null(v)) return("")
  if (key == "choices") {
    if (!is.list(v) || length(v) == 0) {
      rc_stop(where, ": 'choices' must be a non-empty list of {\"code\": \"1\", \"label\": \"...\"}.")
    }
    parts <- vapply(seq_along(v), function(k) {
      ch <- v[[k]]
      if (!is.list(ch) || is.null(ch$code) || is.null(ch$label)) {
        rc_stop(where, ": choice ", k, " needs both \"code\" and \"label\".")
      }
      if (!is.character(ch$code) || length(ch$code) != 1) {
        rc_stop(where, ": choice codes must be JSON strings, e.g. \"1\" not 1.")
      }
      if (!is.character(ch$label) || length(ch$label) != 1) {
        rc_stop(where, ": choice labels must be strings.")
      }
      if (grepl("|", ch$label, fixed = TRUE) || grepl("|", ch$code, fixed = TRUE)) {
        rc_stop(where, ": choice codes and labels cannot contain '|'.")
      }
      paste0(ch$code, ", ", ch$label)
    }, character(1))
    return(paste(parts, collapse = " | "))
  }
  if (key %in% c("identifier", "required", "matrix_ranking")) {
    if (isTRUE(v)) return("y")
    if (identical(v, FALSE)) return("")
    if (is.character(v) && length(v) == 1 && v %in% c("y", "")) return(v)
    rc_stop(where, ": '", key, "' must be true or false.")
  }
  if (!is.character(v) || length(v) != 1) {
    rc_stop(where, ": '", key, "' must be a JSON string (write numbers in quotes, e.g. \"0\").")
  }
  v
}

rc_empty_dd <- function() {
  d <- as.data.frame(matrix(character(0), nrow = 0, ncol = 18), stringsAsFactors = FALSE)
  names(d) <- RC_API_HEADERS
  d
}

rc_spec_field_row <- function(fobj, form_name, where) {
  if (!is.list(fobj)) rc_stop(where, ": each field must be a JSON object.")
  keys <- names(fobj)
  bad <- setdiff(keys, names(RC_SPEC_KEYS))
  if (length(bad) > 0) {
    rc_stop(where, ": unknown key(s) ", paste(bad, collapse = ", "),
            ". Allowed: ", paste(names(RC_SPEC_KEYS), collapse = ", "), ".")
  }
  if (is.null(fobj$field_name) || is.null(fobj$field_type)) {
    rc_stop(where, ": each field needs field_name and field_type.")
  }
  src <- intersect(c("choices", "calculation", "slider_labels"), keys)
  if (length(src) > 1) rc_stop(where, ": use only one of choices, calculation, slider_labels.")
  row <- as.list(stats::setNames(rep("", 18), RC_API_HEADERS))
  row$form_name <- form_name
  for (k in keys) {
    row[[RC_SPEC_KEYS[[k]]]] <- rc_spec_value(k, fobj[[k]], paste0(where, " (", fobj$field_name, ")"))
  }
  as.data.frame(row, stringsAsFactors = FALSE, optional = TRUE)
}

rc_spec_fields_df <- function(fields, form_name, where) {
  if (!is.list(fields) || length(fields) == 0) rc_stop(where, ": 'fields' must be a non-empty list.")
  rows <- lapply(seq_along(fields), function(k) {
    rc_spec_field_row(fields[[k]], form_name, paste0(where, ", field ", k))
  })
  d <- do.call(rbind, rows)
  names(d) <- RC_API_HEADERS
  d
}

rc_insert_rows <- function(dd, new, after_idx) {
  n <- nrow(dd)
  if (after_idx <= 0L) return(rbind(new, dd))
  if (after_idx >= n) return(rbind(dd, new))
  rbind(dd[seq_len(after_idx), , drop = FALSE], new, dd[(after_idx + 1L):n, , drop = FALSE])
}

rc_check_new_names <- function(dd, new, where) {
  clash <- intersect(new$field_name, dd$field_name)
  if (length(clash) > 0) rc_stop(where, ": field(s) already exist: ", paste(clash, collapse = ", "))
  dup <- unique(new$field_name[duplicated(new$field_name)])
  if (length(dup) > 0) rc_stop(where, ": field(s) listed twice: ", paste(dup, collapse = ", "))
}

# Apply a spec. base: dictionary data frame (API names) or NULL for full mode.
# protected: form names that must not change.
rc_build <- function(spec, base = NULL, protected = character(0)) {
  log <- character(0)
  if (spec$mode == "full") {
    if (is.null(spec$forms) || length(spec$forms) == 0) rc_stop("Full mode needs \"forms\".")
    parts <- lapply(seq_along(spec$forms), function(k) {
      fm <- spec$forms[[k]]
      if (is.null(fm$form_name) || !is.character(fm$form_name)) rc_stop("Form ", k, " needs a form_name.")
      rc_spec_fields_df(fm$fields, fm$form_name, paste0("form ", fm$form_name))
    })
    dd <- do.call(rbind, parts)
    dup <- unique(dd$field_name[duplicated(dd$field_name)])
    if (length(dup) > 0) rc_stop("Field name(s) used twice: ", paste(dup, collapse = ", "))
    log <- c(log, sprintf("full build: %d forms", length(spec$forms)))
    return(list(dd = dd, log = log))
  }

  if (is.null(base)) rc_stop("Patch mode needs a base dictionary (spec \"base\" or --base).")
  dd <- base[, RC_API_HEADERS, drop = FALSE]
  ops <- spec$operations
  if (is.null(ops) || length(ops) == 0) rc_stop("Patch mode needs \"operations\".")
  form_of <- function(f) dd$form_name[match(f, dd$field_name)]
  guard <- function(form, where) {
    if (!is.na(form) && form %in% protected) {
      rc_stop(where, ": form '", form, "' is protected in project_settings.json; the toolkit will not change it.")
    }
  }

  for (k in seq_along(ops)) {
    op <- ops[[k]]
    where <- paste0("operation ", k, " (", rc_or(op$op, "?"), ")")
    if (is.null(op$op) || !op$op %in% RC_SPEC_OPS) {
      rc_stop("Operation ", k, ": \"op\" must be one of ", paste(RC_SPEC_OPS, collapse = ", "), ".")
    }

    if (op$op == "add_form") {
      if (is.null(op$form_name)) rc_stop(where, ": needs form_name.")
      if (op$form_name %in% dd$form_name) rc_stop(where, ": form '", op$form_name, "' already exists.")
      new <- rc_spec_fields_df(op$fields, op$form_name, where)
      rc_check_new_names(dd, new, where)
      after <- rc_or(op$after_form, "END")
      if (identical(after, "END")) {
        idx <- nrow(dd)
      } else {
        if (!after %in% dd$form_name) rc_stop(where, ": after_form '", after, "' not found.")
        idx <- max(which(dd$form_name == after))
      }
      dd <- rc_insert_rows(dd, new, idx)
      log <- c(log, sprintf("add_form %s (%d fields)", op$form_name, nrow(new)))

    } else if (op$op == "add_fields") {
      fm <- op$form_name
      if (is.null(fm) || !fm %in% dd$form_name) rc_stop(where, ": form_name must be an existing form.")
      guard(fm, where)
      new <- rc_spec_fields_df(op$fields, fm, where)
      rc_check_new_names(dd, new, where)
      rows_f <- which(dd$form_name == fm)
      after <- rc_or(op$after_field, "END_OF_FORM")
      if (identical(after, "END_OF_FORM")) {
        idx <- max(rows_f)
      } else if (identical(after, "START_OF_FORM")) {
        if (min(rows_f) == 1L) rc_stop(where, ": cannot insert before the record ID field.")
        idx <- min(rows_f) - 1L
      } else {
        j <- match(after, dd$field_name)
        if (is.na(j) || dd$form_name[j] != fm) rc_stop(where, ": after_field '", after, "' is not in form '", fm, "'.")
        idx <- j
      }
      dd <- rc_insert_rows(dd, new, idx)
      log <- c(log, sprintf("add_fields to %s (%d fields)", fm, nrow(new)))

    } else if (op$op == "update_field") {
      f <- op$field_name
      j <- match(f, dd$field_name)
      if (is.null(f) || is.na(j)) rc_stop(where, ": field '", rc_or(f, ""), "' not found.")
      guard(dd$form_name[j], where)
      set <- op$set
      if (!is.list(set) || length(set) == 0) rc_stop(where, ": needs a non-empty \"set\" object.")
      bad <- setdiff(names(set), setdiff(names(RC_SPEC_KEYS), "field_name"))
      if (length(bad) > 0) {
        rc_stop(where, ": cannot set ", paste(bad, collapse = ", "),
                ". Renaming fields is not supported (it breaks existing data); use move_field to change form.")
      }
      if (length(intersect(names(set), c("choices", "calculation", "slider_labels"))) > 1) {
        rc_stop(where, ": use only one of choices, calculation, slider_labels.")
      }
      for (key in names(set)) {
        dd[j, RC_SPEC_KEYS[[key]]] <- rc_spec_value(key, set[[key]], paste0(where, " (", f, ")"))
      }
      log <- c(log, sprintf("update_field %s (%s)", f, paste(names(set), collapse = ", ")))

    } else if (op$op == "delete_field") {
      f <- op$field_name
      j <- match(f, dd$field_name)
      if (is.null(f) || is.na(j)) rc_stop(where, ": field '", rc_or(f, ""), "' not found.")
      if (j == 1L) rc_stop(where, ": the record ID field cannot be deleted.")
      guard(dd$form_name[j], where)
      fm <- dd$form_name[j]
      if (sum(dd$form_name == fm) == 1L) rc_stop(where, ": '", f, "' is the only field in form '", fm, "'; deleting forms is done by hand.")
      dd <- dd[-j, , drop = FALSE]
      log <- c(log, sprintf("delete_field %s", f))

    } else if (op$op == "move_field") {
      f <- op$field_name
      j <- match(f, dd$field_name)
      if (is.null(f) || is.na(j)) rc_stop(where, ": field '", rc_or(f, ""), "' not found.")
      if (j == 1L) rc_stop(where, ": the record ID field cannot be moved.")
      guard(dd$form_name[j], where)
      after <- op$after_field
      if (is.null(after) || !after %in% dd$field_name || identical(after, f)) {
        rc_stop(where, ": after_field must be another existing field.")
      }
      target_form <- form_of(after)
      guard(target_form, where)
      row <- dd[j, , drop = FALSE]
      if (sum(dd$form_name == row$form_name) == 1L) rc_stop(where, ": moving '", f, "' would leave its form empty.")
      row$form_name <- target_form
      dd <- dd[-j, , drop = FALSE]
      dd <- rc_insert_rows(dd, row, match(after, dd$field_name))
      log <- c(log, sprintf("move_field %s after %s", f, after))
    }
  }
  rownames(dd) <- NULL
  list(dd = dd, log = log)
}

# rc_path_in_drafts() is in rc_lib.R
