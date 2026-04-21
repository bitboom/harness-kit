# Performance Baseline — `<APP_NAME>` `<VERSION>`

**Captured**: `<YYYY-MM-DD>`
**Device**: `<e.g. iPhone 17 Simulator, iOS 26.4>`
**Build**: Release (`-configuration Release`)
**Suite**: `<TestTargetName>/PerformanceHarness`

Each row is a scenario pinned in `<TestTargetName>/PerformanceHarness.swift`.
"Avg" = wall-clock `XCTClockMetric` average across iterations. "Per-op"
is derived from the operation count inside the `measure { }` block.

Replace every `<placeholder>` below with your actual value. Delete
rows that don't apply to your app, add rows for hot paths specific
to your codebase.

## Hot paths (CPU)

| Scenario | Avg | RSD | Per-op | Budget | Status |
|---|---|---|---|---|---|
| `<ScenarioName>` | `<N ms>` | `<N%>` | `<N μs>` | `<N ms/op>` | ✅ / ⚠️ / ❌ |

## Memory

| Scenario | Peak RSS | Delta | Budget | Status |
|---|---|---|---|---|
| `<ScenarioName>` | `<N MB>` | `<N kB>` | `<N MB>` | ✅ / ⚠️ / ❌ |

`Delta` is the `XCTMemoryMetric()` `Memory Physical` value —
cumulative growth across the measured iterations. A healthy scenario
shows near-zero delta with low variance.

## Debug vs Release — the 10–40× gap

The same suite in Debug is typically 10–40× slower. Always take
release-gate measurements with `-configuration Release`.

| Scenario | Debug | Release | Ratio |
|---|---|---|---|
| `<ScenarioName>` | `<N ms>` | `<N ms>` | `<N×>` |

## Device matrix

Baselines captured on `<primary device>`. Harness also validated on
`<secondary device>`. CI should run both.

```bash
# Primary
./scripts/perf-check.sh release

# Secondary (iPad example)
PERF_DESTINATION='platform=iOS Simulator,name=iPad Pro 11-inch (M5),OS=26.4' \
  ./scripts/perf-check.sh release
```

## Known deferred opportunities (not blockers)

Things considered and not priced in against the current targets.
Each needs either tooling, hardware, or complexity trade-off we
chose not to take on. Record the reason here so future readers
don't re-try the same dead end.

1. **`<Optimization name>`** — `<estimated savings>`. `<Why deferred>`.

## How to re-run

```bash
# Full baseline (Release, required for release gate)
./scripts/perf-check.sh release

# Quick Debug run (day-to-day, diagnostic only)
./scripts/perf-check.sh debug
```

Any >10% regression vs the numbers above warrants a fix or an
explicit baseline update in the same commit.
