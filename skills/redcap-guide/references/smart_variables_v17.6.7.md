# Smart variables on our REDCap server (v17.6.7)

Source: the server's own page (Design/smart_variable_explain.php), saved 2026-12-11. Internal reference for the lab toolkit; the text is REDCap's. Re-save after every REDCap upgrade. Columns are kept as laid out on the page.

```text
[  ] Smart Variables
  Filter smart variables                                           Also search in descriptions

A review of REDCap Field Variables and Field Notation
In REDCap, all fields on data collection instruments will have a corresponding 'field name' or 'variable name' that is
unique to it. A field's variable name can be defined in the Online Designer or in the Data Dictionary when
adding/modifying a field in the project. The variable name can be utilized in various places and functionality in
REDCap, such as in conditional logic, calculations, and piping. REDCap variable names are referenced by placing
square brackets [ ] around it - e.g., [variable_name]. And if the project is longitudinal, in certain contexts you may
need to additionally provide the unique event name, which must also be in brackets and prepended to the variable
name, in order to target that field on a particular event - e.g., [event_2_arm_1][variable_name]. The usage of
variable names inside brackets is often referred to as REDCap Field Notation.

An introduction to Smart Variables
In REDCap Field Notation, variable names always point to data fields in the project. However, another type of entity
exists called 'Smart Variables' that allow you to reference information other than data fields. Smart Variables are
context-aware and thus adapt to many different situations in which they can know who the current user is, what
event is currently being viewed, whether or not an instrument is being viewed as a survey or data entry form, etc. In
this way, Smart Variables are dynamic (and thus 'smart') because they adapt to the current context in which they are
used. Smart Variables are easily distinguishable from field variable names because Smart Variables will have dashes
and colons whereas field variable names cannot.
Smart Variables can be used...
       On their own - e.g., [record-dag-name]
       In conjunction with field variables - e.g., [previous-event-name][weight_measurement]
       In conjunction with other Smart Variables - e.g., [previous-event-name][survey-url:prescreening_survey]

How and where to use Field Notation & Smart Variables
Field notation (whether referencing variable names or using Smart Variables) can be utilized in many places
throughout REDCap. This makes it very powerful to use for a variety of purposes. Regardless of where it is utilized,
the format of variable names in field notation is always the same. If a variable is used on its own, it will simply be
[variable], and if you wish to specify that field variable for a specific event (for longitudinal projects), you must
prepend the unique event name - e.g., [event][variable]. If you are referencing a specific repeating instance of the
field, you append (not prepend) the repeat instance number in brackets - e.g., [variable][2], in which the format is
the same for both repeating instruments and repeating events. If you are referencing the second instance of a
repeating event, for example, you would use the format [event][variable][2]. If you are wanting to determine if a
certain option for a checkbox field is checked or not, you may include the checkbox option value inside parentheses
which follow the variable name inside the brackets - e.g., [my_checkbox(4)]. All these components can be used
together, if needed, such as if you want to reference checkbox option 3 that exists on the fifth instance of a
repeating instrument on 'Event 1' - e.g., [event_1_arm_1][my_checkbox(3)][5].
Field notation and Smart Variables can be used for...
       Calculated fields - using mathematical operations to calculate a numerical result
       Conditional logic - includes branching logic, advanced filters for reports, and logic for Survey Queue, Data
       Quality rules, Custom Record Status Dashboards, and Automated Survey Invitations
       Piping - using field notation to insert values into labels on a survey/form or inside a survey invitation

NOTE: While Smart Variables can be utilized in Data Quality rule logic, in many cases they will cause Data Quality
rules to take much longer to complete.

Blank values: If a field value or Smart Variable value is blank/null (i.e., does not exist), then by default the blank
value will be piped as six underscore characters (literally ______) as a placeholder to visually indicate that no value
exists. However, if this behavior is not desired, you may append :hideunderscore to the variable name inside the
square brackets, and this will cause value to be piped as-is, that is, as a blank/null/invisible value. Note: The
:hideunderscore notation may be appended to both field variables and Smart Variables.

Smart Variable List
Listed below are all available Smart Variables, in which the description is given for each, along with an example of
how it might be used. Please keep in mind that while Smart Variables can be used in calc fields, conditional logic,
and piping, it does not mean that every Smart Variable should be used all of those places. For instance, you will likely
only use [survey-link] and [form-url] for piping purposes. Also, [is-survey] and [next-event-name] will likely never
make sense to be utilized in piping but instead in conditional logic (branching logic most likely). So remember that
just because you *can* use Smart Variables in certain places does not necessarily mean that you *should*.

  User

                                         The current user's REDCap
  [user-name]                            username.
                                                                         [user-name]         jane_doe

                                         The current user's first and
  [user-fullname]                        last name (as listed on their   [user-fullname]     Jane Doe
                                         Profile page).

                                         The current user's primary
  [user-email]                           email address (as listed on     [user-email]        jane.doe@example.edu
                                         their Profile page).

                                         The Data Access Group (the
                                         unique group name) to
  [user-dag-name]                        which the current user          [user-dag-name]     vanderbilt_group
                                         belongs (blank if not in a
                                         DAG).

                                         The group ID number of
                                         the Data Access Group to
  [user-dag-id]                          which the current user          [user-dag-id]       324
                                         belongs (blank if not in a
                                         DAG).

                                         The name/label of the Data
                                         Access Group to which the
  [user-dag-label]                       current user belongs (blank
                                                                         [user-dag-label]    Vanderbilt Group

                                         if not in a DAG).

  [user-role-id]                         The Role ID of the user role    [user-role-id]      127
                                         to which the current user is
                                         assigned (blank if not
                                         assigned to any user role).
                                         This value is auto-
                                         generated for each user
                                         role. NOTE: This value is
                                         not just unique for all roles

                                         within the project but is
                                         also unique across all
                                         REDCap projects. Thus, if
                                         the project and its user
                                         roles are copied, the Role
                                         IDs of the user roles in the
                                         resulting copy will be
                                         different from the ones in
                                         the original project.

                                         The unique role name of
                                         the user role to which the
                                         current user is assigned
                                         (blank if not assigned to
                                         any user role). This value is
                                         auto-generated for each
                                         user role. NOTE: This value
                                         is only unique for roles
                                         within the project. Thus, if
  [user-role-name]                       the project and its roles are   [user-role-name]    U-699N7ET9KR
                                         copied, the new project will
                                         retain the same unique
                                         role names, which allows
                                         you to utilize the unique
                                         role names in conditional
                                         logic, calculations,
                                         branching logic, etc. that
                                         will not break when the
                                         project is copied.

                                         The name/label of the user
                                         role to which the current
                                         user is assigned (blank if
  [user-role-label]                      not assigned to any user        [user-role-label]   Data Entry Person
                                         role). This value is defined
                                         by the user that creates the
                                         user role.

  Record

                                         The HTML web link that,
                                         when clicked, will navigate
                                         to the calendar feed or
                                         downloadable ICS calendar
                                         file belonging to the
                                         current record. 'Custom
  [calendar-link : Custom                                                                    Download your calendar events
                                         Text' is an optional            [calendar-link]
  Text]                                                                                      (ICS file)
                                         parameter whereby you
                                         can specify the visible link
                                         text, and if it is not
                                         provided, it defaults to
                                         simply displaying the URL
                                         as the link text.

                                         The web address (URL) of                            https://rc-1.nyspi.org/surveys/?
  [calendar-url]                                                         [calendar-url]
                                                                                             __calendar=g2f2UkyPyYwn4sB3rvB
                                         the calendar feed or                                ZL2rhPpDssbWQXd39pz8s9nkIM2z
                                                                                             X4RkgKwNrKMo4qQArvB5ibGDDq
                                         downloadable ICS calendar                           FyZs5ddEF7Efswn6cZ5J3pteRy3

                                         file belonging to the
                                         current record.

                                         The group ID number of
                                         the Data Access Group to
  [record-dag-id]                        which the current record       [record-dag-id]           96
                                         belongs (blank if not in a
                                         DAG).

                                         The name/label of the Data
                                         Access Group to which the
  [record-dag-label]                                                    [record-dag-label]        Harvard Site
                                         current record belongs
                                         (blank if not in a DAG).

                                         The Data Access Group (the
                                         unique group name) to
  [record-dag-name]                      which the current record       [record-dag-name]         harvard_site
                                         belongs (blank if not in a
                                         DAG).

                                         The record name of the
  [record-name]                          current record.
                                                                        [record-name]             108

  Form

                                         Detects if the current
                                         instrument is being viewed
                                         as a data entry form
  [is-form]                                                             [is-form]                 1
                                         (returns 1 for True, 0 for
                                         False), as opposed to a
                                         survey.

                                         The web address (URL) of                                 https://rc-
                                                                                                  1.nyspi.org/redcap_v17.6.7/DataEn
                                         the specified data entry       [form-                    try/index.php?
                                         form for the current           url:visit_data_form]      pid=example&event_id=example&i
                                                                                                  d=example&instance=example&pa
                                         record/event/instance. The                               ge=visit_data_form
  [form-url : instrument]                format must be [form-
                                         url:instrument], in which                                https://rc-
                                                                                                  1.nyspi.org/redcap_v17.6.7/DataEn
                                         'instrument' is the unique     [baseline_arm_1][form-    try/index.php?
                                         form name of the desired       url:visit_data_form]      pid=example&event_id=example&i
                                                                                                  d=example&instance=example&pa
                                         instrument.                                              ge=visit_data_form

  [form-                    The HTML web link that,
  link : instrument : Customwhen clicked, will navigate
                            to the specified data entry
  Text]
                                         form for the current           [form-
                                                                                                  Visit Data Form
                                         record/event/instance. The     link:visit_data_form]

                                         format must be [form-
                                         link:instrument] or [form-
                                         link:instrument:Custom
                                         Text], in which 'instrument'
                                         is the unique form name of
                                         the desired instrument.
                                         'Custom Text' is an optional   [next-event-name][form-
                                                                                                  Visit Data Form
                                         parameter whereby you          link:visit_data_form]
                                         can specify the visible link
                                         text, and if it is not
                                         provided, it defaults to the

                                         form label of the data entry
                                         form. The format [form-
                                         link:Custom Text] can also
                                         be used if the instrument is
                                         assumed, such as when
                                         viewing a form or in a         [form-
                                         survey invitation. Also, it    link:demography:Click   Click here to view
                                         can be used simply as          here to view            Demographics
                                         [form-link] inside the         Demographics]
                                         content of a survey
                                         invitation, in which
                                         'instrument' is assumed to
                                         be the current survey
                                         instrument.

                                         The unique instrument
                                                                        [instrument-name]       demographics
                                         name of the current survey
  [instrument-name]                      or data entry form. It will
                                         return a blank value if not
                                                                        [instrument-name]       prescreening_survey
                                         in an instrument context.

                                         The instrument label of the
                                                                        [instrument-label]      Demographics
                                         current survey or data
  [instrument-label]                     entry form. It will return a
                                         blank value if not in an
                                                                        [instrument-label]      Pre-Screening Survey
                                         instrument context.

  Survey

                                         Detects if the current
                                         instrument is being
                                         administered as a survey
  [is-survey]                                                           [is-survey]             0
                                         (returns 1 for True, 0 for
                                         False), as opposed to a
                                         form.

                                         The web address (URL) of
                                         the specified survey for the
                                         current                        [survey-                https://rc-1.nyspi.org/surveys/?
                                         record/event/instance. The     url:followup_survey]    s=fake
                                         format must be [survey-url]
                                         or [survey-url:instrument],
                                         in which 'instrument' is the
  [survey-                               unique form name of the
  url : instrument]                      desired instrument. This
                                         can be used simply as
                                         [survey-url] inside the        [previous-event-name]
                                         content of a survey                                    https://rc-1.nyspi.org/surveys/?
                                                                        [survey-                s=fake
                                         invitation, in which           url:followup_survey]
                                         'instrument' is assumed to
                                         be the current survey
                                         instrument.

  [survey-                  The HTML web link that,                     [survey-                Follow-up Survey
  link : instrument : Customwhen clicked, will navigate                 link:followup_survey]

  Text]                     to the specified survey for
                                         the current
                                         record/event/instance. The

                                         format must be [survey-
                                         link], [survey-
                                         link:instrument], or
                                         [survey-
                                         link:instrument:Custom
                                         Text], in which 'instrument'
                                         is the unique form name of
                                         the desired instrument.
                                         'Custom Text' is an optional   [next-event-name][survey-
                                                                                                    Follow-up Survey
                                                                        link:followup_survey]
                                         parameter whereby you
                                         can specify the visible link
                                         text, and if it is not
                                         provided, it defaults to the
                                         survey title of the survey.
                                         The format [survey-
                                         link:Custom Text] can also
                                         be used if the instrument is
                                         assumed, such as when
                                         viewing a form or in a
                                         survey invitation. Also, it    [survey-

                                         can be used simply as          link:prescreening:Take      Take the pre-screening survey
                                                                        the pre-screening survey]
                                         [survey-link] inside the
                                         content of a survey
                                         invitation, in which
                                         'instrument' is assumed to
                                         be the current survey
                                         instrument.
                                         The Survey Access Code of
                                         the specified survey for a
                                         given
                                                                        [survey-access-
                                         record/event/instance. The                                 LDNP3EW7W
                                                                        code:followup_survey]
                                         format must be [survey-
                                         access-code] or [survey-
                                         access-code:instrument], in
                                         which 'instrument' is the
  [survey-access-
                                         unique form name of the
  code : instrument]                     desired instrument. This
                                         can be used simply as
                                         [survey-access-code] inside    [previous-event-name]
                                         the content of a survey        [survey-access-             DDFRLCTCR

                                         invitation, in which           code:followup_survey]

                                         'instrument' is assumed to
                                         be the current survey
                                         instrument.

  [survey-return-                        The Survey Return Code of
  code : instrument]                     the specified survey for a
                                         given
                                         record/event/instance in
                                         order to allow a participant   [survey-return-
                                                                                                    TFX4E4YN
                                                                        code:followup_survey]
                                         to return to a completed or
                                         partially completed survey
                                         response when using the
                                         'Save & Return Later'
                                         survey feature. The format
                                         must be [survey-return-        [previous-event-name]       HEJNFHD4
                                         code] or [survey-return-       [survey-return-

                                         code:instrument], in which     code:followup_survey]
                                         'instrument' is the unique
                                         form name of the desired
                                         instrument. This can be
                                         used simply as [survey-
                                         return-code] inside the
                                         content of a survey
                                         invitation, in which
                                         'instrument' is assumed to
                                         be the current survey
                                         instrument.
                                         The web address (URL) of
                                                                                                    https://rc-1.nyspi.org/surveys/?
  [survey-queue-url]                     the survey queue for the       [survey-queue-url]          sq=fake
                                         current record.

                                         The HTML web link that,
                                         when clicked, will navigate
                                         to the survey queue for the    [survey-queue-link]         Survey Queue Link
                                         current record. The format
                                         must be [survey-queue-
                                         link] or [survey-queue-
  [survey-queue-
                                         link:Custom Text], in which
  link : Custom Text]                    'Custom Text' is an optional
                                         parameter whereby you          [survey-queue-link:View
                                         can specify the visible link                               View your survey progress
                                                                        your survey progress]
                                         text. And if it is not
                                         provided, it defaults to
                                         'Survey Queue Link'.

                                         The survey title of the
                                         instrument specified by the    [survey-title]              Enter to Win a New Car
                                         'instrument' parameter (if
                                         provided). If the
  [survey-                               'instrument' parameter is
  title : instrument]                    not provided, the current      [survey-
                                         survey instrument will be                                  Cardiology Study: Pre-
                                                                        title:prescreening_survey
                                         used, else it will return a                                Screening Survey
                                                                        ]
                                         blank value if not in an
                                         instrument/survey context.

  [survey-time-                          The date and time on
  started : instrument]                  which the specified survey
                                         instrument was started for
                                                                        [survey-time-
                                         the current record/event                                   12/25/2018 09:00am
                                                                        started:followup]
                                         (i.e., the initial time the
                                         survey page is opened).
                                         The format must be
                                         [survey-time-
                                         started:instrument], in
                                         which 'instrument' is the
                                         unique form name of the        [survey-time-
                                                                                                    2018-12-25 09:00:00
                                         desired instrument. In a       started:followup:value]
                                         piping context, such as in a
                                         field label, survey
                                         invitation, or inside the
                                         @DEFAULT action tag, the
                                         format of the date and
                                         time will be displayed

                                         based on the current user's
                                         date/time display
                                         preferences. If you wish to
                                         have it return the raw
                                         value, which will instead be   [survey-time-

                                         in 'YYYY-MM-DD                 started:followup][last-     12/25/2018 09:00am
                                                                        instance]
                                         HH:MM:SS' format and
                                         would be more appropriate
                                         for conditional logic or
                                         calculated fields, simply
                                         append ':value'. NOTE: If
                                         the start time is a blank
                                         value, it implies that the
                                         response began while on
                                         an earlier version of          [survey-time-
                                         REDCap when start times        started:followup:value]     2018-12-25 09:00:00
                                         were not yet collected.        [current-instance]

                                         The date on which the
                                         specified survey
                                         instrument was started for     [survey-date-
                                                                                                    12/25/2018
                                         the current record/event       started:prescreener]
                                         (includes date component
                                         only, unlike [survey-time-
                                         completed]). The format
                                         must be [survey-date-
                                         started:instrument], in
                                         which 'instrument' is the
                                                                        [survey-date-
                                         unique form name of the        started:prescreener:value   2018-12-25
                                         desired instrument. In a       ]
                                         piping context, such as in a
                                         field label, survey
                                         invitation, or inside the
                                         @DEFAULT action tag, the
  [survey-date-
                                         format of the date will be
  started : instrument]                  displayed based on the
                                         current user's date display
                                                                        [survey-date-
                                         preferences. If you wish to    started:prescreener]        12/25/2018
                                         have it return the raw         [last-instance]
                                         value, which will instead be
                                         in 'YYYY-MM-DD' format
                                         and would be more
                                         appropriate for conditional
                                         logic or calculated fields,
                                         simply append ':value'.
                                         NOTE: If the start time is a
                                                                        [survey-date-
                                         blank value, it implies that
                                                                        started:prescreener:value   2018-12-25
                                         the response began while       ][current-instance]
                                         on an earlier version of
                                         REDCap when start times
                                         were not yet collected.

  [survey-time-           The date and time on                          [survey-time-               12/25/2018 09:00am
  completed : instrument] which the specified survey                    completed:followup]

                          instrument was completed
                          for the current
                          record/event. The format
                          must be [survey-time-
                          completed:instrument], in
                          which 'instrument' is the
                                                                    [survey-time-
                          unique form name of the                                               2018-12-25 09:00:00
                                                                    completed:followup:value]
                          desired instrument. In a
                          piping context, such as in a
                          field label, survey
                          invitation, or inside the
                          @DEFAULT action tag, the
                          format of the date and
                          time will be displayed                    [survey-time-
                                                                    completed:followup][last-   12/25/2018 09:00am
                          based on the current user's
                                                                    instance]
                          date/time display
                          preferences. If you wish to
                          have it return the raw
                          value, which will instead be
                          in 'YYYY-MM-DD
                          HH:MM:SS' format and
                          would be more appropriate
                                                                    [survey-time-
                          for conditional logic or
                                                                    completed:followup:value]   2018-12-25 09:00:00
                          calculated fields, simply
                                                                    [current-instance]
                          append ':value'. If the
                          survey has not been
                          completed, it returns a
                          blank value.
  [survey-date-           The date on which the
  completed : instrument] specified survey
                          instrument was completed                  [survey-date-
                                                                                                12/25/2018
                          for the current                           completed:prescreener]

                          record/event (includes date
                          component only, unlike
                          [survey-time-completed]).
                          The format must be
                          [survey-date-
                          completed:instrument], in                 [survey-date-
                                                                    completed:prescreener:val   2018-12-25
                          which 'instrument' is the
                                                                    ue]
                          unique form name of the
                          desired instrument. In a
                          piping context, such as in a
                          field label, survey
                          invitation, or inside the
                          @DEFAULT action tag, the
                          format of the date will be                [survey-date-
                          displayed based on the                    completed:prescreener]      12/25/2018
                          current user's date display               [last-instance]
                          preferences. If you wish to
                          have it return the raw
                          value, which will instead be
                          in 'YYYY-MM-DD' format                    [survey-date-               2018-12-25
                          and would be more                         completed:prescreener:val
                          appropriate for conditional               ue][current-instance]
                          logic or calculated fields,
                          simply append ':value'. If
                          the survey has not been

                            completed, it returns a
                            blank value.
                            The amount of time that
                            has elapsed since the
                            survey was started
                            (returned in the time units
                            specified, defaults to 's'),            [survey-
                                                                                                845
                                                                    duration:prescreener]
                            and represents the
                            difference between the
                            survey's start time and
                            either its 1) completion
                            time (if completed) or 2)
                            the current time (if not
                            completed). Options for
                            'units': 'y' (years, 1 year =
                            365.2425 days), 'M'
                            (months, 1 month = 30.44                [survey-
                                                                                                2.34
                            days), 'd' (days), 'h' (hours),         duration:prescreener:h]
  [survey-
                            'm' (minutes), 's' (seconds).
  duration : instrument : units]
                            Tip: The units value should
                            not be wrapped in
                            apostrophes or quotes.
                            NOTE: If using [survey-
                            duration] inside a
                            calculated field or
                            @CALCTEXT field, the value
                            for partially completed
                            surveys will always be                  [visit_1_arm_1][survey-
                            changing until the survey is            duration:prescreener]       3829
                            completed, and thus the                 [last-instance]
                            value might not be
                            accurate on reports or data
                            exports unless you run
                                                                                        Example of Usage
  Name of Smart             Data Quality rule H
                            Description
  Variable                  immediately beforehand.
                                                                         Example input                 Example output
                            The total time it took to
                            complete the survey
                                                                    [survey-duration-
                            (returned in the time units                                         93
                                                                    completed:prescreener]
                            specified, defaults to 's'),
                            and represents the
                            difference between the
                            survey's start time and
                            completion time. NOTE: A                [survey-duration-
                                                                                                12.7
                            blank value will be                     completed:prescreener:m]
  [survey-duration-         returned if the survey has
                            not been completed.
  completed : instrument : units]
                            Options for 'units': 'y'
                            (years, 1 year = 365.2425
                            days), 'M' (months, 1
                            month = 30.44 days), 'd'                [visit_1_arm_1][survey-
                                                                    duration-
                            (days), 'h' (hours), 'm'                                            3.89
                                                                    completed:prescreener:d]
                            (minutes), 's' (seconds). Tip:
                                                                    [last-instance]
                            The units value should not
                            be wrapped in apostrophes
                            or quotes.

  Event & Arm

                                         (longitudinal only) The
  [event-id]                             event id number of the          [event-id]               112
                                         current event.

                                         (longitudinal only) The
                                         current event's ordinal
                                         number as listed on the
  [event-number]                                                         [event-number]           4
                                         Define My Events page that
                                         denotes the order of the
                                         event within a given arm.

                                         In longitudinal projects,
                                                                         [event-name]             event_2_arm_1
                                         returns the unique name of
  [event-name]                           the current event. Use it on
                                         its own or before a field
                                                                         [event-name][weight]     125
                                         variable.

                                         (longitudinal only) The
                                         current event (the event
  [event-label]                                                          [event-label]            Event 2
                                         label, not the unique event
                                         name).

                                         In longitudinal projects,
                                         returns the unique name of      [previous-event-name]    visit_4_arm_2
                                         the event immediately
                                         before the current one, or
                                         an empty value if this is the
  [previous-event-name]
                                         first event. When placed
                                         before a field variable, it     [previous-event-name]
                                                                                                  62
                                         uses the nearest earlier        [heart_rate]
                                         event to which the field’s
                                         instrument is assigned.

                                         (longitudinal only) The
                                         event (the event label, not
                                         the unique event name)
  [previous-event-label]                 that occurs immediately         [previous-event-label]   Visit 4
                                         before the current event
                                         (blank if current event is
                                         the first event).

                                         In longitudinal projects,
                                         returns the unique name of      [next-event-name]        event_3_arm_5
                                         the event immediately after
                                         the current one, or an
                                         empty value if this is the
  [next-event-name]
                                         last event. When placed
                                         before a field variable, it     [next-event-name]
                                                                                                  Taylor
                                         uses the nearest later          [provider]
                                         event to which the field’s
                                         instrument is assigned.

  [next-event-label]                     (longitudinal only) The         [next-event-label]       Third Timepoint
                                         event (the event label, not
                                         the unique event name)
                                         that occurs immediately

                                         after the current event
                                         (blank if current event is
                                         the last event).

                                         In longitudinal projects,
                                         returns the unique name of      [first-event-name]           visit_1_arm_2
                                         the first event in the
                                         current arm. When placed
  [first-event-name]
                                         before a field variable, it
                                         uses the first event in the     [first-event-name]
                                                                                                      74
                                         arm to which the field’s        [heart_rate]

                                         instrument is assigned.

                                         (longitudinal only) The first
                                         event (the event label, not
  [first-event-label]                                                    [first-event-label]          Visit 1
                                         the unique event name) for
                                         the current arm.

                                         In longitudinal projects,
                                         returns the unique name of      [last-event-name]            week_22_arm_1
                                         the last event in the current
                                         arm. When placed before a
  [last-event-name]
                                         field variable, it uses the
                                         last event in the arm to        [last-event-name]
                                                                                                      Minor
                                         which the field’s               [provider]

                                         instrument is assigned.

                                         (longitudinal only) The last
                                         event (the event label, not
  [last-event-label]                                                     [last-event-label]           Week 22
                                         the unique event name) for
                                         the current arm.

                                         (longitudinal only) The
  [arm-number]                                                           [arm-number]                 2
                                         current arm number.

                                         (longitudinal only) The arm
  [arm-label]                            label text of the current       [arm-label]                  Drug B
                                         arm.

  Repeating Instruments and Events

                                         For repeating instruments       [previous-instance]          3
                                         and events, returns the
  [previous-instance]                    current instance number
                                         minus one. Use it by itself     [weight][previous-
                                                                                                      145
                                                                         instance]
                                         or after a field variable.

                                         For repeating instruments       [current-instance]           2
                                         and events, returns the
                                         instance number in the
  [current-instance]                                                     [heart_rate][current-
                                         current context. Use it by
                                                                         instance] is equivalent to   84
                                         itself or after a field
                                                                         [heart_rate].
                                         variable.

                                         For repeating instruments
                                                                          [next-instance]               7
                                         and events, returns the
  [next-instance]                        current instance number
                                         plus one. Use it by itself or
                                                                          [provider][next-instance]     Harris
                                         after a field variable.

                                         For repeating instruments
                                         and events, returns the          [first-instance]              1
                                         lowest instance number for
  [first-instance]
                                         the current record and
                                         event. Use it by itself or       [age][first-instance]         24
                                         after a field variable.

                                         For repeating instruments
                                         and events, returns the          [last-instance]               6
                                         highest instance number
  [last-instance]
                                         for the current record and
                                         event. Use it by itself or       [glucose][last-instance]      119
                                         after a field variable.

                                         For repeating instruments        [new-instance]                14
                                         and events, returns the
                                         number of a new instance
                                         for the current record and       [survey-
                                         event, calculated by adding      link:repeating_survey:Rep
                                                                                                        Repeating Survey
                                         one to [last-instance]. Use      eating Survey][new-
  [new-instance]                                                          instance]
                                         [new-instance] on its own
                                         or after one of these Smart
                                         Variables: [survey-link],
                                                                          [survey-
                                         [survey-url], [survey-access-                                  https://rc-1.nyspi.org/surveys/?
                                                                          url:repeating_survey]         s=fake&new
                                         code], [form-link], or [form-
                                                                          [new-instance]
                                         url].

                                                                     VIDEO: How to use Smart Charts, Functions, and Tables (14 min)
  Aggregate Functions, Charts, and Tables
  (also known as Smart Functions, Smart Charts, and Smart Tables)

                             The minimum value of a
                                                                          [aggregate-min:age]           13
                             field across all records in
                             the project (including all
  [aggregate-                events and/or repeating
  min : fields : parameters] instances in all records).                   [aggregate-
                             Multiple fields may be used                  min:age,participant_age,o     7
                             and must be comma-                           ther_age]
                             separated.

                             The maximum value of a
                             field across all records in
                             the project (including all
  [aggregate-                events and/or repeating
                                                                          [aggregate-max:age]           95
  max : fields : parameters] instances in all records).
                             Multiple fields may be used
                             and must be comma-
                             separated.

  [aggregate-               The mean/average value of                     [aggregate-mean:age]          100.1
  mean : fields : parameters]a field across all records in

                                         the project (including all
                                         events and/or repeating
                                         instances in all records).
                                         Multiple fields may be used
                                         and must be comma-
                                         separated.

                            The median value of a field
                            across all records in the
                            project (including all events
  [aggregate-
                            and/or repeating instances                 [aggregate-median:age]   57
  median : fields : parameters]
                            in all records). Multiple
                            fields may be used and
                            must be comma-separated.

                             The sum of all values for a
                             field across all records in
                             the project (including all
  [aggregate-                events and/or repeating
                                                                       [aggregate-sum:age]      9451
  sum : fields : parameters] instances in all records).
                             Multiple fields may be used
                             and must be comma-
                             separated.

                             The count of all values for a
                             field across all records in
                             the project (including all
  [aggregate-                events and/or repeating
                                                                       [aggregate-count:age]    68
  count : fields : parameters]instances in all records).
                             Multiple fields may be used
                             and must be comma-
                             separated.

                              The standard deviation of a
                              field across all records in
                              the project (including all
  [aggregate-                 events and/or repeating
                                                                       [aggregate-stdev:age]    5.4
  stdev : fields : parameters]instances in all records)
                              Multiple fields may be used
                              and must be comma-
                              separated..

                             The count of unique values
                             (i.e., a count that does not
                             consider duplicate values)
                             of a field across all records
  [aggregate-                in the project (including all
                                                                       [aggregate-unique:age]   22
                             events and/or repeating
  unique : fields : parameters]
                             instances in all records).
                             Multiple fields may be used
                             and must be comma-
                             separated.

  [scatter-plot : x-axis-                Displays a scatter plot of
  field, y-axis-field,                   one number/date/datetime
                                         field for the x-axis and a                             [A chart displayed on the
  grouping-                                                            [scatter-plot:height]
                                                                                                page]
                                         second field (number field
  field : parameters]
                                         only) for the y-axis. (If a

                                         second field is not
                                         provided, a random value
                                         will be assigned for the y-      [scatter-                   [A chart displayed on the
                                         axis.) It can optionally         plot:height,weight]         page]
                                         perform color grouping if a
                                         third field (multiple choice
                                         only) is provided. All fields
                                         must be comma-separated.
                                         Note: When using multiple
                                                                          [scatter-                   [A chart displayed on the
                                         fields, data will be naturally
                                                                          plot:height,weight,sex]     page]
                                         grouped from the same
                                         event and/or repeating
                                         instance.
                                         Displays a line chart of one
                                         number/date/datetime
                                         field for the x-axis and a
                                                                          [line-                      [A chart displayed on the
                                         second field (number field
                                                                          chart:visit_date,weight]    page]
                                         only) for the y-axis. It can
                                         optionally perform color
                                         grouping if a third field
  [line-chart : x-axis-                  (multiple choice only) is
  field, y-axis-field,                   provided. All fields must be
  grouping-                              comma-separated. Note: A
  field : parameters]                    line chart is essentially the
                                         same as a scatter plot
                                                                          [line-
                                         except with dots connected                                   [A chart displayed on the
                                                                          chart:visit_date,weight,s
                                         with a line. Note: When                                      page]
                                                                          ex]
                                         using multiple fields, data
                                         will be naturally grouped
                                         from the same event
                                         and/or repeating instance.

                                         Displays a bar chart for a
                                         single multiple choice field.
                                         It can optionally perform                                    [A chart displayed on the
                                                                          [bar-chart:race]
                                         color grouping if a second                                   page]
                                         field (multiple choice only)
  [bar-chart : field,
                                         is provided. The fields must
  grouping-
                                         be comma-separated.
  field : parameters]                    Note: When using multiple
                                         fields, data will be naturally                               [A chart displayed on the
                                         grouped from the same            [bar-chart:race,sex]
                                                                                                      page]
                                         event and/or repeating
                                         instance.

  [pie-                       Displays a pie chart for a                                              [A chart displayed on the
                                                                          [pie-chart:race]
  chart : field : parameters] single multiple choice field.                                           page]

                              Displays a donut chart for a
                              single multiple choice
  [donut-                     field.Note: A donut chart is                                            [A chart displayed on the
                                                                          [donut-chart:race]
  chart : field : parameters] essentially the same as a                                               page]
                              pie chart but with the
                              center removed.

  [stats-                      Displays a table of                        [stats-table:age]           [A table displayed on the
                               descriptive statistics for                                             page]
  table : fields : columns : parameters]
                                         one or more fields

                                         (comma-separated) in
                                         which each field is
                                         represented as a row in the
                                         table. There is no limit to
                                         the number of fields that
                                         can be used. By default, all
                                                                          [stats-                     [A table displayed on the
                                         columns will be displayed
                                                                          table:age,weight,height]    page]
                                         and are as follows: Count,
                                         Missing, Unique, Min, Max,
                                         Mean, Median, StDev, Sum.
                                         To display only a subset of
                                         the columns, you may
                                         provide any of the
                                         following designations           [stats-
                                                                                                      [A table displayed on the
                                         (comma-separated) that           table:age,weight,height:m
                                                                                                      page]
                                         represent a specific column      in,max,median]
                                         in the table: count, missing,
                                         unique, min, max, mean,
                                         median, stdev, sum.

  Optional Parameters for Aggregate Functions, Charts, and Tables

  [_____ : _____ : R-                    Unique Report Name - For
  XXXXXXXXXX]                            Aggregate Functions,
                                         Charts, and Tables, filter
                                         the data being used by
                                         appending a Unique Report
                                                                          [aggregate-min:age:R-
                                         Name. Next to each report                                    13
                                                                          5898NNMYL4]
                                         on the 'My Reports &
                                         Exports' page is its unique
                                         report name, which has 'R-'
                                         following by alphanumeric
                                         characters. By default, all
                                         Aggregate Functions,
                                         Charts, and Tables will use
                                         the values of all records in
                                         the project, but if a unique
                                         report name is appended
                                         to any of them, only data        [pie-chart:race:R-
                                                                                                      22
                                         from that specific report        2554F4TCNT]
                                         will be used. Using a report
                                         as a surrogate to filter data
                                         is a very useful technique
                                         of performing complex
                                         filtering logic for Aggregate
                                         Functions, Charts, and           [stats-                     [A table displayed on the
                                         Tables. IMPORTANT: When          table:height,weight,age:R   page]
                                         referencing a unique report      -319PCCFN87]
                                         name in Smart Charts,
                                         Smart Tables, or Smart
                                         Functions, no other
                                         filtering parameters can be
                                         used (e.g., DAGs, events)
                                         with the report filter. If you
                                         wish to additionally filter by
                                         DAGs and/or events, it is
                                         recommended that you

                                         added such filtering to the
                                         report itself by editing the
                                         report.
                                         "record-name" - For
                                         Aggregate Functions,
                                         Charts, and Tables, filter
                                                                         [aggregate-
                                         the data being used to the                                  95
                                                                         max:weight:record-name]
                                         *current record* by using
                                         the literal value 'record-
                                         name'. Note: This
                                         parameter will only work in
  [_____ : _____ : record-
                                         a context where a single
  name]
                                         record is being
                                         viewed/accessed, such as
                                         on a survey page, data          [line-
                                                                                                     [A chart displayed on the
                                         entry form, etc. This           chart:height,weight:recor
                                                                                                     page]
                                         parameter can be used           d-name]

                                         with any of the other
                                         parameters except unique
                                         report names.

                                         "event-name" - For
                                         Aggregate Functions,
                                         Charts, and Tables, filter
                                                                         [aggregate-
                                         the data being used to the                                  72
                                                                         max:weight:event-name]
                                         *current event*
                                         (longitudinal projects only)
                                         by using the literal value
                                         'event-name'. Note: This
  [_____ : _____ : event-                parameter will only work in
  name]                                  a context where a single
                                         record/event is being
                                         viewed/accessed, such as
                                                                         [line-
                                         on a survey page, data                                      [A chart displayed on the
                                                                         chart:height,weight:event
                                         entry form, etc. This                                       page]
                                                                         -name]
                                         parameter can be used
                                         with any of the other
                                         parameters except unique
                                         report names.

                                         Unique Event Names - For
                                         Aggregate Functions,
                                         Charts, and Tables, filter      [aggregate-
                                         the data being used to                                      19
                                                                         min:weight:visit_1_arm_1]
                                         specific events (longitudinal
                                         projects only) by providing
                                         an event's unique event
  [_____ : _____ : unique-               name (found on the Define
  event-names]                           My Events page). You may
                                         use one or more unique
                                         event names (comma-             [line-
                                                                                                     [A chart displayed on the
                                         separated). Note: This          chart:height,weight:visit
                                                                                                     page]
                                         parameter can be used           _1_arm_1,visit_1_arm_2]
                                         with any of the other
                                         parameters except unique
                                         report names.

                                         "user-dag-name" - For
                                         Aggregate Functions,
                                         Charts, and Tables, filter
                                         the data being used to the      [aggregate-
                                         records assigned to the         mean:weight:user-dag-       45.2
                                         *current user's Data Access     name]
                                         Group* by using the literal
                                         value 'user-dag-name'.
                                         Note: This parameter will
  [_____ : _____ : user-dag-             only work in a context
  name]                                  where an authenticated
                                         user belongs to a project
                                         and has been assigned to a
                                         DAG in the project (this
                                         excludes survey pages and       [line-
                                                                                                     [A chart displayed on the
                                         public project dashboards).     chart:height,weight:user-
                                                                                                     page]
                                                                         dag-name]
                                         This parameter can be
                                         used with any of the other
                                         parameters except unique
                                         report names.

                                         Unique DAG Names - For
                                         Aggregate Functions,
                                         Charts, and Tables, filter      [aggregate-
                                         the data being used to the      median:weight:vanderbilt_   36
                                         records assigned to specific    group]
                                         Data Access Groups by
                                         providing a DAG's unique
  [_____ : _____ : unique-               group name (found on the
  dag-names]                             Data Access Groups page).
                                         You may use one or more
                                         unique DAG names                [line-
                                         (comma-separated). Note:        chart:height,weight:vande   [A chart displayed on the
                                         This parameter can be           rbilt_group,duke_group,ha   page]
                                                                         rvard_group]
                                         used with any of the other
                                         parameters except unique
                                         report names.

                                         "bar-vertical" - Display a
                                         bar chart with the bars         [bar-chart:race:bar-        [A chart displayed on the
                                         going vertically instead of     vertical]                   page]
                                         horizontally (the default) by
  [_____ : _____ : bar-
                                         using the literal value 'bar-
  vertical]
                                         vertical'. Note: This
                                         parameter can be used           [bar-chart:race,sex:bar-    [A chart displayed on the
                                         with any of the other           vertical]                   page]
                                         parameters.

  [_____ : _____ : bar-                  "bar-stacked" - Only for bar
  stacked]                               charts using two fields,
                                         display the bar chart with
                                                                         [bar-chart:race,sex:bar-    [A chart displayed on the
                                         the bars stacked on top of
                                                                         stacked]                    page]
                                         one another for each
                                         choice. Whereas the
                                         default view is that the bars
                                         of each field are displayed
                                         side by side to show the

                                         color grouping. To enable
                                         this, use the literal value
                                         'bar-stacked'. Note: This
                                         parameter can be used           [bar-chart:race,sex:bar-   [A chart displayed on the
                                         with any of the other           vertical,bar-stacked]      page]
                                         parameters.

                                         "no-export-link" - Only used
                                         for [stats-table], hides the
                                                                         [stats-
  [_____ : _____ : no-export-            "Export table (CSV)" link                                  [A chart displayed on the
                                                                         table:age,race,sex:no-
  link]                                  that by default is displayed                               page]
                                                                         export-link]
                                         immediately below the
                                         Smart Table.

  Randomization

                                         The randomization number
                                         assigned to the record. For
                                         randomization in a text
                                         field (blinded allocation),
                                         this is equivalent to piping    [rand-number]              R1-5638
                                         the randomization field.
                                         For randomization in a
                                         categorical field (open
                                         allocation), this will be the
  [rand-number : n]
                                         randomization number
                                         associated with the
                                         randomization group
                                         allocation, if one has been
                                         uploaded (this is optional).    [rand-number:2]            R2-4231
                                         Use :n to refer to a specific
                                         randomization where a
                                         project has more than one
                                         (default=1).

  [rand-time : n]                        The server date and time
                                         at which a record was
                                         randomized. In a piping
                                         context, such as in a field
                                         label, survey invitation, or
                                         inside the @DEFAULT             [rand-time]                31/05/2024 4:02pm
                                         action tag, the format of
                                         the date and time will be
                                         displayed based on the
                                         current user's date/time
                                         display preferences. If you
                                         wish to have it return the
                                         raw value, which will           [rand-time:2:value]        2024-05-31 16:02:15
                                         instead be in 'YYYY-MM-DD
                                         HH:MM:SS' format and
                                         would be more appropriate
                                         for conditional logic or
                                         calculated fields, simply
                                         append :value.
                                         Use :n to refer to a specific
                                         randomization where a

                                         project has more than one
                                         (default=1).
                                         The UTC date and time at
                                         which a record was
                                         randomized. In a piping
                                         context, such as in a field
                                         label, survey invitation, or
                                         inside the @DEFAULT             [rand-utc-time]             31/05/2024 5:02am
                                         action tag, the format of
                                         the date and time will be
                                         displayed based on the
                                         current user's date/time
                                         display preferences. If you
  [rand-utc-time : n]                    wish to have it return the
                                         raw value, which will
                                         instead be in 'YYYY-MM-DD
                                         HH:MM:SS' format and
                                         would be more appropriate
                                         for conditional logic or
                                         calculated fields, simply       [rand-utc-time:2:value]     2024-05-31 05:02:15
                                         append :value.
                                         Use :n to refer to a specific
                                         randomization where a
                                         project has more than one
                                         (default=1).

  Project Dashboards

                         The access code for the
                         specified public project
  [dashboard-access-                                                     [dashboard-access-code:D-
                         dashboard, assuming an                                                      aHmjK5@ctTqT4
  code : unique_dash_name]access code has been                           557DRCW87L]

                         defined for the dashboard.

                                         The web address (URL) of
  [dashboard-                                                            [dashboard-url:D-           https://rc-1.nyspi.org/surveys/?
                          the specified public project                                               __dashboard=fake
  url : unique_dash_name] dashboard.                                     9264XJ8HE7]

                            The HTML web link that,
                            when clicked, will navigate
                            to the specified public          [dashboard-link:D-
                                                                                                     My Project Dashboard
                            project dashboard. The           9264XJ8HE7]
                            format must be
                            [dashboard-
  [dashboard-               link:unique_dash_name] or
  link : unique_dash_name : [dashboard-
                            Custom
  Text]                     link:unique_dash_name:Custom
                            Text]. 'Custom Text' is an
                                                             [dashboard-link:D-
                            optional parameter               43147XP3DR:Click to view                Click to view our dashboard
                            whereby you can specify          our dashboard]
                            the visible link text, and if it
                            is not provided, it defaults
                            to the dashboard title.

  Public Reports

                          The access code for the
                          specified public report,
                          assuming the report has
  [report-access-                                                        [report-access-code:R-
                          been made public and also                                                 FjB9V5.YQ6A
  code : unique_report_name]                                             2554F4TCNT]
                          that an access code has
                          been defined for the
                          report.

  MyCap

                                         The MyCap project code of
  [mycap-project-code]                   the current REDCap              [mycap-project-code]       P-5CLDRMQ28TSJJXD7KA1K
                                         project.

  [mycap-participant-                    The participant code of the                                U-
                                                                         [mycap-participant-code]
  code]                                  current record.                                            NEXAXSMQZ3YFTZDMMSEX

                                                                                                    https://mycap.link/join/?
                                                                                                    apn=org.vumc.victr.mycap&i
                                                                                                    si=1209842552&ibi=org.vum
                                                                                                    c.mycap&link=https%3A%2F
                                                                                                    %2Fmycap.link%2Fjoin.html
                                                                                                    %3Fpayload%3DeyJlbmRwb2l
                                         The web address (URL) for                                  udCI6Imh0dHA6XC9cL2xvY2F
                                         the current record that can                                scmVkY2FwOjgwODBcL1JlZG
  [mycap-participant-
                                         be used by the participant      [mycap-participant-url]    NhcFwvcmVkY2FwX3YxMS4x
  url]                                   to join the project on the                                 LjBcL0V4dGVybmFsTW9kdW
                                         MyCap mobile app.                                          xlc1wvP3ByZWZpeD1teWNhc
                                                                                                    CZwYWdlPXdlYiUyRmFwaSUy
                                                                                                    RmluZGV4IiwicHJvamVjdCI6Il
                                                                                                    AtNUNMRFJNUTI4VFNKSlhEN
                                                                                                    0tBMUsifQ%253D%253D%26
                                                                                                    participant%3DU-
                                                                                                    NEXAXSMQZ3YFTZDMMSEX

                                         The HTML web link
                                         belonging to the current
                                         record that, when clicked,
                                         will allow the participant to
                                         join the project on the
                                         MyCap mobile app.               [mycap-participant-
  [mycap-participant-
                                         'Custom Text' is an optional    link:Click this MyCap      Click this MyCap link
  link : Custom Text]
                                         parameter whereby you           link]
                                         can specify the visible link
                                         text, and if it is not
                                         provided, it defaults to
                                         simply displaying the URL
                                         as the link text.

  Miscellaneous

                                         The Project ID (i.e., PID) of
  [project-id]                           the current REDCap              [project-id]               39856
                                         project.

                                         Display the title of the
  [project-title]                                                        [project-title]            Health Progression Study
                                         current project.

                                         Status of the current
                                         project (0=Development,
  [project-status]                                                            [project-status]                  0
                                         1=Production,
                                         2=Analysis/Cleanup).

                                         Purpose of the current
                                         project (0=Practice/Just for
  [project-purpose]                      fun, 1=Other, 2=Research,            [project-purpose]                 2
                                         3=Quality Improvement,
                                         4=Operational Support).

                                         IRB number of the current
  [project-irb-number]                                                        [project-irb-number]              2025-1234
                                         project.

                                         The name of the specific
                                         redcap_data* database
                                         table (located on the back-          [data-table]                      redcap_data3
                                         end REDCap database
                                         server) used by the current
                                         REDCap project. If a PID
  [data-table]
                                         (project ID) is provided as a
                                         parameter (e.g., [data-
                                         table:435]), then the name
                                         of the redcap_data* table            [data-table:731]                  redcap_data2
                                         will be returned for that
                                         specific project/PID.

                                         The base web address for
  [redcap-base-url]                                                           [redcap-base-url]                 https://rc-1.nyspi.org/
                                         this REDCap installation.

                                         The current REDCap
  [redcap-version]                       version number of this               [redcap-version]                  17.6.7
                                         REDCap installation.

                                         The base web address of
                                         the current REDCap version                                             https://rc-
  [redcap-version-url]                                                        [redcap-version-url]
                                         directory for this REDCap                                              1.nyspi.org/redcap_v17.6.7/
                                         installation.

                                         The base web address for
                                                                                                                https://rc-
  [survey-base-url]                      surveys for this REDCap              [survey-base-url]
                                                                                                                1.nyspi.org/surveys/
                                         installation.

  Email Verification and Email Unsubscribe Features                               REDCap+
                                                             Admin note: The Smart Variables in this section require a REDCap+ subscription.

                                         The web address (URL)
                                         that, when navigated to,
                                         will verify a participant's
                                                                                                                https://rc-
                                         email address for a given
                                                                                                                1.nyspi.org/surveys/?
  [email-verify-url]                     project. If the current              [email-verify-url]
                                                                                                                __emailverify=xxxxxxyyyyyyz
                                         participant does not have
                                                                                                                zzzzz
                                         an associated email
                                         address in the project, no
                                         URL will be returned.

                                         The HTML web link that,
                                         when clicked, will navigate
                                         to a page to verify a
                                         participant's email address
                                         for a given project. 'Custom
                                         Text' is an optional
                                         parameter whereby you
                                                                        [email-verify-link:Click
  [email-verify-                         can specify the visible link
                                                                        here to verify your        Click here to verify your email
  link : Custom Text]                    text, and if it is not
                                                                        email]
                                         provided, it defaults to
                                         "Verify Email Address". If
                                         the current participant
                                         does not have an
                                         associated email address in
                                         the project, a link will not
                                         be returned.

                                         The web address (URL)
                                         that, when navigated to,
                                         will unsubscribe a
                                         participant's email address
                                         for a given project,
                                         meaning that the                                          https://rc-
  [email-unsubscribe-                    participant will no longer                                1.nyspi.org/surveys/?
                                                                        [email-unsubscribe-url]
  url]                                   receive any emails sent                                   __emailunsubscribe=xxxxxxy
                                         from that project. If the                                 yyyyyzzzzzz
                                         current participant does
                                         not have an associated
                                         email address in the
                                         project, no URL will be
                                         returned.

                                         The HTML web link that,
                                         when clicked, will navigate
                                         to a page that will
                                         unsubscribe a participant's
                                         email address for a given
                                         project, meaning that the
                                         participant will no longer
                                         receive any emails sent
                                         from that project. 'Custom
                                                                        [email-unsubscribe-
  [email-unsubscribe-                    Text' is an optional
                                                                        link:Click here to         Click here to unsubscribe
  link : Custom Text]                    parameter whereby you
                                                                        unsubscribe]
                                         can specify the visible link
                                         text, and if it is not
                                         provided, it defaults to
                                         "Unsubscribe". If the
                                         current participant does
                                         not have an associated
                                         email address in the
                                         project, a link will not be
                                         returned.

  [email-verified]                       Returns a 1 or 0 value         [email-verified]           1
                                         denoting that the current
                                         participant's email address
                                         has been verified or not

                                         verified, respectively, in
                                         that project. If the current
                                         participant does not have
                                         an associated email
                                         address in the project, no
                                         value will be returned.

                                         Returns a 1 or 0 value
                                         denoting that the current
                                         participant's email address
                                         has been unsubscribed or
                                         not, respectively, in that
                                         project. If the participant
                                         has unsubscribed, they will
  [email-unsubscribed]                                                  [email-unsubscribed]   0
                                         no longer receive any
                                         emails sent from that
                                         project. If the current
                                         participant does not have
                                         an associated email
                                         address in the project, no
                                         value will be returned.
```
