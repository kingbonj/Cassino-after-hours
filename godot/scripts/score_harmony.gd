extends RefCounted

const GUIDE = preload("res://data/score_harmony.json")

# A locally prominent bass pitch can support a short orchestral accent.
# Uncertain windows intentionally carry no harmonic recommendation.
static func pitch_class(track: String, playback_seconds: float) -> int:
	var sequence: String = GUIDE.data.get(track.get_file().get_basename(), "")
	var index := floori(playback_seconds*2)
	if index < 0 or index >= sequence.length(): return -1
	var note := sequence.unicode_at(index)-65
	return note if note >= 0 and note < 12 else -1

# Whole-track estimates from the shipped recording. When the two best tonic
# fits are close, leave the choice to the director's sparse fallback voicing.
const CONTEXT = preload("res://data/score_track_context.json")

static func tonal_centre(track: String) -> int:
	return CONTEXT.data.get(track.get_file().get_basename(), {}).get("tonic", -1)

static func tempo_bpm(track: String) -> float:
	return CONTEXT.data.get(track.get_file().get_basename(), {}).get("tempo_bpm", 0.0)
