---
id: "AI-058-model-rotation"
type: spec
status: verifying # draft | implementing | verifying | archived
created: "2026-12-23"
issue: "mlorentedev/dotfiles#3629"   # repo#NNN — GitHub issue / Project item that tracks this spec
tags: [spec, proposal]
template_version: "1.0"
owner: manu
wip_override: "qwen3.6 retired upstream 2026-12-23 (breaks PR-Agent weak model + 6 routing sites); urgent rotation (11 active, limit 10, 2026-12-23)"
---

# AI-058-model-rotation

> **Naming**: file lives at `<repo>/specs/AI-058-model-rotation/proposal.md`. `AI-058-model-rotation` is `AREA-NNN-slug`.

## Why

The NaN community provider retired `qwen3.6` from `api.nan.builders` on 2026-12-23 — requests to the old id now answer HTTP 400 (the daily model canary filed #3629 on exactly this). That one id is bound in six routing sites: the dispatch map's low tier / concurrency / chain, PR-Agent's `model_weak`, opencode's title `small_model`, and the `qq` quick-question wrapper across zsh/bash/PowerShell — so every PR review's weak-model call and every `qq` alias fail today. In the same pass, two stale/blocked ids need fixing: `tiers.top.gemini` points at `gemini-4-argon-high` (now Enterprise-only, unusable on Pro/Ultra), and `tiers.mid.opencode` names `qwen3.6-plus`, an id NaN never served (opencode's real default is `glm5.3-flash`).

## What

- Every consumer of `qwen3.6` routes to `qwen4-35b-a3b` — 262K context, image input, and (with a subscription) billed from the membership like `gemma4`, so the "no credits for daily/title/weak-model traffic" property is preserved.
- `tiers.mid.opencode` resolves to `glm5.3-flash` (opencode's actual default) instead of the phantom `qwen3.6-plus`.
- `tiers.top.gemini` resolves to `gemini-4-neon-xhigh`, the Pro/Ultra flagship (Neon), replacing the Enterprise-only Argon.
- `dotf harness resolve-tier` and `dotf doctor` report these new ids, and the daily NaN canary answers green (closing #3629).

## Out of scope

Things this PR explicitly does NOT include. Forces a sharp boundary and prevents scope creep.

- Full refresh of `ai/nan/README.md`'s model catalog (new upstream models hy4-flash, glm5.4, qwen4-max, gpt-6.1-*, claude-*-5-5, etc.) — filed as follow-up ticket.
- Admitting any new model to `harness/reviewer-pool.json` (deepseek-v4-pro, glm5.4, qwen4-max, gemini-4-neon) — each requires the planted-defect bar, out of scope here.
- Benchmark scripts `scripts/nan-bench.sh`, `nan-debug.sh`, `nan-quality-bench.sh` still name `qwen3.6` — filed as follow-up ticket (they are manual dev tools, not routing).
- BREAKING version bumps (Node 24→26, Helm 3→4, kubectl, golangci-lint-action v9→v10, PR-Agent v0.48→v0.51, ts-bridge 1.20→2.0) — separate owner decisions.

## Risks / open questions

Failure modes, dependencies, and unknowns to clarify before implementation. If any item here is unresolved, do not move to `tasks.md` yet.

- **qwen4-35b-a3b concurrency bucket** — NaN docs publish no explicit per-model concurrency for it. Resolved: keep `5`, the same bucket as `gemma4` (the other no-credit membership model), rather than invent a number.
- **Neon effort level** — `xhigh` (Neon's headline "Extra" level) vs `high` (the exact parallel of the old `argon-high`). Resolved: `xhigh`, per the upstream recommendation; trivially switchable to `high` if the owner prefers the parallel.
- **`ai/pi/settings.json` `enabledModels`** is a picker catalog, not a declared routing pin (per `model-pins.json`), so the canary's "Bound in" column omits it. Resolved: update it anyway — a dead id in the picker is a live 400 for anyone who selects it.
- **`qwen3.6-plus` scope** — a pre-existing stale id, not caused by the retirement. Resolved: fix in this PR because it sits in the same registry being edited and the fix is one key + one test expectation; the owner can split it out if they disagree.

## Acceptance criteria

Observable outcomes. Each must be testable.

- [ ] AC1 — No `qwen3.6` id remains in any live routing/config file; `grep` over the bound surfaces returns only archived specs and historical prose (see `features.json` for the exact command).
- [ ] AC2 — `qwen4-35b-a3b` is present in the map's `model_concurrency`, `tiers.low.nan`, and `chains.low`, and in every file that previously bound `qwen3.6`.
- [ ] AC3 — `dotf harness resolve-tier mid --harness opencode --repo-root .` prints `glm5.3-flash`.
- [ ] AC4 — The map's `tiers.top.gemini` is `gemini-4-neon-xhigh` and no `gemini-4-argon-high` remains.
- [ ] AC5 — `go test ./...` in `cli/` passes (including the updated `resolve-tier` expectation).
- [ ] AC6 — `dotf doctor` reports no model-pin / model-limit / agent-tier drift.
- [ ] AC7 — `dotf secrets run --only NAN_API_KEY -- dotf harness canary` answers green for every bound model (which also auto-closes #3629).

## References

- Bitácora board: `mlorentedev/dotfiles#3629` (NaN model canary: a bound model is not answering)
- Upstream retirement notice: https://nan.builders/docs/models ("`qwen3.6` was retired from `api.nan.builders` on December 23, 2026. Use `qwen4-35b-a3b`")
- Gemini plan matrix: https://antigravity.google/docs/models.md (Argon = Enterprise-only; Neon = Pro/Ultra flagship, `xhigh`)
- Registry rationale: `harness/model-map.json` `$comment`, `harness/model-pins.json` `$comment`
