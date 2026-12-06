extends RefCounted

const LABELS = ["First impressions", "Where they came from", "What they kept back", "What came after"]
const PLAYER_LABELS = ["Arrival", "The Corner Room", "The Lantern Club", "The Glass Palace"]
const CLEAR_MILESTONES = [0, 4, 8, 12]

var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/backstories.json"))
var ids := {}

func _init() -> void:
	for id in content.cast:
		ids[content.cast[id].name] = id

func journal(profile: Dictionary) -> Dictionary:
	return profile.get_or_add("backstories", {"cast": {}, "origin": ""})

func visit(profile: Dictionary, id: String, table_key: String, venue: String, affinity: int) -> bool:
	if not content.cast.has(id):
		return false
	var records: Dictionary = journal(profile).cast
	var record: Dictionary = records.get_or_add(id, {"visits": {}, "reveals": [], "read": 0})
	if record.visits.has(table_key):
		return false
	record.visits[table_key] = true
	var stage: int = record.reveals.size()
	var minimum := [1, 2, 3 if affinity >= 2 else 4, 5 if affinity >= 3 else 6]
	if stage < minimum.size() and record.visits.size() >= minimum[stage]:
		record.reveals.append({"venue": venue})
	return true

func heard(profile: Dictionary, id: String) -> Array:
	var record: Dictionary = journal(profile).cast.get(id, {})
	return record.get("reveals", [])

func unread(profile: Dictionary, id: String) -> bool:
	var record: Dictionary = journal(profile).cast.get(id, {})
	return record.get("reveals", []).size() > record.get("read", 0)

func mark_read(profile: Dictionary, id: String) -> void:
	var records: Dictionary = journal(profile).cast
	if records.has(id):
		records[id].read = records[id].reveals.size()

func choose_origin(profile: Dictionary, id: String) -> bool:
	var log := journal(profile)
	if not content.origins.has(id) or not String(log.origin).is_empty():
		return false
	log.origin = id
	return true

func player_chapters(profile: Dictionary) -> int:
	var cleared := 0
	for collection in profile.get("colors", {}).values():
		cleared = maxi(cleared, int(collection.get("cleared", 0)))
	return CLEAR_MILESTONES.filter(func(goal): return cleared >= goal).size()

var portrait_art := preload("res://scripts/generated_art.gd").new()
const AVATARS = ["Rust scarf", "Dock cap", "Silk waistcoat", "Auburn bob", "Jade collar", "Burgundy jacket",
	"Indigo cloche", "Pinstripe waistcoat", "Crimson shawl", "Ochre overcoat", "Olive cardigan", "Blue work shirt"]
const AVATAR_SEXES := ["male", "male", "male", "female", "female", "female",
	"female", "male", "female", "male", "female", "male"]

static func avatar_sex(slot: int) -> String:
	return AVATAR_SEXES[slot] if slot in range(AVATAR_SEXES.size()) else "female"

func portrait(profile: Dictionary) -> Texture2D:
	var index := int(profile.get("registry_portrait", -1))
	if index < 0 or index >= AVATARS.size():
		return null
	return portrait_art.texture("portrait_registry_"+str(index))

func origin(profile: Dictionary) -> Dictionary:
	return content.origins.get(journal(profile).origin, {})

func description(entry: Dictionary) -> String:
	var luck := " Your chest voucher chance rises by one percentage point." if entry.job == "Racecourse bookie" else ""
	return "%s. %s\n%s\nEasier commission: %s. Harder: %s.%s" % [entry.job, entry.motive, entry.why, VenueStories.QUESTS[entry.easy], VenueStories.QUESTS[entry.hard], luck]

func impression(profile: Dictionary, id: String, memory: Dictionary, stat: String) -> void:
	var entry := origin(profile)
	if entry.is_empty() or memory.get("origin_met", false):
		return
	memory.origin_met = true
	memory[stat] = clampi(memory[stat] + int(id == entry.friend) - int(id == entry.foe), -3, 3)
