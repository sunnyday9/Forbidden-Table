class_name AlphaScaleContentTest
extends RefCounted

const AlphaActTwoCatalogScript = preload("res://src/content/catalogs/alpha_act_two_catalog.gd")
const AlphaScaleCatalogScript = preload("res://src/content/catalogs/alpha_scale_catalog.gd")
const ChooseCharacterCommandScript = preload("res://src/domain/commands/choose_character_command.gd")
const ChooseContractCommandScript = preload("res://src/domain/commands/choose_contract_command.gd")
const CompleteHandInterpretationScript = preload("res://src/domain/mahjong/complete_hand/complete_hand_interpretation.gd")
const ContentRegistryScript = preload("res://src/content/registry/content_registry.gd")
const ContractDefinitionScript = preload("res://src/content/definitions/contract_definition.gd")
const DomainRngStreamsScript = preload("res://src/infrastructure/rng/domain_rng_streams.gd")
const PatternCandidateScript = preload("res://src/domain/mahjong/pattern/pattern_candidate.gd")
const PatternEvaluatorScript = preload("res://src/domain/mahjong/pattern/pattern_evaluator.gd")
const Phase2CatalogScript = preload("res://src/content/catalogs/phase_2_catalog.gd")
const EncounterDefinitionScript = preload("res://src/content/definitions/encounter_definition.gd")
const MetaProgressStateScript = preload("res://src/domain/run/meta_progress_state.gd")
const RelicDefinitionScript = preload("res://src/content/definitions/relic_definition.gd")
const RunDomainScript = preload("res://src/domain/run/run_domain.gd")
const RunEconomyScript = preload("res://src/domain/run/run_economy.gd")
const RunPhaseScript = preload("res://src/domain/run/run_phase.gd")
const RunStateScript = preload("res://src/domain/run/run_state.gd")
const RunPresentationControllerScript = preload("res://src/presentation/run/run_presentation_controller.gd")
const WorkshopStateScript = preload("res://src/domain/run/workshop_state.gd")
const RewardOptionScript = preload("res://src/domain/run/reward_option.gd")
const SettledPatternScript = preload("res://src/domain/mahjong/settlement/settled_pattern.gd")
const ShopOfferSelectorScript = preload("res://src/domain/run/shop_offer_selector.gd")
const TechniqueDefinitionScript = preload("res://src/content/definitions/technique_definition.gd")
const TileInstanceScript = preload("res://src/domain/tiles/tile_instance.gd")
const YakuDefinitionScript = preload("res://src/content/definitions/yaku_definition.gd")
const YakuEvaluatorScript = preload("res://src/domain/mahjong/yaku/yaku_evaluator.gd")

func run() -> Array[String]:
	var failures: Array[String] = []
	test_cumulative_counts_and_registry_validation(failures)
	test_act_two_relic_availability_and_shared_techniques(failures)
	test_character_binding_and_contract_rejection_are_authoritative(failures)
	test_new_contract_fields_drive_run_effects_and_player_signals(failures)
	test_each_added_yaku_progresses_and_scores_through_existing_hooks(failures)
	return failures

func test_cumulative_counts_and_registry_validation(failures: Array[String]) -> void:
	var registry = _registry()
	var validation = registry.validate()
	assert_true(validation.is_valid(), "the combined Phase 2, Act 2, and Alpha scale catalogs validate", failures)
	assert_true(AlphaScaleCatalogScript.all_character_ids().size() == 3, "Alpha exposes exactly three Characters", failures)
	assert_true(AlphaScaleCatalogScript.all_contract_ids().size() == 6, "Alpha exposes exactly six Contracts", failures)
	assert_true(_count_type(registry, YakuDefinitionScript) == 18, "Alpha reaches exactly eighteen cumulative Yaku", failures)
	assert_true(_count_type(registry, RelicDefinitionScript) == 36, "Alpha reaches exactly thirty-six cumulative Normal Relics", failures)
	assert_true(_count_run_techniques(registry) == 14, "Alpha reaches exactly fourteen obtainable Run Techniques", failures)
	assert_true(_count_type(registry, TechniqueDefinitionScript) == 3 + 14, "Alpha binds exactly three Core Techniques alongside fourteen Run Techniques", failures)
	assert_true(_count_modifier_definitions(registry) == 8, "Alpha reaches exactly eight Tile Modifiers", failures)
	var character = registry.resolve(AlphaScaleCatalogScript.CHARACTER_ID)
	assert_true(character.core_technique_id == AlphaScaleCatalogScript.CORE_TECHNIQUE_ID, "the new Character binds its matching Core Technique", failures)
	assert_true(character.signature_passive_id == AlphaScaleCatalogScript.PASSIVE_ID, "the new Character references its authored Signature Passive", failures)
	var core = registry.resolve(AlphaScaleCatalogScript.CORE_TECHNIQUE_ID)
	assert_true(core is TechniqueDefinitionScript and core.technique_kind == TechniqueDefinitionScript.CORE and core.tp_cost == 0, "the bound Core Technique is typed and has no Run Technique cost", failures)
	for relic_id in AlphaScaleCatalogScript.RELIC_IDS:
		var relic = registry.resolve(relic_id)
		assert_true(relic is RelicDefinitionScript and relic.available_from_act == 2, "%s is introduced in Act 2" % relic_id, failures)
	for contract_id in AlphaScaleCatalogScript.CONTRACT_IDS:
		var contract = registry.resolve(contract_id)
		assert_true(contract is ContractDefinitionScript and not contract.risk.is_empty() and not contract.reward.is_empty(), "%s declares both sides of its tradeoff" % contract_id, failures)
	var act_one_pool = registry.resolve(AlphaScaleCatalogScript.ACT_ONE_BUILD_POOL_ID)
	var act_two_pool = registry.resolve(AlphaScaleCatalogScript.ACT_TWO_BUILD_POOL_ID)
	var workshop_pool = registry.resolve(AlphaScaleCatalogScript.WORKSHOP_POOL_ID)
	assert_true(act_one_pool.entry_ids().size() == 18 + 14, "the Scale Act 1 Elite pool adds shared Techniques without introducing Act 2 Relics", failures)
	assert_true(act_two_pool.entry_ids().size() == 36 + 14, "the Scale Act 2 Elite pool contains the cumulative Relic and Technique roster", failures)
	assert_true(workshop_pool.entry_ids().size() == 8, "the Alpha Workshop pool exposes all eight Tile Modifiers", failures)
	assert_true(not act_one_pool.entry_ids().has(AlphaScaleCatalogScript.RELIC_IDS[0]), "Act 2 Relics are absent from the Act 1 Elite pool", failures)
	assert_true(act_two_pool.entry_ids().has(AlphaScaleCatalogScript.RELIC_IDS[0]), "Act 2 Elite rewards can offer the new Relic set", failures)

func test_act_two_relic_availability_and_shared_techniques(failures: Array[String]) -> void:
	var registry = _registry()
	var selector := ShopOfferSelectorScript.new()
	var economy := RunEconomyScript.new()
	var slots: Array = []
	for slot in range(80):
		slots.append(slot)
	var streams_act_one := DomainRngStreamsScript.new(4401)
	var act_one_state := RunStateScript.new("scale.shop.act-one", 4401, registry.content_version())
	act_one_state.act_index = 1
	var act_one_offers: Array = selector.create_offers(act_one_state, registry, streams_act_one.shop, "shop.act-one", 0, slots, {}, economy)
	var act_one_ids := _offer_content_ids(act_one_offers)
	assert_true(not _contains_any(act_one_ids, AlphaScaleCatalogScript.RELIC_IDS), "Act 1 Shops do not offer the Act 2 Relic package", failures)
	assert_true(_contains_any(act_one_ids, AlphaScaleCatalogScript.RUN_TECHNIQUE_IDS), "new Run Techniques share the Act 1 and Act 2 offer pool", failures)
	var streams_act_two := DomainRngStreamsScript.new(4402)
	var act_two_state := RunStateScript.new("scale.shop.act-two", 4402, registry.content_version())
	act_two_state.act_index = 2
	var act_two_offers: Array = selector.create_offers(act_two_state, registry, streams_act_two.shop, "shop.act-two", 0, slots, {}, economy)
	var act_two_ids := _offer_content_ids(act_two_offers)
	assert_true(_contains_any(act_two_ids, AlphaScaleCatalogScript.RELIC_IDS), "Act 2 Shops can offer the new Relic package", failures)

func test_character_binding_and_contract_rejection_are_authoritative(failures: Array[String]) -> void:
	var registry = _registry()
	var domain = _new_alpha_domain("scale.character", 4403, registry)
	var selected = domain.execute(ChooseCharacterCommandScript.new("scale.character.select", AlphaScaleCatalogScript.CHARACTER_ID))
	assert_true(selected.accepted, "the third Character is eligible through the Run-start selection command", failures)
	assert_true(domain.state.build_ownership.character_core_technique_id == AlphaScaleCatalogScript.CORE_TECHNIQUE_ID, "Character selection stores the bound Core Technique in Run build state", failures)
	assert_true(domain.state.build_ownership.owned_relic_ids == ["base.relic.rule_memory"], "Character selection grants its starting Relic once", failures)
	var before: Dictionary = domain.checkpoint()
	var rng_before: Dictionary = domain.rng_snapshot()
	var invalid = domain.execute(ChooseContractCommandScript.new("scale.contract.invalid", "alpha.contract.not-authored"))
	assert_true(not invalid.accepted and invalid.validation.code == "INVALID_CONTRACT_ID", "an unavailable Contract ID is rejected explicitly", failures)
	assert_true(domain.checkpoint() == before and domain.rng_snapshot() == rng_before, "an invalid Contract selection leaves Run state and RNG unchanged", failures)
	var contract = domain.execute(ChooseContractCommandScript.new("scale.contract.select", AlphaScaleCatalogScript.CONTRACT_IDS[2]))
	assert_true(contract.accepted and domain.state.contract_id == AlphaScaleCatalogScript.CONTRACT_IDS[2], "the sixth Contract is selectable through the existing Run-start command", failures)

func test_new_contract_fields_drive_run_effects_and_player_signals(failures: Array[String]) -> void:
	var registry = _registry()
	var encounter = registry.resolve("base.encounter.normal.left")
	var enemy = registry.resolve(encounter.enemy_ids[0])
	var expected_pressure := int(enemy.battle_values.get("initial_pressure", 0)) + int(encounter.battle_values.get("initial_pressure", 0))
	var expected_tp := int(enemy.battle_values.get("tp", 0)) + int(encounter.battle_values.get("tp", 0))
	var phase2_domain = _domain_with_contract(registry, "scale.contract.phase2", 4410, Phase2CatalogScript.CONTRACT_IDS[0], failures)
	var phase2_battle = phase2_domain.encounter_factory.create(phase2_domain.state, encounter.content_id, phase2_domain.rng_streams, EncounterDefinitionScript.NORMAL)
	assert_true(phase2_battle.combat_state.pressure == expected_pressure, "Phase 2 Contracts keep the authored battle-start Pressure", failures)
	assert_true(phase2_battle.combat_state.tp == expected_tp, "Phase 2 Contracts keep the authored battle-start TP", failures)
	assert_true(phase2_domain._elite_skip_gold_reward() == phase2_domain.economy.elite_skip_gold, "Phase 2 Elite Skip compensation remains unchanged", failures)
	assert_true(phase2_domain._workshop_price(WorkshopStateScript.REFINEMENT_TOKEN) == phase2_domain.economy.workshop_refinement_price, "Phase 2 Workshop refinement pricing remains unchanged", failures)
	assert_true(phase2_domain.state.gold == 0 and phase2_domain.state.refinement_tokens == 0, "Phase 2 Contract selection does not grant the new Alpha-only starting currency", failures)

	var quiet_domain = _domain_with_contract(registry, "scale.contract.quiet", 4411, AlphaScaleCatalogScript.CONTRACT_IDS[0], failures)
	var quiet_battle = quiet_domain.encounter_factory.create(quiet_domain.state, encounter.content_id, quiet_domain.rng_streams, EncounterDefinitionScript.NORMAL)
	assert_true(quiet_battle.combat_state.pressure == expected_pressure + 2, "Quiet Current adds two starting Pressure to every battle", failures)
	assert_true(quiet_battle.combat_state.tp == expected_tp + 1, "Quiet Current adds one starting TP to every battle", failures)
	var quiet_context: Dictionary = quiet_domain.reward_draft_selector._context(quiet_domain.state, registry)
	assert_true(quiet_context.preferred_tile_ids.has("base.tile.honors.east") and quiet_context.preferred_tile_ids.has("base.tile.honors.south"), "Quiet Current applies its authored Honor build bias", failures)
	var quiet_elite = quiet_domain.reward_draft_selector.create_elite_build_draft(
		quiet_domain.state,
		registry,
		quiet_domain.rng_streams.reward,
		"scale.quiet.elite",
		0,
		AlphaScaleCatalogScript.ACT_ONE_BUILD_POOL_ID,
		quiet_domain._elite_skip_gold_reward(),
		quiet_domain._alpha_contract_reward_integer("refinement_tokens_on_elite_skip"),
	)
	var quiet_skip = quiet_elite.options.filter(func(option): return option.kind == RewardOptionScript.SKIP)[0]
	assert_true(quiet_skip.refinement_token_delta == 1, "Quiet Current makes its Elite Skip Refinement Token reward explicit in the draft", failures)
	quiet_domain.state.reward_draft = quiet_elite
	quiet_domain.state.phase = RunPhaseScript.ELITE_REWARD
	var quiet_skip_result = quiet_domain.execute_choose_reward(quiet_elite.draft_id, quiet_skip.option_id)
	assert_true(quiet_skip_result.accepted and quiet_domain.state.refinement_tokens == 1, "choosing Quiet Current's Elite Skip grants the advertised Refinement Token", failures)

	var open_domain = _domain_with_contract(registry, "scale.contract.open", 4412, AlphaScaleCatalogScript.CONTRACT_IDS[1], failures)
	var open_selector = open_domain.reward_draft_selector
	var open_draft = open_selector.create_normal_draft(open_domain.state, registry, open_domain.rng_streams.reward, "scale.open.normal", 0, open_domain.economy.normal_skip_gold)
	var add_tile_options: Array = open_draft.options.filter(func(option): return option.kind == RewardOptionScript.ADD_TILE)
	assert_true(not add_tile_options.is_empty(), "Open Ledger keeps a playable normal reward tile choice", failures)
	for option in add_tile_options:
		var tile = registry.resolve(option.content_id)
		assert_true(tile != null and tile.suit == "characters", "Open Ledger removes off-Characters Add Tile choices", failures)
	var open_context: Dictionary = open_selector._context(open_domain.state, registry)
	assert_true(open_context.reward_tile_suit_bias == "characters", "Open Ledger directs normal reward bias toward Characters", failures)
	var open_ui_domain = _new_alpha_domain("scale.contract.open.ui", 4413, registry)
	open_ui_domain.execute(ChooseCharacterCommandScript.new("scale.contract.open.ui.character", AlphaScaleCatalogScript.CHARACTER_ID))
	var open_presentation := RunPresentationControllerScript.new(open_ui_domain)
	var open_action: Dictionary = open_presentation.action_descriptors().filter(func(action): return action.get("target_id", "") == AlphaScaleCatalogScript.CONTRACT_IDS[1])[0]
	assert_true(str(open_action.details.get("description", "")).contains("Sequence"), "Open Ledger exposes its Sequence Yaku signal in the Contract choice UI", failures)
	assert_true(open_context.preferred_tile_ids.has("base.tile.characters.4") and open_context.preferred_tile_ids.has("base.tile.characters.6"), "Open Ledger applies its authored Characters build bias", failures)

	var brittle_domain = _domain_with_contract(registry, "scale.contract.brittle", 4414, AlphaScaleCatalogScript.CONTRACT_IDS[2], failures)
	assert_true(brittle_domain.state.refinement_tokens == 1, "Brittle Compass grants one Refinement Token when selected", failures)
	assert_true(brittle_domain._elite_skip_gold_reward() == brittle_domain.economy.elite_skip_gold - 2, "Brittle Compass reduces Elite Skip Gold by two", failures)
	assert_true(brittle_domain._workshop_price(WorkshopStateScript.REFINEMENT_TOKEN) == brittle_domain.economy.workshop_refinement_price + 1, "Brittle Compass adds one Gold to Workshop refinement", failures)
	var brittle_context: Dictionary = brittle_domain.reward_draft_selector._context(brittle_domain.state, registry)
	assert_true(brittle_context.preferred_tile_ids.has("base.tile.dots.4") and brittle_context.preferred_tile_ids.has("base.tile.dots.6"), "Brittle Compass applies its authored Dots build bias", failures)
	assert_true(brittle_domain._alpha_contract_reward_flag("extra_modified_tile_choice"), "Brittle Compass enables its extra Modified Tile reward rule", failures)
	assert_true(not brittle_domain.state.tile_pool.tile_instances.is_empty() and not brittle_domain.reward_draft_selector._modifier_definitions(registry).is_empty(), "Brittle Compass has a tile/modifier candidate pool", failures)
	var brittle_draft = brittle_domain.reward_draft_selector.create_normal_draft(
		brittle_domain.state,
		registry,
		brittle_domain.rng_streams.reward,
		"scale.brittle.normal",
		0,
		brittle_domain.economy.normal_skip_gold,
		brittle_domain._alpha_contract_reward_flag("extra_modified_tile_choice"),
	)
	var modified_options: Array = brittle_draft.options.filter(func(option): return option.kind == RewardOptionScript.MODIFIED_TILE)
	assert_true(modified_options.size() == 2, "Brittle Compass adds a second distinct Modified Tile reward choice (got %d from %d tile instances and %d modifiers)" % [modified_options.size(), brittle_domain.state.tile_pool.tile_instances.size(), brittle_domain.reward_draft_selector._modifier_definitions(registry).size()], failures)
	var brittle_elite = brittle_domain.reward_draft_selector.create_elite_build_draft(
		brittle_domain.state,
		registry,
		brittle_domain.rng_streams.reward,
		"scale.brittle.elite",
		0,
		AlphaScaleCatalogScript.ACT_ONE_BUILD_POOL_ID,
		brittle_domain._elite_skip_gold_reward(),
		brittle_domain._alpha_contract_reward_integer("refinement_tokens_on_elite_skip"),
	)
	var brittle_skip = brittle_elite.options.filter(func(option): return option.kind == RewardOptionScript.SKIP)[0]
	assert_true(brittle_skip.gold_delta == brittle_domain.economy.elite_skip_gold - 2, "Brittle Compass's reduced Elite Skip compensation is visible in the draft", failures)

func _domain_with_contract(registry, run_id: String, seed: int, contract_id: String, failures: Array[String]):
	var domain = _new_alpha_domain(run_id, seed, registry)
	var character_result = domain.execute(ChooseCharacterCommandScript.new("%s.character" % run_id, AlphaScaleCatalogScript.CHARACTER_ID))
	assert_true(character_result.accepted, "%s can select the Alpha Character for Contract effect coverage" % run_id, failures)
	var contract_result = domain.execute(ChooseContractCommandScript.new("%s.contract" % run_id, contract_id))
	assert_true(contract_result.accepted, "%s can select the tested Contract" % run_id, failures)
	return domain

func _new_alpha_domain(run_id: String, seed: int, registry):
	return RunDomainScript.new_alpha_run(
		run_id,
		seed,
		registry,
		"",
		null,
		null,
		MetaProgressStateScript.all_unlocked_test_profile(),
	)

func test_each_added_yaku_progresses_and_scores_through_existing_hooks(failures: Array[String]) -> void:
	var registry = _registry()
	var evaluator := YakuEvaluatorScript.new(registry)
	var pattern_evaluator := PatternEvaluatorScript.new(registry)
	for definition_id in AlphaScaleCatalogScript.YAKU_IDS:
		var definition = registry.resolve(definition_id)
		var hand: Array = _hand_for(definition_id)
		var progress = evaluator.get_progress(definition_id, {"hand": hand, "reserve": []})
		assert_true(progress.stage == "COMPLETE", "%s reaches its authored progress condition" % definition_id, failures)
		var patterns: Array = pattern_evaluator.evaluate(hand)
		var selected = _local_pattern_for(definition, patterns)
		if definition.scope in [YakuDefinitionScript.LOCAL_SETTLEMENT, YakuDefinitionScript.BOTH]:
			var local = evaluator.resolve_local(SettledPatternScript.new(selected.pattern_type, selected.tile_instances), {"hand": hand})
			assert_true(_has_source(local, definition.local_score.get("source_id", "")), "%s pays through the existing Partial Settlement Yaku hook" % definition_id, failures)
		var interpretation := CompleteHandInterpretationScript.new("Standard", patterns, null, hand)
		if definition.scope in [YakuDefinitionScript.COMPLETE_HAND, YakuDefinitionScript.BOTH]:
			var complete = evaluator.resolve_complete(interpretation)
			assert_true(_has_source(complete, definition.complete_score.get("source_id", "")), "%s pays through the existing Complete Hand Yaku hook" % definition_id, failures)

func _registry():
	var registry = ContentRegistryScript.new()
	Phase2CatalogScript.register_all(registry)
	AlphaActTwoCatalogScript.register_all(registry)
	AlphaScaleCatalogScript.register_all(registry)
	return registry

func _hand_for(definition_id: String) -> Array:
	match definition_id:
		"alpha.yaku.double_sequence":
			return _tiles("yaku.double_sequence", [["base.tile.characters.1", 1], ["base.tile.characters.2", 1], ["base.tile.characters.3", 1], ["base.tile.characters.4", 1], ["base.tile.characters.5", 1], ["base.tile.characters.6", 1]])
		"alpha.yaku.triplet_row":
			return _tiles("yaku.triplet_row", [["base.tile.characters.1", 3], ["base.tile.bamboo.2", 3], ["base.tile.dots.3", 3]])
		"alpha.yaku.pair_archive":
			return _tiles("yaku.pair_archive", [["base.tile.characters.1", 2], ["base.tile.bamboo.2", 2]])
		"alpha.yaku.honor_chorus":
			return _tiles("yaku.honor_chorus", [["base.tile.honors.east", 3], ["base.tile.honors.south", 2]])
		"alpha.yaku.character_flow":
			return _suited_tiles("yaku.character_flow", "characters", 1, 9)
		"alpha.yaku.dotted_river":
			return _suited_tiles("yaku.dotted_river", "dots", 1, 9)
		"alpha.yaku.sequence_pair":
			return _tiles("yaku.sequence_pair", [["base.tile.characters.1", 1], ["base.tile.characters.2", 1], ["base.tile.characters.3", 1], ["base.tile.dots.5", 2]])
		"alpha.yaku.mixed_quartet":
			return _tiles("yaku.mixed_quartet", [["base.tile.characters.1", 1], ["base.tile.characters.2", 1], ["base.tile.characters.3", 1], ["base.tile.dots.2", 3], ["base.tile.bamboo.4", 4], ["base.tile.characters.8", 2], ["base.tile.bamboo.6", 1], ["base.tile.bamboo.7", 1], ["base.tile.bamboo.8", 1]])
	return []

func _tiles(prefix: String, groups: Array) -> Array:
	var result: Array = []
	var index := 0
	for group in groups:
		for _copy in int(group[1]):
			index += 1
			result.append(TileInstanceScript.new("%s.%03d" % [prefix, index], str(group[0])))
	return result

func _suited_tiles(prefix: String, suit: String, first_rank: int, last_rank: int) -> Array:
	var groups: Array = []
	for rank in range(first_rank, last_rank + 1):
		groups.append(["base.tile.%s.%d" % [suit, rank], 1])
	return _tiles(prefix, groups)

func _local_pattern_for(definition, patterns: Array):
	var preferred: Array = definition.progress_config.get("local_pattern_types", [])
	for pattern in patterns:
		if preferred.is_empty() or preferred.has(pattern.pattern_type):
			return pattern
	for pattern in patterns:
		return pattern
	return PatternCandidateScript.new("Sequence", [])

func _count_type(registry, script: Script) -> int:
	var count := 0
	for definition in registry.enumerate():
		if definition.get_script() == script:
			count += 1
	return count

func _count_run_techniques(registry) -> int:
	var count := 0
	for definition in registry.enumerate():
		if definition is TechniqueDefinitionScript and definition.technique_kind != TechniqueDefinitionScript.CORE:
			count += 1
	return count

func _count_modifier_definitions(registry) -> int:
	const ModifierDefinitionScript = preload("res://src/content/definitions/tile_modifier_definition.gd")
	var count := 0
	for definition in registry.enumerate():
		if definition is ModifierDefinitionScript:
			count += 1
	return count

func _offer_content_ids(offers: Array) -> Array[String]:
	var result: Array[String] = []
	for offer in offers:
		if offer != null:
			result.append(str(offer.content_id))
	return result

func _contains_any(values: Array, candidates: Array) -> bool:
	for candidate in candidates:
		if values.has(candidate):
			return true
	return false

func _has_source(contributions: Array, source_id: String) -> bool:
	for contribution in contributions:
		if contribution.source_id == source_id:
			return true
	return false

func assert_true(condition: bool, message: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("ASSERTION FAILED: " + message)
		push_error("ASSERTION FAILED: " + message)
