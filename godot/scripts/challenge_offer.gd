extends RefCounted

const HUD = preload("res://scripts/brass_hud.gd")
const Character = preload("res://scripts/character_art.gd")
const Pixel = preload("res://assets/art/CassinoPixel.ttf")
const Actions = preload("res://scripts/dialogue_actions.gd")
const Dialogue = preload("res://scripts/dialogue_layout.gd")
const Speech = preload("res://scripts/spoken_text.gd")

class Confirmation extends Window:
	var back: Callable
	var reviewing := false
	var portrait: TextureRect
	var heading: Label
	var body: VBoxContainer
	var actions: HBoxContainer
	var margin: MarginContainer
	var column: VBoxContainer
	var separator: HSeparator
	var dialogue: WeakRef

	func fit_content() -> void:
		var surface := get_parent() as Control
		var available: Rect2 = surface.get_global_transform_with_canvas() * Dialogue.available_area(surface)
		available = available.grow(-12)
		var sheet := dialogue.get_ref() as Panel if dialogue else null
		var art := Dialogue.artwork_for(sheet)
		if is_embedded() and art and art.is_visible_in_tree():
			var bounds: Rect2 = art.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,art.size)
			var left := maxf(available.position.x,bounds.end.x+Dialogue.MARGIN)
			available.size.x = maxf(1,available.end.x-left)
			available.position.x = left
		var width := mini(floori(available.size.x), 1000 if reviewing else int(Dialogue.MAX_WIDTH))
		var canvas := margin.get_parent() as PanelContainer
		var insets := canvas.get_theme_stylebox("panel").get_minimum_size() + Vector2(
			margin.get_theme_constant("margin_left")+margin.get_theme_constant("margin_right"),
			margin.get_theme_constant("margin_top")+margin.get_theme_constant("margin_bottom"))
		var text_width := maxf(1,width-insets.x)
		var opening := portrait.get_parent() as HBoxContainer
		heading.size.x = text_width - (portrait.custom_minimum_size.x + opening.get_theme_constant("separation") if portrait.visible else 0.0)
		var header_height := maxf(heading.get_minimum_size().y,portrait.custom_minimum_size.y if portrait.visible else 0.0)
		var body_height := 0.0
		for child: Label in body.get_children():
			if not child.visible: continue
			child.size.x = text_width
			if body_height > 0: body_height += body.get_theme_constant("separation")
			body_height += child.get_minimum_size().y
		var height := ceili(body_height+insets.y+header_height+separator.get_combined_minimum_size().y+
			actions.get_combined_minimum_size().y+(column.get_child_count()-1)*column.get_theme_constant("separation"))+2
		var extent := Vector2i(width,mini(height,floori(available.size.y)))
		if is_embedded():
			size = extent
			position = Vector2i(available.get_center()-Vector2(extent)*.5)
			if not visible:
				show()
				grab_focus()
		else:
			popup_centered_clamped(extent,.98)

	func parent_resized() -> void:
		if visible: fit_content()

	func go_back() -> void:
		if back.is_valid(): back.call()

	func _input(event: InputEvent) -> void:
		if not visible: return
		if event.is_action_pressed("ui_cancel"):
			set_input_as_handled()
			go_back()
		elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
			# An embedded Window receives its focused events before the parent viewport.
			var pad := get_tree().root.get_node_or_null("Gamepad")
			if pad:
				set_input_as_handled()
				pad._input(event)

static func add_to(replies: VBoxContainer, game, who: String, play_now := Callable(), at_home := false, town := "", in_club := false) -> void:
	if not play_now.is_valid() or not game.private_games.can_ask(game,who): return
	var surface: Node = replies
	while surface and not surface.has_node("DialogueBox/ConversationActions"):
		surface = surface.get_parent()
	if surface and Dialogue.awaiting_answer(surface): return
	var offer := VBoxContainer.new()
	offer.name = "PrivateChallenge"
	replies.add_child(offer)
	var invitation: Dictionary = {} if in_club else game.private_games.house_invitation(game,who,at_home,town)
	if not invitation.is_empty():
		var invite := Button.new()
		invite.text = "PLAY THE DEAL THEY OFFERED"
		invite.add_theme_font_override("font",Pixel)
		invite.add_theme_font_size_override("font_size",FrontSettings.reading_size(16))
		HUD.style_action(invite,HUD.ActionStyle.PRIMARY)
		offer.add_child(copy("“%s”" % invitation.line,17,Speech.colour(who,game)))
		offer.add_child(invite)
		invite.pressed.connect(func(): present(surface if surface else replies,game,invitation,play_now))
	var ask := ask_button(game,who)
	if surface:
		var bar := surface.get_node("DialogueBox/ConversationActions")
		bar.add_child(ask)
		bar.move_child(ask,0)
	else:
		offer.add_child(ask)
	ask.pressed.connect(func():
		var terms: Dictionary = invitation if not invitation.is_empty() else game.private_games.immediate_offer(game,who,at_home,town,in_club)
		present(surface if surface else replies,game,terms,play_now,who))

static func ask_button(game,who: String) -> Button:
	var ask := Button.new()
	Actions.symbol(ask,"challenge","Challenge to a game")
	ask.tooltip_text = "Ask %s to play Cassino." % game.Ninth.display(game,Speech.display_name(who))
	return ask

static func copy(text: String, size: int, colour := Color("#f9e5bb")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font",Pixel)
	label.add_theme_font_size_override("font_size",FrontSettings.reading_size(size))
	label.add_theme_color_override("font_color",colour)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

static func present(parent: Control, game, terms: Dictionary, launch: Callable, asked_actor := "") -> void:
	var refusal := not terms.has("actor")
	var actor: String = terms.get("actor",asked_actor)
	var hidden: Array[Control] = []
	var previous_focus := parent.get_viewport().gui_get_focus_owner()
	var dialogue_panel := parent.get_node_or_null("DialogueBox") as Panel
	var stage_art := Dialogue.artwork_for(dialogue_panel)
	var has_speaker_art: bool = stage_art != null and stage_art.is_visible_in_tree() and Character.actor_key(dialogue_panel.get_meta("speaker","")) == Character.actor_key(actor)
	if dialogue_panel:
		for child in parent.get_children():
			if child is ScrollContainer or child is Label or child is RichTextLabel or child == dialogue_panel:
				if child.visible:
					hidden.append(child)
					child.hide()
	for choice: BaseButton in parent.find_children("*","BaseButton",true,false):
		if choice.is_visible_in_tree():
			hidden.append(choice)
			choice.hide()
	var window := Confirmation.new()
	if dialogue_panel: window.dialogue = weakref(dialogue_panel)
	window.hide()
	window.transient = true
	window.borderless = true
	window.unresizable = true
	window.name = "ChallengeResponse" if refusal else "ChallengeConfirmation"
	window.theme = HUD.skin()
	window.exclusive = true
	window.transparent_bg = false
	parent.add_child(window)
	var canvas := PanelContainer.new()
	window.add_child(canvas)
	Dialogue.ItemNames.bind_context(canvas,game)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.add_theme_stylebox_override("panel",HUD.frame(HUD.WALNUT,HUD.BRASS,2))
	var frame := MarginContainer.new()
	canvas.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","top","right","bottom"]: frame.add_theme_constant_override("margin_"+edge,18)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",12)
	frame.add_child(column)
	window.margin = frame
	window.column = column
	var opening := HBoxContainer.new()
	opening.add_theme_constant_override("separation",16)
	column.add_child(opening)
	var image := TextureRect.new()
	image.texture = Character.new().texture(actor,"portrait")
	image.visible = image.texture != null and not has_speaker_art
	var show_portrait := image.visible
	image.custom_minimum_size = Vector2(84,84)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	opening.add_child(image)
	var heading := copy(game.Ninth.display(game,actor),26,Speech.colour(actor,game))
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opening.add_child(heading)
	window.portrait = image
	window.heading = heading
	window.separator = HUD.divider(column)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	scroll.focus_mode = Control.FOCUS_ALL
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",10)
	scroll.add_child(body)
	window.body = body
	var acceptance := copy("“%s”" % terms.line,19,Speech.colour(actor,game))
	body.add_child(acceptance)
	if refusal: acceptance.name = "ChallengeReply"
	var prose := copy("",19)
	body.add_child(prose)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	column.add_child(row)
	window.actions = row
	var deal := action(row,"DEAL",HUD.ActionStyle.PLAY)
	var rules := action(row,"VIEW RULES")
	var cancel := action(row,"CANCEL",HUD.ActionStyle.QUIET)
	var set_page := func(read_rules: bool):
		window.reviewing = read_rules
		image.visible = show_portrait and not read_rules
		acceptance.visible = not read_rules
		deal.visible = not read_rules
		cancel.visible = not read_rules
		if read_rules:
			HUD.style_action(rules,HUD.ActionStyle.QUIET)
			heading.text = "%s Cassino rules" % terms.rules
			heading.add_theme_color_override("font_color",HUD.BRASS)
			prose.text = rules_text(terms.rules)
			rules.text = "BACK TO CHALLENGE"
		else:
			HUD.style_action(rules,HUD.ActionStyle.STANDARD)
			heading.text = game.Ninth.display(game,actor)
			heading.add_theme_color_override("font_color",Speech.colour(actor,game))
			var reward := "Play for the score." if terms.prize.is_empty() else "Win to earn %s. Loss or a draw leaves it with %s." % [terms.prize,heading.text]
			prose.text = "%s Cassino · One heads-up deal\nNo entry fee or wager.\n%s" % [terms.rules,reward]
			rules.text = "VIEW RULES"
		rules.tooltip_text = "Return to the agreed terms." if read_rules else "Read the rules for this deal."
		scroll.scroll_vertical = 0
		window.fit_content()
		rules.grab_focus()
	rules.pressed.connect(func(): set_page.call(not window.reviewing))
	cancel.pressed.connect(window.hide)
	window.back = func():
		if window.reviewing: set_page.call(false)
		else: window.hide()
	deal.pressed.connect(func():
		if game.private_games.enter_immediately(game,terms):
			window.hide()
			# The action can remove the entire parent screen, including this
			# window. Let the current input finish dispatching first.
			launch.call_deferred()
		else: prose.text = "The game couldn’t begin. Close this offer and ask again.")
	window.close_requested.connect(window.hide)
	window.visibility_changed.connect(func():
		if window.visible: return
		window.queue_free()
		for choice in hidden:
			if is_instance_valid(choice): choice.show()
		if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
			previous_focus.grab_focus()
		else:
			for choice: BaseButton in parent.find_children("*","BaseButton",true,false):
				if choice.get_window() != window and choice.is_visible_in_tree() and not choice.disabled and choice.focus_mode != Control.FOCUS_NONE:
					choice.grab_focus()
					break)
	parent.get_viewport().size_changed.connect(window.parent_resized,CONNECT_DEFERRED)
	if refusal:
		deal.hide()
		rules.hide()
		cancel.text = "BACK TO CONVERSATION"
		prose.hide()
		window.fit_content()
		cancel.grab_focus()
	else:
		set_page.call(false)
	var pad := parent.get_tree().root.get_node_or_null("Gamepad")
	if pad: pad.use_window(canvas,window.go_back)

static func rules_text(variant: String) -> String:
	var court := "Jacks, queens and kings have values of 11, 12 and 13 and can take or build sums." if variant == "Royal" else "A picture card takes one matching picture card."
	return "\n\n".join([
		"Draw for first play. The ten of diamonds wins immediately. Otherwise the highest rank wins, ace high. Suits are equal. Only players tied for highest redraw. Return the cards and shuffle.",
		"Deal four cards to each player and four to the table. Play one card per turn clockwise. When hands empty, deal four more to each player and rotate the starting seat clockwise. Continue until the stock runs out.",
		"Capture matches, groups that add up to your card, or builds of its value. Aces count as one. " + court,
		"Build by adding your card to table cards. Keep a card that can take the build. You may raise a single build or combine equal groups into a multiple build. Its value is then fixed. You may trail only when you own no build.",
		"The last capture takes the remaining table cards. Most cards scores 3, most spades 1. Tied majorities score 0. The ten of diamonds scores 2. The two of spades, each ace and each sweep score 1. Highest total after one deal wins. Equal totals draw."
	])

static func action(row: HBoxContainer, title: String, role := HUD.ActionStyle.STANDARD) -> Button:
	var item := Button.new()
	item.text = title
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.custom_minimum_size.y = 40
	HUD.style_action(item,role)
	item.add_theme_font_override("font",Pixel)
	item.add_theme_font_size_override("font_size",FrontSettings.reading_size(16))
	row.add_child(item)
	return item
