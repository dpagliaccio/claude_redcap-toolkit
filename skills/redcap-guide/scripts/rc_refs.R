# rc_refs.R - find every place a field name or a phrase is used: the data
# dictionary (labels, notes, section headers, choices/calculations, branching,
# annotations), the Project XML (survey settings and texts, alerts, reports,
# dashboards, PDF snapshots, e-Consent, project settings, repeating labels,
# event labels, form display logic), a Survey Settings CSV and a form display
# logic CSV. Replaces text search where the host has no Grep tool.

RC_REFS_DICT_COLS <- c("section_header", "field_label", "select_choices_or_calculations",
                       "field_note", "branching_logic", "field_annotation")

# Places to search: data frame (source, where, item, text).
rc_refs_places <- function(dd = NULL, xml = NULL, settings = NULL, fdl = NULL) {
  rows <- list()
  add <- function(source, where, item, text) {
    keep <- !is.na(text) & nzchar(trimws(text))
    if (!any(keep)) return(invisible(NULL))
    rows[[length(rows) + 1L]] <<- data.frame(source = source, where = where[keep], item = item[keep],
                                             text = text[keep], stringsAsFactors = FALSE)
  }
  if (!is.null(dd)) {
    lab <- paste0("row ", dd$.row, " ", dd$field_name, " (", dd$form_name, ")")
    for (cl in RC_REFS_DICT_COLS) add("dictionary", lab, rep(cl, nrow(dd)), dd[[cl]])
  }
  if (!is.null(xml)) {
    lists <- list(
      list(x = xml$surveys, w = function(a) paste0("Survey settings for ", rc_av(a, "form_name"))),
      list(x = xml$alerts, w = function(a) {
        t <- rc_av(a, "alert_title")
        paste0("Alert '", if (nzchar(t)) t else paste0("#", rc_av(a, "alert_number")), "'")
      }),
      list(x = xml$reports, w = function(a) paste0("Report '", rc_av(a, "title"), "'")),
      list(x = xml$dashboards, w = function(a) paste0("Record dashboard '", rc_av(a, "title"), "'")),
      list(x = xml$snapshots, w = function(a) paste0("PDF snapshot '", rc_av(a, "name"), "'")),
      list(x = xml$econsent, w = function(a) paste0("e-Consent settings for ", rc_av(a, "survey_id"))))
    for (L in lists) {
      for (a in L$x) {
        a <- a[setdiff(names(a), RC_XML_VOLATILE)]
        if (length(a) == 0) next
        add("project XML", rep(L$w(a), length(a)), names(a), unname(a))
      }
    }
    if (length(xml$options) > 0) {
      add("project XML", rep("Project settings", length(xml$options)), names(xml$options), unname(xml$options))
    }
    r <- xml$repeating
    if (nrow(r) > 0) {
      add("project XML", paste0("Repeating setup ", ifelse(nzchar(r$event_name), paste0(r$event_name, ":"), ""), r$form_name),
          rep("custom label", nrow(r)), r$custom_form_label)
    }
    e <- xml$events
    if (nrow(e) > 0) add("project XML", paste0("Event ", e$unique_event_name), rep("custom event label", nrow(e)), e$custom_event_label)
    f <- xml$fdl
    if (nrow(f) > 0) {
      add("project XML", paste0("Form display logic for ", ifelse(nzchar(f$event_name), paste0(f$event_name, ":"), ""), f$form_name),
          rep("condition", nrow(f)), f$control_condition)
    }
  }
  if (!is.null(settings)) {
    fcol <- if ("form_name" %in% names(settings)) settings$form_name else paste0("row ", seq_len(nrow(settings)))
    for (cl in setdiff(names(settings), c("form_name", ".row"))) {
      add("Survey Settings CSV", paste0("Survey settings for ", fcol), rep(cl, nrow(settings)), as.character(settings[[cl]]))
    }
  }
  if (!is.null(fdl)) {
    ev <- if ("event_name" %in% names(fdl)) ifelse(nzchar(fdl$event_name), paste0(fdl$event_name, ":"), "") else ""
    add("form display logic CSV", paste0("Form display logic for ", ev, fdl$form_name), rep("condition", nrow(fdl)), fdl$control_condition)
  }
  if (length(rows) == 0) {
    return(data.frame(source = character(0), where = character(0), item = character(0), text = character(0),
                      stringsAsFactors = FALSE))
  }
  do.call(rbind, rows)
}

rc_snippet <- function(text, start, len, width = 40L) {
  a <- max(1L, start - width)
  b <- min(nchar(text), start + len - 1L + width)
  s <- gsub("[\r\n\t]+", " ", substr(text, a, b))
  paste0(if (a > 1L) "..." else "", s, if (b < nchar(text)) "..." else "")
}

# Matches of one field name in the places: kind is "reference" ([f], [f:value],
# [f(2)], [event][f]), "smart variable" (inside a bracket after ':' or ',',
# e.g. [field-label:f]), or "text" (anywhere else, e.g. inside quotes in logic
# or in plain wording). Checkbox export names f___code count as text.
rc_find_field <- function(places, f) {
  out <- list()
  pat <- paste0("(?<![A-Za-z0-9_])", f, "(?:___[A-Za-z0-9_]+)?(?![A-Za-z0-9_])")
  for (k in seq_len(nrow(places))) {
    t <- places$text[k]
    m <- gregexpr(pat, t, perl = TRUE)[[1]]
    if (m[1] == -1) next
    ml <- attr(m, "match.length")
    for (j in seq_along(m)) {
      st <- m[j]
      before <- if (st > 1L) substr(t, st - 1L, st - 1L) else ""
      after <- substr(t, st + ml[j], st + ml[j])
      kind <- if (before == "[" && after %in% c("]", ":", "(")) {
        "reference"
      } else {
        open <- max(c(0L, gregexpr("[", substr(t, 1L, st - 1L), fixed = TRUE)[[1]]))
        close <- max(c(0L, gregexpr("]", substr(t, 1L, st - 1L), fixed = TRUE)[[1]]))
        if (open > close && before %in% c(":", ",", " ")) "smart variable" else "text"
      }
      out[[length(out) + 1L]] <- data.frame(target = f, source = places$source[k], where = places$where[k],
                                            item = places$item[k], kind = kind,
                                            snippet = rc_snippet(t, st, ml[j]), stringsAsFactors = FALSE)
    }
  }
  if (length(out) == 0) return(NULL)
  do.call(rbind, out)
}

# Matches of a phrase (case-insensitive, literal).
rc_find_text <- function(places, phrase) {
  out <- list()
  lp <- tolower(phrase)
  for (k in seq_len(nrow(places))) {
    t <- places$text[k]
    m <- gregexpr(lp, tolower(t), fixed = TRUE)[[1]]
    if (m[1] == -1) next
    for (st in m) {
      out[[length(out) + 1L]] <- data.frame(target = phrase, source = places$source[k], where = places$where[k],
                                            item = places$item[k], kind = "text",
                                            snippet = rc_snippet(t, st, nchar(phrase)), stringsAsFactors = FALSE)
    }
  }
  if (length(out) == 0) return(NULL)
  do.call(rbind, out)
}

rc_find_refs <- function(places, fields = character(0), phrases = character(0)) {
  res <- c(lapply(fields, function(f) rc_find_field(places, f)), lapply(phrases, function(p) rc_find_text(places, p)))
  res <- res[!vapply(res, is.null, logical(1))]
  if (length(res) == 0) {
    return(data.frame(target = character(0), source = character(0), where = character(0), item = character(0),
                      kind = character(0), snippet = character(0), stringsAsFactors = FALSE))
  }
  do.call(rbind, res)
}

rc_refs_md <- function(hits, fields, phrases, dd, info, max_rows = 200L) {
  lines <- c("# Where fields and phrases are used", "", info, "",
             "Kinds: **reference** = `[field]` in logic, calculations or piping; **smart variable** = the name inside a smart variable such as `[field-label:x]`; **text** = the name or phrase as plain text (inside quotes in logic, in wording, checkbox export names) - read these by eye.", "",
             "## Summary", "", "| Searched for | Defined | Dictionary | Project XML / other files | Kinds |", "|---|---|---|---|---|")
  targets <- c(fields, phrases)
  for (t in targets) {
    h <- hits[hits$target == t, , drop = FALSE]
    def <- if (t %in% fields && !is.null(dd)) {
      j <- match(t, dd$field_name)
      if (is.na(j)) "not in the dictionary" else paste0("row ", dd$.row[j], ", form ", dd$form_name[j])
    } else "-"
    nd <- sum(h$source == "dictionary")
    kinds <- if (nrow(h) == 0) "-" else paste(names(table(h$kind)), table(h$kind), sep = " ", collapse = ", ")
    lines <- c(lines, sprintf("| %s | %s | %d | %d | %s |", rc_md_escape(t), rc_md_escape(def), nd, nrow(h) - nd, kinds))
  }
  for (t in targets) {
    h <- hits[hits$target == t, , drop = FALSE]
    lines <- c(lines, "", paste0("## ", if (t %in% fields) paste0("[", t, "]") else paste0("\"", t, "\"")), "")
    if (nrow(h) == 0) {
      lines <- c(lines, "Not found in the files searched.")
      next
    }
    if (nrow(h) > max_rows) {
      lines <- c(lines, sprintf("%d places; the first %d are listed.", nrow(h), max_rows), "")
      h <- h[seq_len(max_rows), , drop = FALSE]
    }
    lines <- c(lines, "| Where | Column / setting | Kind | Text around it |", "|---|---|---|---|")
    for (k in seq_len(nrow(h))) {
      lines <- c(lines, sprintf("| %s | %s | %s | %s |", rc_md_escape(h$where[k]), rc_md_escape(h$item[k]), h$kind[k],
                                rc_md_escape(h$snippet[k])))
    }
  }
  paste(c(lines, "", sprintf("RESULT: places=%d", nrow(hits))), collapse = "\n")
}
