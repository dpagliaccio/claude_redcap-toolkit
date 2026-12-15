---
name: redcap-setup
description: Set up the REDCap toolkit for a new user or a new REDCap project - checks the environment and reference version, creates the project workspace, and records the project's conventions through a guided interview.
when_to_use: First use of the toolkit on a machine, or starting work on a REDCap project that has no workspace yet.
argument-hint: "[new|existing] [project name]"
disable-model-invocation: true
---

# /redcap-setup

You run this in the main conversation, talking with the person. Goal: a project workspace with `project_conventions.md` and `project_settings.json` that every later step relies on. Templates are in this skill's `templates/` folder; the knowledge files are in the redcap-guide skill (`../redcap-guide/`).

Tell the person at the start, briefly: what setup does, that it takes 15–30 minutes, that no participant data is needed, and that any question can be answered "don't know yet".

## How to ask

- Ask in small groups. Use AskUserQuestion for multiple-choice questions (up to 4 per call); put the suggested default first, labelled "(suggested)".
- Every question accepts: the suggested default, the person's own answer, or "don't know yet". For "don't know yet": use the default meanwhile and add a row to Open decisions (date, item, default used, who decides).
- Show the person what each option means in one line. They need to know what the options are, not just pick one.

## Steps

### 1. Reference version
Ask for the REDCap version in their browser's address bar (`.../redcap_vX.Y.Z/...`). The saved reference pages are for v17.6.7.
- Same version: continue.
- Different: explain that action tags, smart variables and functions can differ between versions, and give the steps in `../redcap-guide/references/updating_references.md` (save three pages as PDF; convert). They can continue now with v17.6.7 and update later; record that in the conventions.

### 2. Environment
- Run `Rscript --version`. If found, run `Rscript -e "cat(requireNamespace('jsonlite', quietly = TRUE))"`.
- jsonlite missing: ask before installing (`Rscript -e "install.packages('jsonlite', repos = 'https://cloud.r-project.org')"`); some machines need IT approval.
- R missing: ask whether R can be installed under their institution's policy. If not, continue without it: the builder and reviewer still work, but script checks and the tester are skipped and every report says so. Record this.
- If R works: start redcap-tester (script tests). On the first setup on this machine, also offer the reviewer agent tests ("agent tests"; several minutes). Report the results.

### 3. New or existing project, and workspace
- New project (no REDCap project yet, or empty) or existing project (has instruments, maybe data)?
- Where to keep the workspace: institutional approved storage, not a personal cloud folder. Folder name: `<study>_redcap`. One workspace per REDCap project.
- Git? (yes/no; remote, if any — never a public repository). Will others share this workspace?
- Create the folders in one command, e.g. `mkdir -p "<path>"/{baseline/form_css,baseline/longitudinal,baseline/alerts,harmonization/nda,harmonization/other,drafts,history,.claude}`.
- Copy templates: `workspace_CLAUDE.md` → `CLAUDE.md`, `CHANGELOG_template.md` → `CHANGELOG.md`, `known_behavior_template.md` → `known_behavior.md`, `workspace_gitignore` → `.gitignore` (if git), `nda_mapping_template.csv` → `harmonization/nda_mapping.csv` (if NDA matching). Write `.claude/settings.json` from `workspace_settings.json` last (it blocks edits to baseline/).
- Fill every placeholder in the copied files: `<PROJECT TITLE>` (from the Project XML: `read_project_xml.R` prints the project title; otherwise ask) and `<PID>` (the number after `pid=` in the REDCap address bar; ask the person). `status.R` warns about any left over.
- Existing project: ask the person to download into `baseline/` the Data Dictionary, the **metadata-only Project XML** (Project Setup > Other Functionality; never the XML with data; see `../redcap-guide/references/project_xml.md`), the Survey Settings CSV (if it has surveys), the arms/events/mapping CSVs (if longitudinal), the alerts CSV (if alerts are used), the form display logic CSV (if used), and to copy any data-entry form CSS into `baseline/form_css/<form>.css`. Never a data export.
- Existing project with the XML: run `read_project_xml.R --xml baseline/<xml> --dict baseline/<dictionary>` and use its summary (events, repeating setup, surveys, e-Consent, missing data codes, options) to pre-fill the interview; confirm each item with the person instead of asking from scratch.

### 4. Interview
Fill `templates/project_conventions_template.md`. Groups, in this order:

A. **Project**: internal title, pid, status (development/production), funding (NIMH? which population, for common data elements — see `../redcap-guide/references/nimh_cde.md`), who maintains it. Who the records are about: research participants (identifier keyword checks on, suggested) or staff/administrative records only (the person may turn the checks off: `identifier_check: "off"`, with the reason in the conventions). How live behaviour is tested: a copy of the project (suggested) or a test record in production when the PI decides (`../redcap-guide/references/known_behavior.md`).

B. **Study structure**: classic or longitudinal (explain: don't use longitudinal if each form is used only once); arms; events in order with schedule; which forms at which events; repeating instruments or events (existing projects: read them from the Project XML and record only the intent; ask whether any repeating form holds more than one kind of entry, e.g. two trainings with different renewal cycles); **form display logic** — is it used or planned (which forms are enabled when, e.g. after eligibility or consent; disabled after withdrawal), and the two general options in its dialog (see `form_display_logic.md`). Existing projects: read the baseline files and confirm with the person.

C. **Conventions**: show `../redcap-guide/lab/lab_conventions.md` as the example. Naming (suggest instrument prefix + two-digit item number, e.g. `phq9_01`); max length (26); choice codes (yesno type for yes/no; published codes for published instruments; lab scales start at 0 or 1); missing data (REDCap Missing Data Codes, explicit "Prefer not to answer", or both); scoring with missing items; **reverse-scored items**: (a) keep the published codes in the item and reverse in the score (suggested), (b) the same plus hidden reversed copies (`_r`) for checking and export, or (c) reversed codes in the item itself — show the pros and cons table in `../redcap-guide/references/build_patterns.md` ("Reverse-scored items") before they choose. **Form protection, two levels** — explain both before asking: (1) `protected_forms`: no change at all (any added, changed or removed field blocks the build and is critical in review); use it for forms that must stay exactly as approved, such as consent forms once enrolling. (2) `data_safe_forms`: no data-destroying changes (deleting or renaming fields, removing or recoding choices, changing field types are critical), while new fields and changes to logic, labels and annotations are allowed; use it for forms holding active data. Protecting every form blocks all work; validate.R warns when protected_forms covers nearly every form.

D. **Harmonization**: match NDA formats? yes / no / don't know yet (see `nda_harmonization.md`; matching happens measure by measure later). If yes: REDCap names = NDA element names, or lab names + mapping file. Harmonize with another project? (they save its dictionary in `harmonization/other/`).

E. **External modules** enabled in this project (Project Setup > External Modules). Offer the module names from `action_tags_modules_v17.6.7.md` as a checklist. "Don't know" leaves `modules_enabled` out of project_settings.json, and module tags then get warnings.

F. **Surveys**: participant-facing titles (neutral, e.g. "Questionnaire 3", or instrument names) vs internal names; required text on survey pages (IRB number, approval/version date, study title, PI/contact, confidentiality statement, crisis resources — where, and on which surveys); missing-item reminder (yes/no); **required fields** — participant surveys: consent and eligibility only (suggested), key items they list, every item, or none; ask what the consent form says about skipping questions; staff forms: key administrative fields (suggested: visit date, completed-by, eligibility decisions); explain how REDCap treats required fields (blocks on surveys, only warns on forms; see "Required fields" in `redcap_rules.md`); branching style (suggested: participant surveys hidden until needed; staff forms shown until excluded; instruments used as both follow the survey style unless they choose otherwise); main device (computer/phone/both); who enters data.

G. **e-Consent**: used? If yes, the questions in `econsent.md`. Record the consent instruments in `econsent_forms` in project_settings.json.

G2. **Survey behavior defaults** by survey type (questionnaires, consent, screening, diaries): Save & Return, return without a code, editing completed responses, confirmation emails, PDF copies, aggregate results. Suggested defaults are in the conventions template; explain each in one line (`survey_behavior.md`). These are what `/redcap-survey-behavior` compares requests with.

H. **Email and alerts**: alerts used or planned? participant emails? Protected Email Mode: all emails / only those with identifier fields / off (`alerts_and_email.md`). Lab rule for alerts to participants: a staff member in CC and a staff address for email-failure errors; ask for the staff email domains (e.g. the lab's institutional domain) and any fields that hold staff addresses, and record them as `staff_email_domains` and `staff_email_fields`. Existing project with alerts: run `check_alerts.R --xml baseline/<xml> --project project_settings.json` and go through the alerts it lists.

I. **Languages**: Multi-Language Management? which languages?

J. **Formatting** (the stylist uses these later): institutional colors as hex codes; logo/header; text size and accessibility needs; layout (alignment; instructions in field notes vs annotations).

K. **Existing projects only**: read the baseline dictionary and describe its current naming and coding patterns. Ask: keep them as the convention for this project, or use new conventions for new fields only? Never retrofit names or codes on fields that hold data.

### 5. Write the files
- `project_conventions.md`: every answer, marked decided / default / don't know yet, plus Open decisions.
- `project_settings.json` from the template: toolkit_version (the first line of `~/.claude/redcap-toolkit/VERSION`), redcap_version, project_status, protected_forms, data_safe_forms, modules_enabled (omit if unknown), missing_data_codes, max_variable_length, nda_matching, nimh_funded, longitudinal, econsent_forms, identifier_check, staff_email_domains, staff_email_fields. Leave `accepted_findings` empty: entries are added later, when the team decides to accept a finding without a change (who decided, when, why).
- Existing project with the XML: run `read_project_xml.R --xml baseline/<xml> --project project_settings.json --dict baseline/<dictionary>` and resolve each XML-* finding with the person.
- Show the person both files and ask them to confirm.

### 6. Setup gate
Setup is complete only when each of these has an answer (an answer of "don't know yet" counts): workspace location, project status, study structure, protected and data-safe forms (existing projects), NDA matching, naming rule. If any has no answer at all, say which and stop.

### 7. Finish
Summarize: workspace path, environment status (R, tests), key decisions, open decisions. Next steps: existing project → `/redcap-review` on the baseline dictionary; new project → `/redcap-build` to draft the first instruments. Remind them to start Claude Code in the workspace folder for project work.
