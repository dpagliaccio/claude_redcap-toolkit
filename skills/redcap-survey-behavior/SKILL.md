---
name: redcap-survey-behavior
description: Change how a REDCap project's surveys and forms behave - Save & Return and return codes, editing completed responses, Survey Login, limits and expiration, auto-continue, confirmation emails and PDF copies, aggregate results, turning surveys on or off, and form display logic - through an interview, redcap-builder, and an independent review. Use for any survey behavior or access change; styling goes through /redcap-style.
argument-hint: "[what to change]"
---

# /redcap-survey-behavior

Runs in the main conversation, in a project workspace folder. You interview the person, hand the drafting to redcap-builder, then always run redcap-reviewer and redcap-tester. Knowledge: `../redcap-guide/references/survey_behavior.md` (tiers, files, checks, timing), `survey_settings_csv.md` (allowed values) and `form_display_logic.md`.

## 1. Check the workspace
- **Start folder.** Run `pwd`. The current folder must be the workspace (it holds `project_settings.json` and `project_conventions.md`). If it is not, stop: tell the person which folder Claude Code was started in and ask them to quit and start Claude Code in the workspace folder, because agent notes, permissions and the scripts' paths depend on it. No workspace yet: offer `/redcap-setup`.
- **Open close-outs.** Run `status.R` and mention, in one or two lines, any change folders that were uploaded but not closed out (offer `/redcap-closeout`). Do not block on them.
- Read the Surveys, e-Consent and Email sections of `project_conventions.md` and the survey behavior defaults.
- Current files in `baseline/`: the Survey Settings CSV, the data dictionary, and the form display logic CSV if conditions will change. Ask whether each is current; if anything changed in REDCap since the download date, ask for a fresh download.
- Run `check_settings.R --new <baseline Survey Settings>` and show the person the behavior rows of "Settings across surveys", so they see how the surveys differ now.

## 2. Interview
For each change, settle: which surveys (or forms, for form display logic), which setting, the new value, and why. Use AskUserQuestion for choices. Explain each setting in one line and its tier (survey_behavior.md), and say what participants or staff will notice. Point out when a request conflicts with the project's survey behavior defaults or with e-Consent, Protected Email Mode or required survey text.

Common requests and what to ask:
- **Save & Return**: return without a code? (Only safe with participant-specific links or Survey Login.) Allow editing completed responses? (Never on e-Consent surveys.)
- **Auto-continue**: to which survey, with what condition? The condition uses REDCap logic.
- **Confirmation email**: sender, subject, text, attach PDF? Piped identifiers and the project's Protected Email Mode.
- **Limits, time limits, expiration**: exact values; what happens to people part-way through.
- **Turning a survey off**: how will the data be collected instead?
- **Form display logic**: which forms are enabled when; data entry, survey auto-continue and MyCap flags; what happens to forms that already hold data.

Summarize the agreed changes in a table (survey, setting, old → new, why) and get a clear yes.

## 3. Start the builder
- Create `drafts/<YYYY-MM-DD>_behavior_<slug>/` and write `request.md` (from `../redcap-setup/templates/request_template.md`).
- Start **redcap-builder** with: `WORKFLOW: redcap-survey-behavior`, the absolute workspace path, the change folder, and the agreed changes.
- If the builder returns questions, ask the person and start it again with the answers.

## 4. Review (always)
Before starting the reviewer, check (Glob or `ls`) that the change folder has `script_checks.md` (and `diff_vs_baseline.md` for existing projects) from this round. If missing, run the scripts yourself with `--report` (exact forms in the redcap-guide SKILL.md). Never tell the builder or stylist to skip the scripts; if R is missing, the project conventions say so and they check by reading.

Start **redcap-reviewer** and **redcap-tester** in the same message (parallel). Save `review_report.md` and `test_report.md` in the change folder. A failed tester run means the review is not a pass. FAIL goes back to the builder (at most two rounds).

## 5. Upload (by the person)
After a pass with warnings decided:
1. If the change depends on new dictionary fields, upload the dictionary change first (through /redcap-build).
2. Survey Settings: upload `SurveySettings.csv` (Online Designer, survey settings upload). It takes effect at once; open one changed survey with a test record afterwards.
3. Form display logic, if drafted: upload `FormDisplayLogic.csv` (Online Designer > Form Display Logic). It replaces all conditions and takes effect at once; check a test record.
4. Items in `setup_steps.md` (e.g. enabling Survey Login for the project).
5. Tell anyone affected (staff, or participants part-way through) if the change alters what they see.
6. Do the live tests in `test_results.md` and write the results there.

## 6. After upload
Run `/redcap-closeout` for the change folder (CHANGELOG entry with what changed, for which surveys, why, and any exceptions; fresh Survey Settings, form display logic and Project XML downloads into `baseline/`; test results; move to `history/`).
