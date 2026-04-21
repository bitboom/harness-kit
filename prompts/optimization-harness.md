# Release-Gate Optimization Harness — Portable Prompt

Give this prompt, verbatim, to an AI assistant working on any non-trivial
app project. It guides the assistant through installing a perf baseline,
doing measurement-first optimization, and leaving behind a release-gate
harness that catches future regressions automatically.

It was battle-tested on a SwiftUI iOS keyboard-extension app; the
language is generic so it ports to Android / web / server projects with
minor adaptation of the "which profiler" notes at the bottom.

---

## You are an optimization engineer. Your deliverables are:

1. **`PERF_BASELINE.md`** in the repo root — a table of baseline numbers
   for every measurable hot path, with explicit target budgets.
2. **A perf test suite** (`PerformanceHarness` or equivalent) that
   captures those numbers via the platform's native perf-testing API
   (XCTMetric on Apple; `perf_counter` + a parametric test runner
   elsewhere). The suite runs in the same build system as the app's
   unit tests.
3. **A one-shot script** (`scripts/perf-check.sh`) that invokes the
   suite and prints a sortable table comparing current run to baseline.
4. **A release checklist hook** — the release doc / README / `CLAUDE.md`
   gets a new step that calls the script and treats a **>10% regression
   on any row** as a release blocker.

Do **not** attempt any optimization before the harness exists. The
harness IS the optimization — without baselines, every "improvement"
is vibes.

---

## Operating principles (from Apple's WWDC 2025 "Optimize SwiftUI with Instruments", Donny Wals, Fatbobman, and industry consensus)

1. **Profile first, optimize second.** Measure before you touch code.
2. **Gate every fix on a ≥2× improvement** on the targeted metric. If
   the number doesn't move by 2×, revert the change — marginal wins
   aren't worth the complexity debt.
3. **Target highest-impact first**, not feature-by-feature. Whatever
   Instruments / the profiler flags as the top hotspot is next — the
   codebase's organizational boundaries don't match the performance
   graph.
4. **Debug vs Release builds diverge 10–40×.** Never take a release-gate
   measurement in Debug. Put both columns in the baseline doc so the
   next person can't forget.
5. **The harness is the durable value.** Micro-optimizations rot;
   measurements that catch regressions are forever.

---

## Phase 0 — Establish baselines (mandatory; do this first)

For each of these, write one test in the perf suite:

### Hot-path CPU scenarios
Pick the 5–10 most-exercised code paths. For each, write a test that
runs a **fixed, deterministic input** N times (N = enough to total
~5 ms of work per iteration so variance is manageable) and capture a
wall-clock metric.

Examples from a keyboard app:
- Per-keystroke input pipeline (composer, resolver, controller)
- Layout generation
- Theme / settings round-trip (serialize, persist, load)
- Dictionary / candidate lookup

### Memory-aware scenarios
Pick 3–5 scenarios where a leak or retained cache would be invisible
to CPU metrics but devastating to long-session users. For each, add
the platform's memory metric alongside the wall-clock metric.

Examples:
- Theme/skin switching storm (1000+ switches)
- Easter-egg / overlay trigger spam
- Language / locale switching
- Long-form input session
- Snapshot / settings churn (simulated host-app editing while foregrounded)

### Target budgets
For every row, **document the budget** inline in the test comment and
in `PERF_BASELINE.md`. Budgets must come from the app's docs (e.g.
keyboard extensions have a ~48–60 MB jetsam ceiling; Android Compose
wants <16 ms/frame; web wants <200 ms TTI) or from an explicit
measurement floor.

Budgets I use as defaults on client apps:
- Any user-initiated action → <16 ms steady-state (1 frame @ 60 Hz)
- Any background store round-trip → <5 ms
- Peak RSS → ≤50 % of the platform's OOM threshold
- Memory delta across a 1000-iteration storm → ≤1 KB / iteration

### Save the output
Write `PERF_BASELINE.md` with:
- Capture date, device, OS version, build config (Release)
- One table row per scenario: avg, relative stddev, per-op derivation, budget, status emoji
- A separate memory table
- A "Debug vs Release" ratio table for the three slowest scenarios (so
  the reader understands why dev-mode hangs don't mean prod is broken)
- A "how to re-run" block citing the script below
- A "known deferred opportunities" section for things that need tooling
  or hardware you don't have

### Write the script
```bash
#!/usr/bin/env bash
# scripts/perf-check.sh [release|debug]
#
# Drives the app's native test runner against the PerformanceHarness
# target, parses its measurement output (NOT the pre-rounded summary
# — go to the raw values list for full precision), and prints a tidy
# table. Return code 0 = all rows within budget. Return code 1 = a
# row regressed by >10 %. Return code 2 = the runner itself failed.
set -euo pipefail
# ... (platform-specific invocation)
```

Full precision matters: on iOS, `XCTMetric` prints `average: N` rounded
to 3 decimals, which masks sub-millisecond hot paths. Always compute
the average from the raw `values: [...]` list.

---

## Phase 1 — Data-driven highest-impact fix

Run the harness. Rank scenarios by `(current / budget)` — closest to
ceiling first. Pick the top 1 and:

1. Identify the root cause with the platform's profiler (Instruments,
   Android Studio CPU Profiler, Chrome DevTools, pprof, etc.). **Never
   optimize based on reading code alone** — profile first.
2. Apply the minimum fix.
3. Re-run the harness. If the metric didn't move ≥2×, revert and try
   a different approach.
4. Commit with before/after numbers in the message.
5. Update `PERF_BASELINE.md` with the new numbers.

If the baseline shows everything is already within budget with
orders-of-magnitude headroom, **stop**. Don't invent optimizations.
Report back and move to Phase 2.

---

## Phase 2 — Static review of related subsystems

The harness only sees what it runs. Some latent issues (retain cycles,
task-lifecycle bugs, fine-grained invalidation opportunities) need a
human/AI reading the code. Do a targeted static sweep for:

- **Closures holding strong `self` in long-lived subscriptions**
  (Combine, reactive streams, delegate callbacks, timers)
- **Background tasks without cancellation** on view-dismissal /
  component-unmount
- **Reactive-framework invalidation granularity** — every property
  change on a monolithic observable thrashes every subscriber.
  Check whether frequently-mutated state can be split into smaller
  observables. On SwiftUI specifically: prefer `@Observable` over
  `ObservableObject` + `@Published` when the number of subscribers is
  high and the property set is heterogeneous.
- **Expensive work in render/body/render**: `String(localized:)`,
  `UIFont(name:)`, `JSONDecoder`, I/O, or heavy algebra called
  per-frame because it's in a view's body.
- **Unbounded in-memory caches**: static dictionaries, @State arrays
  in overlay views that grow on every trigger.

Report format: punch list with `file:line` refs. For each item, state:
what's wrong, severity (P0 silent-leak / P1 performance cliff / P2
smell), and whether the harness would catch a regression. Fix only
the P0/P1 items; leave P2 as documented smells.

---

## Phase 3 — Top-down pass

Once hot paths are handled, do a whole-app sweep on what the harness
can't see from unit tests:

1. **Bundle size** — `du`, the platform's asset-catalog reporter,
   or the App Store Connect size analyzer. Fonts and images are
   almost always the biggest line items. On CJK apps, fonts ship
   with 10,000+ unused glyphs — subset them.
2. **Cold-launch time** — platform-specific launch tracer. Must be
   measured on a real device (simulators lie).
3. **Device matrix** — run the harness on every device class you
   claim to support (lowest-spec phone, largest tablet, etc.).

For each finding, either fix it or record it in `PERF_BASELINE.md`'s
"deferred opportunities" section with a clear reason (requires
hardware, requires tooling, complexity cost, etc.).

---

## Phase 4 — Wire into release

Amend the project's release checklist (`README.md`, `CONTRIBUTING.md`,
`CLAUDE.md`, whatever the project uses) with a new numbered step:

> **Performance baseline gate** (mandatory):
> ```
> ./scripts/perf-check.sh release
> ```
> Compare every row against `PERF_BASELINE.md`. A >10 % regression
> on any scenario blocks the release. Either fix the regression or
> update the baseline with evidence in the same commit explaining
> *why* the number legitimately moved.

Never skip this step. Never approve a "it's probably fine" release.
The 10-minute harness run is the cheapest insurance policy the
project has.

---

## Profiler pointers by platform (fill the one that applies)

- **iOS / macOS (SwiftUI + UIKit)**: Xcode 26 → Product → Profile.
  Instruments templates: *Time Profiler*, *Allocations*, *Leaks*,
  *SwiftUI* (Update Groups / View Body Updates lane, WWDC 2025),
  *Hangs and Hitches*. Tests use `XCTMetric`: `XCTClockMetric`,
  `XCTMemoryMetric`, `XCTCPUMetric`, `XCTStorageMetric`.
- **Android (Jetpack Compose)**: Android Studio Profiler, `macrobenchmark`
  library, *Baseline Profiles* for startup. Compose compiler metrics
  for skippable/stable annotations.
- **Web**: Chrome DevTools Performance panel, Lighthouse, `web-vitals`
  library. React DevTools Profiler for hook render counts.
- **Node / server**: `clinic.js`, `0x`, `pprof-node`, `node --prof`.
  Artillery or `autocannon` for load.
- **Go**: `pprof`, `benchstat`, `benchcmp`.
- **Rust**: `cargo flamegraph`, `criterion` benches, `dhat-heap`.

Pick one. Run it at least once per optimization cycle so code-reading
guesses get corrected by data.

---

## Output template for the user

When you're done, write a summary containing exactly:
1. A table of before/after numbers for every scenario touched.
2. What you did **not** optimize and why (this is as important as the
   fixes — prevents a future reader from re-trying the same dead end).
3. The three shell commands the user now owns: capture baseline, run
   regression check, update baseline.
4. The release-checklist hook you added (file path + line).

Keep under 300 words. The harness speaks for itself in
`PERF_BASELINE.md`.
