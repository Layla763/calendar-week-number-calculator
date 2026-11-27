# calendar-week-number-calculator

Computes ISO 8601 week numbers and week-years from a calendar date using only
bash builtins and coreutils.

## Usage

Source the script and call `iso_week` with a year, month, and day. It prints
the ISO week-year and week number separated by a space.

```bash
source calendar_week_number_calculator.sh
iso_week 2024 12 30
# => 2025 1
```

## Why this exists

Many shell scripts need the ISO week number for a date, but the `date` command
is not portable across the systems these scripts run on: GNU `date -d` and BSD
`date -j -f` accept different arguments, and some minimal containers ship a
`date` that supports neither. This library computes the week number from first
principles using integer arithmetic on Unix epoch days, so it works anywhere
bash runs.

The trade-off is that it only handles the proleptic Gregorian calendar, which
is the calendar ISO 8601 itself uses. It does not attempt to support Julian
dates or historical calendar reforms.

## The awkward edge

The ISO week-year is not always the same as the calendar year. A date in early
January can belong to the previous year's last week, and a date in late
December can belong to the next year's first week. For example:

```bash
iso_week 2021 1 1   # => 2020 53
iso_week 2024 12 30 # => 2025 1
```

If you only need the calendar year, `iso_week` is not the right tool; it
returns the ISO week-year, which is what the standard defines.

## API

`iso_week YEAR MONTH DAY`

Prints `"<week-year> <week-number>"` to stdout and returns 0. On invalid input
(month outside 1..12, or day outside the month's length for that year) it
prints a message to stderr and returns 1.

The script defines only functions and has no side effects when sourced.
