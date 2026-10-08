# Phase 2 — Vertical Slice Specification

Status: Agreed design baseline; ticket decomposition follows this document.
Date: 2026-09-22

This document is an additive Phase 2 specification. It elaborates the Stage 2
Vertical Slice target already defined by the project specification and does not
replace the existing authority documents.

The authority order remains:

1. PROJECT_SPEC.md
2. ADR.md
3. CONTEXT.md
4. IMPLEMENTATION_PLAN.md
5. This document, for Phase 2 details that are intentionally more concrete than
   the existing Stage 2 outline

The existing PROJECT_SPEC.md, ADR.md, CONTEXT.md and IMPLEMENTATION_PLAN.md
remain unchanged by this specification pass.

## 1. Baseline and purpose

Stage 1 Systems Prototype is complete at commit 55bd306. The current
implementation has a tested battle domain containing:

- authoritative DomainCommand validation and execution;
- deterministic resolution queues, triggers, reactions and state-based checks;
- typed declarative Effects and lifecycle semantics;
- Reserve, Integrity, settlement capacity and chained settlement;
- Complete Hand and Recovery;
- Yaku progress and typed scoring hooks;
- Fatigue, Starvation and centralized DrawResolver semantics;
- deterministic Intent Graphs; and
- battle-level deterministic Replay checkpoints.

The current full verification command passed during this specification pass:

    GODOT_BIN='/mnt/f/godot/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe' ./scripts/test.sh

The result was:

    PASS: full domain, presentation, and Intent Graph test suite

Phase 2 proves that these systems can support one complete, understandable,
data-driven Mini-Run. It is a Vertical Slice, not a commitment to Stage 3
content scale.

## 2. Scope contract

Phase 2 delivers one small but complete playable Mini-Run:

- 2 Characters;
- 3 Contracts;
- 1 mini Act;
- 4 Normal enemies;
- 1 Elite;
- 1 multi-phase Boss;
- 10 Yaku;
- 18 Relics;
- 8 obtainable Run Techniques;
- 2 Character Core Techniques;
- 5 Tile Modifiers;
- 6 Events;
- real Map, rewards, Shop, Workshop and Run Summary;
- disk-backed Suspend/Resume at stable checkpoints; and
- run-level deterministic Replay verification.

These are the lower bounds selected from the approved Stage 2 ranges. The
architecture and content-pool contracts must not prevent later expansion to the
upper bounds in PROJECT_SPEC.md.

### 2.1 Explicit non-goals

Phase 2 does not include:

- Stage 3-scale content production;
- multiple Acts or the full 1.0 content budget;
- a fully procedural dungeon or unrestricted map generator;
- a public mod SDK;
- a full meta-progression economy or unlock UI;
- rollback saves or multiple user save slots;
- saving in the middle of an Effect Queue, Reaction Window, Settlement
  resolution or Boss transition;
- mobile/touch-first input architecture;
- final art, audio or animation polish; or
- a second RNG subsystem.

Numerical balance, drop weights, prices, enemy values, exact map seed fixtures,
and similar reversible values remain data-tunable. They are not architectural
blockers for Phase 2.

## 3. Design laws

The following constraints are normative:

1. Authoritative gameplay state remains in the Domain layer.
2. Every player decision that changes authoritative state is a serializable
   DomainCommand.
3. UI and Scene state never directly mutates RunState or BattleState.
4. Accepted Commands are the only Commands recorded in Replay.
5. Preview and rejected Commands do not mutate state, consume RNG or enter
   Replay.
6. Domain rules do not depend on Node, Control, SceneTree, AnimationPlayer,
   Audio or presentation classes.
7. Static content uses immutable or near-immutable Definition Resources.
8. Runtime state uses typed runtime objects or DTO-compatible data.
9. Save and Replay records use stable content IDs, not Resource object graphs or
   UI array indexes.
10. Random results come from the appropriate deterministic domain stream, never
    from Command payloads.
11. The existing deterministic RNG subsystem is extended rather than replaced
    or duplicated.
12. Animation and presentation timing are downstream of Domain events.
13. An ordinary new content item must be expressible through a Definition,
    Effect/Intent configuration and pool registration without modifying core
    resolution code.

## 4. Run architecture

### 4.1 RunState and RunDomain

RunState is the authoritative persistent state for one run. RunDomain is the
orchestrator that validates and executes run-level Commands against RunState.
BattleDomain remains scoped to one encounter and is created by RunDomain for a
Battle node.

RunState must contain, directly or through typed child state:

- run identifier and seed;
- content version;
- current RunPhase;
- selected Character and Contract IDs;
- Mini-Act map definition and current map node;
- visited node IDs and ordered map path;
- Gold and Refinement Tokens;
- Tile Pool and all TileInstance ownership/lifetime state;
- owned Relic IDs;
- Run Technique loadout and Character Core Technique ID;
- persistent Tile Modifier state;
- acquired Rule Breaker IDs;
- derived or checkpointed Yaku/Build milestone data;
- TutorialProgress;
- current battle child snapshot when the current phase is BATTLE; and
- terminal outcome and Run Summary data after the run ends.

Derived views such as available rewards, Yaku progress and Shop presentation
must be recomputable from authoritative state and content definitions. They
must not become a second source of truth.

RunDomain owns RunState transitions and creates or disposes BattleDomain
children. BattleDomain returns an explicit battle outcome and factual Domain
events; it does not award Gold, choose a reward, advance the map or mutate
meta progression directly.

### 4.2 RunPhase

RunDomain exposes one explicit phase at a time:

- CHARACTER_SELECT
- CONTRACT_SELECT
- MAP_CHOICE
- BATTLE
- REWARD_CHOICE
- SHOP
- WORKSHOP
- EVENT
- ELITE_REWARD
- BOSS_REWARD
- RUN_SUMMARY
- RUN_COMPLETE

Only Commands legal for the current phase may be accepted. A rejected Command
leaves RunState and every RNG stream unchanged.

The intended high-level flow is:

    Character Select
      -> Contract Select
      -> Map Choice
      -> Battle or service/event node
      -> Reward or node completion
      -> Map Choice
      -> Boss
      -> Boss Reward
      -> Run Summary

The actual next phase is determined by the selected node and outcome, not by
the presentation scene.

### 4.3 Run-level Commands

The exact class names may follow repository conventions, but the Phase 2
Command contract must cover:

- choose Character;
- choose Contract;
- select Map node;
- choose normal or Elite reward;
- buy Shop offer;
- refresh eligible Shop offers;
- use Workshop service;
- choose Event option;
- choose Boss Rule Breaker;
- continue from a stable node boundary; and
- acknowledge Run Summary/complete the run.

Starting an encounter and applying a battle result may be internal Domain
transitions caused by an accepted node-selection or battle Command. They must
still be represented by factual Domain events and stable checkpoints.

## 5. Mini-Act Map

### 5.1 Topology

The Mini-Act uses a bounded authored graph. Node payloads and any allowed
variant selection are deterministic, but topology itself is not an unrestricted
procedural dungeon.

The graph must satisfy these constraints:

- a run has one entry point;
- the first encounter is a mandatory introductory Normal battle;
- there are at least two meaningful branch decisions before the Elite;
- the graph contains four Normal battle nodes, one Elite, one Shop, one
  Workshop, at least two Event opportunities and one Boss;
- every non-terminal node has at least one valid forward edge;
- every selectable path can reach the Boss;
- at least one path exposes Shop and Workshop decisions;
- the Elite is reachable before the Boss;
- the Boss is the only terminal encounter node; and
- node IDs and edge IDs are stable and serializable.

The graph may contain a Treasure or special reward node if it does not replace
the required Shop, Workshop or Event coverage.

### 5.2 Node visibility

Map topology is visible. The current node and immediately selectable next nodes
show exact identity. Distant node identities may be partially hidden according
to the existing Composition Known, Order Hidden information model.

Phase 2 does not require a general scouting system. One map-reveal Event or
content effect may expose a distant node as a representative information
effect, but map visibility must remain deterministic and must not require a
new random subsystem.

### 5.3 Map determinism

The map definition owns the authored topology. The map RNG stream selects
deterministic payloads such as encounter variants, event variants and offer
seeds where the definition permits alternatives.

The map state records:

- map definition ID and version;
- node and edge IDs;
- node payload IDs;
- reveal/knowledge state;
- current node;
- visited path; and
- the map RNG state at the stable checkpoint.

Selecting a Map node records the stable node ID, never a UI position.

## 6. Economy, rewards and services

### 6.1 Currencies

Gold is the shared normal run currency for Shop and Workshop decisions. This
creates the intended acquisition-versus-refinement opportunity cost.

Refinement Tokens are rare and are primarily awarded by Elite, Boss or
high-risk content. They are used for high-tier Workshop or Rule Breaker
refinement and are not a second general-purpose Gold pool.

Exact starting values, costs, income and caps remain data-tunable.

### 6.2 Normal battle rewards

Each completed Normal battle produces a Context-Biased Reward Draft:

- conceptually three options;
- Add Tile, Modified Tile or equivalent acquisition options;
- synergy, neutral and pivot options must remain represented where the pool
  permits;
- Skip is always available; and
- skipping may provide a small configured compensation.

The draft scorer may inspect Tile Pool, Yaku direction, Relics and copy limits,
but it must not guarantee a completed build or remove uncertainty.

### 6.3 Elite and Boss rewards

Elite completion provides a stronger build opportunity and may award Gold or
Refinement Tokens. Its reward must be visibly stronger than an ordinary
Normal reward without bypassing all future decisions.

The Boss presents three Rule Breaker choices. A Rule Breaker may change a base
rule dimension such as copy limits, Settlement Capacity, Reserve rules,
Complete Hand rules, TP carry, Yaku interaction or Draw Actions. Rule Breakers
remain data definitions and use explicit extension points when a new rule
dimension is genuinely required.

### 6.4 Shop

The Shop:

- exposes a deterministic set of approximately five offers;
- sells Relics, Run Techniques and special offers;
- has a limited configured refresh allowance;
- refreshes only unpurchased offers;
- keeps purchased slots visibly SOLD; and
- uses the Shop RNG stream for offer selection.

Offer availability and purchase state are part of RunState and the Suspend
Snapshot.

### 6.5 Workshop

The Workshop has stable services and no random refresh. It supports the
representative Phase 2 services:

- Remove a Tile;
- Transform a Tile;
- Add or Replace a Tile Modifier;
- Duplicate a Tile; and
- one high-tier Refinement Token service.

The Workshop validates Gold, Refinement Tokens, pool minimums, copy limits and
service availability through Commands. It never mutates Tile Pool state
directly from UI code.

### 6.6 Events

Each Event presents explicit choices and uses Event Commands. The six Phase 2
Event identities are:

- base.event.tile_surgery — refinement trade;
- base.event.risk_bargain — immediate risk for a stronger future reward;
- base.event.gold_exchange — Gold/resource opportunity cost;
- base.event.map_reveal — deterministic information gain;
- base.event.contract_clause — a temporary or run-scoped modifier; and
- base.event.rule_memory — a rare rule or Yaku-oriented choice.

Events should create systemic trades and risk decisions rather than generic
free Gold rewards.

## 7. Deterministic RNG and replay inputs

The existing DomainRngStreams class remains the sole deterministic RNG
subsystem. It currently contains Combat, DrawWall and Enemy streams. Phase 2
extends that same abstraction and snapshot/restore contract with:

- Map;
- Reward;
- Shop;
- Event; and
- Cosmetic.

Cosmetic randomness must never advance a gameplay stream.

Every random result must be derived from:

- the run seed;
- content version;
- the appropriate named stream;
- stable domain inputs; and
- the current stream state.

Accepted Commands record their stable payload, command type, sequence index,
checkpoint state hash and complete RNG snapshot. Preview Commands, rejected
Commands and presentation events are not authoritative replay inputs.

## 8. Battle integration

### 8.1 Encounter factory

RunDomain creates a BattleDomain from data-driven EnemyDefinition and
EncounterDefinition content. The factory provides:

- enemy identity and initial HP;
- Pressure limit and configured battle values;
- Intent Graph;
- Character/Contract/Relic/Technique/Rule Breaker context;
- contamination grammar/configuration;
- content registry and deterministic RNG streams; and
- the current RunState-derived Tile Pool and persistent state.

The factory must not contain one-off hardcoded branches for each enemy.

### 8.2 Normal enemy coverage

The four Normal enemy definitions cover:

1. visible Pressure/tempo attack;
2. Draw Wall, Fatigue or Starvation disruption;
3. Reserve/Integrity pressure; and
4. battle-only Contamination injection.

The Settlement/Yaku/Complete Hand disruption role may be represented by the
Elite or by a fifth Normal variant if coverage tests show that four Normal
definitions cannot demonstrate it without duplication.

The Elite combines two of the Normal pressures and has a stronger reward.

### 8.3 Multi-phase Boss

The Boss is one continuous battle with three public Intent Graph phases:

1. Tempo — visible Pressure escalation;
2. Table Interference — Draw, Contamination or Reserve disruption; and
3. Rule Breaker — a bounded change to a table rule or settlement opportunity.

Boss phase changes occur at explicit queue or state boundaries and are recorded
as Domain events. They do not depend on animation timing.

## 9. Contamination

Phase 2 adds a small shared Contamination grammar, initially two to four
content types rather than one custom curse per enemy.

Every contaminated TileInstance records:

- TileOrigin;
- TileLifetime;
- contamination identity and configured effect;
- whether it can be Exhausted or Purged; and
- battle cleanup behavior.

Contamination is normally battle-only. Battle-end cleanup is a lifecycle
operation and must not trigger ordinary reward or acquisition effects.

Exhaust, Purge and Remove remain distinct operations:

- Exhaust moves a tile to the battle Exhaust zone;
- Purge removes a tile from the active battle lifecycle according to the
  configured rule; and
- Remove changes the persistent Tile Pool through a Workshop or explicit
  effect.

## 10. Content model and Phase 2 catalog

### 10.1 Definition types

Phase 2 adds typed Definition Resources for:

- CharacterDefinition;
- ContractDefinition;
- RelicDefinition;
- TechniqueDefinition;
- TileModifierDefinition;
- EnemyDefinition;
- EncounterDefinition;
- EventDefinition;
- MapDefinition and MapNodeDefinition;
- RewardPoolDefinition; and
- RuleBreakerDefinition.

All definitions inherit stable ContentDefinition validation, declare namespaced
IDs and list referenced content IDs. ContentRegistry validates uniqueness,
references and type-specific constraints at boot and in tests.

Definitions contain declarative Effects, Conditions, Targets, DurationSpecs,
StackPolicies or Intent Graph configuration wherever possible. A
CustomEffectHandler is an internal escape hatch, not the default content path.

### 10.2 Stable ID policy

Existing prototype definitions and tests retain their prototype.* IDs and
behavior. They are compatibility fixtures and may remain registered for
content-version compatibility.

New production slice content uses stable base.* IDs. The Phase 2 content
version is content.slice.v1. No existing prototype ID is renamed as part of
Phase 2. If a production-facing alias is required, it must resolve to one
canonical definition and be covered by content-version validation.

### 10.3 Characters

The two Character definitions are:

| ID | Mechanical identity | Required coverage |
| --- | --- | --- |
| base.character.sequence | Sequence-oriented onboarding and flexible Partial Settlement | Starting Tile Pool bias, Starting Relic, Core Technique and one signature passive |
| base.character.reserve | Reserve/Integrity and Yaku-planning identity | Starting Tile Pool bias, Starting Relic, Core Technique and one signature passive |

Characters bias the run but do not rewrite base Mahjong grammar.

The Character Core Techniques are:

- base.technique.core.sequence_line;
- base.technique.core.reserve_ledger.

### 10.4 Contracts

The three Contract definitions are:

| ID | Tradeoff family | Required behavior |
| --- | --- | --- |
| base.contract.pressure | Pressure/tempo | A visible Pressure risk in exchange for a meaningful reward or tempo advantage |
| base.contract.pool_bias | Tile Pool/Yaku bias | A stronger starting direction with reduced flexibility or an explicit composition cost |
| base.contract.refinement_debt | Economy/map/refinement | A visible Gold, Token or route cost in exchange for stronger refinement or map opportunity |

Exact numerical tradeoffs are content data. Contracts must be stronger than
cosmetic modifiers and weaker than Boss Rule Breakers.

### 10.5 Yaku

The eight existing representative Yaku remain behaviorally stable:

- prototype.yaku.sequence_path;
- prototype.yaku.triplet_foundation;
- prototype.yaku.honor_signal;
- prototype.yaku.unified_suit;
- prototype.yaku.standard_complete_hand;
- prototype.yaku.seven_pairs;
- prototype.yaku.quad_foundry; and
- prototype.yaku.mixed_table.

The two new production Yaku are:

| ID | Progress model | Mechanical purpose |
| --- | --- | --- |
| base.yaku.pair_foundation | Pattern Count, Pair | Makes Pair progress and Complete Hand preparation visible as a build direction |
| base.yaku.bamboo_concentration | Suit Concentration, Bamboo | Provides a second suit-concentration direction distinct from the existing Characters path |

The additions must use existing typed YakuProgressResult and score contribution
hooks unless a tested, reusable progress model is needed by more than one
content item.

### 10.6 Relics

The lower-bound Relic roster is:

1. base.relic.open_hand — early Draw/Hand consistency;
2. base.relic.sequence_lens — Sequence contribution support;
3. base.relic.triplet_lens — Triplet/Quad contribution support;
4. base.relic.yaku_notebook — Yaku progress information;
5. base.relic.reserve_sleeve — Reserve capacity or Reserve access;
6. base.relic.integrity_seal — Integrity preservation;
7. base.relic.calm_pressure — Pressure mitigation;
8. base.relic.fatigue_buffer — Draw exhaustion mitigation;
9. base.relic.clean_table — Contamination cleanup support;
10. base.relic.wall_survey — Draw Wall information;
11. base.relic.reward_pivot — reward draft pivot support;
12. base.relic.skip_stipend — Skip opportunity value;
13. base.relic.shop_ledger — Shop opportunity cost;
14. base.relic.workshop_kit — Workshop service value;
15. base.relic.elite_bounty — Elite risk/reward;
16. base.relic.complete_hand_insurance — Complete Hand/Recovery support;
17. base.relic.contamination_filter — contamination resistance; and
18. base.relic.rule_memory — temporary Rule Breaker or phase information.

Each Relic must use typed Effects or existing resolver interfaces. Relics must
not call presentation code.

### 10.7 Run Techniques

The lower-bound Run Technique roster is:

- base.technique.draw_surge;
- base.technique.reserve_exchange;
- base.technique.settlement_focus;
- base.technique.stability_breath;
- base.technique.pressure_break;
- base.technique.clean_table;
- base.technique.yaku_insight; and
- base.technique.reaction_guard.

The roster must cover active, settlement and reaction timings. TP costs,
charges and durations remain data-tunable.

### 10.8 Tile Modifiers

The five Tile Modifier identities are:

- base.modifier.flexible_identity;
- base.modifier.reserve_bound;
- base.modifier.settlement_focus;
- base.modifier.recycling;
- base.modifier.clean_surface.

The default remains one permanent Modifier per TileInstance, with explicit
exceptions represented in the definition.

### 10.9 Enemies and Boss

The four Normal enemy identities are:

- base.enemy.pressure_sentinel;
- base.enemy.wall_taxer;
- base.enemy.integrity_collector; and
- base.enemy.contaminator.

The Elite identity is:

- base.enemy.ledger_hunter.

The multi-phase Boss identity is:

- base.boss.table_breaker.

Each enemy exposes a public Intent Graph. Conditions may inspect only public
battle state. Weighted transitions use the Enemy RNG stream and remain
replay-verifiable.

### 10.10 Events

The six Event identities are:

- base.event.tile_surgery;
- base.event.risk_bargain;
- base.event.gold_exchange;
- base.event.map_reveal;
- base.event.contract_clause; and
- base.event.rule_memory.

Each Event has at least two legal choices or one choice plus an explicit Skip/
Leave option where the event design calls for risk. Choices are Commands and
must produce factual Domain events.

## 11. Persistence and Suspend/Resume

### 11.1 DTOs

Phase 2 implements explicit versioned DTOs:

- Snapshot DTO schema v1;
- SuspendSnapshot;
- MetaProgressSnapshot;
- RunRecord;
- ReplayRecord; and
- any nested RunState, MapState, ShopState, WorkshopState, EventState and
  BattleSnapshot DTOs required to reconstruct the Domain.

Every persisted DTO includes:

- schema_version;
- game_version;
- content_version;
- save_kind;
- run identifier and seed;
- authoritative state;
- RNG stream states; and
- checkpoint metadata.

Runtime Resource and Node graphs are never serialized as the long-term save
protocol.

### 11.2 Stable checkpoints

The automatic Suspend Save is written only at stable boundaries:

- Map node;
- Battle start;
- Turn start;
- Draw Action boundary;
- after a complete Settlement Window;
- after full Enemy Intent resolution;
- stable Shop/Workshop state; and
- Event choice before or after resolution.

There is one continuation Suspend Save, not rollback. Saving may not occur
mid-Effect Queue, Reaction Window, Pattern resolution or Boss transition.

### 11.3 Load pipeline

Loading follows:

    Parse DTO -> Migrate -> Validate -> Resolve Content IDs -> Reconstruct Domain State

Migration infrastructure is implemented even though Phase 2 initially has only
schema v1. Migrations are sequential, not pairwise for every historical
version.

The load validator rejects:

- unsupported schema or content version;
- duplicate or missing stable IDs;
- invalid TileInstance zone ownership;
- invalid current RunPhase;
- invalid map path or node;
- invalid Shop/Workshop purchase state;
- invalid RNG stream data; and
- snapshots that would resume in an unstable boundary.

### 11.4 Replay

Run Replay extends the current battle Replay baseline. It records accepted
player Commands with stable IDs and payloads, plus checkpoint hashes and RNG
snapshots. Replaying the same seed, content version and accepted Commands must
reproduce:

- map payloads and reveal state;
- Gold, Tokens and offer state;
- Tile Pool and build state;
- battle outcomes and Domain events;
- save/resume continuation; and
- terminal Run Summary data.

## 12. Presentation and onboarding

Phase 2 includes a thin playable presentation path for:

- Character and Contract selection;
- Map;
- Battle;
- reward draft;
- Shop;
- Workshop;
- Event choice;
- Boss reward; and
- Run Summary.

The UI reads Domain snapshots and Domain events. It never writes authoritative
state directly.

Every action supports:

- focus navigation;
- confirm;
- cancel/back; and
- context/details.

Dragging may be an optional shortcut but is never required.

The first real Run teaches:

1. Draw, Sequence/Triplet and Partial Settlement;
2. TP and Core Technique;
3. Reserve and Integrity;
4. Yaku Progress and Complete Hand; and
5. Contamination and advanced Intent.

The tutorial uses the real CombatEngine and RunDomain. TutorialProgress is
persisted separately from Assist Level and may be reset or disabled.

## 13. Testing and exit evidence

### 13.1 Required test layers

Phase 2 adds focused tests for:

- RunState and RunPhase transitions;
- Map topology, visibility and deterministic payload selection;
- Character/Contract initialization;
- reward drafts and Skip;
- Gold, Refinement Tokens, Shop and Workshop;
- Event choice Commands;
- Battle factory and encounter content;
- Contamination lifecycle;
- run-level Suspend/Resume round trips;
- schema validation and migration harness;
- run-level Replay determinism;
- content registry and No-Core-Code Content Test;
- onboarding smoke flow; and
- controller/focus integration.

Tests must include rejection cases and verify that rejected or preview Commands
do not mutate state or RNG.

### 13.2 Determinism evidence

At minimum, the exit review runs:

1. the same seed and accepted Command sequence twice;
2. the same run with a Suspend/Resume at every stable checkpoint;
3. the same run through Replay verification; and
4. seeded map, reward, Shop and Event scenarios with the same content version.

The runs must produce identical checkpoint hashes, RNG states, terminal
outcomes and relevant Domain event data.

### 13.3 No-Core-Code Content Test

Before Phase 2 exit, add each of the following without modifying core
CombatEngine, DrawResolver, SettlementResolver or EffectQueue logic:

- one new Relic;
- one new Technique;
- one new Yaku;
- one new Normal enemy; and
- one new Event.

The additions must use Definition Resources, typed Effects or Intent Graph
configuration, stable IDs and content-pool registration. A failure indicates
that the missing extension point must be addressed before the slice is
considered architecture-complete.

### 13.4 Exit gate

Phase 2 is complete only when:

- a Mahjong-new player can finish onboarding and independently operate the
  main loop;
- both Characters create visibly different planning patterns;
- Pressure/tempo, Tile Pool/Yaku bias and economy/refinement Contracts create
  meaningful tradeoffs;
- Partial, Complete and Hybrid strategies all appear in successful seeded
  scenarios;
- the map offers meaningful route choices;
- Shop and Workshop create non-trivial Gold decisions;
- the Elite reward creates a noticeable build opportunity;
- Boss phases require adaptation rather than only higher damage;
- Suspend/Resume preserves future RNG outcomes exactly;
- Replay verification reports no unexplained divergence;
- content validation and the No-Core-Code Content Test pass;
- controller/focus smoke coverage passes;
- no frequent invalid state, unresolved queue/reaction boundary, infinite loop
  or soft-lock is known; and
- the full repository test runner passes with no parse, load or script errors.

## 14. Implementation sequencing

The eventual Phase 2 ticket graph must preserve these dependency edges:

1. Content definition, registry and DTO foundations.
2. RunState, RunDomain, RunPhase and run-level Commands.
3. Deterministic stream extension and Map definition/navigation.
4. Battle encounter factory and Run-to-Battle result handoff.
5. Reward drafts, Gold, Refinement Tokens and post-battle transitions.
6. Shop, Workshop and Event state/Commands.
7. Contamination grammar and representative content.
8. SuspendSnapshot, load validation and migration infrastructure.
9. Run Replay and save/resume equivalence.
10. Minimal presentation flow, onboarding and controller/focus support.
11. Full lower-bound content catalog and No-Core-Code Content Test.
12. Phase 2 exit review.

Each implementation ticket must be self-contained, declare its blocking edges,
use focused tests, run the full Godot suite, complete Standards and Spec
review, and make one focused commit. Ticket creation is a separate step from
this specification.

## 15. Intentionally open tuning

The following remain intentionally data-tunable and must not be hard-coded as
architecture:

- starting Tile Pool size and exact composition weights;
- MinimumPoolSize and BattleActiveFloor;
- Draw Actions and Settlement Capacity;
- TP income, caps and decay;
- Reserve capacity, Integrity and decay;
- Pressure Limit and encounter pressure curves;
- Fatigue and Starvation numerical escalation;
- Pattern, Yaku, Damage and Stability values;
- Character and Contract numerical tradeoffs;
- Relic, Technique and Modifier numerical values;
- Shop prices and refresh costs;
- Workshop prices and Token costs;
- reward weights and offer weights;
- enemy HP, Intent values and phase thresholds;
- exact node payload weights; and
- tutorial pacing values.

These values are tuned through deterministic simulations, telemetry and
playtests after the architecture and acceptance tests are in place.
