# Matching to the NIMH Data Archive (NDA)

Setup asks: "Should this project match NDA formats?" Yes / No / Don't know yet. The answer goes in project_settings.json (`nda_matching`) and project_conventions.md. If yes, matching is done measure by measure with the person, because:

- a measure may have several NDA structures (versions, short forms, informant versions), and
- many measures have no NDA structure at all.

## Steps for each measure (interactive)

1. Search the NDA Data Dictionary (https://nda.nih.gov/data-dictionary) for the instrument. Show the person the candidate structures (short name, title, version, number of elements). Do not guess which one fits.
2. The person picks one:
   - **A structure**: the person downloads its Definitions CSV from NDA and saves it in `harmonization/nda/` (file name `<shortname>_definitions.csv`).
   - **None fits**: choose (a) request a new structure from NDA (submit the instrument through NDA's process for new data structures), (b) use the closest structure and record the differences, or (c) do not submit this measure.
3. For each REDCap field, add a row to `harmonization/nda_mapping.csv` (see below).
4. The person may keep a REDCap format that differs from NDA (names, codes) for a study reason. Record it as `override` with the reason. Overrides count as accepted in reviews.

## nda_mapping.csv

| Column | Meaning |
|---|---|
| redcap_field | REDCap variable name |
| nda_structure | NDA short name, e.g. `phq901` |
| nda_element | NDA element name (or one of its aliases) |
| status | `mapped`, `override`, `new_element`, `no_match`, `not_submitted` |
| transform | how to convert REDCap values to NDA values, if they differ (e.g. `1->M; 2->F`) |
| reason | required for override, new_element, no_match |
| decided_by, decided_on | who decided and when |

Template: `templates/nda_mapping_template.csv` in the redcap-setup skill folder. `scripts/check_nda.R` checks the file.

## Naming choice

Setup asks which the project prefers:

- **REDCap names = NDA element names** where they exist (simplest submission; names may be long or unfamiliar), or
- **Lab naming in REDCap + mapping file** (familiar names; mapping applied at submission).

Either way, keep codes compatible with NDA value ranges or record a transform.

## Things to know

- Every structure has required elements, including `subjectkey` (GUID), `src_subject_id`, `interview_date`, `interview_age` and `sex`. These usually come from the GUID tool and visit data at submission, not from each instrument. Read each definitions file for units and allowed values (for example, NDA's `interview_age` is in months).
- NDA element names cannot be changed. NDA can add your variable names as aliases on request.
- New elements or structures are requested from NDA; allow time.
- The definitions file is the source of truth for value ranges and required elements; the toolkit never fills these from memory.
- Reverse-scored items: check whether the structure's element notes expect responses as given or already reversed. If the project stores reversed codes in the item (approach C in build_patterns.md), record a transform in nda_mapping.csv.
