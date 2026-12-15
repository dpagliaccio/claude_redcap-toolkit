# Survey Settings CSV: columns and allowed values

Source: the Survey Settings import help on our REDCap server (v17.6.7), copied 2026-12-12. Re-check after REDCap upgrades. `scripts/apply_settings.R` and `scripts/check_settings.R` enforce the allowed values below for design columns.

## How the import behaves

- One CSV covers all surveys, one row per survey (`form_name`).
- The file must contain all the required columns, each with a valid value.
- Surveys not in the file keep their current settings. A styling draft may therefore list only the surveys it changes; leaving a survey out does not disable it.
- Quickest template: download the current Survey Settings (Online Designer) and edit a copy. The toolkit always starts from the baseline download.

## Comparing surveys

`check_settings.R --new <file>` ends with "Settings across surveys": every setting that differs between surveys, with the most common value and which surveys differ; long text (CSS, completion text, emails) grouped into versions A, B, ... with a short preview; and settings that are the same everywhere but differ from REDCap's documented default. title and instructions are not compared. Run it on the baseline at the start of /redcap-style, and on every draft.

## Design columns (the stylist may change these)

| Column | Meaning | Allowed values |
|---|---|---|
| title | Survey title (participant-facing) | text |
| instructions | Survey instructions | text (HTML allowed) |
| acknowledgement | Survey completion text | text (HTML allowed) |
| survey_width_percent | Width of survey on page | blank = fixed width (default); 50, 60, 70, 80, 90, 100 |
| enhanced_choices | Enhanced radio buttons and checkboxes | Y, N |
| text_size | Size of survey text | NORMAL, LARGE, VERY_LARGE |
| font_family | Font | blank = Arial; 16 Open Sans; 0 Arial Black; 1 Comic Sans; 2 Courier New; 3 Georgia; 4 Lucida Console; 5 Lucida Sans Unicode; 6 Palatino Linotype; 7 Tahoma; 8 Times New Roman; 9 Trebuchet MS; 10 Verdana; 11 Gill Sans; non-Latin: 12 Meiryo; 13 Meiryo UI; 14 Hiragino Kaku Gothic Pro; 15 MS PGothic |
| custom_css | Survey CSS | CSS rules, no `<style>` tags |
| theme | Built-in survey theme | blank = Default; 1 Flat White; 2 Slate and Khaki; 3 Colorful Pastel; 4 Blue Skies; 5 Cappucino; 6 Red Brick; 7 Grayscale; 8 Plum; 9 Forest Green; 10 Sunny Day |
| theme_bg_page | Page background color | hex color |
| theme_text_buttons | Button text color | hex color |
| theme_text_title, theme_bg_title | Title and instructions: text, background | hex colors |
| theme_text_sectionheader, theme_bg_sectionheader | Section headers: text, background | hex colors |
| theme_text_question, theme_bg_question | Questions: text, background | hex colors |
| question_auto_numbering | Number questions automatically | Y, N |
| question_by_section | One section per page (multi-page survey) | Y, N |
| display_page_number | Show page numbers | Y, N |
| hide_back_button | Hide the Previous Page button | Y, N |
| show_required_field_text | How required fields are marked | N; Y (red "must provide value" text); ASTERISK_ONLY |
| survey_show_font_resize | Show font resize options | Y, N |
| text_to_speech | Text-to-speech | N (off); Y (on, participant can turn off); Y_INIT_OFF (off, participant can turn on) |
| text_to_speech_language | Voice | pt-BR_IsabelaV3Voice, en-GB_CharlotteV3Voice, en-GB_JamesV3Voice, en-US_AllisonV3Voice, en-US_HenryV3Voice, fr-CA_LouiseV3Voice, fr-FR_NicolasV3Voice, fr-FR_ReneeV3Voice, de-DE_BirgitV3Voice, de-DE_DieterV3Voice, it-IT_FrancescaV3Voice, ja-JP_EmiV3Voice, ko-KR_JinV3Voice, nl-NL_MerelV3Voice, es-ES_EnriqueV3Voice, es-ES_LauraV3Voice, es-LA_SofiaV3Voice, es-US_SofiaV3Voice |
| survey_btn_text_prev_page, survey_btn_text_next_page, survey_btn_text_submit | Button text | text |
| survey_btn_hide_submit | Always hide the Submit buttons | Y, N (Y stops participants submitting; only for special designs) |
| repeat_survey_btn_text | Repeat-survey button text | text |
| repeat_survey_btn_location | Repeat-survey button position | HIDDEN, BEFORE_SUBMIT, AFTER_SUBMIT |

Notes for the stylist:
- `title`, `instructions` and `acknowledgement` are participant-facing content. Formatting changes are fine; wording on consent surveys, and required text (IRB number, version date, contacts, crisis resources), must not be lost.
- Larger text for accessibility: `text_size` LARGE or VERY_LARGE, plus `survey_show_font_resize` Y.
- A built-in `theme` and custom colors are alternatives; when using institutional colors, set the 8 color columns and check contrast.
- Prefer leaving `theme` blank and setting the 8 colors. check_settings.R flags every row that sets a theme ID (SET-THEME-ID): built-in IDs 1–10 are a warning; any other ID is critical, because it is a theme saved by one user or on another server and may not upload. An ID confirmed to upload on our server can be listed in `extra_theme_ids` in project_settings.json, which turns it back into a warning.

## Behaviour and access columns (never changed by styling)

`form_name` (key), `survey_enabled` (Y/N), `offline_instructions`, `promis_skip_question` (Y/N), `end_of_survey_pdf_download` (Y/N), `email_participant_field`, `view_results` (N, PLOTS_ONLY, STATS_ONLY, PLOTS_AND_STATS), `min_responses_view_results`, `check_diversity_view_results` (Y/N), `response_limit`, `response_limit_include_partials` (Y/N), `response_limit_custom_text`, `survey_time_limit_days`, `survey_time_limit_hours`, `survey_time_limit_minutes`, `survey_expiration` (YYYY-MM-DD HH:MM:SS), `survey_auth_enabled_single` (Y/N), `save_and_return` (Y/N), `save_and_return_code_bypass` (Y/N), `edit_completed_response` (Y/N), `end_survey_redirect_next_survey` (Y/N), `end_survey_redirect_redcap_share_before_next_survey` (Y/N), `end_survey_redirect_next_survey_logic`, `end_survey_redirect_url`, `repeat_survey_enabled` (Y/N), `stop_action_delete_response` (Y/N), `stop_action_acknowledgement`, `confirmation_email_from_display`, `confirmation_email_from`, `confirmation_email_subject`, `confirmation_email_content`, `confirmation_email_attach_pdf` (Y/N).

The styling scripts refuse to change these. They control study conduct (survey access, consent copies, emails, auto-continue), so they change only through `/redcap-survey-behavior` with `apply_behavior.R`, which refuses design columns in turn. Risk tiers and checks: survey_behavior.md.
