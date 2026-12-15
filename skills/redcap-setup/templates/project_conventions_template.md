# Project conventions: <PROJECT TITLE>

Decisions for this REDCap project. Each line says where the value came from:
**decided** (by whom, date) · **default** (toolkit or lab suggestion, accepted or not yet reviewed) · **don't know yet** (logged under Open decisions; the default is used meanwhile).

Order of precedence: REDCap limits > NDA rules (if matching NDA) > this file > lab conventions > toolkit defaults.

## Project

- Internal title: 
- REDCap project ID (pid) and server: 
- Server REDCap version: (from the address bar, redcap_vX.Y.Z) · reference pages used: v17.6.7
- Status: development / production
- Funding: (NIMH? which population for common data elements: adults with dx / youth with dx / adults without dx / children without dx / not NIMH)
- Maintained by: 
- Workspace: (location; git yes/no; remote; shared with)
- Environment: R available yes/no (machine, date); jsonlite yes/no
- Records are about: research participants / staff or administrative records only / both
- Identifier keyword checks (project_settings.json identifier_check): on (default) / off — reason: 
- Live testing: copy of the project (default) / test record in production when the PI decides (record each time in the CHANGELOG Exceptions column)

## Study structure (the reviewer checks every draft against this)

- Classic or longitudinal: 
- Arms: 
- Events in order, with schedule/windows: 
- Forms at each event (form-event mapping): 
- Repeating instruments or events — intent only (which forms should repeat and why). The actual setup is read from the Project XML in baseline/ (`read_project_xml.R`); if this line and the setup disagree, the reviewer raises it: 
- Forms that hold more than one kind of repeating entry (e.g. two trainings with different renewal cycles on one form): 
- Form display logic: not used / used (which forms are enabled when; the two general dialog options)

## Form protection

Two levels, both also listed in project_settings.json:

- Protected forms — no change at all (e.g. consent forms once enrolling): 
- Data-safe forms — new fields and changes to logic, labels and annotations allowed; no deleting or renaming fields, no removing or recoding choices, no type changes (e.g. forms holding active data): 

## Accepted findings

Findings the team decided to accept without a change are recorded in project_settings.json `accepted_findings` (check, field, reason, who decided, date). Notes on the decisions:

## Naming

- Variable names: (default: instrument prefix + two-digit item number, e.g. phq9_01; scores phq9_total)
- Maximum length: (default 26)
- Form names: 
- Existing project: keep current names as they are; the rule applies to new fields only.

## Choice codes and missing data

- Yes/no: yesno field type (1 = Yes, 0 = No) (default)
- Published instruments: published codes (default)
- Lab-made scales start at: 0 or 1
- Missing data: REDCap Missing Data Codes (list) / explicit "Prefer not to answer" choices (code) / both
- Scores with missing items: 
- Reverse-scored items: keep published codes and reverse in the score (default) / also add hidden reversed copies (`_r`) / reversed codes in the item itself (only if the scoring key defines them)

## Harmonization

- Match NDA formats: yes / no / don't know yet
- If yes, naming: NDA element names in REDCap / lab names + nda_mapping.csv
- Harmonize with other projects: (which; dictionary saved in harmonization/other/)

## External modules enabled in this project

- (names, as in Project Setup > External Modules) — also in project_settings.json

## Surveys

- Participant-facing titles: neutral (e.g. "Questionnaire 3") / instrument names / other
- Required text on survey pages: IRB number · approval or version date · study title · PI/contact · confidentiality statement · crisis resources — where (top/bottom, instructions/completion text) and which surveys
- Missing-item reminder: yes / no
- Required fields on participant surveys: consent and eligibility only (default) / key items listed here / every item / none — and what the consent form says about skipping questions
- Required fields on staff forms: key administrative fields (default: visit date, completed-by, eligibility decisions) / other
- Branching style: participant surveys hidden until needed; staff forms shown until excluded (default)
- Main device: computer / phone / both
- Who enters data: participants (surveys) / staff (forms) / both

## Survey behavior defaults (checked by /redcap-survey-behavior)

| Survey type | Save & Return | Return without code | Edit completed responses | Confirmation email | Other |
|---|---|---|---|---|---|
| Questionnaires | (default: N) | (default: N) | (default: N) | (default: none) | |
| Consent (e-Consent) | (default: N) | N | N (never) | (default: per e-Consent setup) | |
| Screening | (default: N) | N | N | (default: none) | |
| Diaries / repeated | (default: Y) | (default: N) | (default: N) | (default: none) | |

- Aggregate results shown to participants: (default: never)
- PDF of responses at the end of a survey: (default: no)

## e-Consent

- Used: yes / no
- Consent instruments, versions, languages/sites, signature and identity fields, attestation, PDF storage, copy to participant:

## Email and alerts

- Alerts in use / planned: 
- Participant emails: yes / no
- Alerts to participants: staff member in CC and a staff "email-failure errors" address (lab rule); staff email domains and staff email fields (also in project_settings.json): 
- Protected Email Mode: all emails / only emails with identifier fields / off

## Languages

- Multi-Language Management: no / yes (languages)

## Formatting

- Institutional colors (hex): 
- Logo/header: 
- Text size and accessibility needs: 
- Layout: alignment (default RV); instructions in field notes (shown) vs field annotation (staff only)

## Open decisions

| Date logged | Item | Default used meanwhile | Who decides |
|---|---|---|---|
