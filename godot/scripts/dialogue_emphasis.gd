extends RefCounted

const ItemNames = preload("res://scripts/item_names.gd")

const PALETTE = preload("res://scripts/collectibles.gd").COLOURS
const QUEST_TIERS := {"build":0,"treasure":1,"haul":2,"variety":2,"sweep":3,"switch":3,"own_build":3,"streak":4}
const STARS := [0,2,3,4,5]
static var amounts := RegEx.create_from_string("(?i)\\b(earn|win|receive|award(?:ed)?|pays you|pays out|purse of|reach|score)\\s+(\\d+)\\s+(credits?|campaign points?|Cassino points?|points?)\\b")

static func credits(value: int) -> int:
	var thresholds := [2,6,12,20,30]
	for tier in thresholds.size():
		if value < thresholds[tier]: return tier
	return 5

static func puzzle_reward(game, entry: Dictionary) -> int:
	if entry.reward.has("item"): return game.loot.item(entry.reward.item).tier
	if entry.reward.has("knowledge"): return 4
	return credits(entry.reward.credits)

# Authors can mark an exact phrase with its encounter-specific difficulty or
# actual item tier. Only explicit target/payout language gets an automatic tint.
static func phrases(text: String, authored := {}) -> Dictionary:
	var result := authored.duplicate()
	for hit in amounts.search_all(text):
		var amount := int(hit.get_string(2))
		var unit := hit.get_string(3).to_lower()
		var phrase := hit.get_string()
		if result.has(phrase): continue
		if unit.begins_with("credit"):
			result[phrase] = credits(amount)
		elif hit.get_string(1).to_lower() in ["reach","score","earn"]:
			result[phrase] = clampi(floori(amount / (180.0 if unit.begins_with("campaign") else 5.0)),0,5)
	return result

const Speech = preload("res://scripts/spoken_text.gd")

static func paragraph(parent: Control, prose: String, normal: Color, marks: Dictionary, font_size := 18, spans := [], game = null) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.fit_content = true
	rich.scroll_active = false
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rich.add_theme_font_override("normal_font",preload("res://assets/art/CassinoPixel.ttf"))
	rich.add_theme_font_size_override("normal_font_size",FrontSettings.reading_size(font_size))
	rich.add_theme_color_override("default_color",normal)
	rich.accessibility_name = prose
	parent.add_child(rich)
	append(rich,prose,marks,spans,game)
	return rich

static func append(rich: RichTextLabel, prose: String, marks: Dictionary, spans: Array, game = null) -> void:
	var cursor := 0
	for span: Array in spans:
		marked(rich,prose.substr(cursor,span[0]-cursor),marks,game)
		rich.push_color(Speech.colour(span[2],game))
		marked(rich,prose.substr(span[0],span[1]-span[0]),marks,game)
		rich.pop()
		cursor=span[1]
	marked(rich,prose.substr(cursor),marks,game)

static func marked(rich: RichTextLabel, prose: String, marks: Dictionary, game) -> void:
	if marks.is_empty():
		ItemNames.append(rich,prose,game,true)
		return
	var cursor := 0
	while cursor < prose.length():
		var start := prose.length()
		var phrase := ""
		for key: String in marks:
			if key.is_empty(): continue
			var at := prose.find(key,cursor)
			if at >= 0 and (at < start or (at == start and key.length() > phrase.length())):
				start = at
				phrase = key
		ItemNames.append(rich,prose.substr(cursor,start-cursor),game,true)
		if phrase.is_empty(): break
		var tint: Variant = marks[phrase]
		rich.push_color(tint if tint is Color else PALETTE[tint])
		ItemNames.append(rich,phrase,game,true)
		rich.pop()
		cursor = start + phrase.length()
