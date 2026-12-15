# Styling options guide (REDCap v17.6.7)

Generic reference for redcap-stylist. It contains no project's design choices. The stylist uses it to explain the available options, asks the user to decide, and records the answers in that project's project_conventions.md.

Sources: the column list of a Survey Settings CSV downloaded from our server (2026-12-11) and REDCap's survey design documentation. Re-check the columns after each REDCap upgrade by downloading a fresh Survey Settings CSV from any test project.

## How the stylist works

1. Ask whether the project already has a look to keep. If so, ask the user for that project's current Survey Settings CSV and any form CSS, and treat them as the starting point for this project only. Never carry one project's design into another.
2. Walk the user through the option groups below, one group at a time. For each option: what it does, the choices, and the trade-off. Suggest a default, and let the user accept or change it.
3. Draw 2–3 preview mockups of the chosen direction so the user can compare.
4. Draft the files (see "How styling reaches REDCap"), then hand off to redcap-reviewer.

## Option groups to present

### 1. Overall look (survey only)
- **Theme**: a set of 8 colors (page background, title, section headers, question area, button text). Choices: REDCap's default; a built-in theme; an institutional theme your admin may have added; or custom colors entered as hex codes. Trade-off: custom colors match branding but need a contrast check.
- **Logo**: an image above the title, shown at up to 600 pixels wide; the title can be hidden when a logo is shown. Set in Survey Settings by hand (not in the CSV).
- **Width**: fixed (default, best for most) or a percentage of the screen (test on large and small screens).

### 2. Text (survey only)
- **Font**: Open Sans by default, or common system fonts (a device without the font substitutes a similar one).
- **Default text size**: small to very large. Larger suits older participants or low vision.
- **Participant text-size control**: show or hide.
- **Text-to-speech**: reads questions aloud, if your admin has enabled it; choose the language.

### 3. Answer controls
- **Enhanced radio buttons and checkboxes** (survey only): large, tappable blocks. Recommended when most participants use phones. Applies to the whole survey.
- **Field alignment** (data dictionary; forms and surveys): left or right; vertical (one choice per row) or horizontal (side by side). Notes fields usually look best left-aligned.
- **Matrix grids** (data dictionary): one grid for items that share answer choices, such as scale items. Compact on computers, harder on small phones.

### 4. Flow and navigation (survey only)
- **Pagination**: all questions on one page, or one section per page (section headers become page breaks).
- **Page numbers**: show or hide.
- **Back button**: allow or hide.
- **Question numbering**: automatic, custom, or none.
- **Button text**: custom labels for Previous, Next and Submit.
- **Required-field hint**: show or hide the "* must provide value" text.

### 5. Text content and structure (data dictionary)
- **Section headers**: group questions and, when paginating, set page breaks.
- **HTML in labels, notes and descriptive fields**: bold, color, line breaks, tables, images. Keep it simple; heavy HTML can break on phones or in PDFs.
- **Cosmetic action tags**: e.g. @PLACEHOLDER (hint text inside a box), @RICHTEXT (formatting toolbar in notes fields), @INLINE (show an uploaded image or PDF inline), @HIDEBUTTON, @HIDEDATEPICKER. Module tags (e.g. @IMAGEMAP, @RANK) only if that module is enabled in the project.
- **Instructions and completion text**: rich text before and after the survey.
- **Missing-item reminder**: an optional note at the end of a survey listing how many questions were skipped. Gentle wording; participants can still skip.

### 6. Custom CSS (advanced)
- **Survey CSS**: set per survey in Survey Settings; applies to the survey page only; goes live immediately, even on production projects.
- **Data-entry form CSS**: set per instrument in the Online Designer (REDCap 15.5+); applies to the staff form only; goes through draft mode on production projects.
- The two are independent: an instrument used as both a survey and a form needs both for a consistent look.
- Use only when the settings above can't do the job.

### 6b. Suggested CSS enhancements (optional menu)
Offer these as a pick list after the built-in settings are chosen. [theme color] is the project's chosen accent color. Each one the user picks goes into the survey CSS, the form CSS, or both, as the user decides. Most of these rely on REDCap's internal page structure, so mark the CSS file "re-check after REDCap upgrades".

**Page and layout**
- Light grey page background, with the survey on a centered white card (set maximum width, thin border, slightly rounded corners).

**Questions**
- Question text in regular weight at a slightly larger size (e.g. 17px), with bold reserved for headings; answers slightly smaller (e.g. 16px).
- More spacing between questions, separated by hairline rules.
- Field notes smaller, grey and italic.

**Inputs**
- Text boxes, dropdowns and notes boxes with soft borders, rounded corners and a [theme color] focus ring.
- Larger [theme color] radio buttons and checkboxes.
- Read-only fields (calculated fields, @CALCTEXT, @READONLY) shown in grey, so participants know they can't answer them.

**Matrix grids**
- Shaded column headers that stay visible while scrolling down long grids.
- Zebra-striped rows with a [theme color] hover highlight, and centered answer cells.
- The "reset" links stay available but are quieter.

**Phone vs computer** (ask which the participants mainly use; set by screen width)
- Phone: full-width layout with no card border, smaller title and logo, tighter matrix headers, larger tap targets for radio buttons and checkboxes. Consider enhanced buttons and fewer matrix grids.
- Computer: centered card with a maximum width, comfortable spacing, matrix grids work well.
- Both: build for phones first, then let the layout widen on larger screens.

Before offering any of these, check the color contrast of [theme color] against white and against the page background.

### 7. Accessibility check (always)
- Color contrast of the chosen colors, especially custom themes.
- Text size suited to the participants.
- Meaning never carried by color alone.
- Images in descriptive fields have a text description.
- Test on the main device type from setup (computer or phone).

## How styling reaches REDCap

| What | Where it lives | How the toolkit delivers it |
|---|---|---|
| Survey look | Survey Settings, one row per survey | The stylist writes settings_changes.json (design columns only); scripts/apply_settings.R copies the baseline Survey Settings CSV and applies it, refusing any non-design column; a person uploads the result (Online Designer, survey settings upload) |
| Data-entry form CSS | Online Designer, per instrument | A .css file in drafts/; a person pastes it |
| Labels, headers, notes, alignment, HTML, action tags | Data dictionary | The normal /redcap-style draft |
| Logo | Survey Settings | Setup steps for a person |

## Survey Settings CSV columns (63)

Allowed values for each column, font and theme codes, and how the import behaves: survey_settings_csv.md.

**Design columns (the stylist may draft changes)**
`title`, `instructions`, `acknowledgement`, `survey_width_percent`, `enhanced_choices`, `text_size`, `font_family` (numeric code; see survey_settings_csv.md), `custom_css`, `theme`, `theme_bg_page`, `theme_text_buttons`, `theme_text_title`, `theme_bg_title`, `theme_text_sectionheader`, `theme_bg_sectionheader`, `theme_text_question`, `theme_bg_question`, `question_auto_numbering`, `question_by_section`, `display_page_number`, `hide_back_button`, `show_required_field_text`, `survey_show_font_resize`, `text_to_speech`, `text_to_speech_language`, `survey_btn_text_prev_page`, `survey_btn_text_next_page`, `survey_btn_text_submit`, `survey_btn_hide_submit`, `repeat_survey_btn_text`, `repeat_survey_btn_location`

**Behavior and access columns (never change; copy through unchanged)**
`form_name` (the key), `survey_enabled`, `offline_instructions`, `promis_skip_question`, `end_of_survey_pdf_download`, `email_participant_field`, `view_results`, `min_responses_view_results`, `check_diversity_view_results`, `response_limit`, `response_limit_include_partials`, `response_limit_custom_text`, `survey_time_limit_days`, `survey_time_limit_hours`, `survey_time_limit_minutes`, `survey_expiration`, `survey_auth_enabled_single`, `save_and_return`, `save_and_return_code_bypass`, `edit_completed_response`, `end_survey_redirect_next_survey`, `end_survey_redirect_redcap_share_before_next_survey`, `end_survey_redirect_next_survey_logic`, `end_survey_redirect_url`, `repeat_survey_enabled`, `stop_action_delete_response`, `stop_action_acknowledgement`, `confirmation_email_from_display`, `confirmation_email_from`, `confirmation_email_subject`, `confirmation_email_content`, `confirmation_email_attach_pdf`

The reviewer checks that a styled Survey Settings CSV differs from the original only in design columns.

## Custom CSS rules

- Prefer built-in settings; keep CSS small.
- Target ids built from the project's own variable names (e.g. `#phq9_01-tr` for a field's row, `#phq9_01-sh-tr` for its section header). REDCap warns that its internal ids and classes (e.g. `#questiontable`, `.labelrc`) can change without notice.
- Do not include `<style>` tags.
- Host images yourself (e.g. a public File Repository link), never on free image hosts.
- Put a version number and the REDCap version it was tested on in a comment at the top; re-check after each upgrade.
