class_name UseTechniqueCommand
extends "res://src/domain/commands/battle_command.gd"

var technique_id: String
var effect_target_id: String

func _init(
	identifier: String,
	selected_technique_id: String,
	selected_effect_target_id: String = "",
	actor_identifier: String = "player",
	preview_command: bool = false,
) -> void:
	super(identifier, actor_identifier, selected_effect_target_id, preview_command)
	technique_id = selected_technique_id
	effect_target_id = selected_effect_target_id

func command_type() -> String:
	return "UseTechnique"

func _payload_dictionary() -> Dictionary:
	return {"technique_id": technique_id, "effect_target_id": effect_target_id}

func validate(context) -> RefCounted:
	return context.validate_use_technique(technique_id, effect_target_id)

func _execute_authoritatively(context) -> Dictionary:
	return context.execute_use_technique(technique_id, effect_target_id)
