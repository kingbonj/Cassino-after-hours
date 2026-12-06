class_name GeneratedArt
extends RefCounted

const ROOT := "res://assets/generated/"
const MANIFEST := ROOT + "atlas.json"

var entries: Dictionary = {}
var cache := {}

func _init() -> void:
	if FileAccess.file_exists(MANIFEST):
		var data = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if data is Dictionary:
			entries = data
	var portraits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/avatar_art.json"))
	entries.merge(portraits, true)

func texture(id: String) -> Texture2D:
	if cache.has(id):
		return cache[id]
	if not entries.has(id):
		return null
	var entry: Dictionary = entries[id]
	var path: String = entry.sheet
	var source := load(path if path.begins_with("res://") else ROOT + path) as Texture2D
	if source == null:
		return null
	if not entry.has("region"):
		return source
	var bounds: Array = entry.region
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = Rect2(float(bounds[0]), float(bounds[1]), float(bounds[2]), float(bounds[3]))
	atlas.filter_clip = true
	cache[id] = atlas
	return atlas
