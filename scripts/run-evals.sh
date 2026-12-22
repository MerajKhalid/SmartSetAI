#!/bin/bash
# Grades the AI coach on the cases in SmartSetAITests/Evals/coach-cases.json and saves a report.
# Usage: scripts/run-evals.sh "what changed since the last run"
# For a quick try that isn't saved, with only some cases (by the start of their id):
#   COACH_EVAL_DRY_RUN=1 COACH_EVAL_REPEATS=1 COACH_EVAL_ONLY=injury,logging-swap scripts/run-evals.sh
set -euo pipefail
cd "$(dirname "$0")/.."

note="${1:-}"
dry_run="${COACH_EVAL_DRY_RUN:-}"
if [[ -z "$note" && -z "$dry_run" ]]; then
    echo "Say what changed, for example: scripts/run-evals.sh \"New prompt\"" >&2
    exit 1
fi

if [[ -z "$dry_run" && -n "${COACH_EVAL_ONLY:-}" ]]; then
    echo "COACH_EVAL_ONLY is for dry runs. A saved run needs every case." >&2
    exit 1
fi

results="Evals/results"
mkdir -p "$results"
# Sorted by run number, so run-10 comes after run-9.
latest=$(find "$results" -name 'run-*.json' | sed 's/.*run-\([0-9]*\)\.json/\1/' | sort -n | tail -1)
# The simulator can't always write to the Desktop, so it uses a temporary folder.
output=$(mktemp -d)
[[ -n "$latest" ]] && cp "$results/run-$latest.json" "$output/previous.json"

commit=$(git rev-parse --short HEAD)
[[ -n "$(git status --porcelain -- SmartSetAI SmartSetAITests)" ]] && commit="$commit plus uncommitted changes"

# xcodebuild passes on variables that start with TEST_RUNNER_, without that prefix.
if ! TEST_RUNNER_COACH_EVAL_OUTPUT="$output" \
    TEST_RUNNER_COACH_EVAL_NOTE="$note" \
    TEST_RUNNER_COACH_EVAL_COMMIT="$commit" \
    TEST_RUNNER_COACH_EVAL_MACOS="$(sw_vers -productVersion)" \
    TEST_RUNNER_COACH_EVAL_ONLY="${COACH_EVAL_ONLY:-}" \
    TEST_RUNNER_COACH_EVAL_REPEATS="${COACH_EVAL_REPEATS:-3}" \
    xcodebuild test -project SmartSetAI.xcodeproj -scheme SmartSetAI \
    -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath "${TMPDIR:-/tmp}/SmartSetAI-evals" -parallel-testing-enabled NO \
    -only-testing:SmartSetAITests/CoachEvalTests >"$output/log.txt" 2>&1; then
    if grep -q COACH_UNAVAILABLE "$output/log.txt"; then
        echo "The AI isn't available. Turn on Apple Intelligence in this Mac's System Settings." >&2
    else
        grep -E "error:|failed" "$output/log.txt" | head -20 >&2 || true
    fi
    echo "Nothing was recorded. Full log: $output/log.txt" >&2
    exit 1
fi

if [[ -n "$dry_run" ]]; then
    echo "Not saved. Report: $output/run.md"
else
    next=$((${latest:-0} + 1))
    cp "$output/run.json" "$results/run-$next.json"
    cp "$output/run.md" "$results/run-$next.md"
    echo "Saved $results/run-$next.md"
fi
sed -n '3p;/^| /p' "$output/run.md"
