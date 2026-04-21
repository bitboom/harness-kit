# harness-kit

Reusable prompts that turn an AI assistant into a release-gate
engineer. Each prompt, when handed to Claude / GPT / etc. on a
target project, produces a durable **harness** — a measurement-
driven contract that catches regressions at release time instead
of in production.

> **Current state**: prompts are platform-agnostic; shipped examples
> and templates are iOS-heavy because that's where this methodology
> was forged. Android / web / server examples land as the author
> applies the same approach to those stacks.
>
> **현재 상태**: 프롬프트는 플랫폼 중립으로 작성되어 있지만, 제공되는
> 예제와 템플릿은 이 방법론이 실제로 태어난 iOS 쪽에 치우쳐 있다.
> Android / 웹 / 서버 예제는 저자가 해당 스택에 동일 방법론을
> 적용하면서 추가된다.

---

## English

### Why

"Feels faster" isn't a release gate. "Looks fine" isn't a bug fix.
The prompts in this repo encode one idea repeatedly:
**ship with a test that would have caught the bug you just fixed.**

Battle-tested on [Tadak](https://apps.apple.com/app/tadak), a Korean
custom-keyboard iOS app. Each harness here reduced a real incident or
shipping risk. See [`examples/tadak/`](examples/tadak/) for numbers
and commit links.

### Available harnesses

| Prompt | What it produces | When to run |
|---|---|---|
| [`optimization-harness`](prompts/optimization-harness.md) | `PERF_BASELINE.md` + benchmark suite + `perf-check.sh` + release-checklist hook | Before optimizing anything. Harness first, optimization second. |
| _more coming_ | bug-fix harness, code-review harness, release checklist | — |

### How to use

1. Pick the prompt that matches your task.
2. Hand it verbatim to an AI assistant running in your target
   project's repo root (Claude Code, Cursor, Copilot Workspace,
   any tool with file-edit + shell access).
3. The assistant produces concrete artifacts (harness script, test
   file, baseline doc, checklist amendment) committed to the
   target repo.
4. Run the produced artifact. It's now the release gate.

Prompts assume the assistant has `Read`, `Edit`, `Write`, `Bash`,
`Grep` tools — the standard set across mainstream coding agents.

### Methodology

Every prompt follows the same five rules, expanded in
[`docs/methodology.md`](docs/methodology.md):

1. **Measure before you touch code.** Vibes aren't a metric.
2. **Gate every fix on a ≥2× improvement** on the targeted metric. No 2×, no commit.
3. **Root-cause, not symptom.** Tests encode the violated invariant, not the crash message.
4. **Debug vs Release diverge 10–40×.** Never gate on Debug numbers.
5. **The harness is the durable value.** Code churns; regression tests are forever.

### Platform support

Prompts are written against common engineering concepts and include
profiler-mapping notes for:

- iOS / macOS (SwiftUI, UIKit, XCTMetric, Instruments) — [notes](docs/platform-notes/ios-swiftui.md)
- Android (Jetpack Compose, macrobenchmark, Baseline Profiles) — _planned_
- Web (Chrome DevTools, Lighthouse, web-vitals) — _planned_
- Node / server (clinic.js, 0x, pprof) — _planned_
- Go (pprof, benchstat) — _planned_
- Rust (criterion, cargo flamegraph, dhat-heap) — _planned_

### Contributing

New harness? Add a prompt to [`prompts/`](prompts/), a template to
[`templates/<platform>/`](templates/) if non-trivial, and a
real-world application to [`examples/`](examples/). Every prompt
must be **self-contained** — readers should copy-paste without
pulling from siblings.

### License

MIT. See [LICENSE](LICENSE).

---

## 한국어

### 왜 만들었는가

"빨라진 느낌"은 릴리즈 게이트가 아니고, "문제없어 보임"은 버그 수정이
아니다. 이 repo의 프롬프트들은 모두 한 가지 원칙을 반복 인코딩한다:
**방금 고친 버그를 잡아낼 테스트와 함께 배포하라.**

실전 검증은 iOS 커스텀 키보드 앱
[Tadak (타닥)](https://apps.apple.com/app/tadak)에서 이루어졌다. 각 harness는
실제 incident 또는 배포 리스크를 줄였다. 구체 수치와 커밋 링크는
[`examples/tadak/`](examples/tadak/) 참조.

### 사용 가능한 harness

| 프롬프트 | 생성물 | 실행 시점 |
|---|---|---|
| [`optimization-harness`](prompts/optimization-harness.md) | `PERF_BASELINE.md` + 벤치마크 스위트 + `perf-check.sh` + 릴리즈 체크리스트 훅 | 최적화를 시작하기 **전**. harness 먼저, 최적화 나중. |
| _추가 예정_ | bug-fix harness, code-review harness, release checklist | — |

### 사용법

1. 작업에 맞는 프롬프트를 고른다.
2. 대상 프로젝트의 repo 루트에서 실행 중인 AI 어시스턴트에 그대로
   붙여넣는다 (Claude Code, Cursor, Copilot Workspace 등 파일 편집 +
   셸 접근 가능한 도구).
3. 어시스턴트가 구체적 산출물(harness 스크립트, 테스트 파일,
   베이스라인 문서, 체크리스트 수정)을 대상 repo에 커밋한다.
4. 산출물을 실행한다. 그게 곧 릴리즈 게이트다.

프롬프트는 어시스턴트가 `Read`, `Edit`, `Write`, `Bash`, `Grep`
도구를 가진다고 가정 — 주요 코딩 에이전트들의 표준 set.

### 방법론

모든 프롬프트가 공유하는 다섯 가지 규칙 — 자세한 내용은
[`docs/methodology.md`](docs/methodology.md):

1. **코드 건드리기 전에 측정하라.** 느낌은 지표가 아니다.
2. **모든 수정은 ≥2× 개선을 입증해야 커밋된다.** 2배 안 나오면 revert.
3. **증상이 아닌 근본 원인.** 테스트는 크래시 메시지가 아니라 위반된 불변식을 인코딩한다.
4. **Debug와 Release는 10–40× 차이난다.** Debug 숫자로 릴리즈 게이트 걸지 말 것.
5. **harness 자체가 지속적 가치다.** 코드는 썩지만 회귀 테스트는 영원하다.

### 플랫폼 지원

프롬프트는 공통 엔지니어링 개념으로 작성되어 있으며, 플랫폼별
프로파일러 매핑 노트를 포함한다:

- iOS / macOS (SwiftUI, UIKit, XCTMetric, Instruments) — [노트](docs/platform-notes/ios-swiftui.md)
- Android (Jetpack Compose, macrobenchmark, Baseline Profiles) — _계획 중_
- Web (Chrome DevTools, Lighthouse, web-vitals) — _계획 중_
- Node / 서버 (clinic.js, 0x, pprof) — _계획 중_
- Go (pprof, benchstat) — _계획 중_
- Rust (criterion, cargo flamegraph, dhat-heap) — _계획 중_

### 기여 가이드

새 harness를 추가하려면:

1. [`prompts/`](prompts/)에 프롬프트 추가
2. 비사소한 산출물 템플릿이면 [`templates/<platform>/`](templates/)에 추가
3. [`examples/`](examples/)에 실세계 적용 사례 인용

모든 프롬프트는 **자체 완결**되어야 한다 — 독자가 형제 프롬프트를
참조하지 않고 복사-붙여넣기로 바로 쓸 수 있어야 한다.

### 라이선스

MIT. [LICENSE](LICENSE) 참조.
