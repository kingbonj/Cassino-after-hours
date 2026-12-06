extends RefCounted

const HUD = preload("res://scripts/brass_hud.gd")
const ICONS := {
	"bio": preload("res://assets/art/dialogue_bio.png"),
	"challenge": preload("res://assets/art/dialogue_challenge.png"),
	"leave": preload("res://assets/art/dialogue_leave.png"),
	"skip": preload("res://assets/art/dialogue_skip.tres")
}

static func symbol(button: Button, kind: String, caption: String) -> void:
	button.flat = false
	HUD.button(button)
	button.text = ""
	button.icon = ICONS[kind]
	button.add_theme_constant_override("icon_max_width",24)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(38,34)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.accessibility_name = caption
	button.tooltip_text = caption

static func biography(game, actor: String, fallback := "You’ve met, but you haven’t learnt much about them yet.") -> String:
	if game.Ladder.active(game):
		var fixture_bio: String = game.Ladder.DATA.data.fixture_biographies.get(actor,"")
		if not fixture_bio.is_empty(): return fixture_bio
	var public_details := {
		"Nell":"Her rust-coloured scarf has seen better days. Both cuffs have been mended.",
		"Cress Vale":"A regular at the card tables.",
		"Gideon Slate":"A card player with particularly deft hands.",
		"Elspeth Vane":"Handles subscriptions.",
		"Lev Solano":"An accountant.",
		"Vera Lark":"A familiar face at the bar.",
		"Therese Voerman":"One of the proprietors of the Asylum.",
		"Jeanette Voerman":"One of the proprietors of the Asylum."
	}
	if public_details.has(actor): return public_details[actor]
	for crew: Dictionary in game.staff.roster.values():
		if crew.bar == actor: return "Tends the bar and takes the house’s drink orders."
		if crew.server == actor: return "Works the floor, carrying orders between the bar and the tables."
	for guest: Dictionary in game.visitors.catalog:
		if guest.name == actor: return str(guest.job) + "."
	var id: String = game.backstories.ids.get(actor,"")
	var reveals: Array = game.profile.get("backstories",{}).get("cast",{}).get(id,{}).get("reveals",[])
	if not reveals.is_empty():
		var venue: String = reveals[0].get("venue","")
		if venue != "": return "You first got talking at " + venue + "."
	return fallback

static func action_bar(box: Panel) -> HBoxContainer:
	var existing := box.get_node_or_null("ConversationActions") as HBoxContainer
	if existing: return existing
	var bar := HBoxContainer.new()
	bar.name = "ConversationActions"
	box.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bar.offset_right = -12
	bar.offset_left = -140
	bar.offset_top = 7
	bar.alignment = BoxContainer.ALIGNMENT_END
	return bar

static func install(box: Panel,game,actor: String) -> void:
	if actor in ["","You","The night ledger"] or game.playing_as(actor): return
	var button := Button.new()
	action_bar(box).add_child(button)
	var name_on_screen: String = game.Ninth.display(game,preload("res://scripts/spoken_text.gd").display_name(actor))
	symbol(button,"bio","About "+name_on_screen)
	button.pressed.connect(func(): show_profile(box,name_on_screen,biography(game,actor)))

static func show_profile(parent: Control, title: String, copy: String, minimum := Vector2i(320,135)) -> void:
	var note := AcceptDialog.new()
	note.theme = HUD.skin()
	note.title = title
	note.dialog_text = copy
	note.dialog_autowrap = true
	parent.add_child(note)
	note.close_requested.connect(note.queue_free)
	note.confirmed.connect(note.queue_free)
	note.popup_centered(minimum)

static func install_skip(box: Panel, advance: Callable) -> void:
	var button := Button.new()
	button.name = "SkipDialogue"
	action_bar(box).add_child(button)
	symbol(button,"skip","Skip dialogue")
	button.tooltip_text = "Skip dialogue (Esc)"
	button.pressed.connect(advance)

static func header_rule(box: Panel) -> void:
	if box.has_node("DialogueHeaderRule"): return
	var rule := HUD.rule(box,Rect2())
	rule.name = "DialogueHeaderRule"
	rule.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	rule.offset_left = 14
	rule.offset_right = -14
	rule.offset_top = 43
	rule.offset_bottom = 44

static func text_button(front, caption: String, bounds: Rect2, pressed: Callable, role := HUD.ActionStyle.STANDARD, right := false) -> Button:
	var button: Button = front.action(caption,Rect2(),pressed,role)
	button.add_theme_font_size_override("font_size",FrontSettings.reading_size(button.get_theme_font_size("font_size")))
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.set_meta("dialogue_caption_height",bounds.size.y)
	button.set_meta("dialogue_caption_right",right)
	fit_caption(button,bounds.size.x)
	button.position = bounds.position
	if right: button.position.x = bounds.end.x-button.size.x
	return button

static func fit_caption(button: Button, limit: float) -> void:
	var font := button.get_theme_font("font")
	var font_size := button.get_theme_font_size("font_size")
	var padding := 28.0
	var width := minf(limit,maxf(76.0,ceilf(font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+padding))
	var caption := font.get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,maxf(1.0,width-padding),font_size)
	var height := maxf(float(button.get_meta("dialogue_caption_height")),ceilf(caption.y)+14.0)
	button.custom_minimum_size = Vector2(width,height)
	button.size = button.custom_minimum_size

static func adopt_departure(box: Panel) -> void:
	var bar := box.get_node_or_null("ConversationActions")
	if not bar: return
	for action in bar.get_children():
		if action is Button and action.icon == ICONS.leave: return
	var candidates := box.get_parent().find_children("*","Button",true,false)
	for button: Button in candidates:
		if button.disabled or not button.is_visible_in_tree(): continue
		var ancestor: Node = button
		while ancestor.get_parent() != box.get_parent(): ancestor = ancestor.get_parent()
		if ancestor.get_index() <= box.get_index(): continue
		var caption := button.text.strip_edges().to_upper()
		if caption not in ["CLOSE","BACK","APARTMENT","BACK TO THE BAR","BACK TO BAR","BACK TO VENUE","RETURN TO TABLE","BACK TO TABLE","BACK TO THE DANCE FLOOR.","LEAVE CONVERSATION","GOODBYE","BACK TO THE BANDSTAND.","BACK TO THE BOOTH.","BACK TO THE PRIVATE GALLERY.","RETURN TO THE DANCE FLOOR.","BACK TO INTERVIEWS","LEAVE THEM TO THE MUSIC.","BACK TO THE FLOOR."] : continue
		if caption == "APARTMENT" and button.get_parent() != box.get_parent(): continue
		button.reparent(bar,false)
		symbol(button,"leave","Leave conversation · "+caption.capitalize())
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		return
