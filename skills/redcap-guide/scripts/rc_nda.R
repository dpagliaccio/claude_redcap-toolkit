# rc_nda.R
# Cross-check harmonization/nda_mapping.csv against NDA data structure
# definition files (downloaded by a person from the NDA Data Dictionary into
# harmonization/nda/) and against the REDCap dictionary.
#
# nda_mapping.csv columns:
#   redcap_field, nda_structure, nda_element, status, transform, reason,
#   decided_by, decided_on
# status: mapped | override | new_element | no_match | not_submitted
#   mapped        REDCap field matches an NDA element (transform says how, if needed)
#   override      a person chose to keep the REDCap format; reason required
#   new_element   element must be requested from NDA; reason required
#   no_match      no NDA structure or element fits; reason required
#   not_submitted field is not sent to NDA

RC_NDA_STATUS <- c("mapped", "override", "new_element", "no_match", "not_submitted")

rc_read_nda_mapping <- function(path) {
  df <- rc_read_csv(path)
  names(df) <- rc_norm_header(names(df))
  need <- c("redcap_field", "nda_structure", "nda_element", "status")
  miss <- setdiff(need, names(df))
  if (length(miss) > 0) rc_stop("nda_mapping.csv is missing column(s): ", paste(miss, collapse = ", "))
  for (cl in c("transform", "reason")) if (!cl %in% names(df)) df[[cl]] <- ""
  df$.row <- seq_len(nrow(df)) + 1L
  df
}

rc_read_nda_defs <- function(dir) {
  out <- list()
  if (is.null(dir) || !dir.exists(dir)) return(out)
  files <- list.files(dir, pattern = "\\.csv$", full.names = TRUE, ignore.case = TRUE)
  for (p in files) {
    d <- rc_read_csv(p)
    h <- tolower(gsub("[^A-Za-z]", "", names(d)))
    if (!"elementname" %in% h) next
    names(d) <- h
    for (cl in c("required", "valuerange", "aliases")) if (!cl %in% names(d)) d[[cl]] <- ""
    s <- tolower(sub("(_definitions)?\\.csv$", "", basename(p), ignore.case = TRUE))
    out[[s]] <- d
  }
  out
}

rc_nda_bad_codes <- function(codes, vr) {
  if (rc_blank(vr) || length(codes) == 0) return(character(0))
  parts <- trimws(strsplit(vr, ";", fixed = TRUE)[[1]])
  parts <- parts[nzchar(parts)]
  ok <- vapply(codes, function(cd) {
    any(vapply(parts, function(p) {
      if (grepl("::", p, fixed = TRUE)) {
        lim <- suppressWarnings(as.numeric(trimws(strsplit(p, "::", fixed = TRUE)[[1]])))
        x <- suppressWarnings(as.numeric(cd))
        length(lim) == 2 && !any(is.na(lim)) && !is.na(x) && x >= lim[1] && x <= lim[2]
      } else {
        identical(tolower(p), tolower(cd))
      }
    }, logical(1)))
  }, logical(1))
  codes[!ok]
}

rc_check_nda <- function(map, defs, dd) {
  fnd <- rc_findings()
  add <- fnd$add
  fn <- dd$field_name
  ft <- dd$field_type
  if (length(defs) == 0) {
    fnd$skip("NDA element names, required elements and value ranges (no definition files in harmonization/nda/)")
  }
  used_structures <- character(0)
  mapped_elements <- list()
  for (k in seq_len(nrow(map))) {
    r <- map$.row[k]
    f <- trimws(map$redcap_field[k])
    st <- tolower(trimws(map$status[k]))
    s <- tolower(trimws(map$nda_structure[k]))
    el <- trimws(map$nda_element[k])
    if (!st %in% RC_NDA_STATUS) {
      add("critical", "NDA-STATUS", r, f, paste0("status must be one of: ", paste(RC_NDA_STATUS, collapse = ", "), "."))
      next
    }
    if (!nzchar(f)) {
      add("critical", "NDA-FIELD-UNKNOWN", r, "", "redcap_field is blank.")
      next
    }
    cb_col <- FALSE
    if (!f %in% fn) {
      cb_base <- sub("___.*$", "", f)
      if (cb_base != f && cb_base %in% fn && ft[match(cb_base, fn)] == "checkbox") {
        f <- cb_base
        cb_col <- TRUE
      }
    }
    if (!f %in% fn) {
      sev <- if (st == "not_submitted") "warning" else "critical"
      add(sev, "NDA-FIELD-UNKNOWN", r, f, "This REDCap field is not in the dictionary.")
      next
    }
    if (st %in% c("override", "new_element", "no_match") && rc_blank(map$reason[k])) {
      add("warning", "NDA-REASON", r, f, paste0("status '", st, "' needs a reason (who decided and why)."))
    }
    if (st != "mapped") next
    if (!nzchar(s) || !nzchar(el)) {
      add("critical", "NDA-ELEMENT-UNKNOWN", r, f, "Mapped rows need nda_structure and nda_element.")
      next
    }
    used_structures <- unique(c(used_structures, s))
    mapped_elements[[s]] <- unique(c(mapped_elements[[s]], tolower(el)))
    d <- defs[[s]]
    if (is.null(d)) {
      if (length(defs) > 0) {
        add("warning", "NDA-NO-DEFINITION", r, f, paste0("No definitions file for structure '", s, "' in harmonization/nda/; element not checked."))
      }
      next
    }
    names_ok <- tolower(trimws(d$elementname))
    alias_ok <- tolower(trimws(unlist(strsplit(d$aliases, "[,;]"))))
    if (!tolower(el) %in% c(names_ok, alias_ok)) {
      add("critical", "NDA-ELEMENT-UNKNOWN", r, f, paste0("'", el, "' is not an element (or alias) of ", s, "."))
      next
    }
    i <- match(f, fn)
    if (cb_col) {
      codes <- c("0", "1")
    } else if (ft[i] %in% RC_CHOICE_TYPES) {
      codes <- rc_parse_choices(dd$select_choices_or_calculations[i])$code
    } else if (ft[i] %in% c("yesno", "truefalse")) {
      codes <- c("0", "1")
    } else {
      codes <- character(0)
    }
    if (length(codes) > 0 && rc_blank(map$transform[k])) {
      m <- match(tolower(el), names_ok)
      if (!is.na(m)) {
        bad <- rc_nda_bad_codes(codes, d$valuerange[m])
        if (length(bad) > 0) {
          add("warning", "NDA-VALUE-RANGE", r, f, paste0("REDCap code(s) ", paste(bad, collapse = ", "), " are outside the NDA value range '", d$valuerange[m], "'. Add a transform or mark the row override with a reason."))
        }
      }
    }
  }
  for (s in intersect(used_structures, names(defs))) {
    d <- defs[[s]]
    req <- tolower(trimws(d$elementname[tolower(trimws(d$required)) == "required"]))
    miss <- setdiff(req, mapped_elements[[s]])
    if (length(miss) > 0) {
      add("warning", "NDA-REQUIRED-MISSING", NA, s, paste0("Required element(s) not mapped: ", paste(miss, collapse = ", "), ". Some (e.g. subjectkey, interview_age) usually come from GUID and visit data at submission; confirm where each comes from."))
    }
  }
  # fields on mapped forms that have no mapping row
  map_fields <- trimws(map$redcap_field)
  map_fields <- ifelse(map_fields %in% fn, map_fields, sub("___.*$", "", map_fields))
  mapped_fields <- intersect(map_fields, fn)
  forms_in_scope <- unique(dd$form_name[match(mapped_fields, fn)])
  for (frm in forms_in_scope) {
    on_form <- fn[dd$form_name == frm & !(ft %in% c("descriptive"))]
    none <- setdiff(on_form, map_fields)
    if (length(none) > 0) {
      add("suggestion", "NDA-UNMAPPED", NA, frm, paste0(length(none), " field(s) on this form have no mapping row: ",
                                                       paste(utils::head(none, 10), collapse = ", "),
                                                       if (length(none) > 10) ", ..." else "",
                                                       ". Add rows (use not_submitted if they are not sent)."))
    }
  }
  fnd
}
