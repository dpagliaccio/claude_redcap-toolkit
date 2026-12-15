---
name: redcap-guide
description: Shared REDCap knowledge for the lab's toolkit - data dictionary rules, action tags, smart variables and special functions for our server (v17.6.7), lab conventions, build spec format, review checklist, and R scripts that check and build dictionaries. Use when working on a REDCap data dictionary, survey settings, logic, or action tags.
---

# REDCap guide (lab toolkit)

Knowledge layer shared by the redcap-* agents and workflows. Paths below are relative to this skill's folder (the base directory shown when the skill loads; normally `~/.claude/skills/redcap-guide/`, the same files as `~/.claude/redcap-toolkit/skills/redcap-guide/`). Read reference files only when the task needs them.

## Ground rules (always)

1. **Metadata only.** Work with exported metadata files: data dictionary, Survey Settings, events/mapping, alerts, NDA definitions. Never open, search or ask for participant data. Files with `_DATA_` in the name are data exports: do not read them. If a file you open contains participant data, stop and tell the person.
2. **No live project access.** No API tokens, no REDCap logins. A person downloads and uploads every file.
3. **Drafts only.** New files go in the workspace's `drafts/<YYYY-MM-DD>_<changeset>/`. `baseline/` and `harmonization/` are filled by people.
4. **Protected forms** in `project_settings.json` are never changed.
5. **Names from the saved lists only.** Use only action tags, smart variables and functions listed for the project's REDCap version (`references/redcap_names_v<version>.json` and the matching pages). Module tags only for modules in `modules_enabled`.
6. **Instrument text.** Never type item wording or response options from memory. Use text the person supplies (licensed copy, REDCap Shared Library export, NDA structure, IRB-approved document). If none is supplied, leave a clear placeholder and list it as an open decision.
7. **Defaults are suggestions.** The person can overwrite any default; record the choice in project_conventions.md. "Don't know yet" is allowed: use the default meanwhile and list it under Open decisions with the date.
8. **Precedence:** REDCap limits > NDA rules (if matching NDA; a person may override with a reason) > project_conventions.md > lab conventions > toolkit defaults.
9. **Say what you did not check.** If a check was skipped (no R, missing file, turn limit), say so in the report.
10. **Start folder.** Work starts in the workspace folder (the one with project_settings.json). If Claude Code was started elsewhere, say so and ask the person to restart it there.
11. **Live behaviour.** Before calling something "untested", check `references/known_behavior.md` and the workspace's `known_behavior.md`.

## Where things are

| Need | File |
|---|---|
| Column meanings, limits, defaults, production risks | references/redcap_rules.md |
| JSON spec the builder writes; build script usage | references/spec_format.md |
| What the reviewer checks; report format; severities | references/review_checklist.md |
| Identifier list and how to flag | references/identifiers.md |
| Built-in action tags (v17.6.7) | references/action_tags_v17.6.7.md |
| Module action tags on our server | references/action_tags_modules_v17.6.7.md |
| Smart variables | references/smart_variables_v17.6.7.md |
| Special functions (logic, calculations) | references/special_functions_v17.6.7.md |
| All names as JSON (scripts use this) | references/redcap_names_v17.6.7.json |
| Classic vs longitudinal, events, mapping files | references/longitudinal.md |
| Survey behavior changes: tiers, files, checks, timing | references/survey_behavior.md |
| Form display logic (enable/disable whole forms; CSV) | references/form_display_logic.md |
| NDA matching and nda_mapping.csv | references/nda_harmonization.md |
| NIMH common data elements | references/nimh_cde.md |
| Alerts, emails, Protected Email Mode | references/alerts_and_email.md |
| e-Consent | references/econsent.md |
| Survey look options, CSS | references/styling_options.md |
| Survey Settings CSV: columns, allowed values, font/theme codes, import behaviour | references/survey_settings_csv.md |
| Reusable designs (missing-item reminder, scores, hidden helper fields, reverse-scored items) | references/build_patterns.md |
| Project XML (metadata only): repeating setup, fields used by alerts/reports/settings, drift | references/project_xml.md |
| Live-tested REDCap behaviour; open questions; how to test | references/known_behavior.md |
| Workspace layout, project_settings.json | references/project_files.md |
| Refreshing the pages after a REDCap upgrade | references/updating_references.md |
| Lab-wide conventions | lab/lab_conventions.md |

In each project workspace: `project_conventions.md` (decisions), `project_settings.json` (machine-readable subset), `known_behavior.md` (project's live-test results), `baseline/` (current exports, incl. the metadata-only Project XML), `drafts/` (work), `history/` (closed changes).

## Scripts (R; need R >= 4.1 and the jsonlite package)

Run from the project workspace folder, exactly in this form (a hook allows only these):

```
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/validate.R" --dict <csv> --project project_settings.json [--xml baseline/<xml>] [--old baseline/<csv>] [--events <csv>] [--mapping <csv>] [--repeating <csv>] [--fdl <draft FDL csv> --fdl-old <baseline FDL csv>] [--report drafts/<cs>/script_checks.md]
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/build.R" --spec drafts/<cs>/spec.json --out drafts/<cs>/DataDictionary.csv --project project_settings.json
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/diff.R" --old baseline/<csv> --new drafts/<cs>/DataDictionary.csv --project project_settings.json [--spec drafts/<cs>/spec.json] [--label-old Baseline --label-new Draft] [--report drafts/<cs>/diff_vs_baseline.md]
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/check_alerts.R" (--alerts drafts/<cs>/<alerts csv> | --xml baseline/<xml>) --project project_settings.json [--dict <csv>]
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/find_refs.R" --dict <csv> [--xml baseline/<xml>] [--settings <Survey Settings csv>] [--fdl <FDL csv>] --field a,b,c [--text "phrase"]
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/apply_settings.R" --base baseline/<csv> --changes drafts/<cs>/settings_changes.json --out drafts/<cs>/SurveySettings.csv
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/apply_behavior.R" --base baseline/<csv> --changes drafts/<cs>/behavior_changes.json --out drafts/<cs>/SurveySettings.csv
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/check_settings.R" --new drafts/<cs>/SurveySettings.csv --old baseline/<csv> [--css drafts/<cs>/form_css] [--planned drafts/<cs>/behavior_changes.json --dict <csv> --project project_settings.json]
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/check_nda.R" --mapping harmonization/nda_mapping.csv --dict <csv>
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/read_project_xml.R" --xml baseline/<xml> [--project project_settings.json] [--dict <csv>] [--old <older xml>] [--out-dir drafts/<cs>]
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/status.R" [--report drafts/<cs>/status.md]
Rscript "$HOME/.claude/redcap-toolkit/tests/run_tests.R"
```

No pipes, redirects, `;` or `&&`; one command per call. To keep a report, add `--report drafts/<cs>/<name>.md` (validate, diff, check_settings, check_nda, check_alerts, read_project_xml, status, find_refs); reports can only be saved inside drafts/. `--project` is optional: leave it out when there is no project_settings.json. Output is Markdown ending with `RESULT: critical=N warning=N suggestion=N`; with `--old`, a line before it counts the findings unchanged from the baseline. Exit status 0 = no critical findings, 1 = critical findings (with `--old`, unchanged critical findings count too), 2 = could not run (read the ERROR line).

Looking around: do not assume Grep or Glob exist; in some hosts (for example the Code tab of the Claude desktop app) they are not available to the main session or to agents. To list files, run `ls [options] [paths]` or `pwd` (agents may run these; names only). To open a file, use Read. To find where a field or phrase is used, run `find_refs.R` (dictionary, Project XML, Survey Settings and form display logic files; it also finds names inside quoted text, which validate.R does not read). Where Grep and Glob do exist but find nothing in a folder you know has files, Claude Code's bundled search tool may not run on that machine (its troubleshooting page covers installing ripgrep and setting USE_BUILTIN_RIPGREP=0).

Project settings that change how findings count: `protected_forms` (no change at all), `data_safe_forms` (no data-destroying change), `accepted_findings` (decided, listed but not counted), `identifier_check`. Details: references/project_files.md.

If `Rscript` is not available, the project records that in project_conventions.md: skip the scripts, do the same checks by reading, and say "script checks skipped" in reports.

## Workflows

- `/redcap-setup` — new user or new project: workspace, conventions, environment check.
- `/redcap-build` — change the data dictionary (builder → reviewer + tester).
- `/redcap-style` — survey look, labels, CSS (stylist → reviewer + tester).
- `/redcap-survey-behavior` — Save & Return, auto-continue, limits, emails, turning surveys on/off, form display logic (builder → reviewer + tester).
- `/redcap-review` — review an existing dictionary or a hand-made draft; `drift` mode compares fresh downloads with the last confirmed baseline.
- `/redcap-closeout` — after an upload: CHANGELOG entry, fresh baseline, test results, known behaviour, move to history/.
- `/redcap-ideas` — suggestions for automation and improvements (innovator).
