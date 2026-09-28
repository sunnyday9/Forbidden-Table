class_name AlphaActTwoCatalog
extends RefCounted

const ContentValidationReportScript = preload("res://src/content/validation/content_validation_report.gd")
const EnemyDefinitionScript = preload("res://src/content/definitions/enemy_definition.gd")
const EncounterDefinitionScript = preload("res://src/content/definitions/encounter_definition.gd")
const EventDefinitionScript = preload("res://src/content/definitions/event_definition.gd")
const EnemyIntentScript = preload("res://src/domain/combat/enemy_intent.gd")
const IntentGraphScript = preload("res://src/domain/combat/intent_graph.gd")
const IntentTransitionScript = preload("res://src/domain/combat/intent_transition.gd")
const PublicStateConditionScript = preload("res://src/domain/combat/public_state_condition.gd")
const Phase2CatalogScript = preload("res://src/content/catalogs/phase_2_catalog.gd")
const RewardPoolDefinitionScript = preload("res://src/content/definitions/reward_pool_definition.gd")
const RuleBreakerDefinitionScript = preload("res://src/content/definitions/rule_breaker_definition.gd")

const ACT_TWO_NORMAL_ENEMY_IDS := [
	"alpha.enemy.act_two.pressure_surveyor",
	"alpha.enemy.act_two.wall_broker",
	"alpha.enemy.act_two.reserve_sifter",
	"alpha.enemy.act_two.mirror_scribe",
]
const ACT_TWO_ELITE_ENEMY_ID := "alpha.enemy.act_two.tidekeeper"
const ACT_TWO_BOSS_ID := "alpha.boss.act_two.mirror_regent"
const ACT_TWO_NORMAL_ENCOUNTER_IDS := [
	"alpha.encounter.act_two.normal.intro",
	"alpha.encounter.act_two.normal.left",
	"alpha.encounter.act_two.normal.right",
	"alpha.encounter.act_two.normal.mid",
]
const ACT_TWO_ELITE_ENCOUNTER_ID := "alpha.encounter.act_two.elite"
const ACT_TWO_BOSS_ENCOUNTER_ID := "alpha.encounter.act_two.boss"
const ACT_TWO_EVENT_IDS := [
	"alpha.event.act_two.tile_surgery",
	"alpha.event.act_two.risk_bargain",
	"alpha.event.act_two.gold_exchange",
	"alpha.event.act_two.map_reveal",
	"alpha.event.act_two.contract_clause",
	"alpha.event.act_two.rule_memory",
]

const ACT_TWO_BOSS_RULE_BREAKER_IDS := [
	"alpha.rule_breaker.act_two.settlement_capacity",
	"alpha.rule_breaker.act_two.reserve_capacity",
	"alpha.rule_breaker.act_two.draw_actions",
]
const ACT_TWO_BOSS_RULE_BREAKER_POOL_ID := "alpha.act_two.boss_rule_breaker_pool"

static func register_all(registry) -> RefCounted:
	var report = ContentValidationReportScript.new()
	for definition in definitions():
		var registration = registry.register(definition)
		for issue in registration.issues:
			report.add_issue(issue)
	return report

static func definitions() -> Array:
	var result: Array = _rule_breaker_definitions() + [_boss_reward_pool_definition()]
	result.append_array(_enemy_definitions())
	result.append_array(_encounter_definitions())
	result.append_array(_event_definitions())
	return result

static func pool_membership() -> Dictionary:
	return {ACT_TWO_BOSS_RULE_BREAKER_POOL_ID: _sorted_ids(ACT_TWO_BOSS_RULE_BREAKER_IDS)}

static func _rule_breaker_definitions() -> Array:
	return [
		RuleBreakerDefinitionScript.new(
			ACT_TWO_BOSS_RULE_BREAKER_IDS[0],
			"SETTLEMENT_CAPACITY",
			1,
			[Phase2CatalogScript.typed_effect("content.%s" % ACT_TWO_BOSS_RULE_BREAKER_IDS[0], "ModifySettlementCapacity")],
		),
		RuleBreakerDefinitionScript.new(
			ACT_TWO_BOSS_RULE_BREAKER_IDS[1],
			"RESERVE_CAPACITY",
			1,
			[Phase2CatalogScript.typed_effect("content.%s" % ACT_TWO_BOSS_RULE_BREAKER_IDS[1], "ModifyReserveCapacity")],
		),
		RuleBreakerDefinitionScript.new(
			ACT_TWO_BOSS_RULE_BREAKER_IDS[2],
			"DRAW_ACTIONS",
			1,
			[Phase2CatalogScript.typed_effect("content.%s" % ACT_TWO_BOSS_RULE_BREAKER_IDS[2], "ModifyDrawCapacity")],
		),
	]

static func _boss_reward_pool_definition():
	return RewardPoolDefinitionScript.new(
		ACT_TWO_BOSS_RULE_BREAKER_POOL_ID,
		_pool_entries(ACT_TWO_BOSS_RULE_BREAKER_IDS),
		[],
		RewardPoolDefinitionScript.REWARD,
	)

static func _pool_entries(content_ids: Array) -> Array:
	var result: Array = []
	for content_id in _sorted_ids(content_ids):
		result.append({"content_id": content_id, "weight": 1})
	return result

static func _sorted_ids(content_ids: Array) -> Array:
	var result: Array = content_ids.duplicate()
	result.sort()
	return result

static func _enemy_definitions() -> Array:
	return [
		EnemyDefinitionScript.new(
			ACT_TWO_NORMAL_ENEMY_IDS[0],
			_pressure_surveyor_graph(),
			EnemyDefinitionScript.NORMAL,
			10,
			{"pressure_limit": 11},
		),
		EnemyDefinitionScript.new(
			ACT_TWO_NORMAL_ENEMY_IDS[1],
			_wall_broker_graph(),
			EnemyDefinitionScript.NORMAL,
			9,
			{"pressure_limit": 10},
		),
		EnemyDefinitionScript.new(
			ACT_TWO_NORMAL_ENEMY_IDS[2],
			_reserve_sifter_graph(),
			EnemyDefinitionScript.NORMAL,
			11,
			{"pressure_limit": 12},
		),
		EnemyDefinitionScript.new(
			ACT_TWO_NORMAL_ENEMY_IDS[3],
			_mirror_scribe_graph(),
			EnemyDefinitionScript.NORMAL,
			10,
			{"pressure_limit": 11},
		),
		EnemyDefinitionScript.new(
			ACT_TWO_ELITE_ENEMY_ID,
			_tidekeeper_graph(),
			EnemyDefinitionScript.ELITE,
			18,
			{"pressure_limit": 13, "draw_tax": 1},
		),
		EnemyDefinitionScript.new(
			ACT_TWO_BOSS_ID,
			_mirror_regent_opening_graph(),
			EnemyDefinitionScript.BOSS,
			32,
			{"pressure_limit": 14, "boss": true},
			{},
			_mirror_regent_phases(),
		),
	]

static func _encounter_definitions() -> Array:
	var result: Array = []
	for index in ACT_TWO_NORMAL_ENCOUNTER_IDS.size():
		result.append_array(_encounter_variants(
			ACT_TWO_NORMAL_ENCOUNTER_IDS[index],
			ACT_TWO_NORMAL_ENEMY_IDS[index],
			EncounterDefinitionScript.NORMAL,
		))
	result.append_array(_encounter_variants(ACT_TWO_ELITE_ENCOUNTER_ID, ACT_TWO_ELITE_ENEMY_ID, EncounterDefinitionScript.ELITE))
	result.append_array(_encounter_variants(ACT_TWO_BOSS_ENCOUNTER_ID, ACT_TWO_BOSS_ID, EncounterDefinitionScript.BOSS))
	return result

static func _encounter_variants(base_id: String, enemy_id: String, kind: String) -> Array:
	return [
		EncounterDefinitionScript.new(base_id, [enemy_id], kind, {"variant": "base"}),
		EncounterDefinitionScript.new("%s.a" % base_id, [enemy_id], kind, {"variant": "a"}),
		EncounterDefinitionScript.new("%s.b" % base_id, [enemy_id], kind, {"variant": "b"}),
	]

static func _event_definitions() -> Array:
	return [
		EventDefinitionScript.new(ACT_TWO_EVENT_IDS[0], [
			{
				"choice_id": "temper",
				"label": "Temper a tile",
				"effects": [
					Phase2CatalogScript.typed_effect("%s.temper.cost" % ACT_TWO_EVENT_IDS[0], "ModifyRefinementTokens", -1),
					Phase2CatalogScript.typed_effect("%s.temper.return" % ACT_TWO_EVENT_IDS[0], "ModifyRunCurrency", 4),
				],
			},
			{"choice_id": "leave", "label": "Leave the workbench", "is_skip": true, "effects": []},
		]),
		EventDefinitionScript.new(ACT_TWO_EVENT_IDS[1], [
			{
				"choice_id": "accept_wager",
				"label": "Pay the entry and carry the wager",
				"effects": [
					Phase2CatalogScript.typed_effect("%s.wager.cost" % ACT_TWO_EVENT_IDS[1], "ModifyRunCurrency", -3),
					Phase2CatalogScript.typed_effect("%s.wager.modifier" % ACT_TWO_EVENT_IDS[1], "ApplyRunModifier", 2),
				],
			},
			{"choice_id": "leave", "label": "Pass on the wager", "is_skip": true, "effects": []},
		]),
		EventDefinitionScript.new(ACT_TWO_EVENT_IDS[2], [
			{
				"choice_id": "exchange",
				"label": "Trade two Gold for a Refinement Token",
				"effects": [
					Phase2CatalogScript.typed_effect("%s.exchange.gold" % ACT_TWO_EVENT_IDS[2], "ModifyRunCurrency", -2),
					Phase2CatalogScript.typed_effect("%s.exchange.token" % ACT_TWO_EVENT_IDS[2], "ModifyRefinementTokens", 1),
				],
			},
			{"choice_id": "leave", "label": "Keep your supplies", "is_skip": true, "effects": []},
		]),
		EventDefinitionScript.new(ACT_TWO_EVENT_IDS[3], [
			{"choice_id": "reveal_services", "label": "Reveal both services", "effects": [{"kind": "MAP_REVEAL", "node_ids": ["base.map_node.act_two.shop", "base.map_node.act_two.workshop"]}]},
			{"choice_id": "reveal_boss", "label": "Reveal the terminal Boss", "effects": [{"kind": "MAP_REVEAL", "node_ids": ["base.map_node.act_two.boss"]}]},
			{"choice_id": "leave", "label": "Keep the route hidden", "is_skip": true, "effects": []},
		]),
		EventDefinitionScript.new(ACT_TWO_EVENT_IDS[4], [
			{
				"choice_id": "carry_clause",
				"label": "Carry the clause to the next Act",
				"effects": [Phase2CatalogScript.typed_effect("%s.clause" % ACT_TWO_EVENT_IDS[4], "ApplyRunModifier", 1)],
			},
			{"choice_id": "leave", "label": "Refuse the clause", "is_skip": true, "effects": []},
		]),
		EventDefinitionScript.new(ACT_TWO_EVENT_IDS[5], [
			{
				"choice_id": "remember",
				"label": "Record the rule in your notes",
				"effects": [Phase2CatalogScript.typed_effect("%s.remember" % ACT_TWO_EVENT_IDS[5], "ModifyRefinementTokens", 1)],
			},
			{"choice_id": "leave", "label": "Leave the archive", "is_skip": true, "effects": []},
		]),
	]

static func _pressure_surveyor_graph():
	var measure_id := "%s.measure" % ACT_TWO_NORMAL_ENEMY_IDS[0]
	var press_id := "%s.press" % ACT_TWO_NORMAL_ENEMY_IDS[0]
	var reset_id := "%s.reset" % ACT_TWO_NORMAL_ENEMY_IDS[0]
	var measure := EnemyIntentScript.new(measure_id, "Measure the Pressure", 1, "PRESSURE", [
		IntentTransitionScript.conditional(
			"%s.high_pressure" % measure_id,
			press_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.GREATER_THAN_OR_EQUAL, 4),
		),
		IntentTransitionScript.conditional(
			"%s.low_pressure" % measure_id,
			reset_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.LESS_THAN, 4),
		),
	])
	var press := EnemyIntentScript.new(press_id, "Press the Opening", 3, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % press_id, reset_id)])
	var reset := EnemyIntentScript.new(reset_id, "Return to the Mark", 0, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % reset_id, measure_id)])
	return IntentGraphScript.new(measure_id, [measure, press, reset])

static func _wall_broker_graph():
	var offer_id := "%s.opening" % ACT_TWO_NORMAL_ENEMY_IDS[1]
	var collect_id := "%s.collect" % ACT_TWO_NORMAL_ENEMY_IDS[1]
	var settle_id := "%s.settle" % ACT_TWO_NORMAL_ENEMY_IDS[1]
	var offer := EnemyIntentScript.new(offer_id, "Offer a Wall Toll", 2, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % offer_id, collect_id)])
	var collect := EnemyIntentScript.new(collect_id, "Collect the Toll", 2, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % collect_id, settle_id)])
	var settle := EnemyIntentScript.new(settle_id, "Close the Ledger", 1, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % settle_id, offer_id)])
	return IntentGraphScript.new(offer_id, [offer, collect, settle])

static func _reserve_sifter_graph():
	var inspect_id := "%s.inspect" % ACT_TWO_NORMAL_ENEMY_IDS[2]
	var skim_id := "%s.skim" % ACT_TWO_NORMAL_ENEMY_IDS[2]
	var sweep_id := "%s.sweep" % ACT_TWO_NORMAL_ENEMY_IDS[2]
	var inspect := EnemyIntentScript.new(inspect_id, "Inspect the Reserve", 0, "PRESSURE", [
		IntentTransitionScript.conditional(
			"%s.high_pressure" % inspect_id,
			sweep_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.GREATER_THAN_OR_EQUAL, 5),
		),
		IntentTransitionScript.conditional(
			"%s.low_pressure" % inspect_id,
			skim_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.LESS_THAN, 5),
		),
	])
	var skim := EnemyIntentScript.new(skim_id, "Skim the Surface", 1, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % skim_id, inspect_id)])
	var sweep := EnemyIntentScript.new(sweep_id, "Sweep the Reserve", 3, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % sweep_id, inspect_id)])
	return IntentGraphScript.new(inspect_id, [inspect, skim, sweep])

static func _mirror_scribe_graph():
	return _cycle_graph(ACT_TWO_NORMAL_ENEMY_IDS[3], [
		["copy", "Copy the Table", 1, "PRESSURE"],
		["reflect", "Reflect the Pressure", 2, "PRESSURE"],
		["erase", "Erase the Last Mark", 1, "PRESSURE"],
	])

static func _tidekeeper_graph():
	var read_id := "%s.read" % ACT_TWO_ELITE_ENEMY_ID
	var bill_id := "%s.bill" % ACT_TWO_ELITE_ENEMY_ID
	var surge_id := "%s.surge" % ACT_TWO_ELITE_ENEMY_ID
	var read := EnemyIntentScript.new(read_id, "Read the Current", 1, "PRESSURE", [
		IntentTransitionScript.conditional(
			"%s.high_pressure" % read_id,
			surge_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.GREATER_THAN_OR_EQUAL, 6),
		),
		IntentTransitionScript.conditional(
			"%s.low_pressure" % read_id,
			bill_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.LESS_THAN, 6),
		),
	])
	var bill := EnemyIntentScript.new(bill_id, "Issue a Pressure Bill", 2, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % bill_id, read_id)])
	var surge := EnemyIntentScript.new(surge_id, "Turn the Current", 4, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % surge_id, read_id)])
	return IntentGraphScript.new(read_id, [read, bill, surge])

static func _mirror_regent_opening_graph():
	return _cycle_graph(ACT_TWO_BOSS_ID, [
		["measure", "Measure Your Line", 2, "PRESSURE"],
		["answer", "Answer the Line", 1, "PRESSURE"],
	])

static func _mirror_regent_phases() -> Array:
	var opening_graph = _mirror_regent_opening_graph()
	var reflected_graph = _mirror_regent_reflected_graph()
	var final_graph = _cycle_graph("%s.final" % ACT_TWO_BOSS_ID, [
		["edict", "Declare the Final Edict", 3, "PRESSURE"],
		["close", "Close the Table", 2, "PRESSURE"],
	])
	return [
		{
			"phase_id": "counterfeit_tempo",
			"max_hp": 32,
			"pressure_limit": 14,
			"pressure_relief": 0,
			"intent_graph": opening_graph,
		},
		{
			"phase_id": "mirrored_build",
			"max_hp": 24,
			"pressure_limit": 12,
			"pressure_relief": 1,
			"intent_graph": reflected_graph,
		},
		{
			"phase_id": "final_contract",
			"max_hp": 16,
			"pressure_limit": 10,
			"pressure_relief": 2,
			"intent_graph": final_graph,
		},
	]

static func _mirror_regent_reflected_graph():
	var observe_id := "%s.reflected.observe" % ACT_TWO_BOSS_ID
	var strike_id := "%s.reflected.strike" % ACT_TWO_BOSS_ID
	var wait_id := "%s.reflected.wait" % ACT_TWO_BOSS_ID
	var observe := EnemyIntentScript.new(observe_id, "Observe the Build", 1, "PRESSURE", [
		IntentTransitionScript.conditional(
			"%s.high_pressure" % observe_id,
			strike_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.GREATER_THAN_OR_EQUAL, 4),
		),
		IntentTransitionScript.conditional(
			"%s.low_pressure" % observe_id,
			wait_id,
			PublicStateConditionScript.new("pressure", PublicStateConditionScript.LESS_THAN, 4),
		),
	])
	var strike := EnemyIntentScript.new(strike_id, "Strike the Reflection", 3, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % strike_id, observe_id)])
	var wait := EnemyIntentScript.new(wait_id, "Wait for the Reflection", 0, "PRESSURE", [IntentTransitionScript.fixed("%s.next" % wait_id, observe_id)])
	return IntentGraphScript.new(observe_id, [observe, strike, wait])

static func _cycle_graph(prefix: String, definitions: Array):
	var intents: Array = []
	for index in definitions.size():
		var definition: Array = definitions[index]
		var intent_id := "%s.%s" % [prefix, definition[0]]
		var next_id := "%s.%s" % [prefix, definitions[(index + 1) % definitions.size()][0]]
		intents.append(EnemyIntentScript.new(
			intent_id,
			str(definition[1]),
			int(definition[2]),
			str(definition[3]),
			[IntentTransitionScript.fixed("%s.next" % intent_id, next_id)],
		))
	return IntentGraphScript.new("%s.%s" % [prefix, definitions[0][0]], intents)
