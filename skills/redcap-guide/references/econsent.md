# e-Consent

Setup asks whether the project uses REDCap's e-Consent framework. If yes, it records the answers below in project_conventions.md. The builder drafts dictionary parts; the person does the settings in REDCap (listed in setup_steps.md). Ask your REDCap administrator which e-Consent features are turned on for our server.

## Questions setup asks

- Which instruments are consent forms (main consent, assent, parental permission, HIPAA authorization, optional addenda)?
- Consent versions: how versions are tracked; whether versions differ by site (DAG) or language (Multi-Language Management).
- Signature: signature fields (file field with signature validation), typed name, date fields.
- Identity fields to include on the consent PDF (name, date of birth): these are identifiers.
- Who attests (study staff) and how (an attestation form or fields).
- Where signed PDFs are stored (REDCap File Repository and/or an external system) and who can see them.
- Whether participants receive a copy (see alerts_and_email.md).

## Dictionary parts the builder may draft

- Consent text as descriptive fields, copied exactly from the IRB-approved document the person supplies, with the version and approval date shown.
- A field for the consent version, using @CONSENT-VERSION where the e-Consent framework sets the version (the tag fills only when the field is blank and the form is taken as a survey).
- Signature, typed name and date fields, flagged as identifiers.
- Optional consent questions (e.g. future contact, sample storage) as yes/no fields.

## Rules

- Never edit consent wording. If wording must change, the person supplies the new IRB-approved text and version.
- Keep consent instruments on the protected list once the study is enrolling, unless the change request is a new approved version.
- The reviewer checks: wording matches the supplied version; identifiers flagged; version recorded; no logic hides required consent elements.
