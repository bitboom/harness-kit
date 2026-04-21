# Example: Tadak (타닥)

[Tadak](https://apps.apple.com/app/tadak) is a Korean custom-keyboard
iOS app — host app in SwiftUI, four keyboard extensions (English,
Korean QWERTY, Korean 10-key 천지인, Japanese). This is the
first codebase where `harness-kit`'s methodology was applied end-to-
end.

This file is the **evidence log** — concrete before/after numbers and
links to the actual commits that produced them. Prompts in the
[`../../prompts/`](../../prompts/) directory were extracted from
this work after it was shipped.

## Context

- **Platform**: iOS 18+, SwiftUI + UIKit
- **Repo size**: ~15 KLOC Swift across host + 4 extensions + tests
- **Memory constraint**: keyboard extension has a ~48–60 MB jetsam
  ceiling. Real, not theoretical — hitting it kills the keyboard
  mid-typing.
- **Test suite**: 354 XCTest cases before the optimization pass;
  355+ after (new perf-regression tests).

## What ran

1. **Phase 0 — Baseline capture**. 12 initial scenarios covering
   every hot path the codebase exercises under load. Numbers
   captured in release configuration on iPhone 17 Simulator, iOS
   26.4. Wall-clock via `XCTClockMetric`, memory via
   `XCTMemoryMetric`.

2. **Phase 1 — Data-driven fix**. Baselines revealed all CPU paths
   were 2–4 orders of magnitude under budget. **No micro-
   optimization was justified** — this was the explicit finding,
   not a failure. Three new scenarios added to the harness
   instead (easter-egg spam, language-switch storm, snapshot
   apply churn) to cover corners unit tests previously missed.

3. **Phase 2 — Static review**. Scanned for retain cycles, Task
   lifecycle bugs, `@Published` thrash, expensive work in body
   hot paths. One P2 finding (harmless). No P0/P1 issues.

4. **Phase 3 — Top-down pass**. Device matrix on iPad Pro 11 (M5)
   matched iPhone within 0.5 MB. Font bundle subsetting via
   `pyftsubset` trimmed 16 MB off the final .ipa (57 → 41 MB).

5. **Release gate wired in**. `CLAUDE.md`'s release checklist gained
   step 8: run `./scripts/perf-check.sh release`, block on >10%
   regression on any row.

## Concrete numbers

### CPU hot paths (iPhone 17 Simulator, iOS 26.4, Release)

All budgets from the app's own `CLAUDE.md`.

| Scenario | Per-op | Budget | Headroom |
|---|---|---|---|
| KoreanComposer single jamo | 0.15 μs | <1 ms/key | ~6,600× |
| Ten-key cheonjiin vowel composition | 0.18 μs | <1 ms/event | ~5,500× |
| Ten-key consonant multi-tap | 17 ns | <1 ms/event | ~58,000× |
| Layout generation (7 mode/lang combos) | 2.7 μs | <100 μs/call | ~37× |
| Appearance snapshot resolve | 10 μs | <1 ms | ~100× |
| Controller full Korean keystroke | 4.8 μs | <1 ms/key | ~200× |

### Memory stability

4 storm scenarios. Peak RSS stays flat at 24.3–25.9 MB across all
of them. Delta near zero.

| Scenario | Peak RSS | Delta |
|---|---|---|
| Theme switching — 1,400 swaps | 25.05 MB | 0 kB |
| Easter egg spam — 600 triggers | 24.33 MB | ~3 kB |
| Language switching — 1,500 switches | 25.06 MB | ~280 kB¹ |
| Snapshot apply churn — 600 applies | 25.80 MB | ~3 kB |

¹ 37 B / switch — below the font-cache noise floor, not a leak.

### Bundle size

Font subsetting via `pyftsubset`, stripping unused CJK hanja from
NanumMyeongjo Regular + Bold. The font directory is shared across
5 targets (host + 4 extensions) via Xcode's filesystem-synchronized
groups, so each byte saved is amplified 5×.

| Artifact | Before | After | Delta |
|---|---|---|---|
| NanumMyeongjo-Regular.ttf | 3.06 MB | 1.83 MB | −40.1% |
| NanumMyeongjo-Bold.ttf | 3.07 MB | 1.90 MB | −38.3% |
| Each .appex | 10.0 MB | 7.3 MB | −2.7 MB |
| **Total app (Debug)** | **57 MB** | **41 MB** | **−16 MB** |

354 tests (including the existing `UIFont(name:)` registration
check) continue to pass on the subsetted fonts.

## What the prompts produced, verbatim

Artifacts lifted straight out of Tadak and templatized in this kit:

- `scripts/perf-check.sh` → [`templates/ios/scripts/perf-check.sh`](../../templates/ios/scripts/perf-check.sh)
- `PERF_BASELINE.md` → [`templates/ios/PERF_BASELINE.md`](../../templates/ios/PERF_BASELINE.md)
- The release-checklist step 8 amendment to `CLAUDE.md`

## What was deliberately NOT done

Also part of the record. Each was considered and rejected with a
reason:

- **`@Observable` migration** for `KeyboardController`. Baselines
  showed the current manual `objectWillChange.send()` design
  already achieves fine-grained invalidation. The migration's
  blast radius (touches every observer view) isn't justified by
  data.
- **Cold-first-frame measurement**. Needs a real device; simulator
  numbers don't represent jetsam behavior.
- **Extension font de-duplication** via runtime registration from
  the App Group container. Another ~5.7 MB available but
  complexity cost is real. Deferred.

## Commit references

The pass was applied across the following commits in the Tadak
repo (private). Public record lives here for methodology
reproducibility:

- Add performance baseline harness + release gate
- Expand perf harness — easter-egg spam, language switch, snapshot churn
- Document iPad device-matrix coverage + deferred opportunities
- Subset NanumMyeongjo fonts — 16 MB off the .ipa

All commits carry the `≥2×` gate where applicable and reference the
specific scenario in the baseline that each change targeted.
