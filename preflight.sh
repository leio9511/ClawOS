#!/bin/bash
# ClawOS Smart Preflight Gate (Token-Optimized)
# Usage: ./preflight.sh
# This script suppresses noisy output on success and dumps logs ONLY on failure.

PROJECT_DIR=$(dirname "$0")
LOG_FILE="$PROJECT_DIR/build_preflight.log"

echo "[$(date '+%H:%M:%S')] Starting Smart Preflight Checks..."

# Run Gradle Build & Tests quietly
cd "$PROJECT_DIR" || exit 1
./gradlew assembleDebug testDebugUnitTest --no-daemon > "$LOG_FILE" 2>&1
EXIT_CODE=$?

if [ $EXIT_CODE -eq 0 ]; then
    echo "✅ PREFLIGHT SUCCESS: Code compiled and all Unit/Probe tests passed."
    rm -f "$LOG_FILE"
    exit 0
else
    echo "❌ PREFLIGHT FAILED (Exit Code: $EXIT_CODE)!"
    echo "=== ERROR DETAILS (Extracting relevant logs to save tokens) ==="
    # Extract only lines containing Error, Exception, FAILED, or specific stacktraces
    grep -iE -A 10 -B 2 "error:|exception|failed|unresolved|expecting|at org\.gradle" "$LOG_FILE" | head -n 50
    echo "==============================================================="
    echo "Please fix the code above to pass the preflight gate."
    exit $EXIT_CODE
fi
