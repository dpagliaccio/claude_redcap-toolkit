# rc_status.R - close-out check for a project workspace. Reads only file
# names, CHANGELOG.md and the Markdown notes in change folders; never data.
#
# Finds: change folders logged as uploaded but still in drafts/, folders in
# history/ with no CHANGELOG entry, passed reviews with no CHANGELOG entry,
# blank test sheets, notes that still say "not ready", agent notes saved in
# the wrong place, and a baseline older than the last upload.

RC_STALE_PATTERN <- "(?i)\\b(not ready|needs? (a )?rebuild|re-?build (is )?needed|do not upload|don't upload|to be fixed|pending fix|will be fixed)\\b"

# Review result in a review_report.md: PASS, PASS WITH WARNINGS, FAIL, "" (no file) or "unknown".
rc_review_result <- function(path) {
  if (!file.exists(path)) return("")
  x <- readLines(path, warn = FALSE, encoding = "UTF-8")
  hit <- grep("PASS WITH WARNINGS|PASS|FAIL", x, value = TRUE)
  hit <- hit[!grepl("PASS \\| PASS WITH WARNINGS \\| FAIL", hit)]
  if (length(hit) == 0) return("unknown")
  regmatches(hit[1], regexpr("PASS WITH WARNINGS|PASS|FAIL", hit[1]))
}

# "filled", "blank" or "missing". A test sheet is filled when its table has a
# value in a column whose header starts with "Result", or (without such a
# table) when it says pass/fail anywhere.
rc_test_sheet_state <- function(path) {
  if (!file.exists(path)) return("missing")
  x <- readLines(path, warn = FALSE, encoding = "UTF-8")
  rows <- grep("^\\s*\\|", x, value = TRUE)
  rows <- rows[!grepl("^\\s*\\|[\\s:|-]+$", rows, perl = TRUE)]
  if (length(rows) >= 1) {
    hdr <- tolower(trimws(strsplit(rows[1], "|", fixed = TRUE)[[1]]))
    rc <- grep("^result", hdr)
    if (length(rc) > 0) {
      if (length(rows) < 2) return("blank")
      vals <- vapply(rows[-1], function(r) {
        p <- trimws(strsplit(r, "|", fixed = TRUE)[[1]])
        if (length(p) >= rc[1]) p[rc[1]] else ""
      }, character(1))
      return(if (any(nzchar(vals))) "filled" else "blank")
    }
  }
  if (any(grepl("(?i)\\b(pass(ed)?|fail(ed)?)\\b", x, perl = TRUE))) "filled" else "blank"
}

# Dates as Date; invalid or missing ones become NA (never an error).
rc_dates <- function(x) {
  x <- as.character(unlist(x))
  if (length(x) == 0) return(as.Date(character(0)))
  as.Date(x, format = "%Y-%m-%d")
}

rc_review_only <- function(name) grepl("_review_|_review$|_drift", name)

# Template placeholders such as <PROJECT TITLE> or <PID> (upper-case words in
# angle brackets; HTML tags and patterns like <YYYY-MM-DD> are not matched).
RC_PLACEHOLDER_PATTERN <- "<(?!(?:BR|B|I|P|U|HR|EM|DIV|SPAN|STRONG|SUP|SUB)>)[A-Z]+(?: [A-Z]+)*>"

rc_workspace_status <- function(ws = ".") {
  fnd <- rc_findings()
  add <- fnd$add
  ws <- normalizePath(ws, mustWork = FALSE)
  if (!file.exists(file.path(ws, "project_settings.json"))) {
    rc_stop("No project_settings.json in ", ws, ". Run this from the project workspace folder (or pass --workspace).")
  }
  project <- tryCatch(rc_read_project(file.path(ws, "project_settings.json")), error = function(e) {
    add("warning", "STATUS-SETTINGS", NA, "project_settings.json", paste0("project_settings.json could not be read: ", conditionMessage(e)))
    NULL
  })
  rc_check_toolkit_version(fnd, project)
  if (!is.null(project) && length(project$redcap_version) == 1 && nzchar(project$redcap_version)) {
    nf <- rc_find_names_file(project$redcap_version)
    if (nzchar(attr(nf, "note"))) {
      add("suggestion", "STATUS-NAMES-VERSION", NA, "references",
          paste0("project_settings.json says REDCap ", project$redcap_version, ", but the toolkit's name lists are for v",
                 sub("^redcap_names_v([0-9.]+)\\.json$", "\\1", basename(nf)),
                 ". Refresh them after a server upgrade (references/updating_references.md)."))
    }
  }
  for (doc in c("CLAUDE.md", "CHANGELOG.md", "known_behavior.md", "project_conventions.md")) {
    dp <- file.path(ws, doc)
    if (!file.exists(dp)) next
    x <- readLines(dp, warn = FALSE, encoding = "UTF-8")
    h <- unique(unlist(regmatches(x, gregexpr(RC_PLACEHOLDER_PATTERN, x, perl = TRUE))))
    if (length(h) > 0) {
      add("warning", "STATUS-PLACEHOLDER", NA, doc, paste0(doc, " still has template placeholder(s) ", paste(h, collapse = ", "),
                                                         ". Fill them in (project title and PID: from the Project XML and the REDCap address bar)."))
    }
  }
  cl_path <- file.path(ws, "CHANGELOG.md")
  cl <- if (file.exists(cl_path)) readLines(cl_path, warn = FALSE, encoding = "UTF-8") else character(0)
  if (length(cl) == 0) {
    add("warning", "STATUS-CHANGELOG", NA, "CHANGELOG.md", "CHANGELOG.md is missing or empty.")
  } else if (!any(grepl("Exceptions", cl, fixed = TRUE))) {
    add("suggestion", "STATUS-CHANGELOG", NA, "CHANGELOG.md",
        "CHANGELOG.md has no Exceptions column. Add one (see the 0.3.0 template) to record process exceptions such as extra review rounds or testing in production.")
  }
  logged <- function(name) any(grepl(name, cl, fixed = TRUE))
  list_dirs <- function(d) {
    if (!dir.exists(d)) return(character(0))
    x <- list.dirs(d, recursive = FALSE, full.names = FALSE)
    x[!startsWith(x, ".")]
  }
  tab <- list()
  for (where in c("drafts", "history")) {
    for (nm in list_dirs(file.path(ws, where))) {
      p <- file.path(ws, where, nm)
      rev <- rc_review_result(file.path(p, "review_report.md"))
      tst <- rc_test_sheet_state(file.path(p, "test_results.md"))
      lg <- logged(nm)
      ro <- rc_review_only(nm)
      uploads <- list.files(p, pattern = "^(DataDictionary|SurveySettings|FormDisplayLogic).*\\.csv$")
      tab[[length(tab) + 1L]] <- c(nm, where, if (nzchar(rev)) rev else "none", tst,
                                   if (ro) "review only" else if (lg) "yes" else "no")
      if (ro) {
        if (where == "drafts" && nzchar(rev)) {
          add("suggestion", "STATUS-REVIEW-OPEN", NA, nm,
              "Review-only folder still in drafts/. When its findings are dealt with, move it to history/ (/redcap-review asks at the end).")
        }
        next
      }
      if (where == "drafts") {
        if (lg) {
          add("warning", "STATUS-NOT-MOVED", NA, nm, "Logged in CHANGELOG.md as uploaded but still in drafts/. Finish the close-out (/redcap-closeout) and move it to history/.")
        } else if (rev %in% c("PASS", "PASS WITH WARNINGS")) {
          add("warning", "STATUS-UNLOGGED", NA, nm, "Passed review but has no CHANGELOG.md entry. If it was uploaded, add the entry and finish the close-out; if it will not be uploaded, say so in the folder (or remove it).")
        } else if (length(uploads) > 0 && !nzchar(rev) ) {
          add("suggestion", "STATUS-NO-REVIEW", NA, nm, paste0("Has files to upload (", paste(uploads, collapse = ", "), ") but no review_report.md."))
        }
      } else if (!lg) {
        add("warning", "STATUS-HISTORY-UNLOGGED", NA, nm, "In history/ but has no CHANGELOG.md entry.")
      }
      if (lg && tst != "filled") {
        add("warning", "STATUS-TESTS", NA, nm, paste0("test_results.md is ", tst, " for an uploaded change. Record the live test results, and add answered questions to known_behavior.md."))
      }
      if (rev %in% c("PASS", "PASS WITH WARNINGS")) {
        for (doc in c("build_notes.md", "setup_steps.md")) {
          dp <- file.path(p, doc)
          if (!file.exists(dp)) next
          x <- readLines(dp, warn = FALSE, encoding = "UTF-8")
          h <- grep(RC_STALE_PATTERN, x, perl = TRUE, value = TRUE)
          if (length(h) > 0) {
            ph <- regmatches(h[1], regexpr(RC_STALE_PATTERN, h[1], perl = TRUE))
            add("warning", "STATUS-STALE-TEXT", NA, nm, paste0(doc, " still says '", ph, "' although the review passed. Rewrite the file so the top describes the current draft."))
          }
        }
      }
    }
  }
  # agent notes outside <workspace>/.claude/agent-memory/
  for (where in c("drafts", "history")) {
    d <- file.path(ws, where)
    if (!dir.exists(d)) next
    mem <- list.files(d, pattern = "^agent-memory$", recursive = TRUE, include.dirs = TRUE, all.files = TRUE)
    for (m in mem) {
      add("warning", "STATUS-MEMORY", NA, file.path(where, m),
          paste0("Agent notes found in ", file.path(where, m), ". Merge anything still useful into .claude/agent-memory/<agent>/MEMORY.md at the workspace root, then delete this copy."))
    }
  }
  # baseline older than the last upload
  bl <- list.files(file.path(ws, "baseline"), pattern = "DataDictionary.*\\.csv$")
  bdates <- rc_dates(regmatches(bl, regexpr("\\d{4}-\\d{2}-\\d{2}", bl)))
  trows <- cl[grepl("^\\s*\\|", cl)]
  cdates <- rc_dates(regmatches(trows, gregexpr("\\d{4}-\\d{2}-\\d{2}", trows)))
  cdates <- cdates[!is.na(cdates)]
  bdates <- bdates[!is.na(bdates)]
  if (length(cdates) > 0 && length(bdates) > 0 && max(cdates) > max(bdates)) {
    add("warning", "STATUS-BASELINE-OLD", NA, "baseline/",
        paste0("The newest baseline dictionary is from ", format(max(bdates)), " but CHANGELOG.md lists an upload on ", format(max(cdates)),
               ". Download fresh files into baseline/ before the next change."))
  }
  if (length(list.files(file.path(ws, "baseline"), pattern = "\\.REDCap\\.xml$|\\.xml$")) == 0) {
    add("suggestion", "STATUS-NO-XML", NA, "baseline/",
        "No Project XML in baseline/. The metadata-only XML lets the scripts check the repeating setup, form display logic and fields used by alerts, reports and survey settings.")
  }
  tabdf <- rc_df(c("folder", "where", "review", "test_sheet", "changelog"), tab)
  list(findings = fnd, table = tabdf)
}

rc_status_md <- function(st, ws) {
  t <- st$table
  lines <- c("## Change folders", "")
  if (nrow(t) == 0) {
    lines <- c(lines, "No change folders in drafts/ or history/.", "")
  } else {
    lines <- c(lines, "| Folder | In | Review | test_results.md | CHANGELOG entry |", "|---|---|---|---|---|")
    for (i in seq_len(nrow(t))) {
      lines <- c(lines, sprintf("| %s | %s | %s | %s | %s |", rc_md_escape(t$folder[i]), t$where[i], t$review[i], t$test_sheet[i], t$changelog[i]))
    }
    lines <- c(lines, "")
  }
  lines
}
