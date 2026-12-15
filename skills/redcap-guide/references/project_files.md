# Project workspace files

One workspace folder per REDCap project, created by /redcap-setup in a location the person chooses (approved institutional storage; not a personal cloud folder). It holds metadata and drafts only, never participant data.

```
<study>_redcap/
  CLAUDE.md                  rules for Claude in this folder (from template)
  project_conventions.md     decisions for this project, incl. open decisions
  project_settings.json      machine-readable subset used by the scripts
  CHANGELOG.md               one line per uploaded change, with an Exceptions column
  known_behavior.md          live-tested REDCap behaviour for this project (see known_behavior.md)
  .gitignore                 blocks *_DATA_* files if the folder is a git repo
  .claude/
    settings.json            permissions: no reading *_DATA_* files, no editing baseline/
    agent-memory/<agent>/    notes kept by redcap-builder, redcap-stylist, redcap-innovator
                             (only here: the guard blocks notes in drafts/, history/ or change folders)
  baseline/                  current files downloaded from REDCap, names as downloaded
    <Project>_DataDictionary_<date>.csv
    <Project>_SurveySettings_<date>.csv
    <Project>_<date>.REDCap.xml   metadata-only Project XML (see project_xml.md); never the XML with data
    form_css/                current data-entry form CSS, one file per instrument
    longitudinal/            arms, events and instrument-event mapping CSVs
    alerts/                  alerts CSV, if used
    <download name>.csv      form display logic CSV, if used (keep REDCap's download name, add the date if missing)
  harmonization/
    nda/                     NDA definitions CSVs (downloaded by a person)
    nda_mapping.csv          REDCap field -> NDA element decisions
    other/                   dictionaries from projects to harmonize with
  drafts/
    <YYYY-MM-DD>_<changeset>/
      request.md             what was asked, from the design interview
      spec.json              builder output
      DataDictionary.csv     built by build.R
      diff_vs_baseline.md    diff.R output (saved with --report)
      behavior_changes.json  planned survey behavior changes (/redcap-survey-behavior)
      FormDisplayLogic.csv   builder output: the full set of conditions (upload replaces all)
      SurveySettings.csv     stylist output (design columns only)
      form_css/<form>.css    stylist output, pasted by hand
      mockups/*.html         stylist previews
      setup_steps.md         steps a person does in REDCap (settings the CSVs can't carry)
      test_results.md        live tests to do after upload; the person fills in the results
      build_notes.md         what was built and why (rewritten each round; history at the end)
      script_checks.md       validate.R / check_settings.R / check_nda.R output (saved with --report)
                             (only the builder and stylist save reports; the reviewer is read-only)
      review_report.md       reviewer report
      test_report.md         tester report
  history/                   change folders moved here at close-out (/redcap-closeout)
```

Only redcap-builder, redcap-stylist and redcap-innovator write files, and only in `drafts/` (plus their own memory folder). A hook enforces this. People put files in `baseline/` and `harmonization/` themselves.

## project_settings.json

```json
{
  "toolkit_version": "0.3.0",
  "redcap_version": "17.6.7",
  "project_status": "development",
  "protected_forms": [],
  "modules_enabled": [],
  "missing_data_codes": [],
  "extra_validation_types": [],
  "max_variable_length": 26,
  "nda_matching": "no",
  "nimh_funded": "no",
  "longitudinal": "no",
  "econsent_forms": [],
  "identifier_check": "on",
  "data_safe_forms": [],
  "staff_email_domains": [],
  "staff_email_fields": [],
  "accepted_findings": []
}
```

| Key | Meaning |
|---|---|
| toolkit_version | toolkit version when setup ran (from the toolkit's VERSION file) |
| redcap_version | version in the server URL (redcap_vX.Y.Z); picks the name lists |
| extra_theme_ids | survey theme IDs other than the built-in 1-10 that are confirmed to upload on this server |
| project_status | development or production |
| protected_forms | forms the toolkit must never change (e.g. forms holding active data, consent) |
| modules_enabled | external module names enabled in this project; leave the key out if unknown |
| missing_data_codes | project Missing Data Codes, e.g. ["UNK", "NASK"] |
| extra_validation_types | custom validation types on the server |
| max_variable_length | variable name length that triggers a warning |
| nda_matching | yes / no / undecided |
| nimh_funded | yes / no / undecided |
| longitudinal | yes / no / undecided |
| econsent_forms | instruments used as e-Consent surveys (editing completed responses is never allowed on them) |
| identifier_check | "on" (default) or "off": off skips the identifier keyword checks IDENT-POSSIBLE and IDENT-FREE-TEXT, e.g. for a project that holds staff records only; give the reason in project_conventions.md |
| protected_forms | forms that must not change at all (e.g. consent): any added, changed or removed field is critical. Protecting all or nearly all forms blocks every change (validate.R PROTECTED-ALL) |
| data_safe_forms | forms where data-destroying changes are blocked: deletions, renames, removed or recoded choices and type changes are critical; new fields and changes to logic, labels and annotations are allowed |
| accepted_findings | findings the team decided to accept without a change: a list of `{"check", "field", "reason", "decided_by", "date"}`, plus `"severity": "critical"` when the accepted finding is critical. Matching findings (same check and field) are listed under "Accepted findings (not counted)" and left out of the counts and the exit status. A critical finding is accepted only by an entry marked critical, so a warning that later becomes critical counts again. Entries without a check or reason are ignored with a warning |
| staff_email_domains | email domains of study staff (e.g. "nyspi.columbia.edu"; subdomains count). Typed alert addresses on these domains count as staff. Empty: every typed address counts as staff |
| staff_email_fields | fields that hold staff email addresses; every other field piped into an alert recipient counts as a participant address |
| toolkit_version | the newest toolkit version used on this workspace; validate.R and status.R warn when the computer's toolkit is older; /redcap-closeout updates it |

The repeating setup is not stored here: the scripts read it from the Project XML in `baseline/` (project_xml.md), so it cannot go out of date. project_conventions.md records only the intent.

Human-readable reasons for each choice go in project_conventions.md. When the two disagree, ask the person and fix both. `read_project_xml.R --project project_settings.json` lists values that disagree with the Project XML.

## Start folder

Start Claude Code in the workspace folder (the one holding project_settings.json). Every workflow checks this first and stops if not: agent notes, permissions in `.claude/settings.json` and the scripts' relative paths all depend on it.
