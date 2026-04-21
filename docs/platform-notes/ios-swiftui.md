# Platform notes — iOS / macOS (SwiftUI + UIKit)

Specifics for applying this kit's prompts to an Apple-platform project.

## Profilers

Use the right Instruments template for the question:

| Question | Instruments template |
|---|---|
| Where is CPU time going? | **Time Profiler** (sample every 1 ms for fine granularity) |
| What's retained in memory? | **Allocations** (mark generations across transitions) |
| Is there a leak? | **Leaks** (runs Allocations + Leaks detector) |
| Why is this view re-rendering? | **SwiftUI** (Xcode 16+, shows View Body Updates / Update Groups lanes) |
| Why is the UI hitching? | **Hangs and Hitches** |

Launch via Product → Profile (⌘I) in Xcode. Always profile a Release
build — Debug numbers lie by 10–40×.

## Benchmark API

`XCTest` has first-class perf measurement via `XCTMetric`:

```swift
func testHotPath() {
    measure(metrics: [XCTClockMetric(), XCTMemoryMetric()]) {
        // deterministic scenario runs here
    }
}
```

Other metrics: `XCTCPUMetric`, `XCTStorageMetric`,
`XCTApplicationLaunchMetric` (host-app launch only).

### Gotcha: the `average:` field is rounded

Xcode's console prints `measured [...] average: 0.001, ...` rounded
to **3 decimals**, which turns every sub-millisecond hot path into
"0.000 ms." Always parse the full-precision `values: [...]` list
that follows instead, and compute the mean yourself. The
`optimization-harness` prompt's `perf-check.sh` template does this.

## Memory budget quick reference

- **Regular app**: varies by device; iPhone 15 grants ~2 GB before
  jetsam. Not usually a design constraint.
- **Keyboard extension**: ~48–60 MB (documented variance across iOS
  versions and Full Access toggling). Target 30 MB peak with
  headroom for easter-egg overlays, cached snapshots, and decoded
  images.
- **Widget / Live Activity**: ~30 MB and ~30 MB respectively.
- **Share / Action extensions**: ~120 MB.

See Apple's [Identifying high-memory use with jetsam event
reports](https://developer.apple.com/documentation/xcode/identifying-high-memory-use-with-jetsam-event-reports)
for the exact limits per extension type.

## SwiftUI pitfalls the harness won't catch

The harness measures CPU + memory but not **body-evaluation counts**.
For that you need the SwiftUI Instruments template (Xcode 16+,
WWDC 2025 session 306). Without it, watch for these patterns in
code review:

- `ObservableObject` with many `@Published` vars and many observer
  views → any change invalidates everyone. Consider splitting into
  smaller objects or migrating to `@Observable` (iOS 17+).
- Expensive work in `body`: `String(localized:)`, `UIFont(name:)`,
  `Color(hex:)`, `JSONDecoder`, `.filter` / `.map` / `.sort` over
  non-trivial collections. Move to `init`, a computed property
  cached elsewhere, or a store.
- Manual `objectWillChange.send()` on a keystroke-hot path — this
  is fine if intentional (e.g. a debug trigger) but catastrophic
  if accidental.

## Build settings that matter for perf

| Setting | Value | Why |
|---|---|---|
| `SWIFT_OPTIMIZATION_LEVEL` | `-O` (Release) or `-Osize` | `-Onone` is the Debug default and is why Debug is 40× slower |
| `SWIFT_COMPILATION_MODE` | `wholemodule` (Release) | `incremental` is the Debug default; cross-file inlining is off |
| `DEAD_CODE_STRIPPING` | `YES` | Trims unused symbols |
| `SWIFT_ENFORCE_EXCLUSIVE_ACCESS` | `off` (Release only) | Debug-only safety check; measurable cost |

## Font / asset bundle reduction

Common oversight on Korean / Japanese / Chinese apps: shipping full
CJK TTFs (~15,000 glyphs) when the app only renders a subset.
`pyftsubset` from the `fonttools` PyPI package trims these by
30–40%. See Tadak's implementation in
[`../../examples/tadak/`](../../examples/tadak/) for a reference
`scripts/subset-fonts.sh`.

For raster assets, let the asset catalog do its job: set images as
**Universal** with proper `1x/2x/3x`, configure ASTC compression for
platforms that support it, and enable **App Thinning** in the
distribution settings.
