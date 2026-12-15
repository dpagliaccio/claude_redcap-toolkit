---
name: redcap-review
description: Independent review of an existing REDCap data dictionary, Survey Settings file, or a draft someone made by hand, using redcap-reviewer and redcap-tester; drift mode compares fresh downloads with the last confirmed baseline to find changes made in REDCap outside the toolkit. Use when someone asks to check or audit a REDCap project without building changes.
argument-hint: "[file to review | drift]"
---

# /redcap-review

Runs in the main conversation, in a project workspace folder.

0. **Start folder.** Run `pwd`. The current folder must be the workspace (it holds `project_settings.json`). If not, stop and ask the person to restart Claude Code in the workspace folder.
1. **Which file.** Default: the newest Data Dictionary in `baseline/`. The person may name another file (a hand-made draft, a dictionary from a collaborator). It must be a metadata file; never a file with `_DATA_` in the name.
2. **Change folder.** Create `drafts/<YYYY-MM-DD>_review_<slug>/`. If the file is not already in `drafts/` or `baseline/`, ask the person to copy it into the change folder. Write `request.md`: "Review <file>; no changes requested", plus any focus the person gives (e.g. identifiers, NDA readiness, logic).
3. **Review.** Start **redcap-reviewer** and **redcap-tester** in the same message (parallel). Reviewer prompt: absolute workspace path, change folder, the file to review, the focus, and the Project XML in `baseline/` if there is one. For a baseline review there is no diff; say so in the prompt.
4. **Save** `review_report.md` and `test_report.md` in the change folder.
5. **Present** the result in plain words: critical findings first, then warnings, then open decisions. Offer next steps: `/redcap-build` to fix findings (the review report becomes part of the request), or record findings the team accepts as they are in project_settings.json `accepted_findings` (check, field, reason, who decided, date), so they stop counting in later runs.
6. **Archive.** When the findings are dealt with (fixed through a build, accepted, or left for later on purpose), ask whether to move the review folder to `history/`. Review-only folders left in `drafts/` show up in `status.R` as STATUS-REVIEW-OPEN.

On projects without a workspace yet, suggest `/redcap-setup` first; the review depends on the project's conventions and plan.

## Drift mode (`/redcap-review drift`)

Finds changes made in REDCap outside the toolkit (for example an administrator enabling a form as a survey with REDCap's defaults).

1. Start-folder check as above. Run `status.R` first: if a change folder is uploaded but not closed out, close it out first (`/redcap-closeout`); otherwise its changes show up as drift.
2. Create `drafts/<YYYY-MM-DD>_drift/` and ask the person to download fresh files into it: Data Dictionary, Survey Settings CSV (if surveys), metadata-only Project XML, form display logic CSV (if used). Never a data export. `baseline/` keeps the last confirmed files.
3. Start **redcap-reviewer** with: absolute workspace path, the change folder, "drift", and the baseline files to compare with. Save its report as `drift_report.md`.
4. Present each difference: logged in CHANGELOG.md (fine) or not (drift). For drift, the person decides: log it, or undo it in REDCap (then `/redcap-build`, `/redcap-style` or `/redcap-survey-behavior`). A logged drift row: date "between <old download date> and <new download date>", change folder "none (made in REDCap)", what changed, uploaded by "unknown" unless someone says, review result "not reviewed", Exceptions "made outside the toolkit".
5. When the differences are settled, the fresh files become the new baseline: ask the person to move them into `baseline/`.
6. Move the drift folder to `history/` (ask first).
