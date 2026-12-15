# Project XML (metadata only)

REDCap can export a project's whole design as one XML file. The toolkit reads the **metadata-only** version. It holds what the data dictionary does not: the repeating setup, events and form-event mapping, form display logic, survey settings, e-Consent settings, alerts, reports, record dashboards, PDF snapshots, user roles and project options (for example PreventBranchingEraseValues, Missing Data Codes, Protected Email Mode).

## Getting the file

A person downloads it: Project Setup > Other Functionality > the "metadata only" XML download (not the one that includes data). Save it in `baseline/` with REDCap's file name (`<Project>_<date>.REDCap.xml`), next to the Data Dictionary downloaded at the same time.

The XML with data contains participant records. The scripts refuse any XML that contains record data (`<ClinicalData>` and related elements) and stop before reading anything else from it. If that happens, delete the file from the workspace and download the metadata-only version.

## What the scripts do with it

| Script | Use |
|---|---|
| `read_project_xml.R --xml F --project project_settings.json --dict <dictionary>` | Summary: options, repeating setup, events, surveys, e-Consent. Compares with project_settings.json (REDCap version, longitudinal, e-Consent forms, missing data codes) and with the dictionary (same forms?). Prints suggested project_settings.json values. |
| `read_project_xml.R --xml NEW --old OLD` | Drift check: everything that changed between two XML files (options, surveys and their settings, e-Consent, repeating setup, events and mapping, form display logic, alerts, reports, user roles, dashboards, PDF snapshots). Each change should match a CHANGELOG entry. |
| `read_project_xml.R ... --out-dir drafts/<cs>` | Also writes `events.csv`, `mapping.csv`, `repeating_setup.csv` and `form_display_logic_from_xml.csv` for reading. Use REDCap's own downloads as the starting point for anything you upload. |
| `validate.R --dict D --xml F` | Uses the XML's events, mapping and repeating setup (longitudinal projects), checks the project's current form display logic against the draft, and checks every place outside the dictionary that uses fields: alert conditions and messages, survey settings (auto-continue and submit-button logic, piped text, email and PDF fields), report logic and field lists, dashboards, PDF snapshots, e-Consent fields, and project settings such as the survey invitation email field. A draft that deletes or renames a field used there gets a finding. |

Files given with `--events`, `--mapping`, `--repeating` or `--fdl` take priority over the XML.

## Repeating setup

The repeating setup comes from REDCap (the XML), not from prose. `project_conventions.md` records only the intent (which forms should repeat and why). validate.R lists the repeating forms in its notes; the reviewer checks that the conventions agree. With a repeating setup, validate.R also flags:

- `REPEAT-INSTANCE`: `[field][last-instance]`, `[field][2]`, `[form-url:form][new-instance]` and similar on a form that does not repeat.
- `REPEAT-FORM`, `REPEAT-EVENT`, `REPEAT-MAP`: the setup names a form or event that is missing, or a form not assigned to that event.

## Limits

- The reader is written for the XML layout of REDCap 17.6 (checked against a 17.6.10 export). Elements it does not know are ignored.
- Survey settings in the XML use REDCap's internal values (for example 1/0), not the Survey Settings CSV values (Y/N). Compare XML with XML, and CSV with CSV.
- Classic projects: the XML may list one event. The scripts use events and mapping from the XML only for longitudinal projects.
