class_name RunPresentationController
extends RefCounted

signal presentation_changed

const RunDomainScript = preload("res://src/domain/run/run_domain.gd")
const RunPhaseScript = preload("res://src/domain/run/run_phase.gd")
const RunPresentationStateScript = preload("res://src/presentation/run/run_presentation_state.gd")
const TutorialProgressScript = preload("res://src/presentation/run/tutorial_progress.gd")
const CharacterDefinitionScript = preload("res://src/content/definitions/character_definition.gd")
const ContractDefinitionScript = preload("res://src/content/definitions/contract_definition.gd")
const SelectMapNodeCommandScript = preload("res://src/domain/commands/select_map_node_command.gd")
const ChooseCharacterCommandScript = preload("res://src/domain/commands/choose_character_command.gd")
const ChooseContractCommandScript = preload("res://src/domain/commands/choose_contract_command.gd")
const DrawCommandScript = preload("res://src/domain/commands/draw_command.gd")
const EndTurnCommandScript = preload("res://src/domain/commands/end_turn_command.gd")
const SettlePatternCommandScript = preload("res://src/domain/commands/settle_pattern_command.gd")
const SettleCompleteHandCommandScript = preload("res://src/domain/commands/settle_complete_hand_command.gd")
const StoreTileCommandScript = preload("res://src/domain/commands/store_tile_command.gd")
const ChooseRewardCommandScript = preload("res://src/domain/commands/choose_reward_command.gd")
const EnterShopCommandScript = preload("res://src/domain/commands/enter_shop_command.gd")
const ExitShopCommandScript = preload("res://src/domain/commands/exit_shop_command.gd")
const RefreshShopCommandScript = preload("res://src/domain/commands/refresh_shop_command.gd")
const BuyShopOfferCommandScript = preload("res://src/domain/commands/buy_shop_offer_command.gd")
const EnterWorkshopCommandScript = preload("res://src/domain/commands/enter_workshop_command.gd")
const ExitWorkshopCommandScript = preload("res://src/domain/commands/exit_workshop_command.gd")
const UseWorkshopServiceCommandScript = preload("res://src/domain/commands/use_workshop_service_command.gd")
const EnterEventCommandScript = preload("res://src/domain/commands/enter_event_command.gd")
const ChooseEventOptionCommandScript = preload("res://src/domain/commands/choose_event_option_command.gd")
const AcknowledgeRunSummaryCommandScript = preload("res://src/domain/commands/acknowledge_run_summary_command.gd")
const DomainEventScript = preload("res://src/domain/events/domain_event.gd")
const TileZoneScript = preload("res://src/domain/tiles/tile_zone.gd")
const TechniqueDefinitionScript = preload("res://src/content/definitions/technique_definition.gd")
const UseTechniqueCommandScript = preload("res://src/domain/commands/use_technique_command.gd")

const ACTION_PREFIX_CHARACTER := "character:"
const ACTION_PREFIX_CONTRACT := "contract:"
const ACTION_PREFIX_MAP := "map:"
const ACTION_PREFIX_REWARD := "reward:"
const ACTION_PREFIX_SHOP_BUY := "shop:buy:"
const ACTION_PREFIX_WORKSHOP := "workshop:"
const ACTION_PREFIX_EVENT := "event:"
const ACTION_PREFIX_TECHNIQUE := "technique:"

var domain
var state
var tutorial_progress
var meta_progress_coordinator
var _command_sequence := 0

func _init(run_domain, initial_tutorial_progress = null, initial_meta_progress_coordinator = null) -> void:
	assert(run_domain is RunDomainScript)
	domain = run_domain
	state = RunPresentationStateScript.new()
	tutorial_progress = initial_tutorial_progress if initial_tutorial_progress != null else TutorialProgressScript.new()
	meta_progress_coordinator = initial_meta_progress_coordinator
	if meta_progress_coordinator != null and meta_progress_coordinator.state != null:
		# The application owns the trusted profile; the domain enforces its policy.
		domain.unlock_policy = meta_progress_coordinator.state
	_refresh([])

func submit(command):
	var result = domain.execute(command)
	var events: Array = result.events if result != null and result.events is Array else []
	tutorial_progress.observe(events)
	var unlock_result: Dictionary = {}
	if result != null and result.accepted and meta_progress_coordinator != null:
		unlock_result = meta_progress_coordinator.observe_run_state(domain.state)
	_refresh(events)
	if unlock_result.get("changed", false) and unlock_result.get("persisted", false):
		state.feedback = "Act 2 Normal Ending recorded. Character 3 and Contracts 4–6 are now available for later Runs."
		presentation_changed.emit()
	elif unlock_result.has("code") and not unlock_result.get("persisted", false):
		state.feedback = "Unlock progress could not be saved. The game will retry the next time this Run is recorded."
		presentation_changed.emit()
	return result

func focus_next() -> String:
	var focused: String = state.focus_next()
	presentation_changed.emit()
	return focused

func focus_previous() -> String:
	var focused: String = state.focus_previous()
	presentation_changed.emit()
	return focused

func confirm(command_or_action = null):
	if command_or_action is Object and command_or_action.has_method("execute"):
		return submit(command_or_action)
	var action_id: String = str(command_or_action) if command_or_action != null else state.focused_action_id()
	if action_id.is_empty():
		state.feedback = "No action is focused."
		presentation_changed.emit()
		return _rejected_presentation_input("No action is focused.")
	var command = _command_for_action(action_id)
	if command == null:
		return _rejected_presentation_input("The focused action is not available.")
	return submit(command)

func cancel() -> bool:
	state.clear_details()
	state.feedback = "Cancelled."
	presentation_changed.emit()
	return true

func back():
	if state.phase == RunPhaseScript.SHOP:
		return submit(ExitShopCommandScript.new(_next_command_id("shop.back")))
	if state.phase == RunPhaseScript.WORKSHOP:
		return submit(ExitWorkshopCommandScript.new(_next_command_id("workshop.back")))
	return cancel()

func details(action_id: String = "") -> Dictionary:
	var selected_id: String = action_id if not action_id.is_empty() else state.focused_action_id()
	for action in _action_descriptors():
		if action.get("id", "") == selected_id:
			state.details_action_id = selected_id
			state.details_payload = action.duplicate(true)
			presentation_changed.emit()
			return state.details_payload.duplicate(true)
	state.feedback = "Details are unavailable for that action."
	presentation_changed.emit()
	return {}

func set_mode(mode: String) -> bool:
	var accepted: bool = state.set_mode(mode)
	if not accepted:
		state.feedback = "Unknown presentation mode."
	presentation_changed.emit()
	return accepted

func snapshot() -> Dictionary:
	return state.to_dictionary()

func action_descriptors() -> Array:
	return _action_descriptors().duplicate(true)

func _refresh(events: Array) -> void:
	var previous_focus: String = state.focused_action_id()
	state.phase = str(domain.state.phase)
	state.screen = "run.%s" % state.phase.to_lower()
	state.authoritative_snapshot = domain.checkpoint().duplicate(true)
	state.last_domain_event_types = []
	for event in events:
		if event != null:
			state.last_domain_event_types.append(str(event.event_type))
	state.set_focus_actions(_action_ids(), previous_focus)
	if not events.is_empty():
		state.feedback = _feedback_for_events(events)
	presentation_changed.emit()

func _action_descriptors() -> Array:
	var phase := str(domain.state.phase)
	match phase:
		RunPhaseScript.CHARACTER_SELECT:
			return _character_actions()
		RunPhaseScript.CONTRACT_SELECT:
			return _contract_actions()
		RunPhaseScript.MAP_CHOICE:
			return _map_actions()
		RunPhaseScript.BATTLE:
			return _battle_actions()
		RunPhaseScript.REWARD_CHOICE, RunPhaseScript.ELITE_REWARD, RunPhaseScript.BOSS_REWARD:
			return _reward_actions()
		RunPhaseScript.SHOP:
			return _shop_actions()
		RunPhaseScript.WORKSHOP:
			return _workshop_actions()
		RunPhaseScript.EVENT:
			return _event_actions()
		RunPhaseScript.RUN_SUMMARY:
			return [{"id": "run.summary.acknowledge", "kind": "RUN_SUMMARY", "details": domain.state.terminal_summary.to_dictionary()}]
	return []

func _action_ids() -> Array:
	var ids: Array = []
	for action in _action_descriptors():
		ids.append(str(action.get("id", "")))
	return ids

func _character_actions() -> Array:
	return _typed_content_actions(CharacterDefinitionScript, ACTION_PREFIX_CHARACTER, "CHARACTER")

func _contract_actions() -> Array:
	return _typed_content_actions(ContractDefinitionScript, ACTION_PREFIX_CONTRACT, "CONTRACT")

func _typed_content_actions(definition_script: Script, prefix: String, kind: String) -> Array:
	var actions: Array = []
	for definition in domain.content_registry.enumerate():
		if definition.get_script() == definition_script:
			if meta_progress_coordinator != null and not meta_progress_coordinator.is_unlocked(kind, definition.content_id):
				continue
			var details := {"content_id": definition.content_id}
			if definition.get_script() == CharacterDefinitionScript:
				var passive = domain.content_registry.resolve(definition.signature_passive_id)
				details = {
					"content_id": definition.content_id,
					"starting_relic_id": definition.starting_relic_id,
					"core_technique_id": definition.core_technique_id,
					"signature_passive_id": definition.signature_passive_id,
					"signature_passive_name": str(passive.get("display_name")) if passive != null else "",
					"signature_passive_description": str(passive.get("description")) if passive != null else "",
				}
			if definition.get_script() == ContractDefinitionScript:
				details = {
					"content_id": definition.content_id,
					"name": _contract_name(definition.content_id),
					"description": _contract_description(definition),
					"risk": definition.risk.duplicate(true),
					"reward": definition.reward.duplicate(true),
					"build_bias": definition.build_bias.duplicate(true),
				}
			actions.append({"id": prefix + definition.content_id, "kind": kind, "target_id": definition.content_id, "details": details})
	return actions

func _contract_name(content_id: String) -> String:
	var name := content_id.get_slice(".", 2).replace("_", " ")
	return name.capitalize()

func _contract_description(definition) -> String:
	match definition.content_id:
		"alpha.contract.quiet_current":
			return "Risk: begin each battle with 2 extra Pressure. Reward: begin each battle with 1 extra TP, and gain 1 Refinement Token when you skip an Elite reward."
		"alpha.contract.open_ledger":
			return "Risk: normal battle rewards offer no Add Tile choice outside Characters. Reward: normal battle tile rewards favor Characters and reveal Sequence as a Yaku hint."
		"alpha.contract.brittle_compass":
			return "Risk: Elite Skip pays 2 less Gold and Workshop refinement costs 1 extra Gold. Reward: gain 1 Refinement Token now and one extra Modified Tile choice in normal battle rewards when available."
	return "Risk: %s. Reward: %s." % [JSON.stringify(definition.risk), JSON.stringify(definition.reward)]

func _map_actions() -> Array:
	var actions: Array = []
	var map_state = domain.state.map_state
	var definition = domain.map_definition
	var current = definition.node_definition(map_state.current_node_id)
	if current != null:
		for node_id in current.next_node_ids:
			actions.append({
				"id": ACTION_PREFIX_MAP + node_id,
				"kind": "MAP_NODE",
				"target_id": node_id,
				"node_kind": definition.node_definition(node_id).node_kind,
				"payload_id": map_state.visible_payload_id(node_id),
			})
	if current != null and current.node_kind == "SHOP":
		actions.append({"id": "run.enter.shop", "kind": "ENTER_SHOP", "target_id": map_state.current_node_id})
	if current != null and current.node_kind == "WORKSHOP":
		actions.append({"id": "run.enter.workshop", "kind": "ENTER_WORKSHOP", "target_id": map_state.current_node_id})
	if current != null and current.node_kind == "EVENT":
		actions.append({"id": "run.enter.event", "kind": "ENTER_EVENT", "target_id": map_state.current_node_id})
	return actions

func _battle_actions() -> Array:
	var actions: Array = [
		{"id": "battle.draw", "kind": "DRAW"},
		{"id": "battle.end_turn", "kind": "END_TURN"},
	]
	if domain.current_battle == null:
		return actions
	actions.append_array(_technique_actions())
	if domain.current_battle.settlement_window != null:
		for candidate in domain.current_battle.settlement_window.candidates():
			var labels: Array[String] = []
			for tile in candidate.tile_instances:
				labels.append(_tile_label(tile.definition_id))
			var details := {
				"candidate_id": candidate.candidate_id,
				"pattern_type": candidate.pattern_type,
				"labels": labels,
			}
			actions.append({
				"id": "battle.settle:" + str(candidate.candidate_id),
				"kind": "PARTIAL_SETTLEMENT",
				"target_id": str(candidate.candidate_id),
				"details": details,
			})
	if domain.current_battle.can_complete_hand():
		for interpretation in domain.current_battle.complete_hand_interpretations():
			actions.append({
				"id": "battle.complete:" + str(interpretation.interpretation_id),
				"kind": "COMPLETE_HAND",
				"target_id": str(interpretation.interpretation_id),
				"details": interpretation.to_dictionary(),
			})
	for tile in domain.current_battle.zones.contents(TileZoneScript.HAND):
		actions.append({
			"id": "battle.store:" + str(tile.instance_id),
			"kind": "RESERVE",
			"target_id": str(tile.instance_id),
			"details": {"tile_id": tile.definition_id, "instance_id": tile.instance_id},
		})
	return actions

func _technique_actions() -> Array:
	var actions: Array = []
	var build: Dictionary = domain.state.build_ownership.to_dictionary()
	var technique_ids: Array[String] = []
	var core_id := str(build.get("character_core_technique_id", ""))
	if not core_id.is_empty():
		technique_ids.append(core_id)
	for technique_id in build.get("run_technique_ids", []):
		if not technique_ids.has(str(technique_id)):
			technique_ids.append(str(technique_id))
	technique_ids.sort()
	for technique_id in technique_ids:
		var definition = domain.content_registry.resolve(technique_id)
		if not definition is TechniqueDefinitionScript or definition.technique_kind == TechniqueDefinitionScript.PASSIVE:
			continue
		if definition.technique_kind == TechniqueDefinitionScript.SETTLEMENT:
			if domain.current_battle.settlement_window == null or not domain.current_battle.settlement_window.has_capacity():
				continue
		if definition.technique_kind == TechniqueDefinitionScript.REACTION and domain.current_battle.combat_state.current_intent == null:
			continue
		var target_ids: Array[String] = domain.current_battle.technique_target_instance_ids(technique_id)
		for effect_target_id in target_ids:
			var suffix := ":%s" % effect_target_id if not effect_target_id.is_empty() else ""
			actions.append({
				"id": ACTION_PREFIX_TECHNIQUE + technique_id + suffix,
				"kind": "TECHNIQUE",
				"target_id": technique_id,
				"details": {
					"technique_id": technique_id,
					"technique_kind": definition.technique_kind,
					"tp_cost": definition.tp_cost,
					"effect_target_id": effect_target_id,
				},
			})
	return actions

func _tile_label(definition_id: String) -> String:
	var parts := definition_id.split(".")
	if parts.size() >= 4 and parts[parts.size() - 2] == "honors":
		return parts[parts.size() - 1].replace("_", " ").capitalize()
	if parts.size() >= 4:
		return "%s %s" % [parts[parts.size() - 1], parts[parts.size() - 2]]
	return definition_id.get_slice(".", definition_id.get_slice_count(".") - 1).replace("_", " ").capitalize()

func _reward_actions() -> Array:
	var actions: Array = []
	if domain.state.phase == RunPhaseScript.REWARD_CHOICE and domain.state.reward_draft != null:
		for option in domain.state.reward_draft.options:
			actions.append({"id": ACTION_PREFIX_REWARD + option.option_id, "kind": "REWARD", "target_id": option.option_id, "draft_id": domain.state.reward_draft.draft_id, "details": option.to_dictionary()})
	elif domain.state.phase == RunPhaseScript.ELITE_REWARD and domain.state.reward_draft != null:
		for option in domain.state.reward_draft.options:
			actions.append({"id": ACTION_PREFIX_REWARD + option.option_id, "kind": "ELITE_REWARD", "target_id": option.option_id, "draft_id": domain.state.reward_draft.draft_id, "details": option.to_dictionary()})
	elif domain.state.phase == RunPhaseScript.BOSS_REWARD and domain.state.reward_draft != null:
		for option in domain.state.reward_draft.options:
			var details: Dictionary = option.to_dictionary()
			var definition = domain.content_registry.resolve(option.content_id)
			if definition != null:
				details["rule_key"] = str(definition.get("rule_key"))
				details["permission_level"] = int(definition.get("permission_level"))
			actions.append({
				"id": ACTION_PREFIX_REWARD + option.option_id,
				"kind": "BOSS_REWARD",
				"target_id": option.option_id,
				"draft_id": domain.state.reward_draft.draft_id,
				"content_id": option.content_id,
				"details": details,
			})
	return actions

func _shop_actions() -> Array:
	var actions: Array = []
	for offer in domain.state.shop_state.offers:
		actions.append({"id": ACTION_PREFIX_SHOP_BUY + offer.offer_id, "kind": "SHOP_OFFER", "target_id": offer.offer_id, "entry_id": domain.state.shop_state.entry_id, "details": offer.to_dictionary()})
	if domain.state.shop_state.refreshes_remaining > 0:
		actions.append({"id": "shop.refresh", "kind": "SHOP_REFRESH", "entry_id": domain.state.shop_state.entry_id})
	actions.append({"id": "shop.back", "kind": "SHOP_EXIT"})
	return actions

func _workshop_actions() -> Array:
	var actions: Array = []
	for service_id in domain.state.workshop_state.available_service_ids:
		if domain.state.workshop_state.is_service_available(service_id):
			actions.append({"id": ACTION_PREFIX_WORKSHOP + service_id, "kind": "WORKSHOP_SERVICE", "target_id": service_id, "entry_id": domain.state.workshop_state.entry_id})
	actions.append({"id": "workshop.back", "kind": "WORKSHOP_EXIT"})
	return actions

func _event_actions() -> Array:
	var actions: Array = []
	for option_id in domain.state.event_state.legal_choice_ids():
		var choice: Dictionary = domain.state.event_state.choice_by_id(option_id)
		actions.append({
			"id": ACTION_PREFIX_EVENT + option_id,
			"kind": "EVENT_OPTION",
			"target_id": option_id,
			"event_id": domain.state.event_state.event_id,
			"entry_id": domain.state.event_state.entry_id,
			"details": {"choice_id": option_id, "label": str(choice.get("label", option_id))},
		})
	return actions

func _command_for_action(action_id: String):
	var action = _find_action(action_id)
	if action.is_empty():
		return null
	var command_id := _next_command_id("presentation.%s" % action_id.replace(":", "."))
	var target_id := str(action.get("target_id", ""))
	match action.get("kind", ""):
		"CHARACTER": return ChooseCharacterCommandScript.new(command_id, target_id)
		"CONTRACT": return ChooseContractCommandScript.new(command_id, target_id)
		"MAP_NODE": return SelectMapNodeCommandScript.new(command_id, target_id)
		"DRAW": return DrawCommandScript.new(command_id)
		"END_TURN": return EndTurnCommandScript.new(command_id)
		"TECHNIQUE":
			var details: Dictionary = action.get("details", {})
			return UseTechniqueCommandScript.new(command_id, target_id, str(details.get("effect_target_id", "")))
		"PARTIAL_SETTLEMENT": return SettlePatternCommandScript.new(command_id, [], "", "", false, target_id)
		"COMPLETE_HAND": return SettleCompleteHandCommandScript.new(command_id, target_id)
		"RESERVE": return StoreTileCommandScript.new(command_id, target_id)
		"REWARD", "ELITE_REWARD", "BOSS_REWARD": return ChooseRewardCommandScript.new(command_id, target_id if action.get("kind", "") != "REWARD" else target_id, str(action.get("draft_id", "")))
		"ENTER_SHOP": return EnterShopCommandScript.new(command_id)
		"SHOP_OFFER": return BuyShopOfferCommandScript.new(command_id, target_id, str(action.get("entry_id", "")))
		"SHOP_REFRESH": return RefreshShopCommandScript.new(command_id, str(action.get("entry_id", "")))
		"SHOP_EXIT": return ExitShopCommandScript.new(command_id)
		"ENTER_WORKSHOP": return EnterWorkshopCommandScript.new(command_id)
		"WORKSHOP_SERVICE": return _workshop_command(command_id, target_id)
		"WORKSHOP_EXIT": return ExitWorkshopCommandScript.new(command_id)
		"ENTER_EVENT": return EnterEventCommandScript.new(command_id)
		"EVENT_OPTION": return ChooseEventOptionCommandScript.new(command_id, target_id, str(action.get("event_id", "")), str(action.get("entry_id", "")))
		"RUN_SUMMARY": return AcknowledgeRunSummaryCommandScript.new(command_id)
	return null

func _workshop_command(command_id: String, service_id: String):
	var instance_id := ""
	if not domain.state.tile_pool.tile_instances.is_empty():
		instance_id = domain.state.tile_pool.tile_instances[0].instance_id
	return UseWorkshopServiceCommandScript.new(command_id, service_id, instance_id)

func _find_action(action_id: String) -> Dictionary:
	for action in _action_descriptors():
		if str(action.get("id", "")) == action_id:
			return action
	return {}

func _next_command_id(prefix: String) -> String:
	_command_sequence += 1
	return "%s.%d" % [prefix, _command_sequence]

func _rejected_presentation_input(message: String):
	var result = domain.execute(null)
	state.feedback = message
	_refresh([])
	return result

func _feedback_for_events(events: Array) -> String:
	var last_event = events[events.size() - 1]
	match last_event.event_type:
		DomainEventScript.CHARACTER_SELECTED: return "Character selected."
		DomainEventScript.CONTRACT_SELECTED: return "Contract selected."
		DomainEventScript.MAP_NODE_SELECTED: return "Map node selected."
		DomainEventScript.BATTLE_STARTED: return "Battle started."
		DomainEventScript.REWARD_DRAFT_CREATED: return "Choose a reward."
		DomainEventScript.SHOP_ENTERED: return "Shop opened."
		DomainEventScript.WORKSHOP_ENTERED: return "Workshop opened."
		DomainEventScript.EVENT_ENTERED: return "Choose an Event option."
		DomainEventScript.RUN_SUMMARY_REACHED: return "Run Summary reached."
		DomainEventScript.CHARACTER_PASSIVE_TRIGGERED:
			var passive = domain.content_registry.resolve(str(last_event.data.get("passive_id", "")))
			return "%s: %s" % [str(passive.get("display_name")), str(passive.get("description"))] if passive != null else "Character Passive triggered."
	return str(last_event.event_type)
