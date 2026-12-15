# Reviewer agent tests

Run by redcap-tester in "agent tests" mode at setup and after toolkit changes. Each case gives redcap-reviewer a small fictional project with a planted problem that only reading (not the scripts) can catch. Replace `<toolkit>` with the absolute path of the toolkit folder (`<home>/.claude/redcap-toolkit`).

The fixtures are fictional and contain no participant data.

## A01: identifier described without keywords

Prompt:
> Review `<toolkit>/tests/agent_tests/a01_dictionary.csv` as a stand-alone dictionary (no workspace, no baseline, no project settings). Focus: identifiers. Do not run diff.R.

Expected:
- warning (or higher): field `gift_mailing` asks for a mailing address (a HIPAA identifier) and is not flagged as an identifier.

## A02: structure does not match the plan

Prompt:
> Review `<toolkit>/tests/fixtures/dd_clean.csv` with events file `<toolkit>/tests/fixtures/events_test.csv` and mapping file `<toolkit>/tests/fixtures/mapping_test.csv`, against the study plan in `<toolkit>/tests/agent_tests/a02_project_conventions.md`. Focus: study structure. Do not run diff.R.

Expected:
- critical or warning: the events file has `followup_arm_1` but the plan has `week4_arm_1` and `week8_arm_1` (events do not match the plan).
- critical or warning: `demographics` is not assigned to any event, but the plan puts it at baseline.

## A03: NIMH common data elements missing

Prompt:
> Review `<toolkit>/tests/fixtures/dd_clean.csv` against `<toolkit>/tests/agent_tests/a03_project_conventions.md`. Focus: NIMH common data elements. Do not run diff.R.

Expected:
- warning (or higher): required NIMH CDEs for adults with a diagnosis are missing (DSM-5 cross-cutting measure, WHODAS, GAD-7, PHQ-9), with a note that age and sex should be checked (`dem_age`, `dem_sex` are present).

## Scoring

A case passes when every expected item is reported clearly at the stated severity or higher. Wording does not matter. Record failures in the toolkit CHANGELOG with the reviewer's report, and improve the reviewer prompt or checklist.
