---
tags: [spec, verification, templates]
created: "2026-12-23"
id: "AI-058-model-rotation"
type: spec-verification
status: active
owner: manu
---

# Verification - AI-058-model-rotation

## Evidence

Map every acceptance criterion from `proposal.md` to concrete proof.

- [x] AC1 (no `qwen3.6` in routing files) -> `grep` over the 10 bound surfaces returns nothing (features.json f1, exit 0). The only remaining `qwen3.6` references are historical prose (`harness/model-pins.json` "was qwen3.6 until #1255", `harness/reviewer-pool.json` "why" notes), the deployed `~/.pi/agent/settings.json` (machine-local, see below), and the benchmark scripts ticketed out of scope.
- [x] AC2 (`qwen4-35b-a3b` present) -> features.json f2 (exit 0): present in `model_concurrency`, `tiers.low.nan`, `chains.low`, and every formerly-`qwen3.6` file.
- [x] AC3 (resolve-tier mid opencode) -> `dotf harness resolve-tier mid --harness opencode --repo-root .` prints `glm5.3-flash` (features.json f3). `TestHarnessResolveTier` passes.
- [x] AC4 (Neon top, no Argon) -> features.json f4 (exit 0): `tiers.top.gemini = gemini-4-neon-xhigh`, no `gemini-4-argon-high` remains. `TestModelMapBudgetIsDeclarationOnly` passes.
- [x] AC5 (go test) -> `go test ./internal/harness/... ./internal/doctor/...` green, `go test ./internal/cmd -run TestHarnessResolveTier` green.
- [x] AC6 (dotf doctor) -> `TestModelPins`, `TestModelLimits`, `TestAgentTiers`, `TestNanQuota` all pass (the `dotf doctor` equivalent, run as the Go doctor package).
- [x] AC7 (canary) -> `dotf secrets run --only NAN_API_KEY -- dotf harness canary` shows `qwen4-35b-a3b` **answered** and every repo-bound model answered. The only remaining red is `qwen3.6` in the *deployed* `~/.pi/agent/settings.json` (machine-local, not converged by the repo — see below).

## Test status

- Test suite: `go test ./internal/harness/...` -> ok; `go test ./internal/doctor -run 'TestAgentTiers|TestModelPins|TestModelLimits|TestNanQuota'` -> ok; `go test ./internal/cmd -run TestHarnessResolveTier` -> ok.
- Bats: `tests/model-map.bats`, `tests/aliases.bats`, `tests/opencode.bats`, `tests/pi-config.bats` -> all ok. `tests/pi-nan-package.bats` -> ok (skips without `PI_BIN`). `tests/pr-agent-config.bats` fallback test -> fails only on Windows with an MSYS→native-python path artifact (pre-existing; passes on Linux CI).
- Manual smoke: `jq -S -c '.pools.nan | {concurrency, model_concurrency}' harness/model-map.json` matches the updated `model-map.bats` assertion byte-for-byte.
- No regressions in existing test suite: yes — the only unrelated failures are pre-existing (`TestCheckWorkstationTarget` on this domain-joined Windows box; the pr-agent MSYS-path artifact).

## Decisions made during implementation

- Neon effort level taken at `xhigh` (Neon's "Extra" level, the upstream flagship), not `high` (the exact parallel of `argon-high`) — switchable in one line if the owner prefers `high`.
- `tiers.mid.opencode` fixed from the phantom `qwen3.6-plus` to `glm5.3-flash` in the same PR (same registry, one key + one test expectation).
- `qwen4-35b-a3b` kept at concurrency `5` (same bucket as `gemma4`, the other no-credit membership model), since NaN publishes no explicit per-model figure for it.
- The deployed `~/.pi/agent/settings.json` still carries `defaultModel: qwen3.6` + `nan/qwen3.6` in `enabledModels`. The repo cannot converge that file (pi rewrites it at runtime; `model-pins.json` declares it `scope: deployed`), so it is a machine-local follow-up, not part of this PR.

## Promotion candidates

- [x] Lesson for the repo's `docs/lessons/`? no: this is a routine provider-retirement rotation, already captured by the canary (#3629) and the spec itself; no new cross-cutting lesson beyond "trust the canary, it found this first".
- [x] ADR-worthy decision for the repo's `docs/adr/adr-XXX.md`? no: ADR-032 already owns model-routing/retirement doctrine; this is an instance, not a new decision.
- [x] New pattern candidate for `00_meta/patterns/`? no: provider-retirement rotation is not cross-project recurring (single repo).

## Archive checklist

- [ ] `proposal.md` frontmatter set to `status: archived`
- [ ] Folder moved: `specs/AI-058-model-rotation/` -> `specs/archive/AI-058-model-rotation/`
- [ ] Bitácora board ticket for this spec moved to Done / closed with PR link (ADR-018)
- [ ] Promotions above executed (if any)
