# rc_xml.R - read a REDCap Project XML file: the "metadata only" XML download
# (Project Setup > Other Functionality). Base R only.
#
# The toolkit reads metadata only. A file that holds record data (<ClinicalData>
# and related elements) is refused before anything else is read from it.
#
# What is read: server version, record ID field, project options (the simple
# elements in <GlobalVariables>), missing data codes, events and arms, the
# instrument-event mapping, repeating instruments and events, form display
# logic, surveys (with their settings), e-Consent, alerts, reports, record
# dashboards, PDF snapshots and user roles, and every place outside the data
# dictionary that refers to fields (logic, piping, field settings).

RC_XML_DATA_TAGS <- c("<ClinicalData", "<SubjectData", "<StudyEventData", "<FormData",
                      "<ItemGroupData", "<ItemData")

# Attributes that change on their own (send logs, internal IDs) and are ignored
# when two XML files are compared.
# (email_failed is not one of them: it is the alert's "Email to send email-failure errors" setting.)
RC_XML_VOLATILE <- c("ID", "hash", "short_url", "email_timestamp_sent", "email_sent")

# Text in GlobalVariables that is free text, not a setting.
RC_XML_LONG_OPTIONS <- c("ProjectNotes", "StudyDescription", "ProtectedEmailModeCustomText",
                         "SurveyAuthCustomMessage", "PurposeOther")

# ---------------------------------------------------------------------------
# Low-level helpers
# ---------------------------------------------------------------------------

rc_xml_decode_numeric <- function(x) {
  for (pat in c("&#[0-9]+;", "&#[xX][0-9A-Fa-f]+;")) {
    m <- gregexpr(pat, x, perl = TRUE)
    if (all(vapply(m, function(z) z[1] == -1, logical(1)))) next
    regmatches(x, m) <- lapply(regmatches(x, m), function(ent) {
      if (length(ent) == 0) return(character(0))
      hex <- grepl("^&#[xX]", ent)
      num <- ifelse(hex, strtoi(sub("^&#[xX]([0-9A-Fa-f]+);$", "\\1", ent), 16L),
                    suppressWarnings(as.integer(sub("^&#([0-9]+);$", "\\1", ent))))
      vapply(num, function(k) if (is.na(k) || k <= 0) "" else intToUtf8(k), character(1))
    })
  }
  x
}

rc_xml_unescape <- function(x) {
  if (length(x) == 0) return(x)
  x <- rc_xml_decode_numeric(x)
  x <- gsub("&lt;", "<", x, fixed = TRUE)
  x <- gsub("&gt;", ">", x, fixed = TRUE)
  x <- gsub("&quot;", "\"", x, fixed = TRUE)
  x <- gsub("&apos;", "'", x, fixed = TRUE)
  gsub("&amp;", "&", x, fixed = TRUE)
}

RC_XML_ATTR <- "[A-Za-z_][A-Za-z0-9_.:-]*\\s*=\\s*(?:\"[^\"]*\"|'[^']*')"

# Named character vector of an element's attributes ("redcap:" prefix dropped).
rc_xml_attrs <- function(tag) {
  m <- gregexpr(paste0("([A-Za-z_][A-Za-z0-9_.:-]*)\\s*=\\s*(\"[^\"]*\"|'[^']*')"), tag, perl = TRUE)
  a <- regmatches(tag, m)[[1]]
  if (length(a) == 0) return(stats::setNames(character(0), character(0)))
  key <- sub("(?s)\\s*=.*$", "", a, perl = TRUE)
  val <- sub("(?s)^[^=]*=\\s*[\"']", "", a, perl = TRUE)
  val <- sub("(?s)[\"']$", "", val, perl = TRUE)
  stats::setNames(rc_xml_unescape(val), sub("^redcap:", "", key))
}

# Attributes of every start tag <name ...> or <name .../> in txt.
rc_xml_tags <- function(txt, name) {
  pat <- paste0("<", name, "((?:\\s+", RC_XML_ATTR, ")*)\\s*/?>")
  m <- gregexpr(pat, txt, perl = TRUE)[[1]]
  if (m[1] == -1) return(list())
  lapply(regmatches(txt, list(m))[[1]], rc_xml_attrs)
}

# Elements with content: list of list(attrs, inner).
rc_xml_blocks <- function(txt, name) {
  pat <- paste0("(?s)<", name, "((?:\\s+", RC_XML_ATTR, ")*)\\s*(?:/>|>(.*?)</", name, ">)")
  m <- gregexpr(pat, txt, perl = TRUE)[[1]]
  if (m[1] == -1) return(list())
  lapply(regmatches(txt, list(m))[[1]], function(b) {
    start <- regmatches(b, regexpr(paste0("^<", name, "((?:\\s+", RC_XML_ATTR, ")*)"), b, perl = TRUE))
    inner <- sub(paste0("(?s)^<", name, "((?:\\s+", RC_XML_ATTR, ")*)\\s*(?:/>|>)"), "", b, perl = TRUE)
    inner <- sub(paste0("</", name, ">$"), "", inner)
    list(attrs = rc_xml_attrs(start), inner = inner)
  })
}

# Value of attribute k, "" when missing.
rc_av <- function(a, k) {
  v <- a[k]
  if (length(v) == 0 || is.na(v)) "" else unname(v)
}

rc_df <- function(cols, rows) {
  if (length(rows) == 0) {
    d <- as.data.frame(stats::setNames(replicate(length(cols), character(0), simplify = FALSE), cols),
                       stringsAsFactors = FALSE)
    return(d)
  }
  d <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(d) <- cols
  rownames(d) <- NULL
  d
}

# ---------------------------------------------------------------------------
# Reading
# ---------------------------------------------------------------------------

rc_read_project_xml <- function(path) {
  rc_refuse_data_file(path)
  if (!file.exists(path)) rc_stop("File not found: ", path, " (current folder: ", getwd(), ")")
  txt <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  txt <- rc_strip_bom(txt)
  rc_parse_project_xml(txt, basename(path))
}

rc_parse_project_xml <- function(txt, source = "Project XML") {
  # refuse record data first, before anything else is read
  hit <- RC_XML_DATA_TAGS[vapply(RC_XML_DATA_TAGS, function(t) grepl(t, txt, fixed = TRUE), logical(1))]
  if (length(hit) > 0) {
    rc_stop("'", source, "' contains record data (", hit[1], "> elements). Use the metadata-only ",
            "Project XML download instead; the toolkit does not read participant data. ",
            "Delete this file from the workspace.")
  }
  if (!grepl("<ODM", txt, fixed = TRUE) || !grepl("xmlns:redcap", txt, fixed = TRUE)) {
    rc_stop("'", source, "' is not a REDCap Project XML file (no <ODM> element with the redcap namespace).")
  }
  odm <- rc_xml_tags(txt, "ODM")
  odm <- if (length(odm) > 0) odm[[1]] else character(0)
  mdv <- rc_xml_tags(txt, "MetaDataVersion")
  mdv <- if (length(mdv) > 0) mdv[[1]] else character(0)

  g1 <- regexpr("<GlobalVariables>", txt, fixed = TRUE)
  g2 <- regexpr("</GlobalVariables>", txt, fixed = TRUE)
  gv <- if (g1 > 0 && g2 > g1) substr(txt, g1, g2 + attr(g2, "match.length") - 1L) else ""

  # simple elements in GlobalVariables: <redcap:Name>value</redcap:Name> or <redcap:Name/>
  opt_m <- regmatches(gv, gregexpr("<(?:redcap:)?([A-Za-z][A-Za-z0-9]*)>([^<]*)</(?:redcap:)?\\1>|<(?:redcap:)?([A-Za-z][A-Za-z0-9]*)/>",
                                   gv, perl = TRUE))[[1]]
  opt_name <- character(0)
  opt_val <- character(0)
  for (s in opt_m) {
    if (grepl("/>$", s)) {
      opt_name <- c(opt_name, sub("^<(?:redcap:)?([A-Za-z][A-Za-z0-9]*)/>$", "\\1", s, perl = TRUE))
      opt_val <- c(opt_val, "")
    } else {
      opt_name <- c(opt_name, sub("(?s)^<(?:redcap:)?([A-Za-z][A-Za-z0-9]*)>.*$", "\\1", s, perl = TRUE))
      opt_val <- c(opt_val, rc_xml_unescape(sub("(?s)^<[^>]+>(.*)</[^>]+>$", "\\1", s, perl = TRUE)))
    }
  }
  # elements that hold other elements (e.g. an empty <redcap:AlertsGroup>) are not settings
  keep <- !grepl("Group$", opt_name) &
    !opt_name %in% c("RepeatingInstrumentsAndEvents", "RepeatingInstruments", "RepeatingEvents")
  opt_name <- opt_name[keep]
  opt_val <- opt_val[keep]
  options <- tapply(opt_val, factor(opt_name, levels = unique(opt_name)),
                    function(v) paste(v[nzchar(v)], collapse = ", "))
  options <- stats::setNames(as.character(options), names(options))

  mdc_txt <- rc_av(options, "MissingDataCodes")
  missing_codes <- if (nzchar(mdc_txt)) rc_missing_codes(trimws(strsplit(mdc_txt, "\r?\n")[[1]])) else character(0)
  missing_codes <- missing_codes[nzchar(missing_codes)]

  # forms
  forms <- rc_df(c("form_name", "label"), lapply(rc_xml_tags(txt, "FormDef"), function(a) {
    fnm <- rc_av(a, "FormName")
    if (!nzchar(fnm)) fnm <- sub("^Form\\.", "", rc_av(a, "OID"))
    c(fnm, rc_av(a, "Name"))
  }))

  # events, arms, mapping
  ev_rows <- list()
  map_rows <- list()
  for (b in rc_xml_blocks(txt, "StudyEventDef")) {
    a <- b$attrs
    uen <- rc_av(a, "UniqueEventName")
    if (!nzchar(uen)) uen <- sub("^Event\\.", "", rc_av(a, "OID"))
    arm <- rc_av(a, "ArmNum")
    ev_rows[[length(ev_rows) + 1L]] <- c(rc_av(a, "EventName"), arm, uen, rc_av(a, "CustomEventLabel"),
                                         rc_av(a, "DayOffset"), rc_av(a, "OffsetMin"), rc_av(a, "OffsetMax"),
                                         rc_av(a, "ArmName"))
    for (fr in rc_xml_tags(b$inner, "FormRef")) {
      fnm <- rc_av(fr, "FormName")
      if (!nzchar(fnm)) fnm <- sub("^Form\\.", "", rc_av(fr, "FormOID"))
      map_rows[[length(map_rows) + 1L]] <- c(arm, uen, fnm)
    }
  }
  events <- rc_df(c("event_name", "arm_num", "unique_event_name", "custom_event_label",
                    "day_offset", "offset_min", "offset_max", "arm_name"), ev_rows)
  mapping <- rc_df(c("arm_num", "unique_event_name", "form"), map_rows)

  # repeating instruments and events (same columns as REDCap's API export)
  rep_rows <- list()
  for (a in rc_xml_tags(txt, "redcap:RepeatingInstrument")) {
    rep_rows[[length(rep_rows) + 1L]] <- c(rc_av(a, "UniqueEventName"), rc_av(a, "RepeatInstrument"), rc_av(a, "CustomLabel"))
  }
  for (a in rc_xml_tags(txt, "redcap:RepeatingEvent")) {
    rep_rows[[length(rep_rows) + 1L]] <- c(rc_av(a, "UniqueEventName"), "", "")
  }
  repeating <- rc_df(c("event_name", "form_name", "custom_form_label"), rep_rows)

  # form display logic, in the toolkit's CSV layout (one row per form/event)
  yn <- function(v) if (v %in% c("1", "y", "Y")) "y" else "n"
  fdl_rows <- list()
  k <- 0L
  for (a in rc_xml_tags(txt, "redcap:FormDisplayLogicConditions")) {
    k <- k + 1L
    pairs <- trimws(strsplit(rc_av(a, "forms_events"), ",", fixed = TRUE)[[1]])
    pairs <- pairs[nzchar(pairs)]
    for (p in pairs) {
      ev <- if (grepl(":", p, fixed = TRUE)) sub(":.*$", "", p) else ""
      fm <- sub("^[^:]*:", "", p)
      fdl_rows[[length(fdl_rows) + 1L]] <- c(fm, ev, rc_av(a, "control_condition"),
                                             yn(rc_av(a, "apply_to_data_entry")),
                                             yn(rc_av(a, "apply_to_survey")),
                                             yn(rc_av(a, "apply_to_mycap")), as.character(k))
    }
  }
  fdl <- rc_df(c("form_name", "event_name", "control_condition", "apply_to_data_entry",
                 "apply_to_survey_autocontinue", "apply_to_mycap_tasks", "condition_number"), fdl_rows)
  n_fdl_conditions <- k

  surveys <- rc_xml_tags(txt, "redcap:Surveys")
  names(surveys) <- vapply(surveys, rc_av, character(1), k = "form_name")
  econsent <- rc_xml_tags(txt, "redcap:Econsent")
  alerts <- rc_xml_tags(txt, "redcap:Alerts")
  reports <- rc_xml_tags(txt, "redcap:Reports")
  dashboards <- rc_xml_tags(txt, "redcap:RecordDashboards")
  snapshots <- rc_xml_tags(txt, "redcap:PdfSnapshots")
  roles <- rc_xml_tags(txt, "redcap:UserRoles")
  roles2 <- rc_xml_tags(txt, "redcap:UserRoles2")   # a second list of the same roles in newer exports
  attachments <- rc_xml_attachments(txt)

  out <- list(source = source,
              version = rc_av(odm, "SourceSystemVersion"),
              record_id_field = rc_av(mdv, "RecordIdField"),
              options = options, missing_codes = missing_codes,
              forms = forms, events = events, mapping = mapping, repeating = repeating,
              fdl = fdl, n_fdl_conditions = n_fdl_conditions,
              surveys = surveys, econsent = econsent, alerts = alerts, reports = reports,
              dashboards = dashboards, snapshots = snapshots, roles = roles, roles2 = roles2,
              attachments = attachments, title = rc_av(options, "StudyName"))
  out$refs <- rc_xml_refs(out)
  out
}

# Cheap content checksum (base R, no packages) for comparing attachments.
rc_checksum <- function(s) {
  v <- utf8ToInt(enc2utf8(s))
  if (length(v) == 0 || anyNA(v)) return(sprintf("len%d", nchar(s, type = "bytes")))
  k <- seq_along(v) %% 65521 + 1
  sprintf("%08x", as.integer(sum((v * k) %% 2147483647) %% 2147483647))
}

# Files embedded in the XML (survey logos, email attachments and the like):
# elements whose name ends in "Attachment" and that carry an ID. REDCap gives
# each one a new ID on every export, so drift checks compare the content
# (name, type, size, checksum) instead of the ID. Returns a named character
# vector: ID -> content signature.
rc_xml_attachments <- function(txt) {
  if (!grepl("Attachment", txt, fixed = TRUE)) return(stats::setNames(character(0), character(0)))
  # element names ending in "Attachment" (not the ...AttachmentGroup containers)
  pat <- paste0("(?s)<(redcap:[A-Za-z0-9]*Attachment)((?:\\s+", RC_XML_ATTR, ")*)\\s*(?:/>|>(.*?)</\\1>)")
  m <- gregexpr(pat, txt, perl = TRUE)[[1]]
  if (m[1] == -1) return(stats::setNames(character(0), character(0)))
  ids <- character(0)
  sigs <- character(0)
  for (b in regmatches(txt, list(m))[[1]]) {
    start <- regmatches(b, regexpr(paste0("^<redcap:[A-Za-z0-9]*((?:\\s+", RC_XML_ATTR, ")*)"), b, perl = TRUE))
    a <- rc_xml_attrs(start)
    idk <- names(a)[tolower(names(a)) %in% c("id", "doc_id", "docid", "attachment_id")]
    if (length(idk) == 0 || !nzchar(a[[idk[1]]])) next
    body <- sub("(?s)^<[^>]*>", "", b, perl = TRUE)
    body <- sub("(?s)</[^>]*>$", "", body, perl = TRUE)
    body <- gsub("^\\s*<!\\[CDATA\\[|\\]\\]>\\s*$", "", body, perl = TRUE)
    body <- gsub("\\s+", "", body, perl = TRUE)
    nm <- rc_av(a, "DocName")
    ids <- c(ids, a[[idk[1]]])
    sigs <- c(sigs, sprintf("%s (%s, %d characters, checksum %s)", if (nzchar(nm)) nm else "file",
                            rc_av(a, "MimeType"), nchar(body), rc_checksum(body)))
  }
  stats::setNames(sigs, ids)
}

# Is the project longitudinal according to the XML? "yes", "no" or "unknown".
rc_xml_longitudinal <- function(x) {
  n_ev <- nrow(x$events)
  n_arm <- length(unique(x$events$arm_num))
  if (n_ev > 1 || n_arm > 1) return("yes")
  if (n_ev == 0) return("no")
  "unknown"
}

# Form display logic in the layout rc_read_fdl() returns, for checking.
rc_xml_fdl_for_check <- function(x) {
  f <- x$fdl
  if (nrow(f) == 0) return(NULL)
  if (!any(nzchar(f$event_name))) f$event_name <- NULL
  f$condition_number <- NULL
  f$.row <- rep(NA_integer_, nrow(f))
  attr(f, "source") <- "xml"
  f
}

# Every place outside the data dictionary that refers to fields.
# kind: logic (checked like branching logic), text (piping), field (a field
# name in a setting), forms (":form" or "event:form" pairs).
rc_xml_refs <- function(x) {
  rows <- list()
  add <- function(where, kind, text) {
    if (!is.null(text) && length(text) == 1 && !is.na(text) && nzchar(trimws(text))) {
      rows[[length(rows) + 1L]] <<- c(where, kind, text)
    }
  }
  for (a in x$alerts) {
    # email_deleted is not used to skip alerts: in a 17.6.10 export it was 1 on alerts that were still sending
    lab <- rc_av(a, "alert_title")
    if (!nzchar(lab)) lab <- paste0("#", rc_av(a, "alert_number"))
    w <- paste0("Alert '", lab, "'")
    add(paste0(w, " condition"), "logic", rc_av(a, "alert_condition"))
    for (k in c("email_subject", "alert_message", "email_to", "email_cc", "email_bcc", "phone_number_to")) {
      add(paste0(w, " ", k), "text", rc_av(a, k))
    }
    for (k in c("cron_send_email_on_field", "email_attachment_variable")) add(paste0(w, " ", k), "field", rc_av(a, k))
  }
  for (a in x$surveys) {
    w <- paste0("Survey settings for ", rc_av(a, "form_name"))
    for (k in c("end_survey_redirect_next_survey_logic", "survey_btn_hide_submit_logic")) add(paste0(w, " ", k), "logic", rc_av(a, k))
    for (k in c("title", "instructions", "acknowledgement", "offline_instructions", "stop_action_acknowledgement",
                "confirmation_email_subject", "confirmation_email_content", "end_survey_redirect_url",
                "response_limit_custom_text")) add(paste0(w, " ", k), "text", rc_av(a, k))
    for (k in c("email_participant_field", "pdf_save_to_field", "pdf_econsent_firstname_field",
                "pdf_econsent_lastname_field", "pdf_econsent_dob_field")) add(paste0(w, " ", k), "field", rc_av(a, k))
  }
  for (a in x$reports) {
    w <- paste0("Report '", rc_av(a, "title"), "'")
    for (k in c("advanced_logic", "limiter_logic")) add(paste0(w, " ", k), "logic", rc_av(a, k))
    add(paste0(w, " fields"), "field", rc_av(a, "redcap_reports_fields"))
  }
  for (a in x$dashboards) {
    w <- paste0("Record dashboard '", rc_av(a, "title"), "'")
    add(paste0(w, " filter_logic"), "logic", rc_av(a, "filter_logic"))
    add(paste0(w, " sort_field_name"), "field", rc_av(a, "sort_field_name"))
    add(paste0(w, " forms"), "forms", rc_av(a, "selected_forms_events"))
  }
  for (a in x$snapshots) {
    w <- paste0("PDF snapshot '", rc_av(a, "name"), "'")
    add(paste0(w, " trigger_logic"), "logic", rc_av(a, "trigger_logic"))
    add(paste0(w, " pdf_save_to_field"), "field", rc_av(a, "pdf_save_to_field"))
    add(paste0(w, " forms"), "forms", rc_av(a, "selected_forms_events"))
  }
  for (a in x$econsent) {
    w <- paste0("e-Consent settings for ", rc_av(a, "survey_id"))
    for (k in c("firstname_field", "lastname_field", "dob_field", "consent_form_location_field")) add(paste0(w, " ", k), "field", rc_av(a, k))
  }
  add("Project custom record label", "text", rc_av(x$options, "CustomRecordLabel"))
  for (k in c("OrderRecordsByField", "SecondaryUniqueField", "SurveyInvitationEmailField")) {
    add(paste0("Project setting ", k), "field", rc_av(x$options, k))
  }
  for (k in grep("^SurveyAuthField[0-9]*$", names(x$options), value = TRUE)) {
    add(paste0("Project setting ", k), "field", rc_av(x$options, k))
  }
  rc_df(c("where", "kind", "text"), rows)
}

# Field names in a "field" setting: "[cv_date]", "a,b,c" or "a b".
rc_xml_field_names <- function(s) {
  if (grepl("[", s, fixed = TRUE)) return(rc_parse_refs(s)$fields)
  v <- trimws(strsplit(s, "[,[:space:]]+")[[1]])
  # REDCap's own export columns (redcap_event_name and the like) are not dictionary fields
  v[nzchar(v) & !startsWith(v, "redcap_")]
}

# Form names in ":form,event:form" lists.
rc_xml_form_names <- function(s) {
  v <- trimws(strsplit(s, ",", fixed = TRUE)[[1]])
  v <- v[nzchar(v)]
  unique(sub("^[^:]*:", "", v))
}

# ---------------------------------------------------------------------------
# Checks against project_settings.json and a dictionary
# ---------------------------------------------------------------------------

rc_check_xml <- function(x, project = NULL, dd = NULL) {
  fnd <- rc_findings()
  add <- fnd$add
  if (nzchar(x$version)) {
    nf <- rc_find_names_file(x$version)
    if (nzchar(attr(nf, "note"))) {
      nv <- sub("^redcap_names_v([0-9.]+)\\.json$", "\\1", basename(nf))
      add("warning", "XML-NAMES-VERSION", NA, "references",
          paste0("The server runs REDCap ", x$version, ", but the toolkit's lists of action tags, smart variables and special functions are for v", nv,
                 ". Checks may miss new names or flag valid ones. Refresh the lists from the server's help pages (references/updating_references.md)."))
    }
  }
  if (!is.null(project)) {
    pv <- rc_or(project$redcap_version, "")
    if (nzchar(x$version) && nzchar(pv) && !identical(pv, x$version)) {
      add("warning", "XML-VERSION", NA, "redcap_version",
          paste0("project_settings.json says REDCap ", pv, "; the XML was exported from REDCap ", x$version,
                 ". If the server was upgraded, update redcap_version and refresh the name lists (updating_references.md)."))
    }
    lg <- rc_xml_longitudinal(x)
    if (identical(project$longitudinal, "no") && lg == "yes") {
      add("warning", "XML-LONGITUDINAL", NA, "longitudinal", sprintf("project_settings.json says the project is classic, but the XML has %d events.", nrow(x$events)))
    } else if (identical(project$longitudinal, "yes") && lg == "no") {
      add("warning", "XML-LONGITUDINAL", NA, "longitudinal", "project_settings.json says the project is longitudinal, but the XML lists no events.")
    } else if (project$longitudinal %in% c("", "undecided") && lg != "unknown") {
      add("suggestion", "XML-LONGITUDINAL", NA, "longitudinal", paste0("Set longitudinal to \"", lg, "\" in project_settings.json (from the XML)."))
    }
    act <- vapply(x$econsent, function(a) if (rc_av(a, "active") %in% c("1", "")) rc_av(a, "survey_id") else "", character(1))
    act <- unique(act[nzchar(act)])
    for (u in setdiff(act, project$econsent_forms)) {
      add("warning", "XML-ECONSENT", NA, u, "This form uses e-Consent in REDCap but is not listed in econsent_forms in project_settings.json; the e-Consent checks will miss it.")
    }
    for (u in setdiff(project$econsent_forms, act)) {
      add("warning", "XML-ECONSENT", NA, u, "Listed in econsent_forms in project_settings.json, but the XML has no active e-Consent setting for it.")
    }
    if (!setequal(project$missing_data_codes, x$missing_codes)) {
      add("warning", "XML-MISSING-CODES", NA, "missing_data_codes",
          paste0("Missing data codes differ. project_settings.json: ",
                 if (length(project$missing_data_codes) > 0) paste(project$missing_data_codes, collapse = ", ") else "none",
                 "; XML: ", if (length(x$missing_codes) > 0) paste(x$missing_codes, collapse = ", ") else "none", "."))
    }
  } else {
    fnd$skip("Comparison with project_settings.json (no --project given)")
  }
  if (!is.null(dd)) {
    dforms <- unique(trimws(dd$form_name))
    a <- setdiff(x$forms$form_name, dforms)
    b <- setdiff(dforms, x$forms$form_name)
    if (length(a) + length(b) > 0) {
      add("warning", "XML-DICT", NA, "",
          paste0("The XML and the dictionary list different forms",
                 if (length(a) > 0) paste0("; only in the XML: ", paste(utils::head(a, 10), collapse = ", ")) else "",
                 if (length(b) > 0) paste0("; only in the dictionary: ", paste(utils::head(b, 10), collapse = ", ")) else "",
                 ". Download both files at the same time so checks use one consistent state."))
    }
  }
  fnd
}

# ---------------------------------------------------------------------------
# Comparing two XML files (drift check)
# ---------------------------------------------------------------------------

rc_short_val <- function(v) {
  if (!nzchar(v)) return("(blank)")
  if (nchar(v) > 50 || grepl("\n", v, fixed = TRUE)) return(NA_character_)
  paste0("'", v, "'")
}

# Attributes that differ between two named vectors (volatile ones ignored).
# att_new / att_old: attachment ID -> content signature for each file. An
# attribute that holds a file (name with logo, attach, file, doc, image or pdf)
# and whose old and new values are both attachment IDs counts as changed only
# when the attachment's content changed.
rc_attr_changes <- function(new, old, att_new = character(0), att_old = character(0)) {
  keys <- setdiff(union(names(new), names(old)), RC_XML_VOLATILE)
  out <- character(0)
  for (k in keys) {
    a <- rc_av(old, k)
    b <- rc_av(new, k)
    if (identical(a, b)) next
    file_attr <- grepl("logo|attach|file|doc|image|img|pdf", k, ignore.case = TRUE)
    pa <- file_attr && nzchar(a) && a %in% names(att_old)
    pb <- file_attr && nzchar(b) && b %in% names(att_new)
    if (pa && pb) {
      if (identical(att_old[[a]], att_new[[b]])) next
      out <- c(out, paste0(k, " (attached file changed: ", att_old[[a]], " -> ", att_new[[b]], ")"))
      next
    }
    if (pa || pb) {
      sv <- function(v) {
        x <- rc_short_val(v)
        if (is.na(x)) "(text)" else x
      }
      out <- c(out, paste0(k, " (attached file: ", if (pa) att_old[[a]] else sv(a), " -> ", if (pb) att_new[[b]] else sv(b), ")"))
      next
    }
    sa <- rc_short_val(a)
    sb <- rc_short_val(b)
    out <- c(out, if (is.na(sa) || is.na(sb)) paste0(k, " (text changed)") else paste0(k, " ", sa, " -> ", sb))
  }
  out
}

rc_list_some <- function(x, n = 8L) {
  if (length(x) <= n) return(paste(x, collapse = ", "))
  paste0(paste(x[seq_len(n)], collapse = ", "), " and ", length(x) - n, " more")
}

rc_xml_drift <- function(new, old) {
  fnd <- rc_findings()
  add <- fnd$add
  if (!identical(new$version, old$version)) {
    fnd$note(paste0("REDCap version: ", old$version, " -> ", new$version, "."))
  }
  # project options
  for (k in setdiff(union(names(new$options), names(old$options)), "MissingDataCodes")) {
    a <- rc_av(old$options, k)
    b <- rc_av(new$options, k)
    if (identical(a, b)) next
    msg <- if (k %in% RC_XML_LONG_OPTIONS) " (text changed)" else {
      sa <- rc_short_val(a); sb <- rc_short_val(b)
      if (is.na(sa) || is.na(sb)) " (text changed)" else paste0(": ", sa, " -> ", sb)
    }
    add("warning", "XML-DRIFT-OPTION", NA, k, paste0("Project option ", k, " changed", msg, "."))
  }
  if (!setequal(new$missing_codes, old$missing_codes)) {
    add("warning", "XML-DRIFT-OPTION", NA, "MissingDataCodes",
        paste0("Missing data codes changed: ", paste(old$missing_codes, collapse = ", "), " -> ", paste(new$missing_codes, collapse = ", "), "."))
  }
  setdiff_msg <- function(check, label, a_new, a_old) {
    plus <- setdiff(a_new, a_old)
    minus <- setdiff(a_old, a_new)
    if (length(plus) > 0) add("warning", check, NA, "", paste0(label, " added: ", rc_list_some(plus), "."))
    if (length(minus) > 0) add("warning", check, NA, "", paste0(label, " removed: ", rc_list_some(minus), "."))
  }
  setdiff_msg("XML-DRIFT-FORM", "Forms", new$forms$form_name, old$forms$form_name)
  setdiff_msg("XML-DRIFT-EVENT", "Events", new$events$unique_event_name, old$events$unique_event_name)
  setdiff_msg("XML-DRIFT-EVENT", "Form-event assignments", paste(new$mapping$unique_event_name, new$mapping$form, sep = ":"),
              paste(old$mapping$unique_event_name, old$mapping$form, sep = ":"))
  rk <- function(r) ifelse(nzchar(r$form_name), paste0(r$event_name, ":", r$form_name), paste0(r$event_name, " (whole event)"))
  setdiff_msg("XML-DRIFT-REPEAT", "Repeating setup", rk(new$repeating), rk(old$repeating))
  fk <- function(f) paste0(f$event_name, ":", f$form_name, " [", f$control_condition, "] ", f$apply_to_data_entry,
                           f$apply_to_survey_autocontinue, f$apply_to_mycap_tasks, recycle0 = TRUE)
  fp <- setdiff(fk(new$fdl), fk(old$fdl))
  fm <- setdiff(fk(old$fdl), fk(new$fdl))
  if (length(fp) + length(fm) > 0) {
    chg <- unique(c(new$fdl$form_name[fk(new$fdl) %in% fp], old$fdl$form_name[fk(old$fdl) %in% fm]))
    add("warning", "XML-DRIFT-FDL", NA, "", paste0("Form display logic changed for: ", rc_list_some(chg), "."))
  }
  # keyed lists: surveys, e-Consent, alerts, reports, roles, dashboards, snapshots
  keyed <- function(check, label, a_new, a_old, keyf) {
    kn <- vapply(a_new, keyf, character(1))
    ko <- vapply(a_old, keyf, character(1))
    for (k in setdiff(kn, ko)) add("warning", check, NA, k, paste0(label, " added: ", k, "."))
    for (k in setdiff(ko, kn)) add("warning", check, NA, k, paste0(label, " removed: ", k, "."))
    for (k in intersect(kn, ko)) {
      ch <- rc_attr_changes(a_new[[match(k, kn)]], a_old[[match(k, ko)]], new$attachments, old$attachments)
      if (length(ch) > 0) add("warning", check, NA, k, paste0(label, " ", k, " changed: ", rc_list_some(ch, 12L), "."))
    }
  }
  keyed("XML-DRIFT-SURVEY", "Survey", new$surveys, old$surveys, function(a) rc_av(a, "form_name"))
  keyed("XML-DRIFT-ECONSENT", "e-Consent setting", new$econsent, old$econsent, function(a) rc_av(a, "survey_id"))
  akey <- function(a) {
    t <- rc_av(a, "alert_title")
    if (nzchar(t)) t else paste0("#", rc_av(a, "alert_number"))
  }
  keyed("XML-DRIFT-ALERT", "Alert", new$alerts, old$alerts, akey)
  keyed("XML-DRIFT-REPORT", "Report", new$reports, old$reports, function(a) {
    u <- rc_av(a, "unique_report_name")
    if (nzchar(u)) paste0(u, " (", rc_av(a, "title"), ")") else rc_av(a, "title")
  })
  rkey <- function(a) {
    u <- rc_av(a, "role_name")
    if (nzchar(u)) u else rc_av(a, "unique_role_name")
  }
  keyed("XML-DRIFT-ROLE", "User role", new$roles, old$roles, rkey)
  keyed("XML-DRIFT-ROLE", "User role (UserRoles2 list)", new$roles2, old$roles2, rkey)
  keyed("XML-DRIFT-DASHBOARD", "Record dashboard", new$dashboards, old$dashboards, function(a) rc_av(a, "title"))
  keyed("XML-DRIFT-PDF", "PDF snapshot", new$snapshots, old$snapshots, function(a) rc_av(a, "name"))
  if (length(fnd$get()$check) == 0) fnd$note("No differences between the two XML files in the parts the toolkit reads.")
  fnd$note("Each difference should match a CHANGELOG.md entry. Anything not logged is drift: find out who changed it and why, then log it or undo it.")
  fnd
}
