# REDCap workspace: <PROJECT TITLE>

This folder holds REDCap metadata and drafts for one project (pid <PID>). It uses the lab's REDCap toolkit (~/.claude/redcap-toolkit).

Rules for Claude in this folder:

- Metadata only. Never open, search or ask for participant data. Files with `_DATA_` in the name are data exports: do not read them, and tell the person to remove them from this folder.
- No API tokens and no REDCap logins. A person downloads and uploads every file.
- Start Claude Code in this folder. If it was started elsewhere, say so and ask the person to restart it here.
- Changes go through the workflows: `/redcap-build` (dictionary), `/redcap-style` (look), `/redcap-survey-behavior` (survey behaviour, form display logic), `/redcap-review` (check; `drift` finds changes made outside the toolkit), `/redcap-ideas` (suggestions), `/redcap-closeout` (after every upload). Each draft lives in `drafts/<YYYY-MM-DD>_<changeset>/` and needs a passing review before upload.
- Never tell redcap-builder or redcap-stylist to skip the toolkit scripts; they run and save them themselves.
- Live behaviour that was tested is recorded in `known_behavior.md`; check it before calling something untested.
- Grep and Glob may not exist in this host. List files with `ls`, open them with Read, and find where a field or phrase is used with the toolkit's `find_refs.R` (dictionary, Project XML, Survey Settings, form display logic).
- Findings the team accepts without a change go in project_settings.json `accepted_findings` (check, field, reason, decided_by, date); they are then listed but not counted.
- `baseline/` and `harmonization/` are filled by people. Do not edit them. The Project XML in `baseline/` must be the metadata-only download.
- Decisions live in `project_conventions.md`; the scripts read `project_settings.json`. Keep the two in step.
- Protected forms (project_settings.json) are never changed.
