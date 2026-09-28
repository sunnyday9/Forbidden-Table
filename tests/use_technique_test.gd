class_name UseTechniqueTest
extends RefCounted

const AlphaActTwoCatalogScript = preload("res://src/content/catalogs/alpha_act_two_catalog.gd")
const AlphaScaleCatalogScript = preload("res://src/content/catalogs/alpha_scale_catalog.gd")
const MetaProgressStateScript = preload("res://src/domain/run/meta_progress_state.gd")
const ChooseCharacterCommandScript = preload("res://src/domain/commands/choose_character_command.gd")
const ChooseContractCommandScript = preload("res://src/domain/commands/choose_contract_command.gd")
const SelectMapNodeCommandScript = preload("res://src/domain/commands/select_map_node_command.gd")
const UseTechniqueCommandScript = preload("res://src/domain/commands/use_technique_command.gd")
const ContaminationDefinitionScript = preload("res://src/domain/tiles/contamination_definition.gd")
const ContentRegistryScript = preload("res://src/content/registry/content_registry.gd")
const DomainEventScript = preload("res://src/domain/events/domain_event.gd")
const Phase2CatalogScript = preload("res://src/content/catalogs/phase_2_catalog.gd")
const ReplayCommandFactoryScript = preload("res://src/infrastructure/replay/replay_command_factory.gd")
const RunDomainScript = preload("res://src/domain/run/run_domain.gd")
const RunTileInstanceRecordScript = preload("res://src/domain/run/run_tile_instance_record.gd")
const TileZoneScript = preload("res://src/domain/tiles/tile_zone.gd")

const CHARACTER_ID := "base.character.sequence"
const CONTRACT_ID := "base.contract.pressure"
const MAP_NODE_ID := "base.map_node.normal.left"

func run() -> Array[String]:
	var failures: Array[String] = []
	test_active_technique_cost_effect_and_replay(failures)
	test_invalid_technique_use_is_non_mutating(failures)
	test_passive_technique_resolves_at_battle_setup(failures)
	test_reaction_target_and_settlement_timing(failures)
	test_core_technique_uses_character_binding(failures)
	return failures

func test_active_technique_cost_effect_and_replay(failures: Array[String]) -> void:
	var technique_id := AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS[0]
	var damage_technique_id := AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS[5]
	var owned_techniques: Array = [technique_id, damage_technique_id]
	var first_domain := _prepared_domain("technique.active", owned_techniques)
	var second_domain := _prepared_domain("technique.active", owned_techniques)
	if first_domain.current_battle == null or second_domain.current_battle == null:
		assert_true(false, "the active Technique fixtures enter a Battle", failures)
		return
	first_domain.current_battle.combat_state.tp = 2
	second_domain.current_battle.combat_state.tp = 2
	var command := UseTechniqueCommandScript.new("technique.active.use", technique_id)
	var first_result = first_domain.execute(command)
	var second_result = second_domain.execute(UseTechniqueCommandScript.new("technique.active.use", technique_id))

	assert_true(first_result.accepted, "an owned Active Technique resolves through RunDomain", failures)
	assert_true(first_domain.current_battle.combat_state.tp == 1, "the Active Technique spends its authored TP cost", failures)
	assert_true(first_domain.current_battle.combat_state.stability == 1, "the Active Technique applies its typed Stability effect", failures)
	assert_true(_has_event(first_result.events, DomainEventScript.TP_CHANGED), "Technique use emits its TP cost event", failures)
	assert_true(_has_event(first_result.events, DomainEventScript.TECHNIQUE_USED), "Technique use emits its factual usage event", failures)
	assert_true(first_result.to_dictionary() == second_result.to_dictionary(), "same seed and Technique command reproduce identical events and checkpoints", failures)
	var recorded = first_domain.replay_record.commands.back()
	var reconstructed = ReplayCommandFactoryScript.from_record(recorded)
	assert_true(reconstructed is UseTechniqueCommandScript, "Replay reconstructs UseTechniqueCommand", failures)
	assert_true(reconstructed != null and reconstructed.to_dictionary() == command.to_dictionary(), "Replay preserves Technique and target IDs", failures)
	var battle_snapshot: Dictionary = first_domain.current_battle.checkpoint()
	assert_true(battle_snapshot.get("combat_state", {}).has("next_effect_sequence_index"), "battle checkpoints persist the next effect sequence after a Technique", failures)
	assert_true(second_domain.current_battle.restore_checkpoint(battle_snapshot), "a battle checkpoint restores after Technique use", failures)
	first_domain.current_battle.combat_state.tp = 3
	second_domain.current_battle.combat_state.tp = 3
	var first_followup = first_domain.execute(UseTechniqueCommandScript.new("technique.active.followup", damage_technique_id))
	var second_followup = second_domain.execute(UseTechniqueCommandScript.new("technique.active.followup", damage_technique_id))
	assert_true(first_followup.to_dictionary() == second_followup.to_dictionary(), "post-resume Technique events retain deterministic sequence indices", failures)

func test_invalid_technique_use_is_non_mutating(failures: Array[String]) -> void:
	var technique_id := AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS[0]
	var unowned_domain := _prepared_domain("technique.unowned", [])
	var unowned_before: Dictionary = unowned_domain.current_battle.checkpoint()
	var unowned_result = unowned_domain.execute(UseTechniqueCommandScript.new("technique.unowned.use", technique_id))
	assert_true(not unowned_result.accepted and unowned_result.validation.code == "TECHNIQUE_NOT_OWNED", "an unowned Technique is rejected with a specific validation code", failures)
	assert_true(unowned_domain.current_battle.checkpoint() == unowned_before, "rejecting an unowned Technique leaves Battle state unchanged", failures)

	var low_tp_domain := _prepared_domain("technique.low_tp", [technique_id])
	var low_tp_before: Dictionary = low_tp_domain.current_battle.checkpoint()
	var low_tp_rng_before: Dictionary = low_tp_domain.rng_snapshot()
	var low_tp_result = low_tp_domain.execute(UseTechniqueCommandScript.new("technique.low_tp.use", technique_id))
	assert_true(not low_tp_result.accepted and low_tp_result.validation.code == "INSUFFICIENT_TP", "insufficient TP is rejected before Technique effects run", failures)
	assert_true(low_tp_domain.current_battle.checkpoint() == low_tp_before and low_tp_domain.rng_snapshot() == low_tp_rng_before, "insufficient TP leaves Battle state and RNG unchanged", failures)

	var unknown_domain := _prepared_domain("technique.unknown", [])
	var unknown_result = unknown_domain.execute(UseTechniqueCommandScript.new("technique.unknown.use", "alpha.technique.missing"))
	assert_true(not unknown_result.accepted and unknown_result.validation.code == "INVALID_TECHNIQUE_ID", "an unknown Technique is rejected explicitly", failures)

func test_passive_technique_resolves_at_battle_setup(failures: Array[String]) -> void:
	var domain := _prepared_domain("technique.passive", [AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS[2]])
	if domain.current_battle == null:
		assert_true(false, "the Passive Technique fixture enters a Battle", failures)
		return
	assert_true(domain.current_battle.combat_state.reserve_capacity == 4, "the Passive Technique applies its typed Reserve capacity effect at setup", failures)
	assert_true(domain.current_battle.reserve_service.reserve_capacity == 4, "the Passive Technique keeps Reserve service capacity synchronized", failures)
	assert_true(_has_capacity_event(domain.current_battle.setup_events, "reserve_capacity", 4), "Passive setup exposes the capacity change event", failures)

func test_reaction_target_and_settlement_timing(failures: Array[String]) -> void:
	var reaction_id := AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS[3]
	var reaction_domain := _prepared_domain("technique.reaction", [reaction_id])
	if reaction_domain.current_battle == null:
		assert_true(false, "the Reaction Technique fixture enters a Battle", failures)
		return
	var contamination := ContaminationDefinitionScript.new("technique.test.contamination", {}, "ENEMY", "BATTLE", true, true)
	var injected = reaction_domain.current_battle.contamination_service.inject_contamination(
		"technique.target.tile",
		"base.tile.characters.1",
		contamination,
		TileZoneScript.DRAW_WALL,
	)
	assert_true(injected.is_accepted(), "the Reaction Technique test has a contaminated tile target", failures)
	reaction_domain.current_battle.combat_state.tp = 2
	var target_ids: Array[String] = reaction_domain.current_battle.technique_target_instance_ids(reaction_id)
	assert_true(target_ids == ["technique.target.tile"], "target discovery exposes eligible contaminated tile IDs", failures)
	var reaction_result = reaction_domain.execute(UseTechniqueCommandScript.new("technique.reaction.use", reaction_id, "technique.target.tile"))
	assert_true(reaction_result.accepted, "an owned Reaction Technique resolves against its selected tile", failures)
	assert_true(reaction_domain.current_battle.zones.contains_in_zone("technique.target.tile", TileZoneScript.PURGED), "the Reaction Technique applies its typed contamination cleanup", failures)

	var settlement_id := AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS[4]
	var settlement_domain := _prepared_domain("technique.settlement", [settlement_id], CHARACTER_ID, [
		"base.tile.characters.1", "base.tile.characters.1", "base.tile.characters.1",
	])
	var settlement_before: Dictionary = settlement_domain.current_battle.checkpoint()
	var settlement_result = settlement_domain.execute(UseTechniqueCommandScript.new("technique.settlement.use", settlement_id))
	assert_true(not settlement_result.accepted and settlement_result.validation.code == "TECHNIQUE_TIMING_UNAVAILABLE", "a Settlement Technique is rejected outside an open settlement window", failures)
	assert_true(settlement_domain.current_battle.checkpoint() == settlement_before, "unavailable Settlement timing leaves Battle state unchanged", failures)
	for tile_id in ["technique.settlement.tile.1", "technique.settlement.tile.2", "technique.settlement.tile.3"]:
		settlement_domain.current_battle.zones.transfer(tile_id, TileZoneScript.DRAW_WALL, TileZoneScript.HAND)
	assert_true(settlement_domain.current_battle.settlement_window.open(), "a valid hand pattern opens its Settlement Window", failures)
	settlement_domain.current_battle.combat_state.tp = 2
	var settlement_use = settlement_domain.execute(UseTechniqueCommandScript.new("technique.settlement.open.use", settlement_id))
	assert_true(settlement_use.accepted, "an owned Settlement Technique resolves during its authored timing", failures)
	assert_true(settlement_domain.current_battle.combat_state.settlement_capacity == 3, "the Settlement Technique changes the Battle capacity", failures)
	assert_true(settlement_domain.current_battle.settlement_window.settlement_capacity().maximum == 3, "the Settlement Window remains synchronized with its new capacity", failures)

func test_core_technique_uses_character_binding(failures: Array[String]) -> void:
	var domain := _prepared_domain("technique.core", [], AlphaScaleCatalogScript.CHARACTER_ID)
	if domain.current_battle == null:
		assert_true(false, "the Core Technique fixture enters a Battle", failures)
		return
	var core_id := AlphaScaleCatalogScript.CORE_TECHNIQUE_ID
	var result = domain.execute(UseTechniqueCommandScript.new("technique.core.use", core_id))
	assert_true(result.accepted, "the selected Character grants use of its bound Core Technique", failures)
	assert_true(domain.current_battle.combat_state.tp == 0 and domain.current_battle.combat_state.stability == 1, "the zero-cost Core Technique resolves without spending TP", failures)

func _prepared_domain(
	run_id: String,
	technique_ids: Array,
	character_id: String = CHARACTER_ID,
	tile_definition_ids: Array = [],
) -> RunDomain:
	var registry = ContentRegistryScript.new()
	Phase2CatalogScript.register_all(registry)
	AlphaActTwoCatalogScript.register_all(registry)
	AlphaScaleCatalogScript.register_all(registry)
	var domain = RunDomainScript.new_alpha_run(run_id, 7319, registry, "", null, null, MetaProgressStateScript.all_unlocked_test_profile())
	domain.execute(ChooseCharacterCommandScript.new("%s.character" % run_id, character_id))
	domain.execute(ChooseContractCommandScript.new("%s.contract" % run_id, CONTRACT_ID))
	for technique_id in technique_ids:
		domain.state.build_ownership.run_technique_ids.append(str(technique_id))
	for index in tile_definition_ids.size():
		domain.state.tile_pool.add_tile_instance(RunTileInstanceRecordScript.new(
			"%s.tile.%d" % [run_id, index + 1],
			str(tile_definition_ids[index]),
			"RUN",
			"RUN",
		))
	domain.execute(SelectMapNodeCommandScript.new("%s.map" % run_id, MAP_NODE_ID))
	return domain

func _has_event(events: Array, event_type: String) -> bool:
	for event in events:
		if event.event_type == event_type:
			return true
	return false

func _has_capacity_event(events: Array, capacity_id: String, value: int) -> bool:
	for event in events:
		if event.event_type == DomainEventScript.CAPACITY_CHANGED and event.data.get("capacity", "") == capacity_id and int(event.data.get("value", -1)) == value:
			return true
	return false

func assert_true(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("ASSERTION FAILED: " + message)
		push_error("ASSERTION FAILED: " + message)
