# Changelog

## 0.4.1 — 2026-12-15

- **Lab rule for alerts that email participants:** new `check_alerts.R` (module `rc_alerts.R`). An alert that emails a participant (a piped field or a participant smart variable in To, CC or BCC) must CC a staff member (ALERT-STAFF-CC; BCC does not count) and set "Email to send email-failure errors" to a staff address (ALERT-EMAIL-FAILED). A draft alerts CSV gives critical findings; alerts already in REDCap (Project XML, also shown in `read_project_xml.R`) give warnings. Who counts as staff: new project settings `staff_email_domains` and `staff_email_fields`. Setup asks for them; builder and reviewer run the check; lab_conventions.md and alerts_and_email.md state the rule.
- **Fix:** the Project XML's `email_failed` alert attribute was wrongly treated as a send log and ignored in drift checks; it is the email-failure setting and is now compared. Alerts with `email_deleted="1"` are no longer skipped in reference checks (in a 17.6.10 export the flag was 1 on alerts that were still sending).
- Tests: AL01–AL04 (109 script tests).

## 0.4.0 — 2026-12-15

From the issues found in the first full cycle on a production project (workspace review, build, review, upload, close-out; REDCap 17.6.10).

- **False XML drift from survey logos (1):** REDCap gives each embedded file (`<redcap:OdmAttachment>`) a new ID on every export. Drift checks now compare the attached file's content (name, type, size, checksum) for any attribute that points at an attachment, so unchanged logos are no longer reported; a changed file still is.
- **Searching without Grep/Glob (2):** new `find_refs.R` lists every place a field or phrase is used: dictionary columns, Project XML (survey settings and texts, alerts, reports, dashboards, PDF snapshots, e-Consent, project settings, repeating and event labels, form display logic), Survey Settings and form display logic CSVs. Each match is a reference, a smart-variable argument or plain text (e.g. inside quotes in logic). Builder and reviewer run it for every deleted, renamed or changed field; the guide no longer assumes Grep or Glob exist.
- **CALC-BRANCHING split by what REDCap does (3):** the formula's outer `if()` is parsed. Same condition as the branching with `''` as the false branch: safe (KB-008, live-tested: no prompt, also on existing records), counted in a note. Outer `else` that returns a value: critical (prompt certain). No outer `if()`, or @CALCDATE: critical. `''` but a different condition: warning. @HIDDEN plus branching stays critical, except when the formula is already in the safe pattern: then a warning (with plain @HIDDEN the branching adds nothing and should go). New KB-008; build_patterns.md rewritten.
- **Two protection levels (4):** `data_safe_forms` in project_settings.json allows new fields and changes to logic, labels and annotations but makes deletions, renames, recodes and type changes critical; `protected_forms` still blocks every change. validate.R warns (PROTECTED-ALL) when protected_forms covers nearly every form. Setup explains both levels.
- **[x] without an event name (5):** LOGIC-OTHER-EVENT flags branching, calculations and @CALC* that use `[x]` on a form whose events never include x's form (always blank there), from the mapping or the Project XML.
- **Accepted findings and requested deletions (6):** `accepted_findings` in project_settings.json (check, field, reason, decided_by, date): matching findings are listed under "Accepted findings (not counted)" and left out of counts and exit status (validate, diff, check_settings, check_nda). `approved_deletions` in spec.json plus `diff.R --spec`: a requested deletion is a warning gated on Draft Mode showing no data (DIFF-REMOVED-APPROVED); other removals and look-alike renames stay critical.
- **Toolkit version (7):** validate.R and status.R warn (TOOLKIT-OLD) when the computer's toolkit is older than the workspace's `toolkit_version`; close-out updates it. The installer warns when the toolkit sits in a temporary-looking folder (Downloads, Desktop, temp).
- **Placeholders (8):** setup fills `<PROJECT TITLE>` (from the Project XML, which `read_project_xml.R` now prints) and `<PID>`; status.R warns about any left (STATUS-PLACEHOLDER).
- **Live tests on existing records (9):** the test template marks rows new record / existing record / production gate and says to create existing-record test data in the copy before uploading; the builder adds existing-record rows when calculations or branching change. known_behavior.md "How to test" updated.
- **Read-only reviewer (10):** the guard's new `bash readonly` mode (reviewer, tester) blocks `--report`, `--out`, `--out-dir` and mkdir, so reviews no longer leave files in change folders.
- **Smaller fixes (11–16):** diff.R labels are neutral ("Old"/"New") with `--label-old/--label-new`; `--report` may also write into `history/`; CHANGELOG pattern for changes made in REDCap with no change folder (close-out, drift review, template); read_project_xml.R warns when the server version has no name lists (XML-NAMES-VERSION) and status.R when project_settings.json's version has none, with a refresh plan in updating_references.md; diff.R and setup_steps carry a Data Quality rule H caution when calculations change (KB-009 open); review-only folders get an archive step and a status.R reminder (STATUS-REVIEW-OPEN).
- Independent review fixes before release: find_refs.R only searches a file given as --settings if it has REDCap's survey setting columns; a critical finding is accepted only by an entry marked `"severity": "critical"`; "no longer occurs" notes for accepted findings only in validate.R; TOOLKIT-OLD also shows with `--old`; `if([x]='', '', f([x]))` is a warning, not critical; a hidden calculated field in the safe pattern is a warning (see below); escaped quotes inside formulas parse; `[x]='1'` and `[x]=1` compare equal; attachment comparison only for file-like attributes; `--report` will not overwrite a file in history/; the read-only guard also catches quoted or escaped `--report`.
- Tests: 105 script tests (new CB01–CB03, EV01, PR01–PR02, AD01, AC01, VS01, DF01, FR01–FR02, X06, W03–W04; T30 now expects critical); guard tests 69.
- Install: link installs need only `git pull` (or unzipping over the folder), then a restart of Claude Code so the changed agent hooks load; copy installs re-run `bash install.sh --copy`. No new skills or agents.

## 0.3.0 — 2026-12-13

From the evaluation of the first production run (lab1520). Items 2 (look-back design question) and 6 (template-generated rows) of that evaluation were left out as project-specific.

- **Calculated fields with branching** (the live failure): validate.R `CALC-BRANCHING` — a calc, @CALCTEXT or @CALCDATE field with branching logic is a warning, and critical when it also has @HIDDEN, @HIDDEN-SURVEY or @HIDDEN-FORM. New build pattern "Hidden helper fields": no branching, condition inside the formula.
- **Project XML (metadata only)**: new `rc_xml.R` and `read_project_xml.R`. Reads the repeating setup, events and mapping, form display logic, project options (e.g. PreventBranchingEraseValues, Missing Data Codes), surveys, e-Consent, alerts, reports, dashboards, PDF snapshots and user roles. Refuses any XML that contains record data. Compares with project_settings.json (XML-VERSION, XML-LONGITUDINAL, XML-ECONSENT, XML-MISSING-CODES) and the dictionary (XML-DICT); `--old` compares two XML files (XML-DRIFT-*); `--out-dir` writes events, mapping, repeating setup and form display logic CSVs.
- **validate.R --xml**: uses the XML's events, mapping and repeating setup (longitudinal projects), checks the current form display logic against the draft, and checks fields used outside the dictionary: alert conditions and messages, survey settings, report logic and field lists, dashboards, PDF snapshots, e-Consent and project settings (LOGIC-FIELD naming the alert/report, XML-FIELD, XML-PIPE, XML-FORM). `--repeating FILE` reads a repeating setup CSV instead.
- **Repeating setup checks**: REPEAT-INSTANCE (`[x][last-instance]`, `[x][n]`, `[form-url:f][new-instance]` on a form that does not repeat), REPEAT-FORM, REPEAT-EVENT, REPEAT-MAP. Piping in labels is now read inside HTML attributes (href="...").
- **Less noise**: `validate.R --old <baseline dictionary>` lists only new or changed findings and counts the unchanged ones (exit status still counts unchanged critical findings). project_settings.json `identifier_check: "off"` skips IDENT-POSSIBLE and IDENT-FREE-TEXT, with the reason in project_conventions.md.
- **Known-behaviour register**: new `references/known_behavior.md` (KB-001: the erase prompt; six open questions; how to test in a copy of the project or, when the PI decides, in production). Workspaces get `known_behavior.md`; change folders get `test_results.md` (template). The reviewer checks the registers before calling anything untested.
- **Agents can look around and run their own checks**: the guard allows `ls` and `pwd`; the builder and stylist run build → validate → diff themselves and save the output with the new `--report` option (validate, diff, check_settings, check_nda, read_project_xml, status; inside drafts/ only). Workflows check that script_checks.md exists before review and never tell the builder to skip the scripts.
- **Agent notes pinned to the workspace root**: the guard allows notes only in `<workspace>/.claude/agent-memory/<agent>/`, where `<workspace>` holds project_settings.json and is not inside drafts/ or history/. Notes in drafts/, change folders or history/ are blocked (they were lost when folders moved). The builder merges stray notes it finds.
- **Notes stay current**: builder and stylist rewrite build_notes/style_notes, setup_steps and test_results in full each round, with round history at the end; reviewer checklist section 13; status.R flags "not ready"/"rebuild" text in folders whose review passed.
- **Close-out and drift**: new `status.R` (change folders vs CHANGELOG, blank test sheets, stale notes, stray agent notes, baseline older than the last upload, missing Project XML); new `/redcap-closeout` workflow; `/redcap-review drift` compares fresh downloads with the last confirmed baseline; CHANGELOG template gains an Exceptions column.
- **Start folder**: every workflow checks first that Claude Code was started in the workspace and stops if not. Scripts name the current folder when a file is not found.
- Tests: 90 script tests (new T29–T30, U14–U15, R01–R02, V01–V02, X01–X05, W01–W02; synthetic `project_test.REDCap.xml` fixture); guard tests 59 (notes pinned to the workspace root, ls/pwd).
- Install: re-run `bash install.sh` once so the new /redcap-closeout skill is linked.

## 0.2.2 — 2026-12-12

- Text: all script output (reports, test results, messages) is now printed as UTF-8 bytes, so special characters show correctly even when R has no UTF-8 language setting. Files were already written this way since 0.1.4.
- Agent notes: builder, stylist and innovator keep their notes in `<workspace>/.claude/agent-memory/<agent>/MEMORY.md` and read them explicitly, so notes work even when the session was started in another folder. The guard allows each agent its own notes folder in any toolkit workspace; new workspaces pre-approve edits there.
- Version: a VERSION file at the top of the toolkit is the single source; scripts print it, setup records it. README, templates and the review report format no longer hard-code a version.
- Theme IDs: SET-THEME-ID is now critical for IDs other than the built-in 1-10 (they may not upload); built-in IDs stay a warning. IDs confirmed to work on the server can be listed in `extra_theme_ids` in project_settings.json.
- Safety: the agents' hook commands now fail closed. If `~/.claude/redcap-toolkit` is missing, moved or points to a different toolkit, every guarded action is blocked with a message to re-run install.sh. Before this, a missing guard script let actions through.
- Installer: identifies the toolkit by a `toolkit.id` file. It refuses to run from a folder that is not the REDCap toolkit (e.g. another toolkit built from a copy of this one), and replaces only links that belong to a REDCap toolkit folder or are broken; links into other folders are left alone.
- Tests: S08 updated (75 script tests); guard tests now 41, including workspace notes and fail-closed hook commands.

## 0.2.1 — 2026-12-12

- Installer: re-running install.sh from a new folder now replaces links left by an earlier install from another folder, including broken links after that folder was moved or deleted (e.g. installed from Downloads, then Downloads cleaned up). Files and links that are not the toolkit's are still left alone.
- README and install.sh header: explain that a link install keeps the files in the install folder (keep it somewhere permanent), and that --copy puts everything in ~/.claude.

## 0.2.0 — 2026-12-12

- New workflow /redcap-survey-behavior for survey behavior and access: Save & Return, return codes, editing completed responses, Survey Login, limits and expiration, auto-continue, confirmation emails and PDF copies, aggregate results, turning surveys on or off, and form display logic (moved here from /redcap-build). redcap-builder drafts it in a new mode.
- New script apply_behavior.R (behavior columns only; refuses design columns, mirroring apply_settings.R). check_settings.R takes --planned behavior_changes.json: planned changes are listed in a "Behavior changes" table with their risk tier; any other behavior change, or a different value, is critical. --dict/--project/--events/--mapping check auto-continue logic and confirmation-email piping.
- New rule checks: BEH-SAVE-RETURN, BEH-ECONSENT-EDIT (critical), BEH-CODE-BYPASS, BEH-EDIT-COMPLETED, BEH-VIEW-RESULTS, BEH-PDF, BEH-STOP-DELETE, BEH-SURVEY-OFF, BEH-EXPIRED, BEH-LOGIN, BEH-EMAIL-IDENT; SET-PLAN-MISSING.
- New reference survey_behavior.md; setup records e-Consent instruments (econsent_forms) and survey behavior defaults by survey type; reviewer checklist section 10a.
- /redcap-build no longer drafts form display logic; it hands off to /redcap-survey-behavior after the dictionary upload.
- Tests: S10–S14 (75 tests in total).
- Install: re-run `bash install.sh` once so the new /redcap-survey-behavior skill is linked.

## 0.1.7 — 2026-12-12

- check_settings.R ends with "Settings across surveys": a table of every setting that differs between surveys (most common value, which surveys differ, design or behaviour), long text such as CSS, completion text and emails grouped into versions with a preview, and settings that are the same everywhere but differ from REDCap's documented default. Font and theme codes are shown with their names.
- /redcap-style shows this table for the baseline and asks which differences are intended; the reviewer copies it into the report and lists unexplained differences as open decisions; the stylist records intended differences.
- Tests: S09 (70 tests in total).

## 0.1.6 — 2026-12-12

- check_settings.R warns (SET-THEME-ID) on every survey row that sets a theme ID, built-in or not, changed or not, so theme problems are caught before upload. IDs outside 1–10 are named as possibly server- or user-specific saved themes; rows that also set theme_* colors say so. A non-numeric theme stays critical (SET-VALUE).
- Stylist guidance and review checklist: prefer a blank theme with the 8 colors set.
- Tests: S08 (69 tests in total).

## 0.1.5 — 2026-12-12

- New reference survey_settings_csv.md from our server's Survey Settings import help: every column with its allowed values (Y/N flags, text sizes, font and theme codes, required-field display, text-to-speech voices, repeat-button positions) and how the import behaves.
- apply_settings.R refuses values REDCap does not accept; check_settings.R flags them (SET-VALUE, critical) in changed design cells.
- Fix: a survey left out of a Survey Settings draft is no longer critical. REDCap keeps the current settings of surveys not in the file, so drafts may list only the surveys they change.
- Test fixtures use Y/N as REDCap does. Tests: S05–S07 (68 tests in total).

## 0.1.4 — 2026-12-12

- Fix: with R in a "C" locale (no LANG set), build.R and apply_settings.R wrote special characters as literal codes (`<U+00A0>` for non-breaking spaces, `<U+00E9>` for é), changing fields that were not meant to change. CSVs are now written byte for byte as UTF-8, and the scripts switch to a UTF-8 locale when one is available.
- New checks: ENCODING-ESCAPE (validate.R, critical), DIFF-ENCODING (diff.R, critical), DIFF-WHITESPACE (diff.R, warning: only spaces changed, e.g. non-breaking spaces lost), SET-ENCODING (check_settings.R, critical).
- Builder: never repairs built CSVs by hand; stops and reports instead.
- Tests: U12 (writing in a C locale keeps accents, non-breaking spaces, quotes and commas), U13 (encoding damage caught). Test report shows the text locale.

## 0.1.3 — 2026-12-12

- Guard: fixes agents being blocked from writing when the workspace is not the folder Claude Code was started in. Writes are now allowed in `drafts/` of the start folder or of any toolkit workspace (a folder holding project_settings.json). Paths through symlinks (e.g. cloud-synced folders) and macOS upper/lower-case differences are handled, and new change folders work before they exist. `mkdir -p` inside drafts/ is allowed. Block messages now give the reason and the real path tried.
- Workspace settings template pre-approves edits in drafts/ (`Edit(/drafts/**)`), so builder and stylist writes do not wait on a permission prompt.
- Builder and stylist: report the exact message when a write is blocked instead of trying other ways.
- Guard tests: 24 (8 new).

## 0.1.2 — 2026-12-12

- Required fields: setup asks the project's policy (participant surveys and staff forms; what the consent form says about skipping questions); new "Required fields" section in redcap_rules.md; reviewer checklist section 4b; builder follows the policy. New script checks REQUIRED-NOT-INPUT (required on calc/descriptive) and REQUIRED-HIDDEN (required plus @HIDDEN/@READONLY tags); validate.R lists required fields by form.
- Reverse-scored items: setup asks the approach (keep published codes and reverse in the score; add hidden `_r` copies; or reversed codes in the item) with a pros/cons table and formulas in build_patterns.md; build interview asks for the scoring key; reviewer checks against it; NDA note.
- Form display logic: new reference form_display_logic.md (CSV columns, replace-all upload, not in Draft Mode, common designs); builder drafts the full FormDisplayLogic.csv; validate.R --fdl/--fdl-old with checks FDL-FORM, FDL-EVENT, FDL-FLAG, FDL-LOGIC, FDL-SELF, FDL-MERGE, FDL-DROPPED, FDL-COLUMNS; setup and build ask about it; upload order in /redcap-build.
- Tests: fixtures t27, t28; form display logic tests F01–F03.

## 0.1.1 — 2026-12-12

- First runs on macOS (R 4.4.0, jsonlite 2.0.0): 58/58 script tests, 16/16 guard tests, 3/3 reviewer agent tests passed. In Claude Code, the five agents are found, and the guard hook in an agent's settings blocked the reviewer's Bash command.
- Install message and README: newer Claude Code has no /agents menu; ask Claude which agents are installed.
- README: start Claude Code in the workspace folder itself (the guard only allows drafts/ there).
- redcap-reviewer and redcap-guide: run validate.R without --project when there is no project_settings.json.

## 0.1.0 — 2026-12-11

First pass of the whole plan.

- Agents: redcap-builder (Opus, project memory), redcap-stylist (Sonnet, project memory), redcap-reviewer (Sonnet, read-only, no memory), redcap-tester (Haiku), redcap-innovator (Opus, project memory).
- Workflows: /redcap-setup, /redcap-build, /redcap-style, /redcap-review, /redcap-ideas.
- redcap-guide skill: REDCap rules, spec format, review checklist, identifiers, NDA harmonization, NIMH CDEs, longitudinal, alerts/email, e-Consent, styling options, build patterns, workspace layout; reference pages for REDCap v17.6.7 (72 built-in action tags, 61 module tags from 18 modules, 81 smart variables, 43 functions); example lab conventions.
- R scripts (base R + jsonlite): validate, build (full and patch specs), diff with risk ratings, check_settings, apply_settings, check_nda; reference page converter.
- Guard hook: agents write only in drafts/ and their own memory; data exports blocked; only toolkit R scripts may run; reviewer cannot read agent memory.
- Tests: 26 planted-error fixtures; parser, clean-dictionary, build, diff, settings and NDA tests; 3 reviewer agent tests; 16 guard tests.
- R tests not yet run (no R in the build environment); the R code had an independent read-through review, and its findings were fixed (comma in unquoted comparisons, references to other events/instances treated as self-references, numbered module tags, paths with spaces, ontology fields, empty trailing rows, Missing Data Code formats, checkbox columns in NDA mappings, severity of circular 'either/or' logic and of unknown tags).
