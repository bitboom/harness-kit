# Methodology — the five rules

Every prompt in [`../prompts/`](../prompts/) follows these five rules.
They come from Apple's WWDC 2025 performance guidance, Donny Wals and
Fatbobman on SwiftUI, the industry consensus around benchmark-driven
optimization (benchstat, criterion, web-vitals), and 20+ years of
"profile first" wisdom from systems engineering.

The rules are deliberately short. They exist to be re-read at the
start of every optimization session — not to be impressive.

## 1. Measure before you touch code

Vibes aren't a metric. "It feels slow" is a hypothesis, not a
finding. Before touching any code marked for optimization, produce
at least one reproducible number: wall-clock, memory, frame drop
count, request-per-second — whatever matches the symptom.

The number must come from a **fixed, deterministic scenario** — same
inputs every time. If the scenario varies, the number doesn't.

## 2. Gate every fix on a ≥2× improvement

Micro-optimizations rot the codebase faster than they help users.
Before merging any change that claims performance benefit, show a
before/after number on the targeted metric. If the ratio isn't
≥2×, **revert**. The complexity the change adds will outlast the
marginal win.

There's one principled exception: changes that close a security /
correctness hole don't need to be fast. They need to be correct.
But those aren't "optimizations" and shouldn't borrow this rule's
justification.

## 3. Root-cause, not symptom

When a bug ships, the test layer missed it. Fixing the bug without
fixing the test layer means the same class of bug will ship again.
Every bug fix must include a test that:

- **Fails on the pre-fix code** (verify this by reverting the fix
  locally or mentally replaying the test against the old source).
- **Passes on the post-fix code.**
- **Encodes the invariant that was violated**, not the exact crash
  message or UI symptom. A test asserting "the string no longer
  contains '%@%@'" is symptomatic; a test asserting "every enum
  case produces a non-empty display name" is structural.

When the symptom is one case of a category (e.g. "shift breaks key
ID stability"), the test must cover the whole category, not just
the reported case.

## 4. Debug vs Release diverge 10–40×

Development builds lie. iOS Debug is typically 10–40× slower than
Release on the same machine because of unoptimized Swift, retained
assertions, disabled whole-module optimization, and debug symbols.
Same gap exists on Android (`debuggable=true`), web (unminified),
and Node (`--inspect`).

Release-gate measurements run on **release builds**. Never shortcut.
When you record a baseline, record both columns — the Debug number
is useful for "did this get dramatically worse in dev mode?" but
it is NOT the number you gate on.

## 5. The harness is the durable value

The specific optimization you're about to apply is probably wrong
about something. It will get replaced, reverted, obviated by a
platform change, or simply misunderstood in two years. What
outlasts all of that is **the scenario and the number**: "when
X happens, Y must be ≤ Z."

That's the harness. Code churns; regression tests with concrete
thresholds are forever.

---

## Why these five and not more

Each rule exists because violating it produces a specific failure
mode visible in real codebases:

| Rule | What you get by skipping it |
|---|---|
| Measure first | "Optimization" PRs that regress the metric |
| ≥2× gate | Codebase bloat with no user impact |
| Root-cause test | Same bug shipping twice |
| Debug vs Release | False alarms blocking release trains |
| Harness durability | Knowledge loss on every team turnover |

More rules would dilute. These five, applied consistently, catch the
overwhelming majority of shipping-discipline failures.
