# Study structure: classic or longitudinal

Setup records the study plan in project_conventions.md (section "Study structure"). The reviewer checks every draft against it.

## Choosing

- **Classic**: each form is filled once per record. Use when there are no repeated visits. Do not use longitudinal mode if each form is used only once.
- **Longitudinal**: events (visits/timepoints), optionally in arms (groups with different schedules). Forms are assigned to events.
- **Repeating instruments or events**: for an unknown number of entries (medications, adverse events, daily diaries). Can be used in classic or longitudinal projects.

## What the plan records

- Classic or longitudinal; number of arms and their names.
- Events in order, with the schedule (day offsets and windows) if used.
- Which forms are collected at which events (form-event mapping).
- Repeating instruments or events, and what each instance means.
- Unique event names once REDCap creates them (e.g. `baseline_arm_1`); logic refers to these.

## Files

REDCap can download and upload arms, events and the form-event mapping as CSV (Project Setup > Define My Events / Designate Instruments for My Events). Header names can differ between REDCap versions, so ask the person to download the current files and save them in `baseline/longitudinal/`.

The scripts need:

- events file: a `unique_event_name` column.
- mapping file: `unique_event_name` and `form` (or `form_name`) columns.

The builder drafts changes to these files in the change folder when the plan changes, using exactly the headers of the downloaded files. Unique event names are created by REDCap; for new events, write the expected name and mark it "confirm after creating the event".

## Checks

Script (validate.R with --events and --mapping): unknown events in logic, forms not assigned to any event, events with no forms, mapping rows for forms or events that do not exist, logic that reads a field at an event where its form is not collected.

Reviewer (reading): the files match the plan; repeating setup matches the plan; cross-event logic uses the right event; scores that compare timepoints say which events.
