# CONTEXT.md — Mahjong Roguelike Shared Language and Constraints

This file is the compact context source for humans and coding agents. It defines stable project vocabulary, non-negotiable rules, and architectural boundaries. Read this before proposing code or content changes.

---

## 1. Product identity

Single-player PC Roguelike in Godot where Mahjong is the construction/combo language and combat is the output layer. It is not a four-player Mahjong simulator and does not aim to implement the full Riichi ruleset.

Core tension: **Partial Settlement now vs Yaku/Complete Hand later**.

Tone: supernatural Mahjong table, strong atmosphere, light narrative, rules-as-worldbuilding.

---

## 2. Critical design laws

1. Mahjong structure drives decisions; combat is downstream output.
2. Player HP does not exist. Battle failure uses Pressure.
3. Randomness mostly affects opportunity; committed combat conversion is deterministic unless an effect explicitly says random.
4. Domain State is authoritative; Scene/UI never directly mutates rules.
5. Animations never determine rules and CombatEngine never waits on animation.
6. Same seed + same accepted commands + same content version should replay identically.
7. Permanent/run state and battle runtime state must be strictly separated.
8. Definitions are immutable/near-immutable content assets; Instances/States are runtime data.
9. Ordinary content should be added through data/effect definitions rather than core-engine edits.
10. Avoid introducing new meters/subsystems when an existing system can express the design.

---

## 3. Core gameplay vocabulary

### TileDefinition
Static content identity for a Mahjong tile: suit, rank, honor type and metadata. Shared and not mutated during gameplay.

### TileInstance
A concrete tile owned/created at runtime. Holds stable `instance_id`, `definition_id`, permanent Modifier references, run modifiers and battle runtime state.

### Tile Pool
Player's Run-level personal tile collection. It determines probabilities. Not the traditional shared 136-tile wall.

### Draw Wall
Battle-local shuffled draw pile derived from the active Tile Pool plus battle-only injected tiles.

### Hand
Current playable tiles used for Pattern and Complete Hand evaluation.

### Discard
Tiles still inside battle circulation and eligible for reshuffle.

### Exhaust
Battle-only removal from circulation. Tile remains in CombatState and may be recovered by explicit effects.

### Purge
Battle-only full removal from current combat; ordinary Exhaust recovery cannot retrieve it.

### Remove
Permanent deletion from the Run-level Tile Pool.

### Contamination Tile
Usually battle-only enemy-injected negative TileInstance. Participates in zones and draw probability but not normal Pattern/Complete Hand evaluation unless explicitly overridden.

### Draw Action
Normal turn opportunity whose base rule is “draw 1, then manipulate, then settlement checkpoint.” Not a generic AP point.

### DrawSource
Semantic origin of a draw: NORMAL_ACTION, SETTLEMENT_REPLACEMENT, COMPLETE_HAND_REBUILD, TECHNIQUE, EFFECT.

### DrawResolver / DrawResult
Unified draw service and result object. `DrawResult` contains requested, drawn and shortfall. Handles reshuffle, Fatigue, Starvation and knowledge updates.

### Starvation
State caused when Draw Wall + Discard cannot satisfy a draw request. It creates draw shortfall and escalating Pressure rather than immediate defeat.

### Technique Point (TP)
Resource for Techniques and rule-bending actions. Separate from Draw Actions.

### Technique
Player manipulation ability. Usage type ACTIVE, SETTLEMENT or REACTION.

### Core Technique
Character-specific fixed Technique, normally not replaceable.

### Run Technique Slot
Small number of replaceable Technique slots during a Run (conceptually ~2).

---

## 4. Mahjong vocabulary

### Pattern
Recognized Mahjong structure.

### Scoring Pattern
Pattern that can be directly Partially Settled: Sequence, Triplet, Quad.

### Sequence
Three consecutive ranks in the same suit, subject to explicit Rule Overrides.

### Triplet
Three identical TileDefinitions.

### Quad
Four identical TileDefinitions; enhanced Scoring Pattern.

### Pair
Two identical TileDefinitions. Structural, non-settleable by default.

### PatternCandidate
A legal interpretation proposed by the evaluator.

### PatternSelection
Player/system-selected interpretation for strategic resolution.

### SettledPattern
Pattern committed and consumed in a Settlement.

### Partial Settlement
Player-triggered settlement of one or more Scoring Patterns inside a Settlement Window, bounded by Settlement Capacity.

### Settlement Checkpoint
Point in a Draw Action where Settlement may begin.

### Settlement Window
Atomic decision/resolution window in which Patterns are selected one at a time, resolved, trigger effects, draw replacements and may chain.

### Settlement Capacity
Maximum Scoring Patterns that may be resolved in one Settlement Window.

### Settlement Chain
Sequence of settled patterns in one Window, including patterns formed by Replacement Draws.

### Replacement Draw
Free draw after consumed Partial Settlement tiles, used to restore Hand toward baseline. Does not spend a Draw Action or refresh Settlement Capacity.

### Complete Hand
Base forms: Standard 4 Groups + 1 Pair, or Seven Pairs. Structural evaluation; never check only physical tile count.

### Complete Hand Interpretation
Selected legal grouping/identity interpretation used for Yaku evaluation and scoring.

### Complete Hand Settlement
Climactic whole-hand settlement with Yaku resolution, large score/payoff, Stability burst, Hand Rebuild and Recovery.

### RecoveryState
Temporary state after Complete Hand. Complete Hand cannot immediately repeat until minimum recovery turns and normal hand baseline conditions are met.

---

## 5. Reserve vocabulary

### Reserve
Small secondary storage zone for long-horizon planning. Base capacity 3. Does not normally count as Hand for formal Yaku/Complete Hand.

### Reserve Swap
Atomic Hand Tile A ↔ Reserve Tile B operation. Swapped-in tile is immediately playable.

### Integrity
Battle-runtime durability of a TileInstance when it participates in Reserve mechanics.

### IntegrityLoss
Structured integrity damage object: amount, cause, break_policy.

### BreakPolicy
Destination when Integrity reaches 0. Natural decay → Discard; active player wear → Exhaust; normal enemy damage → Discard; special Elite/Boss may explicitly Exhaust.

### Potential Yaku Progress
UI-only notion of what Reserve could contribute if moved into Hand. Distinct from formal Yaku Progress.

---

## 6. Yaku and scoring vocabulary

### Yaku
Curated structural build objective and rule modifier. Can be Local, Complete-Hand scope, or Both.

### Local Yaku
Applies to a current Partial Settlement.

### Hand Yaku
Evaluated across a Complete Hand.

### Yaku Progress
Current-state closeness to a Yaku. It has no automatic historical memory.

### Yaku Momentum
Optional build resource representing historical short-term alignment with a Yaku path. Separate from Progress.

### YakuProgressResult
Structured progress result: stage, score, satisfied conditions, missing conditions, blockers, Reserve potential and display tokens.

### Mahjong Score
Expressive build-performance score produced by Pattern/Yaku/etc. It may grow very large and is not itself the combat-balance scale.

### ScoreContribution
Tagged unit of score with source_id, amount, tags and metadata/conversion modifiers.

### MahjongScoreResolver
Single authoritative scoring pipeline for contributions/modifiers/overrides/rounding.

### MahjongScoreResult
Final score plus complete breakdown used by UI, Replay and Debug.

---

## 7. Combat vocabulary

### CombatConversionProfile
Build-driven mapping from Mahjong Score/contribution tags into output channels.

### ResolvedConversionProfile
Fully resolved conversion rules after Character, Contract, Relic, Yaku, Technique, temporary effects and Rule Breaker precedence.

### CombatConversionResult
Deterministic combat outputs produced from score and profile.

### Damage
Primary enemy defeat output.

### Stability
Directly removes existing Pressure, min 0.

### Guard / Protection
Temporary prevention of future Pressure. Not a persistent second health bar.

### Pressure
Battle-local player failure meter.

### Pressure Limit
Threshold for defeat after queue resolution and State-Based Checks.

### pending_defeat
Flag set when lethal Pressure condition is reached during atomic resolution; defeat is checked only once the current queue settles.

### Fatigue
Battle-duration escalation, primarily increased on reshuffle and used to increase later Pressure cost.

### CombatEntity
Runtime combat target entity; normally one primary enemy, but supports support entities/multi-target special encounters.

### pending_death
Flag set when enemy HP reaches 0 during an effect queue.

### terminal_sequence_index
Causal ordering marker used if Victory and Defeat are both pending from the same resolution sequence.

### State-Based Check
Post-queue authoritative check for defeat, death, phase transition and other state conditions.

---

## 8. Enemy vocabulary

### Intent
Declared enemy action information.

### Main Intent
Default once-per-turn enemy action after player actions end.

### Action Trigger
Enemy response during player action flow; not a second enemy turn.

### Intent Graph / Intent State Machine
Data-driven enemy behavior with FIXED, CONDITIONAL and WEIGHTED transitions.

### Boss Table Phase
Boss phase that changes limited table rules and intent graph behavior while preserving the continuity of one battle.

---

## 9. Build/content vocabulary

### Tile Modifier
Persistent per-TileInstance rule that changes how that tile participates. Default max 1 permanent Modifier per tile.

### Transform
Changes the referenced TileDefinition. Distinct from Modifier.

### Flexible Identity / IdentityOverride
Context-specific legal interpretation without changing base definition.

### PatternRuleOverride
Explicit rule object that changes Pattern legality or interpretation.

### Relic
Primarily passive build object. Active Relics are rare.

### Character
Starting identity: Tile Pool bias, Starting Relic, Core Technique, Signature Passive.

### Contract / Origin
Run-start risk/reward and build-bias choice.

### Rule Breaker
High-permission effect, usually Boss reward, that modifies selected base rules.

### Context-Biased Reward Draft
Reward generator that considers current build but preserves synergy/neutral/pivot options and does not auto-complete.

### Acquisition
Adding new build pieces, primarily from battle rewards/Shop.

### Refinement
Changing existing Tile Pool pieces, primarily Workshop/special nodes.

### Refinement Token
Rare high-tier refinement currency (working name).

---

## 10. Effect/lifecycle vocabulary

### ActiveEffectInstance
Runtime temporary effect/status instance with definition_id, source, stacks, duration and runtime parameters.

### DurationSpec
Unified lifetime descriptor for ACTION, SETTLEMENT_WINDOW, TURN, N_TURNS, BOSS_PHASE, BATTLE, ACT, RUN and uses/charges.

### StackPolicy
REPLACE, REFRESH_DURATION, ADD_STACKS, ADD_DURATION, INDEPENDENT_INSTANCES, UNIQUE.

### LifecycleResolver
Central system that decrements/expires temporary effects at well-defined state boundaries.

### Reaction Window
Explicit rare opportunity to respond with a REACTION Technique before/around a defined event timing point.

### BattleMilestoneState
Tracks one-time/limited Mahjong milestones used for TP generation and similar systems.

---

## 11. Information and preview vocabulary

### ActualDrawWallState
True internal draw wall composition/order.

### PlayerKnowledgeState
What the player is legally allowed to know. UI must never leak beyond this state.

### DrawWallOperation
Typed operation such as SHUFFLE, PEEK, REVEAL, MOVE_TO_TOP, MOVE_TO_BOTTOM, REORDER_TOP, INSERT_AT_OFFSET.

### ActionPreviewService
Pure/non-destructive simulator for a proposed Command against a state snapshot.

### PreviewResult
Immediate consequences, known ranges, warnings and score/combat changes; does not provide optimal long-term strategy.

---

## 12. Architecture vocabulary

### Definition Resource
Static Godot Resource used for editable content. Near-immutable at runtime.

### ContentRegistry
Stable ID → Definition resolver plus content validation registry.

### Domain State
Authoritative runtime state independent of Scene/UI.

### CombatEngine
Domain orchestrator owning CombatState and execution order. Coordinates resolvers; not a monolithic rule blob.

### DomainCommand
Serializable player-intent message. Only accepted Commands change authoritative state and enter Replay logs.

### DomainEvent
Factual result emitted from Domain resolution.

### PresentationCue
UI/animation interpretation of one or more DomainEvents. May aggregate without altering Domain truth.

### Snapshot DTO
Serializable persistence structure distinct from runtime classes.

### RunRecord
Historical build/run summary and debug record.

### Suspend Save
Single continuation snapshot at stable checkpoints, not a rollback save slot.

### ReplayRecord
Seed/content version + accepted Command log + optional verification hashes/metadata.

### RNG domain stream
Independent deterministic gameplay RNG channel (Map, Reward, Shop, Event, Combat, DrawWall, Enemy, Cosmetic).

---

## 13. Hard implementation constraints

- Never use `hand.size() == 14` as Complete Hand logic.
- Never directly mutate a shared Definition Resource to represent a runtime transform.
- Never let UI Node state become authoritative gameplay state.
- Never use UI array/index position as a stable replay identifier.
- Never call presentation animation completion to decide whether a Domain effect occurs.
- Never use hidden Draw Wall order in Enemy AI unless an explicit reveal rule makes that information legal.
- Never serialize live Node/Resource object graphs as the long-term save protocol.
- Never allow normal Purge/Exhaust to bypass BattleActiveFloor unless an explicit high-permission rule says so.
- Never trigger gameplay OnPurge/OnExhaust rewards from Battle End lifecycle cleanup.
- Never add default random damage variance to Combat Conversion.
- Never make ordinary battle enemies silently inflict permanent Run-level Curse Tiles.
- Never make Tutorial a separate fake ruleset.

---

## 14. Architectural dependency rule

Domain may depend on:

- typed runtime data
- content definition interfaces/data
- deterministic RNG abstraction
- pure utility code

Domain must not depend on:

- Node
- Control
- SceneTree
- AnimationPlayer
- AudioStreamPlayer
- View/Presenter classes

Presentation may depend on Domain interfaces/events/state snapshots, never the reverse.

---

## 15. Scope guardrails

Not part of 1.0 baseline:

- multiplayer Mahjong
- full Riichi rule simulation
- explorable dungeon
- second card/skill deck
- mobile/touch-first design
- public Mod SDK
- heavy cinematic story campaign
- generic RPG stat/status soup
- default damage roll/crit system

---

## 16. Milestone principle

Do not scale content to hide unresolved system problems.

Prototype proves battle fun.
Systems Prototype proves architecture.
Vertical Slice proves run fun.
Alpha allows content scaling.
Beta freezes major systems.
1.0 RC fixes rather than invents.
