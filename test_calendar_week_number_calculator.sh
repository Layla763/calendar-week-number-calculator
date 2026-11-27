#!/usr/bin/env bash
#
# Tests for calendar_week_number_calculator.sh
#
# Run with: bash test_calendar_week_number_calculator.sh
#
# Each test prints a TAP-like line. The script exits non-zero if any test
# fails. All assertions are deterministic: no wall-clock time is used.

set -euo pipefail

# shellcheck source=calendar_week_number_calculator.sh
source "$(dirname "$0")/calendar_week_number_calculator.sh"

failures=0

assert_eq() {
    local expected="$1"
    local actual="$2"
    local label="$3"
    if [[ "$expected" == "$actual" ]]; then
        echo "ok - $label"
    else
        echo "not ok - $label"
        echo "  expected: $expected"
        echo "  actual:   $actual"
        failures=$(( failures + 1 ))
    fi
}

# --- January 1 in each of the four possible weekday positions ------------
# 2024-01-01 is a Monday, so it is in week 1 of 2024.
assert_eq "2024 1" "$(iso_week 2024 1 1)" "2024-01-01 (Monday) is 2024-W01"

# 2019-01-01 is a Tuesday, still in week 1 of 2019.
assert_eq "2019 1" "$(iso_week 2019 1 1)" "2019-01-01 (Tuesday) is 2019-W01"

# 2020-01-01 is a Wednesday; the week contains Thursday 2 Jan, so W01.
assert_eq "2020 1" "$(iso_week 2020 1 1)" "2020-01-01 (Wednesday) is 2020-W01"

# 2015-01-01 is a Thursday, so W01.
assert_eq "2015 1" "$(iso_week 2015 1 1)" "2015-01-01 (Thursday) is 2015-W01"

# 2021-01-01 is a Friday; its week ends Sunday 3 Jan and does not contain
# a Thursday, so it belongs to the last week of 2020.
assert_eq "2020 53" "$(iso_week 2021 1 1)" "2021-01-01 (Friday) is 2020-W53"

# 2016-01-01 is a Friday; 2015 has 53 weeks, so this is 2015-W53.
assert_eq "2015 53" "$(iso_week 2016 1 1)" "2016-01-01 (Friday) is 2015-W53"

# 2022-01-01 is a Saturday; 2021 has 52 weeks, so this is 2021-W52.
assert_eq "2021 52" "$(iso_week 2022 1 1)" "2022-01-01 (Saturday) is 2021-W52"

# 2023-01-01 is a Sunday; 2022 has 52 weeks, so this is 2022-W52.
assert_eq "2022 52" "$(iso_week 2023 1 1)" "2023-01-01 (Sunday) is 2022-W52"

# --- Late December: weeks that spill into the next week-year ------------
# 2024-12-30 is a Monday; the week contains Thursday 2025-01-02, so it is
# week 1 of 2025.
assert_eq "2025 1" "$(iso_week 2024 12 30)" "2024-12-30 (Monday) is 2025-W01"

# 2024-12-29 is a Sunday and belongs to the last week of 2024 (W52).
assert_eq "2024 52" "$(iso_week 2024 12 29)" "2024-12-29 (Sunday) is 2024-W52"

# 2019-12-30 is a Monday; the week contains Thursday 2020-01-02, so W01 2020.
assert_eq "2020 1" "$(iso_week 2019 12 30)" "2019-12-30 (Monday) is 2020-W01"

# 2018-12-31 is a Monday; W01 of 2019.
assert_eq "2019 1" "$(iso_week 2018 12 31)" "2018-12-31 (Monday) is 2019-W01"

# --- Mid-year sanity checks ---------------------------------------------
# 2000-02-29 exists and is a Tuesday; it is in week 9 of 2000.
assert_eq "2000 9" "$(iso_week 2000 2 29)" "2000-02-29 (Tuesday) is 2000-W09"

# 1970-01-01 was a Thursday, so it is week 1 of 1970.
assert_eq "1970 1" "$(iso_week 1970 1 1)" "1970-01-01 (Thursday) is 1970-W01"

# 1969-12-31 was a Wednesday, so it is week 1 of 1970.
assert_eq "1970 1" "$(iso_week 1969 12 31)" "1969-12-31 (Wednesday) is 1970-W01"

# 1969-12-29 was a Monday; the week contains Thursday 1970-01-01, W01 1970.
assert_eq "1970 1" "$(iso_week 1969 12 29)" "1969-12-29 (Monday) is 1970-W01"

# 1969-12-28 was a Sunday; it belongs to the last week of 1969 (W52).
assert_eq "1969 52" "$(iso_week 1969 12 28)" "1969-12-28 (Sunday) is 1969-W52"

# --- Invalid input handling ---------------------------------------------
# The function should reject a month outside 1..12.
if iso_week 2024 13 1 >/dev/null 2>&1; then
    echo "not ok - iso_week rejects month 13"
    failures=$(( failures + 1 ))
else
    echo "ok - iso_week rejects month 13"
fi

# The function should reject a day outside the month's range.
if iso_week 2024 2 30 >/dev/null 2>&1; then
    echo "not ok - iso_week rejects 2024-02-30"
    failures=$(( failures + 1 ))
else
    echo "ok - iso_week rejects 2024-02-30"
fi

# 2024 is a leap year, so 2024-02-29 must be accepted.
assert_eq "2024 9" "$(iso_week 2024 2 29)" "2024-02-29 (leap day) is 2024-W09"

if (( failures > 0 )); then
    echo "# $failures test(s) failed"
    exit 1
fi
echo "# all tests passed"
exit 0
