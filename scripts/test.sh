#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
stage=$(mktemp -d "${TMPDIR:-/tmp}/pomodoro-tests.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cp Resources/DailyQuotes.json "$stage/"
swiftc -swift-version 6 -module-cache-path "${TMPDIR:-/tmp}/pomodoro-modules" \
    Sources/FocusSound.swift Sources/TimerModel.swift Sources/Session.swift Sources/FocusHistory.swift Sources/DailyQuote.swift Tests/SessionChecks.swift -o "$stage/checks"
"$stage/checks"
