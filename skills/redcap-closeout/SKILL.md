---
name: redcap-closeout
description: Close out a REDCap change after a person has uploaded it - CHANGELOG entry (with process exceptions), fresh baseline downloads, live test results, known-behaviour entries, and moving the change folder to history/. Also lists change folders that were never closed out. Use after any upload from /redcap-build, /redcap-style or /redcap-survey-behavior, or when someone asks what is still open.
argument-hint: "[change folder]"
---

# /redcap-closeout

Runs in the main conversation, in a project workspace folder, with the person. Nothing here touches REDCap; the person confirms each step.

## 1. Start
- Run `pwd`. The current folder must be the workspace (it holds `project_settings.json`). If not, stop and ask the person to restart Claude Code in the workspace folder.
- Run `status.R` (exact form in the redcap-guide SKILL.md). Show its table and findings in plain words. If no change folder was named, ask which one to close out; offer the folders the status lists as open.

Check the toolkit version too: `status.R` warns (TOOLKIT-OLD) when this computer's toolkit is older than the workspace's `toolkit_version`; if so, stop and update the toolkit first (`git pull` in the toolkit folder, then `bash install.sh`).

## 2. Confirm the upload
Ask what was uploaded, when, by whom, and whether REDCap's change summary matched the draft. If the upload differed from the draft (some files not uploaded, edits made in REDCap), note that for the CHANGELOG.

## 3. CHANGELOG entry
Add one row to `CHANGELOG.md`: date uploaded, change folder, what changed (one line), uploaded by, review result, **Exceptions**. Exceptions are departures from the normal process, for example: "tested in production (PI decision)", "third review round", "uploaded before all warnings were decided", "parts made by hand in REDCap", "made outside the toolkit". Write "none" when there were none. If the CHANGELOG has no Exceptions column yet, add it to the header row (leave old rows blank in that column).

Changes found that were made directly in REDCap with no change folder (from the drift check in step 4, or `/redcap-review drift`) get their own row: date "between <old download date> and <new download date>", change folder "none (made in REDCap)", what changed, uploaded by "unknown" unless someone says, review result "not reviewed", exception "made outside the toolkit".

## 4. Fresh baseline
Ask the person to download into `baseline/`, with REDCap's file names: the Data Dictionary, the metadata-only Project XML, and whatever else the change touched (Survey Settings CSV, form display logic CSV, arms/events/mapping CSVs, alerts CSV, form CSS copies). Never a data export. When they are there:
- Run `diff.R --old drafts/<cs>/DataDictionary.csv --new <fresh dictionary> --label-old Draft --label-new Live --report drafts/<cs>/closeout_diff.md`. No differences means the upload matched the draft; differences go into the CHANGELOG row (and are explained to the person). Save close-out reports before step 6 moves the folder (reports can also be saved in `history/<cs>/`).
- If a previous Project XML exists, run `read_project_xml.R --xml <fresh XML> --old <previous XML> --project project_settings.json`. Every difference should belong to this change; anything else is drift (see `/redcap-review drift`).
- If `read_project_xml.R` suggests project_settings.json values that differ (REDCap version, e-Consent forms, missing data codes), update the file with the person's agreement and note the reason in project_conventions.md.

## 5. Live tests and known behaviour
- Open `drafts/<cs>/test_results.md`. If results are blank, ask the person to do the tests (or record why they were not done) and fill in the Result column with the date and REDCap version.
- For each result that answers a question about REDCap's run-time behaviour (an open item in `known_behavior.md`, or a new question), add an entry to the workspace's `known_behavior.md` (create it from `../redcap-setup/templates/known_behavior_template.md` if missing): question, answer, REDCap version, date, how tested. If the result is not specific to this project, tell the person it can also go into the toolkit's register (`../redcap-guide/references/known_behavior.md`) through the lab's toolkit repository.
- A failed test means a follow-up change: offer `/redcap-build` (or the matching workflow) with the test result as the request.

## 6. Move to history
Ask before moving. Then move `drafts/<cs>/` to `history/<cs>/` (a person may also do this in Finder). Before moving, check the folder has no `.claude/` subfolder; if it has agent notes, merge anything useful into `<workspace>/.claude/agent-memory/<agent>/MEMORY.md` first. Also offer to move review-only folders (`*_review_*`, `*_drift`) whose findings are dealt with (status.R lists them as STATUS-REVIEW-OPEN).

## 6b. Toolkit version
If this computer's toolkit (first line of `~/.claude/redcap-toolkit/VERSION`) is newer than `toolkit_version` in project_settings.json, update `toolkit_version` (with the person's agreement), so other computers are warned when their toolkit is older.

## 7. Finish
Run `status.R` again and show that this folder is closed. Mention any other open folders in one line.
