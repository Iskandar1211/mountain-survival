#!/bin/sh
# One graphical QA run, sharing a dedicated test profile with no user data.
set -eu
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
mkdir -p .tools/qa/home
export HOME="$PWD/.tools/qa/home"
app="build/v0.3/Pamir.app/Contents/MacOS/Mountain Survival - Lost in Pamir"

window_check() {
    name=$1
    shift
    logfile=".tools/qa/$name.log"
    echo "Running $name"
    status=0
    "$@" > "$logfile" 2>&1 || status=$?
    tail -10 "$logfile"
    if [ "$status" != 0 ] || grep -Eq 'ERROR:|WARNING: ObjectDB|Assertion failed' "$logfile"; then
        echo "See $logfile"
        return 1
    fi
}

case "${1:-all}" in
    all|controls)
        window_check controls "$godot" --script tests/visual.gd --quit-after 2400 -- --test --tag=release
        grep -q 'WINDOW PASS' .tools/qa/controls.log
        ;;
esac
case "${1:-all}" in
    all|views)
        window_check landscape "$godot" --script tests/survey.gd --quit-after 2100 -- --test --path-tag=landscape --large
        grep -q 'preview | calls' .tools/qa/landscape.log
        window_check low "$godot" --script tests/survey.gd --quit-after 750 -- --test --path-tag=economy --take=title,start,bank,night,rain,tools --low --seed=39
        grep -q 'tools | calls' .tools/qa/low.log
        ;;
esac
case "${1:-all}" in
    all|release)
        window_check trail "$app" --quit-after 2500 -- --benchmark-trail
        grep -q 'TRAIL DONE' .tools/qa/trail.log
        window_check trail1080 "$app" --quit-after 2500 -- --benchmark-trail --1080 --unlocked
        grep -q 'TRAIL DONE' .tools/qa/trail1080.log
        ;;
esac
