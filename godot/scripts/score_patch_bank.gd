extends RefCounted

# Bake the live palette with godot/tools/bake_score_bank.gd. Edited lab patches
# can be auditioned immediately. Matches only look up prepared PCM.
static var patches := {}

static func prepare() -> void:
	if patches.is_empty():
		var bank := load("res://assets/audio/scoring/gameplay.res") as Resource
		if bank: patches = bank.get_meta("patches")

static func sample(id: String, intensity: float) -> AudioStreamWAV:
	prepare()
	var levels: Array = patches.get(id, [])
	if levels.is_empty():
		push_error("Missing baked scoring patch " + id)
		return null
	return levels[roundi(clampf(intensity, 0.0, 1.0) * (levels.size()-1))]
