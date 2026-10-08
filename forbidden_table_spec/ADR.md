# Architecture Decision Records — Mahjong Roguelike

This document records the highest-cost design/engineering decisions emerging from the full grilling process. Each ADR captures the decision and the reason it should not be casually reversed.

---

## ADR-001 — Separate Mahjong Score from Combat Output

**Status:** Accepted

**Decision:** Mahjong structures produce Mahjong Score. A separate Combat Conversion layer transforms Score into Damage, Stability and special effects.

**Why:** Prevents combat balance from forcing Mahjong scoring to remain visually small; allows big-hand fantasy while maintaining manageable enemy/Pressure scales; supports build-specific conversion profiles.

**Consequences:** UI should display both the expressive score and the actual combat result. Balance work should primarily tune conversion curves rather than hard-cap Mahjong Score.

---

## ADR-002 — Personal Tile Pool instead of a full traditional wall

**Status:** Accepted

**Decision:** The player owns a run-level buildable Tile Pool from which each battle Draw Wall is derived.

**Why:** Makes Mahjong identities compatible with Roguelike deck-building and probability manipulation.

**Consequences:** Need copy limits, minimum pool size, refinement, active battle floor and deterministic shuffle handling.

---

## ADR-003 — Partial Settlement and Complete Hand coexist

**Status:** Accepted

**Decision:** Completed local Scoring Patterns can be Partially Settled for present value; Complete Hand remains a separate climactic whole-hand payoff.

**Why:** Creates the central now-vs-later tension and enables Partial, Complete and Hybrid build families.

**Consequences:** Need Settlement Capacity, Replacement Draw, Recovery and Yaku Progress systems.

---

## ADR-004 — No Player HP; Pressure is battle failure meter

**Status:** Accepted

**Decision:** Remove traditional player HP. Pressure resets each battle and causes defeat at its Limit after resolution checks.

**Why:** Keeps combat focused on Mahjong tempo rather than generic HP attrition; prevents long-term health management from competing with Tile Pool construction.

**Consequences:** Run-level consequence design must live in economy/build/map rather than health loss. Stability becomes Pressure recovery.

---

## ADR-005 — Reserve is bounded planning, not free hand space

**Status:** Accepted

**Decision:** Reserve stores a small number of tiles (base 3), costs manipulation opportunities, uses Integrity and does not count as Hand for formal Yaku/Complete Hand by default.

**Why:** Adds long-horizon planning without removing discard commitment.

**Consequences:** Need Integrity, Reserve operations, potential progress UI and explicit Rule Breaker overrides.

---

## ADR-006 — Draw Actions and TP are separate resources

**Status:** Accepted

**Decision:** Draw Actions govern normal draw/manipulation cadence. TP funds Techniques and rule-breaking manipulation.

**Why:** Prevents all actions from collapsing into generic AP and preserves the recognizable Mahjong “draw then discard/manipulate” rhythm.

---

## ADR-007 — Curated Mahjong Roguelike ruleset

**Status:** Accepted

**Decision:** Preserve tile identities, suits/honors, Sequences/Triplets/Pairs/Quads, Standard Complete Hand and Seven Pairs while excluding multiplayer-context Riichi rules not needed for the single-player combat game.

**Why:** Keeps authentic structural reasoning without importing irrelevant complexity.

---

## ADR-008 — Definitions are static Godot Resources; runtime state is separate

**Status:** Accepted

**Decision:** Content definitions use Godot Resource assets. TileInstance, CombatState, RunState and temporary effects are runtime data objects and never mutate shared Definition Resources.

**Why:** Leverages Godot Inspector/content authoring while avoiding shared-reference runtime bugs and persistence coupling.

**Consequences:** Stable Content IDs and ContentRegistry are mandatory.

---

## ADR-009 — Domain-first CombatEngine

**Status:** Accepted

**Decision:** CombatEngine/Domain State is the unique source of gameplay truth. Scene/UI translates input into Commands and Domain events into presentation.

**Why:** Required for replay determinism, previews, headless tests, simulation, safe saves and animation-speed independence.

**Consequences:** Domain may not depend on Node/Control/SceneTree/animation/audio classes.

---

## ADR-010 — Every authoritative player decision is a Command

**Status:** Accepted

**Decision:** Battle, Map, Shop, Workshop and Event decisions are explicit serializable DomainCommands processed through validation and resolution.

**Why:** Gives one interface for input, replay, simulation, tests and preview. Prevents mixed direct state mutations.

**Consequences:** Commands represent intent, not internal micro-steps; accepted Commands only enter replay logs.

---

## ADR-011 — Typed declarative Effect system with rare custom escape hatch

**Status:** Accepted

**Decision:** Most content is composed from Trigger + Condition + Target + typed Effect Resources. Rare unique mechanics may use internal CustomEffectHandler through Domain APIs only.

**Why:** Avoids one script per Relic while also avoiding the trap of building a full scripting language.

**Consequences:** ContentValidator and standard effect primitive tests are first-class requirements.

---

## ADR-012 — Unified effect lifetime model

**Status:** Accepted

**Decision:** Temporary effects use DurationSpec, StackPolicy and a central LifecycleResolver.

**Why:** Prevents every status from independently implementing cleanup, save logic and turn/phase counters.

**Consequences:** Permanent Tile Modifiers remain persistent state, not fake long-duration effects.

---

## ADR-013 — Explicit DTO persistence with migration

**Status:** Accepted

**Decision:** Save files serialize versioned Snapshot DTOs, not live Godot object graphs. Sequential migrations and load validation are required.

**Why:** Allows runtime refactors and long-term save compatibility without binding file format to class layout.

**Consequences:** SuspendSnapshot, RunRecord, ReplayRecord and MetaProgress are distinct schemas. RNG stream states are saved.

---

## ADR-014 — Domain must be headless-testable

**Status:** Accepted

**Decision:** Pattern, Yaku, Score, CombatEngine, Effect resolution, Enemy Intent, Replay verification and Content Validation must run without Scene/UI.

**Why:** Enables fast tests, deterministic debugging, fuzzing and large seeded simulations.

**Consequences:** Integration/UI tests form a separate layer and do not re-own rule correctness.

---

## ADR-015 — Deterministic core combat outputs

**Status:** Accepted

**Decision:** Default Mahjong Score and Combat Conversion have no random ±variance or generic crit roll. Explicit random content may use gameplay RNG and must reveal known uncertainty in Preview.

**Why:** The player already accepts draw/reward randomness; post-commit randomness damages tactical trust.

---

## ADR-016 — Domain-separated RNG streams

**Status:** Accepted

**Decision:** Map, Reward, Shop, Event, Combat, DrawWall, Enemy and Cosmetic randomness use separate deterministic streams.

**Why:** Prevents cosmetic or unrelated random calls from perturbing gameplay and makes replay divergence diagnosable.

---

## ADR-017 — Intent is a learnable state machine, not pure random skill selection

**Status:** Accepted

**Decision:** Enemies use Intent Graphs with fixed, conditional and weighted transitions; large structure remains learnable.

**Why:** Visible intent should support planning and enemy identity, not simply preview one random future action.

---

## ADR-018 — Contamination is usually battle-only

**Status:** Accepted

**Decision:** Normal enemy pollution creates battle-only Contamination Tiles. Permanent Curse Tiles require explicit high-risk Run content.

**Why:** Avoids creating hidden permanent attrition after deliberately removing HP attrition.

---

## ADR-019 — Exhaust, Purge and Remove are distinct

**Status:** Accepted

**Decision:** Exhaust = recoverable battle removal; Purge = non-recoverable current-battle removal; Remove = permanent Run Pool deletion.

**Why:** Creates clear content semantics and allows clean contamination management without overloading one concept.

---

## ADR-020 — Combat termination occurs at queue boundaries

**Status:** Accepted

**Decision:** Reaching lethal Pressure or 0 enemy HP marks pending terminal state, finishes the current effect/trigger queue, then executes State-Based Checks. Causal ordering resolves simultaneous pending outcomes; exact same-effect tie favors Defeat.

**Why:** Makes trigger chains deterministic and prevents half-resolved state.

---

## ADR-021 — Score can explode; combat conversion compresses

**Status:** Accepted

**Decision:** Mahjong Score has no ordinary gameplay hard cap. Damage/Stability curves apply diminishing returns independently.

**Why:** Preserves late-game combo fantasy without requiring exponential enemy/Pressure scales.

---

## ADR-022 — Progressive onboarding uses real rules

**Status:** Accepted

**Decision:** First-run tutorial is a constrained real Run using the same CombatEngine, with systems introduced gradually.

**Why:** Avoids maintaining a fake tutorial ruleset and lowers the Mahjong knowledge barrier.

---

## ADR-023 — PC first, mouse/keyboard + controller from day one

**Status:** Accepted

**Decision:** 1.0 targets PC. UI supports mouse/keyboard and controller/Steam Deck focus navigation from the start. Mobile/touch is not a launch constraint.

**Why:** Preserves information density while preventing mouse-only UI architecture.

---

## ADR-024 — Internal extensibility before public Mod SDK

**Status:** Accepted

**Decision:** 1.0 does not promise a public Mod API, but ordinary official content must be addable through Resource/effect definitions with minimal core code changes.

**Why:** Keeps the core flexible during development while establishing future-proof extension points.

---

## ADR-025 — Animation is downstream and skippable

**Status:** Accepted

**Decision:** Domain resolution never waits for animation. Presentation supports Normal/Fast/Instant and event aggregation while preserving concise high-priority feedback.

**Why:** Prevents high-trigger builds from creating animation tax and keeps headless/replay fast-forward viable.

---

## ADR-026 — Milestones are gated by evidence, not calendar

**Status:** Accepted

**Decision:** Prototype proves core combat; Systems Prototype proves architecture; Vertical Slice proves the full Run; Alpha enables content scaling; Beta freezes major systems.

**Why:** Prevents content quantity from hiding unresolved core design or architectural risk.

---

## ADR-027 — Meta progression is horizontal

**Status:** Accepted

**Decision:** Meta unlocks Characters, Contracts, Techniques, Relics, Yaku, Events, Bosses and difficulty options rather than permanent generic stat growth.

**Why:** Keeps run mastery and build construction central and avoids making early runs permanently underpowered.
