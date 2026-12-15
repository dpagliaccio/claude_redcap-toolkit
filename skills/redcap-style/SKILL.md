---
name: redcap-style
description: Draft the look of a REDCap project's surveys and forms - themes from institutional colors, text size, layout, labels, Survey Settings and CSS - through a design interview, redcap-stylist, and an independent review. Use when someone wants to change how surveys or forms look.
argument-hint: "[what to restyle]"
---

# /redcap-style

Runs in the main conversation, in a project workspace folder. You walk the person through the styling options, hand the drafting to redcap-stylist, then always run redcap-reviewer and redcap-tester. The options guide is `../redcap-guide/references/styling_options.md`.

## 1. Check the workspace
- **Start folder.** Run `pwd`. The current folder must be the workspace (it holds `project_settings.json` and `project_conventions.md`). If it is not, stop: tell the person which folder Claude Code was started in and ask them to quit and start Claude Code in the workspace folder, because agent notes, permissions and the scripts' paths depend on it. No workspace yet: offer `/redcap-setup`.
- **Open close-outs.** Run `status.R` and mention, in one or two lines, any change folders that were uploaded but not closed out (offer `/redcap-closeout`). Do not block on them.
- Read the Formatting and Surveys sections of `project_conventions.md`.
- Ask for current files in `baseline/`: Survey Settings CSV (needed for survey styling), data dictionary, and any form CSS. Confirm they are current.
- Ask whether the project already has a look to keep. If yes, that look is the starting point for this project only.
- Show the person how the current surveys differ from each other: run `check_settings.R --new <baseline Survey Settings CSV>` and present its "Settings across surveys" table (settings that differ between surveys, text versions such as different CSS or completion text, and non-default values). Ask which differences are intended and which should be made consistent; record the answers in `request.md`.

## 2. Design interview
Go through the option groups in styling_options.md, one group at a time: what each option does, the choices, the trade-off, and a suggested default. The person needs to see the range of options, not only the default. Use AskUserQuestion for choices.
1. Overall look (theme: REDCap default, one of the 10 built-in themes, or custom from institutional hex codes; logo; width: fixed or 50–100%).
2. Text (font from the list in `survey_settings_csv.md`; size Normal, Large or Very large; size control; text-to-speech).
3. Answer controls (enhanced buttons, alignment, matrix use).
4. Flow and navigation (pagination, page numbers, back button, numbering, button text, required-field hint).
5. Text content and structure (section headers, HTML in labels, cosmetic action tags, instructions and completion text, required survey text, missing-item reminder).
6. Custom CSS only if needed; then offer the optional CSS enhancements menu (6b) and phone vs computer options.
7. Accessibility check.
Record new decisions in `project_conventions.md` (Formatting), marking defaults and "don't know yet" items.

Summarize the agreed design and get a clear yes.

## 3. Start the stylist
- Create `drafts/<YYYY-MM-DD>_style_<slug>/` and write `request.md` with the design answers.
- Start **redcap-stylist** with: `WORKFLOW: redcap-style`, the absolute workspace path, the change folder, and the agreed design.
- Show the person the mockups (`mockups/*.html`); let them pick a theme option or ask for changes before the final files. Restart the stylist with their choice if needed.

## 4. Review (always)
Before starting the reviewer, check (Glob or `ls`) that the change folder has `script_checks.md` (and `diff_vs_baseline.md` for existing projects) from this round. If missing, run the scripts yourself with `--report` (exact forms in the redcap-guide SKILL.md). Never tell the builder or stylist to skip the scripts; if R is missing, the project conventions say so and they check by reading.

Start **redcap-reviewer** and **redcap-tester** in the same message (parallel). Save `review_report.md` and `test_report.md` in the change folder. Same rules as /redcap-build: a failed tester run means the review is not a pass; FAIL goes back to the stylist (at most two rounds).

## 5. Upload (by the person)
After a pass with warnings decided:
1. Survey Settings: upload `SurveySettings.csv` (Online Designer, survey settings upload). Survey CSS goes live immediately, even in production; check a survey right after.
2. Dictionary changes (labels, notes): upload `DataDictionary.csv` as in /redcap-build (Draft Mode in production).
3. Form CSS: paste each `form_css/<form>.css` into that instrument's CSS setting in the Online Designer (goes through Draft Mode in production).
4. Items in `setup_steps.md` (logo, theme choices not in the CSV).
5. Check one survey on a phone and on a computer.

## 6. After upload
Run `/redcap-closeout` for the change folder (CHANGELOG entry with any exceptions; fresh baseline downloads: Survey Settings, dictionary, Project XML, form CSS copies; test results; move to `history/`).
