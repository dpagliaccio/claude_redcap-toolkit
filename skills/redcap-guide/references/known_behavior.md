# Known REDCap behaviour (live-tested)

Scripts and reviewers read exported files; they cannot see what REDCap does at run time. This register records questions about run-time behaviour that were answered by a live test, with the REDCap version, so later reviews do not flag them again as "untested". It also lists open questions, so a draft that depends on one gets a live test.

Two layers:

- **This file** (in the toolkit): behaviour that holds for any project on the server. The lab updates it through its toolkit repository (pull request), after a person has confirmed the test.
- **`known_behavior.md` in a project workspace** (from `../../redcap-setup/templates/known_behavior_template.md`): results that may depend on the project's settings. Close-out (`/redcap-closeout`) adds answered tests there from `test_results.md`; copy a result here when it is not project-specific.

## How to use it

- **Reviewer:** before writing "live behaviour, untested", look here and in the workspace register. An answered entry for the same REDCap major.minor version (e.g. 17.6) counts as checked: cite its ID instead of raising a finding. A different version: say the entry may not hold and keep it as a test item. An open entry: add it to the test items.
- **Builder:** avoid designs with a known problem; when a draft relies on an open question, add a test for it to `test_results.md` in the change folder.
- **Close-out:** for each filled row in `test_results.md` that answers a question, add or update an entry (status, answer, version, date, how tested).

Entry fields: ID, question, status (answered / open), answer, REDCap version, date, how tested, toolkit rule (if any).

## Answered

### KB-001 Calculated fields hidden by @HIDDEN but also given branching logic
- **Status:** answered (observed in production).
- **Answer:** REDCap filled the calculated values although branching logic hid the fields, and the first test record raised REDCap's prompt about fields being hidden that hold values, offering to erase them. Cause: 52 `@HIDDEN` calc / `@CALCTEXT` helper fields that also had branching logic.
- **REDCap version:** 17.6.x (the project's metadata XML of the same day reports 17.6.10). Project option PreventBranchingEraseValues was 0 (off).
- **Date / how tested:** 2026-12-13, lab project pid 1520, one test record entered after upload.
- **Toolkit rule:** validate.R `CALC-BRANCHING`; build_patterns.md "Calculated fields and branching logic". Untested: the same design with PreventBranchingEraseValues = 1.
- **Also seen (2026-12, same server):** 50 visible `@CALCTEXT` fields with branching whose formula's outer `else` returned text ('Not assessed ...'): the prompt appeared whenever the branching was false; clinicians reported it.

### KB-008 Calculated field that keeps its branching but returns '' whenever the branching hides it
- **Status:** answered (live-tested).
- **Answer:** no erase prompt. The formula's outer `if()` uses the branching condition and returns `''` when it is false. This also held on existing records that already held a value stored before the change: no prompt when the form was opened.
- **REDCap version:** 17.6.10, PreventBranchingEraseValues = 0.
- **Date / how tested:** 2026-12 (reported 2026-12-15), production project, after a toolkit change cycle.
- **Toolkit rule:** validate.R `CALC-BRANCHING` treats this pattern as safe (counted in a note, no finding).

## Open (not tested yet)

| ID | Question | Why it matters |
|---|---|---|
| KB-002 | Does `[form-url:<form>][last-instance]` (or `[new-instance]`) open the expected instance of a repeating form? | Links to the latest entry in summaries and dashboards |
| KB-003 | Is `[arm-number]` available inside calculations (calc, @CALCTEXT)? | Arm-specific scoring or summaries |
| KB-004 | Does piping a field value into an HTML `style` attribute in a label work (e.g. colour by status)? | Status colours in summary forms |
| KB-005 | Does piping `[record_id]` or another field from a form in a different arm show a value? | Cross-arm summaries |
| KB-006 | Are `@HIDDEN-SURVEY` fields kept when a participant leaves with Save & Return and comes back? | Hidden scores and helpers on long surveys |
| KB-007 | Does `[survey-url:<form>]` in a field hidden by branching create a participant or response row? | Hidden link fields on staff forms |
| KB-009 | Does Data Quality rule H's fix rewrite stored `@CALCTEXT` / `@CALCDATE` values (for example a finished note built by a calculation) to what the formula gives now? Reported in use 2026-12-15; no recorded test yet. | Calculations that build "final" text; see build_patterns.md "Data Quality rule H" |

## How to test live behaviour

**Preferred: a copy of the project.** Project Setup > Other Functionality > Copy the project, without records. Then:
1. If the change alters calculations or branching: **before** uploading the draft to the copy, create test records that hold the values the current design produces (existing-record tests). Most problems with calculations and branching show up on records that already hold values, not on new ones.
2. Upload the draft to the copy.
3. Open the existing test records (rows marked "existing record"), then create new test records (rows marked "new record"), and go through `test_results.md`.
4. Delete the copy or keep it as the lab's test project. Production stays untouched.

Some checks only mean something in production, because a copy has no real records: for example REDCap's Draft Mode summary showing that a field to be deleted holds no data. `test_results.md` marks these rows "production gate"; they are done during the upload, before submitting.

**Short version, when the PI decides to test in production:** test straight after upload with one clearly named test record (e.g. `TEST-<date>`), only the items in `test_results.md`; then delete or mark the test record as the lab's policy says. Record "tested in production (PI decision)" in the CHANGELOG Exceptions column.

Either way, write each result in `test_results.md` with the date and the REDCap version shown in the page footer or the address bar.
