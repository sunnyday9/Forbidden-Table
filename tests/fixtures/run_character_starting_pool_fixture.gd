extends RefCounted

const TileDefinitionScript = preload("res://src/content/definitions/tile_definition.gd")

const SEQUENCE_CHARACTER_BIAS: Array[String] = [
	"base.tile.characters.1",
	"base.tile.characters.2",
	"base.tile.characters.3",
]

const REQUIRED_TILE_DEFINITIONS := [
	["base.tile.characters.1", "characters", 1],
	["base.tile.characters.2", "characters", 2],
	["base.tile.characters.3", "characters", 3],
	["base.tile.bamboo.4", "bamboo", 4],
	["base.tile.bamboo.5", "bamboo", 5],
	["base.tile.bamboo.6", "bamboo", 6],
	["base.tile.dots.7", "dots", 7],
	["base.tile.dots.8", "dots", 8],
	["base.tile.dots.9", "dots", 9],
	["base.tile.honors.east", "honors", 0],
	["base.tile.honors.white", "honors", 0],
]

static func register_required_tiles(registry) -> void:
	for tile_data in REQUIRED_TILE_DEFINITIONS:
		var tile_id: String = tile_data[0]
		if registry.resolve(tile_id) != null:
			continue
		registry.register(TileDefinitionScript.new(tile_id, tile_data[1], tile_data[2]))

static func sequence_character_bias() -> Array[String]:
	return SEQUENCE_CHARACTER_BIAS.duplicate()
