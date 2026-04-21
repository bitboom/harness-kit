# prompts/

Each file here is a self-contained prompt you can hand to an AI
coding assistant (Claude Code, Cursor, Copilot Workspace, etc.)
running against a target project. The assistant produces concrete
artifacts (tests, scripts, checklist amendments) committed back to
the target repo.

Prompts are written to be **copy-paste runnable** — no imports from
siblings, no hidden prerequisites beyond the target project being a
real repo with file-edit + shell tools available.

## Index

| Prompt | Summary |
|---|---|
| [`optimization-harness.md`](optimization-harness.md) | Builds a performance baseline suite + release-gate script that blocks commits on >10% regressions. Measurement-first; no micro-optimization without data. |

## Writing a new prompt

Conventions all prompts here follow:

1. **Self-contained.** A reader should not need to click through to
   another prompt or doc in this repo. If a rule is shared, restate
   it; if a template is shared, link to `templates/` and quote the
   key parts.
2. **Deliverables listed up front.** First section of every prompt
   enumerates the files / artifacts the assistant must produce.
3. **Operating principles re-stated.** Reference the five rules from
   [`../docs/methodology.md`](../docs/methodology.md) by name, but
   restate them in the prompt so the assistant doesn't have to fetch
   another file.
4. **Platform pointers at the end.** Last section maps the prompt's
   abstract concepts (benchmark, profiler, memory metric) to concrete
   tools on each major platform. See
   [`../docs/platform-notes/`](../docs/platform-notes/) for deeper
   per-platform guides.
5. **Output template at the very end.** Tell the assistant exactly
   what shape of summary to produce when it's done. Keeps the UX
   consistent across harnesses.
