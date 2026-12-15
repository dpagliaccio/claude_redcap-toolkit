---
name: redcap-build
description: Draft a change to a REDCap project's data dictionary (new instruments, edits, scores, branching, identifiers, longitudinal changes, alerts) through a design interview, redcap-builder, and an independent review by redcap-reviewer with redcap-tester. Use when someone wants to add or change instruments or fields in a REDCap project.
argument-hint: "[what to add or change]"
---

# /redcap-build

Runs in the main conversation, in a project workspace folder. You interview the person, hand the build to redcap-builder, then always run redcap-reviewer and redcap-tester. Knowledge files: the redcap-guide skill (`../redcap-guide/`).

## 1. Check the workspace
- **Start folder.** Run `pwd`. The current folder must be the workspace (it holds `project_settings.json` and `project_conventions.md`). If it is not, stop: tell the person which folder Claude Code was started in and ask them to quit and start Claude Code in the workspace folder, because agent notes, permissions and the scripts' paths depend on it. No workspace yet: offer `/redcap-setup`.
- **Open close-outs.** Run `status.R` and mention, in one or two lines, any change folders that were uploaded but not closed out (offer `/redcap-closeout`). Do not block on them.
- Read `project_settings.json` and `project_conventions.md`. Note open decisions that affect this change and mention them.
- Existing project: find the newest dictionary in `baseline/`. Ask: "Is <file> still current? If anything changed in REDCap since <date>, download a fresh Data Dictionary into baseline/ first." Do not build on a stale baseline. Ask for the metadata-only Project XML downloaded at the same time, if `baseline/` has none or it is older than the dictionary (`../redcap-guide/references/project_xml.md`); the checks then cover the repeating setup and the fields used by alerts, reports and survey settings.

## 2. Design interview
Ask only what the request leaves open. Use AskUserQuestion for choices, suggested option first.
- What to add or change, on which forms, at which events (longitudinal), repeating or not. For repeating forms, check the repeating setup in the Project XML (`read_project_xml.R`) rather than relying on memory or prose.
- **Instrument source**: where the item text and response options come from (licensed copy, REDCap Shared Library export, NDA structure, IRB-approved document). Ask the person to put the files in the change folder. Without a source, the builder leaves placeholders.
- Scoring: published rules and scoring key (the person supplies it); which items are reverse-scored; missing items. Reversal follows the project's approach in project_conventions.md (ask if it is "don't know yet").
- Required fields: which new fields are required, following the project's policy; flag sensitive items that would need a "Prefer not to answer" choice.
- Participant survey or staff form (decides branching style, @HIDDEN-SURVEY use, required fields).
- Missing-item reminder on participant surveys (if the project hasn't decided).
- Identifier fields; dates and ages.
- **Deletions and renames**: run `find_refs.R --dict <baseline dictionary> --xml <baseline XML> --field <names>` and show the person every place the field is used. A deletion goes ahead only if the person confirms the field holds no data (they can check in REDCap); record the decision in request.md. Renames of fields that hold data are not done: make a new field instead.
- Changed calculations or branching: the live tests need existing records (see `test_results.md`); mention it now so the person can plan the copy-project test.
- NDA (if `nda_matching` is yes): for each new measure, search the NDA Data Dictionary and show the candidate structures; the person picks one, none (request new / closest / not submitted), and downloads the Definitions CSV into `harmonization/nda/`. Follow `nda_harmonization.md`. The person may override NDA formats with a reason. Update `harmonization/nda_mapping.csv` with their decisions (you may edit this file; it is not a definitions file).
- NIMH common data elements, if relevant (`nimh_cde.md`).
- Form display logic: should new forms be enabled only under a condition (after eligibility or consent, by role, per visit)? If yes, note it in `request.md`; it is drafted with `/redcap-survey-behavior` after this dictionary change is uploaded, because conditions can only use fields that already exist.
- Alerts or setup changes needed.

Summarize the agreed request in a few bullets and get a clear yes.

## 3. Start the build
- Create `drafts/<YYYY-MM-DD>_<short-slug>/` and write `request.md` from `../redcap-setup/templates/request_template.md`.
- Start **redcap-builder** with a prompt containing: `WORKFLOW: redcap-build`, the absolute workspace path, the change folder, and the agreed request.
- If the builder returns questions, ask the person, then start the builder again with the answers (it reads its notes in the change folder).
- If the builder stops early (turn limit), continue to review anyway; the review will show what is missing.

## 4. Review (always)
Before starting the reviewer, check (Glob or `ls`) that the change folder has `script_checks.md` (and `diff_vs_baseline.md` for existing projects) from this round. If missing, run the scripts yourself with `--report` (exact forms in the redcap-guide SKILL.md). Never tell the builder or stylist to skip the scripts; if R is missing, the project conventions say so and they check by reading.

Start **redcap-reviewer** and **redcap-tester** in the same message so they run in parallel:
- reviewer prompt: absolute workspace path, change folder, "review this draft against request.md", and the baseline files to compare with (dictionary, Project XML).
- tester prompt: "script tests".
Save their outputs as `review_report.md` and `test_report.md` in the change folder. If the tester failed, say the script checks are unreliable and do not treat the review as passing.

## 5. Decide with the person
- Show the result line, critical findings and warnings in plain words, and the reviewer's open decisions.
- FAIL: offer to send the findings to redcap-builder for a fix (new builder run with the review report), then review again. At most two rounds; after that, discuss with the person.
- Warnings: the person accepts, asks for a fix, or records it as intended. Record their decisions at the end of `review_report.md` under "Decisions".

## 6. Upload (by the person)
Only after a pass with all warnings decided. Give the steps:
1. Production projects: enter Draft Mode first.
2. Project Setup > Data Dictionary: upload `drafts/<changeset>/DataDictionary.csv`. Read REDCap's own summary of changes before committing; stop if it shows anything unexpected.
3. Do the items in `setup_steps.md`, if any; upload longitudinal or alerts CSVs where drafted.
4. Do the live tests in `test_results.md` (a copy of the project is preferred; see `known_behavior.md`) and write the results there.
5. Production: submit the draft changes for review/approval as your REDCap requires.
6. If build_notes.md says form display logic or survey behavior changes are needed, run `/redcap-survey-behavior` once the dictionary change is live.

## 7. After upload
When the person confirms the upload, run `/redcap-closeout` for the change folder (CHANGELOG entry with any exceptions, fresh baseline downloads, test results and known behaviour, move to `history/`). If NDA mappings changed, confirm `nda_mapping.csv` is up to date.
