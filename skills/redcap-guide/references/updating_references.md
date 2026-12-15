# Updating the REDCap reference pages

The name lists (action tags, smart variables, special functions) come from three help pages on our own REDCap server, so they match what our server supports. They are saved for REDCap v17.6.7. After a REDCap upgrade, or for a server running another version, update them.

## When to refresh

The lists of action tags, smart variables and special functions are taken from one server version. Refresh them:

- after every server upgrade, including patch releases (17.6.7 → 17.6.10): patch releases can add or change tags;
- when a script says so: `read_project_xml.R` (XML-NAMES-VERSION, from the version in the Project XML), `status.R` (STATUS-NAMES-VERSION, from project_settings.json `redcap_version`), or validate.R's note "No name list for REDCap ...".

Who: one person in the lab, once per server version; commit the new files to the lab's toolkit repository so every computer gets them with `git pull`. Until then the scripts fall back to the newest list they have and say so.

## Check the version

The version is in the address bar of any REDCap page: `https://<server>/redcap_v17.6.7/...`. Setup compares it with the saved version.

## Save the pages

Open each page while logged in to REDCap, and save it as PDF (browser Print > Save as PDF):

- Action tags: `https://<server>/redcap_v<version>/Design/action_tag_explain.php`
- Smart variables: `https://<server>/redcap_v<version>/Design/smart_variable_explain.php`
- Special functions: `https://<server>/redcap_v<version>/DataEntry/special_functions_explanation.php`

The action tag page lists tags from external modules installed on the server, with module names. That is how the module tag list stays current.

## Convert

Either:

- **Script**: `Rscript tools/convert_reference_pages.R --version <version> --action-tags <file> --smart-variables <file> --special-functions <file>` from the toolkit folder. Needs the `pdftotext` program (poppler) or the R package `pdftools` to read PDFs; you can also give .txt files. Writes new `*_v<version>` files into this folder and keeps the old ones.
- **Claude**: in Claude Code, ask "Update the REDCap reference pages to version <version> from these PDFs", attach the three PDFs, and ask it to follow this file and the format of the existing v17.6.7 files.

Then:

1. Compare the new names JSON with the old one (counts of tags, functions, smart variables). Large drops mean the conversion missed something.
2. Set `redcap_version` in each project's project_settings.json.
3. Run the tests: `Rscript tests/run_tests.R`.
4. Record the update in the toolkit CHANGELOG.md.
