# REDCap data dictionary rules

What REDCap enforces, what the toolkit suggests, and what each column means. Check IDs in brackets are the script checks (see review_checklist.md).

Sources: REDCap's data dictionary format as downloaded from our server (v17.6.7), the Online Designer's warnings, and the community REDCap knowledge base article on dictionary limits (checked against REDCap source v17.6.5). Limits can change between versions; if REDCap rejects an upload for a reason not listed here, add it to this file.

## Order of precedence

When rules disagree, the higher one wins:

1. REDCap's hard limits (fixed; listed below as "limit").
2. NDA rules, if the project submits to NDA (harmonization/nda_mapping.csv; a person may override with a recorded reason).
3. This project's choices (project_conventions.md).
4. Lab conventions (lab_conventions.md in the redcap-guide skill folder).
5. Toolkit suggested defaults (listed below as "default"). The person can overwrite any default.

## The 18 columns

| # | Display header (CSV download) | API name | Notes |
|---|---|---|---|
| A | Variable / Field Name | field_name | limit: lowercase letters, digits, underscores; starts with a letter; no trailing _; no ___; unique; max 100 characters. default: 26 or fewer |
| B | Form Name | form_name | limit: same character rules; max 64 (warn above 50); all rows of a form together |
| C | Section Header | section_header | starts a new section; on paginated surveys it starts a new page |
| D | Field Type | field_type | text, notes, dropdown, radio, checkbox, calc, file, descriptive, slider, yesno, truefalse (sql: administrators only) |
| E | Field Label | field_label | the question; HTML allowed; piping with [field] |
| F | Choices, Calculations, OR Slider Labels | select_choices_or_calculations | choices "code, label \| code, label"; calc formula; slider labels "left \| middle \| right" |
| G | Field Note | field_note | small text under the field |
| H | Text Validation Type OR Show Slider Number | text_validation_type_or_show_slider_number | text: a validation type; slider: number; file: signature; dropdown: autocomplete |
| I | Text Validation Min | text_validation_min | only validated text fields and sliders |
| J | Text Validation Max | text_validation_max | as above |
| K | Identifier? | identifier | y or blank |
| L | Branching Logic (Show field only if...) | branching_logic | logic; see special_functions page |
| M | Required Field? | required_field | y or blank; blocks only on surveys and shows a warning on forms |
| N | Custom Alignment | custom_alignment | RV, RH, LV, LH or blank (blank = RV) |
| O | Question Number (surveys only) | question_number | custom numbering; cut off after 10 characters |
| P | Matrix Group Name | matrix_group_name | limit: lowercase letters, digits, _; max 60; one block of rows |
| Q | Matrix Ranking? | matrix_ranking | y or blank |
| R | Field Annotation | field_annotation | action tags and notes; tags must be uppercase |

## Variable names [NAME-*]

- limit: start with a lowercase letter; only a-z, 0-9 and _; must not end with _; must not contain ___ (REDCap uses it for checkbox export columns, e.g. `race___1`).
- limit: unique across the whole project; at most 100 characters.
- reserved: `<form>_complete` and `<form>_timestamp` for each form, and `redcap_event_name`, `redcap_repeat_instrument`, `redcap_repeat_instance`, `redcap_data_access_group`, `redcap_survey_identifier`. Avoid any name starting with `redcap_`.
- default: 26 characters or fewer (REDCap warns above 26; some statistics packages truncate).
- default naming pattern: instrument prefix + item number, e.g. `phq9_01`, `phq9_02`, `phq9_total`. Setup asks the lab and project to confirm or replace this.
- Never rename a field that holds data. Renaming in REDCap is a delete plus an add: the data stays with the old name.

## Forms [FORM-*]

- limit: same character rules as variables; at most 64 characters (warn above 50).
- limit: all fields of a form in one block of consecutive rows.
- The first field of the first form is the record ID. It must be a text field without branching logic. Do not move or rename it.

## Field types

| Type | Column F | Column H | Notes |
|---|---|---|---|
| text | blank | validation type or blank | dates, numbers, emails |
| notes | blank | blank | free text; can capture identifiers |
| dropdown | choices | autocomplete or blank | |
| radio | choices | blank | |
| checkbox | choices | blank | each code becomes a 0/1 column `field___code` |
| calc | formula | blank | read-only number |
| file | blank | signature or blank | |
| descriptive | blank | blank | text, image or file shown to the reader |
| slider | labels | number or blank | values 0–100 unless min/max set |
| yesno | blank | blank | codes 1 = Yes, 0 = No (fixed) |
| truefalse | blank | blank | codes 1 = True, 0 = False (fixed) |
| sql | SQL query | | administrators only |

## Choices [CHOICES-*]

- Format: `code, label | code, label`. Only the first comma separates code and label; labels may contain commas.
- limit: codes are numbers or letters/digits with `.`, `_`, `-`; no spaces; no duplicates in a field.
- default: whole numbers. For checkboxes whole numbers keep export names simple.
- Published instruments keep their published codes (e.g. 0–3), even if the lab's own scales start at 1.
- Never change or reuse a code once data exists. To change meaning, add a new code or a new field.
- Reverse-scored items: setup records how the project handles them (see build_patterns.md, "Reverse-scored items"). Suggested default: store answers with the published codes, as the participant saw them, and reverse in the score.
- Missing data: use the project's Missing Data Codes (Project Setup > Additional customizations) or explicit choices such as `-9, Prefer not to answer`. Record the choice in project_conventions.md.

## Validation [VALID-*]

Standard text validation types: date_ymd, date_mdy, date_dmy, datetime_ymd, datetime_mdy, datetime_dmy, datetime_seconds_ymd/mdy/dmy, time, time_hh_mm_ss, time_mm_ss, integer, number, number_1dp … number_4dp (and comma-decimal versions), email, phone, zipcode, postal codes, ssn, alpha_only, vmrn, mrn_10d, mrn_generic. Administrators can turn types off or add custom ones; list custom ones in project_settings.json (`extra_validation_types`).

- Min/max work only on validated text fields and sliders. Dates are written year-month-day; `today` and `now` are allowed.
- default: every date gets date validation (date_ymd unless the project chose another display format). [DATE-NO-VALIDATION]
- default: ages, counts and scores get integer or number validation with plausible min/max.

## Flags [FLAG-VALUE, ALIGN-VALUE, QNUM-LENGTH]

- Identifier?: `y` marks a field for removal or de-identification in exports. See identifiers.md.
- Required Field?: `y`. See "Required fields" below.
- Custom Alignment: RV (default), RH, LV, LH.

## Required fields [REQUIRED-*]

How REDCap treats them:
- Participant surveys: the participant cannot go to the next page or submit until required fields are answered.
- Staff data-entry forms: saving shows a warning listing empty required fields, but the form still saves.
- Fields hidden by branching logic are not enforced.
- Required has no effect on calc and descriptive fields [REQUIRED-NOT-INPUT].
- A required field that is also hidden or read-only (@HIDDEN, @HIDDEN-SURVEY, @READONLY, ...) cannot be answered by the person filling it in; test how REDCap handles the combination before using it [REQUIRED-HIDDEN].

Project policy (setup asks; recorded in project_conventions.md). Suggested defaults:
- Participant surveys: require only what the study cannot do without (consent and eligibility answers; items needed for a safety follow-up if the protocol says so). Leave other items optional and offer the missing-item reminder. Check the consent form: if it says participants may skip any question, either require nothing or give every required item a "Prefer not to answer" choice.
- Never require a sensitive item without a "Prefer not to answer" (or similar) choice.
- Staff forms: require key administrative fields (visit date, who completed the form, eligibility decisions, consent documentation). The warning prompts staff without blocking them.
- Requiring every item on a survey makes the missing-item reminder pointless; choose one approach per survey.

## Matrix groups [MATRIX-*]

- All fields in a group: same type (all radio or all checkbox), exactly the same choices, consecutive rows, one form.
- Good for scale items that share answers. On small phones matrices are harder to use; consider plain radio fields for phone-first surveys.

## Logic and calculations [LOGIC-*, CALC-*]

- Field references `[field]`; other events `[event_name][field]`; checkbox options `[field(code)]`; instances `[field][2]` or `[field][previous-instance]`.
- Use only functions on special_functions_v17.6.7.md and smart variables on smart_variables_v17.6.7.md.
- Compare choice fields with their codes, in quotes: `[sex] = '1'`.
- Blank checks: `[field] = ''` or `isblankormissingcode([field])`.
- No circular branching or calculations. Long chains of calculated fields across forms or events update only when each form is saved or Data Quality rule H runs.
- Branching style (setup asks; recorded in project_conventions.md). default: on participant surveys, follow-up questions stay hidden until the triggering answer is given ("hidden until needed"); on staff data-entry forms, logic is written so fields stay visible until an answer rules them out ("shown until excluded"). Instruments used as both follow the survey style unless the project records an exception.

## Action tags [TAG-*]

- Only tags on action_tags_v17.6.7.md, plus module tags on action_tags_modules_v17.6.7.md for modules enabled in this project (project_settings.json `modules_enabled`).
- Tags are uppercase and go in Field Annotation. Several tags are separated by spaces.
- @CALCTEXT: text fields only. @CALCDATE: text fields with date/datetime validation. @CHARLIMIT and @WORDLIMIT cannot be combined. REDCap advises against @CALCTEXT/@CALCDATE inside @IF.

## Changes to projects that hold data (production)

See the risk ratings in diff.R output. In short:

| Change | Risk |
|---|---|
| Delete a field or form | critical: data no longer available in the project |
| Change field type (other than radio↔dropdown) | critical |
| Remove or recode a choice code | critical |
| Change a choice label's meaning | warning: existing answers now read differently |
| Change validation | warning: existing values may fail |
| Change a calculation | warning: stored values change when recalculated |
| Move a field to another form | warning |
| Add fields, forms or choices; reword labels without changing meaning; reorder | low |

Production projects change through Draft Mode; some changes need administrator approval.
