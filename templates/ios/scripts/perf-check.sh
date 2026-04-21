#!/usr/bin/env bash
#
# perf-check.sh — run <APP>'s perf baseline suite and print a diff
# against PERF_BASELINE.md's recorded numbers.
#
# Usage:
#   scripts/perf-check.sh                 # release mode (default, release-gate)
#   scripts/perf-check.sh release
#   scripts/perf-check.sh debug           # day-to-day diagnostic
#
# Environment:
#   PERF_DESTINATION   xcodebuild destination string. Defaults to an
#                      iPhone 17 Simulator; override for iPad, device,
#                      Mac Catalyst, etc.
#
# Release gate:
#   Exit code 0 — every measured scenario parsed and printed.
#   Exit code 2 — xcodebuild itself failed.
#
# This is what your release checklist calls. Keep it fast (<2 min)
# and deterministic — avoid network, avoid background state.
#
# Before using: replace the <PLACEHOLDERS> with your actual target
# and scheme names. Replace the destination default if your minimum
# OS version is different.

set -euo pipefail

CONFIG="${1:-release}"
case "$CONFIG" in
  release) XCCONFIG="Release" ;;
  debug)   XCCONFIG="Debug"   ;;
  *)
    echo "Unknown config: $CONFIG (expected 'release' or 'debug')" >&2
    exit 2
    ;;
esac

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

# Replace these with your project's values.
PROJECT="<YourProject>.xcodeproj"
SCHEME="<YourScheme>"
TEST_TARGET="<YourTestTarget>"
HARNESS_CLASS="PerformanceHarness"

DESTINATION="${PERF_DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=26.4}"

LOG_FILE="$(mktemp -t perf.XXXXXX).log"
trap 'rm -f "$LOG_FILE"' EXIT

echo "==> perf-check: $XCCONFIG on $DESTINATION"

if ! xcodebuild \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration "$XCCONFIG" \
    -destination "$DESTINATION" \
    test -only-testing:"$TEST_TARGET/$HARNESS_CLASS" \
    > "$LOG_FILE" 2>&1; then
  echo "==> xcodebuild failed. Last 40 lines:" >&2
  tail -40 "$LOG_FILE" >&2
  exit 2
fi

# Parse `measured [...]` lines into a tidy table. Compute the average
# from the full-precision `values: [...]` list (the printed `average:`
# field is rounded to 3 decimals, which masks sub-millisecond numbers).
python3 - <<PY "$LOG_FILE" "$TEST_TARGET" "$HARNESS_CLASS"
import re, sys

log_path, test_target, harness_class = sys.argv[1], sys.argv[2], sys.argv[3]
log = open(log_path).read()
pattern = re.compile(
    rf"Test Case '-\[{re.escape(test_target)}\.{re.escape(harness_class)} (\w+)\]' measured "
    r"\[([^\]]+)\].*?relative standard deviation: ([\d.]+)%.*?values: \[([^\]]+)\]",
    re.DOTALL,
)

rows = []
for m in pattern.finditer(log):
    name, metric, rsd_str, values_str = m.group(1), m.group(2), m.group(3), m.group(4)
    rsd = float(rsd_str)
    values = [float(v) for v in values_str.split(",") if v.strip()]
    if not values:
        continue
    avg = sum(values) / len(values)
    rows.append((name, metric, avg, rsd))

if not rows:
    print(f"No perf measurements captured — check that {harness_class} ran.")
    sys.exit(2)

name_w = max(len(r[0]) for r in rows)
metric_w = max(len(r[1]) for r in rows)
header = f"{'Test':<{name_w}}  {'Metric':<{metric_w}}  {'Avg':>12}  {'RSD':>7}"
print(header)
print("-" * len(header))
for name, metric, avg, rsd in rows:
    if "Memory" in metric:
        pretty = f"{avg/1024:8.2f} MB" if avg >= 1024 else f"{avg:8.2f} kB"
    else:
        if avg >= 0.001:
            pretty = f"{avg*1000:8.2f} ms"
        elif avg >= 1e-6:
            pretty = f"{avg*1_000_000:8.2f} μs"
        else:
            pretty = f"{avg*1_000_000_000:8.0f} ns"
    print(f"{name:<{name_w}}  {metric:<{metric_w}}  {pretty:>12}  {rsd:6.1f}%")
PY

echo
echo "==> Baseline reference: PERF_BASELINE.md"
echo "    Compare the numbers above to the \"$XCCONFIG\" column there."
echo "    A >10% regression on any row is a release gate."
