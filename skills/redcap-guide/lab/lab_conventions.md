# Lab conventions (EXAMPLE — edit for your lab)

Shared rules for every REDCap project in the lab. Each project can override any line in its own project_conventions.md (with a reason). /redcap-setup shows this file to new users as the starting point.

Status: example values. Replace "EXAMPLE" in the title once the lab has agreed on them.
Owner: <name> | Last reviewed: <YYYY-MM-DD>

## Naming

- Variable names: instrument prefix + item number, two digits: `phq9_01`, `gad7_03`, `cssrs_05`.
- Scores and derived fields: prefix + what it is: `phq9_total`, `phq9_severity`, `gad7_missing`.
- Lab-made forms: short topic prefix: `dem_` demographics, `med_` medications, `vis_` visit details, `elig_` eligibility.
- Keep names at 26 characters or fewer.
- Form names: lowercase with underscores, matching the prefix where possible (`phq9`, `demographics`).
- Never rename a field that holds data.

## Choice codes

- Yes/no questions: use the yesno field type (1 = Yes, 0 = No). Do not build yes/no as a radio with other codes.
- Published instruments: keep the published codes exactly (e.g. PHQ-9 items 0–3).
- Lab-made ordinal scales: start at 0 (EXAMPLE; some labs start at 1 — pick one and keep it).
- "Prefer not to answer" on lab-made items: code `-9`, visible to participants. (EXAMPLE)
- Never change or reuse a code once data exists.
- Reverse-scored items: keep the published codes in the item and reverse in the score; add hidden `_r` copies when analysts want to see the reversed values. (EXAMPLE)

## Missing data

- Approach: (choose one) REDCap Missing Data Codes for staff-entered forms (e.g. `NA` not applicable, `UNK` unknown, `NASK` not asked) | explicit choices such as `-9, Prefer not to answer` on participant surveys. (EXAMPLE: both, as described.)
- Scores: published rules for missing items; otherwise score only when all items are answered.

## Identifiers

- Flag every identifier (see identifiers.md in the redcap-guide skill).
- Notes fields get the field note "Do not enter names or other identifying details" unless they are meant for identifiers, in which case flag them.
- Record IDs never contain initials or dates.

## Surveys

- Participant-facing titles: neutral (e.g. "Questionnaire 3") unless the IRB-approved materials name the instrument. (EXAMPLE)
- Offer the missing-item reminder at the end of participant surveys.
- Required fields on participant surveys: only consent and eligibility answers (and safety items if the protocol says so); sensitive items never required without "Prefer not to answer". Staff forms: visit date, completed-by and eligibility decisions required. (EXAMPLE)
- Branching: participant surveys hidden until needed; staff forms shown until excluded.

## Dates

- Date validation: date_ymd (stored and exported as YYYY-MM-DD) unless the project needs another display format.
- Store age at visit rather than date of birth when the protocol allows.

## Email alerts to participants

- Every alert that emails a participant CCs a staff member (not BCC) and sets "Email to send email-failure errors" to a staff address (references/alerts_and_email.md). Projects list their staff email domains and staff email fields in project_settings.json.

## Process

- All dictionary changes go through /redcap-build or /redcap-style and a passing review before upload.
- The person who uploads records the change in the project CHANGELOG.md and saves a fresh baseline.
