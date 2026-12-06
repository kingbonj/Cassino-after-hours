extends Control

const PlayerSheet = preload("res://scripts/campaign_player_sheet.gd")

const ThreadBrief = preload("res://scripts/journal_thread_brief.gd")
const LadderView = preload("res://scripts/ladder_view.gd")
const Journeys = preload("res://scripts/journeys.gd")
const Loot = preload("res://scripts/collectibles.gd")
const LootView = preload("res://scripts/loot_view.gd")
const Game = preload("res://scripts/campaign.gd")
const TutorialPlays = preload("res://scripts/tutorial_plays.gd")
const Strategy = preload("res://scripts/cassino_strategy.gd")
const Rules = preload("res://scripts/rules.gd")
const Art = preload("res://scripts/generated_art.gd")
const Appearance = preload("res://scripts/table_appearance.gd")
const Furniture = preload("res://scripts/table_furniture.gd")
const Stage = preload("res://scripts/stage_layout.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const Speech = preload("res://scripts/spoken_text.gd")
const Settings = preload("res://scripts/front_settings.gd")
const Players = preload("res://scripts/player_profiles.gd")
const PlayerView = preload("res://scripts/player_profile_view.gd")
const Table = preload("res://scenes/table.tscn")
const FONT = preload("res://assets/art/CassinoPixel.ttf")
const GOLD = Color("#f4b977")
const INK = Color("#f9e5bb")
const DARK = Color("#21182a")
const RULES = [
	["The deal", "Play with two to four players and one standard 52-card deck. Deal four cards to each player and four face up. Play one card each turn, starting left of the dealer. Deal four more per player when all hands are empty. No more cards are dealt to the table."],
	["Capturing", "Aces count as 1. A number card takes matching ranks and separate sets that sum to its rank. Each table card can count once. An announced build can only be taken by its declared rank. Under standard rules, a court card takes one court card of its own rank."],
	["Building", "Play one hand card onto your selection and keep another card of the announced rank in hand. Two 3s can be a single build of 6 or a multiple build of 3s. A multiple build contains two or more separate groups of the declared value."],
	["Extending builds", "Anyone can raise a single build by adding a card from hand and holding the new capturing rank. You can add more groups of the same value to any build. A multiple build cannot be raised. Cards already built together cannot be split apart."],
	["Trailing and residue", "Trail a card face up when you do not capture or build. If you own a build, you must capture or build and keep a matching card for any build you leave in play. The last player to capture takes the residue after the last turn."],
	["Scoring", "Most cards earns 3 and most spades earns 1. A tie awards neither majority. Big Cassino (10♦) earns 2. Little Cassino (2♠) and each ace earn 1. Campaign sweeps always earn 1. Custom tables can turn them off. Tournament matches can use a deal limit or a point target. Four-player partners pool points with the seat opposite."],
	["Court house rules", "Single capture is standard. Pair and build allows multiple same-rank courts and fixed court builds. Royal values lets J, Q and K count as 11, 12 and 13 for captures and builds. House Rules set the Classic defaults for new quick matches and tournaments."],
]
const QUICK_PRESET_SUMMARIES := {
	"Classic":"Score individual cards and majorities at the end of each deal.",
	"Twenty-one Point":"Score as you play. Claim victory when you reach the target.",
	"Royal":"Jacks, queens and kings can capture or build at 11, 12 and 13.",
	"Spade":"Every spade scores. The jack of spades is worth two.",
	"Diamond":"A 40-card pack. Collect diamonds and sets of aces, sixes or sevens.",
	"Draw":"Play heads-up. Draw a card after each turn until the stock runs out.",
}
const HARBOUR := preload("res://assets/art/title_harbour.png")
const LETTERING := preload("res://assets/art/title_lettering.png")
var art := Art.new()
var playing_cards := preload("res://scripts/playing_card_art.gd").new()
var settings := Settings.new()
var account_id := ""
var ui: Control
var collection_view: Control
var background: TextureRect
var tint_layer: ColorRect
const PierAudio = preload("res://scripts/pier_audio.gd")
var room_weather := preload("res://scripts/room_weather.gd").new()
var pier_audio: PierAudio
var soundtrack: AudioStreamPlayer
var current := ""
var table: Control
var apartment_paused := false
var suspended_home := {}
var paused_table: Control
var intro_generation := 0
const AchievementDisplay = preload("res://scripts/achievement_display.gd")
var awards := AchievementDisplay.new()
var awards_allowed := false
var home := preload("res://scripts/apartment.gd").new()

func _ready() -> void:
	add_to_group("game_front")
	add_child(room_weather)
	awards.layer = 80
	add_child(awards)
	awards.banner_layout_changed.connect(position_rest_notice)
	theme = HUD.skin(19)
	texture_filter = settings.texture_filter()
	if not career_slots().has(settings.values.slot):
		settings.values.slot = 1
	settings.apply(get_window())
	account_id = Players.read().active
	if not account_id.is_empty(): restore_account_cursor()
	soundtrack = AudioStreamPlayer.new()
	soundtrack.stream = preload("res://assets/audio/menu.ogg")
	soundtrack.stream.loop = true
	add_child(soundtrack)
	play_music()
	intro()

func _exit_tree() -> void:
	close_scenery_observation(false)
	home.map_return = Callable()
	home.finish_walk = Callable()
	if is_instance_valid(soundtrack):
		soundtrack.stop()
		soundtrack.stream = null

func play_music() -> void:
	soundtrack.volume_db = settings.music_db()
	if settings.values.music == 0 or settings.values.music_muted:
		soundtrack.stop()
	elif not soundtrack.playing:
		soundtrack.play()

func world_map_visible() -> bool:
	return current in ["home_map","home_map_homecoming","home_map_reserved"]

var observing_scenery := false
var scenery_focus: WeakRef
var scenery_mouse_mode := Input.MOUSE_MODE_VISIBLE

func observe_pier() -> void:
	if current == "home_pier": observe_scenery(true)

func observe_scenery(quiet_music := false) -> void:
	if observing_scenery or not is_instance_valid(ui): return
	var focus := get_viewport().gui_get_focus_owner()
	scenery_focus = weakref(focus) if focus else null
	scenery_mouse_mode = Input.mouse_mode
	observing_scenery = true
	if quiet_music and soundtrack.playing: soundtrack.stream_paused = true
	ui.hide()
	awards.hide()
	if is_instance_valid(save_toast): save_toast.hide()
	get_node("/root/Gamepad").scenery_only(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func close_scenery_observation(restore_page := true) -> void:
	if not observing_scenery: return
	observing_scenery = false
	if is_instance_valid(soundtrack): soundtrack.stream_paused = false
	Input.mouse_mode = scenery_mouse_mode
	awards.show()
	var pad := get_node_or_null("/root/Gamepad")
	if pad: pad.scenery_only(false)
	if restore_page:
		ui.show()
		if is_instance_valid(save_toast): save_toast.show()
		var focus := scenery_focus.get_ref() as Control if scenery_focus else null
		if focus: focus.grab_focus()
	scenery_focus = null

func _input(event: InputEvent) -> void:
	if not observing_scenery: return
	var escape: bool = event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not event.echo
	var click: bool = event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var tap: bool = event is InputEventScreenTouch and not event.pressed
	if escape or click or tap: close_scenery_observation()
	# Consume both halves of the click so the newly shown controls cannot receive it.
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if observing_scenery:
		_input(event)
		return
	if not is_instance_valid(table) and is_instance_valid(ui) and ui.has_node("CampaignPlayerSheet"):
		if event.is_action_pressed("ui_cancel"):
			ui.get_node("CampaignPlayerSheet").leave.call()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.keycode == KEY_J: return
	if event is InputEventKey and event.pressed and not event.echo:
		if not is_instance_valid(table) and is_instance_valid(ui) and ui.has_node("CampaignJournal") and event.keycode in [KEY_ESCAPE,KEY_J]:
			if event.keycode == KEY_J: ui.get_node("CampaignJournal").leave.call()
			else: ui.get_node("CampaignJournal").go_back()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_J and not is_instance_valid(table) and current in ["home","home_map","home_journal","home_post","home_asylum","home_town_visit","home_quay","home_tide_site","home_pier"] and home.game.story_available():
			open_campaign_journal()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F11:
			change("fullscreen", not settings.values.fullscreen)
			if current == "display_preferences" and not is_instance_valid(table):
				display_preferences()
		elif not is_instance_valid(table):
			if current == "intro" and event.keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
				start_screen()
			elif current == "start" and event.keycode in [KEY_ENTER, KEY_SPACE]:
				enter_game()
			elif event.keycode == KEY_P and world_map_visible():
				get_viewport().set_input_as_handled()
				apartment_pause()
			elif event.keycode == KEY_ESCAPE:
				if preload("res://scripts/dialogue_layout.gd").awaiting_answer(ui):
					get_viewport().set_input_as_handled()
					return
				if world_map_visible():
					get_viewport().set_input_as_handled()
					home.close_map()
					return
				if is_exploration_screen():
					get_viewport().set_input_as_handled()
					apartment_pause()
					return
				if ui.has_meta("town_back"):
					ui.get_meta("town_back").call()
					get_viewport().set_input_as_handled()
					return
				if ui.has_node("PaperBack"):
					ui.get_node("PaperBack").pressed.emit()
					get_viewport().set_input_as_handled()
					return
				if current == "home_sail_loft":
					if home.game.SailLoft.book(home.game).stage == "farewell": home.loft_goodnight()
					else: home.loft_scene(true)
					return
				if ui.has_meta("menu_back"):
					get_viewport().set_input_as_handled()
					ui.get_meta("menu_back").call()
					return
				if is_instance_valid(paused_table):
					if current in ["controller_guide","credits","table_preferences"]: settings_page()
					else: return_to_pause()
					get_viewport().set_input_as_handled()
					return
				if current in ["controller_guide","credits","table_preferences"]:
					settings_page()
					return
				if current == "collection" and is_instance_valid(collection_view):
					collection_view.go_back()
					return
				if current.begins_with("home_asylum_"):
					home.nightclub()
				elif current=="home_asylum":
					home.leave_nightclub()
				elif current.begins_with("home_"):
					home.room()
				elif current == "menu":
					start_screen()
				elif current != "start":
					main_menu()

var save_toast: PanelContainer
func rest_save_notice(message: String, finished := false) -> void:
	if is_instance_valid(save_toast):
		save_toast.hide()
		save_toast.queue_free()
	save_toast = PanelContainer.new()
	save_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	save_toast.z_index = 40
	save_toast.add_theme_stylebox_override("panel",HUD.inset(HUD.LACQUER,HUD.BRASS,Vector2(8,6)))
	add_child(save_toast)
	save_toast.visible = not observing_scenery
	save_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	save_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	save_toast.offset_right = -18
	position_rest_notice()
	var label := Label.new()
	label.text = "  " + message + "  "
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",GOLD)
	save_toast.add_child(label)
	if finished:
		var tween := save_toast.create_tween()
		if settings.values.motion:
			save_toast.modulate.a = .5
			tween.tween_property(save_toast,"modulate:a",1,.18)
		tween.tween_interval(2.5)
		if settings.values.motion: tween.tween_property(save_toast,"modulate:a",0,.35)
		tween.tween_callback(save_toast.queue_free)

func position_rest_notice() -> void:
	if not is_instance_valid(save_toast) or save_toast.is_queued_for_deletion(): return
	var top := awards.popup.get_global_rect().end.y + 6 if is_instance_valid(awards.popup) and awards.popup.visible else 64.0
	save_toast.offset_top = top
	save_toast.offset_bottom = top

func _process(_delta: float) -> void:
	if not is_instance_valid(awards.popup) and awards.pending.is_empty(): return
	var surface := ui
	if not is_instance_valid(surface) and is_instance_valid(table):
		var table_overlay := table.get("overlay") as Control
		surface = table_overlay if is_instance_valid(table_overlay) else table.get("board") as Control
	var available := awards_allowed and not observing_scenery
	if available and is_instance_valid(surface):
		var banner := awards.screen_bounds()
		for child in surface.get_children():
			if child is not Control or not child.is_visible_in_tree(): continue
			if child.name != "DialogueBox" and not String(child.name).begins_with("RivalFrame") and child is not Label and child is not BaseButton \
					and child is not ScrollContainer and child is not RichTextLabel: continue
			var bounds: Rect2 = child.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,child.size)
			if banner.intersects(bounds):
				available = false
				break
	awards.place_banner(available)

func page(id: String, venue := "jazz", tint := .6, at_pier := false) -> void:
	close_scenery_observation(false)
	if is_instance_valid(background):
		var pier_life := background.get_node_or_null("PierLife")
		if pier_life: pier_life.free()
	current = id
	var ladder := home.game != null and Game.Ladder.active(home.game)
	var open_surface := id in ["menu","quick_play","collection_menu","home","home_ladder_fixture","home_festival"]
	var legacy_scene := id.begins_with("home") and not ladder and id != "home_festival_puzzle"
	awards.motion = settings.values.motion
	awards_allowed = open_surface or legacy_scene or (not account_id.is_empty() and not id in ["intro","start","player_profiles","profile_editor","profile_delete"])
	awards.place_banner(awards_allowed)
	if not id.begins_with("home") or id == "home_walk": room_weather.quiet()
	if at_pier:
		if not is_instance_valid(pier_audio):
			pier_audio = PierAudio.new()
			add_child(pier_audio)
		pier_audio.mix(settings)
	elif is_instance_valid(pier_audio) and suspended_home.is_empty():
		remove_child(pier_audio)
		pier_audio.queue_free()
		pier_audio = null
	if not id.begins_with("home"):
		var track := preload("res://assets/audio/options.ogg") if id in ["settings", "display_preferences", "audio_preferences", "jazz_preferences", "controller_guide", "table_preferences", "credits", "third_party_licences", "house", "player", "custom", "custom_advanced", "custom_replace", "custom_rules", "table_appearance"] else preload("res://assets/audio/menu.ogg")
		if soundtrack.stream != track:
			soundtrack.stop()
			soundtrack.stream = track
			track.loop = true
		play_music()
	if not is_instance_valid(background):
		background = Stage.backdrop(self)
		tint_layer = ColorRect.new()
		tint_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tint_layer)
		tint_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.show()
	background.modulate = Color.WHITE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tint_layer.show()
	background.texture = HARBOUR if venue == "harbour" else art.texture("venue_" + venue)
	background.material = null
	if background.has_meta("animated_room"):
		background.remove_meta("animated_room")
	if venue == "harbour" and settings.values.motion:
		var rain := ShaderMaterial.new()
		rain.shader = preload("res://shaders/harbour.gdshader")
		background.material = rain
	elif venue != "harbour":
		Stage.animate_room(background, venue, settings.values.motion)
	tint_layer.color = Color(0.055, 0.04, 0.085, tint)
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
	ui = Control.new()
	add_child(ui)
	Stage.center(ui)

func block(area: Rect2, color: Color, line := Color.TRANSPARENT) -> Panel:
	if line.a > 0.0 and area.size.x >= 96 and area.size.y >= 28:
		return HUD.plate(ui,area,HUD.WALNUT if color == DARK else color,line,2)
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", style(color, line))
	ui.add_child(panel)
	return panel

func style(color: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(2)
	return box

func picture(texture: Texture2D, area: Rect2) -> TextureRect:
	var view := TextureRect.new()
	view.texture = texture
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.position = area.position
	view.size = area.size
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(view)
	playing_cards.apply_back_finish(view,settings.values.motion)
	return view

func words(copy: String, area: Rect2, font_size := 20, color := INK, center := false) -> Label:
	var label := Label.new()
	label.text = game_view_copy(copy)
	label.position = area.position
	label.size = area.size
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Speech.label_colour(label.text,color))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui.add_child(label)
	HUD.constrain_label(label,area.size,true)
	return label

func action(copy: String, area: Rect2, callback: Callable, role := HUD.ActionStyle.STANDARD) -> Button:
	var button := Button.new()
	button.text = game_view_copy(copy)
	if area.size.x > 0:
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.position = area.position
	button.size = area.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	HUD.style_action(button,role)
	Speech.tint_name_button(button)
	button.pressed.connect(callback)
	ui.add_child(button)
	return button

func game_view_copy(copy: String) -> String:
	var current_game: CassinoCampaign = table.game if is_instance_valid(table) else home.game
	return Game.Ninth.display(current_game,copy)

func intro() -> void:
	page("intro", "jazz", .80)
	intro_generation += 1
	var token := intro_generation
	var chip := picture(art.texture("chip"), Rect2(433, 109, 94, 94))
	var brand := words("NEBLETECH\nINDUSTRIES", Rect2(180, 212, 600, 152), 54, GOLD, true)
	var presents := words("PRESENTS", Rect2(380, 374, 200, 34), 20, INK, true)
	for i in range(5):
		var card := picture(playing_cards.back("classic"), Rect2(453, 234, 54, 76))
		card.pivot_offset = card.size * .5
		card.modulate.a = 0
		if settings.values.motion:
			var side: int = i - 2
			var deal := card.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			deal.tween_property(card, "position", Vector2(453 + side * 142, 418 - abs(side) * 16), .62).set_delay(i * .10)
			deal.tween_property(card, "rotation", side * .15, .62).set_delay(i * .10)
			deal.tween_property(card, "modulate:a", .95, .24).set_delay(i * .10)
	if settings.values.motion:
		brand.modulate.a = 0
		presents.modulate.a = 0
		chip.scale = Vector2(.05, 1)
		chip.pivot_offset = chip.size * .5
		var reveal := ui.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		reveal.tween_property(chip, "scale", Vector2.ONE, .65)
		reveal.tween_property(brand, "modulate:a", 1.0, .55).set_delay(.60)
		reveal.tween_property(presents, "modulate:a", 1.0, .5).set_delay(1.15)
	action("SKIP", Rect2(819, 535, 94, 38), start_screen)
	await get_tree().create_timer(3.1 if settings.values.motion else 1.3).timeout
	if current == "intro" and token == intro_generation:
		start_screen()

func title_art(area: Rect2) -> void:
	var logo := picture(LETTERING, area)
	logo.accessibility_name = "Cassino After Hours"
	if settings.values.motion:
		var foil := ShaderMaterial.new()
		foil.shader = preload("res://shaders/title_foil.gdshader")
		logo.material = foil

func menu_action(caption: String, area: Rect2, callback: Callable, primary := false) -> Button:
	var key := action(caption, area, callback)
	key.add_theme_font_size_override("font_size", 21 if primary else 17)
	if primary: HUD.style_action(key,HUD.ActionStyle.PRIMARY)
	return key

func start_screen() -> void:
	page("start", "harbour", .07)
	title_art(Rect2(26, 127, 518, 188))
	menu_action("ENTER", Rect2(130, 351, 280, 49), enter_game, true).grab_focus()
	words("NEBLETECH INDUSTRIES", Rect2(70, 531, 395, 32), 17, INK, true)

func enter_game() -> void:
	if account_id.is_empty(): PlayerView.list(self)
	else: main_menu()

func use_player_profile(id: String) -> void:
	if id != account_id:
		awards.reset()
		account_id = id
	restore_account_cursor()
	settings.store()
	var game := current_ladder_game()
	game.honours.recover_career_account(game)
	main_menu()

func restore_account_cursor() -> void:
	var cursor: Dictionary = settings.values.player_cursors.get(account_id,{})
	settings.values.ladder_slot = clampi(int(cursor.get("slot",1)),1,3)
	settings.values.ladder_challenge = cursor.get("challenge","")

func remember_account_cursor() -> void:
	if not account_id.is_empty():
		settings.values.player_cursors[account_id] = {"slot":settings.values.ladder_slot,"challenge":settings.values.ladder_challenge}
	settings.store()

func player_identity() -> Dictionary:
	if not account_id.is_empty(): return Players.identity(account_id)
	return {"player_name":settings.values.player_name,"registry_portrait":settings.values.quick_portrait,"accent":settings.values.accent}

func harbour_menu_page(id: String, height: int) -> void:
	page(id, "harbour", .08)
	title_art(Rect2(38, 22, 370, 126))
	HUD.plate(ui,Rect2(49,162,348,height),HUD.WALNUT,HUD.BRASS,2)

func menu_line(caption: String, area: Rect2, callback: Callable, tip: String) -> Button:
	var link := action(caption, area, callback)
	link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	link.tooltip_text = tip
	link.add_theme_font_size_override("font_size", 20)
	link.add_theme_stylebox_override("normal",HUD.inset(Color.TRANSPARENT,Color.TRANSPARENT,Vector2(12,2)))
	link.add_theme_stylebox_override("hover",HUD.inset(HUD.LACQUER,HUD.BRASS,Vector2(12,2)))
	link.add_theme_stylebox_override("focus",HUD.inset(Color.TRANSPARENT,HUD.TEAL,Vector2(12,2),2))
	return link

func main_menu(focus_caption := "") -> void:
	discard_suspended_home()
	apartment_paused = false
	harbour_menu_page("menu", 354)
	var slot := clampi(int(settings.values.get("ladder_slot",1)),1,3)
	var career := current_ladder_game()
	var resume: bool = Game.Ladder.active(career)
	var deck: String = Game.Ladder.fixed_deck(career) if resume else ""
	var resume_career := open_ladder.bind(slot) if deck.is_empty() else open_ladder_challenge.bind(deck)
	var play := menu_action("CONTINUE CAMPAIGN" if resume else "NEW CAMPAIGN",Rect2(65,179,316,46),resume_career,true)
	play.tooltip_text = "Resume the %s deck challenge." % career.color(deck).name if not deck.is_empty() else (
		"Resume the fixed Cassino ladder." if resume else "Create a career at the Copper Cellar.")
	menu_line("CAREER SLOTS",Rect2(65,229,316,33),LadderView.slots.bind(self),"Open a career or play a deck challenge.")
	block(Rect2(77, 270, 291, 1), Color("#766044"))
	menu_line("QUICK PLAY", Rect2(65, 278, 316, 41), quick_play_menu, "Set up a single game or tournament with your house rules.")
	menu_line("PUZZLES", Rect2(65, 319, 316, 41), puzzle_archive, "Open your campaign Puzzle Book or replay archived hands.")
	menu_line("COLLECTION", Rect2(65, 360, 316, 41), collection_menu, "Browse items, decks, achievements and scores.")
	menu_line("HOW TO PLAY", Rect2(65, 401, 316, 41), tutorial_menu, "Read the rules or try a practice deal.")
	block(Rect2(77, 451, 291, 1), Color("#766044"))
	menu_line("SETTINGS", Rect2(65, 461, 144, 40), settings_page, "Adjust display, audio, controls and house rules.")
	menu_line("QUIT", Rect2(299, 461, 82, 40), func(): get_tree().quit(), "Quit to desktop.")
	if not account_id.is_empty():
		var identity := player_identity()
		var account_button := menu_action(identity.player_name,Rect2(647,37,275,46),PlayerView.list.bind(self))
		account_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		account_button.tooltip_text = "Manage or switch local player profiles."
		account_button.accessibility_name = "Player profiles · "+str(identity.player_name)
	play.grab_focus()
	for button in ui.find_children("*", "Button", false, false):
		if button.text == focus_caption: button.grab_focus()

func quick_play_menu(focus_caption := "") -> void:
	var game := slot_game(settings.values.slot)
	var continuing := []
	for mode in ["classic","tournament"]:
		if game.unfinished_custom(mode): continuing.append(mode)
	harbour_menu_page("quick_play", 201 + 69 * continuing.size())
	words("QUICK PLAY", Rect2(77, 178, 280, 31), 22, GOLD)
	var y := 218
	for mode: String in continuing:
		var detail := quick_save_description(game.profile[mode])
		var resume := menu_line("RESUME "+("MATCH" if mode == "classic" else "TOURNAMENT"),Rect2(65,y,316,34),resume_quick.bind(game,mode),detail)
		words(detail.get_slice("\n",0),Rect2(78,y+34,305,26),16)
		if y == 218: resume.grab_focus()
		y += 69
	var single := menu_line("QUICK MATCH", Rect2(65, y, 316, 40), custom.bind(false), "Play one Cassino match with your choice of rules and opponents.")
	if continuing.is_empty(): single.grab_focus()
	menu_line("QUICK TOURNAMENT", Rect2(65, y+40, 316, 40), custom.bind(true), "Play a league, knock-out series or championship.")
	menu_back_line(y+91, "QUICK PLAY")
	for entry in ui.get_children():
		if entry is Button and entry.text == focus_caption: entry.grab_focus()

func quick_save_description(saved: Dictionary) -> String:
	var house: Dictionary = saved.get("house",{})
	var rules: String = house.get("template","Royal" if house.get("courts",0) == 2 else str(house.get("scoring","classic")).capitalize())
	var deal := "Deal %d" % saved.get("level",1)
	if saved.get("tournament",false) and not house.get("race",false): deal += "/%d" % house.get("deals",3)
	var series: Dictionary = saved.get("series",{})
	if not series.is_empty():
		var heading: String = Game.Series.last_played(series).get("label",Game.Series.heading(series))
		if not series.get("fixture_filed",false): heading = Game.Series.heading(series)
		deal = "%s · %s · %s" % [Game.Series.title(series.format),heading,deal]
	var names := PackedStringArray()
	for seat: Dictionary in saved.get("players",[]).slice(1): names.append(preload("res://scripts/spoken_text.gd").display_name(seat.name))
	return "%s · %s\nOpponents: %s" % [rules,deal,", ".join(names)]

func resume_quick(game: CassinoCampaign, mode: String, review_result := false) -> void:
	game.open_classic(1,false,false,{},mode == "tournament")
	if review_result: game.state.match_summary_seen = true
	launch(game)

func collection_menu() -> void:
	harbour_menu_page("collection_menu", 321 if not account_id.is_empty() else 281)
	words("COLLECTION", Rect2(77, 178, 280, 31), 22, GOLD)
	var game := current_ladder_game()
	var items := menu_line("CAMPAIGN ITEMS",Rect2(65,218,316,40),func():
		show_home(game)
		LadderView.collection(home),"Inspect your active career's lockboxes, clothing and keepsakes.")
	items.disabled = not Game.Ladder.active(game)
	if items.disabled: items.tooltip_text = "Start a campaign to build your collection."
	menu_line("VIEW DECKS", Rect2(65, 258, 316, 40), decks_page, "Inspect the available decks. Change your active deck at the apartment.").grab_focus()
	menu_line("ACHIEVEMENTS", Rect2(65, 298, 316, 40), achievements_page, "Review earned achievements and table records.")
	menu_line("HIGHSCORES", Rect2(65, 338, 316, 40), scores_page, "View career, tournament and table records.")
	if not account_id.is_empty():
		menu_line("PROFILE COLLECTION",Rect2(65,378,316,40),PlayerView.collection.bind(self),"Discoveries earned across all your careers.")
	menu_back_line(429 if not account_id.is_empty() else 389, "COLLECTION")

func menu_back_line(y: int, destination: String) -> void:
	block(Rect2(77, y - 5, 291, 1), Color("#766044"))
	var back := main_menu.bind(destination)
	ui.set_meta("menu_back", back)
	menu_line("BACK", Rect2(65, y, 316, 40), back, "Return to the main menu.")

func achievements_page() -> void:
	PlayerView.collection(self,"Achievements")

func puzzle_archive() -> void:
	page("puzzles", "billiards", .72)
	var game := current_ladder_game()
	present_puzzles(game if Game.Ladder.active(game) else slot_game(settings.values.slot),main_menu.bind("PUZZLES"))

func present_puzzles(game: CassinoCampaign, back: Callable, invitation := {}, festival := "") -> void:
	if Game.Ladder.active(game): watch_achievements(game)
	var panel := preload("res://scripts/score_puzzle_panel.gd").new()
	ui.add_child(panel)
	panel.setup(game,invitation.is_empty(),back,invitation,settings,festival)
	ui.set_meta("menu_back", panel.go_back)

func collection_page() -> void:
	page("collection", "vault", .58)
	var game := slot_game(settings.values.slot)
	collection_view = LootView.new()
	ui.add_child(collection_view)
	collection_view.setup(game, art, {"reduced": not settings.values.motion,
		"sound": settings.values.effects > 0 and not settings.values.effects_muted,
		"db": settings.effects_db()}, collection_menu, func(id):
			if game.start_persona(id) and game.save() == OK:
				show_home(game)
			else:
				collection_view.notice = "Could not open that campaign."
				collection_view.show_collection())

func sheet(id: String, heading: String, back := Callable()) -> void:
	page(id, "jazz", .57)
	block(Rect2(106, 42, 748, 516), Color("#21182af7"), GOLD)
	words(heading, Rect2(133, 57, 590, 45), 32, GOLD)
	if back.is_valid(): ui.set_meta("menu_back", back)
	action("BACK", Rect2(743, 61, 87, 34), back if back.is_valid() else return_to_pause if is_instance_valid(paused_table) else main_menu)

func career_slots() -> Array:
	if not OS.is_debug_build():
		return [1,2,4]
	return [1,2,3,4] if FileAccess.file_exists(Game.slot_path(4)) else [1,2,3]

func career_slot_title(slot: int) -> String:
	if slot == 3: return "Debug slot 3"
	if slot == 4: return "Previous slot 3" if OS.is_debug_build() else "Slot 3"
	return "Slot %d" % slot

func another_career_exists(selected: int) -> bool:
	for slot: int in career_slots():
		if slot == selected or not FileAccess.file_exists(Game.slot_path(slot)): continue
		var game := slot_game(slot)
		if not game.profile.colors.get(game.profile.active,{}).get("snapshot",{}).is_empty(): return true
	return false

func ladder_game(slot: int) -> CassinoCampaign:
	return load_ladder(Players.path(account_id,Game.Ladder.save_path(slot)))

func load_ladder(path: String) -> CassinoCampaign:
	var game := Game.new()
	game.account_id = account_id
	game.save_path = path
	game.load_profile()
	return game

func current_ladder_path() -> String:
	var deck: String = settings.values.ladder_challenge
	var main := Players.path(account_id,Game.Ladder.save_path(settings.values.ladder_slot))
	var challenge_path := Players.path(account_id,Game.Ladder.challenge_path(deck))
	if not deck.is_empty() and FileAccess.file_exists(challenge_path):
		if deck != "secret" or Game.Ladder.secret_unlocked(load_ladder(main)): return challenge_path
	return main

func current_ladder_game() -> CassinoCampaign:
	return load_ladder(current_ladder_path())

func open_ladder(slot: int) -> void:
	settings.values.ladder_slot = slot
	settings.values.ladder_challenge = ""
	remember_account_cursor()
	var game := ladder_game(slot)
	if Game.Ladder.active(game):
		show_home(game)
	else:
		LadderView.register(self,game)

func open_ladder_challenge(deck: String) -> void:
	var game := load_ladder(Players.path(account_id,Game.Ladder.challenge_path(deck)))
	if not Game.Ladder.challenge_deck_unlocked(game,deck): return
	if Game.Ladder.active(game):
		settings.values.ladder_challenge = deck
		remember_account_cursor()
		show_home(game)
	elif Game.Ladder.challenges_unlocked(game):
		LadderView.register(self,game,"",deck)

func slot_game(slot: int) -> CassinoCampaign:
	var game := Game.new()
	game.account_id = account_id
	game.save_path = Game.slot_path(slot) if account_id.is_empty() else Players.path(account_id,Players.QUICK)
	game.load_profile()
	watch_achievements(game)
	return game

var reward_window: AcceptDialog
const RewardLayout = preload("res://scripts/dialogue_layout.gd")

func fit_quest_reward(window: AcceptDialog, scroll: ScrollContainer, description: RichTextLabel, title: Label, title_inset: float, preferred_width: float) -> void:
	var available := RewardLayout.available_area(self).grow(-RewardLayout.MARGIN)
	var details := scroll.get_parent() as VBoxContainer
	var panel_insets := window.get_theme_stylebox("panel").get_minimum_size()
	var width := floorf(clampf(preferred_width,1,maxf(1,available.size.x-panel_insets.x)))
	# AcceptDialog measures its own button row and frame. The reward header
	# follows the reading width, and the description gets the remaining height.
	var chrome := float(window.get_contents_minimum_size().y) - details.get_combined_minimum_size().y
	title.size.x = maxf(1,width-title_inset)
	description.size.x = width
	var header := RewardLayout.content_height(details,width) - scroll.get_combined_minimum_size().y
	var natural := maxf(32,ceilf(description.get_combined_minimum_size().y)+2)
	var height := minf(natural,maxf(1,available.size.y-chrome-header))
	scroll.custom_minimum_size = Vector2(width,height)
	window.size = Vector2i(ceili(width+panel_insets.x),ceili(height+header+chrome))
	if window.is_embedded():
		var bounds: Rect2 = get_global_transform_with_canvas() * available
		window.position = Vector2i((bounds.get_center()-Vector2(window.size)*.5).round())
	else:
		window.move_to_center()

func present_quest_reward(ref: WeakRef) -> void:
	var game := ref.get_ref() as CassinoCampaign
	if not game or game.state.is_empty() or game.is_classic() or game.friendly_match() or game.state.get("practice",false) or is_instance_valid(reward_window): return
	if is_instance_valid(table):
		if table.game != game or (game.is_guest_duel() and not game.state.get("result","").is_empty()): return
	elif not current.begins_with("home") or home.game != game: return
	var offers := game.QuestRewards.pending(game)
	if offers.is_empty(): return
	var key: String = offers.keys()[0]
	var offer: Dictionary = offers[key]
	var use_tip: String = game.Ninth.display(game,game.QuestRewards.inspection(game,offer))
	var previous := get_viewport().gui_get_focus_owner()
	var window := AcceptDialog.new()
	reward_window = window
	window.name = "QuestReward"
	window.title = "Quest reward"
	window.exclusive = true
	window.transient = true
	window.borderless = true
	window.unresizable = true
	window.dialog_hide_on_ok = false
	window.ok_button_text = "Accept"
	window.theme = theme
	window.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(12,10),2))
	var shade := ColorRect.new()
	shade.name = "QuestRewardShade"
	shade.color = Color("#110e1899")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.tree_exiting.connect(shade.queue_free,CONNECT_ONE_SHOT)
	add_child(window)
	window.visibility_changed.connect(func(): shade.visible = window.visible)
	window.add_theme_constant_override("buttons_min_width",140)
	window.add_theme_constant_override("buttons_min_height",40)
	var accept := window.get_ok_button()
	var later := window.add_cancel_button("Later")
	HUD.style_action(accept,HUD.ActionStyle.PRIMARY)
	HUD.style_action(later,HUD.ActionStyle.QUIET)
	accept.custom_minimum_size = Vector2(140,40)
	later.custom_minimum_size = Vector2(140,40)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation",8)
	window.add_child(details)
	var heading := Label.new()
	heading.text = "QUEST REWARD"
	heading.add_theme_color_override("font_color",GOLD)
	heading.add_theme_font_size_override("font_size",17)
	details.add_child(heading)
	var body := ScrollContainer.new()
	body.name = "RewardBody"
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.follow_focus = true
	body.focus_mode = Control.FOCUS_ALL
	var source := Label.new()
	source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source.text = "From " + str(offer.source) if offer.kind in ["fan","commission","private","gallery","sail_loft","inlay","fragment","garment"] else str(offer.source)
	source.add_theme_color_override("font_color",HUD.QUIET_INK)
	details.add_child(source)
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation",12)
	item.focus_mode = Control.FOCUS_ALL
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	item.tooltip_text = use_tip
	item.accessibility_description = use_tip
	var artwork: Texture2D
	if offer.kind == "collectible":
		var collectible := game.loot.item(offer.id)
		artwork = Loot.icon(art,collectible)
	elif offer.kind == "festival_legendary":
		artwork = Game.Festivals.artwork(offer.id,"legendary")
	elif offer.kind == "festival_souvenir":
		artwork = Game.Festivals.artwork(str(offer.id).get_slice("/",1),"souvenir")
	elif offer.kind == "garment":
		var index := int(offer.id)
		if index >= Game.Festivals.FIRST_GARMENT:
			var event: String = Game.Festivals.garment_event(index)
			artwork = Game.Festivals.artwork(event,"attire")
		else:
			var sheet: Texture2D = load(home.CLOTHES_PATH)
			var cell := sheet.get_size()/6
			artwork = Game.Festivals.atlas_region(sheet,Rect2(Vector2(index%6,floori(index/6.0))*cell,cell))
	if artwork:
		var icon := TextureRect.new()
		icon.texture = artwork
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(64,64)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(icon)
	var title := Label.new()
	title.name = "RewardName"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text = offer.title
	var item_ink := preload("res://scripts/item_names.gd").colour(offer.title,INK)
	title.add_theme_color_override("font_color",item_ink)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.tooltip_text = use_tip
	item.add_child(title)
	details.add_child(item)
	var titled_tip := use_tip if use_tip.begins_with(str(offer.title)+"\n") else str(offer.title)+"\n"+use_tip
	var pixels := FrontSettings.reading_size(theme.default_font_size)
	var source_pixels := FrontSettings.reading_size(16)
	source.add_theme_font_size_override("font_size",source_pixels)
	title.add_theme_font_size_override("font_size",pixels+2)
	var description := preload("res://scripts/item_inspection_text.gd").make(titled_tip,FONT,pixels,RewardLayout.MAX_WIDTH,true)
	description.name = "RewardDescription"
	var inset := 64.0 + item.get_theme_constant("separation") if artwork else 0.0
	var title_width := FONT.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels+2).x+inset
	var source_width := FONT.get_string_size(source.text,HORIZONTAL_ALIGNMENT_LEFT,-1,source_pixels).x
	var preferred := clampf(maxf(maxf(description.size.x,title_width),source_width)+6,310,RewardLayout.MAX_WIDTH)
	description.custom_minimum_size.x = 0
	description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HUD.divider(details)
	details.add_child(body)
	body.add_child(description)
	var reflow := func():
		if is_instance_valid(window) and window.is_inside_tree():
			fit_quest_reward(window,body,description,title,inset,preferred)
	var viewport := get_viewport()
	viewport.size_changed.connect(reflow,CONNECT_DEFERRED)
	window.tree_exiting.connect(func(): viewport.size_changed.disconnect(reflow),CONNECT_ONE_SHOT)
	window.get_ok_button().tooltip_text = use_tip
	window.confirmed.connect(func():
		if not game.QuestRewards.accept(game,key):
			description.text = "Could not save this reward. Select Accept to try again."
			reflow.call_deferred()
			return
		window.hide()
		window.queue_free()
		reward_window = null
		if is_instance_valid(previous) and previous.is_visible_in_tree(): previous.grab_focus()
		var surface: Control = table.overlay if is_instance_valid(table) else ui
		var journal := surface.find_child("CampaignJournal",true,false) if is_instance_valid(surface) else null
		if journal and journal.section_id == "Campaign": journal.show_section("Campaign")
		if is_instance_valid(table): table.refresh_quest_objective()
		else: home.refresh_tracked_objective()
		if offer.kind == "fan" and current == "home_letter": home.read_letter("fan_parcel_"+str(offer.id))
		rest_save_notice(offer.title + (" unlocked" if offer.kind in ["garment","deck"] else " received"),true)
		present_quest_reward.call_deferred(ref))
	window.canceled.connect(func():
		window.hide()
		window.queue_free()
		reward_window = null
		if is_instance_valid(previous) and previous.is_visible_in_tree(): previous.grab_focus())
	reflow.call()
	window.popup_centered_clamped()
	await get_tree().process_frame
	if not is_instance_valid(window) or not window.visible: return
	reflow.call()
	window.get_ok_button().grab_focus()

func watch_achievements(game: CassinoCampaign) -> void:
	var reward_callback := present_quest_reward.bind(weakref(game))
	if not game.has_meta("reward_presenter") or game.get_meta("reward_presenter") != get_instance_id():
		game.quest_reward_ready.connect(reward_callback,CONNECT_DEFERRED)
		game.set_meta("reward_presenter",get_instance_id())
	present_quest_reward.call_deferred(weakref(game))
	var notify := on_achievement.bind(game.save_path)
	if not game.achievement_earned.is_connected(notify):
		game.achievement_earned.connect(notify)

func on_achievement(id: String, title: String, path: String) -> void:
	var quick := Game.slot_path(settings.values.slot) if account_id.is_empty() else Players.path(account_id,Players.QUICK)
	if path in [quick,current_ladder_path()]:
		awards.enqueue(id,title)

func careers(new_save: bool, focus_slot := 0, back := Callable()) -> void:
	sheet("careers", "NEW CAREER" if new_save else "SAVE SLOTS", back if back.is_valid() else careers.bind(false) if new_save else main_menu)
	var has_save := false
	var slots := career_slots()
	for row in slots.size():
		var slot: int = slots[row]
		var game := slot_game(slot)
		var collection: Dictionary = game.profile.colors.get(game.profile.active, {})
		var snapshot: Dictionary = collection.get("snapshot", {})
		var exists := not snapshot.is_empty()
		var ending: String = game.Ninth.completed_ending(collection,snapshot)
		var staying: bool = game.Ninth.staying(collection)
		has_save = has_save or exists
		var y := 130 + row * 80
		var detail := "Empty slot"
		if exists:
			detail = "%s · %s · %d/12 cleared" % [game.persona_name(), game.color(game.profile.active).name, collection.cleared]
		if exists and game.profile.get("registration_pending",false):
			detail = "%s · Unsigned register" % game.profile.get("registration_draft",{}).get("player_name",game.persona_name())
		if not ending.is_empty(): detail = "%s · %s · %s" % [game.persona_name(),game.color(game.profile.active).name,game.Ninth.ENDINGS[ending][0]]
		words(career_slot_title(slot) + "    " + detail, Rect2(139,y,508,32),18)
		var checkpoint := ""
		if exists and not game.profile.get("registration_pending",false):
			var night: int = game.profile.get("apartments",{}).get(game.persona_id(),{}).get("night",1)
			var level := clampi(snapshot.get("level",1),1,game.LEVELS)
			var place: String = game.venue_on_route(level,snapshot).name
			var stage := "Circuit completed" if not ending.is_empty() else "Title fixture" if snapshot.get("title_level",0) == level or level % 4 == 0 else "Fixture"
			checkpoint = "Night %d · %s · %s" % [night,place,stage]
			if staying: checkpoint = "Night %d · Evenings after the championship" % night
			words(checkpoint,Rect2(139,y+32,508,29),15,GOLD)
		var entry := action("OPEN DEBUG" if slot == 3 else "REPLACE" if new_save and exists else "ENDING" if not ending.is_empty() and not staying else "CONTINUE" if exists else "START",
			Rect2(663, y + 5, 157, 44), func():
				if slot == 3:
					open_career(slot,false)
				elif new_save and exists:
					confirm_replace(slot)
				else:
					open_career(slot, not exists))
		if exists:
			var updated := FileAccess.get_modified_time(Game.slot_path(slot))
			entry.tooltip_text = (checkpoint+"\n" if not checkpoint.is_empty() else "")+"Slot last updated "+Time.get_datetime_string_from_unix_time(updated,true)+" UTC."
		if slot == focus_slot: entry.grab_focus()
	if has_save and not new_save:
		action("NEW CAREER", Rect2(139, 469, 203, 44), careers.bind(true)).tooltip_text = "Choose a slot to start over."

func confirm_replace(slot: int) -> void:
	sheet("replace", "REPLACE %s?" % career_slot_title(slot).to_upper(), careers.bind(true,slot))
	words("Starting over erases this slot’s careers, quick games, collections and records.",
		Rect2(137, 143, 660, 104), 25)
	action("KEEP SAVE", Rect2(138, 280, 205, 50), careers.bind(true,slot)).grab_focus()
	action("REPLACE SAVE", Rect2(364, 280, 205, 50), func(): open_career(slot, true))

func open_career(slot: int, fresh: bool, deck_id := "", replay := false) -> void:
	if not career_slots().has(slot): return
	var game := slot_game(slot)
	if fresh:
		var occupied: bool = game.profile.colors.get(game.profile.active, {}).has("snapshot")
		if occupied:
			game.profile = {"active": "red", "colors": {}}
			game.saved_achievements.clear()
			game.storage.invalidate_archive()
		game.profile.guided = true
		game.profile.active = "red"
	if fresh or slot != settings.values.slot: awards.reset()
	settings.values.slot = slot
	settings.store()
	if fresh or (game.persona_id().is_empty() and game.profile.colors.is_empty()): game.profile.registration_pending = true
	game.open_color(game.profile.active if deck_id.is_empty() else deck_id, false, replay)
	if not game.state.is_empty():
		game.state.players[0].name = game.persona_name()
	if not fresh and not replay and deck_id.is_empty():
		game.resume_visit_reward()
	if game.Asylum.book(game).has("film"):
		show_home(game)
	elif game.state.has("film_resume") or game.state.has("victory_reward") or game.is_guest_duel() or game.pending_career_result(game.state):
		launch(game)
	elif fresh:
		home.setup(self, game)
		home.registry()
	else:
		show_home(game)

func open_campaign_journal(thread_key := "") -> void:
	if ui.has_node("CampaignJournal") or preload("res://scripts/dialogue_layout.gd").awaiting_answer(ui): return
	var previous := get_viewport().gui_get_focus_owner()
	var hidden: Array[Control] = []
	for child in ui.get_children():
		if child is Control and child.visible:
			hidden.append(child)
			child.hide()
	var book := preload("res://scripts/campaign_journal.gd").new()
	ui.add_child(book)
	var close := func():
		ui.remove_child(book)
		book.queue_free()
		for child in hidden:
			if is_instance_valid(child): child.show()
		if is_instance_valid(previous): previous.grab_focus()
		home.refresh_desk_count()
		home.refresh_tracked_objective()
		if ui.has_meta("rod_resume"): ui.get_meta("rod_resume").call()
	var open_statement := Callable()
	if current in ["home","home_journal"]:
		book.at_home = true
		book.archives = func():
			close.call()
			home.filed_records()
		book.open_request = func(request: Dictionary):
			close.call()
			home.open_request(request)
		open_statement = func(id: String):
			close.call()
			home.open_statements(id)
	book.setup(home.game,close,Callable(),open_statement,thread_key)

func open_player_sheet() -> void:
	if current != "home" or is_instance_valid(table) or ui.has_node("CampaignPlayerSheet") or ui.has_node("CampaignJournal"): return
	if not home.game.can_switch_campaign_deck(): return
	var previous := get_viewport().gui_get_focus_owner()
	var hidden: Array[Control] = []
	for child in ui.get_children():
		if child is Control and child.visible:
			hidden.append(child)
			child.hide()
	var sheet := PlayerSheet.new()
	ui.add_child(sheet)
	var close := func():
		ui.remove_child(sheet)
		sheet.queue_free()
		for child in hidden:
			if is_instance_valid(child): child.show()
		if is_instance_valid(previous): previous.grab_focus()
		home.refresh_tracked_objective()
	sheet.setup(home.game,close,func(id: String) -> bool:
		if not home.game.switch_campaign_deck(id): return false
		# Rebuild the apartment and its leads from the newly equipped circuit.
		home.room()
		if current == "home": open_player_sheet()
		return true)

func show_home(game: CassinoCampaign) -> void:
	apartment_paused = false
	watch_achievements(game)
	var ending := "" if Game.Ladder.active(game) else campaign_ending(game)
	if not ending.is_empty() and not game.Ninth.staying(game.progress(game.state.color)):
		career_ending(game,ending)
		return
	home.setup(self, game)
	home.room()

func campaign_ending(game: CassinoCampaign) -> String:
	if game.is_classic() or game.is_guest_duel() or game.state.has("film_resume"): return ""
	return game.Ninth.completed_ending(game.progress(game.state.color),game.state)

func career_ending(game: CassinoCampaign, ending: String, focus := "REVIEW THIS CAREER") -> void:
	var outcome: Array = game.Ninth.ENDINGS[ending]
	sheet("career_ending",outcome[0].to_upper(),main_menu)
	words(game.persona_name()+" · "+game.color(game.state.color).name+" circuit concluded",Rect2(139,118,680,35),20,GOLD)
	words(outcome[2],Rect2(139,164,680,211),23)
	var publication: String = game.Ninth.record(game).get("publication", "none")
	var dispatch: String = {"human":"Ren published what you told the Gazette about the Palace.","research":"Ren published the account of the experiment.","none":"No account was released to the Gazette."}.get(publication,"")
	if game.playing_as("Ren Navarro"):
		dispatch = {"human":"You published the Gazette’s account of what the Palace patrons did.","research":"You published the Gazette’s account of the experiment, including the research."}.get(publication,dispatch)
	words(dispatch,Rect2(139,379,680,63),19)
	if game.Ninth.can_stay(ending):
		var stay := action("STAY IN CLOVERLEAF",Rect2(139,501,326,44),stay_in_cloverleaf.bind(game))
		stay.tooltip_text = "Return to your apartment. The championship result and your decisions are filed."
	var review := action("REVIEW THIS CAREER",Rect2(139,450,242,44),review_ended_career.bind(game,ending))
	var decks := action("VIEW DECKS",Rect2(397,450,192,44),decks_page.bind(career_ending.bind(game,ending,"VIEW DECKS")))
	var slots := action("SAVE SLOTS",Rect2(605,450,192,44),careers.bind(false,settings.values.slot,career_ending.bind(game,ending,"SAVE SLOTS")))
	({"REVIEW THIS CAREER":review,"VIEW DECKS":decks,"SAVE SLOTS":slots}[focus] as Button).grab_focus()

func stay_in_cloverleaf(game: CassinoCampaign) -> void:
	if not game.Ninth.can_stay(campaign_ending(game)): return
	var plot := game.Ninth.record(game)
	plot.stayed_in_cloverleaf = true
	if game.save() != OK:
		plot.erase("stayed_in_cloverleaf")
		game.capture_snapshot()
		if not ui.has_node("StaySaveError"):
			words("Couldn’t save. Try again.",Rect2(478,501,335,44),18,GOLD).name = "StaySaveError"
		return
	game.remember_quit_checkpoint("when you stayed in Cloverleaf")
	show_home(game)

func review_ended_career(game: CassinoCampaign, ending: String, back := Callable()) -> void:
	sheet("career_review","CAREER RECORD",back if back.is_valid() else career_ending.bind(game,ending))
	words(game.persona_name()+" · "+game.color(game.state.color).name+" circuit",Rect2(139,110,672,37),22,GOLD)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(139,162)
	scroll.size = Vector2(675,357)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	ui.add_child(scroll)
	var entries := VBoxContainer.new()
	entries.add_theme_constant_override("separation",9)
	entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(entries)
	var entry := func(heading: String,copy: String):
		var title := Label.new()
		title.text = heading
		title.add_theme_color_override("font_color",GOLD)
		title.add_theme_font_size_override("font_size",19)
		entries.add_child(title)
		var text_copy := Label.new()
		text_copy.text = game_view_copy(copy)
		text_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_copy.add_theme_font_size_override("font_size",18)
		entries.add_child(text_copy)
	var plot: Dictionary = game.profile.colors[game.state.color].get("ninth_seat",{})
	var notes: Dictionary = plot.get("scene_notes",{})
	for site: String in plot.get("choices",{}):
		if not game.Ninth.SCENES.has(site): continue
		var scene: Dictionary = game.Ninth.SCENES[site]
		var copy: String = notes.get(site,"")
		if copy.is_empty():
			for reply in scene.get("choices",[]):
				if reply[0] == plot.choices[site]:
					copy = "You chose “"+str(reply[1])+"”"
					break
		if not copy.is_empty(): entry.call(scene.title,copy)
	var platform: Dictionary = game.Ninth.LastCarriage.book(game)
	if platform.get("stage","") == "resolved" and not str(platform.get("report","")).is_empty():
		entry.call("Return to the far platform",str(platform.report))
	var receiver_note := ThreadBrief.receiver_comparison_note(game)
	if game.Ninth.sylvia_comparison(game) != "posted":
		var post_note := ThreadBrief.receiver_post_note(game)
		if not post_note.is_empty(): receiver_note = (receiver_note+" "+post_note).strip_edges()
	if not receiver_note.is_empty(): entry.call("Tesla’s receiver",receiver_note)
	var print_note := ThreadBrief.sky_post_note(game)
	if not print_note.is_empty(): entry.call("Sylvia’s photographs",print_note)
	var timing_note := ThreadBrief.timing_session_note(game)
	if not timing_note.is_empty(): entry.call("Timing the exposure",timing_note)
	var revision: String = game.Ninth.final_plan_note(game)
	if not revision.is_empty(): entry.call("Plans at the final table",revision)
	var publication_note := ThreadBrief.publication_note(game)
	if not publication_note.is_empty(): entry.call("The Harbour Gazette",publication_note)
	var ending_account: String = game.Ninth.ENDINGS[ending][2]
	var aftermath: String = game.Ninth.recorded_aftermath(game,ending)
	if not aftermath.is_empty() and ending in ["revelation","restoration","severance"]: ending_account += "\n\n"+aftermath
	entry.call(game.Ninth.ENDINGS[ending][0],ending_account)
	if plot.has("origin_memory"): entry.call("The work you did in Cloverleaf",plot.origin_memory)
	if plot.has("departed_with"): entry.call("The departure",str(plot.departed_with)+" left Cloverleaf with you.")
	if plot.has("replacement"): entry.call("The ninth chair","The Host called "+str(plot.replacement)+" down to take your seat.")
	if game.Ninth.staying(game.progress(game.state.color)):
		add_cloverleaf_review(game,entry)
	scroll.grab_focus()

func add_cloverleaf_review(game: CassinoCampaign, entry: Callable) -> void:
	var plot := game.Ninth.record(game)
	var home := game.Household.book(game)
	var companion := game.Household.resident(game)
	if not companion.is_empty():
		var account := companion+" shares your home at the harbour flats."
		if companion == "Marcel Finch" and plot.has("marcel_home_disclosure"):
			account += " You spoke privately about the Gazette account after it went to press."
		var evening := game.Household.evening_request(game,companion)
		if evening.get("status","") == "kept":
			account += "\n\n"+evening.get("memory","")
		entry.call("At home after the championship",account)
	for former: String in home.get("separations",{}):
		if former != companion:
			entry.call("Parting with "+former,home.separations[former])
	for former: String in home.get("history",{}):
		if former == companion or home.get("separations",{}).has(former): continue
		if home.history[former].any(func(event): return event.get("event","") == "parted"):
			entry.call("Parting with "+former,"You and %s agreed to part." % former)
	for district in game.Ninth.SOCIETIES.size():
		var key := str(district)
		var has_gallery_place := district == 6 and game.Ninth.society_credential(game,district) == "gallery"
		if not plot.societies.has(key) and not has_gallery_place: continue
		var account := game.Ninth.championship_society_note(game,district)
		var choice: int = plot.get("society_work",{}).get(key,-1)
		if account.is_empty() and choice >= 0:
			account = game.Ninth.SOCIETY_WORK[district][choice+2]
		if district == 1 and not game.Ninth.public_palace_edition(game).is_empty():
			if not account.is_empty(): account += "\n\n"
			account += "The directors closed their supper table to guests after the Gazette went to press. The public qualifier is still open."
		if district == 5 and plot.has("bereaved_introduction"):
			var access := ThreadBrief.family_drawers_access(game)
			if access.is_empty() and plot.has("bereaved_renewed"):
				access = ThreadBrief.FAMILY_RENEWAL_NOTE
			if not access.is_empty():
				if not account.is_empty(): account += "\n\n"
				account += access
		if has_gallery_place:
			if not account.is_empty(): account += "\n\n"
			account += "The Host gave you a permanent guest place at the gallery rail."
		if not account.is_empty():
			entry.call(game.Ninth.SOCIETIES[district][0],account)

func launch(game: CassinoCampaign, exercise: RefCounted = null) -> void:
	var festival := Game.Festivals.is_fixture(game)
	if exercise == null and not festival and not Game.Ladder.active(game): game.begin_campaign_session()
	if game.state.is_empty():
		return
	if exercise==null and game.fatigued():
		home.setup(self,game)
		home.open_travel_map()
		return
	if exercise == null and not festival and not Game.Ladder.active(game): game.Requests.arrive_at_fixture(game)
	watch_achievements(game)
	room_weather.quiet()
	current = "table"
	awards_allowed = not account_id.is_empty()
	awards.place_banner(awards_allowed)
	if is_instance_valid(ui):
		remove_child(ui)
		ui.queue_free()
		ui = null
	background.hide()
	tint_layer.hide()
	soundtrack.stop()
	table = Table.instantiate()
	table.game = game
	if exercise == null and not game.is_classic() and not game.state.get("practice",false) and not Game.Ladder.active(game):
		table.set_meta("journey_route",Journeys.destination(game))
		table.travel_between_tables.connect(travel_between_tables)
	if exercise:
		table.practice_drill = exercise.index
		table.puzzle = exercise
	table.front_settings = settings
	table.return_to_front.connect(return_from_table)
	table.pause_page_requested.connect(open_pause_page)
	add_child(table)

func is_exploration_screen() -> bool:
	return world_map_visible() or current in ["home","home_walk","home_asylum","home_asylum_embrace","home_tide_site","home_quay","home_sail_loft"] or (is_instance_valid(ui) and ui.has_meta("explore_location"))

func apartment_pause(message := "") -> void:
	if not apartment_paused:
		if not is_instance_valid(ui) or not is_exploration_screen() and not current.begins_with("home_"): return
		if current == "home_walk" and home.game.match_save_blocked(): return
		if preload("res://scripts/dialogue_layout.gd").awaiting_answer(ui): return
		var focus := get_viewport().gui_get_focus_owner()
		suspended_home = {"screen":current,"ui":ui,"background":background,"tint":tint_layer,"focus":weakref(focus) if focus else null,
			"started":Time.get_ticks_msec(),"music":soundtrack.stream,"position":soundtrack.get_playback_position(),"playing":soundtrack.playing,
			"db_offset":soundtrack.volume_db - settings.music_db()}
		ui.process_mode = Node.PROCESS_MODE_DISABLED
		ui.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		ui.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		if is_instance_valid(pier_audio): pier_audio.process_mode = Node.PROCESS_MODE_DISABLED
		ui = null
		background = null
		tint_layer = null
		apartment_paused = true
	page("home_pause")
	background.texture = suspended_home.background.texture
	background.hide()
	tint_layer.color = Color(0.03,0.025,0.05,.52)
	ui.set_meta("menu_back",resume_campaign)
	block(Rect2(311,69,338,462),DARK,GOLD)
	words("PAUSED",Rect2(333,89,294,39),29,GOLD,true)
	words(message,Rect2(319,132,322,32),16,Color.WHITE,true)
	var actions := [
		["RESUME",resume_campaign],
		["SAVE",func():
			if home.commit():
				if not Game.Ladder.active(home.game): home.game.remember_quit_checkpoint("your manual save")
				apartment_pause("Campaign saved.")
			else: apartment_pause(home.notice)],
		["LOAD",paused_load_page],
		["SETTINGS",settings_page],
		["HELP",rules_page.bind(0,0,apartment_pause)],
		["QUIT",confirm_apartment_quit],
	]
	for i in actions.size():
		var option := action(actions[i][0],Rect2(350,176+i*54,260,40),actions[i][1])
		if i == 0: option.grab_focus()

func resume_campaign() -> void:
	if suspended_home.is_empty(): return
	for temporary: Node in [ui,background,tint_layer]:
		remove_child(temporary)
		temporary.queue_free()
	current = suspended_home.screen
	ui = suspended_home.ui
	background = suspended_home.background
	tint_layer = suspended_home.tint
	if home.pier_bite_at and current in ["home_pier","home_pier_book"]:
		home.pier_bite_at += Time.get_ticks_msec() - int(suspended_home.started)
	if is_instance_valid(pier_audio):
		pier_audio.process_mode = Node.PROCESS_MODE_INHERIT
		pier_audio.mix(settings)
	ui.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	ui.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	ui.process_mode = Node.PROCESS_MODE_INHERIT
	var focus: Control = suspended_home.focus.get_ref() if suspended_home.focus else null
	if focus and focus.is_visible_in_tree(): focus.grab_focus()
	if soundtrack.stream != suspended_home.music or not soundtrack.playing:
		soundtrack.stream = suspended_home.music
		if suspended_home.playing and settings.values.music > 0 and not settings.values.music_muted: soundtrack.play(suspended_home.position)
	if not suspended_home.playing or settings.values.music == 0 or settings.values.music_muted: soundtrack.stop()
	soundtrack.volume_db = settings.music_db() + float(suspended_home.db_offset)
	if background.texture and current != "home_walk":
		room_weather.mix(background.texture.resource_path.get_file().get_basename(),home.game.apartment().night,settings.effects_db(),not settings.values.effects_muted and settings.values.effects>0)
	suspended_home.clear()
	apartment_paused = false

func discard_suspended_home() -> void:
	if suspended_home.is_empty(): return
	for key in ["ui","background","tint"]:
		var node: Node = suspended_home[key]
		remove_child(node)
		node.queue_free()
	suspended_home.clear()
	home.pier_bite_at = 0
	apartment_paused = false
	if is_instance_valid(pier_audio):
		remove_child(pier_audio)
		pier_audio.queue_free()
		pier_audio = null

func confirm_apartment_quit() -> void:
	sheet("home_pause_quit","QUIT TO MAIN MENU?",apartment_pause)
	if Game.Ladder.active(home.game):
		words("Save this career and return to the main menu?",Rect2(145,155,668,85),21)
		action("KEEP PLAYING",Rect2(151,316,192,48),apartment_pause).grab_focus()
		action("SAVE AND QUIT",Rect2(617,316,193,48),func():
			if home.commit(): main_menu()
			else: apartment_pause(home.notice))
		return
	words("Return to the main menu. Quitting without saving restores the campaign to %s." % home.game.quit_checkpoint_name,Rect2(145,155,668,110),21)
	action("KEEP PLAYING",Rect2(151,316,192,48),apartment_pause).grab_focus()
	action("SAVE AND QUIT",Rect2(351,316,193,48),func():
		if home.commit(): main_menu()
		else: apartment_pause(home.notice))
	action("QUIT WITHOUT SAVING",Rect2(552,316,258,48),func():
		if home.game.discard_campaign_progress() == OK:
			awards.reset()
			main_menu()
		else: apartment_pause("Couldn’t restore the saved campaign."))

func open_pause_page(page_name: String) -> void:
	paused_table = table
	table = null
	paused_table.hide()
	paused_table.process_mode = Node.PROCESS_MODE_DISABLED
	paused_table.music.stream_paused = true
	match page_name:
		"SETTINGS": settings_page()
		"HELP": rules_page(0)
		"LOAD": paused_load_page()
		"QUIT","DISCARD":
			if page_name == "DISCARD": awards.reset()
			discard_paused_table()
			main_menu()

func return_to_pause() -> void:
	remove_child(ui)
	ui.queue_free()
	ui = null
	background.hide()
	tint_layer.hide()
	soundtrack.stop()
	current = "table"
	table = paused_table
	paused_table = null
	table.process_mode = Node.PROCESS_MODE_INHERIT
	table.show()
	table.music.stream_paused = false
	table.apply_table_settings()
	table.render()
	table.draw_pause()

func discard_paused_table() -> void:
	remove_child(paused_table)
	paused_table.queue_free()
	paused_table = null

func paused_load_page() -> void:
	sheet("table_load", "LOAD GAME",apartment_pause if apartment_paused else Callable())
	var current_game: CassinoCampaign = home.game if apartment_paused else paused_table.game
	if Game.Ladder.active(current_game):
		words("Completed results are saved. Choose a career from the main menu.",Rect2(142,134,672,53),18)
		return
	var mode := "campaign" if Game.Festivals.is_fixture(current_game) else "tournament" if current_game.is_tournament() else "classic" if current_game.is_classic() and not current_game.state.get("practice", false) else "campaign"
	var description := "campaign table" if mode == "campaign" else "quick match" if mode == "classic" else "tournament"
	words("Load the latest saved %s from a slot." % description, Rect2(139, 106, 660, 35), 18)
	var slots := career_slots()
	for row in slots.size():
		var slot: int = slots[row]
		var saved := slot_game(slot)
		var wallet: Dictionary = saved.profile.colors.get(saved.profile.active, {})
		var available := wallet.has("snapshot") if mode == "campaign" else saved.can_resume_custom(mode)
		var detail := "No saved " + description
		if available:
			if mode == "campaign":
				detail = "%s · %s · %d/12 cleared" % [saved.persona_name(), saved.color(saved.profile.active).name, wallet.cleared]
			else:
				var deal: Dictionary = saved.profile[mode]
				detail = "%s · %s · Deal %d" % [deal.players[0].name, deal.get("house", {}).get("template","Classic"), deal.level]
		var y := 153 + row * 83
		words(career_slot_title(slot) + "    " + detail, Rect2(139, y, 502, 44), 18)
		var caption := "LOAD %s" % ("Slot %d" % slot if OS.is_debug_build() else career_slot_title(slot)).to_upper()
		var choice := action(caption, Rect2(653, y, 166, 41), load_paused_slot.bind(slot, mode))
		choice.disabled = not available

func load_paused_slot(slot: int, mode: String) -> void:
	if not career_slots().has(slot): return
	var saved := slot_game(slot)
	if (mode == "campaign" and not saved.profile.colors.get(saved.profile.active, {}).has("snapshot")) or (mode != "campaign" and not saved.can_resume_custom(mode)):
		paused_load_page()
		return
	if apartment_paused:
		discard_suspended_home()
		open_career(slot,false)
		return
	var prior: CassinoCampaign = paused_table.game
	discard_paused_table()
	if mode == "campaign" and (prior.save_path != saved.save_path or prior.is_classic()):
		open_career(slot, false)
		return
	change("slot", slot)
	if mode == "campaign":
		saved.open_color(saved.profile.active, false)
		if prior.revisit_level > 0:
			var visit: Dictionary = saved.progress(prior.state.color).get("return_visits", {}).get(str(prior.revisit_level), {})
			if not visit.is_empty():
				saved.state = visit.duplicate(true)
				saved.revisit_level = prior.revisit_level
				saved.return_color = prior.return_color
				saved.Evenings.apply_rules(saved.state)
	else:
		saved.open_classic(1, false, false, {}, mode == "tournament")
	launch(saved)

func travel_between_tables(route: Dictionary, outbound: bool, arrived: Callable) -> void:
	if not settings.values.motion:
		arrived.call()
		return
	var suspended := table
	var previous_page := current
	table = null
	suspended.hide()
	suspended.process_mode = Node.PROCESS_MODE_DISABLED
	home.game = suspended.game
	home.front = self
	home.walk(outbound,func():
		remove_child(ui)
		ui.queue_free()
		ui = null
		background.hide()
		tint_layer.hide()
		current = previous_page
		table = suspended
		suspended.process_mode = Node.PROCESS_MODE_INHERIT
		suspended.show()
		arrived.call(),route)

func return_from_table() -> void:
	if is_instance_valid(table) and table.has_meta("festival_return"):
		var fixture: Array = table.get_meta("festival_return")
		var game: CassinoCampaign = table.game
		remove_child(table)
		table.queue_free()
		table = null
		game.state = fixture[0]
		home.setup(self,game)
		preload("res://scripts/festival_view.gd").show(home,fixture[1],fixture[2])
		present_quest_reward.call_deferred(weakref(game))
		return
	if is_instance_valid(table) and Game.Ladder.active(table.game):
		var career: CassinoCampaign = table.game
		var destination: String = table.get_meta("ladder_continue","")
		remove_child(table)
		table.queue_free()
		table = null
		if destination in ["tide_retry","tide_ending"]:
			Game.Ladder.idle(career)
			home.setup(self,career)
			if destination == "tide_retry": LadderView.TideView.seat(home)
			else: LadderView.TideView.ending(home)
			return
		if destination in ["retry","retry_exhibition"]:
			var extra := destination == "retry_exhibition"
			home.setup(self,career)
			LadderView.launch(home,extra,LadderView.fixture.bind(home,extra,"Couldn’t reseat you. Try again."),true)
			return
		Game.Ladder.idle(career)
		if destination == "campaign" and not Game.Ladder.Story.pending(career).is_empty():
			home.setup(self,career)
			LadderView.story_pending(home,LadderView.next_match.bind(home))
			return
		show_home(career)
		if current != "home": return
		if destination == "exhibition": LadderView.visit_venue(home,true)
		elif destination == "campaign": LadderView.next_match(home)
		return
	var from_exercise := false
	var private_return := []
	var homecoming := false
	var route := {}
	var career: CassinoCampaign
	var departed_level := 0
	if is_instance_valid(table):
		from_exercise = table.practice_drill >= 0
		homecoming = table.get_meta("homecoming_pending",false)
		private_return = table.get_meta("private_return",[])
		if not table.game.is_classic() and not from_exercise:
			career = table.game
			departed_level = career.state.level
			route = Journeys.destination(career) if career.is_guest_duel() else table.get_meta("journey_route",{})
			career.leave_visit()
		remove_child(table)
		table.queue_free()
		table = null
	if career:
		var ending := campaign_ending(career)
		if not ending.is_empty() and not career.Ninth.staying(career.progress(career.state.color)):
			career_ending(career,ending)
			return
		home.setup(self,career)
		present_quest_reward.call_deferred(weakref(career))
		if not private_return.is_empty():
			var duel: Dictionary = private_return[1]
			match private_return[0]:
				"town": home.TownView.visit(home,duel.get("town",duel.get("local_town","")),private_return[2])
				"asylum":
					home.club.owner_ref = weakref(home)
					home.club.receipt(career.guests.cast[duel.asylum].name,private_return[2])
				"asylum_rail":
					home.club.owner_ref = weakref(home)
					home.club.rail()
				"friendly": home.room()
				"tide_site": home.tide_site(duel.tide,private_return[2])
				"venue": resume_private_venue(career,duel,private_return[3])
				_: home.open_travel_map(route)
		else:
			var back := Callable()
			if not homecoming and not route.is_empty() and not career.is_guest_duel() and career.travel_barrier(departed_level).is_empty():
				back = resume_venue_floor.bind(career,departed_level)
			home.open_travel_map(route,homecoming,back)
	elif from_exercise:
		tutorial_menu()
	else:
		main_menu()

func resume_venue_floor(game: CassinoCampaign, level: int) -> void:
	if game.visit_level(level):
		game.state.awaiting_seat = true
		game.state.erase("venue_seated")
		launch(game)
	else:
		home.open_travel_map()

func resume_private_venue(game: CassinoCampaign, duel: Dictionary, route: Dictionary) -> void:
	home.open_travel_map(route)
	for level in range(1,game.LEVELS+1):
		if game.venue_at(level).id != route.site or not game.visit_level(level): continue
		game.state.awaiting_seat = true
		launch(game)
		if is_instance_valid(table) and duel.has("room"):
			table.open_private_room_after_match(duel.room,route)
		return

func choice(items: Array, area: Rect2, index: int, on_selected := Callable()) -> OptionButton:
	var option := OptionButton.new()
	for item in items:
		option.add_item(str(item))
	option.position = area.position
	option.size = area.size
	option.select(clampi(index, 0, items.size() - 1))
	if on_selected.is_valid(): option.item_selected.connect(on_selected)
	ui.add_child(option)
	return option

func custom(tournament: bool, preset := "Classic", selected_pack := "") -> void:
	var game := slot_game(settings.values.slot)
	var config := quick_rule_preset(preset,tournament)
	config.table_appearance = {}
	config.campaign_deck = selected_pack if game.unlocked(selected_pack) else ""
	config.drinks = false
	if tournament:
		config.tournament_format = "standard"
		config.league_matches = 3
	var setup := {"opponents":3 if tournament and not config.draw else 1,"venue":0}
	if setup.opponents != 3: config.partners = false
	custom_form(tournament,game,config,setup)

func quick_rule_preset(preset: String,tournament: bool) -> Dictionary:
	var config := {"template":preset, "courts":0, "builds":true, "sweeps":false, "final_sweep":true, "partners":false,
		"scoring":"classic", "short_deck":false, "hand_size":4, "draw":false, "high_ace":false,
		"live":false, "claims":false, "goal":21, "deals":1 if tournament else 3,
		"race":tournament and preset in ["Twenty-one Point","Spade","Diamond"]}
	if preset == "Classic":
		config.merge(settings.house(),true)
		config.sweeps = settings.values.sweeps
	config.merge(Rules.PRESETS[preset][1],true)
	return config

func custom_rules_summary(config: Dictionary) -> String:
	var timing := "claim victory" if config.claims else "score as earned" if config.live else "score at deal end"
	var sweep := "sweeps off"
	if config.sweeps: sweep = "sweeps including final play" if config.final_sweep else "sweeps except final play"
	var courts := ["courts match only","courts pair and build","royal court values"]
	var detail: String = " · "+courts[config.courts] if not config.short_deck else ""
	return "%d cards · %d per hand · %s%s\n%s · %s · %s\n%s scoring · %s · %s" % [
		40 if config.short_deck else 52,config.hand_size,"draw after play" if config.draw else "deal in batches",detail,
		"aces 1 or 14" if config.high_ace else "aces 1","building on" if config.builds else "building off",sweep,
		str(config.scoring).capitalize(),timing,"partners" if config.partners else "individual"]

func custom_form(tournament: bool, game: CassinoCampaign, config: Dictionary, setup: Dictionary, focus := "") -> void:
	var title := "QUICK TOURNAMENT" if tournament else "QUICK MATCH"
	sheet("custom",title,quick_play_menu.bind(title))
	var names := Rules.PRESETS.keys()
	var format: String = config.get("tournament_format","")
	if format == "knockout": names.erase("Draw")
	words("Rules",Rect2(131,124,130,38),18)
	var template := choice(names,Rect2(263,124,557,38),names.find(config.template),func(i):
		config.merge(quick_rule_preset(names[i],tournament),true)
		if config.draw: setup.opponents = 1
		if setup.opponents != 3 or config.get("tournament_format","") in ["knockout","championship"]:
			config.partners = false
		custom_form(tournament,game,config,setup,"TEMPLATE"))
	template.accessibility_name = "Rules template"
	template.tooltip_text = "Choose a rules preset. Changing it reapplies that preset’s rules and match length."
	var defaults := quick_rule_preset(config.template,tournament)
	var adjusted := defaults.keys().any(func(key): return config[key] != defaults[key])
	var description: String = "See Advanced Settings for this match’s rules and length." if adjusted else QUICK_PRESET_SUMMARIES[config.template]
	words(description,Rect2(131,171,689,58),18)

	var format_choice: OptionButton
	if tournament:
		format_choice = setup_choice("Format",Game.Series.TITLES,Game.Series.FORMATS.find(format),0,2,func(i):
			config.tournament_format = Game.Series.FORMATS[i]
			if config.tournament_format == "knockout" and config.template == "Draw":
				config.merge(quick_rule_preset("Royal",true),true)
			if config.tournament_format == "knockout": config.draw = false
			if config.tournament_format != "standard": config.partners = false
			custom_form(tournament,game,config,setup,"FORMAT"))
		format_choice.accessibility_name = "Tournament format"
	var count := setup_choice("Opponents",["1 AI","2 AI","3 AI"],setup.opponents-1,int(tournament),2,func(i):
		setup.opponents = i + 1
		if setup.opponents != 3: config.partners = false)
	count.disabled = config.draw or format in ["knockout","championship"]
	if format == "knockout": count.select(2)
	if format == "championship" or config.draw: count.select(0)
	count.tooltip_text = "Draw Cassino is played heads-up." if config.draw else "Number of opponents at your starting table."

	block(Rect2(131,333,689,105 if tournament else 66),HUD.LACQUER,HUD.BRASS)
	var length := "First to %d %s" % [config.goal,"point" if config.goal == 1 else "points"]
	if tournament and not config.race:
		length = "%d deal per match" % config.deals if config.deals == 1 else "%d deals per match" % config.deals
	words(length,Rect2(150,345 if tournament else 348,651,36),23,GOLD)
	if tournament:
		var detail: String = {
			"standard":"%d league matches · earn points for your placement" % config.league_matches,
			"knockout":"Four start · one player goes out after each match",
			"championship":"16 players · top two per group reach the knock-outs",
		}[format]
		words(detail,Rect2(150,385,651,36),17)
	var advanced := action("ADVANCED SETTINGS",Rect2(131,486,264,43),custom_advanced.bind(tournament,game,config,setup))
	advanced.tooltip_text = "Change match length, decks, drinks, rules and table appearance."
	var start := quick_start_button(tournament,game,config,setup)
	match focus:
		"TEMPLATE": template.grab_focus()
		"FORMAT": format_choice.grab_focus()
		"ADVANCED SETTINGS": advanced.grab_focus()
		_: start.grab_focus()

func custom_advanced(tournament: bool,game: CassinoCampaign,config: Dictionary,setup: Dictionary,focus := "") -> void:
	sheet("custom_advanced","ADVANCED SETTINGS",custom_form.bind(tournament,game,config,setup,"ADVANCED SETTINGS"))
	words("Quick Tournament" if tournament else "Quick Match",Rect2(131,113,690,32),20,GOLD)

	var packs := game.unlocked_decks()
	var deck_names := ["Classic pack"]
	deck_names.append_array(packs.map(func(pack): return pack.name))
	var selected_index := packs.find_custom(func(pack): return pack.id == config.campaign_deck) + 1
	var pack_goal := words("",Rect2(131,155,689,33),15)
	var refresh_goal := func():
		var id: String = config.campaign_deck
		if id == "secret":
			pack_goal.text = game.secret_capture_label()+" · See every rival hand. Your captures score +3 each."
		elif not id.is_empty():
			pack_goal.text = "+1 per seat per deal · "+Game.DeckTrait.custom_goal(id,config)
		else:
			pack_goal.text = "Classic pack · ordinary cards with no deck bonus."
	var deck := setup_choice("Playing deck",deck_names,selected_index,0,0,func(i):
		config.campaign_deck = "" if i == 0 else packs[i-1].id
		refresh_goal.call())
	deck.tooltip_text = "Choose a standard pack or a deck unlocked in %s, including its permanent edits and Jokers." % career_slot_title(settings.values.slot).to_lower()
	refresh_goal.call()
	setup_choice("Drinks",["Off","House tab"],int(config.drinks),1,0,func(i): config.drinks = bool(i))

	var target := SpinBox.new()
	target.tooltip_text = "Set the target or deal limit for each match."
	target.accessibility_name = "Target per match" if tournament else "Point target"
	target.min_value = 1
	target.max_value = 999
	target.value = config.deals if tournament and not config.race else config.goal
	target.position = Vector2(617,232)
	target.size = Vector2(203,32)
	target.value_changed.connect(func(value):
		if tournament and not config.race: config.deals = int(value)
		else: config.goal = int(value))
	if tournament:
		var quantity := words("Point target" if config.race else "Deal limit",Rect2(485,232,130,32),17)
		setup_choice("Match length",["Deals per match","Points to win"],int(config.race),0,1,func(i):
			config.race = bool(i)
			quantity.text = "Point target" if config.race else "Deal limit"
			target.set_value_no_signal(config.goal if config.race else config.deals))
		if config.tournament_format == "standard":
			var matches := setup_choice("Matches",["2","3","4","5","6","7","8","9"],config.league_matches-2,0,2,func(i): config.league_matches = i+2)
			matches.accessibility_name = "League matches"
			matches.tooltip_text = "How many matches make up this league."
	else:
		target.position.x = 263
		words("Point target",Rect2(131,232,130,32),17)
	ui.add_child(target)

	var customise := action("CUSTOMISE RULES",Rect2(131,325,335,42),custom_rules.bind(tournament,game,config,setup))
	customise.tooltip_text = "Set card ranks, building, dealing, scoring and partnerships for this match."
	var appearance := action("TABLE APPEARANCE",Rect2(485,325,335,42),table_appearance.bind(tournament,game,config,setup))
	appearance.tooltip_text = "Choose the venue, table and felt colour."
	words(custom_rules_summary(config),Rect2(131,379,689,86),17)
	quick_start_button(tournament,game,config,setup)
	match focus:
		"CUSTOMISE RULES": customise.grab_focus()
		"TABLE APPEARANCE": appearance.grab_focus()
		_: deck.grab_focus()

func quick_start_button(tournament: bool,game: CassinoCampaign,config: Dictionary,setup: Dictionary) -> Button:
	var start := action("START",Rect2(594,486,226,43),func():
		config.quick_player = player_identity()
		var begin := func():
			var venues := []
			for chapter in game.content.chapters: venues.append_array(chapter.venues)
			game.open_classic(setup.opponents,config.sweeps,true,config,tournament,config.goal,venues[setup.venue].id)
			launch(game)
		var mode := "tournament" if tournament else "classic"
		if game.unfinished_custom(mode): confirm_quick_replacement(game,mode,begin)
		else: begin.call())
	HUD.style_action(start,HUD.ActionStyle.PRIMARY)
	start.tooltip_text = "Start this tournament." if tournament else "Start this match."
	return start

func table_appearance(tournament: bool, game: CassinoCampaign, config: Dictionary, setup: Dictionary) -> void:
	var back := custom_advanced.bind(tournament,game,config,setup,"TABLE APPEARANCE")
	sheet("table_appearance","TABLE APPEARANCE",back)
	var rooms := Appearance.rooms(game)
	var public_venues := []
	for chapter in game.content.chapters: public_venues.append_array(chapter.venues)
	var draft: Dictionary = config.get("table_appearance",{}).duplicate()
	var default_room: String = public_venues[setup.venue].id
	var venues: Array = rooms.keys()
	var venue_names: Array = venues.map(func(id): return rooms[id].name)
	if tournament:
		venues.push_front("")
		venue_names.push_front("Follow the circuit")
	var selected_venue: String = draft.get("venue","")
	if not tournament and selected_venue.is_empty(): selected_venue = default_room
	var styles: Array = Furniture.STYLES.keys()
	var table_names: Array = styles.map(func(id): return rooms[id].name)
	styles.push_front("")
	table_names.push_front("Venue’s house table")
	var felt_names := ["Original cloth"]
	felt_names.append_array(Furniture.FELT_PRESETS.keys())
	felt_names.append("Custom hex…")
	var colours := [""]
	colours.append_array(Furniture.FELT_PRESETS.values())
	var initial_felt: String = draft.get("felt","")
	var initial_index := colours.find(initial_felt)
	if initial_index < 0: initial_index = colours.size()

	words("Venue",Rect2(133,124,235,26),17,GOLD)
	words("Table",Rect2(133,207,235,26),17,GOLD)
	words("Felt colour",Rect2(133,290,235,26),17,GOLD)
	# Fit the entire live camera, including the extra scenery on wider displays.
	var preview_rect := Rect2(425,140,396,247)
	var rim := HUD.plate(ui,preview_rect.grow(3),HUD.LACQUER,HUD.BRASS)
	var preview := Control.new()
	preview.name = "TablePreview"
	preview.position = preview_rect.position
	preview.size = preview_rect.size
	preview.clip_contents = true
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(preview)
	var room_art := Stage.backdrop(preview)
	var supports := TextureRect.new()
	supports.name = "TableBase"
	supports.texture_filter = Stage.scaled_art_filter(texture_filter)
	supports.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	supports.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(supports)
	var furniture := TextureRect.new()
	furniture.name = "PlayingSurface"
	furniture.texture_filter = Stage.scaled_art_filter(texture_filter)
	furniture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	furniture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(furniture)

	var hex := LineEdit.new()
	hex.name = "AppearanceHex"
	hex.accessibility_name = "Custom felt hex colour"
	hex.placeholder_text = "#RRGGBB"
	hex.position = Vector2(133,372)
	hex.size = Vector2(263,38)
	hex.text = "#"+initial_felt if not initial_felt.is_empty() else ""
	ui.add_child(hex)
	var validation := words("",Rect2(133,412,275,58),15,INK)
	var apply := action("USE APPEARANCE",Rect2(580,496,244,40),func():
		config.table_appearance = draft
		var public_index := public_venues.find_custom(func(v): return v.id == draft.venue)
		if not tournament and public_index >= 0: setup.venue = public_index
		back.call())
	apply.name = "ApplyAppearance"
	var room := choice(venue_names,Rect2(133,155,263,38),venues.find(selected_venue))
	room.name = "AppearanceVenue"
	room.accessibility_name = "Venue"
	room.tooltip_text = "Choose the venue"
	room.fit_to_longest_item = false
	room.clip_text = true
	room.size.x = 263
	var table_choice := choice(table_names,Rect2(133,238,263,38),styles.find(draft.get("table","")))
	table_choice.name = "AppearanceTable"
	table_choice.accessibility_name = "Table"
	table_choice.tooltip_text = "Choose the table"
	var felt_choice := choice(felt_names,Rect2(133,321,263,38),initial_index)
	felt_choice.name = "AppearanceFelt"
	felt_choice.accessibility_name = "Felt colour"
	felt_choice.tooltip_text = "Choose the felt colour"
	for i in range(1,colours.size()):
		var swatch := Image.create_empty(18,14,false,Image.FORMAT_RGB8)
		swatch.fill(Color("#"+str(colours[i])))
		felt_choice.set_item_icon(i,ImageTexture.create_from_image(swatch))
	var caption := words("",Rect2(425,398,396,54),17,INK,true)
	var refresh := func():
		draft.venue = venues[room.selected]
		draft.table = styles[table_choice.selected]
		var custom_hex := felt_choice.selected == colours.size()
		hex.visible = custom_hex
		validation.visible = custom_hex
		var felt: String = Furniture.normalise_hex(hex.text) if custom_hex else colours[felt_choice.selected]
		apply.disabled = custom_hex and felt.is_empty()
		validation.text = "Enter six hex digits, e.g. #276747." if apply.disabled else ""
		if not apply.disabled: draft.felt = felt
		var info: Dictionary = rooms[default_room if draft.venue.is_empty() else draft.venue]
		var style_id: String = info.table if draft.table.is_empty() else draft.table
		Stage.show_table_room(room_art,info.path,settings.values.motion and not game.profile.get("reduced_fx",false),texture_filter)
		furniture.texture = Furniture.texture(style_id)
		supports.texture = Furniture.base_texture(style_id)
		supports.visible = supports.texture != null
		var ratio := minf(preview_rect.size.x / size.x,preview_rect.size.y / size.y)
		preview.size = size * ratio
		preview.position = preview_rect.get_center() - preview.size * 0.5
		var border := preview.get_rect().grow(3)
		rim.position = border.position
		rim.size = border.size
		var framed := Furniture.frame(style_id)
		var offset := (size-Stage.SIZE)*0.5
		var base := Furniture.base_frame(style_id,framed)
		supports.position = (base.position+offset)*ratio
		supports.size = base.size*ratio
		furniture.position = (framed.position+offset)*ratio
		furniture.size = framed.size * ratio
		Furniture.apply_felt(furniture,style_id,draft.get("felt",""))
		caption.text = "Circuit preview · "+str(info.name) if draft.venue.is_empty() else info.name
	room.item_selected.connect(func(_i): refresh.call())
	table_choice.item_selected.connect(func(_i): refresh.call())
	felt_choice.item_selected.connect(func(i):
		refresh.call()
		if i == colours.size(): hex.grab_focus())
	hex.text_changed.connect(func(_value): refresh.call())
	hex.text_submitted.connect(func(_value):
		if not apply.disabled: apply.grab_focus())
	resized.connect(refresh)
	preview.tree_exiting.connect(func(): resized.disconnect(refresh),CONNECT_ONE_SHOT)
	refresh.call()
	room.grab_focus()

func custom_rules(tournament: bool, game: CassinoCampaign, config: Dictionary, setup: Dictionary) -> void:
	var back := custom_advanced.bind(tournament,game,config,setup,"CUSTOMISE RULES")
	sheet("custom_rules","CUSTOMISE RULES",back)
	words(config.template+" template",Rect2(131,117,690,42),22,GOLD)
	var pack := setup_choice("Pack",["52 cards","40 · no courts"],int(config.short_deck),0,0,func(i): config.short_deck = bool(i))
	var courts := setup_choice("Court cards",Rules.COURTS,config.courts,1,0,func(i): config.courts = i)
	courts.disabled = config.short_deck
	pack.item_selected.connect(func(_i): courts.disabled = config.short_deck)
	setup_choice("Hand size",["3","4"], config.hand_size-3,0,1,func(i): config.hand_size = i+3)
	setup_choice("Ace value",["1","1 or 14"],int(config.high_ace),1,1,func(i): config.high_ace = bool(i))
	var refill := setup_choice("Refill",["Deal in batches","Draw after play"],int(config.draw),0,2,func(i):
		config.draw = bool(i)
		if config.draw:
			setup.opponents = 1
			config.partners = false)
	refill.disabled = config.get("tournament_format","") == "knockout"
	setup_choice("Building",["Off","On"],int(config.builds),1,2,func(i): config.builds = bool(i))
	var scoring := ["classic","spade","diamond"]
	setup_choice("Scoring",["Classic","Spade","Diamond"],scoring.find(config.scoring),0,3,func(i): config.scoring = scoring[i])
	setup_choice("Score timing",["End of deal","As earned","Live + claims"],2 if config.claims else int(config.live),1,3,func(i):
		config.live = i > 0
		config.claims = i == 2)
	var sweeps := setup_choice("Sweeps",["Off","1 point"],int(config.sweeps),0,4,func(i): config.sweeps = bool(i))
	var final_sweep := setup_choice("Final sweep",["Excluded","Allowed"],int(config.final_sweep),1,4,func(i): config.final_sweep = bool(i))
	final_sweep.disabled = not config.sweeps
	sweeps.item_selected.connect(func(_i): final_sweep.disabled = not config.sweeps)
	var partners := setup_choice("Four seats",["Individual","Partners"],int(config.partners),0,5,func(i): config.partners = bool(i))
	var explain := words("",Rect2(131,426,690,45),16)
	var sync_seats := func():
		partners.disabled = config.draw or setup.opponents != 3 or config.get("tournament_format","") in ["championship","knockout"]
		partners.select(int(config.partners))
		explain.text = "Draw Cassino uses two seats. Partners require four." if config.draw else "Choose three opponents in setup to enable partners." if setup.opponents != 3 else ""
		partners.tooltip_text = explain.text if partners.disabled else "Players seated opposite each other share a score."
	sync_seats.call()
	refill.item_selected.connect(func(_i): sync_seats.call())
	action("DONE",Rect2(594,486,226,43),back)
	pack.grab_focus()

func confirm_quick_replacement(game: CassinoCampaign, mode: String, begin: Callable) -> void:
	# Keep the configured form alive so cancelling preserves every house rule.
	var saved: Dictionary = game.profile[mode]
	var setup := ui
	var return_page := current
	var focused := get_viewport().gui_get_focus_owner()
	remove_child(setup)
	ui = null
	var cancel := func():
		var warning := ui
		warning.remove_child(setup)
		remove_child(warning)
		warning.queue_free()
		ui = setup
		add_child(ui)
		ui.show()
		current = return_page
		if is_instance_valid(focused): focused.grab_focus()
	var subject := "tournament" if mode == "tournament" else "match"
	sheet("custom_replace","REPLACE THIS "+subject.to_upper()+"?",cancel)
	setup.hide()
	ui.add_child(setup)
	words(quick_save_description(saved),Rect2(138,136,672,82),21,GOLD)
	words("Starting a new "+subject+" here permanently replaces this unfinished "+subject+".",Rect2(138,233,665,94),23)
	action("KEEP SAVED GAME",Rect2(138,370,278,44),cancel).grab_focus()
	var notice := words("",Rect2(138,320,680,36),18)
	action("REPLACE AND START",Rect2(500,370,307,44),func():
		game.profile.erase(mode)
		if game.persist_profile() != OK:
			game.profile[mode] = saved
			notice.text = "Couldn’t replace the saved "+subject+". Try again."
			return
		begin.call())

func setup_choice(caption: String, items: Array, selected: int, column: int, row: int, change: Callable) -> OptionButton:
	var x := 131 + 354 * column
	var y := 196 + 36 * row
	words(caption, Rect2(x,y,130,32), 17)
	var option := choice(items, Rect2(x+132,y,203,32), selected, change)
	option.accessibility_name = caption
	option.tooltip_text = "Set %s for this table." % caption.to_lower()
	return option

func settings_page(focus := "DISPLAY & READING") -> void:
	var back := apartment_pause if apartment_paused else return_to_pause if is_instance_valid(paused_table) else main_menu.bind("SETTINGS")
	sheet("settings","SETTINGS",back)
	var pages := [
		["DISPLAY & READING","Screen size, motion and subtitles",display_preferences],
		["AUDIO","Volume, ambience and scoring sounds",audio_preferences],
		["CONTROLS","Keyboard and controller",controller_guide],
		["TABLE PLAY","Deal speed, card faces and table talk",table_preferences],
	]
	if not apartment_paused and not is_instance_valid(paused_table):
		pages.append(["HOUSE RULES","Defaults for Classic in Quick Play",house_page])
		if account_id.is_empty(): pages.append(["QUICK PLAYER","Name, portrait and hand accent",player_page])
		else: pages.append(["PLAYER PROFILES","Switch players, edit your name and portrait",PlayerView.list.bind(self)])
	for i in pages.size():
		var page_info: Array = pages[i]
		var position := Vector2(131+354*(i%2),136+116*(i/2))
		var button := action(page_info[0],Rect2(position,Vector2(335,44)),page_info[2])
		button.tooltip_text = page_info[1]
		words(page_info[1],Rect2(position+Vector2(6,46),Vector2(323,39)),16,INK,true)
		if page_info[0] == focus: button.grab_focus()

func display_preferences() -> void:
	sheet("display_preferences","DISPLAY & READING",settings_page.bind("DISPLAY & READING"))
	set_option("Display","fullscreen",["Windowed","Fullscreen"],122,true)
	set_option("Window size","resolution",Settings.SIZES.map(func(value): return "%d × %d" % [value.x,value.y]),163)
	set_option("Artwork filter","graphics",["Sharp pixels","Smooth scaling"],204)
	set_option("VSync","vsync",["Off","On"],245,true)
	set_option("Reading size","reading_size",["Standard","Larger","Largest"],286).tooltip_text = "Enlarge dialogue, Journal entries, objectives and reading text independently of the artwork."
	set_option("Effects / motion","motion",["Reduced","Full"],327,true)
	set_option("Film subtitles","film_reading",["Advance manually","Timed","Timed · more reading time"],368).tooltip_text = "Choose how film text advances. The first arrival waits for you to start."
	var guides := CheckButton.new()
	guides.text = "First-use guides"
	guides.position = Vector2(140,433)
	guides.size = Vector2(280,40)
	guides.button_pressed = settings.values.activity_guides
	guides.toggled.connect(func(enabled: bool): change("activity_guides",enabled))
	guides.tooltip_text = "Show short instructions when you first use a campaign activity."
	ui.add_child(guides)

const JazzPresets = preload("res://scripts/jazz_presets.gd")
const JazzPreview = preload("res://scripts/jazz_preview.gd")

func audio_preferences() -> void:
	sheet("audio_preferences","AUDIO",settings_page.bind("AUDIO"))
	slider("Master","master",143)
	slider("Music","music",204)
	slider("Sound effects","effects",265)
	set_option("Weather sounds","weather_sounds",["Off","On"],335,true).tooltip_text = "Rain on exposed streets, roofs and windows."
	set_option("Score acoustics","club_acoustics",["Dry","Club room"],383,true).tooltip_text = "Add short, warm room reflections to the scoring ensemble."
	action("JAZZ PERFORMANCE PRESET",Rect2(140,445,325,40),jazz_preferences)
	action("AUDIO CREDITS",Rect2(483,445,325,40),audio_credits).tooltip_text = "Read the music and recording credits."

func jazz_preferences() -> void:
	sheet("jazz_preferences","JAZZ PERFORMANCE PRESET",audio_preferences)
	var index := clampi(int(settings.values.jazz_preset),0,JazzPresets.NAMES.size()-1)
	var details := words(JazzPresets.description(index),Rect2(140,221,675,167),20)
	var preview := JazzPreview.new()
	ui.add_child(preview)
	choice(JazzPresets.NAMES,Rect2(140,150,675,43),index,func(selected):
		preview.stop()
		change("jazz_preset",selected)
		details.text = JazzPresets.description(selected))
	action("PREVIEW",Rect2(140,413,180,39),func(): preview.play_preset(int(settings.values.jazz_preset)))
	action("STOP",Rect2(340,413,130,39),preview.stop)
	words("Preview uses your current Effects volume.",Rect2(140,466,675,35),17)

func table_preferences() -> void:
	sheet("table_preferences","TABLE PLAY",settings_page.bind("TABLE PLAY"))
	set_option("Dealing pace","brisk_play",["Standard","Brisk"],156,true)
	set_option("Card indices","large_indices",["Original faces","Large rank and suit"],225,true)
	set_option("Table comments","table_comments",["Off","On"],283,true).tooltip_text = "Show seated opponents’ greetings, reactions and closing remarks."
	set_option("Show AI labels","show_ai_labels",["Off","On"],339,true).tooltip_text = "Mark computer-controlled seats in Quick Play."
	words("Brisk shortens deals and routine plays. Scoring moments keep their time.",Rect2(140,392,640,65),19)
	words("Large indices mark a build with B and its owner with YOU or a seat number. The dealer counts seats starting with you as player one.",Rect2(140,453,640,90),19)

func controller_guide() -> void:
	sheet("controller_guide","CONTROLS",settings_page.bind("CONTROLS"))
	var family: String = get_node("/root/Gamepad").hud.family
	var labels: Array = {"xbox":["A","B","X","Y","LB / RB","Menu"],"ps":["Cross","Circle","Square","Triangle","L1 / R1","Options"],"generic":["South","East","West","North","Shoulders","Start"]}[family]
	var lines := [
		["D-pad / left stick","Move the gold focus outline."],
		[labels[0],"Choose a hand card, then toggle each table card."],
		[labels[3],"Jump between your hand, the felt and legal plays."],
		[labels[4],"Reach every enabled control, including offscreen choices."],
		[labels[2],"Read the focused card, tooltip or room details."],
		["Right stick","Scroll text and lists."],
		[labels[1]+" / "+labels[5],"Go back or pause the table."],
	]
	for i in lines.size():
		words(lines[i][0],Rect2(140,188+i*39,188,37),18,GOLD)
		words(lines[i][1],Rect2(326,188+i*39,483,37),17)
	var pad := get_node("/root/Gamepad")
	words("Controller icons",Rect2(140,114,220,35),18)
	choice(["Automatic","Xbox","PlayStation","Generic"],Rect2(368,114,193,35),pad.prompt_style(),pad.set_style)
	if pad.active or not Input.get_connected_joypads().is_empty():
		action("Bind buttons",Rect2(595,114,181,35),pad.start_binding).tooltip_text = "Assign actions to your controller."
	var active_game: CassinoCampaign = paused_table.game if is_instance_valid(paused_table) else home.game if apartment_paused else null
	var keyboard := "Keyboard · Esc goes back or pauses."
	if active_game and not Game.Ladder.active(active_game) and not active_game.is_classic():
		keyboard += " J opens the Journal."
	words("Mouse · Click or drag to select cards.\n"+keyboard,Rect2(140,469,680,66),17)

func audio_credits() -> void:
	page("credits", "jazz", .76)
	ui.set_meta("menu_back",audio_preferences)
	block(Rect2(100, 41, 760, 519), DARK, GOLD)
	words("MUSIC & SOUND", Rect2(128, 56, 530, 50), 31, GOLD)
	action("BACK", Rect2(732, 63, 98, 36), audio_preferences)
	action("ENGINE & FONT LICENCES",Rect2(585,520,245,31),third_party_licences).tooltip_text = "Read the licences for the engine and the game typefaces."
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(135, 125)
	scroll.size = Vector2(690, 382)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	ui.add_child(scroll)
	var credits := Label.new()
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.text = "\n\n".join(JSON.parse_string(FileAccess.get_file_as_string("res://data/audio_credits.json")))
	scroll.add_child(credits)

func third_party_licences(selected := 0) -> void:
	sheet("third_party_licences","ENGINE & FONT LICENCES",audio_credits)
	var documents := [
		"Godot Engine",
		"Godot third-party components",
		"Cassino Pixel / Pixelify Sans",
		"DejaVu fonts",
	]
	var selector := choice(documents,Rect2(136,117,688,41),selected,third_party_licences)
	selector.accessibility_name = "Choose a licence"
	selector.grab_focus()
	var paths := ["","res://assets/Godot-COPYRIGHT.txt","res://assets/art/PixelifySans-OFL.txt","res://assets/art/DejaVu-LICENSE.txt"]
	var body := Label.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size",Settings.reading_size(18))
	body.text = Engine.get_license_text() if selected == 0 else FileAccess.get_file_as_string(paths[selected])
	var scroll := ScrollContainer.new()
	scroll.name = "LicenceText"
	scroll.position = Vector2(136,175)
	scroll.size = Vector2(688,350)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.accessibility_name = documents[selected]
	ui.add_child(scroll)
	scroll.add_child(body)

func set_option(title: String, key: String, options: Array, y: int, boolean := false) -> OptionButton:
	words(title, Rect2(140, y, 245, 34))
	var option := choice(options, Rect2(387, y, 328, 34), int(settings.values[key]),
		func(index): change(key, bool(index) if boolean else index))
	option.accessibility_name = title
	option.tooltip_text = "Change %s in your saved settings." % title.to_lower()
	return option

func slider(title: String, key: String, y: int) -> void:
	words(title, Rect2(140, y, 245, 31))
	var control := HSlider.new()
	control.tooltip_text = "Adjust %s volume from silent to full." % title.to_lower()
	control.position = Vector2(387, y + 6)
	control.size = Vector2(270, 25)
	control.max_value = 100
	control.step = 1
	control.value = settings.values[key]
	ui.add_child(control)
	var amount := words(str(settings.values[key]) + "%", Rect2(674, y, 80, 31))
	control.value_changed.connect(func(value):
		change(key, int(value))
		amount.text = str(int(value)) + "%")

func change(key: String, value: Variant) -> void:
	if key == "slot" and settings.values.slot != value: awards.reset()
	settings.values[key] = value
	if key in ["music", "effects"]:
		settings.values[key + "_muted"] = false
	settings.store()
	if key == "table_comments" and is_instance_valid(paused_table):
		paused_table.apply_table_settings()
	if key == "effects":
		settings.apply_score_volume()
	if key == "master":
		settings.apply_master()
	if key == "club_acoustics":
		settings.apply_club_acoustics()
	if key == "weather_sounds":
		settings.apply_weather()
	if key in ["fullscreen", "resolution", "vsync"]:
		settings.apply(get_window())
	if key == "motion" and is_instance_valid(paused_table):
		paused_table.game.profile.reduced_fx = false
	if key == "motion" and is_instance_valid(background) and background.visible and current == "display_preferences":
		Stage.animate_room(background, "jazz", settings.values.motion)
	if key == "graphics":
		texture_filter = settings.texture_filter()
	if key == "music":
		play_music()

func rules_page(index: int, topic := 0, back := Callable()) -> void:
	sheet("rules", "CASSINO RULES", back)
	for i in range(RULES.size() + 1):
		var tab := action(RULES[i][0] if i < RULES.size() else "Strategy", Rect2(139, 118 + 49 * i, 223, 39), func(): rules_page(i, 0, back))
		tab.disabled = i == index
	if index == RULES.size():
		var lesson: Array = Strategy.GUIDE[topic]
		words(lesson[0], Rect2(386, 122, 416, 51), 28, GOLD)
		rule_copy(lesson[1], Rect2(386, 179, 423, 250))
		var prior := action("PREVIOUS", Rect2(386, 441, 132, 36), func(): rules_page(index, topic - 1, back))
		prior.disabled = topic == 0
		words("%d / %d" % [topic + 1, Strategy.GUIDE.size()], Rect2(536, 441, 106, 36), 18, GOLD, true)
		var next := action("NEXT", Rect2(666, 441, 136, 36), func(): rules_page(index, topic + 1, back))
		next.disabled = topic == Strategy.GUIDE.size() - 1
		return
	words(RULES[index][0], Rect2(386, 122, 416, 51), 28, GOLD)
	rule_copy(RULES[index][1], Rect2(386, 179, 423, 345))

func rule_copy(copy: String, area: Rect2) -> void:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ui.add_child(scroll)
	var prose := Label.new()
	prose.text = copy
	prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose.add_theme_font_size_override("font_size", 20)
	scroll.add_child(prose)

func house_page() -> void:
	sheet("house","HOUSE RULES",settings_page.bind("HOUSE RULES"))
	words("Defaults for the Classic preset in new quick matches and tournaments.",Rect2(140,108,670,58),18)
	set_option("Court cards", "courts", Rules.COURTS, 176)
	set_option("Building", "builds", ["Off", "On"], 231, true)
	set_option("Sweep points", "sweeps", ["Off", "On"], 286, true)
	set_option("Final capture sweep", "final_sweep", ["Excluded", "Allowed"], 341, true)
	set_option("Four-player teams", "partners", ["Singles", "Opposite-seat partners"], 396, true)
	action("READ THE RULES", Rect2(140, 467, 226, 42), func(): rules_page(6, 0, house_page))

func tutorial_menu() -> void:
	sheet("tutorial", "HOW TO PLAY", main_menu.bind("HOW TO PLAY"))
	action("RULEBOOK", Rect2(559, 61, 170, 34), rules_page.bind(0, 0, tutorial_menu)).tooltip_text = "Read the rules, variants and strategy guide."
	action("GUIDED PRACTICE DEAL", Rect2(107, 112, 745, 43), tutorial)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(107,168)
	scroll.size = Vector2(745,339)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	ui.add_child(scroll)
	var lessons := VBoxContainer.new()
	lessons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lessons.add_theme_constant_override("separation",12)
	scroll.add_child(lessons)
	for i in range(TutorialPlays.LESSONS.size()):
		var lesson: Array = TutorialPlays.LESSONS[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",18)
		lessons.add_child(row)
		var start := action(lesson[0].to_upper(),Rect2(0,0,267,45),func():
			var drill := TutorialPlays.new(i)
			launch(drill.game, drill))
		start.reparent(row)
		start.custom_minimum_size = Vector2(267,45)
		start.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		start.tooltip_text = lesson[1]
		var description := Label.new()
		description.text = lesson[1]
		description.add_theme_font_size_override("font_size",FrontSettings.reading_size(16))
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(description)

func tutorial() -> void:
	var game := slot_game(settings.values.slot)
	game.open_classic(1, false, true, {}, false, 21, "", true)
	game.start_table()
	launch(game)

func player_portrait_preview(texture: Texture2D, area: Rect2, accent: int) -> TextureRect:
	var frame := HUD.plate(ui,area.grow(3),Color("#111827"),Settings.accent_colour(accent),2)
	frame.name = "PlayerPortraitFrame"
	var preview := picture(texture,area)
	preview.name = "PlayerPortraitPreview"
	return preview

func player_portrait_picker(book: RefCounted, area: Rect2, columns: int, selected: int, pick: Callable) -> void:
	var group := ButtonGroup.new()
	for index in Game.Backstories.AVATARS.size():
		var square := Rect2(area.position + Vector2(index % columns, floori(float(index) / columns)) * (area.size.x + 8), area.size)
		var tile := action("",square,pick.bind(index))
		tile.name = "PlayerPortrait%d" % index
		tile.toggle_mode = true
		tile.button_group = group
		tile.set_pressed_no_signal(index == selected)
		tile.accessibility_name = Game.Backstories.AVATARS[index]
		tile.tooltip_text = Game.Backstories.AVATARS[index]
		picture(book.portrait({"registry_portrait":index}),square.grow(-4))

func player_accent_picker(area: Rect2, selected: int, on_selected := Callable()) -> OptionButton:
	var option := choice(Settings.ACCENTS.map(func(entry): return entry[0]),area,selected,func(index):
		var frame: Panel = ui.get_node("PlayerPortraitFrame")
		frame.add_theme_stylebox_override("panel",HUD.frame(Color("#111827"),Settings.accent_colour(index),2))
		if on_selected.is_valid(): on_selected.call(index))
	option.name = "PlayerAccent"
	option.accessibility_name = "Hand accent"
	option.tooltip_text = "Choose the colour framing your portrait at the table."
	for index in Settings.ACCENTS.size():
		var swatch := Image.create_empty(14,14,false,Image.FORMAT_RGBA8)
		swatch.fill(Settings.accent_colour(index))
		option.set_item_icon(index,ImageTexture.create_from_image(swatch))
	return option

func player_page(back := Callable()) -> void:
	var leave := back if back.is_valid() else settings_page.bind("QUICK PLAYER")
	sheet("player","QUICK PLAYER",leave)
	words("Used for new quick matches and tournaments.",Rect2(140,105,660,35),18)
	words("Name", Rect2(140, 148, 110, 39))
	var name_field := LineEdit.new()
	name_field.name = "PlayerName"
	name_field.accessibility_name = "Player name"
	name_field.tooltip_text = "Enter the name shown at your seat and in broadcasts."
	name_field.position = Vector2(284, 149)
	name_field.size = Vector2(287, 38)
	name_field.max_length = 20
	name_field.text = settings.values.player_name
	ui.add_child(name_field)
	words("Hand accent",Rect2(140,199,140,39))
	var accent := player_accent_picker(Rect2(284,199,287,38),settings.values.accent)
	words("Portrait",Rect2(140,250,195,30))
	var book := Game.Backstories.new()
	var picked := [clampi(int(settings.values.quick_portrait),0,Game.Backstories.AVATARS.size()-1)]
	var preview := player_portrait_preview(book.portrait({"registry_portrait":picked[0]}),
		Rect2(Vector2(639,218),CharacterArt.REGISTRATION_PORTRAIT_SIZE),accent.selected)
	var caption := words(Game.Backstories.AVATARS[picked[0]],Rect2(601,357,205,32),16,INK,true)
	player_portrait_picker(book,Rect2(140,291,62,62),6,picked[0],func(index):
		picked[0] = index
		preview.texture = book.portrait({"registry_portrait":index})
		caption.text = Game.Backstories.AVATARS[index])
	action("SAVE PLAYER", Rect2(140, 474, 213, 47), func():
		var cleaned := name_field.text.strip_edges()
		settings.values.accent = accent.selected
		settings.values.quick_portrait = picked[0]
		change("player_name", cleaned if not cleaned.is_empty() else "You")
		leave.call())

func decks_page(return_to := Callable()) -> void:
	sheet("decks", "DECK COLLECTION", return_to if return_to.is_valid() else collection_menu)
	var game := current_ladder_game()
	var career := game.persona_name() if Game.Ladder.active(game) else "New career"
	var fixed := Game.Ladder.fixed_deck(game) if Game.Ladder.active(game) else ""
	var guidance := "Win venue titles to unlock more decks." if fixed.is_empty() else "One deck per challenge career."
	words("%s · %s" % [career,guidance],Rect2(134, 105, 694, 36),17)
	var decks := Game.Ladder.deck_catalogue(game)
	for i in decks.size():
		var deck: Dictionary = decks[i]
		@warning_ignore("integer_division")
		var area := Rect2(140 + (i % 2) * 345, 149 + (i / 2) * 65, 325, 61)
		block(area, Color("#32223b"), GOLD)
		var unlocked := Game.Ladder.profile_deck_unlocked(game,deck.id)
		var detail := "Available" if unlocked else Game.Ladder.unlock_description(game,deck.id)
		if not fixed.is_empty(): detail = "Fixed challenge deck" if unlocked else "Separate challenge"
		var back := playing_cards.back(deck.id)
		var queen := playing_cards.face(deck.id, {"rank": 12, "suit": "♥"})
		for sample in [back, queen]:
			var offset := Vector2(8, 5) if sample == back else Vector2(31, 10)
			picture(sample, Rect2(area.position + offset, Vector2(32, 45))).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		var title_area := Rect2(area.position + Vector2(71,4),Vector2(230,28))
		if unlocked:
			var preview := action(deck.name,Rect2(title_area.position,Vector2(134,28)),deck_sample.bind(deck.id,return_to))
			preview.tooltip_text = "Inspect the artwork and learn how this deck plays."
		else:
			words("Unknown deck" if deck.id == "secret" else deck.name,title_area,16,HUD.QUIET_INK)
		HUD.fit_label(words(detail, Rect2(area.position + Vector2(71, 30), Vector2(243, 24)), 15, GOLD))

func deck_sample(id: String, return_to := Callable()) -> void:
	var game := current_ladder_game()
	if not Game.Ladder.profile_deck_unlocked(game,id) and not game.unlocked(id):
		decks_page(return_to)
		return
	var deck := game.color(id)
	var sample: Array = Game.Variety.PLAYBOOK[deck.id]
	sheet("deck_sample",deck.name + " deck",decks_page.bind(return_to))
	words(sample[0],Rect2(139,120,245,38),25,GOLD)
	picture(playing_cards.back(deck.id),Rect2(139,179,149,205))
	picture(playing_cards.face(deck.id,{"rank":12,"suit":"♥"}),Rect2(211,226,149,205))
	words(deck.plan,Rect2(392,120,409,68),25,GOLD)
	var deck_rule: Array = Game.DeckTrait.TRAITS[deck.id]
	words(deck_rule[0],Rect2(392,197,409,30),21,GOLD)
	words(deck_rule[1],Rect2(392,230,409,90),18)
	var goal: Array = Game.Variety.AGENDAS[deck.id]
	words(goal[0],Rect2(392,328,409,35),21,GOLD)
	words(goal[1] % goal[2],Rect2(392,364,409,56),18)
	words(sample[1],Rect2(139,428,690,51),17)
	var signature: Dictionary = Game.Items.SIGNATURES[deck.id]
	words("After table four · " + signature.name,Rect2(139,481,690,26),18,GOLD)
	words(signature.text,Rect2(139,508,690,46),16)

func scores_page() -> void:
	sheet("scores", "HIGHSCORES", collection_menu)
	action("TABLE RECORDS", Rect2(543, 61, 186, 34), table_scores_page)
	var quick := slot_game(settings.values.slot)
	if not completed_quick_modes(quick).is_empty():
		action("QUICK RESULTS",Rect2(350,61,178,34),quick_results_page)
	var records := []
	for slot in range(1,4):
		var game := ladder_game(slot)
		if not Game.Ladder.active(game): continue
		for result: Dictionary in Game.Ladder.book(game).results:
			if result.score > 0:
				records.append({"score":result.score,"label":"%s · %s" % [game.persona_name(),result.label]})
	records.sort_custom(func(a, b): return a.score > b.score)
	if records.is_empty():
		words("Complete a campaign table to post your first score.", Rect2(137, 142, 655, 58))
	for i in range(mini(8, records.size())):
		words("%d.  %s" % [i + 1, records[i].label], Rect2(139, 131 + i * 41, 460, 37))
		words(str(records[i].score), Rect2(669, 131 + i * 41, 138, 37), 20, GOLD)
	var record: Dictionary = quick.profile.get("tournament_record", {})
	words("%s tournament · %d wins · Best %d" % [career_slot_title(settings.values.slot),
		record.get("wins", 0), record.get("best", 0)], Rect2(139, 480, 662, 55), 20, GOLD)

func completed_quick_modes(game: CassinoCampaign) -> Array:
	return ["classic","tournament"].filter(func(mode): return game.can_resume_custom(mode) and not game.unfinished_custom(mode))

func quick_results_page() -> void:
	sheet("quick_results","QUICK RESULTS",scores_page)
	var game := slot_game(settings.values.slot)
	var modes := completed_quick_modes(game)
	for i in modes.size():
		var mode: String = modes[i]
		var y := 133+132*i
		var result := action("LAST QUICK MATCH" if mode == "classic" else "LAST QUICK TOURNAMENT",Rect2(140,y,680,43),resume_quick.bind(game,mode,true))
		words(quick_save_description(game.profile[mode]),Rect2(145,y+46,670,65),18)
		if i == 0: result.grab_focus()

func table_scores_page(selected := "cellar") -> void:
	sheet("table_scores", "TABLE RECORDS", scores_page)
	action("CAREER SCORES", Rect2(543, 61, 186, 34), scores_page)
	var source := slot_game(settings.values.slot)
	var picker := OptionButton.new()
	picker.position = Vector2(139, 112)
	picker.size = Vector2(470, 37)
	for chapter in source.content.chapters:
		for room in chapter.venues:
			picker.add_item(room.name)
			var index := picker.item_count - 1
			picker.set_item_metadata(index, room.id)
			if room.id == selected:
				picker.select(index)
	picker.item_selected.connect(func(index): table_scores_page(picker.get_item_metadata(index)))
	ui.add_child(picker)
	var entries := []
	for slot: int in career_slots():
		if slot == 3: continue
		var game := slot_game(slot)
		var runs: Dictionary = game.personas.account(game.profile).runs.duplicate()
		runs[game.persona_id()] = {"colors": game.profile.colors}
		for actor in runs:
			var name: String = game.profile.get("player_name", "You") if actor.is_empty() else game.backstories.content.cast[actor].name
			for deck in game.colors():
				var record: Dictionary = runs[actor].colors.get(deck.id, {}).get("table_records", {}).get(selected, {})
				if not record.is_empty():
					entries.append({"score": record.score, "place": record.place, "cleared": record.cleared,
						"label": "%s · %s · %s" % [name, deck.name, career_slot_title(slot)]})
	entries.sort_custom(func(a, b): return a.score > b.score)
	if entries.is_empty():
		words("Finish a deal here to post a table record.", Rect2(139, 171, 670, 48))
	for index in range(mini(9, entries.size())):
		var row: Dictionary = entries[index]
		var y := 162 + index * 39
		words(row.label, Rect2(139, y, 445, 35), 18)
		words("#%d%s" % [row.place, " · Cleared" if row.cleared else ""], Rect2(585, y, 118, 35), 14)
		words(str(row.score), Rect2(706, y, 111, 35), 19, GOLD)
