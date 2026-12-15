# Survey behavior changes

Behavior settings decide how participants reach surveys and forms and what happens to their answers: Save & Return, return codes, editing completed responses, Survey Login, limits, expiration, auto-continue, confirmation emails, PDF copies, aggregate results, and form display logic. They change through `/redcap-survey-behavior`, never through `/redcap-style`.

## Risk tiers (used in reports)

| Tier | Settings |
|---|---|
| 1 flow | end_survey_redirect_next_survey (auto-continue) and its logic, REDCap SHARE before auto-continue, redirect URL, Stop Action completion text, offline instructions, response-limit message |
| 2 access and answers | save_and_return, save_and_return_code_bypass, edit_completed_response, survey_auth_enabled_single (Survey Login), response_limit and include partials, time limits (days/hours/minutes), survey_expiration, repeat_survey_enabled, promis_skip_question; **form display logic** |
| 3 data leaving REDCap or deleted | survey_enabled (turning a survey on/off), confirmation email (from, subject, text, attached PDF), end_of_survey_pdf_download, view_results and its minimum/diversity options, email_participant_field, stop_action_delete_response |

Allowed values for each column: survey_settings_csv.md.

## Files in the change folder

- `request.md`: what should change and why (from the interview).
- `behavior_changes.json`: the planned changes, same format as styling changes:
  ```json
  {
    "description": "Let participants finish diaries later",
    "surveys": {"daily_diary": {"save_and_return": "Y", "save_and_return_code_bypass": "N"}},
    "reasons": {"daily_diary": "Participants lose partly finished diaries"}
  }
  ```
  `all_surveys` applies a value to every survey in the file; a survey-specific value wins over it. Long text can come from a file: `{"file": "drafts/<cs>/confirmation_email.html"}`.
- `SurveySettings.csv`: made by `apply_behavior.R` from the baseline (and by `apply_settings.R` first, if the same change folder also restyles).
- `FormDisplayLogic.csv`, if conditions change: the full set (see form_display_logic.md).
- `setup_steps.md`: upload order, timing, and anything set by hand (e.g. enabling Survey Login for the project).

## Checks

Script (`check_settings.R --new drafts/<cs>/SurveySettings.csv --old <baseline> --planned drafts/<cs>/behavior_changes.json --dict <dictionary> --project project_settings.json`):

- Behavior changes not in the plan, or with a different value: critical (SET-BEHAVIOR-CHANGED, SET-BEHAVIOR-UNPLANNED). Planned changes not in the draft: warning (SET-PLAN-MISSING).
- Values REDCap does not accept: critical (SET-VALUE).
- Rules:
  - BEH-SAVE-RETURN (warning): return without code, or editing completed responses, on while Save & Return is off.
  - BEH-ECONSENT-EDIT (critical): editing completed responses on a survey listed in `econsent_forms`.
  - BEH-CODE-BYPASS (warning): anyone with the link can reopen the response.
  - BEH-EDIT-COMPLETED (warning): participants can change completed answers.
  - BEH-VIEW-RESULTS (warning): participants see aggregate results; minimum below REDCap's recommended 10.
  - BEH-PDF (warning): a PDF of the responses leaves REDCap.
  - BEH-STOP-DELETE (warning): Stop Action responses are not saved.
  - BEH-SURVEY-OFF (warning): a survey is turned off.
  - BEH-EXPIRED (warning): expiration date already past.
  - BEH-LOGIN (suggestion): Survey Login also needs project-level setup.
  - BEH-EMAIL-IDENT (warning): confirmation email pipes identifier fields.
  - Auto-continue logic: all LOGIC-* checks against the dictionary.
- The report lists every behavior change (survey, setting, tier, old, new, planned) and ends with "Settings across surveys".

Form display logic: `validate.R --dict <dictionary> --fdl drafts/<cs>/FormDisplayLogic.csv --fdl-old <baseline FDL>`.

## Timing

- Survey settings and form display logic take effect when uploaded; they are not held in Draft Mode as dictionary changes are. Confirm this on our server the first time, and plan uploads for a quiet time.
- Participants part-way through a survey are affected at once: turning Save & Return off strands anyone holding a return code; a new expiration or response limit can close a survey mid-study; new form display logic can hide forms staff are working in.
- If the change depends on new fields (e.g. auto-continue logic or form display logic using a new field), upload the dictionary change first.
