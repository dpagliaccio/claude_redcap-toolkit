# Special functions on our REDCap server (v17.6.7)

Source: the server's own page (DataEntry/special_functions_explanation.php), saved 2026-12-11. Internal reference for the lab toolkit; the text is REDCap's. Re-save after every REDCap upgrade. Columns are kept as laid out on the page.

```text
 Special Functions

List of functions that can be used in Branching Logic, Calculations, Report filtering, Data
Quality Module, Automated Survey Invitations, etc.
REDCap logic can be used in a variety of places, such as Branching Logic, Calculations, Report filtering, Data Quality
Module, Automated Survey Invitations, and more. Special functions can be used in the logic, if desired. A complete
list of ALL available functions is listed below. Listed below are some examples of common use cases where these
functions might be used.

NOTICE: Please be advised that it is not possible to pipe the choice label of a multiple choice field into any of the
special functions listed below. In other words, you cannot use the ':label' option, such as [my_field:label], to output
the text label into a function. The special functions only utilize the value of a field, never its label.

Practical examples for common use cases
    1. Calculate the number of days separating today's date and a date/datetime field's value in the past or future.
       datediff([date1], 'today', 'd')

    2. Calculate a person's age based on date of birth.
       age_at_date([date_of_birth], [other_date])

    3. Calculate a person's BMI (in metric units of 'cm' and 'kg') and rounding to the first decimal place.
       round(([weight]*10000)/(([height])^(2)), 1)

    4. Calculate a person's BMI (in English units of 'lb' and 'in') and rounding to the first decimal place.
       round(([weight]/(([height])^(2))*703), 1)
    5. Remove a prefix and dash from the beginning of a record name (e.g., convert '4890-2318' to '2318').
       mid([record-name], find('-', [record-name])+1, length([record-name])-find('-',
       [record-name])+1)

    6. Convert a person's first and last name into a username-looking format (e.g., convert 'John' and 'Doe' to
       'john_doe'). We may want to trim the values just in case there were spaces accidentally entered.
       lower( concat( trim([first_name]), '_', trim([last_name]) ) )

    7. Add leading zeros to an integer, in which the number near the end of the equation represents the maximum
       length of the result after adding the leading zeros (i.e., converts '7' to '007'). Note: The amount of 0s listed in
       '00' should be at least one less than the value of the number near the end (e.g., if '4', then we need '000'; if '3',
       then '00').
       right(concat('00', [my_integer]), 3)

                                                  Name/Type
    Function                                                                   Notes / Examples
                                                  of Function

                                                                              Return a value based upon a condition. If CONDITION
  if (CONDITION, VALUE if                                                     evaluates as a true statement, then it returns the first
                                                If/Then/Else
  condition is TRUE, VALUE if                                                 VALUE, and if false, it returns the second VALUE. E.g.
                                                conditional logic
  condition is FALSE)                                                         if([weight] > 100, 44, 11) will return 44 if "weight" is greater
                                                                              than 100, otherwise it will return 11.
  datediff ([date1], [date2],                   Datediff                      Calculate the difference between two dates or datetimes.
  "units", returnSignedValue)                                                 Options for 'units': 'y' (years, 1 year = 365.2425 days), 'M'
                                                                              (months, 1 month = 30.44 days), 'd' (days), 'h' (hours), 'm'
                                                                              (minutes), 's' (seconds). The parameter
                                                                              'returnSignedValue' must be either true or false and
                                                                              denotes whether you want the returned result to be
                                                                              either signed (have a minus in front if negative) or

                                                                              unsigned (absolute value), in which the default value is
                                                                              false, which returns the absolute value of the difference.
                                                                              For example, if [date1] is larger than [date2], then the
                                                                              result will be negative if returnSignedValue is set to true. If
                                                                              returnSignedValue is not set or is set to false, then the
                                                                              result will ALWAYS be a positive number. If
                                                                              returnSignedValue is set to false or not set, then the order
                                                                              of the dates in the equation does not matter because the
                                                                              resulting value will always be positive (although the + sign
                                                                              is not displayed but implied). NOTE: You may use "today"
                                                                              or "now" as either of the date parameters in the function.
                                                                              Calculate a person's age in years using their date of birth
                                                                              and another date. By default, an integer will be returned.
                                                                              If you wish to return the age in decimal format (e.g., 0.24
  age_at_date ([date_of_birth],                 Age on a                      years for a newborn), append the parameter
  [other_date], returnDecimal)                  specified date                'returnDecimal', which must be either false (default) or
                                                                              true. Note: If datetime fields are provided, the time
                                                                              component of the datetime value will be ignored, and only
                                                                              the date component will be used.
                                                                              Determine the day of the week for a given date or
                                                                              datetime. An integer will be returned corresponding to a
                                                                              specific day of the week as follows: 1=Monday, 2=Tuesday,
  dayoftheweek ([date])                         Day of the Week
                                                                              3=Wednesday, 4=Thursday, 5=Friday, 6=Saturday,
                                                                              7=Sunday. NOTE: You may use "today" or "now" as the
                                                                              date parameter in the function.
                                                                              Returns a boolean (true or false) if the field value is
                                                                              blank/null/'' or if the value is a Missing Data Code, in
                                                                              which Missing Data Codes have been explicitly defined in
                                                Is a field's value
                                                                              the project on the Project Setup page under Additional
                                                blank/null or is it
  isblankormissingcode(value)                                                 Customizations. E.g. isblankormissingcode([age]), in which
                                                a Missing Data
                                                                              if 'age' has a value of 'UNK' (which might be a Missing Data
                                                Code?
                                                                              Code in a project), then it will return true. And if the field
                                                                              has any non-blank/non-null value that is also not a
                                                                              Missing Data Code, it will return false.
                                                                              Returns a boolean (true or false) if the field value is
                                                Is a field's value            blank/null/'' and not a Missing Data Code. E.g.
                                                blank/null and                isblanknotmissingcode([age]), in which if 'age' has a value
  isblanknotmissingcode(value)
                                                not a Missing                 of 'UNK' (which might be a Missing Data Code in a project),
                                                Data Code?                    then it will return false. And if the field has a blank/null
                                                                              value and not a Missing Data Code, it will return true.
                                                                              Returns a boolean (true or false) if the field value is a
                                                                              Missing Data Code, in which Missing Data Codes have
                                                                              been explicitly defined in the project on the Project Setup
                                                Is a field's value
                                                                              page under Additional Customizations. E.g.
  ismissingcode(value)                          a Missing Data
                                                                              ismissingcode([age]), in which if 'age' has a value of 'UNK'
                                                Code?
                                                                              (which might be a Missing Data Code in a project), then it
                                                                              will return true. And if the field does not have a Missing
                                                                              Data Code, it will return false.
                                                                              Returns a boolean (true or false) if the field value is a
                                                                              Missing Data Code and also specifically matches one of
                                                                              the Missing Data Codes that are provided as a comma-
                                                Does a field's                delimited string as the second parameter. E.g.
                                                value match a                 hasmissingcode([age], 'UNK') or hasmissingcode([age],
  hasmissingcode(value,
                                                Missing Data                  'NASK,NI,UNK'), in which if 'age' has a value of 'UNK'
  missingDataCodes)
                                                Code that is                  (which might be a Missing Data Code in a project), then it
                                                provided?                     will return true. And if the field value is not a Missing Data
                                                                              Code or does not match at least one of the Missing Data
                                                                              Codes provided in the second parameter, it will return
                                                                              false.

  Functions to use with Numbers

                                                                              If the "decimal places" parameter is not provided, it
  round (number, decimal
                                                Round                         defaults to 0. E.g. To round 14.384 to one decimal place:
  places)
                                                                              round(14.384,1) will yield 14.4
                                                                              If the "decimal places" parameter is not provided, it
  roundup (number,decimal
                                                Round Up                      defaults to 0. E.g. To round up 14.384 to one decimal
  places)
                                                                              place: roundup(14.384,1) will yield 14.4
                                                                              If the "decimal places" parameter is not provided, it
  rounddown (number,decimal
                                                Round Down                    defaults to 0. E.g. To round down 14.384 to one decimal
  places)
                                                                              place: rounddown(14.384,1) will yield 14.3
  sqrt (number)                                 Square Root                   E.g. sqrt([height]) or sqrt(([value1]*34)/98.3)
                                                                              Use caret ^ character and place both the number and its
                                                                              exponent inside parentheses. NOTE: The surrounding
  (number)^(exponent)                           Exponents                     parentheses are VERY important, as it will not function
                                                                              correctly without them. For example, (4)^(3) or
                                                                              ([weight]+43)^(2)
                                                                              Returns the absolute value (i.e. the magnitude of a real
  abs (number)                                  Absolute Value                number without regard to its sign). E.g. abs(-7.1) will
                                                                              return 7.1 and abs(45) will return 45.
                                                                              Returns "e" (Euler's Number) raised to the power of a
                                                                              number: e^x. Note: The value of the exponent x must be a
  exponential (number)                          Exponential of e
                                                                              number. E.g. exponential(1) will return
                                                                              2.718281828459045.
                                                                              Returns the minimum value of a set of values in the
                                                                              format min([num1],[num2],[num3],...). NOTE: All blank
  min (number,number,...)                       Minimum                       values will be ignored and thus will only return the lowest
                                                                              numerical value. There is no limit to the amount of
                                                                              numbers used in this function.
                                                                              Returns the maximum value of a set of values in the
                                                                              format max([num1],[num2],[num3],...). NOTE: All blank
  max (number,number,...)                       Maximum                       values will be ignored and thus will only return the highest
                                                                              numerical value. There is no limit to the amount of
                                                                              numbers used in this function.
                                                                              Returns the mean (i.e. average) value of a set of values in
                                                                              the format mean([num1],[num2],[num3],...). NOTE: All
                                                                              blank values will be ignored and thus will only return the
  mean (number,number,...)                      Mean
                                                                              mean value computed from all numerical, non-blank
                                                                              values. There is no limit to the amount of numbers used
                                                                              in this function.
                                                                              Returns the median value of a set of values in the format
                                                                              median([num1],[num2],[num3],...). NOTE: All blank values
  median (number,number,...)                    Median                        will be ignored and thus will only return the median value
                                                                              computed from all numerical, non-blank values. There is
                                                                              no limit to the amount of numbers used in this function.
                                                                              Returns the remainder of the (integer) division (modulo)
                                                                              dividend/divisor. Both values must be integers. E.g.
  mod (dividend,divisor)                        Modulo
                                                                              mod(10,4) will result in 2 because 2 is the remainder of 10
                                                                              divided by 4.
                                                                              Returns the sum total of a set of values in the format
                                                                              sum([num1],[num2],[num3],...). NOTE: All blank values will
  sum (number,number,...)                       Sum                           be ignored and thus will only return the sum total
                                                                              computed from all numerical, non-blank values. There is
                                                                              no limit to the amount of numbers used in this function.
                                                                              Returns the standard deviation of a set of values in the
                                                                              format stdev([num1],[num2],[num3],...). NOTE: All blank
                                                Standard                      values will be ignored and thus will only return the
  stdev (number,number,...)
                                                Deviation                     standard deviation computed from all numerical, non-
                                                                              blank values. There is no limit to the amount of numbers
                                                                              used in this function.

                                                                              Returns the logarithm of the number provided for a
                                                                              specified base (e.g. base 10, base "e"). If base is not
  log (number, base)                            Logarithm
                                                                              provided or is not numeric, it defaults to base "e" (natural
                                                                              log).
                                                Is value a                    Returns a boolean (true or false) for if the value is an
  isnumber (value)
                                                number?                       integer OR floating point decimal number.
                                                Is value an                   Returns a boolean (true or false) for if the value is an
  isinteger (value)
                                                integer?                      integer (whole number without decimals).
                                                                              Returns a random integer between the specified numbers
                                                                              min and max (inclusive of both min and max) - e.g.,
  random (min, max)                             Random Number
                                                                              random(1, 100) will return a random number from 1 to
                                                                              100 (including 1 and 100).

  Functions to use with Dates or DateTime values

                                                                              Returns the year component of a date/datetime field -
                                                                              e.g., year([dob]). Note: You may use "now" or "today"
  year (date value)                             Returns the year
                                                                              (wrapped in quotes) instead of a field variable in the
                                                                              function.
                                                                              Returns the month component of a date/datetime field -
                                                Returns the                   e.g., month([visit_datetime]). Note: You may use "now" or
  month (date value)
                                                month                         "today" (wrapped in quotes) instead of a field variable in
                                                                              the function.
                                                                              Returns the day component of a date/datetime field - e.g.,
                                                                              day([visit_date]). Note: You may use "now" or "today"
  day (date value)                              Returns the day
                                                                              (wrapped in quotes) instead of a field variable in the
                                                                              function.

  Functions to use with Text values

  Special note: If you wish to use any of the text string functions below in branching logic or calculated fields, keep in mind that these
  functions should NOT be used on date or datetime fields that have MDY or DMY date formatting. They are okay to use with YMD-
  formatted dates/datetimes, and they are okay to use with any date formatting outside of branching logic or calc fields (e.g., data
  quality rules, report filter logic, ASI conditional logic). If you wish to use these functions with date/datetime fields in branching and
  calcs, make sure the field has YMD date format.

                                                                              Returns a boolean (true or false) for if "needle" exists
                                                                              inside (is a substring of) the text string "haystack". Is case
                                                Does text
                                                                              insensitive. E.g. contains("Rob Taylor", "TAYLOR") will
                                                CONTAIN
  contains (haystack, needle)                                                 return as true and contains("Rob Taylor", "paul") returns
                                                another text
                                                                              false. NOTE: This function will *not* work for calculated
                                                string?
                                                                              fields but *will* work in all other places (Data Quality,
                                                                              report filters, Survey Queue, etc.).
                                                                              The opposite of contains(). Returns a boolean (true or
                                                                              false) for if "needle" DOES NOT exist inside (is a substring
                                                Does text NOT                 of) the text string "haystack". Is case insensitive. E.g.
                                                CONTAIN                       not_contain("Rob Taylor", "TAYLOR") will return as false
  not_contain (haystack, needle)
                                                another text                  and not_contain("Rob Taylor", "paul") returns true. NOTE:
                                                string?                       This function will *not* work for calculated fields but
                                                                              *will* work in all other places (Data Quality, report filters,
                                                                              Survey Queue, etc.).
                                                                              Returns a boolean (true or false) if the text string
                                                                              "haystack" begins with the text string "needle". Is case
                                                Does text START               insensitive. E.g. starts_with("Rob Taylor", "rob") will return
  starts_with (haystack, needle)                WITH another                  as true and starts_with("Rob Taylor", "Tay") returns false.
                                                text string?                  NOTE: This function will *not* work for calculated fields
                                                                              but *will* work in all other places (Data Quality, report
                                                                              filters, Survey Queue, etc.).
  ends_with (haystack, needle)                  Does text END                 Returns a boolean (true or false) if the text string
                                                WITH another                  "haystack" ends with the text string "needle". Is case
                                                text string?                  insensitive. E.g. ends_with("Rob Taylor", "Lor") will return
                                                                              as true and ends_with("Rob Taylor", "Tay") returns false.
                                                                              NOTE: This function will *not* work for calculated fields

                                                                              but *will* work in all other places (Data Quality, report
                                                                              filters, Survey Queue, etc.).
                                                Returns the                   Returns the leftmost characters from a text value. For
  left (text, number of
                                                leftmost                      example, left([last_name], 3) would return 'Tay' if the value
  characters)
                                                characters                    of [last_name] is 'Taylor'.
                                                Returns the                   Returns the rightmost characters from a text value. For
  right (text, number of
                                                rightmost                     example, right([last_name], 4) would return 'ylor' if the
  characters)
                                                characters                    value of [last_name] is 'Taylor'.
                                                Returns the                   Returns the number of characters in a text string. For
  length (text)                                 number of                     example, length([last_name]) would return '6' if the value
                                                characters                    of [last_name] is 'Taylor'.
                                                                              Finds one text value within another. Is case insensitive.
                                                Finds one text                The "needle" may be one or more characters long. For
  find (needle, haystack)                       value within                  example, find('y', [last_name']) would return '3' if the value
                                                another                       of [last_name] is 'Taylor'. The value '0' will be returned if
                                                                              "needle" is not found within "haystack".
                                                                              Finds text ("search") inside another text ("haystack") and
                                                                              replaces all found occurrences with the given text
                                                Replaces parts of
                                                                              ("replace"). For example, assuming [field1] has a value of
                                                a text value with
  replace_text (haystack, search,                                             "Paul Taylor, Rob Taylor", replace_text([field1],
                                                a specified
  replace)                                                                    "Taylor", "Harris") would result in "Paul Harris, Rob
                                                replacement text
                                                                              Harris". Note: This function performs a case-sensitive
                                                value
                                                                              replacement. Additionally, you can search for line breaks
                                                                              (e.g. in Notes fields) with "\n".
                                                                              Returns a specific number of characters from a text string
                                                Returns                       starting at the position you specify. The second parameter
                                                characters from               denotes the starting position, in which the beginning of
  mid (text, start position,
                                                a text string                 the text value would be '1'. The third parameter
  number of characters)
                                                starting at a                 represents how many characters to return. For example,
                                                position                      mid([last_name], 2, 3) would return 'AYL' if the value of
                                                                              [last_name] is 'TAYLOR'.
                                                                              Combines/concatenates the text from multiple text strings
                                                                              into a single text value. For example, concat([first_name], '
                                                Combines the
                                                                              ', [last_name]) would return something like 'Rob Taylor'.
                                                text from
  concat (text, text,...)                                                     Each item inside the function must be separated by
                                                multiple text
                                                                              commas. Each item might be static text (wrapped in single
                                                strings
                                                                              quotes or double quotes), a field variable, or a Smart
                                                                              Variable.
                                                                              This works exactly like concat but inserts the separator in
                                                                              between each concatenated item. For example,
                                                Joins the text                concat_ws(" and ", [veggie1], [veggie2],
  concat_ws (separator, text,                   from multiple
                                                                              "Tomatoes") might result in "Peas and Carrots and
  text, ...)                                    text strings with
                                                                              Tomatoes". Note: Empty values will be skipped. Thus, in
                                                a separator
                                                                              the given example, if [veggie1] has no value, the resulting
                                                                              output would be "Carrots and Tomatoes".
                                                Converts text to              Converts text to uppercase. For example, upper('John
  upper (text)
                                                uppercase                     Doe') will return 'JOHN DOE'.
                                                Converts text to              Converts text to lowercase. For example, lower('John Doe')
  lower (text)
                                                lowercase                     will return 'john doe'.
                                                Removes spaces
                                                                              Removes any spaces from both the beginning and end of
                                                from the
  trim (text)                                                                 a text value. For example, trim(' Sentence with spaces on
                                                beginning and
                                                                              end. ') will return 'Sentence with spaces on end.'.
                                                end of text
```
