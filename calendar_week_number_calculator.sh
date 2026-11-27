#!/usr/bin/env bash
#
# calendar_week_number_calculator.sh
#
# Computes ISO 8601 week numbers and week-years from a calendar date.
#
# The ISO 8601 week-numbering rules are:
#   * Weeks start on Monday.
#   * Week 1 is the week containing the first Thursday of the year,
#     which is equivalent to the week containing 4 January.
#   * A week-year can be one less or one greater than the calendar year
#     for dates near the start or end of the year.
#
# This file is intended to be sourced by a test script or another script.
# It defines functions only; it has no side effects when sourced.
#
# All arithmetic is integer arithmetic on Unix epoch days, so there is no
# floating point involved and no dependency on any external date utility.

# Return the number of days in the given month (1..12) of the given year.
# Year is a full year, e.g. 2024. February is handled explicitly because
# the Gregorian leap rule is not simply "divisible by 4".
_days_in_month() {
    local year="$1"
    local month="$2"
    case "$month" in
        1|3|5|7|8|10|12) echo 31 ;;
        4|6|9|11) echo 30 ;;
        2)
            if (( (year % 4 == 0 && year % 100 != 0) || year % 400 == 0 )); then
                echo 29
            else
                echo 28
            fi
            ;;
        *)
            echo 0
            ;;
    esac
}

# Convert a Gregorian calendar date to a day number relative to 1970-01-01.
# This is the standard "days from civil" algorithm; it is exact for all
# Gregorian dates and avoids any dependence on the host's date command.
# Arguments: year month day (month 1..12, day 1..31).
_days_from_civil() {
    local y="$1"
    local m="$2"
    local d="$3"

    # Shift the year so that March is the first month; this makes the
    # leap day the last day of the year and simplifies the arithmetic.
    if (( m <= 2 )); then
        (( y -= 1 ))
    fi

    local era
    if (( y >= 0 )); then
        era=$(( y / 400 ))
    else
        era=$(( (y - 399) / 400 ))
    fi
    local yoe=$(( y - era * 400 ))                 # year of era, 0..399
    local mp=$(( (m + 9) % 12 ))                   # March = 0 .. February = 11
    local doy=$(( (153 * mp + 2) / 5 + d - 1 ))    # day of year, 0-based
    local doe=$(( yoe * 365 + yoe / 4 - yoe / 100 + doy ))
    echo $(( era * 146097 + doe - 719468 ))
}

# Return the ISO weekday for a Unix epoch day number.
# 1 = Monday ... 7 = Sunday. 1970-01-01 was a Thursday, so epoch day 0
# maps to weekday 4.
_iso_weekday_from_epoch() {
    local days="$1"
    local wd=$(( (days + 3) % 7 ))
    if (( wd < 0 )); then
        (( wd += 7 ))
    fi
    echo $(( wd + 1 ))
}

# Return the ISO week-year for a Unix epoch day number.
# The week-year is the calendar year of the Thursday of the same ISO week.
_iso_week_year_from_epoch() {
    local days="$1"
    local wd
    wd=$(_iso_weekday_from_epoch "$days")
    local thursday=$(( days + (4 - wd) ))
    _civil_year_from_epoch "$thursday"
}

# Return the ISO week number (1..53) for a Unix epoch day number.
# Week 1 is the week that contains the first Thursday of the week-year,
# equivalently the week that contains 4 January.
_iso_week_number_from_epoch() {
    local days="$1"
    local week_year
    week_year=$(_iso_week_year_from_epoch "$days")
    local jan4
    jan4=$(_days_from_civil "$week_year" 1 4)
    local jan4_wd
    jan4_wd=$(_iso_weekday_from_epoch "$jan4")
    local week1_monday=$(( jan4 - (jan4_wd - 1) ))
    echo $(( (days - week1_monday) / 7 + 1 ))
}

# Return the calendar year of a Unix epoch day number.
_civil_year_from_epoch() {
    local days="$1"
    local z=$(( days + 719468 ))
    local era
    if (( z >= 0 )); then
        era=$(( z / 146097 ))
    else
        era=$(( (z - 146096) / 146097 ))
    fi
    local doe=$(( z - era * 146097 ))               # day of era, 0..146096
    local yoe=$(( (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 ))
    local y=$(( yoe + era * 400 ))
    local doy=$(( doe - (365 * yoe + yoe / 4 - yoe / 100) ))
    local mp=$(( (5 * doy + 2) / 153 ))
    local d=$(( doy - (153 * mp + 2) / 5 + 1 ))
    local m=$(( mp + 3 ))
    if (( m > 12 )); then
        (( m -= 12 ))
    fi
    if (( m <= 2 )); then
        (( y += 1 ))
    fi
    echo "$y"
}

# Print the ISO week-year and week number for a date.
# Arguments: year month day.
# Output: "<week-year> <week-number>" on stdout.
# Returns 1 and prints an error to stderr if the date is invalid.
iso_week() {
    local year="$1"
    local month="$2"
    local day="$3"

    if (( month < 1 || month > 12 )); then
        echo "iso_week: month out of range: $month" >&2
        return 1
    fi
    local dim
    dim=$(_days_in_month "$year" "$month")
    if (( day < 1 || day > dim )); then
        echo "iso_week: day out of range for $year-$month: $day" >&2
        return 1
    fi

    local days
    days=$(_days_from_civil "$year" "$month" "$day")
    local wy
    wy=$(_iso_week_year_from_epoch "$days")
    local wn
    wn=$(_iso_week_number_from_epoch "$days")
    echo "$wy $wn"
}
