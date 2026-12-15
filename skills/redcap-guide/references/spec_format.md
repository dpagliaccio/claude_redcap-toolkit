# Build spec format (JSON)

redcap-builder never writes the dictionary CSV by hand. It writes a JSON spec in the change folder (`drafts/<date>_<changeset>/spec.json`), and `scripts/build.R` turns the spec into `DataDictionary.csv`. JSON keeps codes, quotes, commas and line breaks intact; the build script handles CSV quoting.

Examples that the tests use: `tests/fixtures/spec_full.json`, `spec_patch.json` in the toolkit folder.

## Rules

- Every value is a JSON string, including numbers: `"validation_min": "0"`, `"code": "1"`.
- true/false only for `identifier`, `required`, `matrix_ranking`.
- Use only the keys listed below; unknown keys stop the build (catches typos).
- One of `choices`, `calculation` or `slider_labels` per field, matching the field type.
- Field names are never renamed through a spec. To replace a field, add a new one and (only if the person agrees) delete the old one.

## Field object

```json
{
  "field_name": "phq9_01",
  "field_type": "radio",
  "field_label": "Item 1 text, copied from the source the person supplied",
  "section_header": "",
  "choices": [
    {"code": "0", "label": "Response option 0"},
    {"code": "1", "label": "Response option 1"}
  ],
  "field_note": "",
  "validation": "",
  "validation_min": "",
  "validation_max": "",
  "identifier": false,
  "branching_logic": "",
  "required": false,
  "custom_alignment": "",
  "question_number": "",
  "matrix_group_name": "phq9",
  "matrix_ranking": false,
  "field_annotation": ""
}
```

Leave out keys you don't need; missing keys are blank. Take real item wording and response options only from a source the person supplies (see SKILL.md, "Instrument text").

| Key | Column |
|---|---|
| field_name | Variable / Field Name |
| field_type | Field Type |
| field_label | Field Label |
| section_header | Section Header |
| choices | Choices (list of {code, label}) |
| calculation | Choices column, for calc fields |
| slider_labels | Choices column, for sliders: "Left \| Middle \| Right" |
| field_note | Field Note |
| validation | Text Validation Type OR Show Slider Number |
| validation_min / validation_max | Text Validation Min / Max |
| identifier | Identifier? |
| branching_logic | Branching Logic |
| required | Required Field? |
| custom_alignment | Custom Alignment |
| question_number | Question Number |
| matrix_group_name | Matrix Group Name |
| matrix_ranking | Matrix Ranking? |
| field_annotation | Field Annotation |

## Full mode (new project)

```json
{
  "spec_version": 1,
  "mode": "full",
  "description": "First version of the study dictionary",
  "forms": [
    {"form_name": "enrollment", "fields": [ {"field_name": "record_id", "field_type": "text", "field_label": "Record ID"} ]},
    {"form_name": "phq9", "fields": [ ... ]}
  ]
}
```

The first field of the first form is the record ID.

## Patch mode (existing project)

```json
{
  "spec_version": 1,
  "mode": "patch",
  "description": "Add sleep questions at baseline",
  "base": "baseline/Study_DataDictionary_2026-12-11.csv",
  "operations": [
    {"op": "add_form", "form_name": "sleep", "after_form": "phq9", "fields": [ ... ]},
    {"op": "add_fields", "form_name": "demographics", "after_field": "dem_age", "fields": [ ... ]},
    {"op": "update_field", "field_name": "dem_handedness", "set": {"field_label": "Dominant hand"}},
    {"op": "delete_field", "field_name": "dem_notes"},
    {"op": "move_field", "field_name": "mood_rating", "after_field": "mood_band"}
  ]
}
```

| op | Needs | Notes |
|---|---|---|
| add_form | form_name, fields, after_form (a form name or "END") | form must be new |
| add_fields | form_name, fields, after_field (a field in that form, "START_OF_FORM" or "END_OF_FORM") | cannot go before the record ID |
| update_field | field_name, set (any field keys except field_name) | renaming is refused |
| delete_field | field_name | refuses the record ID and the last field of a form; deleting whole forms is done by hand |
| move_field | field_name, after_field | the field joins the form of after_field |

Operations run in order. Any operation that touches a form listed in project_settings.json `protected_forms` stops the build.

### Requested deletions

When the person asked for fields to be deleted (recorded in request.md, with their confirmation that the fields hold no data), list them at the top level of the spec:

```json
"approved_deletions": [
  {"field": "dem_notes", "reason": "never used; PI confirmed no data (request.md, 2026-12-15)"}
]
```

`build.R` ignores this key. `diff.R --spec drafts/<cs>/spec.json` rates these deletions as DIFF-REMOVED-APPROVED, a warning gated on REDCap's Draft Mode summary showing no data in the field before submit. Deletions not listed here, and listed fields that look like renames (a new field with the same label on the same form), stay critical.

## Running the build

From the project workspace folder:

```
Rscript "$HOME/.claude/redcap-toolkit/skills/redcap-guide/scripts/build.R" --spec drafts/<changeset>/spec.json --out drafts/<changeset>/DataDictionary.csv --project project_settings.json
```

`--base` overrides the spec's base. The output must be inside `drafts/`.
