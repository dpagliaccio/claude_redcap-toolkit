# REDCap dictionary toolkit for Claude Code

> **DRAFT README — edit before sharing.** Sections marked ✏️ need lab-specific details.

A set of Claude Code agents, skills and R scripts that help lab staff design, change, style and review REDCap data dictionaries, with an independent review before anything is uploaded.

**Version:** see the `VERSION` file (scripts print it; CHANGELOG.md lists changes)  ·  **REDCap reference pages:** v17.6.7  ·  ✏️ **Maintainer:** <name, email>

## What it does

- **Build**: turns an agreed change ("add the GAD-7 at baseline and week 4, with a total score") into a REDCap Data Dictionary CSV, via a JSON spec and an R build script.
- **Style**: helps choose and draft the look of surveys and forms (themes from institutional colors, text size, layout, CSS), with preview mockups.
- **Review**: an independent, read-only reviewer checks every draft against REDCap's rules, the project's conventions and study plan, identifiers, NDA mapping and NIMH common data elements, and rates the risk of each change for projects that already hold data.
- **Test**: the toolkit tests itself (R script tests with planted errors; reviewer tests) so a review can be trusted.
- **Ideas**: suggests improvements (calculated fields, alerts, data quality rules, modules) on request.

## Safety design

- **Metadata only.** The toolkit works with exported metadata files (data dictionary, Survey Settings, events, mapping, alerts, NDA definitions). It never needs participant data. Files with `_DATA_` in the name (REDCap data exports) are blocked by hooks, permission rules, the R scripts and `.gitignore`.
- **No live access.** No API tokens, no REDCap logins. A person downloads every file and uploads every result.
- **Drafts only.** Agents can write only in the workspace's `drafts/` folder (and their own memory folder). Enforced by a hook (`hooks/guard.sh`), not just instructions.
- **Limited commands.** Agents may run only the toolkit's own R scripts. Enforced by the same hook.
- **Independent review.** The reviewer has no memory, cannot write files, and cannot read the builder's notes.
- **Review gate.** No upload without a passing review with every warning decided by a person.
- **Protected forms.** Forms listed per project (e.g. forms holding active data, consent) are never changed; the build script refuses.

## Requirements

- Claude Code (✏️ version tested: …)
- macOS or Linux with bash. Windows: Git Bash, install with `--copy` (untested).
- R ≥ 4.1 (≥ 4.2 on Windows) with the `jsonlite` package for script checks and tests. Without R the agents still work, but script checks and the tester are skipped and every report says so.
- Optional: `jq` (the hooks have a built-in fallback).

## Install

```bash
git clone ✏️<repo-url> ~/tools/redcap-toolkit      # a permanent place, not Downloads
cd ~/tools/redcap-toolkit
bash install.sh         # links into ~/.claude; use --copy on Windows or if links fail
Rscript ~/.claude/redcap-toolkit/tests/run_tests.R  # should end with TESTS: passed=N failed=0
bash ~/.claude/redcap-toolkit/tests/test_guard.sh   # should end with failed=0
```

The installer warns when the toolkit folder looks temporary (Downloads, Desktop, a temp folder). Each workspace records the newest toolkit version used on it (`toolkit_version`); `validate.R` and `status.R` warn on a computer whose toolkit is older (TOOLKIT-OLD): run `git pull` and `bash install.sh` there.

**Where the files live.** The default install puts only links in `~/.claude` (`~/.claude/redcap-toolkit`, `~/.claude/agents/redcap-*.md`, `~/.claude/skills/redcap-*`); the real files stay in the folder you installed from, so that folder must not be moved or deleted. If you move it, run `bash install.sh` again from the new place (old or broken links are replaced). With `bash install.sh --copy`, everything is copied into `~/.claude` and the downloaded folder can be deleted; update by downloading the new version and running `--copy` again.

In Claude Code, ask "what agents are installed?" and check that the five `redcap-*` agents are listed (newer Claude Code versions removed the `/agents` menu), and type `/redcap-` to see the workflows. Update later with `git pull` (link install) or by re-running `./install.sh --copy`. Remove with `./install.sh --uninstall`.

## Quick start

1. Make an empty folder for the project workspace on approved storage (not a personal cloud folder), open a terminal there, and start Claude Code.
2. Run `/redcap-setup`. It checks R, asks for your REDCap version, creates the workspace, and walks through the project's conventions (naming, codes, missing data, study structure, protected forms, NDA, surveys, e-Consent, email, languages, formatting). Any question can be answered "don't know yet".
3. Existing project: download the Data Dictionary and the metadata-only Project XML (and Survey Settings, longitudinal files if any) into `baseline/`, then run `/redcap-review`.
4. To change the dictionary: `/redcap-build add <what>`. To change the look: `/redcap-style`. For suggestions: `/redcap-ideas`.
5. Upload the reviewed files in REDCap yourself (Draft Mode for production projects), do the live tests in `test_results.md`, then run `/redcap-closeout`.

Always start Claude Code in the workspace folder; the workflows check this and stop if not.

## Workflows (slash commands)

| Command | What happens |
|---|---|
| `/redcap-setup` | Environment and version check, workspace, conventions interview, setup gate |
| `/redcap-build` | Design interview → redcap-builder → redcap-reviewer + redcap-tester in parallel → your decisions → upload steps |
| `/redcap-style` | Styling options interview → redcap-stylist (mockups, Survey Settings, CSS) → review + tests |
| `/redcap-survey-behavior` | Save & Return, auto-continue, limits, confirmation emails, turning surveys on/off, form display logic → redcap-builder → review + tests |
| `/redcap-review` | Review the baseline dictionary or any hand-made draft; `/redcap-review drift` compares fresh downloads with the last confirmed baseline |
| `/redcap-closeout` | After an upload: CHANGELOG entry (with exceptions), fresh baseline, test results → known behaviour, move to history/ |
| `/redcap-ideas` | Up to 5 ranked improvement ideas from redcap-innovator |

## Agents

| Agent | Model | Memory | Can write | Role |
|---|---|---|---|---|
| redcap-builder | Opus | project | drafts/ | JSON spec → dictionary CSV, setup steps, longitudinal and alerts drafts; survey behavior changes and form display logic |
| redcap-stylist | Sonnet | project | drafts/ | Themes, mockups, Survey Settings changes, CSS, label formatting |
| redcap-reviewer | Sonnet | none | nothing | Independent review; scripts + reading checks; severity-rated report |
| redcap-tester | Haiku | none | nothing | Runs script tests every review; reviewer tests at setup/after changes |
| redcap-innovator | Opus | project | drafts/ | Ranked ideas; suggests, never builds |

Memory (`memory: project`) lives in each workspace's `.claude/agent-memory/<agent>/` at the workspace root; the guard blocks notes anywhere else.

## What's in the repository

```
agents/                    the five agents
hooks/guard.sh             write/read/command guard used by the agents
skills/redcap-guide/       shared knowledge, preloaded into every agent
  references/              REDCap rules, spec format, review checklist, identifiers,
                           NDA, NIMH CDEs, longitudinal, alerts, e-Consent, styling,
                           Project XML, known (live-tested) behaviour,
                           and the v17.6.7 action tag / smart variable / function pages
  scripts/                 R: validate (incl. form display logic and Project XML), build, diff,
                           check_settings, apply_settings, apply_behavior, check_nda,
                           read_project_xml (summary and drift), status (close-out check),
                           find_refs (where a field or phrase is used),
                           check_alerts (lab rule for alerts that email participants)
  lab/lab_conventions.md   ✏️ lab-wide conventions (example values; edit)
skills/redcap-setup/       /redcap-setup + workspace templates
skills/redcap-build/       /redcap-build
skills/redcap-style/       /redcap-style
skills/redcap-survey-behavior/  /redcap-survey-behavior
skills/redcap-review/      /redcap-review
skills/redcap-closeout/    /redcap-closeout
skills/redcap-ideas/       /redcap-ideas
tests/                     R script tests (fixtures with planted errors), reviewer agent tests, guard tests
tools/                     convert_reference_pages.R for REDCap upgrades
install.sh
```

Each REDCap project gets its own workspace folder (layout in `skills/redcap-guide/references/project_files.md`). Workspaces hold metadata and drafts only and can be their own git repositories.

## Lab conventions ✏️

Edit `skills/redcap-guide/lab/lab_conventions.md` with the lab's agreed naming, coding and missing-data rules before sharing. Projects can override any of them in their own `project_conventions.md`.

## After a REDCap upgrade

The action tag, smart variable and function lists come from our server's own help pages. After an upgrade, follow `skills/redcap-guide/references/updating_references.md` (save three pages as PDF, convert, run the tests).

## Status and known limits

- **Test after every update.** The R scripts are written where no R is available and checked by an independent line-by-line review, so run `Rscript tests/run_tests.R` (0.4.1: 109 tests) and `bash tests/test_guard.sh` (69 checks) after installing an update, and report failures. The installer and the guard hook are tested on Linux before each release; earlier versions were run on macOS with R 4.4.
- Hook paths assume the toolkit is at `~/.claude/redcap-toolkit` (the installer puts it there). If that folder is missing, moved, or points to another toolkit, the agents' guarded actions are blocked until `bash install.sh` is run again.
- Agents may write only in a `drafts/` folder (the one in the folder Claude Code was started in, or one in any toolkit workspace, i.e. a folder holding `project_settings.json`) and in their own notes folder at the workspace root. Run `/redcap-setup` first so the workspace has that file. In Claude Code's default mode, writes also need your approval; new workspaces pre-approve `drafts/` in `.claude/settings.json`.
- Agents may run only the toolkit's Rscript commands, `mkdir -p` inside drafts/, and the listing commands `ls` and `pwd`; the reviewer and tester cannot make scripts write files (`--report`, `--out`, `--out-dir` are blocked for them). Some hosts (e.g. the Code tab of the Claude desktop app) offer no Grep or Glob tools, so searching goes through `find_refs.R`, which lists every place a field or phrase is used in the dictionary, the Project XML, Survey Settings and form display logic files. Where Grep and Glob exist but find nothing, Claude Code's bundled search tool may not run on the machine; its troubleshooting page describes installing ripgrep and setting `USE_BUILTIN_RIPGREP=0`.
- Run-time behaviour (what REDCap does when a form is used) cannot be checked from exported files. The register `references/known_behavior.md` (and each workspace's `known_behavior.md`) records what live tests showed, by REDCap version.
- Not yet confirmed in practice: subagent frontmatter hooks, preloaded skills and `maxTurns` behaviour on our Claude Code version; skill discovery through symlinks (use `--copy` if `/redcap-` commands don't appear); the permission rule syntax in the workspace `.claude/settings.json`.
- The Grep tool can still search inside a data file if one is left in the workspace; keep data exports out of workspace folders.
- Alerts, longitudinal and REDCap-version-specific CSV headers are taken from each project's own downloads, not hard-coded.
- maxTurns values are starting guesses; adjust after measuring real runs.
- Windows is untested.
- R's text locale: if R runs without a UTF-8 locale (`Sys.getlocale()` returns "C", common when Claude Code starts R), versions before 0.1.4 wrote accented letters and non-breaking spaces as `<U+00E9>`-style codes. 0.1.4 writes files byte for byte, switches R to a UTF-8 locale when one exists, and flags any `<U+...>` codes as critical (ENCODING-ESCAPE, DIFF-ENCODING). Optional: add `export LANG=en_US.UTF-8` to `~/.zshrc`.

## Contributing ✏️

Changes to agents, skills or scripts: open a branch, run both test suites, run the reviewer agent tests (ask Claude Code: "use redcap-tester to run the agent tests"), and add a line to `CHANGELOG.md`.

## License ✏️

<choose a license or "internal use only">
