extends RefCounted

const FIRST_OUTFIT := 46
const LEGENDARY := 5
const RARITY_NAMES := ["Junk","Common","Uncommon","Rare","Epic","Legendary"]
static var SETS: Array = preload("res://data/fishing_gear.json").data
const ATLAS_PATH := "res://assets/art/fishing_gear/tackle.png"
const CELL := 362
# Tight, padded crops in each cell keep the gear centred at thumbnail size.
const CROPS := [Rect2(33,26,298,304), Rect2(30,25,292,326), Rect2(36,5,279,351),
	Rect2(28,13,304,343), Rect2(27,14,308,340), Rect2(28,4,301,358),
	Rect2(20,23,320,313), Rect2(22,24,318,313), Rect2(20,23,321,313),
	Rect2(21,20,321,324), Rect2(20,20,321,324), Rect2(18,20,324,325)]

static func outfit_tier(index: int) -> int:
	var tier := index-FIRST_OUTFIT
	return tier if tier >= 0 and tier < SETS.size() else -1

static func rod(tier: int) -> Dictionary:
	var line: Dictionary = SETS[tier]
	return {"id":line.rod_id,"name":line.rod_name,"tier":tier,"kind":"fishing_rod"}

static func rods() -> Array:
	return range(SETS.size()).map(rod)

static func achievement_id(tier: int) -> String:
	return "fishing_set/"+str(SETS[tier].rod_id).get_slice("/",1)

static func artwork(tier: int, is_rod: bool) -> AtlasTexture:
	var cell := tier + (6 if is_rod else 0)
	var bounds: Rect2 = CROPS[cell]
	var sprite := AtlasTexture.new()
	sprite.atlas = load(ATLAS_PATH)
	sprite.region = Rect2(bounds.position+Vector2((cell%3)*CELL,floori(cell/3.0)*CELL),bounds.size)
	sprite.filter_clip = true
	return sprite

static func bonuses(game) -> Dictionary:
	var result := {"wait_reduction":0,"length_bonus":0,"rarity_weight":0,"set_tier":-1}
	if game == null or not game.Ladder.active(game): return result
	var outfit: int = int(game.apartment().get("outfit",0))
	var tier := outfit_tier(outfit)
	var account: Dictionary = game.loot.account(game.profile)
	var worn: bool = tier >= 0 and game.Wardrobe.owned(game,outfit)
	if worn: result.wait_reduction = int(SETS[tier].wait_reduction)
	if account.owned.has(account.equipped):
		var item: Dictionary = game.loot.item(account.equipped)
		if item.get("kind","") == "fishing_rod":
			var rod_tier: int = int(item.tier)
			result.length_bonus = int(SETS[rod_tier].length_bonus)
			if worn and rod_tier == tier:
				result.rarity_weight = int(SETS[tier].rarity_weight)
				result.set_tier = tier
	return result

static func rarity_factor(step: int, bonus: int) -> int:
	return 100+step*bonus

static func wait_text(tier: int) -> String:
	return "%d%% shorter waits for bites at Sunset Pier." % int(SETS[tier].wait_reduction)

static func length_text(tier: int) -> String:
	return "+%d%% to ordinary fish length rolls at Sunset Pier, up to the species maximum." % int(SETS[tier].length_bonus)

static func pair_text(tier: int) -> String:
	return "Matching attire and rod add %d%% to the draw weight per rarity step for fish and recovered lockboxes." % int(SETS[tier].rarity_weight)
