#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
stage=$(mktemp -d "${TMPDIR:-/tmp}/pomodoro-tests.XXXXXX")
trap 'rm -rf "$stage"' EXIT
swiftc -swift-version 6 -module-cache-path "${TMPDIR:-/tmp}/pomodoro-modules" \
    Sources/Session.swift Sources/FocusHistory.swift Tests/SessionChecks.swift -o "$stage/checks"
"$stage/checks"
