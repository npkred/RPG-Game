#!/usr/bin/env bash
# Tests run_all.sh, the runner of these suites, on a copy of it that sits in a
# folder with small stand-in suites. tools/check_all.sh reads the runner's
# "RESULT:" line, so its wording is pinned here.
# shellcheck source=/dev/null
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

SUITES="$WORK/some suites"
mkdir -p "$SUITES"
cp "$TESTS_DIR/run_all.sh" "$SUITES/"

# stand_in_suite <file name> <<'EOF' ... EOF: a "suite" that prints the text.
stand_in_suite() {
    {
        echo "cat <<'END_OF_SUITE'"
        cat
        echo "END_OF_SUITE"
    } >"$SUITES/$1"
}

stand_in_suite test_one.sh <<'EOF'
ok    first check
ok    second check
ok    third check

test_one.sh: 3 passed, 0 failed
EOF
stand_in_suite test_two.sh <<'EOF'
ok    another check
ok    and one more

test_two.sh: 2 passed, 0 failed
EOF
run bash "$SUITES/run_all.sh"
expect "every suite passes: one line per suite and the totals" 0 \
    '^PASS  test_one\.sh - 3 checks$' '^PASS  test_two\.sh - 2 checks$' \
    '^RESULT: PASS - 2 suites, 5 checks\.$' '!first check' '!FAIL'

{
    cat <<'EOF'
cat <<'END_OF_SUITE'
ok    a check that passes
FAIL  a check that fails
      missing: some text;
      | output of the script under test

test_two.sh: 1 passed, 1 failed
END_OF_SUITE
exit 1
EOF
} >"$SUITES/test_two.sh"
run bash "$SUITES/run_all.sh"
expect "one suite fails: its failed checks are shown in full, the verdict is FAIL" 1 \
    '^PASS  test_one\.sh - 3 checks$' '^FAIL  test_two\.sh - 1 of 2 checks failed:$' \
    '^      FAIL  a check that fails$' '^            missing: some text;$' 'output of the script under test' \
    '^RESULT: FAIL - 1 of 2 suites failed\.' 'not about the game' '!a check that passes' '!RESULT: PASS'

printf 'echo "lib.sh: cannot create a temporary folder"\nexit 2\n' >"$SUITES/test_two.sh"
run bash "$SUITES/run_all.sh"
expect "a suite that stops before its end counts as failed" 1 \
    '^FAIL  test_two\.sh - the suite did not run to its end \(exit code 2\):$' \
    'cannot create a temporary folder' '^RESULT: FAIL - 1 of 2 suites failed\.'

# A suite whose last line claims success must not hide a failed exit code.
printf 'echo "test_two.sh: 4 passed, 0 failed"\nexit 1\n' >"$SUITES/test_two.sh"
run bash "$SUITES/run_all.sh"
expect "a suite that ends with an error code counts as failed, whatever it printed" 1 \
    '^FAIL  test_two\.sh - the suite did not run to its end \(exit code 1\):$' \
    '^RESULT: FAIL - 1 of 2 suites failed\.'
check "no temporary file is left behind" is_empty_dir "$TMPDIR"

run bash "$SUITES/run_all.sh" --verbose
expect "an option: exit code 2" 2 'takes no options'

finish
