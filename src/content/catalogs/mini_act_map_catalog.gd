class_name MiniActMapCatalog
extends RefCounted

const MapDefinitionScript = preload("res://src/content/definitions/map_definition.gd")
const MapNodeDefinitionScript = preload("res://src/content/definitions/map_node_definition.gd")

const INTRO := "base.map_node.intro"
const LEFT := "base.map_node.normal.left"
const RIGHT := "base.map_node.normal.right"
const SHOP := "base.map_node.shop"
const WORKSHOP := "base.map_node.workshop"
const EVENT_LEFT := "base.map_node.event.left"
const EVENT_RIGHT := "base.map_node.event.right"
const MID := "base.map_node.normal.mid"
const ELITE := "base.map_node.elite"
const BOSS := "base.map_node.boss"
const ACT_TWO_EVENT_LEFT_OPTIONS := [
	"alpha.event.act_two.tile_surgery",
	"alpha.event.act_two.risk_bargain",
	"alpha.event.act_two.gold_exchange",
]
const ACT_TWO_EVENT_RIGHT_OPTIONS := [
	"alpha.event.act_two.map_reveal",
	"alpha.event.act_two.contract_clause",
	"alpha.event.act_two.rule_memory",
]

static func definition() -> MapDefinitionScript:
	return _definition("base.map.act_one", "base.map_node.", "")

static func act_two_definition() -> MapDefinitionScript:
	return _definition("base.map.act_two", "base.map_node.act_two.", "act_two.")

static func definition_for_act(act_index: int) -> MapDefinitionScript:
	match act_index:
		1:
			return definition()
		2:
			return act_two_definition()
	return null

static func _definition(map_id: String, node_prefix: String, edge_prefix: String) -> MapDefinitionScript:
	var encounter_scope := "base.encounter" if edge_prefix.is_empty() else "alpha.encounter.act_two"
	var intro_encounter := "%s.intro" % encounter_scope if edge_prefix.is_empty() else "%s.normal.intro" % encounter_scope
	var elite_encounter := "%s.elite" % encounter_scope
	var boss_encounter := "%s.boss" % encounter_scope
	var event_left_id := "base.event.risk_bargain" if edge_prefix.is_empty() else ACT_TWO_EVENT_LEFT_OPTIONS[0]
	var event_right_id := "base.event.map_reveal" if edge_prefix.is_empty() else ACT_TWO_EVENT_RIGHT_OPTIONS[0]
	var event_left_options: Array[String] = _string_ids(["base.event.risk_bargain", "base.event.gold_exchange"] if edge_prefix.is_empty() else ACT_TWO_EVENT_LEFT_OPTIONS)
	var event_right_options: Array[String] = _string_ids(["base.event.map_reveal", "base.event.contract_clause"] if edge_prefix.is_empty() else ACT_TWO_EVENT_RIGHT_OPTIONS)
	var intro := node_prefix + "intro"
	var left := node_prefix + "normal.left"
	var right := node_prefix + "normal.right"
	var shop := node_prefix + "shop"
	var workshop := node_prefix + "workshop"
	var event_left := node_prefix + "event.left"
	var event_right := node_prefix + "event.right"
	var mid := node_prefix + "normal.mid"
	var elite := node_prefix + "elite"
	var boss := node_prefix + "boss"
	var nodes := {}
	nodes[intro] = _node(intro, MapNodeDefinitionScript.BATTLE, [left, right], intro_encounter, ["%s.a" % intro_encounter, "%s.b" % intro_encounter], ["edge.%sintro.left" % edge_prefix, "edge.%sintro.right" % edge_prefix])
	nodes[left] = _node(left, MapNodeDefinitionScript.BATTLE, [shop, event_left], "%s.normal.left" % encounter_scope, ["%s.normal.left.a" % encounter_scope, "%s.normal.left.b" % encounter_scope], ["edge.%sleft.shop" % edge_prefix, "edge.%sleft.event" % edge_prefix])
	nodes[right] = _node(right, MapNodeDefinitionScript.BATTLE, [workshop, event_right], "%s.normal.right" % encounter_scope, ["%s.normal.right.a" % encounter_scope, "%s.normal.right.b" % encounter_scope], ["edge.%sright.workshop" % edge_prefix, "edge.%sright.event" % edge_prefix])
	nodes[shop] = _node(shop, MapNodeDefinitionScript.SHOP, [workshop], "", ["base.shop.act_one"], ["edge.%sshop.workshop" % edge_prefix])
	nodes[workshop] = _node(workshop, MapNodeDefinitionScript.WORKSHOP, [mid], "", ["base.workshop.act_one"], ["edge.%sworkshop.mid" % edge_prefix])
	nodes[event_left] = _node(event_left, MapNodeDefinitionScript.EVENT, [mid], event_left_id, event_left_options, ["edge.%sevent_left.mid" % edge_prefix])
	nodes[event_right] = _node(event_right, MapNodeDefinitionScript.EVENT, [mid], event_right_id, event_right_options, ["edge.%sevent_right.mid" % edge_prefix])
	nodes[mid] = _node(mid, MapNodeDefinitionScript.BATTLE, [elite], "%s.normal.mid" % encounter_scope, ["%s.normal.mid.a" % encounter_scope, "%s.normal.mid.b" % encounter_scope], ["edge.%smid.elite" % edge_prefix])
	nodes[elite] = _node(elite, MapNodeDefinitionScript.ELITE, [boss], elite_encounter, ["%s.a" % elite_encounter, "%s.b" % elite_encounter], ["edge.%selite.boss" % edge_prefix])
	nodes[boss] = _node(boss, MapNodeDefinitionScript.BOSS, [], boss_encounter, ["%s.a" % boss_encounter, "%s.b" % boss_encounter], [])
	return MapDefinitionScript.new(
		map_id,
		[intro, left, right, shop, workshop, event_left, event_right, mid, elite, boss],
		intro,
		nodes,
		"mini-act.v1",
	)

static func _node(
	node_id: String,
	kind: String,
	next_nodes: Array[String],
	content_id: String,
	payload_ids: Array[String],
	edges: Array[String],
) -> MapNodeDefinitionScript:
	return MapNodeDefinitionScript.new(node_id, kind, next_nodes, content_id, payload_ids, edges)

static func _string_ids(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value in values:
		result.append(str(value))
	return result
