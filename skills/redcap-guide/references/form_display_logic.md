# Form display logic (FDL)

Form display logic turns whole instruments on or off for a record (and, in longitudinal projects, for an event) based on a condition. It is set in the Online Designer (Form Display Logic), which also has an option to upload or download all conditions as a CSV file. The toolkit drafts that CSV in `/redcap-survey-behavior` and checks it; a person uploads it.

Source for the file format: a community REDCap knowledge-base article on the Form Display Logic CSV (its authors checked it against REDCap 17.6.5 source code). Always compare with a file downloaded from your own project before drafting; if the headers differ, the download wins.

## The CSV

| Column | Meaning |
|---|---|
| form_name | Instrument name as in the data dictionary |
| event_name | Longitudinal projects only: a unique event name, or blank for every event where the form is used. A classic project rejects a file that has this column. |
| control_condition | REDCap logic, same syntax as branching logic. True = form enabled, false = disabled. |
| apply_to_data_entry | `y` or `n`: applies to normal data entry |
| apply_to_survey_autocontinue | `y` or `n`: applies to survey auto-continue |
| apply_to_mycap_tasks | `y` or `n`: applies to MyCap tasks |

- Flags must be lowercase `y` or `n`; anything else (Y, yes) is read as `n`. A row with all three flags `n` is rejected.
- Rows with exactly the same condition text become one condition covering all their forms and events, and the first row's flags are used for all of them. Word conditions differently when flags must differ.
- Several rows for the same form combine with OR. For AND, write one condition with `and`.
- Empty-string comparisons (`[x] <> ""`) are stored with doubled quotes inside the CSV. Opening and re-saving the file in a plain text editor or Excel can break them; let the scripts and the builder write the file.

## How uploads behave (important)

- **Replace all.** An upload replaces every existing condition. Forms not in the file lose their form display logic. A draft must therefore contain the full set: the baseline conditions plus the changes.
- **All or nothing.** If any row has an error, nothing is saved.
- **Not part of Draft Mode.** In a production project an upload takes effect immediately. Upload it only after the dictionary changes it depends on are live (fields used in a condition must exist), and test new conditions in a development copy first.
- Two general options sit in the Form Display Logic dialog, not in the CSV (in recent versions: whether forms that already hold data stay enabled, and whether disabled forms are hidden). An upload of an empty file resets them. Check their current wording on our server and record the project's choice in project_conventions.md.

## Common designs

- Follow-up forms only after eligibility or consent: `[eligible] = '1'` (fields on the screening form).
- Stop data entry after withdrawal: `[withdrawn] <> '1'`, with `withdrawn` on a form that stays enabled.
- Visit-specific forms: enable visit forms only when the visit happened, e.g. `[visit_status] = '1'` at that event.
- Staff-only forms by role: `[user-role-name] = 'coordinator'`. Use role names, not `[user-role-id]`, because role IDs change when a project is copied.
- Avoid conditions that depend on fields of the form being controlled: if the condition turns false, the form can lock itself [FDL-SELF].
- Survey auto-continue skips disabled surveys when `apply_to_survey_autocontinue` is `y`; check the participant's path through the surveys still makes sense.

## Checks

Script (`validate.R --fdl drafts/<cs>/FormDisplayLogic.csv --fdl-old baseline/<file>.csv`, plus `--events`/`--mapping` in longitudinal projects):
FDL-FORM (unknown form), FDL-EVENT (unknown event, or form not on that event), FDL-FLAG (not lowercase y/n, or all n), FDL-LOGIC (blank condition) and all LOGIC-* checks on each condition, FDL-SELF, FDL-MERGE (same text, different flags), FDL-DROPPED (a form loses its conditions compared with baseline), FDL-COLUMNS (event_name in a classic project).

Reviewer (reading): conditions match the request and the study plan; no one is locked out of a form that already holds data; staff can still reach forms needed for safety reporting; the survey path still works; the upload order (dictionary first, then FDL) is in setup_steps.md.
