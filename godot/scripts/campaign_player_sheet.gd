extends Panel

const HUD = preload("res://scripts/brass_hud.gd")
const Layout = preload("res://scripts/dialogue_layout.gd")
const Art = preload("res://scripts/generated_art.gd")
const CharacterArt = preload("res://scripts/character_art.gd")
const Speech = preload("res://scripts/spoken_text.gd")
const ItemNames = preload("res://scripts/item_names.gd")
const WorldHistory = preload("res://scripts/world_history.gd")

var game: CassinoCampaign
var leave: Callable
var switch_deck: Callable
var tabs: HBoxContainer
var rows: VBoxContainer
var scroll: ScrollContainer


static func portrait(career: CassinoCampaign) -> Texture2D:
	var face: Texture2D
	if not career.persona_id().is_empty():
		face = CharacterArt.new().texture(career.persona_name(),"portrait")
	if not face: face = career.backstories.portrait(career.profile)
	return face if face else Art.new().texture("portrait_original_player")


static func portrait_target(parent: Control, area: Rect2, open: Callable, disabled := false) -> Button:
	var target := Button.new()
	target.name = "PlayerPortrait"
	target.position = area.position
	target.size = area.size
	target.tooltip_text = "Character sheet is unavailable during a match." if disabled else "Open your character sheet"
	target.accessibility_name = target.tooltip_text
	target.disabled = disabled
	target.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	target.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	target.add_theme_stylebox_override("hover",HUD.frame(Color("#ffe8be15"),HUD.BRASS))
	target.add_theme_stylebox_override("pressed",HUD.frame(Color("#ffe8be24"),HUD.BRASS))
	target.add_theme_stylebox_override("focus",HUD.focus_frame())
	target.pressed.connect(open)
	parent.add_child(target)
	return target


func setup(career: CassinoCampaign, close: Callable, change: Callable) -> void:
	name = "CampaignPlayerSheet"
	game = career
	leave = close
	switch_deck = change
	theme = HUD.skin()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel",HUD.frame(HUD.WALNUT,HUD.BRASS,2))
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+side,20)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",14)
	column.add_child(header)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel",HUD.frame(HUD.LACQUER,FrontSettings.accent_colour(game.profile.get("accent",0))))
	header.add_child(frame)
	var face := TextureRect.new()
	face.custom_minimum_size = Vector2(62,62)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture = portrait(game)
	frame.add_child(face)
	game.Asylum.apply_appearance(game,face)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(identity)
	line(identity,game.persona_name(),28,HUD.PAPER)
	line(identity,WorldHistory.weekday_date(game.apartment().night),15,HUD.QUIET_INK)
	var close_button := action(header,"BACK",leave,HUD.ActionStyle.QUIET)
	close_button.custom_minimum_size.x = 108
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HUD.divider(column)
	tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation",6)
	column.add_child(tabs)
	var group := ButtonGroup.new()
	for section in ["Overview","Relationships","Deck"]:
		var tab := action(tabs,section,show_section.bind(section),HUD.ActionStyle.TAB)
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = section == "Overview"
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll = ScrollContainer.new()
	scroll.name = "PlayerSheetScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	column.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",10)
	scroll.add_child(rows)
	fit_to_stage()
	get_viewport().size_changed.connect(fit_to_stage,CONNECT_DEFERRED)
	show_section("Overview")
	tabs.get_child(0).grab_focus()


func fit_to_stage() -> void:
	var area := Layout.available_area(get_parent_control()).grow(-Layout.MARGIN)
	size = Vector2(minf(860,area.size.x),minf(505,area.size.y))
	position = (area.get_center()-size*.5).round()


func show_section(section: String) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	match section:
		"Overview": overview()
		"Relationships": relationships()
		"Deck": decks()


func overview() -> void:
	var wallet := game.progress(game.state.color)
	var results := game.campaign_match_record()
	var metrics := HBoxContainer.new()
	metrics.add_theme_constant_override("separation",8)
	rows.add_child(metrics)
	metric(metrics,"Credits",str(wallet.credits))
	metric(metrics,"Won",str(results.wins))
	metric(metrics,"Lost",str(results.losses))
	metric(metrics,"Drawn",str(results.draws))
	metric(metrics,"Forfeited",str(results.forfeits))
	line(rows,"%s circuit wallet · Match record across your circuits" % game.color(game.state.color).name,14,HUD.QUIET_INK)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",12)
	rows.add_child(columns)
	var clothes := compartment(columns,"Wearing")
	var home := game.apartment()
	var outfit := clampi(int(home.get("outfit",0)),0,game.Wardrobe.CLOTHES.size()-1)
	item(clothes,game.Wardrobe.CLOTHES[outfit][0],game.Wardrobe.use_tooltip(game,outfit))
	if home.get("pin",false): item(clothes,"Silver lapel pin",game.Wardrobe.pin_tooltip(game))
	var carry := compartment(columns,"Carrying")
	var equipped := game.loot.item(Collectibles.account(game.profile).equipped)
	if not equipped.is_empty(): item(carry,equipped.name,Collectibles.tooltip(equipped))
	line(carry,"%d drink vouchers · %d move vouchers" % [game.drink_vouchers(),game.advice_vouchers()],16)
	var courier: String = game.circuit_file().get("courier","")
	if game.statements.cases.has(courier):
		var exhibit: String = game.statements.cases[courier].exhibit
		item(carry,exhibit,exhibit+"\n"+game.statements.exhibit_use(game,courier))
	var tide := game.Tide.book(game)
	if tide.get("egg",false): item(carry,"Fabergé egg",ItemNames.tooltip("Fabergé egg",game))
	else:
		for fragment: String in tide.get("fragments",[]): item(carry,fragment,ItemNames.tooltip(fragment,game))
	for trinket: String in game.social_log().satchel:
		item(carry,trinket,"A buyer who approaches your table pays 3 credits for the oldest piece in your satchel.")
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation",12)
	rows.add_child(bottom)
	var circuit := compartment(bottom,"Career")
	var occupation: String = game.backstories.origin(game.profile).get("job","")
	if not occupation.is_empty(): line(circuit,occupation,17)
	line(circuit,"%s deck · %d standing" % [game.color(game.state.color).name,wallet.standing],17)
	line(circuit,"%d/%d tables cleared · Best score %d" % [wallet.cleared,game.LEVELS,wallet.best],16)
	var social := compartment(bottom,"Relationship status")
	line(social,relationship_status(),17)


func relationship_status() -> String:
	var current := game.Relationships.current(game)
	var other := Speech.display_name(game.Relationships.other_name(game,current))
	match current.get("kind",""):
		"home": return "Living with " + other
		"dating": return "Seeing " + other
		"family": return ("Joining " if current.get("pending",false) else "Part of the household of ") + other
	return "Single"


func relationships() -> void:
	line(rows,relationship_status(),22)
	var home := game.apartment()
	var contact_records: Dictionary = home.get("relationships",{})
	var names: Array = contact_records.keys()
	names.sort_custom(func(a,b): return Speech.display_name(a).nocasecmp_to(Speech.display_name(b)) < 0)
	if names.is_empty():
		line(rows,"Your relationships will appear here as you get to know people.",16,HUD.QUIET_INK)
		return
	for actor: String in names:
		var panel := compartment(rows,Speech.display_name(actor))
		line(panel,"%s · %d/10" % [game.relationship_label(actor),game.relationship_value(actor)],16)


func decks() -> void:
	var active := game.color(game.state.color)
	var selector := HBoxContainer.new()
	selector.add_theme_constant_override("separation",8)
	rows.add_child(selector)
	var picker := OptionButton.new()
	picker.name = "CampaignDeckPicker"
	picker.custom_minimum_size.y = 39
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HUD.style_action(picker,HUD.ActionStyle.STANDARD)
	for deck in game.unlocked_decks():
		picker.add_item(deck.name + (" · Equipped" if deck.id == active.id else ""))
		var index := picker.item_count - 1
		picker.set_item_metadata(index,deck.id)
		if deck.id == active.id: picker.select(index)
	selector.add_child(picker)
	var feedback := Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var apply := action(selector,"EQUIP DECK",func():
		if not switch_deck.call(picker.get_selected_metadata()):
			feedback.text = "Couldn’t save the deck change. Try again."
			feedback.show(),HUD.ActionStyle.PRIMARY)
	apply.name = "EquipCampaignDeck"
	apply.custom_minimum_size.x = 160
	apply.disabled = true
	rows.add_child(feedback)
	feedback.hide()
	var notes := compartment(rows,"Deck details")
	var effect := line(notes,"",17)
	var record := line(notes,"",16,HUD.QUIET_INK)
	var signature := line(notes,"",16)
	signature.mouse_filter = Control.MOUSE_FILTER_PASS
	var update := func(index: int):
		var id: String = picker.get_item_metadata(index)
		var ability: Array = game.DeckTrait.TRAITS[id]
		var circuit: Dictionary = game.profile.colors.get(id,{})
		apply.disabled = id == active.id or not game.can_switch_campaign_deck()
		feedback.hide()
		effect.text = "%s · %s" % [ability[0],ability[1]]
		record.text = "%d/%d tables cleared · %d changed cards" % [circuit.get("cleared",0),game.LEVELS,circuit.get("equipped",{}).size()]
		var table_item: Dictionary = game.Items.SIGNATURES.get(id,{}) if circuit.get("cleared",0) >= 4 else {}
		signature.visible = not table_item.is_empty()
		if signature.visible:
			signature.text = "Table item · " + table_item.name
			signature.tooltip_text = ItemNames.tooltip(table_item.name,game)
	picker.item_selected.connect(update)
	update.call(picker.selected)
	line(rows,"Each deck has its own circuit progress and credits. Equipping another deck saves your current circuit.",15,HUD.QUIET_INK)


func line(parent: Container, copy: String, point := 17, colour := HUD.PAPER) -> Label:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",point)
	label.add_theme_color_override("font_color",colour)
	parent.add_child(label)
	return label


func compartment(parent: Container, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := HUD.frame(HUD.LACQUER,HUD.BRONZE).duplicate() as StyleBoxTexture
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]: frame.set_content_margin(side,12)
	panel.add_theme_stylebox_override("panel",frame)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	line(column,title,15,HUD.BRASS)
	return column


func metric(parent: Container, caption: String, value: String) -> void:
	var box := compartment(parent,caption)
	line(box,value,24)


func item(parent: Container, title: String, tip: String) -> void:
	var label := line(parent,title,17,ItemNames.colour(title,HUD.PAPER))
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.tooltip_text = tip
	if tip != "":
		label.focus_mode = Control.FOCUS_ALL
		label.set_meta("pad_inspect",true)


func action(parent: Container, caption: String, run: Callable, role: HUD.ActionStyle) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 38
	HUD.style_action(button,role)
	button.pressed.connect(run)
	parent.add_child(button)
	return button
