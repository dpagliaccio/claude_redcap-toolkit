# Build patterns

Reusable designs. Test each one in a development copy of the project before using it with participants.

## Missing-item reminder (offered by default; the person decides)

A gentle note at the end of a survey saying how many questions were left blank. Participants can still skip.

1. A hidden calculated field that counts blank answers:
   `sum(if(isblankormissingcode([item_01]),1,0), if(isblankormissingcode([item_02]),1,0), ...)`
   For a checkbox question, count it as blank when no box is ticked: `if(sum([q(1)],[q(2)],[q(3)])=0,1,0)`.
   Annotation: `@HIDDEN-SURVEY` (still visible to staff on the form).
2. A descriptive field at the end of the survey with branching `[item_missing] > 0` and a label such as: "You left [item_missing] question(s) blank. You can go back to answer them, or continue." Pipe the count.
3. On multi-page surveys, put the note on the last page and make sure the Back button is allowed.
4. Exclude items that are supposed to be blank (hidden by branching) from the count, or the number will be wrong: wrap each term as `if([shown_condition] and isblankormissingcode([item]),1,0)`.

## Scores

- Use the instrument's published scoring rules: item list, reverse-scored items (see above), allowed missing items and prorating.
- Write the missing rule into the calculation, e.g. total only when all items answered:
  `if(isblankormissingcode([a]) or isblankormissingcode([b]), '', sum([a],[b]))`
  (`sum()` ignores blanks, so a plain sum silently treats skipped items as 0.)
- Hide score fields from participants with `@HIDDEN-SURVEY` unless the plan says to show them.
- Text summaries: `@CALCTEXT(if([total]>=10,'At or above cut-off','Below cut-off'))` on a text field.

## Calculated fields and branching logic (calc, @CALCTEXT, @CALCDATE)

REDCap fills calculated values even when branching hides the field. A hidden field that holds a value raises REDCap's prompt to erase it (known_behavior.md KB-001). Two patterns avoid that:

1. **Hidden helper fields** (they only feed other fields or summaries): `@HIDDEN` (or `@HIDDEN-SURVEY`) and **no branching logic**; the condition goes inside the formula:
   - calc: `if([consent_given] = '1', sum([a],[b]), '')`
   - @CALCTEXT: `@CALCTEXT(if([status] = '2', 'Due', ''))`
2. **Visible calculated fields shown only sometimes**: keep the branching, and make the formula's outer `if()` use **the same condition** with `''` as the false branch: branching `[consent_given] = '1'`, formula `if([consent_given] = '1', <formula>, '')`. Live-tested: no prompt, also on existing records (KB-008).

How validate.R rates `CALC-BRANCHING`:

| Design | Rating |
|---|---|
| @HIDDEN / @HIDDEN-SURVEY / @HIDDEN-FORM plus branching | critical: remove the branching (warning if the formula is already in the safe pattern below) |
| Outer `else` returns a value (e.g. `'Not assessed'`) | critical: the prompt is certain whenever the field is hidden |
| No outer `if()` around the formula | critical: the field can hold a value while hidden |
| @CALCDATE with branching (it cannot hold an `if()`) | critical: remove the branching or use @CALCTEXT with `if()`; accept it only if the input date is always blank while hidden |
| Outer `if()` returns `''` in one branch but its condition differs from the branching (e.g. `if([x]='', '', f([x]))`) | warning: check it returns `''` whenever the branching hides the field |
| Outer `if()` with the branching condition and `''` | safe (counted in a note) |

The condition is compared as text after removing spaces and outer parentheses and unifying quotes, `!=`/`<>` and quoted numbers (`'1'` = `1`); logically equal but differently written conditions are rated "differs".

## Data Quality rule H

Changing a calculation does not change values already stored: they change when a form is saved, or when someone runs Data Quality rule H ("Incorrect values for calculated fields") and its fix, which rewrites stored values to what the formula gives now. For calculations that build "final" text (a finished note, a status sentence), that rewrite can replace text people rely on (whether rule H includes @CALCTEXT/@CALCDATE on your server: known_behavior.md KB-009). Whenever a change touches calculations, `setup_steps.md` includes this caution:

> Do not run Data Quality rule H's fix on <forms> until the change has been checked on existing records; rule H rewrites stored calculated values to what the new formula gives.

## Reverse-scored items

Setup asks which approach the project uses (project_conventions.md, "Choice codes and missing data"). The build interview asks which items are reversed, and from which scoring key; never guess.

| Approach | How | Pros | Cons |
|---|---|---|---|
| A. Keep raw, reverse in the score (suggested) | Items keep the published codes in the order shown. The total calculation reverses the items listed in the scoring key. | Stored values match what the participant chose and the published item coding; matches NDA structures that expect responses as given; nothing reversed twice by later analysts. | The reversal lives in the formula; reviewers must check it against the key. |
| B. Keep raw, plus a reversed copy | As A, and each reversed item gets a hidden calc field (`<item>_r`, @HIDDEN-SURVEY); the total sums the `_r` copies. | Same as A, and the reversed values are visible for checking, filtering and export. | More fields; names must stay within the length limit. |
| C. Reverse in the item's codes | The choice codes themselves run the other way (e.g. `4, Strongly disagree \| ... \| 0, Strongly agree`), so stored values are already reversed and the total is a plain sum. | Simple totals. | Exported values no longer match the published item coding; analysts who apply the scoring key again reverse twice; NDA submission needs a transform; mixed directions in one scale are easy to miss. Use only when the published scoring key itself defines the codes this way. |

Formulas (items coded `min`..`max`; reversed value = `min + max - value`):
- 0–3 item: `if(isblankormissingcode([scale_04]), '', 3 - [scale_04])`
- 1–5 item: `if(isblankormissingcode([scale_07]), '', 6 - [scale_07])`
- Approach A total, items 1–3 with item 2 reversed, all items required for a score:
  `if(isblankormissingcode([scale_01]) or isblankormissingcode([scale_02]) or isblankormissingcode([scale_03]), '', [scale_01] + (3 - [scale_02]) + [scale_03])`

Record in build_notes.md which items were reversed and the source of the scoring key. The reviewer checks the list against the key.

## Branching styles

- Hidden until needed (participant surveys): `[parent] = '1'`; the follow-up appears only after the triggering answer.
- Shown until excluded (staff forms): `[parent] <> '0'`; the follow-up is visible while the parent is blank and disappears only when the answer rules it out. Data-entry staff see every field they may need.

## Dates and ages

- Age at visit: `age_at_date([dob], [visit_date])` (see special_functions_v17.6.7.md). For other intervals use `datediff([date1], [date2], 'd', true)`; with `true` the result is signed (negative when date1 is later).
- Prefer storing age rather than date of birth where the plan allows (see identifiers.md).
