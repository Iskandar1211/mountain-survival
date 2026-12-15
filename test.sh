#!/bin/sh
set -eu
run_test() {
    test_name=$1
    shift
    echo "Testing $test_name $*"
    result=0
    output=$("${GODOT:-godot}" --headless --quit-after 1000 --script "tests/$test_name.gd" -- --test "$@" 2>&1) || result=$?
    printf '%s\n' "$output"
    if [ "$result" != 0 ] || printf '%s\n' "$output" | grep -Eq 'SCRIPT ERROR|SHADER ERROR|Shader compilation failed|Error parsing|Couldn.t load file|Assertion failed|Failed to load|instances leaked'; then
        exit 1
    fi
    printf '%s\n' "$output" | grep -Eq 'PASS |Floor true' || exit 1
}
run_test core
run_test audio
run_test ground
run_test seeds
run_test loop
run_test extra
run_test camp
run_test rest
run_test field
run_test harvest
run_test explore
run_test navigation
run_test compatibility
run_test restart --write
run_test restart
