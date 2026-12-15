# Identifiers

REDCap's "Identifier?" flag (column K) lets people export data with flagged fields removed or hashed. Flag every field that could identify a participant. The reviewer warns about likely identifiers that are not flagged; it never blocks on them, because only a person can judge context.

## HIPAA Safe Harbor identifiers

From 45 CFR 164.514(b)(2)(i). Data about a participant, their relatives, employers or household members:

1. Names
2. Geographic units smaller than a state: street address, city, county, precinct, ZIP code and equivalent geocodes (the first three ZIP digits may be kept only under the conditions in the rule)
3. All elements of dates (except year) directly related to a person: birth, admission, discharge, death; and all ages over 89 (and date elements showing such an age)
4. Telephone numbers
5. Fax numbers
6. Email addresses
7. Social Security numbers
8. Medical record numbers
9. Health plan beneficiary numbers
10. Account numbers
11. Certificate or license numbers
12. Vehicle identifiers and serial numbers, including license plates
13. Device identifiers and serial numbers
14. Web URLs
15. IP addresses
16. Biometric identifiers, including finger and voice prints
17. Full-face photographs and comparable images
18. Any other unique identifying number, characteristic or code (except a study code that is not derived from identifying information)

## How the toolkit applies this

- Flag (Identifier? = y): names, contact details (address, phone, email), date of birth, MRN and other ID numbers, signatures and photos, free-text fields meant to hold any of these.
- Dates of visits: not flagged by default. REDCap's export options can shift or remove dates; decide per project and record it.
- Age: fine as a number; ages over 89 are an identifier under Safe Harbor. Suggest capping displayed/exported age or recording the decision.
- Free-text (notes) fields: suggest a field note such as "Do not enter names or other identifying details", or flag the field.
- Record ID: must not contain identifying information (no initials, no dates of birth).
- e-Consent: name and signature fields on consent forms are identifiers.
- Your IRB and institution may have stricter rules; project_conventions.md records any.

The script check [IDENT-POSSIBLE] looks for words in field names and labels and for validation types (email, phone, zipcode, ssn, mrn, signature). It misses identifiers described in other words ("Where should we mail your gift card?"); the reviewer reads labels for meaning.
