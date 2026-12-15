# rc_alerts.R - lab rule for alerts that email participants: a staff member
# in CC, and a staff address in "Email to send email-failure errors".
#
# Recipients are classified from the alert settings only (no data is read):
#   [field] or [event][field]   participant, unless the field is listed in
#                               project_settings.json staff_email_fields
#   [...participant...] smart variables   participant
#   other [...] smart variables unknown (reported, not guessed)
#   name@domain                 staff when the domain is in staff_email_domains
#                               (or when that list is empty); otherwise external

# One row per alert: id, title, type, to, cc, bcc, failed, deactivated, source.
rc_alerts_table <- function(rows) {
  cols <- c("id", "title", "type", "to", "cc", "bcc", "failed", "deactivated", "source")
  if (length(rows) == 0) {
    return(as.data.frame(stats::setNames(replicate(length(cols), character(0), simplify = FALSE), cols), stringsAsFactors = FALSE))
  }
  d <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
  names(d) <- cols
  d
}

rc_alerts_from_xml <- function(xml) {
  rc_alerts_table(lapply(xml$alerts, function(a) {
    c(paste0("#", rc_av(a, "alert_number")), rc_av(a, "alert_title"), toupper(rc_av(a, "alert_type")),
      rc_av(a, "email_to"), rc_av(a, "email_cc"), rc_av(a, "email_bcc"), rc_av(a, "email_failed"), "", "project XML")
  }))
}

# The Alerts & Notifications CSV download. Column names are matched loosely
# (case, "-" or "_"), since they may differ between REDCap versions.
rc_read_alerts_csv <- function(path) {
  df <- rc_read_csv(path)
  h <- gsub("-", "_", tolower(trimws(names(df))), fixed = TRUE)
  names(df) <- h
  if (!"email_to" %in% h) {
    rc_stop("'", basename(path), "' has no email-to column; it does not look like an Alerts & Notifications CSV. Columns found: ",
            paste(utils::head(h, 12), collapse = ", "))
  }
  col <- function(...) {
    k <- intersect(c(...), h)
    if (length(k) == 0) rep("", nrow(df)) else ifelse(is.na(df[[k[1]]]), "", as.character(df[[k[1]]]))
  }
  ids <- col("alert_unique_id", "alert_id", "alert_number")
  ids <- ifelse(nzchar(ids), ids, paste0("row ", seq_len(nrow(df)) + 1L))
  d <- rc_alerts_table(lapply(seq_len(nrow(df)), function(i) character(9)))
  if (nrow(df) == 0) return(d)
  d$id <- ids
  d$title <- col("alert_title")
  d$type <- toupper(col("alert_type"))
  d$to <- col("email_to")
  d$cc <- col("email_cc")
  d$bcc <- col("email_bcc")
  d$failed <- col("email_failed")
  d$deactivated <- toupper(col("alert_deactivated"))
  d$source <- basename(path)
  attr(d, "has_failed_column") <- "email_failed" %in% h
  d
}

# Recipients in one setting: data frame (token, name, kind).
rc_alert_recipients <- function(s, staff_fields = character(0), staff_domains = character(0)) {
  out <- data.frame(token = character(0), name = character(0), kind = character(0), stringsAsFactors = FALSE)
  if (rc_blank(s)) return(out)
  toks <- regmatches(s, gregexpr("(\\[[^\\[\\]]+\\])+|[^;,\\s\\[\\]]+@[^;,\\s\\[\\]]+", s, perl = TRUE))[[1]]
  for (t in toks) {
    if (startsWith(t, "[")) {
      parts <- strsplit(gsub("^\\[|\\]$", "", t), "][", fixed = TRUE)[[1]]
      nm <- tolower(trimws(sub(":.*$", "", parts[length(parts)])))
      kind <- if (nm %in% staff_fields) "staff" else if (grepl("-", nm, fixed = TRUE)) {
        if (grepl("participant", nm, fixed = TRUE)) "participant" else "unknown"
      } else "participant"
    } else {
      nm <- tolower(t)
      dom <- sub("^.*@", "", nm)
      kind <- if (length(staff_domains) == 0 || any(dom == staff_domains | endsWith(dom, paste0(".", staff_domains)))) "staff" else "external"
    }
    out <- rbind(out, data.frame(token = t, name = nm, kind = kind, stringsAsFactors = FALSE))
  }
  out
}

# severity: "critical" for drafts (an alerts CSV to upload), "warning" for
# alerts already in the project (Project XML).
rc_check_alerts <- function(al, project = NULL, dd = NULL, severity = "critical") {
  fnd <- rc_findings()
  add <- fnd$add
  sf <- if (is.null(project)) character(0) else project$staff_email_fields
  sd <- if (is.null(project)) character(0) else project$staff_email_domains
  known <- if (is.null(dd)) NULL else dd$field_name
  summary <- list()
  n_part <- 0L
  for (i in seq_len(nrow(al))) {
    a <- al[i, ]
    lab <- paste0("Alert ", a$id, if (nzchar(a$title)) paste0(" '", a$title, "'") else "")
    if (nzchar(a$type) && !a$type %in% c("EMAIL", "SENDGRID_TEMPLATE")) next
    if (identical(a$deactivated, "Y")) next
    to <- rc_alert_recipients(a$to, sf, sd)
    cc <- rc_alert_recipients(a$cc, sf, sd)
    bcc <- rc_alert_recipients(a$bcc, sf, sd)
    allr <- rbind(to, cc, bcc)
    for (u in unique(allr$token[allr$kind == "unknown"])) {
      add("suggestion", "ALERT-RECIPIENT", NA, lab,
          paste0(lab, ": cannot tell whether ", u, " is a participant or staff. If it is staff, list it in staff_email_fields."))
    }
    if (!is.null(known)) {
      fld <- allr$name[startsWith(allr$token, "[") & !grepl("-", allr$name, fixed = TRUE)]
      for (u in setdiff(unique(fld), known)) {
        add("warning", "ALERT-RECIPIENT", NA, lab, paste0(lab, " sends to [", u, "], which is not in the dictionary."))
      }
    }
    part <- any(allr$kind == "participant")
    staff_cc <- any(cc$kind == "staff")
    failed <- trimws(a$failed)
    failed_ok <- nzchar(failed)
    summary[[length(summary) + 1L]] <- c(lab, if (part) "participant" else if (nrow(allr) == 0) "none" else "staff/other",
                                         if (staff_cc) "yes" else "no", if (failed_ok) "yes" else "no")
    if (!part) next
    n_part <- n_part + 1L
    if (!staff_cc) {
      add(severity, "ALERT-STAFF-CC", NA, lab,
          paste0(lab, " emails participants (", paste(unique(allr$token[allr$kind == "participant"]), collapse = ", "),
                 ") without a staff member in CC. Lab rule: CC a staff address (or a field listed in staff_email_fields)",
                 if (any(bcc$kind == "staff")) "; a staff address in BCC does not count, because participants and staff should see who was copied" else "",
                 "."))
    }
    if (!failed_ok) {
      if (identical(attr(al, "has_failed_column"), FALSE)) {
        fnd$skip(paste0("Email-failure address for ", lab, " (the alerts CSV has no email-failed column; check it in REDCap)"))
      } else {
        add(severity, "ALERT-EMAIL-FAILED", NA, lab,
            paste0(lab, " emails participants but 'Email to send email-failure errors' is empty. Set it to a staff address, so failed or rejected emails reach the team."))
      }
    } else {
      fk <- rc_alert_recipients(failed, sf, sd)
      if (nrow(fk) == 0 || !all(fk$kind == "staff")) {
        add("warning", "ALERT-EMAIL-FAILED", NA, lab,
            paste0(lab, ": the email-failure address (", failed, ") is not a staff address",
                   if (length(sd) > 0) paste0(" on ", paste(sd, collapse = ", ")) else "", "."))
      }
    }
  }
  if (length(sd) == 0) {
    fnd$note("staff_email_domains is not set in project_settings.json, so every typed email address counts as staff. Set it to check CC and email-failure addresses.")
  }
  fnd$note(sprintf("Alerts checked: %d email alert(s); %d send to participants. Lab rule for those: a staff member in CC and a staff address for email-failure errors.",
                   length(summary), n_part))
  list(findings = fnd, summary = rc_df(c("alert", "recipients", "staff_cc", "failure_address"), summary))
}

rc_alerts_md <- function(res) {
  s <- res$summary
  if (nrow(s) == 0) return(c("## Email alerts", "", "No active email alerts.", ""))
  c("## Email alerts", "", "| Alert | Sends to | Staff in CC | Email-failure address |", "|---|---|---|---|",
    sprintf("| %s | %s | %s | %s |", rc_md_escape(s$alert), s$recipients, s$staff_cc, s$failure_address), "")
}
