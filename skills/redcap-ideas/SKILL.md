---
name: redcap-ideas
description: Get a short, ranked list of improvement ideas for a REDCap project from redcap-innovator - automation, calculated fields, alerts, data quality, dashboards, modules. Use when someone asks what could be improved or automated in their REDCap project.
argument-hint: "[focus, e.g. data quality, participant burden, staff alerts]"
---

# /redcap-ideas

Runs in the main conversation, in a project workspace folder.

1. Start folder: run `pwd`; the current folder must be the workspace (it holds `project_settings.json`). If not, stop and ask the person to restart Claude Code in the workspace folder. Check `project_conventions.md` and a current baseline dictionary exist (and the Project XML, if the project has alerts or repeating forms). Ask for a focus if the person has one (data quality, participant burden, staff workload, safety monitoring, reporting, NDA readiness).
2. Start **redcap-innovator** with the absolute workspace path and the focus. It writes `drafts/<YYYY-MM-DD>_ideas/ideas.md`.
3. Present the ideas briefly. For each, the person says: pursue, not now, or no (with a reason, if they like). Write their answers to `drafts/<YYYY-MM-DD>_ideas/decisions.md`. The innovator reads earlier decisions next time, so rejected ideas are not repeated.
4. For each idea to pursue: offer `/redcap-build` (or `/redcap-style`) with the idea as the request. Ideas marked "needs PI/IRB check" need that check first; ideas that need a module not yet enabled need the REDCap administrators.
