# Live tests: <changeset>

Tests to do after upload, for behaviour the scripts and the reviewer cannot see. The builder lists the tests; a person does them and fills in the last two columns. Close-out copies answered questions into `known_behavior.md`.

How to test (preferred: a copy of the project without records, Project Setup > Other Functionality > Copy the project):

1. **Existing records first.** If the change alters calculations or branching, create the test records marked "existing record" in the copy **before** uploading the draft, so they hold values from the current design. Most problems with calculations and branching show up on records that already hold values.
2. Upload the draft to the copy.
3. Open the existing records, then create the "new record" ones, and work through the rows.
4. Rows marked **production gate** only mean something in production (a copy has no real records), e.g. REDCap's Draft Mode summary showing that a field to be deleted holds no data. Do them during the upload, before submitting.

If the PI decides to test in production instead: one clearly named test record (e.g. `TEST-<date>`), straight after upload; record "tested in production (PI decision)" in the CHANGELOG Exceptions column.

| # | What to test (steps) | Record (new / existing / production gate) | Expected | Related (setup step, known_behavior ID) | Result (pass / fail, what happened) | Tested on (date, REDCap version, copy or production) |
|---|---|---|---|---|---|---|
| 1 |  |  |  |  |  |  |
