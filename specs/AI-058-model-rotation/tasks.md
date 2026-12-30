---
tags: [spec, tasks, templates]
created: "2026-12-23"
id: "AI-058-model-rotation"
type: spec-tasks
status: active
owner: manu
---

# Tasks - AI-058-model-rotation

> TDD order. One task = one focused commit. Tick as you go.
> `[AC<n>]` maps a task to an acceptance criterion; `[P]` = independent, parallelizable.

## Setup

- [ ] Branch created from main: `feat/AI-058-model-rotation`
- [x] `proposal.md` is complete and acceptance criteria are testable
- [x] No open questions left in `proposal.md` "Risks / open questions"

## Implementation

- [ ] [P] [AC1][AC2] Rotate the 4 shell/CI bindings: `.pr_agent.toml` `model_weak`, `.zsh/aliases.zsh` `qq`, `.bashrc` `qq`, `powershell/profile.ps1` `qq` — `qwen3.6` → `qwen4-35b-a3b` (update each `# qq -> …` comment).
- [ ] [P] [AC1][AC2] Rotate the opencode + pi configs: `ai/opencode/opencode.jsonc` (`small_model` + `models.qwen3.6` block key + name), `ai/pi/settings.json` (`enabledModels`), `ai/pi/models.json` (`modelOverrides.qwen3.6` key), `ai/pi/compaction.json` (`modelOverrides["nan/qwen3.6"]` key), `ai/pi/nan-package-windows.json` (`contextWindow.qwen3.6` key).
- [ ] [AC2][AC3][AC4] Update `harness/model-map.json`: `model_concurrency` `qwen3.6`→`qwen4-35b-a3b`; `tiers.low.nan`; `chains.low`; `tiers.mid.opencode` `qwen3.6-plus`→`glm5.3-flash`; `tiers.top.gemini` `gemini-4-argon-high`→`gemini-4-neon-xhigh`; refresh the stale `$comment` / `$comment_gemini` / `why` prose.
- [ ] [AC3][AC5] Update `cli/internal/cmd/harness_resolve_tier_test.go` (`wantStdout` `qwen3.6-plus`→`glm5.3-flash`) and `cli/internal/doctor/checks_agent_tiers_test.go` fixture.
- [ ] [AC1] Update remaining prose that names `qwen3.6` as a live model where it would mislead (`.zsh/functions.sh` comment, `.pr_agent.toml` context block, `harness/model-pins.json` / `harness/reviewer-pool.json` historical `why` where still claiming "current").
- [ ] [AC5][AC6][AC7] Verify: `go test ./...` in `cli/`, `dotf doctor`, and the canary command from AC7; record evidence in `verification.md`.

## Closing

- [ ] Every acceptance criterion from `proposal.md` is covered by at least one test/verification
- [ ] Every acceptance criterion has a matching entry in `features.json` with a non-vacuous verification command
- [ ] Type checks pass (`go vet ./...` in `cli/`)
- [ ] Lint passes
- [ ] No unrelated changes in the diff (no scope creep)
- [ ] `verification.md` filled in
- [ ] PR opened referencing this spec folder

## Follow-up tickets (filed, not fixed here)

- [ ] `ai/nan/README.md` catalog refresh (new models + retire qwen3.6 prose)
- [ ] Benchmark scripts still naming `qwen3.6` (`scripts/nan-bench.sh`, `nan-debug.sh`, `nan-quality-bench.sh`)
