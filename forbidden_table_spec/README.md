# Mahjong Roguelike Spec Pack

This package is the consolidated output of the Q1–Q140 design grilling process.

## Files

### `PROJECT_SPEC.md`
The authoritative product/game/system specification. Start here for the complete design.

### `CONTEXT.md`
Compact shared vocabulary, hard constraints and dependency rules. This is the best file to place in a repository root for developers and coding agents to read before making changes.

### `ADR.md`
Architecture Decision Records for the high-reversal-cost decisions. Use this to understand *why* the project intentionally chose Domain-first combat, Command-driven state changes, explicit persistence schemas, deterministic RNG, etc.

### `IMPLEMENTATION_PLAN.md`
Recommended Godot project layout, subsystem build order, milestone gates, testing strategy and Vertical Slice implementation sequence.

## Stage 3 — Alpha

- [`STAGE_3_ALPHA_SPEC.md`](STAGE_3_ALPHA_SPEC.md) defines Alpha content totals,
  two-Act behavior, compatibility, simulation evidence, and gate criteria.
- [`STAGE_3_ALPHA_IMPLEMENTATION_PLAN.md`](STAGE_3_ALPHA_IMPLEMENTATION_PLAN.md)
  records the dependency-ordered implementation tickets and acceptance checks.
- [`STAGE_3_PRE_MVP_SCOPE_DECISION.md`](STAGE_3_PRE_MVP_SCOPE_DECISION.md)
  authorizes Scale content after the recorded Hardening simulation subgate and
  fixed headless benchmark. Native-device evidence is waived for the initial
  MVP scope; participant testing occurs only after MVP release and does not
  block Alpha Exit or Stage 4. Neither absent result is counted as passed. The
  full-roster 1,000-run correctness evidence remains required.
- Current gate disposition: #57 accepted Readiness/Hardening PASS under the
  scope waiver; #69 accepted Stage 3 Alpha Exit PASS and authorizes Stage 4.
  This did not release or publish the MVP. Issue #68 remains a post-release
  study follow-up, not a Stage 3 or Stage 4 blocker.
- [`STAGE_3_ALPHA_READINESS_AUDIT.md`](STAGE_3_ALPHA_READINESS_AUDIT.md) is a
  historical 2026-09-23 snapshot; its old gate verdict is superseded by the
  current scope decision and implementation plan.
- [`STAGE_3_SCALE_EVIDENCE_2026-09-26.md`](STAGE_3_SCALE_EVIDENCE_2026-09-26.md)
  records the passing 1,000-case seeded Scale subgate and its exact roster,
  repeat, coverage, and measurement limits. The raw JSONL stays in the
  local ignored `.cache/alpha_gate_corpus/` directory.
- [`../STAGE3_DEVICE_EVIDENCE.md`](../STAGE3_DEVICE_EVIDENCE.md) is an inactive
  archival native-device procedure, waived for the initial MVP scope. Do not
  collect its results unless the maintainer reopens the scope.

## Authority order

When documents appear to differ, use this priority:

1. `PROJECT_SPEC.md`
2. `ADR.md`
3. `CONTEXT.md`
4. `IMPLEMENTATION_PLAN.md`

`IMPLEMENTATION_PLAN.md` may evolve as engineering reality changes, but it must not silently violate accepted ADRs or the Project Spec.

## Intentionally unresolved

The grilling deliberately did **not** freeze reversible balance numbers such as exact TP cap, Pattern scores, Pressure Limit, starting pool size or conversion curve constants. These remain data-driven tuning variables and are listed in `PROJECT_SPEC.md`.

The exact Godot 4.x minor version is also intentionally left to implementation kickoff so the project can pin the then-current stable version rather than encoding an arbitrary engine minor version into the design.

## Recommended repository placement

```text
/docs/design/PROJECT_SPEC.md
/docs/architecture/ADR.md
/docs/implementation/IMPLEMENTATION_PLAN.md
/CONTEXT.md
```

Keep `CONTEXT.md` near the repository root because it is intentionally optimized as a fast shared context document.
