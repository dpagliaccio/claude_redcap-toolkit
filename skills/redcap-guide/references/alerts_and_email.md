# Alerts, emails and Protected Email Mode

## What the toolkit can draft

REDCap Alerts & Notifications can be downloaded and uploaded as a CSV (Alerts & Notifications page, upload/download option). Column names depend on the REDCap version, so:

1. Ask the person to download the project's current alerts CSV (even if empty) into `baseline/`.
2. Draft new or changed alerts in the change folder using exactly those columns.
3. The person uploads it, then opens each alert in REDCap to confirm the trigger, recipients and schedule, and sends a test to a staff address.

If no download is available, write the alerts as plain setup steps (setup_steps.md) instead of a CSV.

## Ideas to offer (the person chooses)

- **Consent copy to the participant**: after e-Consent, email a copy or link of the signed PDF (check the IRB allows emailing it).
- **Internal missing-data alert**: email staff when a form is saved with required items blank or a key visit is overdue.
- **Safety alert**: email the clinician on call when a safety item crosses a threshold (e.g. any answer above 0 on a suicidality item). Must follow the study's safety protocol; confirm with the PI and IRB before use. Alerts are not monitored in real time.
- **Visit summary**: email staff a short summary (scores, flags) after a visit form is completed. Pipe study IDs, not names.
- **Reminders**: survey reminders usually belong in Automated Survey Invitations, not alerts.

## Protected Email Mode

Setup asks whether to use it for participant-facing emails. When on, the email's content is not sent in the email itself; the recipient gets a notice with a link to read the message in REDCap. It can apply to all alerts, survey invitations and confirmation emails, or only to those that pipe Identifier fields. Check the exact behaviour and where the setting lives on our server before describing it to an IRB. Record the choice in project_conventions.md.

## Lab rule: alerts that email participants

Every alert that emails a participant (a recipient piped from a field, or a participant smart variable, in To, CC or BCC):

1. **CCs a staff member**: a typed staff address, or a field listed in `staff_email_fields`. BCC does not count: the participant should see that the team is copied.
2. **Sets "Email to send email-failure errors"** to a staff address. REDCap sends failure notices for that alert to this address, so the team learns when a participant's address rejects the message (for example a wrong address or an attachment that is too big). It does not catch every undelivered email: a message that is accepted and then filtered as spam produces no notice, so staff still follow up when a participant says nothing arrived.

Who counts as staff comes from project_settings.json: `staff_email_domains` (typed addresses on these domains, including subdomains) and `staff_email_fields` (fields that hold staff addresses). Every other piped field counts as a participant address. Smart variables other than participant ones (e.g. `[user-email]`) are reported as "cannot tell"; list them or leave them.

`check_alerts.R --alerts drafts/<cs>/<alerts CSV>` checks a draft (missing CC or failure address: critical); `check_alerts.R --xml baseline/<Project XML>` and `read_project_xml.R` check the alerts already in REDCap (warnings). Exceptions the team accepts go in `accepted_findings` (ALERT-STAFF-CC or ALERT-EMAIL-FAILED, field = the alert as the report names it).

In the Project XML the failure address is the alert's `email_failed` attribute; in the alerts CSV the column is named like `email-failed` (the script matches either spelling). The XML's `email_deleted` attribute is not used to skip alerts: in a 17.6.10 export it was 1 on alerts that were still sending.

Sources for the setting: the Yale REDCap FAQ "Alerts & Notifications" (v2.0, 2024) describes "Email to send email-failure errors" as notifying the designated person when the recipient's email system rejects the message; the University of Alberta REDCap help notes that REDCap cannot tell whether a message was delivered.

## Rules for drafts

- Never pipe identifier fields into an email unless the project allows it and Protected Email Mode covers it.
- Use the study ID, not names, in internal alerts.
- Write the trigger logic with the same checks as branching logic (fields, events, codes).
- Mark any alert that changes participant contact "needs PI/IRB check".
- Alerts to participants follow the lab rule above (staff CC, staff failure address); run `check_alerts.R` on the draft CSV.
