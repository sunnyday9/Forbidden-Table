# Godot Implementation Plan — Mahjong Roguelike

This plan converts the locked design into a build order. It emphasizes risk retirement over content quantity.

---

## 1. Recommended project layout

```text
res://
├─ src/
│  ├─ domain/
│  │  ├─ common/
│  │  ├─ mahjong/
│  │  │  ├─ pattern/
│  │  │  ├─ yaku/
│  │  │  └─ scoring/
│  │  ├─ combat/
│  │  │  ├─ commands/
│  │  │  ├─ state/
│  │  │  ├─ resolvers/
│  │  │  ├─ effects/
│  │  │  ├─ enemies/
│  │  │  └─ preview/
│  │  ├─ run/
│  │  │  ├─ map/
│  │  │  ├─ rewards/
│  │  │  ├─ shop/
│  │  │  ├─ workshop/
│  │  │  └─ events/
│  │  └─ persistence/
│  │
│  ├─ content/
│  │  ├─ definitions/
│  │  ├─ registry/
│  │  └─ validation/
│  │
│  ├─ infrastructure/
│  │  ├─ rng/
│  │  ├─ serialization/
│  │  ├─ replay/
│  │  └─ logging/
│  │
│  └─ presentation/
│     ├─ battle/
│     ├─ map/
│     ├─ shop/
│     ├─ workshop/
│     ├─ run_summary/
│     └─ ui_common/
│
├─ content/
│  ├─ tiles/
│  ├─ yaku/
│  ├─ relics/
│  ├─ techniques/
│  ├─ modifiers/
│  ├─ characters/
│  ├─ contracts/
│  ├─ enemies/
│  ├─ bosses/
│  ├─ events/
│  └─ rule_breakers/
│
├─ scenes/
│  ├─ shell/
│  ├─ battle/
│  ├─ map/
│  ├─ shop/
│  └─ workshop/
│
└─ tests/
   ├─ unit/
   ├─ domain/
   ├─ determinism/
   ├─ content/
   ├─ persistence/
   ├─ simulation/
   └─ integration/
```

Exact folders may change, but the dependency direction may not: `presentation → domain`, never `domain → presentation`.

---

## 2. Foundation phase

### 2.1 Pin engine and test runner

At implementation kickoff:

- choose current stable Godot 4.x minor version;
- lock it in repository docs/CI;
- choose one Godot-compatible test harness or lightweight custom runner;
- ensure headless CI can run Domain and content tests.

Do not select plugins that make Domain code Scene-dependent.

### 2.2 Establish stable IDs and registry

Implement first:

- namespaced `ContentId` convention;
- `ContentRegistry`;
- duplicate detection;
- reference validation;
- deterministic content enumeration/order.

Create minimal Definition Resources:

- TileDefinition
- YakuDefinition
- RelicDefinition
- TechniqueDefinition
- EnemyDefinition
- CharacterDefinition
- ContractDefinition

### 2.3 Deterministic RNG abstraction

Provide domain stream objects with:

- stable seed derivation;
- stream IDs;
- serializable/restorable state;
- no accidental dependence on global random APIs.

Minimum streams to create early:

- Combat
- DrawWall
- Enemy

Map/Reward/Shop/Event can be added before Run prototype.

---

## 3. Stage 0 — Technical Prototype build order

Goal: prove the minimum Mahjong→Combat loop without overbuilding.

### 3.1 Tile and zone model

Implement:

- TileDefinition
- TileInstance
- Tile zones
- Hand / Draw Wall / Discard
- instance IDs
- deterministic Draw Wall shuffle

Tests:

- unique instance IDs
- zone transfer invariants
- deterministic shuffle

### 3.2 PatternEvaluator v1

Implement base legality:

- Sequence
- Triplet
- Quad
- Pair
- Standard Complete Hand
- Seven Pairs

Immediately write exhaustive/small-combinatorial tests for edge cases.

Never couple evaluator to UI or TileNode.

### 3.3 Settlement skeleton

Implement Domain State and Commands for:

- Normal Draw Action
- Discard
- open Settlement Window
- select Pattern
- resolve one Partial Settlement
- Replacement Draw
- End Turn

Use placeholder numeric score values initially, but use the final data flow shape.

### 3.4 Scoring and combat conversion v1

Create:

- ScoreContribution
- MahjongScoreResolver
- CombatConversionProfile
- DamageCurve
- StabilityCurve

At prototype stage curves may be simple data tables or simple formulas. Keep interfaces final enough for later tuning.

### 3.5 Pressure and one enemy

Add:

- enemy HP
- Pressure / Pressure Limit
- one visible fixed Intent loop
- State-Based Checks
- pending_death / pending_defeat

### 3.6 Prototype shell UI

Minimal BattleScene only:

- visible Hand
- Draw Wall count
- Discard count
- Enemy HP/Intent
- Pressure
- Pattern highlighting
- Settlement button

UI sends Commands. No direct rule mutation.

### 3.7 Prototype exit review

Do not proceed until playtests answer yes to:

- can a player understand Draw → Pattern → Settlement → Damage?
- is deciding whether to settle immediately interesting?
- does Pressure create urgency?
- does Complete Hand feel worth cultivating without becoming mandatory?

---

## 4. Stage 1 — Systems Prototype build order

### 4.1 Command framework

Generalize DomainCommand execution:

`validate(command, state) → CommandValidation`

`execute(command) → CommandResult + DomainEvents`

Add command IDs, stable actor/target IDs and replay serialization.

### 4.2 Resolution queue

Implement:

- effect queue
- trigger queue ordering
- reaction windows
- queue drain
- State-Based Check boundary
- causal sequence index

Add infinite-loop guard diagnostics without silently changing semantics.

### 4.3 Effect framework

Implement typed primitives first for actual prototype needs:

- GainTP
- DealDamage
- GainStability
- GainPressure
- Move/Discard/Exhaust Tile
- Apply/Remove Effect
- Modify Draw/Settlement/Reserve capacities

Then add TargetSelector and Condition Resources.

### 4.4 Duration/Lifecycle

Implement:

- DurationSpec
- StackPolicy
- LifecycleResolver
- Action/Window/Turn/Battle boundaries
- uses/charges

### 4.5 Reserve and Integrity

Add:

- Reserve zone
- base capacity 3
- store and atomic swap Commands
- Integrity initialization/preservation
- natural decay
- active manipulation wear
- BreakPolicy handling

Test all destination edge cases.

### 4.6 Settlement Capacity and chaining

Implement:

- shared window capacity
- one-pattern-at-a-time chain resolution
- Replacement Draw re-evaluation
- no double-use of the same TileInstance
- ambiguous pattern choice command

### 4.7 Complete Hand and Recovery

Implement:

- interpretation enumeration
- Yaku evaluation hooks
- Complete Hand Settlement
- Rebuild draw source
- RecoveryState
- Complete Hand lock during Recovery

### 4.8 Yaku Progress

Start with 6–8 representative Yaku covering different progress models.

Implement structured `YakuProgressResult` and Potential Reserve Progress.

### 4.9 Fatigue/Starvation

Add DrawResolver as the only normal route for draw semantics.

Test:

- reshuffle increments Fatigue;
- replacement/rebuild sources differ from normal source triggers;
- shortfall enters Starvation without immediate crash/defeat.

### 4.10 Enemy Intent Graph

Move prototype enemy to State Machine framework:

- Fixed
- Conditional
- Weighted

Add public-state-only conditions.

### 4.11 Deterministic Replay baseline

Record accepted Commands and verification hashes.

Test same seed/commands twice and compare checkpoint hashes.

---

## 5. Vertical Slice production plan

### 5.1 Slice content budget

Ship one mini Act with:

- 2 Characters
- 3 Contracts
- 4–5 Normal enemies
- 1 Elite
- 1 multi-phase Boss
- 10–12 Yaku
- 18–24 Relics
- 8–10 Run Techniques + 2 Core Techniques
- 5–6 Tile Modifiers
- 6–8 Events
- 3 Boss Rule Breaker reward choices

### 5.2 Run systems

Implement pure/domain equivalents for:

- RunState
- Map generation/navigation
- reward drafts
- Gold
- Shop
- Workshop
- Events
- Elite/Boss progression
- Run Summary

Each state-changing user decision uses DomainCommand.

### 5.3 Context-biased reward system

Build a scorer that can identify:

- synergy options
- neutral options
- pivot options

but never guarantees a perfect completion reward.

Keep Skip available.

### 5.4 Contamination

Add a small shared contamination grammar first (2–4 types), not one custom curse per enemy.

Implement:

- TileOrigin
- TileLifetime
- battle-only cleanup
- Exhaust vs Purge
- clean-up effects
- no reward triggers on lifecycle cleanup

### 5.5 Save/Suspend v1

Create:

- Snapshot DTO schema v1
- SuspendSnapshot
- MetaProgressSnapshot
- RunRecord
- ReplayRecord
- stable checkpoint save coordinator
- RNG stream state serialization
- load validator

Implement migration pipeline infrastructure even if only v1 exists.

### 5.6 Tutorial

Create first-run onboarding as content/configuration over the real run:

- encounter 1: Pattern + Partial Settlement
- next: TP/Core Technique
- next: Reserve/Integrity
- next: Yaku/Complete Hand
- later: Contamination/advanced intent

Persist TutorialProgress.

### 5.7 Controller/focus UX

Every action must support:

- focus navigation
- confirm
- cancel/back
- context/details

Dragging may exist but cannot be required.

### 5.8 Presentation timing

Introduce PresentationCue/Aggregator before content count becomes large.

Support Normal/Fast/Instant.

Do not allow animation waits inside Domain code.

---

## 6. Testing strategy by milestone

### Technical Prototype

Must have:

- PatternEvaluator unit tests
- basic settlement state transition tests
- Pressure/death state tests
- deterministic Draw Wall tests

### Systems Prototype

Add:

- Effect primitive tests
- Reserve/Integrity tests
- Complete Hand/Recovery tests
- settlement chain tests
- Reaction timing tests
- state-based terminal ordering tests
- replay hash determinism tests

### Vertical Slice

Add:

- content validation for all slice content
- save round-trip tests
- migration harness
- seed simulation/fuzz tests
- controller integration tests
- onboarding smoke tests

### Alpha

Add:

- large batch seeded simulations
- content interaction regression suites
- performance benchmarks
- save migration fixtures from earlier builds

---

## 7. Content authoring workflow

For ordinary content, designers should be able to:

1. Create a Definition Resource.
2. Assign stable namespaced ID.
3. Configure Trigger/Condition/Target/Effects or Intent Graph.
4. Add references to reward/content pools.
5. Run ContentValidator.
6. Run focused tests/preview sandbox.
7. Commit without changing core engine code.

If an ordinary new Relic requires modifying CombatEngine, stop and review the missing extension point.

Use CustomEffectHandler only when the effect genuinely cannot be expressed naturally and would otherwise distort the common effect model.

---

## 8. Recommended core interfaces

These are conceptual contracts, not mandatory exact class names.

```text
ContentRegistry
  resolve(content_id)
  validate_all()

PatternEvaluator
  evaluate_patterns(hand, rule_context)
  evaluate_complete_hands(hand, rule_context)

YakuEvaluator
  evaluate_local(selection, state)
  evaluate_complete(interpretation, state)
  get_progress(yaku_id, state)

MahjongScoreResolver
  resolve(contributions, modifiers, score_rules)

CombatConversionResolver
  resolve(score_result, conversion_profile, combat_state)

DrawResolver
  draw(request)

SettlementResolver
  begin_window()
  resolve_pattern(selection)
  resolve_complete_hand(interpretation)

EnemyIntentResolver
  select_next_intent(enemy_state, public_combat_state, enemy_rng)

LifecycleResolver
  advance(boundary_event)

ActionPreviewService
  preview(command, state_snapshot)

SaveMapper
  to_snapshot(runtime_state)
  from_snapshot(snapshot)

MigrationPipeline
  migrate(snapshot, target_schema)
```

---

## 9. Domain event examples

Prefer explicit domain facts such as:

- TileMoved
- TileDrawn
- PatternSettled
- MahjongScoreResolved
- DamageApplied
- StabilityApplied
- PressureChanged
- TPChanged
- IntegrityChanged
- TileExhausted
- TilePurged
- YakuProgressChanged
- CompleteHandResolved
- RecoveryStarted/Ended
- EnemyIntentSelected/Resolved
- BossPhaseChanged
- EffectApplied/Expired
- BattleWon/BattleLost

Presentation decides how these become animations, sounds and aggregated floating text.

---

## 10. Performance and observability

Add developer overlays/logging early for:

- current Domain phase/state machine
- RNG stream positions/states
- resolution queue
- active effects and durations
- TileInstance zone ownership
- Score breakdown
- Conversion breakdown
- current Intent Graph node
- replay command index/state hash

These tools are much more valuable during development than adding large amounts of final visual polish early.

Performance budget principles:

- do not spawn excessive transient Nodes for every micro-trigger;
- pool or aggregate common presentation effects;
- avoid SceneTree traversal in rule resolution;
- keep headless simulation independent of rendering;
- optimize only after measuring, but preserve architectural separation from the start.

---

## 11. No-Core-Code Content Test

Before Alpha, prove extensibility by adding all of the following without editing core CombatEngine/DrawResolver/SettlementResolver/EffectQueue:

- one new Relic
- one new Technique
- one new Yaku
- one new Normal enemy
- one new Event

Rule Breakers may require new explicit extension points only if they truly introduce a new rule dimension.

Failure of this test means content architecture is not ready for large-scale production.

---

## 12. Vertical Slice acceptance checklist

The Slice should not be considered passed until:

- a Mahjong-new player can finish onboarding and independently execute the main loop;
- two Characters create clearly different planning patterns;
- Partial, Complete and Hybrid strategies all appear in successful playtests;
- Shop and Workshop both create non-trivial Gold decisions;
- Elite reward produces a noticeable build leap;
- Boss phases require adaptation rather than only higher damage;
- Suspend/Resume preserves RNG outcomes exactly;
- replay verification shows no unexplained divergence;
- no frequent invalid state/soft-lock exists;
- adding more content appears likely to deepen existing systems rather than compensate for missing core fun.
