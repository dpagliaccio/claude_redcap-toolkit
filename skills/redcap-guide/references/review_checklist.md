# Review checklist and report format

Used by redcap-reviewer. Two layers:

1. **Script checks** (validate.R, diff.R, check_settings.R, check_nda.R, read_project_xml.R): rule checks a script can do exactly. When `baseline/` has a metadata-only Project XML, run validate.R with `--xml` (repeating setup, current form display logic, fields used by alerts, reports and survey settings) and `--old <baseline dictionary>` (only new or changed findings are listed; the report counts the unchanged ones). If R is not available, say "Script checks skipped (R not available)" at the top of the report and do the rule checks by reading, marking them "checked by reading only".
2. **Reading checks** (below): meaning, intent and fit to the plan. Scripts cannot do these.

## Severity

- **critical**: REDCap will reject the file, data will be lost or misread, a protected form changed, or the draft does something the person did not ask for. Blocks upload.
- **warning**: likely mistake or risk; the person must look and decide.
- **suggestion**: improvement; optional.

A draft passes when there are no critical findings and every warning has a decision from the person (accepted, fixed, or recorded as intended).

## Reading checks

### 1. Matches the request and the plan
- Does the draft do what the change request (drafts/<changeset>/request.md) asked, and nothing else?
- Study structure in project_conventions.md (classic or longitudinal, arms, events, schedule, form-event mapping, repeating instruments): do the dictionary, events, arms and mapping files in the draft match it? Every form placed on the events the plan says; event names in logic exist.
- Repeating setup: compare validate.R's "Repeating setup" note (from the Project XML) with what project_conventions.md and request.md say. A contradiction (e.g. conventions say every form repeats, the setup does not) is a warning and an open decision; the REDCap setup is the fact, the conventions say the intent.
- If anything in the plan is "don't know yet", say which checks depended on it.

### 2. Protected forms and existing data
- No change to forms listed in project_settings.json `protected_forms` [DIFF-PROTECTED, PROTECTED-MISSING].
- On projects with data: no renamed fields, no removed or recoded choices, no type changes, no meaning changes to labels. Read diff.R's table and explain each critical or warning row in plain words.
- Requested deletions: diff.R run with `--spec` rates fields in the spec's `approved_deletions` as DIFF-REMOVED-APPROVED (warning, gated on Draft Mode showing no data). Check each one against request.md: the person asked for it and confirmed the field holds no data. Anything else removed stays critical.
- Protection levels: `protected_forms` blocks every change (DIFF-PROTECTED); `data_safe_forms` allows new fields and changes to logic, labels and annotations but blocks deletions, renames, recodes and type changes. PROTECTED-ALL (nearly every form protected) usually means data_safe_forms was meant.
- Where changed fields are used: for every field deleted, renamed or whose output changes, run `find_refs.R --dict <draft> --xml <baseline XML> --field <names>` and check each place it lists, including "text" matches (quoted names in logic, wording) that validate.R does not read.
- Alerts that email participants: staff member in CC and a staff email-failure address (lab rule; `check_alerts.R` on a draft alerts CSV gives critical findings, on the Project XML warnings for alerts already in REDCap) [ALERT-STAFF-CC, ALERT-EMAIL-FAILED].
- Fields used outside the dictionary (validate.R with `--xml`): a deleted or renamed field still used by an alert, report, dashboard, survey setting, e-Consent setting or the current form display logic [LOGIC-FIELD naming an alert/report/survey, XML-FIELD, XML-PIPE, XML-FORM, FDL-FORM]. Say what breaks and what the person must update in REDCap after upload.

### 3. Identifiers
- Read every text, notes and file field label for meaning: could a person enter something identifying? (e.g. "Where should we mail your gift card?" is an address.) Script check IDENT-POSSIBLE catches keywords only.
- Record ID must not contain identifying information.
- Warn only; the person decides.
- If `identifier_check` is "off" in project_settings.json, check that project_conventions.md gives the reason (e.g. the project holds staff records only). Still flag anything that could identify a research participant.
- Accepted findings (project_settings.json `accepted_findings`) are listed in the script report but not counted. Do not raise them again; mention them in one line. If the draft changes the field an accepted finding is about, check the reason still holds.

### 4. Logic and calculations
- Branching does what the request says (right codes, right direction, and/or as intended).
- Branching style matches project_conventions.md (participant surveys: hidden until needed; staff forms: shown until excluded, unless the project chose otherwise).
- Scores: correct items, missing-data rule stated (e.g. prorate if ≤1 item missing) and implemented.
- Reverse-scored items: the reversed items match the scoring key the person supplied; the project's approach (project_conventions.md) is followed; nothing is reversed twice (reversed codes in the item and again in the formula); `_r` copies, if used, are hidden and correct.
- Calculations that use dates: units and direction correct (datediff).
- Calculated fields with branching follow build_patterns.md "Calculated fields and branching logic" [CALC-BRANCHING]: hidden helpers have no branching; visible ones use the branching condition as the formula's outer if() with '' as the false branch (KB-008). A critical CALC-BRANCHING blocks upload unless it is an accepted finding.
- `[x]` without an event name, used on a form whose events never include x's form, is always blank there [LOGIC-OTHER-EVENT]; the fix is `[event_name][x]`.
- Instance references (`[x][last-instance]`, `[x][n]`, `[form-url:f][new-instance]`) only on repeating forms [REPEAT-INSTANCE]; if a form holds more than one kind of entry, check that "last instance" picks the entry the design means.

### 4b. Required fields
- Required fields follow the project's policy (project_conventions.md); validate.R's note lists the required fields by form.
- Participant surveys: nothing sensitive is required without a "Prefer not to answer" choice; required items fit what the consent form says about skipping questions; the survey does not combine "everything required" with a missing-item reminder.
- Items the study cannot do without (consent, eligibility, safety follow-up per protocol) are required where the policy says.
- Staff forms: key administrative fields are required.
- Script checks REQUIRED-NOT-INPUT and REQUIRED-HIDDEN explained.

### 5. Names, codes and conventions
- Naming follows project_conventions.md, then lab_conventions.md.
- Choice codes follow the published instrument where one exists; otherwise lab conventions. yes/no uses the yesno type.
- Missing-data handling follows project_conventions.md.

### 6. Instrument content
- Item wording and response options match the source the person supplied, exactly. Flag any wording the builder could not trace to a source.
- No copyrighted item text that the person did not supply.
- Consent text unchanged unless the change request is about consent and names an IRB-approved version.

### 7. NIMH common data elements (if NIMH-funded; see nimh_cde.md)
- Required measures present for the study population, or a recorded reason they are not.

### 8. NDA (if project_settings.json `nda_matching` is "yes"; see nda_harmonization.md)
- check_nda.R output read and explained. Overrides recorded with a reason count as accepted.
- New fields on NDA-mapped instruments have mapping rows.

### 9. Action tags and modules
- Tags do what the request needs; module tags only for modules in `modules_enabled`.
- @HIDDEN vs @HIDDEN-SURVEY vs @HIDDEN-FORM chosen deliberately.

### 10. Surveys and styling (when the draft includes Survey Settings or CSS)
- check_settings.R: only design columns changed [SET-BEHAVIOR-CHANGED]; every SET-THEME-ID warning resolved (theme confirmed on this server, or theme blank with colors set).
- "Settings across surveys" table: copy it into the report. For each design setting that still differs between surveys, say whether request.md says the difference is intended; list the rest under Open decisions. Behaviour settings that differ (e.g. Save & Return on some surveys only) go under Open decisions for the person to confirm.
- Participant-facing titles follow the project's choice (neutral titles if chosen).
- Required survey text (IRB number, version date, contact, crisis resources) present where project_conventions.md says.
- Colors: text/background contrast at least 4.5:1 for body text (WCAG 2.1 AA).
- CSS: no `<style>` tags; targets field IDs where possible; marked "re-check after REDCap upgrades".

### 10a. Survey behavior changes (when the change folder has behavior_changes.json; see survey_behavior.md)
- check_settings.R run with `--planned` and `--dict`: every behavior change is in the plan with the same value; nothing else changed; values are allowed.
- Each change matches request.md, and the reason is recorded. Name each change's tier in plain words (what participants or staff will notice).
- BEH-* findings explained; conflicts with the project's survey behavior defaults, e-Consent, Protected Email Mode or required survey text listed as decisions.
- setup_steps.md covers upload order, that changes take effect at once, and people part-way through a survey.

### 10b. Form display logic (when the draft includes FormDisplayLogic.csv; see form_display_logic.md)
- validate.R run with `--fdl` (and `--fdl-old` against the baseline file).
- The draft holds the full set of conditions (an upload replaces all); no form loses its conditions by accident [FDL-DROPPED].
- Conditions do what the request and study plan say; no form that already holds data gets locked; safety-reporting forms stay reachable.
- setup_steps.md says to upload the dictionary first and FDL after, and that FDL is live immediately in production.

### 11. Alerts and e-Consent (when the draft includes them; see alerts_and_email.md, econsent.md)
- Alerts that email participants follow the project's Protected Email Mode choice.
- No identifiers piped into emails unless the project allows it and Protected Email Mode covers it.
- e-Consent prerequisites listed in setup_steps.md for the person to do in REDCap.

### 12. Live behaviour (see known_behavior.md)
- Before marking anything "live behaviour, untested", look in `references/known_behavior.md` and the workspace's `known_behavior.md`. Answered for the same REDCap major.minor version: cite the ID, no finding. Other version: keep it as a test item. Open: keep it as a test item.
- The change folder has `test_results.md` listing the live tests the draft needs (open KB items it relies on, setup_steps that change behaviour, conditions the scripts cannot evaluate). Missing tests: warning.
- If calculations or branching change, test_results.md has "existing record" rows (records created in the copy before the draft is uploaded), and production-only checks (e.g. Draft Mode shows no data in a field to delete) are marked "production gate".
- If calculations change, setup_steps.md has the Data Quality rule H caution (build_patterns.md).

### 13. Notes describe the current draft
- `build_notes.md` and `setup_steps.md` describe the draft as it is now, with round history only at the end. Statements that contradict the current files (old field counts, "not ready", "rebuild needed", steps for a design that changed): warning.
- `script_checks.md` and `diff_vs_baseline.md` exist and were made from the current files (the builder saves them with `--report`). If they are missing or older than the CSV, run the scripts yourself and say so.

## Drift review (`/redcap-review drift`)

Compares fresh downloads (in the drift change folder) with the last confirmed files in `baseline/`:
- `diff.R --old baseline/<dictionary> --new <fresh dictionary>`; `check_settings.R --new <fresh Survey Settings> --old baseline/<Survey Settings>` (behaviour changes and the settings table); `read_project_xml.R --xml <fresh XML> --old baseline/<XML>`.
- For each difference: is there a CHANGELOG.md entry? Logged: fine. Not logged: drift; report what changed (e.g. a form enabled as a survey with REDCap defaults, outside the project's standard settings) and whether it breaks a project convention.
- Report under Critical only what breaks data entry or loses data; other drift is a warning for the person to log or undo.

## Report format

Save as `drafts/<changeset>/review_report.md` (the workflow saves it; the reviewer returns the text).

```markdown
# Review: <changeset>
Date: <YYYY-MM-DD> | Reviewer: redcap-reviewer | Files: <list>
Script checks: ran (toolkit and name-list versions as printed by the scripts) | skipped (R not available)
Tester: <passed / failed (review unreliable) / skipped>

## Result
PASS | PASS WITH WARNINGS | FAIL — one sentence.

## Critical
| # | Where (form / field / row) | Problem | Suggested fix |

## Warnings
| # | Where | Problem | Suggested fix |

## Suggestions
| # | Where | Suggestion |

## Open decisions
- Items the person must decide (including "don't know yet" items from setup that affect this draft).

## Live tests
- Tests the person must do after upload (KB IDs, or new questions to add to known_behavior.md), matching test_results.md.

## Not checked
- Anything skipped and why (no events file, R missing, turn limit reached, ...).
```

Keep findings specific: name the field, the row, what is wrong, and the fix. Do not repeat a script finding without adding what it means for this project.
