extends Control

const HUD = preload("res://scripts/brass_hud.gd")
const Loot = preload("res://scripts/collectibles.gd")
const Speech = preload("res://scripts/spoken_text.gd")
const FONT = preload("res://assets/art/CassinoPixel.ttf")
const INK := Color("#f9e5bb")
const GOLD := Color("#f4b977")
const DARK := Color("#21182a")
const CENTER := Vector2(480, 300)

var game: CassinoCampaign
var art: GeneratedArt
var reduced := false
var audio_on := true
var sound_db := 0.0
var exit: Callable
var play_as: Callable
var profile_only := false
var profile_action: Callable
var profile_action_label := ""
var filter := -1
var owned_only := true
var selected := ""
var list_offset := 0
var screen := ""
var opening := false
var chest: TextureRect
var content: Control
var audio: AudioStreamPlayer
var notice := ""

func setup(career: CassinoCampaign, graphics: GeneratedArt, settings: Dictionary, back: Callable, switch_persona: Callable = Callable()) -> void:
	game = career
	art = graphics
	reduced = settings.get("reduced", false)
	audio_on = settings.get("sound", true)
	sound_db = settings.get("db", 0.0)
	exit = back
	play_as = switch_persona
	theme = HUD.skin()
	audio = AudioStreamPlayer.new()
	audio.volume_db = sound_db
	add_child(audio)
	show_collection()

func go_back() -> void:
	if opening:
		return
	if screen in ["collection", "reward"] or profile_only:
		exit.call()
	else:
		show_collection()

func reset() -> void:
	if is_instance_valid(content):
		remove_child(content)
		content.queue_free()
	content = Control.new()
	add_child(content)

func surface(area: Rect2, fill: Color, edge: Color) -> Panel:
	return HUD.plate(content,area,HUD.WALNUT if fill == DARK else fill,edge,2)

func words(copy: String, area: Rect2, font_size: int, color := INK, centered := false, wrap := false) -> Label:
	var label := Label.new()
	label.text = copy
	label.position = area.position
	label.clip_text = true
	label.clip_contents = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(label)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = maxi(1, floori(area.size.y / (FONT.get_height(font_size) + label.get_theme_constant("line_spacing"))))
	label.size = area.size
	label.tooltip_text = copy
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	return label

func action(copy: String, area: Rect2, callback: Callable, accent := false) -> Button:
	var button := Button.new()
	button.text = copy
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.position = area.position
	button.size = area.size
	HUD.button(button,accent)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	content.add_child(button)
	return button

func graphic(texture: Texture2D, area: Rect2) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.position = area.position
	view.size = area.size
	view.pivot_offset = area.size / 2
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(view)
	return view

func frame(title: String, back: Callable) -> void:
	surface(Rect2(90, 44, 780, 512), DARK, GOLD)
	words(title, Rect2(114, 61, 616, 46), 30, GOLD)
	if back.is_valid():
		action("BACK", Rect2(752, 71, 92, 33), back)

func show_collection() -> void:
	screen = "collection"
	reset()
	frame("COLLECTION", exit)
	var collection := Loot.account(game.profile)
	words("%d / %d discovered" % [game.loot.discovered(game.profile), game.loot.catalog.size()],
		Rect2(115, 119, 450, 32), 20)
	action("NPC PROFILES", Rect2(464, 117, 180, 38), func(): show_profiles())
	var rarity_filter := OptionButton.new()
	rarity_filter.position = Vector2(116, 167)
	rarity_filter.size = Vector2(131, 32)
	rarity_filter.add_item("All rarities")
	for name in Loot.NAMES:
		rarity_filter.add_item(name)
	rarity_filter.select(filter + 1)
	rarity_filter.item_selected.connect(func(value):
		filter = value - 1
		list_offset = 0
		show_collection())
	content.add_child(rarity_filter)
	action("OWNED ONLY" if owned_only else "ALL ITEMS", Rect2(258, 167, 111, 33), func():
		owned_only = not owned_only
		list_offset = 0
		show_collection())
	action("JUNK", Rect2(380, 167, 62, 33), show_junk)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(116, 213)
	scroll.size = Vector2(326, 312)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var listing := VBoxContainer.new()
	listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(listing)
	var available := game.loot.catalog + game.loot.signatures.filter(func(entry): return collection.owned.has(entry.id))
	var items: Array = available.filter(func(entry):
		return (filter < 0 or entry.tier == filter) and (not owned_only or collection.owned.has(entry.id)))
	if not items.any(func(entry): return entry.id == selected):
		selected = "" if items.is_empty() else items[0].id
	for entry in items:
		var item := Button.new()
		var marker := " · EQUIPPED" if collection.equipped == entry.id else ""
		if not collection.owned.has(entry.id):
			marker = " · LOCKED"
		item.text = entry.name + marker
		item.tooltip_text = Loot.tooltip(entry, marker.trim_prefix(" · ").capitalize())
		item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.custom_minimum_size.y = 34
		item.add_theme_color_override("font_color", Loot.COLOURS[entry.tier])
		item.pressed.connect(func():
			selected = entry.id
			list_offset = scroll.scroll_vertical
			show_collection())
		listing.add_child(item)
	scroll.set_deferred("scroll_vertical", list_offset)
	if selected.is_empty():
		words("Your first finds will appear here.", Rect2(468, 240, 371, 150), 21, INK, true, true)
		return
	var entry := game.loot.item(selected)
	var color: Color = Loot.COLOURS[entry.tier]
	var owned: bool = collection.owned.has(entry.id)
	var tip := Loot.tooltip(entry, "×%d owned" % collection.owned[entry.id] if owned else "Locked")
	Loot.hover(surface(Rect2(463, 180, 381, 278), Color("#2c233b"), color),tip)
	Loot.hover(graphic(Loot.icon(art, entry), Rect2(603, 191, 101, 92)),tip)
	Loot.hover(words(entry.name, Rect2(475, 284, 357, 42), 24, color, true),tip)
	Loot.hover(words("%s · %s%s" % [Loot.NAMES[entry.tier], Loot.TYPES[entry.kind],
		" · ×%d owned" % collection.owned[entry.id] if owned else " · Locked"], Rect2(475, 328, 357, 30), 17, INK, true),tip)
	Loot.hover(words(Loot.text(entry), Rect2(481, 362, 345, 79), 17, INK, true, true),tip)
	var equipped: bool = collection.equipped == entry.id
	var equip_button := action("UNEQUIP" if equipped else "EQUIP FOR NEXT DEAL", Rect2(506, 469, 294, 42),
		func():
			notice = ""
			if not game.equip_reward("" if equipped else entry.id):
				notice = "The collection could not be saved."
			show_collection(), true)
	equip_button.disabled = not owned
	if not notice.is_empty():
		words(notice, Rect2(464, 514, 362, 27), 13, GOLD, true)

func show_profiles(id := "", single := false) -> void:
	screen = "profiles"
	profile_only = single or profile_only
	reset()
	frame("NPC PROFILES", go_back)
	var known: Array = game.backstories.content.cast.keys().filter(func(actor):
		return game.profile_completion(actor) > 0)
	var colours := game.public_colors().size()
	var completion_summary := game.personas.completion(game.profile, game.backstories,
		game.loot.discovered(game.profile), game.loot.catalog.size(), colours)
	if known.has(id) and game.backstories.unread(game.profile, id):
		game.backstories.mark_read(game.profile, id)
		game.persist_profile()
	words("%d / %d profiles found · %d completed NPC campaigns · %d%% roster and collection mastery" % [
		known.size(), game.personas.entries.size(), completion_summary.campaigns, completion_summary.percent],
		Rect2(115, 110, 730, 31), 16)
	if profile_action.is_valid():
		action(profile_action_label, Rect2(117, 151, 260, 33), profile_action)
	elif play_as.is_valid() and not game.persona_id().is_empty():
		var original := action("RETURN TO ORIGINAL CAREER", Rect2(117, 151, 266, 33), func(): play_as.call(""))
		original.disabled = not game.can_switch_player("")
		if original.disabled: original.tooltip_text = "Finish this circuit and choose an ending to switch players."
	var roster := column(Rect2(115, 196, 264, 329))
	for actor in known:
		var row := Button.new()
		row.text = "%s · %d%%" % [Speech.display_name(game.backstories.content.cast[actor].name), game.profile_completion(actor)]
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.custom_minimum_size.y = 34
		row.disabled = actor == id
		row.pressed.connect(func(): show_profiles(actor))
		roster.add_child(row)
	if not known.has(id):
		words("Choose a discovered profile." if not known.is_empty() else "Meet characters in campaign to discover profiles.",
			Rect2(400, 218, 441, 103), 20, INK, true, true)
		return

	var actor: Dictionary = game.backstories.content.cast[id]
	var actor_name := Speech.display_name(actor.name)
	var completion := game.profile_completion(id)
	words(actor_name, Rect2(400, 148, 358, 37), 24, GOLD)
	var face:=graphic(art.texture("portrait_" + id), Rect2(Vector2(777,151),CharacterArt.PORTRAIT_SIZE))
	game.Asylum.apply_npc_appearance(game,face,actor.name)
	words("%d%% discovered" % completion, Rect2(400, 189, 365, 28), 18, GOLD)
	var dossier := column(Rect2(400, 224, 442, 258))
	var discoveries := game.backstories.heard(game.profile, id)
	for i in range(discoveries.size()):
		dossier_line(dossier, game.backstories.LABELS[i], actor.beats[i])
	var collection: Dictionary = game.personas.account(game.profile)
	if collection.keepsakes.has(id):
		var keepsake: String = collection.keepsakes[id]
		dossier_object(dossier,"memento_" + id,"Discovered keepsake",keepsake,game.visitors.keepsake_tooltip(keepsake,1,actor.name))
	var finds: Array = collection.get("items", {}).get(id, [])
	for index in finds.size():
		var item: String = finds[index]
		dossier_line(dossier,"Items received" if index == 0 else "",item,game.visitors.keepsake_tooltip(item,1,actor.name))
	if completion == 100:
		var signature := game.loot.item("signature:" + id)
		dossier_object(dossier,"signature_" + id,"Signature reward",signature.name,Loot.tooltip(signature))
		dossier_line(dossier, "Playable ability", game.personas.describe(id))
		var cleared := game.personas.cleared_colors(game.profile, id)
		words("%d / %d colours cleared as %s" % [cleared, colours, actor_name],
			Rect2(400, 487, 438, 26), 15, GOLD)
		if play_as.is_valid():
			var has_career: bool = game.persona_id() == id or collection.runs.has(id)
			var verb := "RESUME AS " if has_career else "PLAY AS "
			var select := action(verb + actor_name.to_upper(), Rect2(400, 515, 440, 30), func(): play_as.call(id), true)
			select.disabled = not game.can_switch_player(id)
			if select.disabled: select.tooltip_text = "Finish this circuit and choose an ending to switch players."
		else:
			words("Playable from Collection on the main menu.", Rect2(400, 516, 437, 27), 14)

func column(area: Rect2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	scroll.add_child(rows)
	return rows

func dossier_object(rows: VBoxContainer, art_key: String, heading: String, name: String, tip: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	rows.add_child(row)
	Loot.hover(row,tip)
	var icon := TextureRect.new()
	icon.texture = Loot.texture(art, art_key)
	icon.custom_minimum_size = Vector2(53, 53)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	Loot.hover(icon,tip)
	var caption := VBoxContainer.new()
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	dossier_line(caption, heading, name, tip)

func dossier_line(rows: VBoxContainer, heading: String, prose: String, tip := "") -> void:
	if not heading.is_empty():
		var label := Label.new()
		label.text = heading
		label.add_theme_color_override("font_color", GOLD)
		label.add_theme_font_size_override("font_size", 15)
		rows.add_child(label)
		if not tip.is_empty(): Loot.hover(label,tip)
	var detail := Label.new()
	detail.text = prose
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(detail)
	if not tip.is_empty(): Loot.hover(detail,tip)

func show_junk() -> void:
	screen = "junk"
	reset()
	frame("JUNK DRAWER", show_collection)
	var account := Loot.account(game.profile)
	var count := 0
	for id in Loot.JUNK:
		if not account.junk.has(id):
			continue
		@warning_ignore("integer_division")
		var y: float = 180 + (count / 3) * 162
		var x: float = 120 + (count % 3) * 242
		var tip := "%s\nJunk drawer · ×%d collected\nFound in a duplicate chest. No table effect." % [Loot.JUNK[id],account.junk[id]]
		Loot.hover(surface(Rect2(x, y, 229, 145), Color("#262232"), Color("#756f81")),tip)
		Loot.hover(graphic(Loot.texture(art, "junk_" + id), Rect2(x + 64, y + 8, 101, 87)),tip)
		Loot.hover(words(Loot.JUNK[id], Rect2(x + 5, y + 96, 219, 24), 16, INK, true),tip)
		Loot.hover(words("×%d" % account.junk[id], Rect2(x + 5, y + 120, 219, 21), 14, GOLD, true),tip)
		count += 1
	words("Duplicate rolls leave junk or nothing. Empty chests: %d." % account.empty_draws,
		Rect2(117, 119, 727, 34), 18)
	if count == 0:
		words("Nothing in the junk drawer yet.", Rect2(211, 235, 538, 105), 22, INK, true)

func show_chest(reward: Dictionary) -> void:
	screen = "chest"
	reset()
	frame("VICTORY CHEST", Callable())
	words(reward.source, Rect2(156, 116, 648, 36), 19, GOLD, true)
	chest = graphic(Loot.texture(art, "loot_closed"), Rect2(331, 146, 298, 282))
	reveal_chest(reward)

func cue(path: String) -> void:
	if audio_on and DisplayServer.get_name() != "headless":
		audio.stream = load("res://assets/audio/" + path + ".wav")
		audio.play()

func reveal_chest(reward: Dictionary) -> void:
	opening = true
	for child in content.get_children():
		if child is Button:
			child.disabled = true
	var entry := game.loot.item(reward.id)
	cue("count")
	if not reduced:
		var wiggle := chest.create_tween()
		for angle in [-.09, .10, -.09, .09, 0.0]:
			wiggle.tween_property(chest, "rotation", angle, .09)
		wiggle.tween_property(chest, "scale", Vector2(1.12, .89), .11)
		await wiggle.finished
	chest.texture = Loot.texture(art, "loot_open")
	cue("impact_0" if reward.duplicate else "impact_" + str(mini(4, int(entry.tier))))
	if not reduced:
		await burst(entry, reward)
	show_reward(entry, reward)
	opening = false

func burst(entry: Dictionary, reward: Dictionary) -> void:
	var tier: int = 0 if reward.duplicate else entry.tier
	var color: Color = Loot.COLOURS[tier]
	var light := surface(Rect2(92, 46, 776, 508), Color(color, .32 if tier >= 4 else .21), Color.TRANSPARENT)
	var bloom := create_tween()
	bloom.tween_property(light, "modulate:a", 0.0, .29)
	var size_boost := 1 + tier * .13
	var scatter := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in range(12 + tier * 5):
		var angle := TAU * i / (12 + tier * 5)
		var spark := graphic(art.texture("spark" if i % 2 == 0 else "highlight"),
			Rect2(CENTER - Vector2(15, 15), Vector2(30, 30)))
		spark.modulate = color
		var finish := spark.position + Vector2.from_angle(angle) * Vector2(220, 134) * size_boost
		scatter.tween_property(spark, "position", finish, .54)
		scatter.tween_property(spark, "modulate:a", 0.0, .54)
	var junk: String = reward.get("junk", "")
	var image := Loot.icon(art, entry) if not reward.duplicate else null if junk.is_empty() else Loot.texture(art, "junk_" + junk)
	if image:
		var prize := graphic(image, Rect2(430, 260, 100, 100))
		prize.scale = Vector2.ONE * .3
		prize.modulate.a = .15
		scatter.tween_property(prize, "position:y", 166.0, .54)
		scatter.tween_property(prize, "scale", Vector2.ONE * 1.15, .54)
		scatter.tween_property(prize, "modulate:a", 1.0, .32)
	await scatter.finished

func reward_description(copy: String, has_voucher: bool) -> void:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(463, 271)
	scroll.size = Vector2(298, 143)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var prose := Label.new()
	prose.text = copy
	prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose.add_theme_font_size_override("font_size", 17)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	rows.add_child(prose)
	preload("res://scripts/campaign_lessons.gd").inline_tip(game,rows,"vouchers" if has_voucher else "loot")

func show_reward(entry: Dictionary, reward: Dictionary) -> void:
	screen = "reward"
	reset()
	frame("CHEST OPENED", Callable())
	var color: Color = Loot.COLOURS[0 if reward.duplicate else entry.tier]
	var headline: String = Loot.NAMES[entry.tier].to_upper() + (" ROLL · DUPLICATE" if reward.duplicate else "")
	words(headline, Rect2(202, 120, 556, 32), 24, color, true)
	surface(Rect2(175, 165, 610, 304), Color("#31223e"), color)
	var icon: Texture2D
	var title: String
	var description: String
	var status: String
	if reward.duplicate:
		var junk: String = reward.get("junk", "")
		icon = Loot.texture(art, "loot_open" if junk.is_empty() else "junk_" + junk)
		title = "Nothing Inside" if junk.is_empty() else Loot.JUNK[junk]
		description = "The chest held a duplicate of "+str(entry.name)+"."
		status = "Nothing added" if junk.is_empty() else "Added to the junk drawer"
	else:
		icon = Loot.icon(art, entry)
		title = entry.name
		description = Loot.text(entry)
		status = "Added to your collection"
	var bonuses := []
	if reward.get("advice_voucher",false):
		bonuses.append("Move voucher · One recommended play")
		if reward.duplicate and reward.get("junk","").is_empty():
			title = "Move Voucher"
			status = "Added to your vouchers"
			description = "On your turn, open Actions and spend this voucher to highlight a play."
	if reward.get("drink_voucher", false):
		bonuses.append("Drinks voucher · One free order at any bar")
		if reward.duplicate and reward.get("junk", "").is_empty():
			if not reward.get("advice_voucher",false):
				title = "Drinks Voucher"
				status = "Voucher added to your tab"
				description = "Use it when ordering a drink for a match."
	if not bonuses.is_empty():
		words("\n".join(bonuses),Rect2(139,452,682,54),17,GOLD,true,true)
	var tip := "%s\n%s\n%s" % [title,status,description] if reward.duplicate else Loot.tooltip(entry,"Newly collected")
	Loot.hover(graphic(icon, Rect2(193, 184, 243, 258)),tip)
	Loot.hover(words(title, Rect2(463, 190, 299, 76), 24, color, false, true),tip)
	reward_description(description,not bonuses.is_empty())
	words(status, Rect2(463, 427, 299, 25), 15, GOLD)
	action("CONTINUE", Rect2(374, 510, 212, 33), exit, true).grab_focus()
