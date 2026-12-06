extends Node

const HUD = preload("res://scripts/brass_hud.gd")
# Factories and story screens may supply more specific card, rule or lock text.
const HINTS := {
	"WORLD MAP":"Choose your next address or check a venue’s entry requirements.",
	"REST":"Advance one night. Mail and story leads can arrive while you sleep.",
	"POST":"Read letters, clues and private-table invitations left at your door.",
	"JOURNAL":"Review recent results, witness accounts and open leads.",
	"WIRELESS":"Listen to a station and read its current broadcast.",
	"WARDROBE":"Equip clothes and the lapel pin required by venue doormen.",
	"ENTER VENUE":"Travel to this address and take a seat or return to your saved hand.",
	"APARTMENT":"Return to the apartment and its desk, wardrobe and wireless.",
	"NEW SAVE":"Choose a slot for a new campaign.",
	"CONTINUE CAMPAIGN":"Return to the apartment in the active save.",
	"LOAD CAMPAIGN":"Choose an existing career slot.",
	"QUICK TOURNAMENT":"Play a league, knock-out series or championship.",
	"QUICK MATCH":"Play one match with your choice of rules and opponents.",
	"ADVANCED SETTINGS":"Change match length, decks, drinks, rules and table appearance.",
	"VIEW DECKS":"Inspect each deck and its campaign progress.",
	"RULES":"Read the rules for captures, builds and scoring.",
	"RULE SETTINGS":"Set default house rules for custom games.",
	"PAUSE":"Pause the current deal.",
	"LOAD":"Choose a saved game to open.",
	"HELP":"Read the Cassino rules and strategy guide.",
	"QUIT":"Leave this table and return to the main menu.",
	"KEEP TALKING":"Hear what else this visitor can tell you.",
	"RESUME":"Continue from the saved or paused position.",
	"VIEW DECK":"Inspect your cards, rivals and campaign route.",
	"MATCH OPTIONS":"Inspect the match rules or set up another game.",
	"RETRY TABLE":"Deal this venue again and try for a better finish.",
	"NEXT STATION":"Tune one station forward.",
	"PREVIOUS STATION":"Tune one station back.", "BACK":"Return to the previous screen.",
	"CLOSE":"Dismiss this panel and return to play.", "AUDIO CREDITS":"Read the sources, performers and reuse terms for the soundtrack.",
	"MAIN MENU":"Leave this screen and return to the title menu.",
	"SETTINGS":"Adjust display, motion and audio preferences.",
	"SCORE TALLY":"See each seat\u2019s scoring categories and final placement.",
	"PRIVATE ROOMS":"Review evidence, qualifying scores and invitations to private games.",
	"PRIVATE INVITATIONS":"See which private games you can join at this venue.",
	"HINT":"Highlight a legal play at this tutorial table.",
	"COLLECTION":"Inspect discovered items and keepsakes.",
	"TABLE RECORDS":"Compare best scores and finishes at each establishment.",
	"SWITCH COLOUR":"Save this hand and open the selected deck\u2019s campaign.",
	"DRINKS":"Inspect the venue\u2019s drinks, their effects and service status.",
	"ENCOUNTER":"Speak with the visitor and choose how to respond.",
	"SOCIAL LOG":"Review encounters and choices already recorded.",
	"STORY JOURNAL":"Read case leads and the accounts of people you have met.",
	"BOSS DECK":"Inspect the boss\u2019s printed cards and special rules.",
	"NPC PROFILES":"Review character histories and persona unlock progress.",
	"RETRY ADVICE":"Review missed targets and suggestions before another attempt.",
	"OWNED ONLY":"Switch between the full catalogue and items you own.",
	"ALL ITEMS":"Filter the catalogue to items you already own.",
	"EQUIP FOR NEXT DEAL":"Apply this collectible\u2019s effect when the next deal begins.",
	"UNEQUIP":"Remove the currently equipped collectible.",
	"REPLACE SAVE":"Erase this slot and begin a fresh career.",
	"KEEP SAVE":"Cancel replacement and preserve the current career.",
	"START":"Begin using the choices shown here.",
	"MUSIC ON":"Mute background music without muting table effects.",
	"MUSIC OFF":"Enable background music.",
	"SOUND FX ON":"Mute card, chip and score sounds.",
	"SOUND FX OFF":"Enable card, chip and score sounds.",
	"FULL MOTION":"Switch to reduced motion and suppress shake and moving particles.",
	"REDUCED MOTION":"Enable full animation and impact effects.",
	"CUSTOMISE PLAYER":"Change the name and accent colour used at your seat.",
	"HIGHSCORES":"Compare campaign and tournament records.",
	"TUTORIAL":"Choose a guided deal or a practice lesson.",
	"QUIT TO DESKTOP":"Close the game.",
	"ENTER":"Open the main menu.",
	"SKIP":"Skip the opening sequence.",
	"CONTINUE":"Advance past the current scene.",
	"PASS":"Decline this opportunity and continue play."
}

func _ready() -> void:
	get_tree().node_added.connect(on_added)

func on_added(node: Node) -> void:
	if (node is Button or (node is Label and node.theme_type_variation != &"TooltipLabel")) and not node.draw.is_connected(item_ink.bind(node)):
		node.draw.connect(item_ink.bind(node))
	if node is PopupPanel and node.theme_type_variation == &"TooltipPanel":
		node.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(8,6)))
	elif node is Label and node.theme_type_variation == &"TooltipLabel" and node.get_parent() is PopupPanel:
		var owner_view: Viewport = node.get_parent().get_parent().get_viewport()
		var available := owner_view.get_visible_rect().size - Vector2(32,28)
		if "\n" in node.text or " → " in node.text or " > " in node.text:
			var rich := preload("res://scripts/item_inspection_text.gd").make(node.text,node.get_theme_font("font"),node.get_theme_font_size("font_size"),minf(360,available.x))
			node.add_child(rich)
			if rich.get_content_height() > available.y:
				rich.custom_minimum_size.x = maxf(1,available.x)
				rich.size.x = rich.custom_minimum_size.x
			node.text = ""
			node.custom_minimum_size = Vector2(rich.size.x,rich.get_content_height())
			return
		var width := minf(360,maxf(1,available.x))
		if node.get_minimum_size().x > width:
			node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			node.custom_minimum_size.x = width
			node.set_size(Vector2(width,node.size.y),true)
			if node.get_minimum_size().y > available.y:
				node.custom_minimum_size.x = maxf(width,available.x)
				node.set_size(Vector2(node.custom_minimum_size.x,node.size.y),true)
	elif node is Button or node is Range or node is LineEdit:
		install.call_deferred(weakref(node))

func install(reference: WeakRef) -> void:
	var control := reference.get_ref() as Control
	if not is_instance_valid(control) or not control.tooltip_text.is_empty():
		return
	if control is OptionButton:
		var choices := PackedStringArray()
		for i in mini(control.item_count, 6):
			choices.append(control.get_item_text(i))
		control.tooltip_text = "Choose among " + ", ".join(choices) + (" and more." if control.item_count > 6 else ".")
	elif control is ScrollBar:
		control.tooltip_text = "Scroll to read more of this panel."
	elif control is LineEdit:
		control.tooltip_text = control.get_parent().tooltip_text if control.get_parent() is SpinBox else "Edit this value."
	elif control is Range:
		control.tooltip_text = "Adjust the value between %s and %s." % [control.min_value, control.max_value]
	elif control is Button and not control.text.is_empty():
		var caption: String = control.text.split(" · ")[0].strip_edges()
		var upper := caption.to_upper()
		control.tooltip_text = HINTS.get(upper, "")
		if control.tooltip_text.is_empty():
			if upper.begins_with("BUILD"):
				control.tooltip_text = "Combine the selected cards into the announced build."
			elif upper.begins_with("CAPTURE"):
				control.tooltip_text = "Take the selected table cards into your pile."
			elif upper.begins_with("TRAIL"):
				control.tooltip_text = "Leave your hand card face up on the table."
			else:
				control.tooltip_text = "Choose “%s”." % control.text.replace("\n", " · ").strip_edges()

const ItemNames = preload("res://scripts/item_names.gd")
const ItemInk = preload("res://shaders/item_name_ink.gdshader")

# Inspect when the engine redraws text, including reused HUD and menu controls.
func item_ink(control: Control) -> void:
	var copy: String = control.text
	if not control.has_meta("item_ink_hits") or control.get_meta("item_ink_copy") != copy:
		control.set_meta("item_ink_copy",copy)
		var hits := ItemNames.mentions(copy)
		control.set_meta("item_ink_hits",hits)
	var matches: Array = control.get_meta("item_ink_hits")
	var game = ItemNames.context(control) if not matches.is_empty() else null
	if control is Button:
		var old: Dictionary = control.get_meta("item_ink_original",{})
		if matches.is_empty() and old.is_empty(): return
		var mixed: bool = not matches.is_empty() and (matches.size() > 1 or matches[0].get_string() != copy)
		var caption := control.get_node_or_null("ItemInkCaption") as Label
		if mixed:
			if not caption:
				caption = Label.new()
				caption.name = "ItemInkCaption"
				caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
				control.add_child(caption)
				caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var frame: StyleBox = control.get_theme_stylebox("normal")
			caption.offset_left = frame.get_margin(SIDE_LEFT)
			caption.offset_right = -frame.get_margin(SIDE_RIGHT)
			caption.offset_top = frame.get_margin(SIDE_TOP)
			caption.offset_bottom = -frame.get_margin(SIDE_BOTTOM)
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			caption.horizontal_alignment = control.alignment
			caption.text_overrun_behavior = control.text_overrun_behavior
			caption.autowrap_mode = control.autowrap_mode
			caption.clip_text = true
			caption.text = copy
			caption.add_theme_font_override("font",control.get_theme_font("font"))
			caption.add_theme_font_size_override("font_size",control.get_theme_font_size("font_size"))
			var state_key: String = ["font_color","font_pressed_color","font_hover_color","font_disabled_color","font_hover_pressed_color"][control.get_draw_mode()]
			var original: Variant = old.get(state_key)
			var ordinary: Color = original if original is Color else control.get_theme().get_color(state_key,"Button") if control.get_theme() and control.get_theme().has_color(state_key,"Button") else ThemeDB.get_default_theme().get_color(state_key,"Button")
			if not old.has(state_key): ordinary = control.get_theme_color(state_key)
			caption.add_theme_color_override("font_color",ordinary)
			caption.show()
		elif caption:
			caption.hide()
		var previous_tip: String = control.get_meta("item_mention_tip","")
		if not previous_tip.is_empty() and control.tooltip_text != previous_tip:
			control.remove_meta("item_mention_tip")
		var generic := control.tooltip_text in ["",copy,"Choose “%s”." % copy]
		if not matches.is_empty() and not mixed and (generic or control.has_meta("item_mention_tip")):
			var tip := ItemNames.tooltip(copy,game)
			control.tooltip_text = tip
			control.set_meta("item_mention_tip",tip)
		elif control.has_meta("item_mention_tip"):
			control.remove_meta("item_mention_tip")
			control.tooltip_text = ""
			install(weakref(control))
		for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color","font_disabled_color"]:
			var tint := Color.TRANSPARENT if mixed else ItemNames.colour(copy,Color.TRANSPARENT,game)
			if matches.is_empty() or (not mixed and tint == Color.TRANSPARENT):
				if not old.has(key): continue
				if old[key] == null: control.remove_theme_color_override(key)
				else: control.add_theme_color_override(key,old[key])
			else:
				if not old.has(key): old[key] = control.get_theme_color(key) if control.has_theme_color_override(key) else null
				if control.get_theme_color(key) != tint: control.add_theme_color_override(key,tint)
		control.set_meta("item_ink_original",{} if matches.is_empty() else old)
		return
	if matches.is_empty():
		if control.material is ShaderMaterial and control.material.shader == ItemInk: control.material = null
		sync_item_hover(control,[])
		return
	var words: Array = []
	var regions := PackedVector4Array()
	var colours := PackedColorArray()
	for hit: RegExMatch in matches:
		var row := Rect2()
		var title := hit.get_string()
		for index in range(hit.get_start(),hit.get_end()):
			var glyph: Rect2 = control.get_character_bounds(index)
			if not glyph.has_area(): continue
			if row.has_area() and not is_equal_approx(row.position.y,glyph.position.y):
				words.append([row,title])
				row = Rect2()
			row = row.merge(glyph) if row.has_area() else glyph
		if row.has_area():
			words.append([row,title])
	# Item cards and reward previews can supply more specific inspection text.
	sync_item_hover(control,words if control.tooltip_text.is_empty() else [])
	if control.material != null and not (control.material is ShaderMaterial and control.material.shader == ItemInk): return
	for word in words:
		var tint := ItemNames.colour(word[1],Color.TRANSPARENT,game)
		if tint == Color.TRANSPARENT: continue
		var row: Rect2 = word[0]
		regions.append(Vector4(row.position.x,row.position.y,row.end.x,row.end.y))
		colours.append(tint)
	var count := mini(regions.size(),32)
	regions.resize(32)
	colours.resize(32)
	var material := control.material as ShaderMaterial
	if not material:
		material = ShaderMaterial.new()
		material.shader = ItemInk
		control.material = material
	material.set_shader_parameter("count",count)
	material.set_shader_parameter("regions",regions)
	material.set_shader_parameter("colours",colours)

# Use the same shaped glyph bounds for ink and hit testing, including wrapped names.
# Passing mouse input through the targets preserves their parent button and scroll area.
func sync_item_hover(control: Control, words: Array) -> void:
	var bounds := Rect2(Vector2.ZERO,control.size)
	var regions: Array = []
	for word in words:
		var rect: Rect2 = word[0].intersection(bounds)
		if rect.has_area(): regions.append([rect,word[1]])
	if control.get_meta("item_mention_regions",[]) == regions: return
	control.set_meta("item_mention_regions",regions)
	var targets := control.get_node_or_null("ItemMentionTargets")
	if targets:
		control.remove_child(targets)
		targets.queue_free()
	if regions.is_empty(): return
	targets = Control.new()
	targets.name = "ItemMentionTargets"
	targets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.add_child(targets)
	var game = ItemNames.context(control)
	for word in regions:
		var rect: Rect2 = word[0]
		var target := Control.new()
		target.mouse_filter = Control.MOUSE_FILTER_PASS
		target.position = rect.position
		target.size = rect.size
		target.tooltip_text = ItemNames.tooltip(word[1],game)
		targets.add_child(target)
