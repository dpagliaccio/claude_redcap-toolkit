# Action tags from external modules installed on our server (v17.6.7)

Source: the server's own Action Tags page, saved 2026-12-11. The text is the module authors'. Internal reference; re-save after every upgrade.

These tags work only in projects where the module is enabled. Check project_conventions.md (enabled modules, from /redcap-setup) before using one. A module being installed on the server does not mean it is enabled in a project.

One row on the saved page (DYMO Labels v1.1.5) showed no tag name; check the live page if you use that module.

## Modules with action tags (18)
- Auto Populate Fields (v2.7.0)
- Auto-Save Value (v2.1.0)
- Barcodes (v1.0.1)
- Date Validation Action Tags (v1.1.2)
- Extended Reports (v2.4.7)
- HIDESUBMIT Action Tags (v3.1.0)
- IP Encrypt (v1.6.0)
- Image Map (v1.15.0)
- Instance Table (v1.13.5)
- MGB Random Number ActionTag (v1.1.0)
- OptGroup (v1.0.0)
- PDF Injector (v3.1.1)
- QR Code (v1.2.3)
- Rank Field (v1.0.1)
- Stopwatch (v1.2.0)
- Survey Auth (v2.4.0)
- Time Enhancements (v1.0.2)
- Validation Tweaker (v2.2.3)

## Tags

### @ADDDAYSBUTTON
Module: Time Enhancements (v1.0.2)
Adds a button below the date field with configurable text that adds, or subtracts, some number of days from today. E.g. @ADDDAYSBUTTON="3,Three Days" will create a button with that sets the date field to the date three days from today.

### @ALLOWFUTURE
Module: Validation Tweaker (v2.2.3)
If the option in the Validation Tweaker module project settings to prohibit entry of dates by default in the future (after current date) is enabled, use this action tag on a date or datetime field to override this validation.

### @AUTOSAVE
Module: Auto-Save Value (v2.1.0)
Tag a text field with @AUTOSAVE to have the value saved automatically after its value is updated.

### @AUTOSAVE-FORM
Module: Auto-Save Value (v2.1.0)
As @AUTOSAVE, but in data entry mode only, not in survey mode.

### @AUTOSAVE-FORM-HIDEICON
Module: Auto-Save Value (v2.1.0)
As @AUTOSAVE-FORM, but suppress the field's save icon where in data entry mode it would normally be shown.

### @AUTOSAVE-SURVEY
Module: Auto-Save Value (v2.1.0)
As @AUTOSAVE, but in survey mode only, not in data entry mode.

### @AUTOSAVE-SURVEY-SHOWICON
Module: Auto-Save Value (v2.1.0)
As @AUTOSAVE-SURVEY, but show the field's save icon where in survey mode it would normally be suppressed.

### @BARCODES
Module: Barcodes (v1.0.1)
Apply this action tag to a field of type Text Box only. The generated barcode will be shown instead of the input element. If you want to preserve the field to be editable on the page, use the @BARCODE action tag on a different field that "pipes" in the value with @CALCTEXT or @CALCDATE. If you need the barcode piped to some place, use the field embedding feature. Usage: @BARCODES="Type, Size, L" Here, Type is one of Code 39, Code 128, EAN/UPC, QR, or DM. Size and L are optional values for the display size and whether the barcode acts as a link (QR and DM only).

### @DEFAULT-CALC
Module: Validation Tweaker (v2.2.3)
Evaluates logic that is provided inside a @DEFAULT-CALC() function and sets the field's initial value to the result of the calculation. This allows a field to have a specified default value when viewing the field on a survey or data entry form that has not yet had any data saved for it (i.e., when the form status icon is gray or when a survey page has not had any data entered yet). NOTE: The default value does *not* get applied during any data imports (via API or Data Import Tool) but only operates when viewing survey pages and data entry forms.

### @DEFAULT-FROM-PREVIOUS-EVENT
Module: Auto Populate Fields (v2.7.0)
Sets a field's default value based on its own value in a previous event. To map the default value from another field, specify the source field name as a parameter, e.g. @DEFAULT- FROM-PREVIOUS-EVENT="source_field". Gets priority over @DEFAULT.

### @DEFAULT-FROM-PREVIOUS-EVENT_
Module: Auto Populate Fields (v2.7.0)
Analogous to @DEFAULT_<N>. Numbered variant of @DEFAULT-FROM-PREVIOUS-EVENT for precedence control when mixing fallback sources.

### @DEFAULT_
Module: Auto Populate Fields (v2.7.0)
Provides the possibility to define secondary, tertiary, etc. default values. If @DEFAULT returns an empty value, the next tag available - e.g. @DEFAULT_1 - is checked. If @DEFAULT_1 returns empty, the next tag available - e.g. @DEFAULT_2 - is checked, and so on. This is useful when a fallback value is needed for piping (e.g. @DEFAULT=" [first_name]" @DEFAULT_1="Joe Doe").

### @FUTURE
Module: Date Validation Action Tags (v1.1.2)
For a date (or datetime) field, uses today + 1 (or now) as range minimum. Current date (time) is NOT within the allowed range.

### @HIDEREPEAT
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides the 'Save & Go To Next Instance' button on data entry forms and the 'Take this survey again' button on surveys if the field is visible due to branching logic.

### @HIDEREPEAT-FORM
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides the 'Save & Go To Next Instance' button on data entry forms if the field is visible due to branching logic.

### @HIDEREPEAT-SURVEY
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides the 'Take this survey again' button on surveys if the field is visible due to branching logic.

### @HIDESUBMIT
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides all save buttons on data entry forms and both the Submit/Next Page button and 'Take this survey again' button on surveys if the field is visible due to branching logic.

### @HIDESUBMIT-FORM
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides all save buttons on data entry forms if the field is visible due to branching logic.

### @HIDESUBMIT-SURVEY
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides the Submit/Next Page button and the 'Take this survey again' button on surveys if the field is visible due to branching logic.

### @HIDESUBMITONLY
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides all save buttons on data entry forms except for 'Save & Add New Instance', and the Submit/Next Page button on surveys if the field is visible due to branching logic.

### @HIDESUBMITONLY-FORM
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides all save buttons except for 'Save & Go To Next Instance' on data entry forms if the field is visible due to branching logic.

### @HIDESUBMITONLY-SURVEY
Module: HIDESUBMIT Action Tags (v3.1.0)
Hides the Submit/Next Page button on surveys if the field is visible due to branching logic.

### @IMAGEMAP
Module: Image Map (v1.15.0)
Converts a radio, checkbox, or text field into a clickable image. For example, to display a male body with clickable body parts, use @IMAGEMAP=CHOIRBODYMAP_MALE. For the full list of image maps and their options, see the Image Map documentation.

### @INSTANCETABLE
Module: Instance Table (v1.13.5)
Tag @INSTANCETABLE=form_name in a descriptive text field to include a table showing data from repeat instances of that form.

### @INSTANCETABLE-ADDBTNLABEL
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-ADDBTNLABEL='Button Label' to specify an alternative label for the "Add New Instance" button ("New Medication", "Add new instance" etc.).

### @INSTANCETABLE-FILTER
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-FILTER='[v]=1' to specify a logic expression to show only instances that match the filter expression.

### @INSTANCETABLE-HIDE
Module: Instance Table (v1.13.5)
Ignore this field in instance all tables.

### @INSTANCETABLE-HIDEADD
Module: Instance Table (v1.13.5)
Suppress the "+ Add New" button on data entry forms.

### @INSTANCETABLE-HIDECHOICEVALUES
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-HIDECHOICEVALUES to suppress the display of choice field values and show only choice labels.

### @INSTANCETABLE-HIDEFORMINMENU
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-HIDEFORMINMENU to hide the link to the repeating form in the Data Collection section of the project page menu.

### @INSTANCETABLE-HIDEFORMSTATUS
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-HIDEFORMSTATUS to suppress the display of the form status field in data entry view. (The form status field is always suppressed in survey mode.)

### @INSTANCETABLE-HIDEINSTANCECOL
Module: Instance Table (v1.13.5)
Hide the '#' column containing instance numbers.

### @INSTANCETABLE-LABEL
Module: Instance Table (v1.13.5)
Tag @INSTANCETABLE-LABEL='column header': Provide an alternative column title for the field in all instance tables.

### @INSTANCETABLE-PAGESIZE
Module: Instance Table (v1.13.5)
Override default choices for page sizing: specify integer default page size, or -1 for 'All'

### @INSTANCETABLE-PREFILL
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-PREFILL='repeatingformfield=value' to have fields on new instances pre-filled with the specified value using fieldname=value pairs in the URL in a manner similar to survey form field pre-filling. Notes: 1. If the tag parameter contains piping expressions then values will be piped live - the form containing the instance table need not be saved. 2. Multiple fields can be pre-filled either by specifying multiple @INSTANCETABLE- PREFILL tags or by specifying a query string-form argument, e.g. @INSTANCETABLE- PREFILL='v1=1&v2=2'. 3. The data entry form field pre-filling capability is not limited to fields referenced in the tag, but is enabled for all fields and forms project-wide.

### @INSTANCETABLE-REF
Module: Instance Table (v1.13.5)
Where you have an instance table on a repeating form that is referencing another repeating form, use @INSTANCETABLE-REF=fieldname to have the instances filtered to show only those where the current instance number is saved in a field on the referenced repeating form. For example, an instance table in a repeating 'Visit' form may be configured to show only instances of the repeating 'Medication' form where the current Visit instance is selected in the visitref field on the Medication form: @INSTANCETABLE @INSTANCETABLE-REF=visitref.

### @INSTANCETABLE-SCROLLX
Module: Instance Table (v1.13.5)
Default behaviour is for a wide table to cause its container to grow. Use this tag to get a horizontal scroll-bar instead.

### @INSTANCETABLE-SORTCOL
Module: Instance Table (v1.13.5)
Use @INSTANCETABLE-SORTCOL=n:direction to specify the column index for the default table sort. The index number should be a positive integer, with 1 being the first column (usually the instance number). Direction is optional and can be asc (default) or desc (case- insensitive) for ascending or descending respectively. The default sort in the absence of this tag is on the first column in ascending order, i.e. @INSTANCETABLE-SORTCOL=1:asc]

### @INSTANCETABLE-VARLIST
Module: Instance Table (v1.13.5)
Use, for example, @INSTANCETABLE- VARLIST=rptfrmvar3,rptfrmvar1,rptfrmvar6,rptfrm_complete to include only the variables from the repeating form that appear in the comma-separated list. Also sets the order of columns in the table rather (default is the order of fields from the form).

### @IP-ENCRYPT
Module: IP Encrypt (v1.6.0)
Captures the IP address of the survey respondent as an encrypted string. Because multiple survey submissions from the same IP address will result in the same encrypted string, @IP-ENCRYPT can be an important tool in identifying potential duplicate submissions and possible fraud. This action tag is typically used with @HIDDEN-SURVEY and @READONLY. If necessary (and with appropriate approvals) the encrypted string can be decrypted by a REDCap administrator. IMPORTANT: Not all submissions from the same IP address represent fraud. @IP-ENCRYPT is intended to be just one piece of the puzzle. NOTE: @IP-ENCRYPT will return an empty string until an Encryption Key is provided in the Control Center EM configuration (requires a REDCap administrator).

### @LOWERCASE
Module: Validation Tweaker (v2.2.3)
Force data entry in a text field to be lowercase.

### @MGB_RANDOMNUMBER
Module: MGB Random Number ActionTag (v1.1.0)
Random number generates a random number between 2 values - defaults to 1 and 100. Also can specify range MGB_RANDOMNUMBER(101,110).

### @NEXTWORKDAYBUTTON
Module: Time Enhancements (v1.0.2)
Adds a "Next Work Day" button below the date field that populates the feild with the next week day.

### @NOTFUTURE
Module: Date Validation Action Tags (v1.1.2)
For a date (or datetime) field, equivalent to using today (or now) as range maximum.

### @NOTPAST
Module: Date Validation Action Tags (v1.1.2)
For a date (or datetime) field, equivalent to using today (or now) as range minimum.

### @OPTGROUP
Module: OptGroup (v1.0.0)
Displays selected dropdown choices as option group labels, wherein the synyax @OPTGROUP='x,y,z' means that choices x, y and z are not selectable, but instead their labels are used as the group labels of the other options.

### @PAST
Module: Date Validation Action Tags (v1.1.2)
For a date (or datetime) field, uses today - 1 (or now) as range maximum. Current date (time) is NOT within the allowed range.

### @PDFI
Module: PDF Injector (v3.1.1)
For a descriptive field, adds a download button targeting an injected PDF by `injection_id`.

### @QRCODE
Module: QR Code (v1.2.3)
Encodes a string value in a QR code. Apply this action tag to a field of type Text Box (without validation) or File Upload only, and specifiy the name of the source field (which needs to be on the same form) as action tag parameter: @QRCODE="source_field". The value of the source field will be converted to a QR code and stored in the field with the action tag. The storage format will depend on the field type: Text box: Base64-encoded string. This could then be used to produce inline-images with <img src="data:image/png;base64, [field_with_qrcode]">. File upload: PNG file. This can then be piped with [qr_file:inline] or attached to Alerts.

### @RANDOMNUMBER
Module: Validation Tweaker (v2.2.3)
Loads a cryptographically secure random number into a blank text field. If the field has validation, the value will adjust to match the number format. The number returned will be a decimal value between 0 and 1, unless the action tag is used in the format @RANDOMNUMBER(x,y) where x and y are two numbers, in which case the number returned will be an integer between x and y (inclusive). NOTE: The random number does not get applied during any data imports (via API or Data Import Tool) but only operates when viewing survey pages and data entry forms.

### @RANK
Module: Rank Field (v1.0.1)
Converts a series of selected text entry fields on a survey page into a drag-and-drop rank order field. Rank order is then stored in each field's value. Must be placed on a descriptive text field. Takes a list of fields to be converted to rankable options using the simplified syntax @RANK=field1,field2,field3,field4,field5. Advanced usage: Parameter is a JSON object that takes options fields: a comma- separated list of text input fields to rank, min: minimum number of fields to include in ranking (optional), max: maximum number of fields to include in ranking (optional), and message: where false suppresses the default message about how many items need to be ranked (optional; default = true). Full example: @RANK= {"fields":"field1,field2,field3,field4,field5","min":2,"max":5,"message":false}.

### @REGEX
Module: Validation Tweaker (v2.2.3)
Validate a field according to a regular expression. The format must follow the pattern @REGEX='????', in which the pattern is inside single or double quotes.

### @REPORT-LABEL
Module: Extended Reports (v2.4.7)
Use @REPORT-LABEL="Alternative field label text" to have reports and exports show some alternative text as the field's label This could be useful to make long question labels more concise, remove piping placeholders, or disambiguate fields with matching labels.

### @STOPWATCH
Module: Stopwatch (v1.2.0)
Turns a compatible field into a stopwatch widget, or writes the result to a separately configured target field. Customize the widget with a JSON parameter object: @STOPWATCH= { "parameter": "value" } See the module documentation for details and examples.

### @STOPWATCH-CAPTURE
Module: Stopwatch (v1.2.0)
Adds a stopwatch that records multiple captures of elapsed time. Configure it in the same way as the @STOPWATCH action tag. See the module documentation for details and examples.

### @STOPWATCH-LAP
Module: Stopwatch (v1.2.0)
Adds a stopwatch that records multiple laps. Configure it in the same way as the @STOPWATCH action tag. See the module documentation for details and examples.

### @SURVEY-AUTH
Module: Survey Auth (v2.4.0)
This action tag enables authentication for a survey when used on any field of a survey instrument (there must be at most one action tag per instrument). This action tag supports optional parameters (use none, any, or all): @SURVEY-AUTH(success=value, username=fieldname, email=fieldname, fullname=fieldname, timestamp=fieldname) When username, email, fullname, or timestamp are used, the corresponding data will be inserted into the specified fields when Allow writing is enabled (timestamp format will match the datetime format of the target field; time-only fields are not supported). When a value for success is defined, the field with the action tag will be set to this value when Allow writing is enabled, even without other mappings (in this case, the field should likely be set to @READONLY/@READONLY-SURVEY or @HIDDEN-SURVEY). When combining @SURVEY-AUTH with @IF, note that in public surveys, at the time of evaluation, the record does not exist yet and thus any logic should be restricted to record- independent elements, such as, e.g., the [arm-number], [arm-label] or the aggregate smart variables.

### @TOMORROWBUTTON
Module: Time Enhancements (v1.0.2)
Adds a "Tomorrow" button below the date field that populates the feild with the next day.

### @UPPERCASE
Module: Validation Tweaker (v2.2.3)
Force data entry in a text field to be uppercase.

### @VALIDATE-LOGIC
Module: Validation Tweaker (v2.2.3)
Validate a field according to conditional logic. Evaluates logic that is provided inside a @VALIDATE-LOGIC() function and uses the result to determine whether the field is valid.

### @VALIDATE-MESSAGE
Module: Validation Tweaker (v2.2.3)
Provide the message to be displayed if regular expression (@REGEX) or logic (@VALIDATE- LOGIC) validation fails.

