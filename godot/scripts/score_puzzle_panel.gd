extends PanelContainer

const HUD = preload("res://scripts/brass_hud.gd")
const CardSelection = preload("res://scripts/table_card_selection.gd")
const CardButton = preload("res://scripts/table_card_button.gd")
const TableFoley = preload("res://scripts/table_foley.gd")
const PAYOUT = preload("res://assets/audio/foley/payout_1.ogg")
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const Puzzle = preload("res://scripts/score_puzzle.gd")
const Rules = preload("res://scripts/rules.gd")
const SCORE_RULES := "Count every card you take, including the card you play. Add 2 for Big Cassino (10♦), 1 for Little Cassino (2♠), 1 per ace, 1 for a sweep and 3 per build of your own that you capture."
const GOAL_NAMES := {"score":"High score", "sweep":"Sweep", "build_capture":"Build capture", "deny_points":"Defence", "secure_card":"Protect a card"}
const DIRECT_POINTS := "Aces and Little Cassino (2♠) earn 1 point each. Big Cassino (10♦) earns 2. Clearing the table earns 1 for a sweep."
const MINT := Color("#a1ddcc")
const INK := Color("#f9e5bb")
const TABLE_CARD := Vector2(60, 81)
const HAND_CARD := Vector2(53, 71)
const FELT_HEIGHT := 143.0
const GOLD := Color("#edc279")
var faces := preload("res://scripts/playing_card_art.gd").new()
var game: CassinoCampaign
var archive: bool
var exit: Callable
var rows: VBoxContainer
var session: Puzzle
var held := {}
var selected := []
var invitation_id := ""
var festival_id := ""
var replay := false

var settings: FrontSettings
const Stage = preload("res://scripts/stage_layout.gd")
const Appearance = preload("res://scripts/table_appearance.gd")
const Furniture = preload("res://scripts/table_furniture.gd")
var foley := AudioStreamPlayer.new()
var chime := AudioStreamPlayer.new()
var surface: Control
var felt: TextureRect
var tracker: CardSelection
var hand_views: Array[Button] = []
var table_views: Array[Button] = []
var moves_bar: HBoxContainer
var scoring_help: Button
var instruction: Label
var result_shade: ColorRect
var in_motion := false
var motion: Tween
var archive_focus := ""

func setup(career: CassinoCampaign, from_archive: bool, on_exit: Callable, invitation := {}, preferences: FrontSettings = null, festival := "") -> void:
	game = career
	archive = from_archive
	festival_id = festival
	exit = on_exit
	name = "ScorePuzzlePanel"
	position = Vector2(46, 22)
	size = Vector2(868, 556)
	settings = preferences if preferences != null else FrontSettings.new()
	add_child(foley)
	add_child(chime)
	foley.volume_db = settings.effects_db()
	chime.volume_db = foley.volume_db - 4
	chime.stream = PAYOUT
	theme = HUD.skin()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(14,14),2))
	rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	add_child(rows)
	if archive:
		library()
	elif not invitation.is_empty():
		invitation_id = invitation.id
		begin(invitation)

func go_back() -> void:
	if in_motion: return
	if is_instance_valid(result_shade) and result_shade.name == "ScoringHelp":
		dismiss_scoring()
		return
	if archive and session != null: library()
	else: exit.call()

func reset_page() -> void:
	if motion != null: motion.kill()
	in_motion = false
	if is_instance_valid(result_shade):
		remove_child(result_shade)
		result_shade.queue_free()
		result_shade = null
	hand_views.clear()
	table_views.clear()
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()

func copy(parent: Control, line: String, font_size := 17) -> Label:
	var label := Label.new()
	label.text = line
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", FrontSettings.reading_size(font_size))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func action(parent: Control, caption: String, hint: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.add_theme_color_override("font_color", INK)
	HUD.button(b)
	b.tooltip_text = hint
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func heading(title: String, back: Callable) -> void:
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(bar)
	copy(bar, title, 26).add_theme_color_override("font_color", GOLD)
	action(bar, "BACK", "Return to the previous screen.", back)

func library() -> void:
	if not archive:
		exit.call()
		return
	reset_page()
	session = null
	var ladder := game.Ladder.active(game)
	heading("PUZZLE BOOK" if ladder else "PUZZLES",exit)
	var records: Dictionary = game.profile.get("score_puzzles", {})
	var count := Puzzle.solved_count(game)
	var guidance := "New hands arrive as you reach venues. Festival hands come here after closing." if ladder else "Solve an NPC’s challenge in the campaign to unlock its replay."
	copy(rows,"%d / %d solved · %s" % [count,Puzzle.catalogue.size(),guidance])
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	rows.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if ladder:
		ladder_library(list,records)
		return
	var encountered := 0
	for solved in [true,false]:
		var group := Puzzle.catalogue.filter(func(spec):
			return records.has(spec.id) and records[spec.id].get("solved",false) == solved)
		if group.is_empty(): continue
		copy(list,"Earned replays" if solved else "Encountered in the campaign",19).add_theme_color_override("font_color",GOLD)
		for spec in group:
			encountered += 1
			var caption := "%s · %s · %d / 5 stars · %d %s" % [spec.title,GOAL_NAMES[Puzzle.kind(spec)],spec.stars,spec.limit,"turn" if spec.limit == 1 else "turns"]
			if solved:
				var replay := action(list,caption,Puzzle.objective(spec),begin.bind(spec))
				replay.alignment = HORIZONTAL_ALIGNMENT_LEFT
				if spec.id == archive_focus: replay.grab_focus()
			else:
				var venue := str(spec.venue).capitalize()
				for chapter in game.content.chapters:
					for site in chapter.venues:
						if site.id == spec.venue: venue = site.name
				var speaker := Emphasis.Speech.display_name(game.Ninth.display(game,spec.speaker))
				copy(list,"%s\nReturn to %s at %s to solve it." % [caption,speaker,venue])
	var hidden := Puzzle.catalogue.size() - encountered
	if hidden > 0:
		copy(list,"%d puzzle%s still to discover." % [hidden,"" if hidden == 1 else "s"])

func ladder_library(list: VBoxContainer, records: Dictionary) -> void:
	var focus: Button
	var first: Button
	var shown := 0
	for index in game.Ladder.sheets().size():
		var room: Dictionary = game.Ladder.sheet(index+1)
		var entries := Puzzle.catalogue.filter(func(entry):
			return Puzzle.ladder_venue(entry) == room.venue and (
				records.get(entry.id,{}).get("solved",false) or Puzzle.ladder_offer(game,entry)))
		if entries.is_empty(): continue
		var venue := game.venue_at(index+1)
		copy(list,venue.name,19).add_theme_color_override("font_color",GOLD)
		for spec: Dictionary in entries:
			var solved: bool = records.get(spec.id,{}).get("solved",false)
			var line := "%s · %s · %d / 5 stars" % [spec.title,GOAL_NAMES[Puzzle.kind(spec)],spec.stars]
			var button := action(list,line+(" · Replay" if solved else ""),Puzzle.objective(spec),begin.bind(spec))
			button.custom_minimum_size.y = 34
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if first == null: first = button
			if spec.id == archive_focus: focus = button
			shown += 1
	if shown < Puzzle.catalogue.size():
		copy(list,"%d hands still to come." % (Puzzle.catalogue.size()-shown))
	if focus != null: focus.grab_focus()
	elif first != null: first.grab_focus()

func begin(spec: Dictionary) -> void:
	var solved: bool = game.profile.get("score_puzzles",{}).get(spec.id,{}).get("solved",false)
	if game.Ladder.active(game):
		if not archive and invitation_id != spec.id: return
		if not (archive and solved) and not Puzzle.ladder_offer(game,spec,festival_id): return
	elif archive:
		if not solved: return
	elif spec.id != invitation_id or (spec.id != game.Overseas.POSTAL_ID and game.state.get("study_at_table","") != invitation_id) or not Puzzle.offered(game,spec) or not game.profile.get("score_puzzles",{}).has(spec.id):
		return
	replay = solved
	session = Puzzle.new(spec)
	held = {}
	selected.clear()
	draw_board()
	archive_focus = spec.id
	play_foley("deal")

func sound_enabled() -> bool:
	return settings.values.effects > 0 and not settings.values.effects_muted

func play_foley(kind: String) -> void:
	if sound_enabled():
		TableFoley.play(foley, kind)

func reduced_motion() -> bool:
	return not settings.values.motion or game.profile.get("reduced_fx", false)

func draw_board(before_reply: Variant = null) -> void:
	reset_page()
	in_motion = before_reply != null
	var spec := session.spec
	var shown_table: Array = session.table if before_reply == null else before_reply
	heading(spec.title + "  ·  %d / 5 stars" % spec.stars, go_back)
	copy(rows, Puzzle.objective(spec), 23).add_theme_color_override("font_color", INK)
	var tally := HBoxContainer.new()
	rows.add_child(tally)
	copy(tally, "Opponent’s turn" if in_motion else session.status_text(), 17).add_theme_color_override("font_color", MINT)
	var left: int = spec.limit - session.turns
	var remaining := copy(tally, "%d %s LEFT" % [left, "TURN" if left == 1 else "TURNS"], 17)
	remaining.autowrap_mode = TextServer.AUTOWRAP_OFF
	remaining.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	remaining.size_flags_horizontal = Control.SIZE_SHRINK_END
	remaining.add_theme_color_override("font_color", MINT)
	var preview := session.reply_preview()
	if in_motion:
		preview = "Opponent plays " + Rules.label(session.last_reply.card)
	elif preview.is_empty():
		preview = session.last_reply_text
	if not preview.is_empty():
		copy(rows, preview, 17).add_theme_color_override("font_color", GOLD)

	surface = Control.new()
	surface.custom_minimum_size.y = 242
	surface.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(surface)
	felt = TextureRect.new()
	var catalogue := Appearance.rooms(game)
	var look := Appearance.apply_overrides(catalogue.get(spec.venue,catalogue.cellar).duplicate(),catalogue,spec.get("table_appearance",{}))
	if not festival_id.is_empty():
		var festival: Dictionary = game.Festivals.catalogue()[festival_id]
		look.merge({"table":festival.table,"felt":festival.felt},true)
	felt.texture_filter = Stage.scaled_art_filter(settings.texture_filter())
	felt.texture = Furniture.texture(look.table)
	Furniture.apply_felt(felt,look.table,look.felt)
	felt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	felt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	felt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(felt)
	var hand_mat := Panel.new()
	hand_mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand_mat.add_theme_stylebox_override("panel",HUD.frame(HUD.LACQUER,HUD.BRASS))
	surface.add_child(hand_mat)
	hand_mat.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hand_mat.offset_top = -94
	var hand_label := Label.new()
	hand_label.text = "YOUR HAND"
	hand_label.add_theme_font_size_override("font_size", FrontSettings.reading_size(14))
	hand_mat.add_child(hand_label)
	hand_label.position = Vector2(12, 6)
	hand_label.add_theme_color_override("font_color", MINT)
	tracker = CardSelection.new()
	for item in shown_table:
		table_views.append(make_card(item, false, shown_table.size() > 5))
	for item in session.hand:
		var view := make_card(item, true)
		hand_views.append(view)
		tracker.register_hand(view, prepare_drop.bind(item))
	tracker.setup(surface, Rect2(), shown_table, table_views.duplicate(), selected, can_select, select_table_cards)
	tracker.z_index = 3
	surface.resized.connect(layout_cards)
	layout_cards()

	instruction = copy(rows, "", 16)
	instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moves_bar = HBoxContainer.new()
	moves_bar.custom_minimum_size.y = 34
	moves_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(moves_bar)
	var tools := HBoxContainer.new()
	rows.add_child(tools)
	var ladder := game.Ladder.active(game)
	var prize: String = Puzzle.ladder_reward_text(game,spec,festival_id) if ladder else (
		"Forbidden Knowledge" if spec.reward.has("knowledge") else Puzzle.reward_text(game,spec))
	var prize_line := copy(tools, "Practice replay" if replay else "Prize · " + prize, 15)
	prize_line.add_theme_color_override("font_color", MINT if replay else GOLD if ladder else Emphasis.puzzle_reward(game,spec))
	var score_goal := Puzzle.kind(spec) == "score"
	scoring_help = action(tools, "SCORING" if score_goal else "PUZZLE RULES", SCORE_RULES if score_goal else "See the objective and how the opponent plays.", show_scoring)
	scoring_help.accessibility_description = scoring_help.tooltip_text
	action(tools, "RESTART", "Deal the original position again.", begin.bind(spec))
	if in_motion:
		instruction.text = session.last_reply_text
		for control: Button in rows.find_children("*","Button",true,false): control.disabled = true
	elif not session.finished():
		refresh_selection()
		if not hand_views.is_empty(): hand_views[0].grab_focus()

func show_scoring() -> void:
	if not can_select(): return
	var score_goal := Puzzle.kind(session.spec) == "score"
	var content := popup("PUZZLE SCORING" if score_goal else "PUZZLE RULES", GOLD, 510 if score_goal else 570)
	result_shade.name = "ScoringHelp"
	if score_goal:
		copy(content, SCORE_RULES, 17)
	else:
		copy(content, Puzzle.objective(session.spec), 18)
		match Puzzle.kind(session.spec):
			"sweep": copy(content, "A sweep takes every loose card and build on the table in one capture.", 16)
			"build_capture": copy(content, "Keep a card in hand that can take your build. The build shows the rank you need.", 16)
			"secure_card": copy(content, "The card reaches your pile when you take it from the table or play it from your hand to make a capture.", 16)
		if not session.spec.get("replies",[]).is_empty():
			var choice := "When possible, your opponent takes the prize card first. " if Puzzle.kind(session.spec) == "secure_card" else ""
			copy(content, choice + "Your opponent plays the shown cards in order. They take the most points available, then the most cards. Equal captures favour the first group from the left. If they cannot capture, they trail.", 16)
			copy(content, DIRECT_POINTS, 16)
	action(content, "BACK TO PUZZLE", "Resume this hand.", dismiss_scoring).grab_focus()

func dismiss_scoring() -> void:
	remove_child(result_shade)
	result_shade.queue_free()
	result_shade = null
	for button: Button in rows.find_children("*","Button",true,false):
		button.disabled = false
	scoring_help.grab_focus()

func make_card(item: Dictionary, from_hand: bool, compact := false) -> CardButton:
	var view := CardButton.new()
	var deck: String = game.profile.get("active", "red") if archive else game.state.color
	var dimensions := HAND_CARD if from_hand or compact else TABLE_CARD
	view.setup_face(faces.face(deck, item), dimensions)
	view.accessibility_name = Rules.spoken_label(item)
	view.set_meta("pad_zone", "hand" if from_hand else "felt")
	view.tooltip_lines.append({"text": view.accessibility_name, "ink": INK})
	var score_goal := Puzzle.kind(session.spec) == "score"
	var value := 0
	for card in Rules.cards_in([item]):
		if card.id == session.spec.get("prize_card",""): view.tooltip_lines.append({"text":"Required for this puzzle.", "ink":GOLD})
		value += int(score_goal) + Rules.special(card)
	if score_goal or value > 0:
		view.tooltip_lines.append({"text": "%d %spoint%s when captured." % [value, "puzzle " if score_goal else "Cassino ", "" if value == 1 else "s"], "ink": MINT})
	if item.has("cards"):
		var contents: Array = item.cards.map(func(card): return Rules.label(card))
		view.tooltip_lines.append({"text": ", ".join(contents), "ink": INK})
		if item.get("owner", -1) == 0:
			view.tooltip_lines.append({"text": "+3 for capturing your own build." if score_goal else "Your build.", "ink": GOLD})
	if item.has("cards") or settings.values.large_indices:
		var rank := Label.new()
		rank.text = Rules.build_label(item) if item.has("cards") else Rules.label(item)
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rank.add_theme_font_size_override("font_size", 14 if item.has("cards") else 20)
		var ink := Color("#831b35") if item.get("suit", "") in ["♦","♥"] else Color("#17232b")
		rank.add_theme_color_override("font_color", ink)
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("#faf1d7")
		rank.add_theme_stylebox_override("normal", paper)
		rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rank.size = Vector2(dimensions.x-4, 21)
		rank.position = Vector2(2, dimensions.y*.45 if item.has("cards") else 2.0)
		view.add_child(rank)
	view.tooltip_text = "\n".join(view.tooltip_lines.map(func(line): return line.text))
	surface.add_child(view)
	CardSelection.mark(view, false)
	view.pressed.connect(select.bind(item, from_hand))
	if not reduced_motion(): view.enable_lift()
	return view

func layout_cards() -> void:
	var felt_height := maxf(FELT_HEIGHT, surface.size.y - 98)
	var width := felt_height * felt.texture.get_width() / felt.texture.get_height()
	if not table_views.is_empty():
		var cards_width := (table_views[0].size.x + 6) * table_views.size()
		width = maxf(width, cards_width / .65)
	width = minf(width, surface.size.x)
	felt.size = Vector2(width, felt_height)
	felt.position = Vector2((surface.size.x-width)/2, 0)
	tracker.area = felt.get_rect()
	position_row(table_views, felt_height*.43)
	position_row(hand_views, surface.size.y-46)

func position_row(views: Array[Button], centre_y: float) -> void:
	for i in views.size():
		var view := views[i]
		var centre_x := surface.size.x/2 + (i - (views.size()-1)/2.0) * (view.size.x+6)
		view.position = (Vector2(centre_x, centre_y) - view.size/2).round()

func can_select() -> bool:
	return session != null and not in_motion and not is_instance_valid(result_shade) and not session.finished()

func select(item: Dictionary, from_hand: bool) -> void:
	if not can_select(): return
	if from_hand:
		if not held.is_empty(): selected.clear()
		held = {} if held == item else item
	elif selected.has(item):
		selected.erase(item)
	else:
		selected.append(item)
	refresh_selection()

func select_table_cards(targets: Array) -> void:
	if not can_select(): return
	selected = targets.duplicate()
	refresh_selection()

func prepare_drop(targets: Array, item: Dictionary) -> void:
	if not can_select(): return
	held = item
	select_table_cards(targets)

func refresh_selection() -> void:
	tracker.initial = selected.duplicate()
	for i in hand_views.size():
		CardSelection.set_marked(hand_views[i], session.hand[i] == held)
	for i in table_views.size():
		CardSelection.set_marked(table_views[i], selected.has(session.table[i]))
	for child in moves_bar.get_children():
		moves_bar.remove_child(child)
		child.queue_free()
	if held.is_empty():
		instruction.text = "Choose a card from your hand." if not selected.is_empty() else "Choose a hand card or select cards on the table."
		if selected.is_empty() and not session.last_reply_text.is_empty() and not session.reply_preview().is_empty(): instruction.text = session.last_reply_text
		return
	var moves := Puzzle.options(session.table, session.hand, held, selected)
	instruction.text = "Choose table cards, or confirm a trail." if selected.is_empty() else "Confirm your play to use one turn."
	if moves.is_empty(): instruction.text = "Those cards cannot be played together. Change your selection."
	for move in moves:
		var build: Dictionary = move.get("build", {})
		var caption: String = Rules.build_label(build) if not build.is_empty() else str(move.type).capitalize()
		if move.type == "capture" and Puzzle.kind(session.spec) == "score": caption += " +%d" % Puzzle.value(move)
		var confirm := action(moves_bar, caption, "Use one turn for this play.", commit_move.bind(move.type, int(build.get("rank",0))))
		confirm.set_meta("pad_zone", "action")

func commit_move(kind: String, rank: int) -> void:
	if not can_select(): return
	var played := hand_views[session.hand.find(held)]
	var targets: Array[Button] = []
	for item in selected: targets.append(table_views[session.table.find(item)])
	if not session.play(held, selected, kind, rank): return
	in_motion = true
	# File the win at the instant of the legal move, even if the window closes during the animation.
	if session.solved() and not replay: claim_solution()
	for button: Button in rows.find_children("*","Button",true,false):
		button.disabled = true
	held = {}
	selected.clear()
	play_foley("play")
	played.z_index = 2
	var centre := tracker.area.get_center()
	if not targets.is_empty(): centre = targets[0].get_rect().get_center()
	var speed := .55 if settings.values.brisk_play else 1.0
	motion = create_tween()
	if not reduced_motion():
		motion.tween_property(played, "position", centre-played.size/2, .17*speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif kind != "trail":
		motion.tween_interval(.17*speed)
	if kind != "trail":
		motion.tween_callback(play_foley.bind(kind))
		if not reduced_motion():
			targets.append(played)
			var end := Vector2(surface.size.x * .79, surface.size.y-75) if kind == "capture" else centre
			var gather := create_tween().set_parallel()
			for i in targets.size():
				var view := targets[i]
				gather.tween_property(view, "position", end-view.size/2, .20*speed).set_delay(i*.018*speed).set_trans(Tween.TRANS_QUAD)
				if kind == "capture": gather.tween_property(view, "modulate:a", 0.0, .11*speed).set_delay((.12+i*.018)*speed)
			motion.tween_subtween(gather)
	motion.tween_callback(finish_move if session.last_reply.is_empty() else play_reply)

func play_reply() -> void:
	var before := Puzzle.board_after(session.last_play)
	draw_board(before)
	# Let the containers position the re-created felt before placing the reply.
	await get_tree().process_frame
	if not is_inside_tree() or is_queued_for_deletion(): return
	var reply := session.last_reply
	var token := make_card(reply.card, false, session.table.size() > 5)
	token.disabled = true
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	token.z_index = 2
	var centre := felt.get_rect().get_center()
	var taken: Array[Control] = []
	for item in reply.items:
		var face := table_views[before.find(item)]
		CardSelection.set_marked(face,true)
		taken.append(face)
	var end := Vector2(surface.size.x/2 + before.size()*.5*(token.size.x+6), felt.size.y*.43) - token.size/2
	if not taken.is_empty(): end = taken[0].get_rect().get_center() - token.size/2
	token.position = end if reduced_motion() else Vector2(centre.x - token.size.x/2, -9)
	play_foley("play")
	var speed := .65 if settings.values.brisk_play else 1.0
	motion = create_tween()
	if reply.type == "trail":
		for i in table_views.size():
			var face := table_views[i]
			var x := surface.size.x/2 + (i-before.size()*.5)*(token.size.x+6) - token.size.x/2
			if reduced_motion(): face.position.x = x
			else: motion.parallel().tween_property(face,"position:x",x,.18*speed)
	if not reduced_motion():
		motion.parallel().tween_property(token,"position",end,.20*speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_interval(.34*speed)
	if reply.type == "capture":
		motion.tween_callback(play_foley.bind("capture"))
		if not reduced_motion():
			taken.append(token)
			var gather := create_tween().set_parallel()
			for face in taken:
				gather.tween_property(face,"position",Vector2(centre.x,-5)-face.size/2,.22*speed)
				gather.tween_property(face,"modulate:a",0.0,.17*speed).set_delay(.05*speed)
			motion.tween_subtween(gather)
	motion.tween_callback(finish_move)

func finish_move() -> void:
	draw_board()
	if session.finished():
		show_result()

func popup(title: String, accent: Color, width := 385) -> VBoxContainer:
	for button: Button in rows.find_children("*","Button",true,false): button.disabled = true
	result_shade = ColorRect.new()
	result_shade.color = Color("#10101bd9")
	add_child(result_shade)
	var centre := CenterContainer.new()
	result_shade.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,accent,Vector2(18,18),2))
	plaque.custom_minimum_size.x = width
	centre.add_child(plaque)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	plaque.add_child(content)
	var heading_line := copy(content, title, 25)
	heading_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading_line.add_theme_color_override("font_color", accent)
	if not reduced_motion():
		plaque.sort_children.connect(func():
			plaque.pivot_offset = plaque.size/2, CONNECT_ONE_SHOT)
		plaque.modulate.a = 0.1
		var reveal := plaque.create_tween().set_parallel()
		reveal.tween_property(plaque, "scale", Vector2.ONE, .26).from(Vector2(.94,.94)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		reveal.tween_property(plaque, "modulate:a", 1.0, .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return content

func show_result() -> void:
	var spec := session.spec
	var saved: Dictionary = game.profile.get("score_puzzles",{}).get(spec.id,{})
	if session.solved() and not replay and not saved.get("solved", false):
		var error := popup("COULD NOT SAVE", GOLD)
		copy(error, "You solved the hand. Retry to save your reward.", 16)
		action(error, "RETRY SAVE", "Try filing this solution again.", retry_save).grab_focus()
		action(error, "QUIT", "Leave without filing the solution.", go_back)
		return
	if not session.solved():
		var result := popup("INCORRECT", Color("#efab9c"))
		result_details(result)
		var choices := HBoxContainer.new()
		choices.alignment = BoxContainer.ALIGNMENT_CENTER
		result.add_child(choices)
		action(choices, "TRY AGAIN", "Deal the same puzzle again.", begin.bind(spec)).grab_focus()
		action(choices, "QUIT", "Leave this puzzle.", go_back)
		return
	var result := popup("PUZZLE SOLVED!", GOLD)
	var count := copy(result, "%d / %d solved" % [Puzzle.solved_count(game),Puzzle.catalogue.size()], 23)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	count.add_theme_color_override("font_color", MINT)
	result_details(result)
	copy(result, "Practice replay" if replay else saved.payment, 16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var destination := "the puzzle book" if archive else "the festival programme" if not festival_id.is_empty() else "the conversation"
	action(result, "CONTINUE", "Return to %s." % destination, go_back).grab_focus()
	if sound_enabled(): chime.play()

func result_details(content: VBoxContainer) -> void:
	if not session.last_reply_text.is_empty():
		copy(content,session.last_reply_text,16).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	copy(content,session.result_text(),17).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func retry_save() -> void:
	claim_solution()
	remove_child(result_shade)
	result_shade.queue_free()
	result_shade = null
	show_result()

func claim_solution() -> void:
	if game.Ladder.active(game): session.claim_ladder(game,festival_id)
	else: session.claim(game)
