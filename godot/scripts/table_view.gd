extends Control

signal travel_between_tables(route: Dictionary, outbound: bool, arrived: Callable)
signal pause_page_requested(page: String)
signal return_to_front

const DialogueTopics = preload("res://scripts/dialogue_topics.gd")
const Journeys = preload("res://scripts/journeys.gd")
const Narrative = preload("res://scripts/campaign_story.gd")
const Rumours = preload("res://scripts/rumours.gd")
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const Loot = preload("res://scripts/collectibles.gd")
const LootView = preload("res://scripts/loot_view.gd")
const VenueSpectator = preload("res://scripts/venue_spectator.gd")
const Stage = preload("res://scripts/stage_layout.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const DrinkCards = preload("res://scripts/drink_cards.gd")
const PlayerSheet = preload("res://scripts/campaign_player_sheet.gd")
const TutorialPlays = preload("res://scripts/tutorial_plays.gd")
const ScoreStudy = preload("res://scripts/score_puzzle.gd")
const Rules = preload("res://scripts/rules.gd")
const Game = preload("res://scripts/campaign.gd")
const AI = preload("res://scripts/opponent.gd")
const Burst = preload("res://scripts/score_burst.gd")
const Memory = preload("res://scripts/rival_memory.gd")
const Bosses = preload("res://scripts/boss_decks.gd")
const Visitors = preload("res://scripts/bar_visitors.gd")
const CharacterSprites = preload("res://scripts/character_art.gd")
const BOSS_FRAME_ART := "res://assets/art/boss_frames/"
const Art = preload("res://scripts/generated_art.gd")
const CriticalDecision = preload("res://scripts/critical_decision.gd")
const PIXEL = preload("res://assets/art/CassinoPixel.ttf")
const DeckArt = preload("res://scripts/playing_card_art.gd")
const CardSelection = preload("res://scripts/table_card_selection.gd")
const TableAppearance = preload("res://scripts/table_appearance.gd")
const Furniture = preload("res://scripts/table_furniture.gd")
enum CardFoil { IMPRINT, WILD, BOSS, ITEM, CHARM, BUILD, SWEEP, STREAK, PURSE, SUITS }
const BOSS_FOIL := Color("#d857a7")
const WILD_FOIL := Color("#65e3da")
const ITEM_FOIL := Color("#ffd177")
const SCORING_INK := Color("#ffdc9a")
const TABLE_AREA := Rect2(172, 202, 564, 164)
const INK = Color("#f9e5bb")
const GOLD = Color("#f4b977")
const DARK = Color("#221c32")
const SHADE = Color("#181627")
const LINE = Color("#69506b")
const CARD_SIZE = Vector2(47, 63)
const STOCK_SIZE := Vector2(31, 42)
const STOCK_BADGE_SIZE := Vector2(44, 24)
const STOCK_CLEARANCE := 15.0
const HEADER_BAND_HEIGHT := 54
const FOOTER_BAND_HEIGHT := 66
const FOOTER_FRAME := Rect2(12,538,936,56)
const HAND_TRAY := Rect2(293, 374, 374, 101)
const PLAY_ACTION_GAP := 7
const PLAY_ACTION_Y := HAND_TRAY.end.y + PLAY_ACTION_GAP
const PLAY_ACTION_HEIGHT := 31
const SIDE_ACTION_INSET := 24
const SIDE_ACTION_WIDTH := 119
const DRINKS_ACTION := Rect2(SIDE_ACTION_INSET, PLAY_ACTION_Y, SIDE_ACTION_WIDTH, PLAY_ACTION_HEIGHT)
const SIGNATURE_ACTION := Rect2(Stage.SIZE.x - SIDE_ACTION_INSET - SIDE_ACTION_WIDTH, PLAY_ACTION_Y, SIDE_ACTION_WIDTH, PLAY_ACTION_HEIGHT)
const PLACE_COLOURS := [Color("#ffd66b"),Color("#cdd5df"),Color("#d48f62"),Color("#b0a5ad")]
const PLACE_NAMES := ["1st", "2nd", "3rd", "4th"]

class PileHover extends Control:
	var focus_tip: Control

	func _ready() -> void:
		focus_mode = Control.FOCUS_ALL
		set_meta("pad_inspect",true)
		focus_entered.connect(show_score)
		focus_exited.connect(hide_score)

	func show_score() -> void:
		hide_score()
		focus_tip = _make_custom_tooltip(tooltip_text)
		add_child(focus_tip)
		focus_tip.reset_size()
		position_score()
		if not get_viewport().size_changed.is_connected(position_score):
			get_viewport().size_changed.connect(position_score)
		focus_tip.z_index = 20

	func position_score() -> void:
		if not is_instance_valid(focus_tip): return
		var rect := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
		rect = rect.grow(-6)
		var target := Vector2((size.x-focus_tip.size.x)/2,-focus_tip.size.y-3)
		if target.y < rect.position.y: target.y = size.y+3
		focus_tip.position = target.clamp(rect.position,(rect.end-focus_tip.size).max(rect.position))

	func hide_score() -> void:
		if is_instance_valid(focus_tip):
			focus_tip.hide()
			focus_tip.queue_free()
			focus_tip = null

	var points_text: String
	var place_text: String
	var place_colour: Color
	var tooltip_style: StyleBox

	func _make_custom_tooltip(_copy: String) -> Object:
		var tooltip := PanelContainer.new()
		tooltip.add_theme_stylebox_override("panel", tooltip_style)
		tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rows := VBoxContainer.new()
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip.add_child(rows)
		for copy in [points_text, place_text]:
			var line := Label.new()
			line.text = copy
			line.add_theme_font_override("font", PIXEL)
			line.add_theme_font_size_override("font_size", 15)
			line.add_theme_color_override("font_color", place_colour if copy == place_text else INK)
			rows.add_child(line)
		return tooltip

const InspectableCard = preload("res://scripts/table_card_button.gd")
const TableFoley = preload("res://scripts/table_foley.gd")

var film := preload("res://scripts/campaign_film.gd").new()
var game: CassinoCampaign:
	get:
		# Front supplies an existing career. Standalone tables create their own.
		if game == null: game = Game.new()
		return game
var front_settings: FrontSettings
var show_coach := true
var generated_art := Art.new()
var character_art := CharacterSprites.new(generated_art)
var card_art := DeckArt.new()
const TableReactions = preload("res://scripts/table_reactions.gd")
var reactions := TableReactions.new()
var seated_players: Array
var entered_from_rail := false
var remarks := {}
var waiting_remarks: Array[Dictionary] = []
var speech_anchors := {}
var speech_generation := 0
var back_art: Texture2D
var back_festival := ""
var back_deck := ""
var board: Control
var background: TextureRect
var styled_deck := "-"
var case_section := "Tables"
var dossier_actor := "Nell"
var flight: Control
const Tracker = preload("res://scripts/tracked_objective.gd")
var tracked_step := {}
var refresh_tracker := true
var tracked_result_visible := false
var overlay: Control
var modal_shade: ColorRect
var music: AudioStreamPlayer
var effects: AudioStreamPlayer
const ScoreDirector = preload("res://scripts/score_director.gd")
var score_director := ScoreDirector.new()
var score_music_duck := 0.0
var score_duck_release: Tween
const ScoreHarmony = preload("res://scripts/score_harmony.gd")
var score_groups := {}
var bar_audio: AudioStreamPlayer
var tide_audio: AudioStreamPlayer
var tide_light: Tween
var room_weather := preload("res://scripts/room_weather.gd").new()
const FOOTER_Y := 559
const FOOTER_HEIGHT := 31
var collection_view: Control
var stock_position: Vector2
var music_on := true
var effects_on := true
var venue_audio := ""
var spectator: VenueSpectator
var campaign_floor_actor := ""
var suspended_table_page := {}
var paused_track := ""
var paused_position := 0.0
var locked := false
var pause_after_play := false
var practice_drill := -1
var puzzle: RefCounted
var puzzle_card := {}
var puzzle_selection := []
var playing: Dictionary = {}
var selected: Array = []
var card_positions := {}
var seat_positions := {}
var pile_positions := {}
var card_views := {}
var hand_views := {}
var hand_labels := {}
# Delivery belongs to the table presentation. The rules already hold the next packet.
var undealt := {}
var save_error := false
var after_forfeit := ""
var seen_drink_match := -1
var seen_drink_arrivals := 0
var ladder_aftermath_seen := false
var drink_group := "All types"
var voucher_menu := false

func _ready() -> void:
	texture_filter = front_settings.texture_filter() if front_settings else CanvasItem.TEXTURE_FILTER_NEAREST

	theme = HUD.skin()
	music = AudioStreamPlayer.new()
	effects = AudioStreamPlayer.new()
	ScoreDirector.Acoustics.prepare()
	score_director.output = play_score_group
	score_director.seek_output = play_score_group
	score_director.hush = stop_score_performance
	score_director.duck = duck_table_music
	score_director.harmony = func(offset: float):
		if not music.playing or not music.stream: return 0 if not music_on else -1
		var track := music.stream.resource_path
		var bass := ScoreHarmony.pitch_class(track,music.get_playback_position()+offset)
		return bass if bass >= 0 else ScoreHarmony.tonal_centre(track)
	for group: String in ScoreDirector.ACOUSTIC_LIMITS:
		var player := AudioStreamPlayer.new()
		player.bus = group
		var mix := AudioStreamPolyphonic.new()
		mix.polyphony = int(ScoreDirector.ACOUSTIC_LIMITS[group])
		player.stream = mix
		add_child(player)
		score_groups[group] = player
	bar_audio = AudioStreamPlayer.new()
	bar_audio.volume_db = -8
	music.volume_db = -9
	# Room audio and moves have independent switches.
	add_child(music)
	add_child(effects)
	add_child(bar_audio)
	add_child(room_weather)
	visibility_changed.connect(func():
		if not is_visible_in_tree():
			room_weather.quiet()
			if is_instance_valid(tide_audio): tide_audio.stop()
		elif is_instance_valid(background): mix_room_weather())
	background = Stage.backdrop(self)
	add_hud_band(false)
	add_hud_band(true)
	board = Control.new()
	add_child(board)
	Stage.center(board)
	resized.connect(layout_edge_controls)
	flight = Control.new()
	flight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flight)
	Stage.center(flight)
	if game.state.is_empty():
		game.load_profile()
		if game.profile.get("mode", "") in ["classic", "tournament"]:
			game.open_classic(1, false, false, {}, game.profile.mode == "tournament")
		else:
			game.open_color(game.profile.active, false)
		if game.state.is_empty():
			game.open_color("red", false)
	apply_table_settings()
	if practice_drill >= 0:
		show_drill()
		return
	if game.state.get("left_match",false): game.forfeit_match()
	save_state()
	if not game.state.get("awaiting_seat",false) and game.state.result.is_empty() and game.state.last.is_empty():
		prepare_packet(true)
	render()
	if game.state.has("film_resume"):
		story_overlay()
		draw_film()
		return
	if game.state.get("awaiting_seat",false):
		if film.arrival(game) == "ninth_opening":
			begin_film("ninth_opening","venue_floor")
		return
	if game.state.result.is_empty() and game.state.last.is_empty():
		animate_deal(true)
	else:
		finish_presentation()

func table_comments_enabled() -> bool:
	return front_settings == null or front_settings.values.table_comments

func apply_table_settings() -> void:
	if not front_settings: return
	if not table_comments_enabled():
		speech_generation += 1
		waiting_remarks.clear()
		remarks.clear()
		if is_instance_valid(board):
			for child in board.get_children():
				if child.has_meta("seat_speech"):
					board.remove_child(child)
					child.queue_free()
	texture_filter = front_settings.texture_filter()
	music.volume_db = front_settings.music_db()+score_music_duck
	effects.volume_db = front_settings.effects_db()
	front_settings.apply_score_volume()
	front_settings.apply_club_acoustics()
	if front_settings.values.jazz_preset > 0: ScoreDirector.Acoustics.warm_notes()
	bar_audio.volume_db = effects.volume_db - 8
	music_on = front_settings.values.music > 0 and not front_settings.values.music_muted
	effects_on = front_settings.values.effects > 0 and not front_settings.values.effects_muted
	for player: AudioStreamPlayer in score_groups.values():
		if not effects_on: player.stop()

func _unhandled_input(event: InputEvent) -> void:
	var journal_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J
	if is_instance_valid(overlay) and overlay.has_node("CampaignJournal") and (journal_key or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if journal_key: overlay.get_node("CampaignJournal").leave.call()
		else: overlay.get_node("CampaignJournal").go_back()
		return
	if journal_key and game.story_available() and not locked and not is_instance_valid(overlay):
		get_viewport().set_input_as_handled()
		story_overlay()
		draw_campaign_journal(close_collection)
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(overlay) and overlay.get_meta("ladder_aftermath",false):
			draw_ladder_result()
			return
		if is_instance_valid(overlay) and overlay.has_node("CampaignPlayerSheet"):
			overlay.get_node("CampaignPlayerSheet").leave.call()
			return
		if is_instance_valid(overlay) and overlay.get_meta("opening_cut",false):
			open_pause()
			return
		if preload("res://scripts/dialogue_layout.gd").awaiting_answer(overlay):
			return
		if is_instance_valid(overlay) and overlay.has_node("ScorePuzzlePanel"):
			overlay.get_node("ScorePuzzlePanel").go_back()
			return
		var topics = overlay.find_child("StaffTopics",true,false) if is_instance_valid(overlay) else null
		if topics and topics.back(): return
		if is_instance_valid(overlay) and overlay.has_node("WitnessStatement"):
			overlay.get_node("WitnessStatement").back.call()
			return
		if is_instance_valid(overlay) and overlay.has_meta("score_slip_ticket"):
			if overlay.get_meta("last_result_review",false): show_last_public_result()
			elif overlay.get_meta("score_slip_ticket"): show_qualifier_ticket()
			else: draw_score_tally()
			return
		if is_instance_valid(overlay) and overlay.has_meta("career_result_back"):
			overlay.get_meta("career_result_back").call()
			return
		if is_instance_valid(overlay) and overlay.has_meta("series_back"):
			overlay.get_meta("series_back").call()
			return
		if is_instance_valid(overlay) and overlay.has_meta("tournament_tab"):
			match str(overlay.get_meta("tournament_tab")):
				"standings": leave_table()
				"deals": show_custom_match_summary()
				"final_deal": show_match_deals()
				"result_tally": show_custom_match_summary()
			return
		if is_instance_valid(overlay) and overlay.get_meta("hearing_checklist",false):
			show_inquiry()
			return
		if is_instance_valid(overlay) and (game.state.has("film_resume") or not suspended_table_page.is_empty()):
			if overlay.get_meta("pause_confirmation",false): draw_pause()
			elif overlay.get_meta("pause_music",false): resume_table_pause()
			else: open_pause()
			return
		if is_instance_valid(overlay) and overlay.has_meta("joker_review") and not overlay.has_meta("joker_filed"):
			var award: Array = overlay.get_meta("joker_review")
			draw_joker_award(award[0],award[1])
			return
		if is_instance_valid(overlay) and (overlay.get_meta("title_notice",false) or overlay.get_meta("deck_change",false) or overlay.get_meta("variant_lesson",false) or overlay.get_meta("lantern_raid",false)):
			return
		if is_instance_valid(collection_view):
			collection_view.go_back()
			return
		if is_instance_valid(overlay) and overlay.has_meta("rumour_back"):
			var back: Callable = overlay.get_meta("rumour_back")
			overlay.remove_meta("rumour_back")
			back.call()
			return
		if is_instance_valid(overlay) and overlay.has_meta("drinks_back"):
			close_drink_list()
			return
		if is_instance_valid(overlay) and overlay.get_meta("pause_confirmation", false):
			draw_pause()
		elif is_instance_valid(overlay) and overlay.get_meta("leave_confirmation", false):
			draw_table_menu()
		elif practice_drill >= 0:
			leave_table()
		elif is_instance_valid(overlay):
			for child in overlay.find_children("*","Button",true,false):
				if child.has_meta("back_action") and child.is_visible_in_tree() and not child.disabled:
					child.pressed.emit()
					return
			if overlay.get_meta("opening_brief", false) and (game.first_stake_available() or not game.house_introduction().is_empty()):
				draw_table_briefing()
			elif overlay.get_meta("opening_brief",false) and game.Evenings.variant(game.state) == "Royal" and not game.apartment().get("learned_variants",{}).has("Royal"):
				close_collection(true)
			else:
				close_collection()
		else:
			open_pause()

func open_pause() -> void:
	if preload("res://scripts/dialogue_layout.gd").awaiting_answer(overlay): return
	if is_instance_valid(overlay):
		if overlay.get_meta("pause_music",false): return
		var focus := get_viewport().gui_get_focus_owner()
		suspended_table_page = {"overlay":overlay,"shade":modal_shade,"collection":collection_view,"focus":weakref(focus) if focus else null}
		overlay.process_mode = Node.PROCESS_MODE_DISABLED
		overlay.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		overlay.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		story_overlay()
		modal_shade.color = Color("#10101bb8")
		paused_track = venue_audio
		paused_position = music.get_playback_position()
		overlay.set_meta("pause_music",true)
		update_soundtrack()
		draw_pause()
		return
	if game.state.has("victory_reward"): return
	if locked:
		pause_after_play = true
		return
	story_overlay()
	paused_track = venue_audio
	paused_position = music.get_playback_position()
	overlay.set_meta("pause_music", true)
	update_soundtrack()
	draw_pause()

func familiar_chest_receipt() -> String:
	var reward: Dictionary = game.state.get("victory_reward",{})
	if not reward.get("familiar",false) or game.state.get("standings",[]).is_empty(): return ""
	if reward.get("achievement",false) or reward.get("drink_voucher",false) or reward.get("advice_voucher",false): return ""
	var junk: String = reward.get("junk","")
	return "Victory chest · Empty" if junk.is_empty() else "Junk drawer · "+str(Loot.JUNK[junk])

func open_rewards() -> void:
	if locked or is_instance_valid(overlay):
		return
	var reward: Dictionary = game.state.victory_reward
	var receipt := familiar_chest_receipt()
	if not receipt.is_empty():
		game.state.chest_receipt = receipt
		game.state.erase("victory_reward")
		save_state()
		if save_error:
			game.state.victory_reward = reward
			game.state.erase("chest_receipt")
		else:
			finish_presentation()
			return
	story_overlay()
	collection_view = LootView.new()
	overlay.add_child(collection_view)
	collection_view.setup(game, generated_art, {"reduced": reduced_motion(), "sound": effects_on,
		"db": effects.volume_db}, acknowledge_reward)
	collection_view.show_chest(game.state.victory_reward)

func acknowledge_reward() -> void:
	game.state.erase("victory_reward")
	save_state()
	close_collection(false, true)

func draw_collectible(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var art := Loot.icon(generated_art,entry)
	if art == null: return
	var dock := HUD.plate(board, Rect2(HAND_TRAY.end.x + 13, HAND_TRAY.end.y - 53, 61, 53), SHADE, Loot.COLOURS[entry.tier])
	dock.name = "EquippedItem"
	var title := game.Ladder.card_count_title(game)
	var tip := Loot.tooltip(entry,"Equipped for this deal",game.Ladder.active(game))
	if title: tip = "%s\nDisplayed at the title table. Keepsake effects apply at other tables." % entry.name
	Loot.hover(dock,tip)
	var avatar := texture_at(board, art, Rect2(dock.position + Vector2(6, 3), Vector2(49, 46)))
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Loot.hover(avatar,tip)
	if not reduced_motion() and entry.kind in ["pet", "companion"]:
		var hop := avatar.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		hop.tween_property(avatar, "position:y", dock.position.y, .8)
		hop.tween_property(avatar, "position:y", dock.position.y + 3, .8)
	if not title and game.state.result.is_empty() and entry.kind in ["ace", "xray", "tide_egg"]:
		var revealed: String = game.state.loot_reveal.get("id", "")
		var caption := "SEEN" if game.state.loot_reveal.has("cards") else "SAW " + slot_label(revealed) if not revealed.is_empty() else "USED" if game.state.loot_used else "USE"
		if entry.kind == "tide_egg":
			caption = "ARMED" if game.state.get("loot_armed",false) else "USED" if game.state.loot_used else "ARM"
		var area := Rect2(dock.position.x, PLAY_ACTION_Y, dock.size.x, PLAY_ACTION_HEIGHT)
		var use := button(board, caption, area, func():
			if game.use_collectible(playing):
				if entry.kind != "tide_egg":
					playing = {}
					selected = []
				save_state()
				render())
		use.add_theme_font_size_override("font_size", 13)
		use.size = area.size
		use.name = "CollectibleAction"
		HUD.style_action(use,HUD.ActionStyle.TABLE_TOOL)
		if entry.kind == "tide_egg":
			use.accessibility_name = "Turning Tide · "+caption
			if game.state.get("loot_armed",false): use.add_theme_color_override("font_disabled_color",Loot.COLOURS[entry.tier])
		use.disabled = locked or not game.can_use_collectible(playing)
		use.tooltip_text = tip

func draw_pause(message := "") -> void:
	clear(overlay)
	overlay.set_meta("pause_confirmation", false)
	var live := game.match_save_blocked()
	var height := 356 if live else 444
	var top := (600-height)/2.0
	HUD.plate(overlay,Rect2(311,top,338,height),HUD.WALNUT,HUD.BRASS,2)
	label_at(overlay, "SCENE PAUSED" if game.state.has("film_resume") else "TABLE PAUSED", Rect2(333, top+20, 294, 39), 29, GOLD, true)
	label_at(overlay, message if message != "" else game.venue().name, Rect2(323, top+63, 314, 26), 16, INK, true)
	var actions := ["RESUME", "SAVE", "LOAD", "SETTINGS", "HELP", "QUIT"]
	if live:
		actions = ["RESUME", "SETTINGS", "HELP", "QUIT"]
		label_at(overlay,"Finish the match to save.",Rect2(327,top+308,306,30),16,INK,true)
	for index in actions.size():
		var caption: String = actions[index]
		var action := button(overlay, caption, Rect2(350, top+107+index*54, 260, 40), pause_action.bind(caption))
		if index == 0:
			HUD.style_action(action,HUD.ActionStyle.PRIMARY)
			action.grab_focus()
		if caption == "SAVE":
			action.disabled = game.state.get("practice", false)
			action.tooltip_text = "Practice deals are temporary." if action.disabled else "Save this table to your current slot."
		elif caption in ["LOAD", "SETTINGS", "HELP", "QUIT"]:
			action.disabled = not pause_page_requested.has_connections()

func resume_table_pause() -> void:
	if suspended_table_page.is_empty():
		close_collection()
		return
	remove_table_overlay()
	overlay = suspended_table_page.overlay
	modal_shade = suspended_table_page.shade
	collection_view = suspended_table_page.collection
	overlay.process_mode = Node.PROCESS_MODE_INHERIT
	overlay.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	overlay.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	var focus: Control = suspended_table_page.focus.get_ref() if suspended_table_page.focus else null
	if focus and focus.is_visible_in_tree(): focus.grab_focus()
	suspended_table_page.clear()
	update_soundtrack()
	if overlay.get_meta("opening_cut",false): draw_opening_cut()

func pause_action(caption: String) -> void:
	match caption:
		"RESUME": resume_table_pause()
		"SAVE":
			if game.match_save_blocked():
				draw_pause()
				return
			save_state()
			if not save_error and not game.friendly_match() and not game.quit_checkpoint.is_empty(): game.remember_quit_checkpoint("your manual save")
			draw_pause("Couldn’t save this table." if save_error else "Table saved.")
		"QUIT": confirm_quit()
		_: pause_page_requested.emit(caption)

func confirm_quit() -> void:
	clear(overlay)
	overlay.set_meta("pause_confirmation", true)
	if game.match_save_blocked():
		panel(overlay,Rect2(212,175,536,246),DARK,GOLD,2)
		label_at(overlay,"QUIT TO MAIN MENU?",Rect2(234,195,492,43),26,GOLD,true)
		var warning := "Quitting forfeits this match. Earlier results are kept."
		if game.Festivals.is_fixture(game):
			warning = "Quitting forfeits this festival entry. The programme stays open."
		elif not game.tournament_series().is_empty():
			warning = "Quitting forfeits the match and withdraws you from this tournament."
		bounded_text(overlay,warning,Rect2(243,253,474,64),19,INK)
		button(overlay,"BACK",Rect2(244,334,177,41),draw_pause).grab_focus()
		button(overlay,"FORFEIT & QUIT",Rect2(489,334,225,41),forfeit_and_quit)
		return
	if not game.quit_checkpoint.is_empty() and (not game.is_classic() or game.Festivals.is_fixture(game)):
		panel(overlay,Rect2(121,174,718,246),DARK,GOLD,2)
		label_at(overlay,"QUIT TO MAIN MENU?",Rect2(141,194,678,42),26,GOLD,true)
		bounded_text(overlay,"Quitting without saving restores the campaign to %s." % game.quit_checkpoint_name,Rect2(162,253,636,60),19,INK)
		button(overlay,"BACK",Rect2(151,331,150,40),draw_pause).grab_focus()
		button(overlay,"SAVE AND QUIT",Rect2(313,331,208,40),func():
			save_state()
			if save_error: draw_pause("Couldn’t save this table.")
			else: pause_page_requested.emit("QUIT"))
		button(overlay,"QUIT WITHOUT SAVING",Rect2(533,331,277,40),func():
			if game.discard_campaign_progress() == OK: pause_page_requested.emit("DISCARD")
			else: draw_pause("Couldn’t restore the saved campaign."))
		return
	panel(overlay, Rect2(258, 185, 444, 221), DARK, GOLD, 2)
	label_at(overlay, "QUIT TO MAIN MENU?", Rect2(278, 207, 404, 43), 26, GOLD, true)
	label_at(overlay, "Leave this practice deal?" if game.state.get("practice", false) else "Save this table and leave the game?", Rect2(273, 263, 414, 33), 18, INK, true)
	button(overlay, "BACK", Rect2(289, 327, 164, 40), draw_pause).grab_focus()
	button(overlay, "QUIT TO MENU", Rect2(470, 327, 201, 40), func():
		save_state()
		if save_error: draw_pause("Couldn’t save this table.")
		else: pause_page_requested.emit("QUIT"))

func forfeit_and_quit() -> void:
	if file_forfeit(): pause_page_requested.emit("QUIT")
	else: draw_pause("Couldn’t save the forfeit.")

func open_table_menu() -> void:
	if locked: return
	if is_instance_valid(overlay):
		if not overlay.get_meta("opening_cut",false): return
		overlay.remove_meta("opening_cut")
	else:
		story_overlay()
	draw_table_menu()

func draw_table_menu() -> void:
	clear(overlay)
	overlay.remove_meta("leave_confirmation")
	var actions: Array = [["BACK TO VENUE" if game.state.get("awaiting_seat",false) else "RETURN TO TABLE", close_collection]]
	if game.drinks_enabled() and (game.is_classic() or game.Ladder.fixture_active(game)):
		actions.append(["ORDER DRINKS", begin_drink_list.bind(draw_table_menu,"BACK TO ACTIONS")])
	var sign_id := game.Following.setting(game)
	if sign_id!="": actions.append([game.Following.SETTINGS[sign_id].title,open_place_setting.bind(sign_id)])
	if game.story_available():
		actions.append(["PRIVATE ROOMS", func(): draw_circuit(game.Circuit.district(game.venue().id))])
		if not local_invitations().is_empty(): actions.append(["PRIVATE INVITATIONS",draw_local_invitations])
		if game.cleared_venue() and game.state.get("awaiting_seat",false): actions.append(["FRIENDLY MATCH",draw_friendly_tables])
		actions.append(["JOURNAL",draw_campaign_journal.bind(draw_table_menu)])
		var site: String = game.venue().id
		if game.state.get("awaiting_seat",false) and game.lantern_interview_available(site) and game.Social.refuses(game,game.LANTERN_INQUIRY[site][0]):
			actions.append(["READ THE RAID DOCUMENT",read_lantern_copy])
		if game.state.get("awaiting_seat",false) and game.apartment().get("relationships",{}).keys().any(func(actor): return game.Social.can_make_amends(game,actor) or game.apartment().relationships[actor].get("apology","") == "pending"):
			actions.append(["SPEAK TO THE STEWARD",draw_restitution.bind(draw_table_menu)])
	if not game.is_classic() and (game.advice_vouchers() > 0 or game.state.has("voucher_move")):
		var caption := "REVIEW ADVICE" if game.state.has("voucher_move") else "USE MOVE VOUCHER (%d)" % game.advice_vouchers()
		actions.append([caption, use_move_voucher, not game.voucher_turn()])
	if game.guided_opening() and game.state.result.is_empty() and not game.state.get("awaiting_seat",false):
		actions.append(["HIDE GUIDE" if show_coach else "SHOW GUIDE", func():
			show_coach = not show_coach
			render()
			draw_table_menu()])
	elif not game.Evenings.variant(game.state).is_empty():
		actions.append(["TABLE RULES", draw_variant_lesson.bind(game.Evenings.variant(game.state), false, true, true)])
	var at_rail: bool = game.state.get("awaiting_seat",false)
	var owes_result: bool = game.story_available() and game.state.result in ["cleared","won"]
	if game.story_available() and not at_rail:
		actions.append(["LEAVE SEAT",leave_seat])
	if game.Ladder.fixture_active(game):
		if game.match_in_progress(): actions.append(["FORFEIT MATCH",confirm_leave_match])
		else: actions.append(["RETURN TO APARTMENT",leave_table])
	elif return_to_front.has_connections() and (at_rail or not owes_result):
		actions.append([leave_caption(),exit_match])
	var height := 92 + actions.size() * 48
	var top := (600 - height) * 0.5
	panel(overlay, Rect2(281, top, 398, height), DARK, GOLD, 2)
	label_at(overlay, "ACTIONS", Rect2(305, top + 17, 350, 38), 27, GOLD, true)
	for index in actions.size():
		var entry: Array = actions[index]
		var action := button(overlay, entry[0], Rect2(314, top + 67 + index * 48, 332, 36), entry[1])
		action.disabled = entry.size() > 2 and entry[2]
		if entry[0] == "ORDER DRINKS": configure_drinks_button(action)
		if index == 0 and not action.disabled: action.grab_focus()

func open_place_setting(id: String) -> void:
	if game.Following.setting(game)!=id: return
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	var scene: Dictionary = game.Following.SETTINGS[id]
	var who: String = game.staff.crew(game).server
	conversation_stage(who)
	label_at(overlay,scene.title,Rect2(390,94,502,40),26,GOLD)
	var column := story_column(Rect2(390,152,498,293))
	story_paragraph(column,who,scene.question,false,{},who)
	for use_sign: bool in [false,true]:
		if use_sign and not game.Following.knows_gesture(game,id): continue
		dialogue_reply(column,scene.gesture if use_sign else scene.ordinary,func():
			if game.Following.lay_place(game,id,use_sign):
				clear(overlay)
				conversation_stage(who)
				label_at(overlay, scene.title, Rect2(390,94,502,40), 26, GOLD)
				var account := story_column(Rect2(390,152,498,293))
				story_paragraph(account, "", scene.result if use_sign else scene.passed)
				button(overlay,"BACK TO TABLE",Rect2(620,485,253,38),close_collection).grab_focus())
	button(overlay,"BACK TO TABLE",Rect2(620,485,253,38),close_collection).grab_focus()

func visit_bar() -> void:
	if not game.state.get("awaiting_seat",false) and game.story_available():
		leave_seat("bar")
		return
	if game.match_in_progress():
		confirm_leave_match("","bar")
		return
	if not is_instance_valid(overlay): story_overlay()
	draw_staff(false)

func leave_seat(destination := "floor") -> void:
	if game.match_in_progress():
		confirm_leave_match("",destination)
		return
	return_to_venue_floor(destination)

func confirm_leave_match(error := "", destination := "") -> void:
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	overlay.set_meta("leave_confirmation", true)
	var heading := "VISIT BAR" if destination == "bar" else "LEAVE SEAT" if destination == "floor" else "FORFEIT MATCH" if game.Ladder.fixture_active(game) else leave_caption()
	panel(overlay, Rect2(244, 185, 472, 221), DARK, GOLD, 2)
	label_at(overlay, heading + "?", Rect2(268, 203, 424, 42), 27, GOLD, true)
	var warning := "Leaving forfeits this festival entry." if game.Festivals.is_fixture(game) else "Leaving now forfeits this match."
	bounded_text(overlay, error if error != "" else warning, Rect2(275, 264, 415, 49), 19)
	button(overlay, "STAY", Rect2(278, 326, 170, 40), draw_table_menu).grab_focus()
	button(overlay, heading, Rect2(466, 326, 216, 40), confirm_forfeit.bind(destination), true)

func leave_caption() -> String:
	if game.is_classic(): return "LEAVE GAME"
	if game.friendly_match(): return "LEAVE MATCH"
	return "LEAVE PRIVATE TABLE" if game.is_guest_duel() else "LEAVE VENUE"

func result_return_caption() -> String:
	var duel: Dictionary = game.state.get("visitor_duel",{})
	if duel.get("friendly",{}).has("room"): return "BACK TO THE ROOM"
	if duel.get("local_entry",false): return "RETURN TO VENUE"
	if duel.has("asylum") or duel.get("club_challenge",false): return "BACK TO CLUB"
	if duel.has("town") or duel.has("local_town"): return "BACK TO THE ROOM"
	if duel.has("tide") and duel.tide >= 2: return "BACK TO THE LANDING"
	if duel.has("variant") or duel.has("tide"): return "RETURN TO VENUE"
	if duel.get("from_home",false): return "BACK TO APARTMENT"
	if duel.has("guest"): return "BACK TO THE BAR"
	if duel.has("room"): return "BACK TO THE ROOM"
	return "RETURN TO CAMPAIGN" if not duel.is_empty() else leave_caption()

func local_invitations() -> Array:
	var invitations := []
	var site: String = game.venue().id
	var membership := game.membership_seat_notice(site)
	for name in game.Evenings.INVITES:
		if not game.Evenings.outstanding(game,name): continue
		var level: int = game.Evenings.venue_level(game,name)
		if level == 0 or game.venue_at(level).id != site: continue
		var reason: String = game.Evenings.unavailable(game,name,true)
		var action := "Play" if game.Evenings.booked(game,name) else "Accept and play"
		invitations.append([action+" · "+name+" Cassino",reason,"variant",name])
	for index in game.Tide.offers(game):
		if index >= 2 or game.venue_at((index+1)*4).id != site: continue
		var who: String = game.Tide.keeper(game,index)
		invitations.append(["Play "+who,game.NightRoster.conflict(game,who,site) if membership.is_empty() else membership,"tide",index])
	for who in game.private_games.calls(game):
		if game.private_games.address(game,who) != site or not game.private_games.friendly(game,who): continue
		var reason: String = game.NightRoster.conflict(game,who,site)
		if not membership.is_empty(): reason = membership
		elif reason.is_empty() and not game.private_games.can_play(game,who,false):
			reason = "Take the invitation before playing, or when it’s your turn."
		invitations.append(["Play "+who,reason,"friendly",who])
	return invitations

func visit_reserved_tables() -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay): return
	if local_invitations().is_empty(): return
	story_overlay()
	overlay.set_meta("invitation_from_floor",true)
	draw_local_invitations()

func draw_local_invitations() -> void:
	var from_floor := overlay.has_meta("invitation_from_floor")
	clear(overlay)
	panel(overlay,Rect2(190,115,580,369),DARK,GOLD,2)
	label_at(overlay,game.Evenings.ENTRANCE if from_floor else "PRIVATE INVITATIONS",Rect2(216,131,528,40),25,GOLD,true)
	var rows := dialogue_rows(Rect2(215,184,530,223))
	for entry in local_invitations():
		var reason: String = entry[1]
		if game.match_in_progress(): reason = "Finish your active match before taking another seat."
		elif game.fatigued(): reason = game.Asylum.feed_status(game)
		elif game.state.has("victory_reward"): reason = "Open your victory chest first."
		elif game.state.has("film_resume"): reason = "Finish the current scene first."
		var pick := dialogue_reply(rows,entry[0],start_local_invitation.bind(entry))
		pick.disabled = not reason.is_empty()
		pick.tooltip_text = reason if pick.disabled else "Play here. Your campaign deal will wait."
		if pick.disabled:
			var notice := Label.new()
			notice.text = reason
			notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			notice.add_theme_font_size_override("font_size",15)
			notice.add_theme_color_override("font_color",INK)
			rows.add_child(notice)
	button(overlay,"BACK TO VENUE" if from_floor else "BACK TO ACTIONS",Rect2(275,423,410,40),
		close_collection if from_floor else draw_table_menu).grab_focus()

func start_local_invitation(entry: Array) -> void:
	if game.match_in_progress(): return
	var paused := game.state
	match entry[2]:
		"variant":
			var previous_profile := game.profile.duplicate(true)
			if not game.Evenings.accept(game,entry[3],true): return
			save_state()
			if save_error:
				game.profile = previous_profile
				game.state = paused
				game.capture_snapshot()
				draw_local_invitations()
				return
		"tide":
			if not game.Tide.reserve(game,entry[3],"",true): return
		"friendly":
			if not game.private_games.enter(game,entry[3],false): return
	playing = {}
	selected.clear()
	take_side_seat()

func file_forfeit(destination := "") -> bool:
	var previous: Dictionary = game.state.duplicate(true)
	var previous_profile: Dictionary = game.profile.duplicate(true)
	game.forfeit_match()
	if not game.is_classic(): game.state.forfeit_destination = destination
	save_state()
	if save_error:
		game.state = previous
		game.profile = previous_profile
	return not save_error

func confirm_forfeit(destination := "") -> void:
	if not file_forfeit(destination):
		confirm_leave_match("Couldn’t save. You are still at the table.",destination)
		return
	after_forfeit = destination
	render()
	if game.Ladder.fixture_active(game):
		draw_ladder_result()
		return
	overlay.remove_meta("leave_confirmation")
	draw_score_tally()

func return_to_venue_floor(destination: String) -> void:
	var previous := game.state.duplicate(true)
	var previous_profile := game.profile.duplicate(true)
	remember_public_result()
	if game.state.get("left_match",false):
		var waiting_guest: String = previous.get("rare_guest","")
		var guest_arrived: bool = not waiting_guest.is_empty() and previous.get("social_turns",0) >= previous.get("guest_arrival",0)
		game.advance()
		if guest_arrived and not previous.get("guest_played",false):
			game.state.rare_guest = waiting_guest
			game.state.guest_arrival = 0
	game.state.awaiting_seat = true
	game.state.erase("post_result_floor")
	save_state()
	if save_error:
		game.state = previous
		game.profile = previous_profile
		game.capture_snapshot()
		label_at(overlay,"Couldn’t save. Try again.",Rect2(141,517,470,26),16,GOLD)
		return
	after_forfeit = ""
	if is_instance_valid(overlay) and overlay.has_meta("career_result_back"):
		overlay.remove_meta("career_result_back")
	playing = {}
	selected.clear()
	if destination == "bar":
		if not is_instance_valid(overlay): story_overlay()
		render()
		draw_staff(false)
	elif is_instance_valid(overlay):
		close_collection()
	else:
		render()

func exit_match() -> void:
	if game.match_in_progress():
		confirm_leave_match()
		return
	if game.story_available() and game.state.result in ["cleared","won"] and return_to_front.has_connections():
		if is_instance_valid(overlay): remove_table_overlay()
		if game.state.has("victory_reward"):
			game.state.erase("awaiting_seat")
			render()
			finish_presentation()
			return
		advance()
		return
	var previous: Dictionary = game.state
	var duel: Dictionary = previous.get("visitor_duel",{})
	var side_route := Journeys.destination(game) if not duel.is_empty() else {}
	remember_public_result()
	game.leave_match()
	if duel.is_empty() and not game.is_classic() and game.state.has("career_result_page"):
		# The player has left the finished fixture. Continue should return home.
		game.state = game.state.duplicate()
		game.state.erase("career_result_page")
		game.state.erase("forfeit_destination")
	save_state()
	if save_error:
		game.state = previous
		game.capture_snapshot()
		if not is_instance_valid(overlay): story_overlay()
		clear(overlay)
		panel(overlay, Rect2(244,185,472,221), DARK, GOLD, 2)
		label_at(overlay,"Couldn’t save your departure.",Rect2(260,220,440,45),21,INK,true)
		button(overlay,"BACK",Rect2(380,312,200,38),close_collection).grab_focus()
		return
	if not duel.is_empty():
		return_after_private(duel,side_route,"You forfeited the deal. No prize was awarded.")
		return
	return_to_front.emit()

func resume_suspended_table() -> void:
	playing = {}
	selected.clear()
	if is_instance_valid(overlay): close_collection(false,true)
	else:
		render()
		finish_presentation()

func return_after_private(duel: Dictionary, route: Dictionary, feedback: String) -> void:
	var page := ""
	if duel.has("asylum"): page = "asylum"
	elif duel.get("club_challenge",false): page = "asylum_rail"
	elif duel.has("town") or duel.has("local_town"): page = "town"
	elif duel.has("tide") and duel.tide >= 2: page = "tide_site"
	elif not duel.get("local_entry",false) and (duel.has("variant") or duel.has("tide") or duel.has("room")) and route.site != game.venue().id:
		page = "venue"
	elif duel.get("from_home",false): page = "friendly"
	if not page.is_empty():
		set_meta("private_return",[page,duel,feedback,route])
		return_to_front.emit()
		return
	set_meta("journey_route",Journeys.destination(game))
	route.return_to = game.venue().name
	travel_side(route,false,func():
		resume_suspended_table()
		if is_instance_valid(overlay): return
		var room: Dictionary = duel.get("friendly",duel)
		if room.has("room") and game.at_private_room(room.room,room.get("annex",room.get("local_qualifier",""))):
			open_private_room_after_match(room.room,route)
		elif duel.has("guest") and game.guests.present(game) == duel.guest:
			story_overlay()
			draw_engagement(duel.guest)
		elif not duel.has("variant") and duel.get("id","") in game.visitor_guests():
			story_overlay()
			draw_visitors(duel.id))

func open_private_room_after_match(room: int, route: Dictionary) -> void:
	if not is_instance_valid(overlay): story_overlay()
	if not route.interior.is_empty(): background.texture = load(route.interior)
	overlay.set_meta("private_landing",route.name)
	overlay.set_meta("from_venue_floor",true)
	draw_circuit(room,"Tables")

func leave_table() -> void:
	if locked:
		return
	if game.match_save_blocked():
		confirm_leave_match()
		return
	save_state()
	if not save_error:
		return_to_front.emit()
	else:
		render()

func table_time(seconds: float) -> float:
	return seconds * .52 if front_settings != null and front_settings.values.brisk_play else seconds

func reduced_motion() -> bool:
	return (front_settings != null and not front_settings.values.motion) or game.profile.get("reduced_fx", false)

func coaching() -> bool:
	return show_coach and game.guided_opening() and game.state.result.is_empty()

func draw_coach() -> void:
	var state: Dictionary = game.state
	var moves: int = state.get("coach_turn", 0)
	var advice := "Look for matching ranks and separate sums before you play."
	if state.deck.is_empty():
		advice = "The last capture takes the cards left on the table."
	if moves <= 1:
		var lesson := coached_move()
		if state.turn != 0 or locked:
			advice = "Watch the table. Try the lesson on your turn."
		elif not lesson.is_empty():
			if playing == lesson.card and selected.size() == lesson.items.size() and lesson.items.all(func(item): return selected.has(item)):
				match lesson.type:
					"capture": advice = "Press Capture to take the selected cards."
					"build": advice = "Choose %s. Keep its matching card in hand." % Rules.build_label(lesson.build)
					"trail": advice = "Press Trail to leave that card on the table."
			elif not state.get("practice",false):
				match lesson.type:
					"capture": advice = "Choose Hint to see a legal capture."
					"build": advice = "Choose Hint to see a build you can make."
					"trail": advice = "Choose Hint to see a card you can trail."
			else:
				advice = "Select your 8, then a table 3 and 5. Press Capture." if moves == 0 else "Select your 3 and a table 3. Choose BUILD 3s."
		else:
			advice = "Pick a hand card and matching table cards, or choose Hint."
	elif moves == 2:
		advice = "Count seen ranks. A rival can take your build with a match."
	elif moves == 3:
		advice = "One capture can take a matching rank and a separate sum."
	elif moves == 4:
		advice = "A lone card invites a sweep if the next player can match it."
	elif moves == 5:
		advice = "Big Cassino: 2 points. Little Cassino and aces: 1."
	elif not game.is_classic() and moves == 6:
		advice = "Cassino points add to your campaign score."
	elif not game.is_classic() and moves == 7:
		advice = "Card abilities and streaks can raise your score."
	HUD.plate(board,Rect2(20,170,124,168),HUD.LACQUER,HUD.BRASS)
	label_at(board, "TABLE GUIDE", Rect2(27, 176, 110, 22), 14, GOLD, true)
	bounded_text(board, advice, Rect2(29, 201, 106, 96), 13)
	if state.get("practice",false) or moves < 2:
		var lesson := button(board, "HINT", Rect2(31, 301, 102, 28), coach_hint)
		lesson.disabled = locked or state.turn != 0
		lesson.tooltip_text = "Highlight the tutorial play."


func coached_move() -> Dictionary:
	var state: Dictionary = game.state
	var step: int = state.get("coach_turn", 0)
	if step > 1 or state.turn != 0 or locked:
		return {}
	var human := game.player()
	if not state.get("practice",false): return AI.choose(state.table,human)
	var threes: Array = state.table.filter(func(item): return item.rank == 3 and not item.has("cards"))
	var fives: Array = state.table.filter(func(item): return item.rank == 5 and not item.has("cards"))
	if threes.is_empty() or (step == 0 and fives.is_empty()):
		return {}
	var rank := 8 if step == 0 else 3
	var selection: Array = [threes[0], fives[0]] if step == 0 else [threes[0]]
	for card in human.hand:
		if card.rank != rank:
			continue
		for move in Rules.moves(state.table, human, card, selection):
			if (step == 0 and move.type == "capture") or (step == 1 and move.type == "build" and move.build.rank == 3):
				return move
	return {}

func coach_hint() -> void:
	if not coaching() or (not game.state.get("practice",false) and game.state.get("coach_turn",0) >= 2) or locked or game.state.turn != 0:
		return
	var move := coached_move()
	if move.is_empty():
		move = AI.choose(game.state.table, game.player())
	if not move.is_empty():
		playing = move.card
		selected = move.items.duplicate()
		render()

func _exit_tree() -> void:
	for player in [music, effects, bar_audio] + score_groups.values():
		if is_instance_valid(player):
			player.stop()
			player.stream = null

func save_state() -> void:
	save_error = not game.match_save_blocked() and game.save() != OK

func clear(control: Control, keep: Node = null, tracker: Node = null) -> void:
	for child in control.get_children():
		if child == keep or child == tracker: continue
		control.remove_child(child)
		child.queue_free()

func box(color: Color, border: Color, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	return style

func panel(parent: Control, area: Rect2, color: Color, border := Color.TRANSPARENT, width := 1) -> Panel:
	if parent == overlay and area.size.x >= 320 and area.size.y >= 175 and border.a > 0:
		return HUD.plate(parent,area,HUD.WALNUT if color == DARK or color == SHADE else color,border,width)
	var node := Panel.new()
	node.position = area.position
	node.size = area.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", box(color, border, width))
	parent.add_child(node)
	return node

func label_at(parent: Control, text: String, area: Rect2, font_size := 18, color := INK, center := false, tint_name := true) -> Label:
	var node := Label.new()
	node.text = game.Ninth.display(game,text) if game != null else text
	for role: String in Emphasis.Speech.PERSONAL_NAMES:
		if text == role or text.begins_with(role + " ") or text.contains(" · " + role + " "):
			node.text = node.text.replace(role, Emphasis.Speech.display_name(role))
	node.position = area.position
	node.size = area.size
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", Emphasis.Speech.label_colour(node.text,color,game) if tint_name else color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	HUD.constrain_label(node,area.size)
	return node

func bounded_text(parent: Control, text: String, area: Rect2, font_size: int, color := INK) -> Label:
	var node := label_at(parent, text, area, font_size, color)
	node.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	HUD.constrain_label(node,area.size,true)
	node.tooltip_text = node.text
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	return node

func named_line(parent: Control, copy: String, area: Rect2, font_size: int, marks: Dictionary, ink := INK) -> RichTextLabel:
	var line := Emphasis.paragraph(parent,copy,ink,marks,font_size,[],game)
	line.fit_content = false
	line.position = area.position
	line.size = area.size
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.clip_contents = true
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.tooltip_text = copy
	return line

func button(parent: Control, text: String, area: Rect2, action: Callable, accent := false) -> Button:
	var node := Button.new()
	node.text = game.Ninth.display(game,text) if game != null else text
	node.clip_text = area.size.x > 0
	node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	node.position = area.position
	node.size = area.size
	HUD.button(node,accent)
	Emphasis.Speech.tint_name_button(node,game)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if parent == overlay and (text == "BACK" or text.begins_with("BACK TO ")):
		node.set_meta("back_action",true)
	node.pressed.connect(action)
	parent.add_child(node)
	return node

func texture_at(parent: Control, graphic: Texture2D, area: Rect2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = graphic
	if graphic == back_art:
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.position = area.position
	image.size = area.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	DeckArt.apply_back_finish(image,not reduced_motion())
	return image

func character_sprite(parent: Control, actor: String, pose: String, area: Rect2, mirror := false) -> TextureRect:
	var texture := character_art.texture(actor, pose)
	if texture == null and game.Festivals.is_fixture(game):
		texture = game.Festivals.portrait(game.state.house.festival.id,actor)
	if game.state.get("visitor_duel", {}).get("tide", -1) == 3 and actor == game.state.players[1].name:
		var index: int = game.state.visitor_duel.round_index
		texture = character_art.texture(game.Tide.FIELD[index][0], "portrait")
	if texture == null:
		return null
	var image := texture_at(parent, texture, area)
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.self_modulate = Color.WHITE.lerp(Stage.BOUNCE.get(game.venue().id, Color.WHITE), .43)
	image.flip_h = mirror
	image.set_meta("character", actor)
	game.Asylum.apply_npc_appearance(game,image,actor)
	image.set_meta("pose", pose)
	return image

func dialogue_figure(actor: String) -> Texture2D:
	if actor == "You" or game.playing_as(actor):
		if not game.is_classic() and game.persona_id() != "":
			return character_art.standing(game.persona_name())
		var profile: Dictionary = game.state.quick_player if game.is_classic() else game.profile
		return character_art.player_standing(int(profile.get("registry_portrait",-1)))
	return character_art.standing(actor)

# The opaque scenery covers the entire viewport until this shot leaves the overlay.
func cover_table_with(scenery: Control) -> void:
	background.hide()
	board.hide()
	modal_shade.hide()
	var shade := modal_shade
	scenery.tree_exiting.connect(func():
		if is_instance_valid(background): background.show()
		if is_instance_valid(board): board.show()
		if is_instance_valid(shade): shade.show(), CONNECT_ONE_SHOT)

func conversation_stage(actor: String, width := 562.0) -> TextureRect:
	var scene := texture_at(overlay,background.texture,Rect2(0,0,960,600))
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scene.material = background.material
	var tint := ColorRect.new()
	tint.color = Color("#10122155")
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Stage.cover_viewport(scene,1.0)
	cover_table_with(scene)
	var figure := preload("res://scripts/standing_figure.gd").new()
	overlay.add_child(figure)
	figure.present(actor,dialogue_figure(actor))
	if actor == "You" or game.playing_as(actor): game.Asylum.apply_appearance(game,figure)
	else: game.Asylum.apply_npc_appearance(game,figure,actor)
	var visible_speaker: TextureRect = figure if figure.texture else character_sprite(overlay,actor,"portrait",Rect2(48,124,270,270))
	preload("res://scripts/dialogue_layout.gd").sheet(overlay,Rect2(369,66,width,418),game,actor,visible_speaker)
	return visible_speaker

func add_hud_band(bottom: bool) -> void:
	var band := ColorRect.new()
	band.name = "FooterBand" if bottom else "HeaderBand"
	band.color = HUD.WALNUT
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	band.anchor_right = 1.0
	if bottom:
		band.anchor_top = 1.0
		band.anchor_bottom = 1.0
		band.offset_top = -FOOTER_BAND_HEIGHT
	else:
		band.offset_bottom = HEADER_BAND_HEIGHT
	var rule := ColorRect.new()
	rule.color = HUD.BRONZE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(rule)
	rule.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if bottom else Control.PRESET_BOTTOM_WIDE)
	rule.offset_top = 0 if bottom else -1
	rule.offset_bottom = 1 if bottom else 0

func layout_edge_controls() -> void:
	if not is_instance_valid(board):
		return
	var extra := (size.y - Stage.SIZE.y) / 2.0
	var footer := board.get_node_or_null("MatchFooter") as Control
	if not footer: footer = board.get_node_or_null("VenueFooter") as Control
	if footer:
		var width := minf(size.x-24,1120)
		footer.position.x = (Stage.SIZE.x-width)/2
		footer.size.x = width
	if is_instance_valid(overlay):
		for action in overlay.get_children():
			if action.has_meta("table_footer"): action.position.y = FOOTER_Y + extra
	for child in board.get_children():
		if child.has_meta("seat_speech") or child.name == "TrackedObjective": continue
		var authored_y: float = child.get_meta("edge_y", child.position.y)
		if authored_y < HEADER_BAND_HEIGHT or authored_y >= Stage.SIZE.y - FOOTER_BAND_HEIGHT:
			child.set_meta("edge_y", authored_y)
			child.position.y = authored_y + (-extra if authored_y < HEADER_BAND_HEIGHT else extra)

func original_portrait() -> Texture2D:
	var chosen := game.backstories.portrait(game.state.quick_player if game.is_classic() else game.profile)
	return chosen if chosen else generated_art.texture("portrait_original_player")

func portrait_frame(area: Rect2, accent: Color) -> void:
	# The inset mount stays square, with the seat’s accent in the brass.
	panel(board,area.grow(2),HUD.WALNUT,HUD.BRASS.lerp(accent,.5))

func claim_on_hud() -> bool:
	var state: Dictionary = game.state
	return game.live_scoring() and game.target_race() and state.house.get("claims",false) and state.result.is_empty() and not game.tournament_series().get("decider",false)

func footer_hint(copy: String, warning := false, ink := INK) -> void:
	var detail := board.get_node_or_null("LastMove") as Control
	var area := Rect2(542,561,393,27) if game.Ladder.fixture_active(game) else Rect2(434,561,502,27)
	if detail and detail.get_rect().intersects(area): detail.hide()
	if warning or not game.Ladder.fixture_active(game):
		var plate := HUD.plate(board,area,HUD.OXBLOOD if warning else HUD.FELT,HUD.BRONZE if warning else HUD.TEAL.darkened(.35))
		plate.name = "TurnHintFrame"
	var hint := label_at(board,copy,area.grow(-3),15 if game.Ladder.fixture_active(game) else 17,ink,not game.Ladder.fixture_active(game))
	hint.name = "TurnHint"
	hint.tooltip_text = copy
	if detail and not detail.visible: hint.tooltip_text += "\n" + detail.tooltip_text
	hint.mouse_filter = Control.MOUSE_FILTER_PASS

func draw_hud() -> void:
	var state: Dictionary = game.state
	HUD.plate(board,FOOTER_FRAME,HUD.LACQUER,HUD.BRONZE).name = "MatchFooter"
	if game.Ladder.fixture_active(game):
		draw_ladder_hud(state)
		return
	var title: String
	var score: String
	var detail: String = state.get("last", "")
	var boss_rule := ""
	var placement_hint := ""
	const BASELINE := 551
	if game.is_classic():
		var template: String = state.get("house", {}).get("template", "Classic")
		var mode := template.to_upper() + " TOURNAMENT" if game.is_tournament() else "PRACTICE" if state.get("practice", false) else template.to_upper() + " CASSINO"
		title = "%s · DEAL %02d" % [mode, state.level]
		score = "%d / %d PTS" % [game.live_totals()[0], game.target()]
		if game.is_tournament():
			score = "%d / %d PTS · DEAL %d" % [game.live_totals()[0], state.goal, state.level] if game.target_race() else "%d PTS · DEAL %d/%d" % [game.live_totals()[0], state.level, state.house.get("deals", 3)]
		var series := game.tournament_series()
		if not series.is_empty():
			title = series_heading(series).to_upper()
			if series.get("decider",false) and not game.target_race():
				score = "%d PTS · TIEBREAK DEAL" % game.live_totals()[0]
		if state.get("practice", false):
			score = "GUIDED DEAL"
	elif game.is_guest_duel():
		title = "DUEL · " + state.players[1].name
		score = "FRIENDLY DEAL" if state.visitor_duel.has("challenge") else "%d-CREDIT STAKE" % state.visitor_duel.get("stake", 6)
		detail = state.visitor_duel.get("outcome", detail)
		if state.visitor_duel.has("town"): score = "LOCAL FRIENDLY"
		if state.visitor_duel.has("asylum"): score = "INVITED MATCH"
		if state.visitor_duel.has("variant"):
			var scores := game.live_totals()
			title = "%s · DEAL %d" % [state.visitor_duel.variant.to_upper(),state.visitor_duel.round]
			score = "%d–%d / %d" % [scores[0],scores[1],state.goal]
		if state.visitor_duel.get("tide", -1) == 3:
			var round_index: int = state.visitor_duel.round_index
			score = "SEAT %d/6 · WIN BY %d" % [round_index + 1, 2 if round_index >= 3 else 1]
		elif state.visitor_duel.has("tide"):
			score = "FRAGMENT MATCH"
		if state.visitor_duel.has("room"):
			var duel: Dictionary = state.visitor_duel
			title = game.Circuit.ROOMS[duel.room][0] if duel.restricted else "PUBLIC QUALIFIER"
			if duel.get("perspective", -1) >= 0:
				title = game.Circuit.PERSPECTIVES[duel.room][1]
			score = "DEAL %d/%d · %+d" % [duel.round, duel.get("deals",3), duel.margin] if duel.restricted else "RANKED CASSINO"
		if game.friendly_match():
			title = "FRIENDLY · " + state.visitor_duel.friendly.rules.to_upper()
			if state.visitor_duel.friendly.get("deals",1) > 1:
				score = "%d–%d · DEAL %d/%d" % [state.totals[0],state.totals[1],state.visitor_duel.round,state.visitor_duel.friendly.deals]
			elif not state.visitor_duel.has("variant"): score = "NO STAKE"
	else:
		var boss := game.boss()
		title = "%s · TABLE %02d/12%s" % [game.color(state.color).name.to_upper(), state.level, " · DUEL" if not boss.is_empty() else ""]
		score = "%d / %d PTS" % [state.score + int(state.get("qualifier_credit",0)), game.target()]
		var house := game.passive()
		var agenda := game.agenda()
		var summary := "%s · %d/%d" % [agenda.title, agenda.count, agenda.target]
		var facts: Array[String] = [agenda.goal]
		if state.result.is_empty():
			var position_preview := game.campaign_position()
			title = "%s %02d/12 · %s#%d LIVE" % [game.color(state.color).name.to_upper(), state.level,
				"T" if position_preview.ties > 1 else "", position_preview.place]
			placement_hint = "Provisional placement · ties must be broken to advance\n" + "\n".join(position_preview.ledger)
			facts.append(placement_hint)
		if not house.is_empty():
			facts.append(house.title + " · " + house.text)
		if not boss.is_empty():
			var forecast := game.boss_forecast()
			summary = "%s · +%d PRESSURE · +%d EXPOSED" % [
				boss.challenge.to_upper(), state.get("boss_pressure", 0), forecast.visible]
			var landing: Dictionary = state.players[1].get("landing",{})
			if boss.id == "penthouse-title":
				if state.table.any(func(item): return item.get("lift_owner",-1) == 1):
					summary = "LIFT BELL · Called build on table · +12 if Sylvia collects"
				elif not landing.is_empty():
					summary = "LIFT BELL · Sylvia calls %s for a build of %s" % [slot_label(landing.item),Rules.RANKS[landing.rank]]
			boss_rule = "Royal · " + compact_boss_rule(boss.id)
			facts.append(game.boss_rule_text())
			facts.append("Exposed boss pressure: up to +%d" % forecast.visible)
		elif not house.is_empty():
			summary = house.title + "   /   " + summary
		if state.result.is_empty():
			var context := label_at(board,summary,Rect2(436,542,493,17),14,GOLD)
			context.mouse_filter = Control.MOUSE_FILTER_PASS
			context.tooltip_text = "\n".join(facts)
		if detail.is_empty():
			detail = game.boss_rule_text() if not boss.is_empty() else house.get("text", "")
	var combo: String = state.get("combo", "")
	var detail_tooltip := detail
	if not combo.is_empty():
		detail = combo
		detail_tooltip = combo if detail_tooltip.is_empty() else detail_tooltip + "\n" + combo
	if not boss_rule.is_empty():
		detail = boss_rule
		detail_tooltip = game.boss_rule_text() + ("\n" + detail_tooltip if not detail_tooltip.is_empty() else "")
	if detail not in ["","Continuing the deal"] and state.result.is_empty():
		var status := label_at(board,detail,Rect2(436,561,493,26) if not game.is_classic() and not game.is_guest_duel() else Rect2(436,541,493,18),14,INK)
		status.name = "LastMove"
		status.mouse_filter = Control.MOUSE_FILTER_PASS
		status.tooltip_text = detail_tooltip
	for x in [259,423]:
		HUD.rule(board,Rect2(x,545,1,42))
	var table_title := label_at(board,title,Rect2(24,BASELINE,228,29),15,GOLD)
	table_title.name = "MatchMode"
	table_title.mouse_filter = Control.MOUSE_FILTER_PASS
	table_title.tooltip_text = title if placement_hint.is_empty() else placement_hint
	var score_width := PIXEL.get_string_size(score,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
	var parts := score.split(" · ",false,1) if score_width > 150 else PackedStringArray([score])
	var score_size := 17 if parts.size() > 1 else clampi(floori(19*147/maxf(1.0,score_width)),14,19)
	var tally := label_at(board,parts[0],Rect2(267,BASELINE,150,17 if parts.size() > 1 else 29),score_size,INK,true)
	tally.name = "MatchScore"
	tally.tooltip_text = score
	tally.mouse_filter = Control.MOUSE_FILTER_PASS
	if parts.size() > 1:
		var secondary := label_at(board,parts[1],Rect2(267,BASELINE+16,150,15),12,Color("#dec0a3"),true)
		secondary.tooltip_text = score
		secondary.mouse_filter = Control.MOUSE_FILTER_PASS

func draw_ladder_hud(state: Dictionary) -> void:
	for x in [255,531]: HUD.rule(board,Rect2(x,545,1,42))
	var position := game.campaign_position()
	if state.has("ladder_result"):
		var result: Dictionary = state.ladder_result
		position.place = result.place
		position.ties = 2 if result.outcome == "draw" else 1
		position.points = result.best
		position.ledger = state.standings.map(func(row): return "%s: %d Cassino points" % [row.name,row.points])
	var rank: String = PLACE_NAMES[clampi(int(position.place)-1,0,PLACE_NAMES.size()-1)]
	var place := "Tied "+rank if position.ties > 1 else rank
	label_at(board,"CASSINO STANDING",Rect2(27,542,212,16),14,GOLD)
	var standing := label_at(board,"%s · %d %s" % [place,position.points,"pt" if position.points == 1 else "pts"],Rect2(27,560,211,27),21,INK)
	standing.name = "CassinoStanding"
	standing.tooltip_text = "Finish outright first to qualify.\n"+"\n".join(position.ledger)
	if game.Ladder.at_tide(game): standing.tooltip_text = "Win by two Cassino points.\n"+"\n".join(position.ledger)
	if state.result.is_empty(): standing.tooltip_text += "\nLive placement is provisional until the deal is scored."
	standing.mouse_filter = Control.MOUSE_FILTER_PASS
	if game.Ladder.at_tide(game):
		draw_tide_hud(state)
		return
	if game.Ladder.card_count_title(game):
		label_at(board,"TITLE CONDITION",Rect2(272,542,246,16),14,GOLD)
		label_at(board,"Outright first",Rect2(272,560,246,27),21,INK)
		var play := label_at(board,state.get("last",""),Rect2(550,562,378,25),13,INK)
		play.name = "LastMove"
		play.tooltip_text = play.text
		HUD.fit_label(play)
		return
	label_at(board,"CAMPAIGN TARGET",Rect2(272,542,246,16),14,GOLD)
	var target: int = game.target()
	var pressure: int = state.get("boss_pressure",0)
	var score := label_at(board,"%d / %d" % [state.score,target],Rect2(272,560,160,27),22,INK)
	score.name = "MatchScore"
	HUD.fit_label(score)
	score.tooltip_text = "Earn campaign score by making captures and building scoring combinations. This is separate from Cassino placement."
	var met: bool = state.score >= target
	var drink_factor := game.qualifier_drink_multiplier(game.drink_state()) if state.result.is_empty() else 1.0
	var status := label_at(board,"Target met" if met else "%d short" % (target-state.score),
		Rect2(438,554 if pressure > 0 or drink_factor > 1.0 else 565,86,16),14,HUD.TEAL if met else INK)
	HUD.fit_label(status)
	if drink_factor > 1.0:
		var caption := "×%.2f · +%d" % [drink_factor,pressure] if pressure > 0 else "Drink ×%.2f" % drink_factor
		var bar_bonus := label_at(board,caption,Rect2(438,573,86,15),13,HUD.TEAL)
		bar_bonus.name = "QualifierDrinkMultiplier"
		bar_bonus.mouse_filter = Control.MOUSE_FILTER_PASS
		bar_bonus.tooltip_text = "Served drink multiplier on captures. The strongest served order applies."
		if pressure > 0: bar_bonus.tooltip_text += "\nBoss pressure adds %d to the campaign target." % pressure
		HUD.fit_label(bar_bonus)
	elif pressure > 0:
		HUD.fit_label(label_at(board,"+%d pressure" % pressure,Rect2(438,573,86,15),13,GOLD))
	var focus: Dictionary = game.Ladder.HEAT_FOCUS.get(state.ladder_fixture.get("focus",""),{})
	var lesson: String = game.Ladder.focus_line(state.ladder_fixture)
	var callout: String = focus.name+" · +%d base" % focus.base if not focus.is_empty() else ""
	if game.Ladder.host_title(state.ladder_fixture):
		callout = "Run %d · Third+ ×1.75 · Exposed +%d" % [state.streak,game.boss_forecast().visible]
	if callout.is_empty() and not game.boss().is_empty():
		callout = compact_boss_rule(game.boss().id)
		lesson = game.boss_rule_text()
	if not callout.is_empty():
		var brief := label_at(board,callout,Rect2(550,542,382,17),14,GOLD)
		brief.name = "FixtureFocus"
		brief.mouse_filter = Control.MOUSE_FILTER_PASS
		brief.tooltip_text = lesson
		if not game.boss().is_empty():
			if game.Ladder.host_title(state.ladder_fixture): brief.tooltip_text += "\n"+game.boss_rule_text()
			brief.tooltip_text += "\nMarked cards on the table could add up to %d pressure on the next rival capture." % game.boss_forecast().visible
	var detail: String = state.get("combo","")
	if detail.is_empty(): detail = state.get("last","")
	if not detail.is_empty() and state.result.is_empty():
		var move := label_at(board,detail,Rect2(550,562,378,25),13,INK)
		move.name = "LastMove"
		move.mouse_filter = Control.MOUSE_FILTER_PASS
		move.tooltip_text = detail

func draw_tide_hud(state: Dictionary) -> void:
	label_at(board,"ROYAL CASSINO",Rect2(272,542,246,16),14,GOLD)
	label_at(board,"Win by %d points" % game.Ladder.TideRoute.MINIMUM_MARGIN,Rect2(272,560,246,27),19,INK)
	var armed: bool = state.get("loot_armed",false)
	label_at(board,"TURNING TIDE ARMED" if armed else "TIDE OBSERVATORY",Rect2(550,542,382,17),14,
		Loot.COLOURS[Loot.MYTHIC] if armed else GOLD)
	var move: String = state.get("last","")
	if not move.is_empty() and state.result.is_empty():
		var detail := label_at(board,move,Rect2(550,562,378,25),13,INK)
		detail.name = "LastMove"
		detail.tooltip_text = move
		detail.mouse_filter = Control.MOUSE_FILTER_PASS

func compact_boss_rule(id: String) -> String:
	match id:
		"last-call": return "Leave 0–1 items ×1.6  /  Otherwise ×0.8"
		"change-of-suit": return "Switch suit ×1.6  /  Repeat ×0.8  /  First ×1"
		"hold-the-line": return "Streak: first ×%s  /  second ×1  /  third+ ×1.75" % str(game.host_opening_factor())
	return game.boss_rule_text()

func render() -> void:
	var at_rail: bool = game.state.get("awaiting_seat",false)
	campaign_floor_actor = ""
	if not at_rail: spectator = null
	clear(board,spectator,board.get_node_or_null("TrackedObjective"))
	if not is_same(seated_players, game.state.players):
		refresh_tracker = true
		seated_players = game.state.players
		reactions = TableReactions.new()
		reactions.resume(game.state.get("table_speech_pace",{}))
		if TableReactions.personal_table(game):
			for rival in seated_players.slice(1):
				if not rival.has("previously_beaten"):
					rival.previously_beaten = TableReactions.victories(game).has(rival.name)
		remarks.clear()
		waiting_remarks.clear()
		speech_anchors.clear()
		speech_generation += 1
	card_positions.clear()
	seat_positions.clear()
	pile_positions.clear()
	hand_labels.clear()
	card_views.clear()
	hand_views.clear()
	var state: Dictionary = game.state
	var result_visible: bool = not state.result.is_empty()
	if refresh_tracker or tracked_result_visible != result_visible:
		tracked_result_visible = result_visible
		tracked_step = Tracker.presentation(game)
		refresh_tracker = false
	var venue := game.venue()
	var observatory: bool = state.get("visitor_duel", {}).get("tide", -1) >= 2
	var appearance := TableAppearance.resolve(game)
	stock_position = Furniture.stock_position(appearance.table)
	var room_title: String = appearance.name
	Stage.show_table_room(background,appearance.path,not reduced_motion(),texture_filter)
	update_deck_style()
	if state.get("awaiting_seat",false):
		draw_venue_rail(appearance)
		refresh_objective_display()
		update_soundtrack()
		layout_edge_controls()
		return
	var opponent_turn: bool = state.result.is_empty() and state.turn != 0
	var your_turn: bool = state.result.is_empty() and not opponent_turn and not locked
	var turn_title := "DEAL COMPLETE" if not state.result.is_empty() else "AT PLAY" if not your_turn else "YOUR TURN"
	HUD.plate(board,Rect2(23,10,152,33),HUD.FELT if your_turn else HUD.LACQUER,HUD.BRASS if your_turn else HUD.BRONZE).name = "TurnPlaque"
	label_at(board,turn_title,Rect2(27,10,144,16) if opponent_turn else Rect2(27,10,144,33),14 if opponent_turn else 17,INK,true).name = "TurnStatus"
	if opponent_turn:
		var turn_actor := label_at(board,state.players[state.turn].name,Rect2(27,25,144,16),12,seat_accent(state.turn),true,false)
		turn_actor.name = "TurnActor"
		turn_actor.tooltip_text = Emphasis.Speech.display_name(state.players[state.turn].name)
		turn_actor.mouse_filter = Control.MOUSE_FILTER_PASS
	HUD.rule(board,Rect2(189,9,1,36))
	label_at(board,room_title,Rect2(204,2,440,29),25).name = "TableVenue"
	var venue_subtitle: String = "Beneath the quay · Private appointment" if observatory else str(appearance.type) if game.is_classic() or game.Ladder.fixture_active(game) else game.chapter().name + "  /  " + venue.type
	if state.get("visitor_duel",{}).has("town"): venue_subtitle = "Local fixture · Friendly Cassino"
	if state.get("visitor_duel",{}).has("asylum"): venue_subtitle = "The Asylum · By invitation"
	var levy := game.levy_status() if game.revisit_level > 0 else ""
	var subtitle := label_at(board,venue_subtitle if levy.is_empty() else levy,Rect2(205,29,439,20),15 if levy.is_empty() else 14,Color("#dec0a3"))
	subtitle.tooltip_text = subtitle.text
	subtitle.mouse_filter = Control.MOUSE_FILTER_PASS
	var deck_menu := button(board, "VIEW DECK" if not game.is_classic() else "MATCH DETAILS",
		Rect2(654,11,168,32),open_collection)
	HUD.style_action(deck_menu,HUD.ActionStyle.TABLE_TOOL)
	deck_menu.disabled = game.is_guest_duel() or locked
	if game.story_available():
		var deck_rule: Array = game.DeckTrait.TRAITS[state.color]
		deck_menu.tooltip_text = "%s · %s\n%s" % [deck_rule[0],deck_rule[1],game.DeckTrait.status(state)]
	var actions := button(board,"ACTIONS",Rect2(831,11,109,32),open_table_menu)
	HUD.style_action(actions,HUD.ActionStyle.TABLE_TOOL)
	actions.disabled = locked
	actions.tooltip_text = "Visit the bar, open the journal or leave the table." if game.story_available() else "Open actions available at this table."
	draw_furniture(appearance,Furniture.MATCH_FRAME)
	var signature := game.signature_item()
	if not game.boss().is_empty() and not game.boss_loadout().is_empty():
		var area := SIGNATURE_ACTION
		if not signature.is_empty(): area.position.y -= PLAY_ACTION_HEIGHT + PLAY_ACTION_GAP
		var boss_deck := button(board, "BOSS DECK", area, open_boss_deck)
		boss_deck.name = "BossDeckAction"
		boss_deck.add_theme_font_size_override("font_size", 14)
		boss_deck.size = area.size
		HUD.style_action(boss_deck,HUD.ActionStyle.TABLE_TOOL)

	var pile_scores := game.pile_standings()
	draw_rivals(pile_scores)
	if venue.id == "boiler" and game.story_available() and not game.match_in_progress() and game.Evening.travelling_with_nell(game):
		var rail := Rect2(Vector2(32,208),CharacterSprites.PORTRAIT_SIZE)
		label_at(board,"Nell · rail",Rect2(20,270,88,20),12,actor_accent("Nell"),true)
		portrait_frame(rail,actor_accent("Nell"))
		character_sprite(board,"Nell","portrait",rail)
		var companion := portrait_target(board,rail,"Talk to Nell at the rail",func():
			story_overlay()
			var line := "Marnie keeps turning a little square of pasteboard over in her fingers. Let’s go to the bar when you’ve played your card."
			if not game.Requests.local_present(game,"marnie") or game.Evening.book(game).has("request_closed"):
				line = "I’ll keep your coat here. You go on and play."
			if game.Evening.book(game).has("choice"): line = "We’ll go home under the arches. I’ll wait here until you’ve finished."
			focus_dialogue([{"speaker":"Nell","text":line}],"BACK TO TABLE",close_collection))
		companion.disabled = locked
	if state.has("final_friend") and not game.Asylum.snubs(game,state.final_friend) and state.result.is_empty():
		var friend: Dictionary = game.guests.cast[state.final_friend]
		var favour := button(board,"ALLY AT RAIL",Rect2(22,87,113,34),func():
			var message := game.guests.use_favour(game)
			if message != "":
				save_state()
				story_overlay()
				focus_dialogue([{"speaker":friend.name,"text":message}],"BACK TO TABLE",close_collection))
		favour.add_theme_font_size_override("font_size",13)
		favour.disabled = locked or state.turn != 0
		favour.tooltip_text = friend.name + " · " + friend.favour + " once this deal."
	draw_drink_tray()
	draw_item_slot(signature)
	var cards: Array = state.table
	var columns := mini(13 if cards.size() > 36 else 12 if cards.size() > 20 else 10, maxi(1, cards.size()))
	@warning_ignore("integer_division")
	var rows: int = (cards.size() + columns - 1) / columns
	var scale := minf(TABLE_AREA.size.x / (columns * (CARD_SIZE.x + 2)),
		minf(1.26 if cards.size() <= 6 else 1.0, TABLE_AREA.size.y / (maxi(1, rows) * (CARD_SIZE.y + 5))))
	var stride := (CARD_SIZE.x + 2) * scale
	var stock_badge := Rect2(stock_position + Vector2(-STOCK_BADGE_SIZE.x / 2, STOCK_SIZE.y / 2 + 4), STOCK_BADGE_SIZE)
	# Shift a packed layout only as far as needed to clear the stock, at the same scale and spacing.
	var play_area := TABLE_AREA
	var row_right := play_area.get_center().x + (stride * (columns - 1) + CARD_SIZE.x * scale) / 2.0
	play_area.position.x -= ceilf(maxf(0.0, row_right + STOCK_CLEARANCE - stock_badge.position.x))
	for index in range(cards.size()):
		@warning_ignore("integer_division")
		var row: int = index / columns
		var count := mini(columns, cards.size() - row * columns)
		var x := play_area.get_center().x + ((index % columns) - (count - 1) / 2.0) * stride
		var y := play_area.get_center().y + (row - (rows - 1) / 2.0) * (CARD_SIZE.y + 5) * scale
		var item: Dictionary = cards[index]
		card_positions[item.id] = Vector2(x, y)
		var widget := card_widget(board, item, Vector2(x, y), scale, selected.has(item),
			func(): select_table(item))
		widget.set_meta("pad_zone","felt")
		card_views[item.id] = widget
		widget.visible = not undealt.has(item.id)
		widget.disabled = locked or state.turn != 0 or not state.result.is_empty()
	var gesture := CardSelection.new()
	gesture.setup(board, play_area, cards, cards.map(func(item): return card_views[item.id]), selected,
		func(): return not locked and game.state.turn == 0 and game.state.result.is_empty() and not is_instance_valid(overlay),
		func(value):
			selected = value
			render())
	var stock_art := texture_at(board, back_art, Rect2(stock_position - STOCK_SIZE / 2, STOCK_SIZE))
	stock_art.name = "DrawStock"
	var deal_ended: bool = not state.result.is_empty()
	stock_art.visible = not deal_ended and (not state.deck.is_empty() or not undealt.is_empty())
	var stock: String = "ENDED" if deal_ended else "%d LEFT" % state.deck.size()
	HUD.plate(board, stock_badge, HUD.WALNUT, HUD.BRASS).name = "StockBadge"
	var stock_label := label_at(board, stock, stock_badge.grow(-2), 10, INK, true)
	stock_label.name = "CardsRemaining"
	stock_label.mouse_filter = Control.MOUSE_FILTER_PASS
	stock_label.tooltip_text = "Deal ended" if deal_ended else "Final hand · no cards left to deal" if state.deck.is_empty() else "%d cards left to deal" % state.deck.size()
	if cards.is_empty():
		label_at(board, "TABLE EMPTY", Rect2(389, 287, 182, 53), 18, Color("#8cb4a6"), true)

	var human: Dictionary = state.players[0]
	var accent := FrontSettings.accent_colour((game.state.quick_player if game.is_classic() else game.profile).get("accent", 0))
	var equipped := game.equipped_collectible()
	if (game.story_available() and not game.persona_id().is_empty()) or (game.is_guest_duel() and game.state.visitor_duel.get("perspective", -1) >= 0):
		accent = actor_accent(human.name)
	if equipped.get("kind") == "style":
		accent = Color(equipped.tint)
	var hand_origin := HAND_TRAY.position
	HUD.plate(board,HAND_TRAY,HUD.LACQUER,HUD.BRASS if your_turn else HUD.BRONZE).name = "HandTray"
	HUD.rule(board,Rect2(hand_origin+Vector2(173,15),Vector2(184,1)))
	HUD.rule(board,Rect2(hand_origin+Vector2(311,29),Vector2(1,58)))
	var avatar := Rect2(hand_origin+Vector2(10,32),CharacterSprites.PORTRAIT_SIZE)
	portrait_frame(avatar, accent)
	var portrait := character_art.texture(human.name, "portrait") if not game.is_classic() and (not game.persona_id().is_empty() or game.is_guest_duel()) else null
	var badge := texture_at(board, portrait if portrait else original_portrait(), avatar)
	game.Asylum.apply_appearance(game,badge)
	badge.set_meta("character", human.name)
	badge.set_meta("pose","portrait")
	PlayerSheet.portrait_target(board,avatar,open_player_sheet,not player_sheet_available())
	hand_labels[0] = label_at(board,hand_caption(0),Rect2(hand_origin+Vector2(11,5),Vector2(154,21)),16,INK)
	draw_collectible(equipped)
	pile_positions[0] = hand_origin + Vector2(342,44)
	draw_pile(0, human.pile.size(), pile_scores[0])
	seat_positions[0] = hand_origin + Vector2(187,58)
	for index in range(human.hand.size()):
		var card: Dictionary = human.hand[index]
		var center := hand_origin + Vector2(96 + index * 57, 58)
		card_positions[card.id] = center
		var widget := card_widget(board, card, center, .9, playing == card, func(): select_hand(card))
		gesture.register_hand(widget,func(targets):
			playing = card
			selected = targets
			render())
		widget.set_meta("pad_zone","hand")
		var slot := "0:" + str(index)
		hand_views[slot] = widget
		widget.visible = not undealt.has(slot)
		widget.disabled = locked or state.turn != 0 or not state.result.is_empty()

	var sign_id := game.Following.setting(game)
	if sign_id!="" and state.get("social_turns",0)==0 and not locked and state.turn==0 and playing.is_empty():
		var ask := button(board,game.Following.SETTINGS[sign_id].title+"?",Rect2(367,173,226,27),open_place_setting.bind(sign_id))
		ask.add_theme_font_size_override("font_size",14)
		ask.tooltip_text="The server is laying the private table. Speak to them or play your hand."
	draw_hud()
	if coaching():
		draw_coach()

	if claim_on_hud():
		var claim := button(board,"CLAIM VICTORY",Rect2(154,PLAY_ACTION_Y,124,PLAY_ACTION_HEIGHT),func():
			if game.claim_victory():
				save_state()
				render()
				finish_presentation())
		claim.disabled = locked or state.turn != 0
		claim.name = "ClaimVictoryAction"
		claim.add_theme_font_size_override("font_size",14)
		HUD.style_action(claim,HUD.ActionStyle.PLAY)
		claim.tooltip_text = "Claim the target now. An incorrect claim forfeits the game."
	if game.story_available() and not state.get("practice",false):
		draw_table_journal(true)
	if game.story_available() and not game.match_in_progress():
		draw_present_patrons()
		var event := game.current_event()
		var event_status: String = event.get("status", "")
		if event_status == "quest":
			bounded_text(board, "SIDE QUEST · " + event.outcome, Rect2(154, 399, 125, 51), 13, GOLD)
		var notices: Array = game.visitor_status()
		var start_y := 452 if event_status == "quest" else 408
		var shown := 1 if event_status == "quest" else 2
		for i in range(mini(shown, notices.size())):
			bounded_text(board, notices[i], Rect2(154, start_y + 35 * i, 125, 34), 12, GOLD)
		if event_status in ["completed", "resolved"] and not state.get("notice", "").is_empty():
			button(board, "QUEST COMPLETE" if event_status == "completed" else "VENUE EVENT",
				Rect2(766,401,170,PLAY_ACTION_HEIGHT),open_event,event_status == "completed")
	if not state.result.is_empty():
		draw_result()
	elif not locked and state.turn == 0 and not state.get("awaiting_claim", false):
		draw_actions()
	elif state.get("awaiting_claim",false):
		footer_hint("Claim victory to finish the match")
	elif opponent_turn:
		footer_hint("%s is playing" % Emphasis.Speech.display_name(state.players[state.turn].name),false,seat_accent(state.turn))
	else:
		footer_hint("Dealing cards" if not undealt.is_empty() else "Resolving play")
	if save_error:
		label_at(board, "SAVE UNAVAILABLE", Rect2(22, 63, 140, 20), 12, GOLD)
	layout_edge_controls()
	refresh_objective_display()
	update_soundtrack()

func refresh_quest_objective() -> void:
	tracked_step = Tracker.presentation(game)
	refresh_objective_display()

func refresh_objective_display() -> void:
	if game.state.has("film_resume") or is_instance_valid(overlay):
		var tracker := board.get_node_or_null("TrackedObjective") as Control
		if tracker: tracker.hide()
		return
	var band := get_node("HeaderBand") as Control
	Tracker.display(board,game,tracked_step,band.size.y,open_tracked_thread,not locked)

func portrait_target(parent: Control, area: Rect2, description: String, action: Callable) -> Button:
	var target := Button.new()
	target.position = area.position
	target.size = area.size
	target.tooltip_text = description
	target.accessibility_name = description
	target.add_theme_stylebox_override("normal", box(Color.TRANSPARENT, Color.TRANSPARENT))
	target.add_theme_stylebox_override("disabled", box(Color.TRANSPARENT, Color.TRANSPARENT))
	target.add_theme_stylebox_override("hover",HUD.frame(Color("#ffe8be15"),HUD.BRASS))
	target.add_theme_stylebox_override("pressed",HUD.frame(Color("#ffe8be24"),HUD.BRASS))
	target.add_theme_stylebox_override("focus",HUD.focus_frame())
	target.pressed.connect(action)
	parent.add_child(target)
	return target

func room_contact(rows: VBoxContainer, actor: String, speak: Callable) -> void:
	var tile := dialogue_reply(rows,"Speak to " + Emphasis.Speech.display_name(actor),speak)
	var busy := game.NightRoster.busy(game,actor,game.venue().id)
	if not busy.is_empty():
		tile.text = Emphasis.Speech.display_name(actor)+" · performing"
		tile.tooltip_text = busy
		tile.accessibility_name = busy
		tile.disabled = true
	elif not game.match_in_progress():
		var notice := quest_notice(actor)
		if not notice.is_empty(): QuestIndicators.quest(tile,notice)
	var profile := character_art.texture(actor,"portrait")
	if profile:
		tile.icon = profile
		tile.expand_icon = true
		tile.add_theme_constant_override("icon_max_width",48)
		tile.custom_minimum_size.y = 52

func draw_present_patrons(at_house_table: Array = []) -> void:
	if game.match_in_progress(): return
	var site: String = game.venue().id
	var crew: Dictionary = game.staff.crew(game)
	var bar: Array = []
	var visitors: Array = []
	var seen := at_house_table.duplicate()
	for role: String in ["bar","server"]:
		var actor: String = crew.get(role,"")
		if actor.is_empty() or actor in seen or not game.patron_available(actor) or not game.at_night_post(actor,site): continue
		seen.append(actor)
		bar.append({"actor":actor,"open":visit_staff_portrait.bind(role == "server")})
	if not campaign_floor_actor.is_empty() and campaign_floor_actor not in seen:
		seen.append(campaign_floor_actor)
		visitors.append({"actor":campaign_floor_actor,"open":open_floor_campaign_scene})
	var local: Dictionary = game.Requests.local_call(game)
	if not local.is_empty():
		var actor: String = game.Requests.LOCAL_OFFERS[local.kind].actor
		if actor not in seen:
			seen.append(actor)
			bar.append({"actor":actor,"open":open_local_portrait.bind(local.kind)})
	for event in game.pending_venue_events():
		var actor: String = event.speaker
		if actor in seen or not game.patron_available(actor) or not game.at_night_post(actor,site): continue
		seen.append(actor)
		visitors.append({"actor":actor,"open":open_floor_event.bind(event)})
	var appointment := game.table_encounter()
	if appointment.get("status","") == "pending":
		var actor: String = game.social_actor(appointment.actor)
		if actor not in seen and game.patron_available(actor) and game.at_night_post(actor,site):
			seen.append(actor)
			visitors.append({"actor":actor,"open":open_floor_appointment})
	var roster := game.visitor_guests()
	var rare := game.guests.present(game)
	if rare != "": roster.append(rare)
	for id: String in roster:
		var patron: Dictionary = game.guests.cast[id] if game.guests.cast.has(id) else game.visitors.npc(id)
		var actor: String = patron.get("name","")
		if actor.is_empty() or actor in seen or not game.patron_available(actor,id): continue
		seen.append(actor)
		visitors.append({"actor":actor,"open":open_bar_guest.bind(id)})
	for actor: String in game.off_duty_cast(site):
		if actor in seen or not game.off_duty_contact(actor,site): continue
		seen.append(actor)
		visitors.append({"actor":actor,"open":open_floor_contact.bind(actor)})
	for index in visitors.size():
		var visitor: Dictionary = visitors[index]
		var notice := quest_notice(visitor.actor)
		visitor.order = index
		visitor.priority = 4 if visitor.actor == campaign_floor_actor else 3 if notice.get("symbol","") == "?" else 2 if not notice.is_empty() else 0
		if visitor.priority == 0 and game.opening_companion_contact(visitor.actor,site): visitor.priority = 1
	visitors.sort_custom(func(left,right): return left.priority > right.priority if left.priority != right.priority else left.order < right.order)
	if bar.size() < 4 and visitors.size() > 1:
		bar.append(visitors.pop_front())
	while bar.size() < 4 and visitors.size() > 4:
		bar.append(visitors.pop_front())
	draw_portrait_group("AT THE BAR",bar,21)
	draw_portrait_group("VISITORS",visitors,821)

func open_floor_contact(actor: String) -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay): return
	var site: String = game.venue().id
	if not game.off_duty_contact(actor,site) or not game.NightRoster.busy(game,actor,site).is_empty(): return
	story_overlay()
	off_duty_conversation(actor,close_collection)

func open_floor_campaign_scene() -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay) or not game.Ninth.pending(game): return
	if not campaign_floor_actor.is_empty(): game.NightRoster.see(game,campaign_floor_actor,game.venue().id)
	story_overlay()
	overlay.set_meta("campaign_from_floor",true)
	draw_ninth_seat()

func open_floor_event(event: Dictionary) -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay) or not game.pending_venue_events().has(event): return
	story_overlay()
	if event.get("rematch",false) and game.ordinary_off_duty_contact(event.speaker,game.venue().id):
		off_duty_conversation(event.speaker,close_collection)
	else:
		draw_event(event)

func open_floor_appointment() -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay) or game.table_encounter().get("status","") != "pending": return
	story_overlay()
	game.meet_table_visitor()
	draw_table_encounter()

func visit_staff_portrait(server: bool) -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay): return
	story_overlay()
	draw_staff(server)

func open_local_portrait(kind: String) -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay): return
	story_overlay()
	match kind:
		"marnie": draw_boiler_pass()
		"leon": off_duty_conversation("Leon Bellamy",close_collection)
		"mae": off_duty_conversation("Mae Orr",close_collection)

func draw_portrait_group(title: String, people: Array, x: float) -> void:
	if people.is_empty(): return
	var two_rows := people.size() > 2
	HUD.plate(board,Rect2(x,347,119,134 if two_rows else 89),HUD.LACQUER,HUD.BRONZE)
	label_at(board,title,Rect2(x+3,349,113,17),13,GOLD,true)
	for index in mini(people.size(),4):
		var person: Dictionary = people[index]
		var area := Rect2(Vector2(x+6+index%2*56,371+floori(index/2.0)*55),CharacterSprites.PORTRAIT_SIZE)
		portrait_frame(area,actor_accent(person.actor))
		character_sprite(board,person.actor,"portrait",area)
		draw_contact_target(person.actor,area,person.open)

func draw_contact_target(actor: String, area: Rect2, open: Callable) -> void:
	game.NightRoster.see(game,actor,game.venue().id)
	var busy := game.NightRoster.busy(game,actor,game.venue().id)
	var notice := quest_notice(actor) if busy.is_empty() else {}
	var hint := busy if not busy.is_empty() else "Speak to " + Emphasis.Speech.display_name(actor)
	if not notice.is_empty(): hint += " · "+notice.tip
	var target := portrait_target(board,area,hint,venue_contact_action(actor,open))
	target.set_meta("room_contact",actor)
	target.disabled = locked or game.match_in_progress() or not busy.is_empty()
	if notice.is_empty(): return
	var badge := QuestIndicators.badge(notice.symbol,notice.colour,23)
	badge.position = Vector2(area.end.x-20,area.position.y-3)
	badge.set_meta("quest_actor",actor)
	board.add_child(badge)
	target.accessibility_description = QuestIndicators.caption(notice.symbol,notice.colour) + ". " + notice.tip

func venue_contact_action(actor: String, ordinary: Callable) -> Callable:
	if not game.story_available(): return ordinary
	if not campaign_floor_actor.is_empty() and actor == campaign_floor_actor: return open_floor_campaign_scene
	var local: Dictionary = game.Requests.local_call(game)
	if not local.is_empty() and game.Requests.LOCAL_OFFERS[local.kind].actor == actor:
		return open_local_portrait.bind(local.kind)
	if actor == "Nell" and game.Ninth.LastCarriage.at_platform(game):
		return draw_last_carriage
	for event in game.pending_venue_events():
		if event.speaker == actor: return open_floor_event.bind(event)
	var appointment := game.table_encounter()
	if appointment.get("status","") == "pending" and game.social_actor(appointment.actor) == actor:
		return open_floor_appointment
	return ordinary

const QuestIndicators = preload("res://scripts/quest_indicators.gd")

func quest_notice(actor: String) -> Dictionary:
	if not game.story_available() or game.match_in_progress(): return {}
	if not campaign_floor_actor.is_empty() and actor == campaign_floor_actor:
		return {"symbol":"?","colour":QuestIndicators.CAMPAIGN,"tip":game.Ninth.SCENES[game.venue().id].title}
	if actor == "Bess Snow" and game.Asylum.can_show_coat_ticket(game):
		return {"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":"Show Bess the Asylum’s half-ticket."}
	if not game.patron_available(actor) or game.Social.refuses(game,actor): return {}
	var site: String = game.venue().id
	if not game.NightRoster.busy(game,actor,site).is_empty(): return {}
	if actor == "Nell" and game.Ninth.LastCarriage.at_platform(game):
		return {"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":game.Ninth.LastCarriage.TITLE}
	if game.lantern_interview_available(site) and game.LANTERN_INQUIRY[site][0] == actor and game.LANTERN_STAGES.find(site) == int(game.apartment().get("lantern_inquiry",0)):
		return {"symbol":"!","colour":QuestIndicators.CAMPAIGN,"tip":"The Lantern raid"}
	var local_case := LocalInvestigations.notice(game,actor,site)
	if not local_case.is_empty(): return local_case
	var investigation := CrateInvestigation.prompt(game,actor)
	if investigation.get("id","") not in ["","aftermath"]:
		return {"symbol":"?" if investigation.id == "report" else "!","colour":QuestIndicators.OPTIONAL,"tip":CrateInvestigation.TITLE}
	var ringside := Ringside.prompt(game,actor)
	if not ringside.is_empty() and ringside[0] not in ["after","ivy_reply"]:
		return {"symbol":"?" if ringside[0] == "report" else "!","colour":QuestIndicators.OPTIONAL,"tip":Ringside.TITLE}
	var wash_ticket := WashTicket.prompt(game,actor)
	if not wash_ticket.is_empty() and wash_ticket[0] != "after":
		return {"symbol":"?" if wash_ticket[0] == "report" else "!","colour":QuestIndicators.OPTIONAL,"tip":WashTicket.TITLE}
	if actor == "The purser" and site == "carriage" and game.NightMail.inquiry_active(game):
		var mail := game.NightMail.book(game)
		if mail.get("heard",false) and not mail.has("choice"):
			return {"symbol":"?" if mail.has("scorer_statement") else "!","colour":QuestIndicators.OPTIONAL,"tip":"The disputed sweep"}
	if not ClockCase.next_topic(game,actor).is_empty():
		return {"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":ClockCase.TITLE}
	var local: Dictionary = game.Requests.local_call(game)
	if not local.is_empty() and game.Requests.LOCAL_OFFERS[local.kind].actor == actor:
		return {"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":local.subject}
	if site == "cellar" and actor == "Nell" and (game.CellarLife.available(game,"bus") or game.CellarLife.bus_ready(game)):
		var ready: bool = game.CellarLife.bus_ready(game)
		return {"symbol":"?" if ready else "!","colour":QuestIndicators.OPTIONAL,"tip":"The stop by the laundry"}
	for event in game.pending_venue_events():
		if event.speaker == actor and event.type in ["quest","help"]:
			return {"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":event.title}
	var appointment := game.table_encounter()
	if appointment.get("status","") == "pending" and appointment.has("lead") and game.social_actor(appointment.actor) == actor:
		return {"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":appointment.title}
	return {}

func draw_patron_target(id: String, visitor: Dictionary, area: Rect2) -> void:
	draw_contact_target(visitor.name,area,open_bar_guest.bind(id))

func open_bar_guest(id: String) -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay): return
	if game.guests.cast.has(id):
		if game.guests.present(game) == id:
			story_overlay()
			draw_engagement(id)
	else: open_visitors(id)

func actor_accent(actor: String) -> Color:
	return Emphasis.Speech.colour(actor,game)

func seat_accent(seat: int) -> Color:
	if seat == 0 and not (game.is_guest_duel() and game.state.visitor_duel.get("perspective",-1) >= 0):
		return Emphasis.Speech.player_colour(game)
	var accent := actor_accent(game.state.players[seat].name)
	if seat == 1 and game.Ladder.fixture_active(game):
		var reward: String = game.Ladder.title_deck(game,game.state.ladder_fixture)
		return card_art.deck_accent(reward,accent)
	return accent

func wrap_table_comment(text: String) -> String:
	var words := text.split(" ",false)
	if words.size() > 10:
		# Prefer a complete short sentence when a reaction has a second thought.
		var sentence := ""
		for word in words:
			sentence += (" " if sentence != "" else "") + word
			if sentence.split(" ").size() > 10: break
			if word.ends_with(".") or word.ends_with("?") or word.ends_with("!"):
				text = sentence
				break
		if text.split(" ",false).size() > 10: return ""
	words = text.split(" ",false)
	if words.size() > 5:
		var split_at := ceili(words.size()/2.0)
		text = " ".join(words.slice(0,split_at)) + "\n" + " ".join(words.slice(split_at))
	return text

func show_remark(seat: int, actor: String, text: String, duration := TableReactions.DISPLAY_MS) -> void:
	if not table_comments_enabled(): return
	text = wrap_table_comment(text)
	if text.is_empty(): return
	waiting_remarks.append({"seat":seat, "actor":actor, "text":text, "duration":duration})
	if remarks.is_empty(): next_remark()

func next_remark() -> void:
	if waiting_remarks.is_empty(): return
	var entry: Dictionary = waiting_remarks.pop_front()
	var seat: int = entry.seat
	var generation := speech_generation
	entry.expires = Time.get_ticks_msec() + entry.duration
	remarks[seat] = entry
	if speech_anchors.has(seat):
		draw_remark(seat, entry.actor, speech_anchors[seat], seat_accent(seat))
	get_tree().create_timer(entry.duration / 1000.0).timeout.connect(func():
		if generation != speech_generation: return
		remarks.erase(seat)
		var caption := board.get_node_or_null("Speech%d" % seat)
		if caption:
			board.remove_child(caption)
			caption.queue_free()
		next_remark())

func speak_opening() -> void:
	if not table_comments_enabled() or game.state.get("table_open_spoken",false) or game.state.get("practice",false): return
	if game.Ladder.at_tide(game) and game.Ladder.Story.active(game): return
	game.state.table_open_spoken = true
	if (game.is_classic() and game.state.level > 1) or game.state.get("visitor_duel",{}).get("round",1) > 1: return
	var lines := reactions.opening(game)
	for line in lines:
		if not game.tournament_series().is_empty():
			var introduced: Dictionary = game.state.series.get_or_add("introduced",{})
			if introduced.has(line.actor): continue
			introduced[line.actor] = true
		var greeting := game.opening_greeting(line.actor,"",line.text)
		show_remark(line.seat,line.actor,greeting if greeting != "" else line.text,3200)
	save_error = game.save_move() != OK

func draw_remark(seat: int, actor: String, anchor: Vector2, accent: Color) -> void:
	if is_instance_valid(overlay): return
	var entry: Dictionary = remarks.get(seat, {})
	if entry.get("actor", "") != actor or entry.get("expires", 0) <= Time.get_ticks_msec(): return
	var caption := label_at(board,entry.text,Rect2(anchor,Vector2(220,1)),13,accent.lightened(.25),true)
	caption.name = "Speech%d" % seat
	caption.set_meta("seat_speech",true)
	caption.z_index = 3
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_override("font",PIXEL)
	caption.add_theme_color_override("font_outline_color",Color("#181624"))
	caption.add_theme_constant_override("outline_size",3)
	caption.add_theme_color_override("font_shadow_color",Color("#181624"))
	caption.add_theme_constant_override("shadow_offset_x",1)
	caption.add_theme_constant_override("shadow_offset_y",1)
	caption.size.y = caption.get_line_count() * (caption.get_line_height()+caption.get_theme_constant("line_spacing"))
	caption.accessibility_name = Emphasis.Speech.display_name(actor) + ": " + entry.text
	keep_sweep_warning_clear(caption)

func keep_sweep_warning_clear(caption: Control) -> void:
	var warning := board.get_node_or_null("SweepWarning") as Control
	if warning and caption.get_rect().intersects(warning.get_rect()): caption.hide()

func draw_furniture(appearance: Dictionary, bounds: Rect2) -> void:
	var style: String = appearance.table
	var frame := Furniture.frame(style,bounds)
	var filter := Stage.scaled_art_filter(texture_filter)
	var supports := Furniture.base_texture(style)
	if supports:
		var base := texture_at(board,supports,Furniture.base_frame(style,frame))
		base.name = "TableBase"
		base.texture_filter = filter
	var surface := texture_at(board,Furniture.texture(style),frame)
	surface.name = "PlayingSurface"
	surface.texture_filter = filter
	Furniture.apply_felt(surface,style,appearance.felt)

func draw_venue_rail(appearance: Dictionary) -> void:
	label_at(board,appearance.name,Rect2(22,1,570,29),25,INK)
	label_at(board,game.venue().type,Rect2(24,29,560,20),15,Color("#dec0a3"))
	var actions := button(board,"ACTIONS",Rect2(831,11,109,32),open_table_menu)
	HUD.style_action(actions,HUD.ActionStyle.QUIET)
	actions.tooltip_text = "Open the case file, private invitations or the story journal."
	if game.story_available():
		var avatar := Rect2(773,6,43,43)
		portrait_frame(avatar,FrontSettings.accent_colour(game.profile.get("accent",0)))
		game.Asylum.apply_appearance(game,texture_at(board,PlayerSheet.portrait(game),avatar))
		PlayerSheet.portrait_target(board,avatar,open_player_sheet,not player_sheet_available())
	HUD.plate(board,FOOTER_FRAME,HUD.LACQUER,HUD.BRASS).name = "VenueFooter"
	var venue_id: String = game.venue().id
	var campaign_scene: bool = game.Ninth.pending(game) and not game.state.has("victory_reward")
	if campaign_scene:
		campaign_floor_actor = game.Ninth.chapter_floor_speaker(game,venue_id)
	draw_furniture(appearance,Furniture.VENUE_FRAME)
	label_at(board,"HOUSE TABLE",Rect2(357,409,246,30),16,INK,true)

	var cleared := game.cleared_venue()
	var names: Array[String] = []
	if not cleared:
		for rival in game.state.players.slice(1):
			if game.patron_available(rival.name,game.backstories.ids.get(rival.name,"")) and game.at_night_post(rival.name,game.venue().id) and rival.name not in names and game.NightRoster.busy(game,rival.name,game.venue().id).is_empty():
				names.append(rival.name)
	for visitor in game.floor_patrons():
		if visitor.name not in names and game.NightRoster.busy(game,visitor.name,game.venue().id).is_empty(): names.append(visitor.name)
	if not campaign_floor_actor.is_empty(): names.erase(campaign_floor_actor)
	if is_instance_valid(spectator) and (names.size() < 2 or not spectator.actors.all(func(actor): return actor in names)):
		board.remove_child(spectator)
		spectator.queue_free()
		spectator = null
	if names.size() >= 2:
		if not is_instance_valid(spectator):
			spectator = VenueSpectator.new()
			spectator.name = "VenueSpectator"
			board.add_child(spectator)
			spectator.start(func(card): return card_art.face(styled_deck,card),back_art,not reduced_motion(),names.duplicate())
		else:
			board.move_child(spectator,board.get_child_count()-1)
			spectator.set_motion(not reduced_motion())
		spectator.suspend(is_instance_valid(overlay))
		var patrons := game.visitor_guests()
		for index in 2:
			var actor: String = spectator.actors[index]
			game.NightRoster.see(game,actor,game.venue().id)
			var area := Rect2(211+index*299,108,48,48)
			portrait_frame(area,actor_accent(actor))
			character_sprite(board,actor,"portrait",area)
			label_at(board,actor,Rect2(area.end.x+8,area.position.y+5,166,32),16,actor_accent(actor))
			if game.off_duty_contact(actor,game.venue().id):
				draw_contact_target(actor,area,open_floor_contact.bind(actor))
				continue
			for id in patrons:
				var patron := game.visitors.npc(id)
				if patron.name == actor: draw_patron_target(id,patron,area)
	draw_present_patrons(spectator.actors if is_instance_valid(spectator) else [])
	if campaign_scene and campaign_floor_actor.is_empty():
		var title: String = game.Ninth.SCENES.get(venue_id,{}).get("title","The final offer")
		var follow_up := button(board,title,Rect2(265,448,430,40),open_floor_campaign_scene)
		QuestIndicators.quest(follow_up,{"symbol":"?","colour":QuestIndicators.CAMPAIGN,"tip":"Continue the campaign after the match."})
	var site: String = game.venue().id
	var district: int = game.Circuit.district(site)
	if game.Overseas.bandstand(game):
		var bandstand := button(board,"Listen to the visiting pianist",Rect2(22,219,190,46),listen_to_coda.bind(close_collection))
		bandstand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bandstand.tooltip_text = "Listen to Odette Bell’s set at the bandstand."
	var doors: PackedStringArray = []
	if game.circuit_access(district):
		if game.at_private_room(district): doors.append(game.Circuit.ROOMS[district][0])
		if game.Circuit.ANNEXES.has(site) and game.venue_reached(site) and (not game.PrivateAccess.protected_room(game,site) or game.PrivateAccess.discovered(game)):
			doors.append(game.Circuit.ANNEXES[site][0])
		for index in doors.size():
			var title := doors[index]
			var door := button(board,title,Rect2(806,239+index*52,134,49),visit_private_entrance.bind(district,title))
			door.add_theme_font_size_override("font_size",15)
			door.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			door.tooltip_text = "Approach " + title + ". The organiser checks admission inside."
	var reservations := game.story_available() and not local_invitations().is_empty()
	if reservations:
		var entrance := button(board,game.Evenings.ENTRANCE,Rect2(806,239+doors.size()*52,134,49),visit_reserved_tables)
		entrance.add_theme_font_size_override("font_size",15)
		entrance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entrance.tooltip_text = "Approach the seats set aside for this venue’s invitations."
	if game.Ninth.ash_entrance_known(game):
		var door := button(board,game.Ninth.ASH_DOOR,Rect2(806,239+(doors.size()+int(reservations))*52,134,49),draw_ash_meeting)
		door.add_theme_font_size_override("font_size",15)
		door.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		door.tooltip_text = game.Ninth.ash_meeting_lead(game)
		if game.Ninth.ash_at_door(game):
			QuestIndicators.quest(door,{"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":"Lionel is waiting at the service door."})
	if ClockCase.records_available(game):
		var records := button(board,ClockCase.NOTICE,Rect2(22,276,190,42),inspect_shift_records)
		QuestIndicators.quest(records,{"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":"Read the records by the Night Mail service hatch."})
	var floor_records := LocalInvestigations.files_at(game,site)
	if not floor_records.is_empty():
		var y := 220 if ClockCase.records_available(game) else 276
		var entry: Dictionary = floor_records[0]
		var action := read_local_case_file.bind(entry) if floor_records.size() == 1 else look_at_local_records.bind(floor_records)
		var document := button(board,entry.caption if floor_records.size() == 1 else "Inspect the papers",Rect2(22,y,190,49),action)
		document.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		document.add_theme_font_size_override("font_size",15)
		QuestIndicators.quest(document,{"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":LocalInvestigations.definitions()[entry.id].title if floor_records.size() == 1 else "Papers relevant to your investigations."})
	if cleared:
		var practice := button(board,"FRIENDLY MATCH",Rect2(628,11,194,32),draw_friendly_tables)
		practice.tooltip_text = "Practice the local rules against a present opponent. No stake or rewards."
	if cleared and names.is_empty():
		label_at(board,"No opponents on the public floor right now.",Rect2(242,267,476,44),17,INK,true)
	elif cleared and names.size() == 1:
		label_at(board,names[0] + " is free for a friendly deal.",Rect2(242,267,476,44),17,INK,true)
	if game.story_available(): draw_table_journal(false)

	if game.Ninth.LastCarriage.at_platform(game):
		var platform := button(board,"PLATFORM APPOINTMENT",Rect2(219,FOOTER_Y-48,254,38),draw_last_carriage)
		QuestIndicators.quest(platform,{"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":"Meet Nell before the last carriage pulls away."})
	var bar := button(board,"VISIT BAR",Rect2(219,FOOTER_Y,162,FOOTER_HEIGHT),visit_bar)
	bar.tooltip_text = "Visiting the bar forfeits your active match." if game.match_in_progress() else "Talk to the bartender and see who’s here."
	var ranked: bool = cleared and game.state.result.is_empty() and not game.match_in_progress() and not game.state.get("title_notice",false)
	var finished: bool = game.state.result in ["cleared","won"] and not game.is_guest_duel()
	var opponents := ", ".join(game.state.players.slice(1).map(func(p): return str(p.name)))
	var fixture := "Qualifier"
	if finished:
		fixture = "Venue cleared"
		opponents = "Leave the venue when you’re ready"
	elif not game.public_runoff_opponent().is_empty():
		fixture = "Heads-up runoff"
		opponents = game.public_runoff_opponent()
	elif not game.boss().is_empty():
		fixture = "Title match"
	elif ranked:
		fixture = "Ranked replay"
	if game.match_in_progress(): fixture = "Saved deal"
	var fixture_note := "Couldn’t save this table. Try again." if save_error else fixture + " · " + opponents
	var fixture_line := bounded_text(board,fixture_note,Rect2(273,FOOTER_Y-54,461,50),16,GOLD)
	fixture_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if game.Ninth.LastCarriage.at_platform(game): fixture_line.position.y -= 37
	if not finished:
		var seat := button(board,"TAKE YOUR SEAT",Rect2(390,FOOTER_Y,181,FOOTER_HEIGHT),take_venue_seat,true)
		HUD.style_action(seat,HUD.ActionStyle.PRIMARY)
		var attendance := game.public_seat_wait()
		var membership := game.membership_seat_notice(game.venue().id)
		if not attendance.is_empty():
			seat.disabled = true
			seat.tooltip_text = attendance
		elif not membership.is_empty():
			seat.tooltip_text = membership
		elif game.state.result == "lost" or game.state.get("return_after_loss",false):
			seat.tooltip_text = "Play the next " + fixture.to_lower() + " at this venue."
		elif game.match_in_progress():
			seat.tooltip_text = "Resume your saved deal."
		else:
			seat.tooltip_text = "Start a ranked replay. Campaign replay rewards apply." if ranked else "Your opponents are booked for this campaign match."
	var exit := button(board,"LEAVE VENUE",Rect2(580,FOOTER_Y,162,FOOTER_HEIGHT),exit_match)
	HUD.style_action(exit,HUD.ActionStyle.QUIET)
	exit.tooltip_text = "Leaving forfeits your active match." if game.match_in_progress() else "Return to the World Map."
	if finished: exit.tooltip_text = "Finish the evening’s business and return to the World Map."
	if not game.state.get("standings",[]).is_empty() or not last_public_result().is_empty():
		button(board,"LAST RESULT",Rect2(753,FOOTER_Y,185,FOOTER_HEIGHT),show_last_public_result).tooltip_text = "Read the standings and payout from your previous public game here."
	if game.state.level == game.frontier() and not cleared and not finished and not game.match_in_progress():
		preload("res://scripts/campaign_lessons.gd").placed_tip(game,board,"venue",Rect2(22,48,563,57))
	if not is_instance_valid(overlay): bar.grab_focus()

func draw_ash_meeting() -> void:
	if locked or not game.Ninth.ash_entrance_known(game): return
	if not is_instance_valid(overlay): story_overlay()
	if not game.Ninth.ash_at_door(game):
		focus_dialogue([{"text":game.Ninth.ash_meeting_lead(game)}],"BACK TO THE VENUE",close_collection)
		return
	var speaker := "Lionel Ash"
	var invitation := "Lionel passes the next tune’s cue to the relief player and holds the service door ajar. Beyond him an applicant flattens name cards with the back of a teaspoon. ‘There’s a place if you want it. Once they start, I’m shutting this door.’"
	var replies := cellar_story(speaker,invitation,close_collection)
	var copying: bool = game.Ninth.record(game).ash_intent == "infiltrate"
	var action := "Leave the register unsigned and copy the diagram." if copying else "Sign the register and stay for the initiation."
	var decision := dialogue_reply(replies,action,func():
		var previous := game.profile.duplicate(true)
		if not game.Ninth.attend_ash_meeting(game): return
		game.NightRoster.see(game,speaker,game.Ninth.ASH_SITE)
		save_state()
		if save_error:
			game.profile = previous
			game.capture_snapshot()
			focus_dialogue([{"speaker":speaker,"text":"Your decision couldn’t be saved. The register is still open."}],"BACK",draw_ash_meeting)
			return
		focus_dialogue([{"speaker":speaker,"text":game.Ninth.ash_result(game)}],"BACK TO THE VENUE",func():
			close_collection()
			render()))
	QuestIndicators.decision(decision)

func draw_last_carriage(feedback := "") -> void:
	var rescue = game.Ninth.LastCarriage
	if not rescue.at_platform(game) and feedback.is_empty(): return
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	conversation_stage("Nell" if feedback.is_empty() else "")
	label_at(overlay,rescue.TITLE,Rect2(390,83,512,46),26,GOLD)
	var body := story_column(Rect2(390,145,511,195))
	var choices := dialogue_rows(Rect2(390,348,515,166))
	if not feedback.is_empty():
		story_paragraph(body,"",feedback)
		dialogue_reply(choices,"Back to the venue",close_collection).grab_focus()
		return
	game.NightRoster.see(game,"Nell","carriage")
	var stage: String = rescue.book(game).stage
	if stage == "offered":
		story_paragraph(body,"Nell","The train stopped beyond the lamp last time. June found the band’s old call sheet, with the minute written on the back. I couldn’t reach Len alone. If you’ll come as far as the lamp, he might hear me.")
		dialogue_reply(choices,"I’ll help you look for Len.",answer_last_carriage.bind("accept")).grab_focus()
		var decline := dialogue_reply(choices,"I can’t help with this.",answer_last_carriage.bind("withdraw"))
		QuestIndicators.decision(decline)
		dialogue_reply(choices,"Back to the venue",close_collection)
		return
	story_paragraph(body,"Nell","That’s his pencil tapping the window. The outer door is already closing. I can hold the rail from here. If you cross it, follow my voice back.")
	if rescue.railway_help(game):
		game.NightRoster.see(game,"Enid Rusk","carriage")
		var instruction := "Wait for my lantern. I can hold that door when I see somebody on the platform give the return signal."
		if not game.Ninth.return_signal_known(game):
			instruction = "Take the spare lantern. When mine goes up, swing yours low twice, then hold it at your shoulder. That means hold the door. I’ll see it from the step."
		story_paragraph(body,"Enid Rusk",instruction)
		var signal_reply := dialogue_reply(choices,"Give Enid the return signal.",answer_last_carriage.bind("signal"))
		QuestIndicators.decision(signal_reply)
		signal_reply.grab_focus()
	if game.apartment().night == rescue.book(game).nights.back():
		story_paragraph(body,"Nell","That’s faster than last time. The step won’t line up with the platform unless the crew can hold the train. Don’t try to jump it.")
	elif game.Ninth.record(game).stability < 4:
		story_paragraph(body,"","The paving seems to move under your feet. You can barely tell where the carriage step begins.")
	QuestIndicators.decision(dialogue_reply(choices,"Board and reach for Len.",answer_last_carriage.bind("board")))
	QuestIndicators.decision(dialogue_reply(choices,"Step away from the platform.",answer_last_carriage.bind("withdraw")))
	choices.get_child(0).grab_focus()
	choices.add_to_group(&"dialogue_requires_answer")

func answer_last_carriage(choice: String) -> void:
	var previous := game.profile.duplicate(true)
	var rescue = game.Ninth.LastCarriage
	var applied: bool = rescue.accept(game) if choice == "accept" else rescue.resolve(game,choice)
	if not applied: return
	save_state()
	if save_error:
		game.profile = previous
		game.capture_snapshot()
		draw_last_carriage()
		story_paragraph(story_column(Rect2(390,510,506,34)),"","Couldn’t save the decision. Try again.")
		return
	draw_last_carriage("" if choice == "accept" else rescue.book(game).report)

func draw_friendly_tables() -> void:
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	panel(overlay,Rect2(183,112,594,374),DARK,GOLD,2)
	label_at(overlay,"FRIENDLY MATCH",Rect2(206,130,548,39),26,GOLD,true)
	label_at(overlay,"No stake or rewards",Rect2(209,170,542,26),16,INK,true)
	var rows := dialogue_rows(Rect2(210,210,540,205))
	var choices := game.friendly_tables()
	if choices.is_empty():
		var message := "No opponents are available right now."
		var membership := game.membership_seat_notice(game.venue().id)
		if not membership.is_empty(): message = membership
		if game.match_in_progress(): message = "Finish the active deal before taking another seat."
		elif game.state.has("victory_reward"): message = "Open your victory chest before taking another seat."
		elif game.state.has("film_resume"): message = "Finish the current scene before taking another seat."
		elif game.fatigued(): message = game.Asylum.feed_status(game)
		story_paragraph(rows,"",message)
	for index in choices.size():
		var choice: Dictionary = choices[index]
		var option := dialogue_reply(rows,"%s · %s · %s Cassino" % [choice.npc.name,choice.title,choice.rules],func():
			if game.join_friendly(index):
				playing = {}
				selected.clear()
				take_side_seat())
		option.tooltip_text = Rules.PRESETS[choice.rules][0]
	button(overlay,"BACK TO VENUE",Rect2(311,431,338,35),close_collection).grab_focus()

func take_venue_seat() -> void:
	var state := game.state
	if not state.get("awaiting_seat",false) or not game.public_seat_wait().is_empty(): return
	if not game.is_guest_duel() and game.membership_due(game.venue().id) > 0:
		draw_venue_membership()
		return
	if state.result == "lost" and not game.is_guest_duel():
		# Keep the finished table and its conversations available until the player sits.
		var previous := state.duplicate(true)
		var previous_profile := game.profile.duplicate(true)
		remember_public_result()
		game.advance()
		game.state.awaiting_seat = true
		save_state()
		if save_error:
			game.state = previous
			game.profile = previous_profile
			game.capture_snapshot()
			render()
			return
		state = game.state
		if not game.public_seat_wait().is_empty():
			render()
			return
	var previous_seat: bool = state.get("venue_seated",false)
	var previous_players: Array = state.players.duplicate(true)
	var previous_withdrawals: Dictionary = state.get("withdrawals",{}).duplicate()
	game.substitute_hostile_opponents()
	state.erase("awaiting_seat")
	state.venue_seated = true
	save_state()
	if save_error:
		state.players = previous_players
		if previous_withdrawals.is_empty(): state.erase("withdrawals")
		else: state.withdrawals = previous_withdrawals
		state.awaiting_seat = true
		if not previous_seat: state.erase("venue_seated")
		game.capture_snapshot()
		render()
		return
	preload("res://scripts/campaign_lessons.gd").learnt(game,"venue")
	entered_from_rail = true
	render()
	if state.has("film_resume"):
		story_overlay()
		draw_film()
	elif state.get("title_notice",false) or (state.result.is_empty() and not state.get("lantern_interrupted",false) and state.get("last","").is_empty()):
		animate_deal(true)
	else:
		finish_presentation()

func draw_venue_membership(message := "") -> void:
	if not is_instance_valid(overlay): story_overlay()
	overlay.set_meta("venue_membership",true)
	clear(overlay)
	var venue := game.venue()
	var fee := game.membership_due(venue.id)
	var balance: int = game.progress(game.state.color).credits
	panel(overlay,Rect2(167,91,626,417),DARK,GOLD,2)
	label_at(overlay,"VENUE MEMBERSHIP",Rect2(192,109,576,40),28,GOLD)
	var rows := story_column(Rect2(194,158,570,281))
	story_paragraph(rows,venue.name,"Membership costs %d credits. It covers the qualifier and future games at this venue." % fee)
	story_paragraph(rows,"","You have %d credits." % balance if balance >= fee else "You have %d credits. You need %d more to play." % [balance,fee-balance])
	if balance < fee:
		var replay := game.free_replay_for_levy()
		var lead := "Win a ranked replay at %s" % game.venue_at(replay).name if replay > 0 else "Win a ranked replay at a venue where your membership is paid"
		story_paragraph(rows,"Earn credits",lead + ", or take paying jobs and cases around town.")
	if not message.is_empty(): story_paragraph(rows,"",message)
	button(overlay,"BACK TO VENUE",Rect2(194,450,210,38),close_collection).grab_focus()
	var pay := button(overlay,"PAY %d & TAKE YOUR SEAT" % fee,Rect2(438,450,324,38),func():
		if game.pay_venue_membership() != OK:
			draw_venue_membership("Couldn’t save the payment. Try again.")
			return
		remove_table_overlay()
		take_venue_seat(),true)
	pay.disabled = balance < fee
	if pay.disabled: pay.tooltip_text = "You need %d more credits." % (fee-balance)

func boss_frame_art() -> Texture2D:
	var venue: String = game.venue().id
	var motif := venue
	if venue == "asylum":
		motif = "asylum_" + str(game.state.ladder_fixture.host)
	var file := BOSS_FRAME_ART + motif + ".png"
	if ResourceLoader.exists(file): return load(file)
	# Archived routes can put a guest champion in a venue outside the ladder.
	return load(BOSS_FRAME_ART+"archived_champion.png")

func draw_boss_trim(art: Texture2D, frame: Rect2, accent: Color, active: bool) -> void:
	# The crown sits above the plate, with clearance above the speech anchor.
	var extent := Rect2(frame.position-Vector2(8,14),Vector2(236,97))
	var trim := texture_at(board,art,extent)
	trim.name = "BossPanelTrim"
	trim.texture_filter = Stage.scaled_art_filter(texture_filter)
	if active:
		var light := ColorRect.new()
		light.name = "BossTurnLight"
		light.color = accent
		light.position = frame.position + Vector2(3,24)
		light.size = Vector2(2,29)
		light.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board.add_child(light)

func draw_rivals(pile_scores: Array) -> void:
	var count: int = game.state.count
	var positions: Array = [Vector2(480, 103)] if count == 1 else [Vector2(173, 104), Vector2(787, 104)] if count == 2 else [Vector2(173, 104), Vector2(480, 103), Vector2(787, 104)]
	var title_seat: bool = game.state.ladder_fixture.kind in ["boss","occult"] if game.Ladder.fixture_active(game) else not game.boss().is_empty()
	for seat in range(1, count + 1):
		var rival: Dictionary = game.state.players[seat]
		if not game.is_classic() and not game.state.get("practice",false):
			var destination: String = game.venue().id
			if game.is_guest_duel():
				var address := Journeys.destination(game)
				destination = address.key if address.key.begins_with("town_") else "apartment" if address.key == "apartment_cards" else address.site
			game.NightRoster.see(game,rival.name,destination)
		var center: Vector2 = positions[seat - 1] + Vector2(0, 24)
		var accent := seat_accent(seat)
		var boss := seat == 1 and title_seat
		var card_mid := center + Vector2(22 if boss else 29,-1)
		var current: bool = game.state.turn == seat and game.state.result.is_empty()
		var corner := center - Vector2(110, 36)
		var memory: Dictionary = rival.get("memory", {})
		var panel_area := Rect2(corner,Vector2(220,77))
		var rim := HUD.OXBLOOD.darkened(.12) if boss else (HUD.BRASS if current else HUD.BRONZE)
		var fill := HUD.FELT.darkened(.42) if current else HUD.LACQUER
		var rival_panel := HUD.plate(board,panel_area,HUD.OXBLOOD.darkened(.32) if boss else fill,rim)
		rival_panel.name = "RivalFrame%d" % seat
		rival_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		if boss: draw_boss_trim(boss_frame_art(),panel_area,accent,current)
		if not memory.is_empty():
			rival_panel.tooltip_text = "%d observed plays · %d known card abilities · %d builds seen" % [
				memory.noticed, memory.prints.size(), memory.builds]
			if not memory.get("last_choice", "").is_empty():
				rival_panel.tooltip_text += "\nRemembers you chose to " + memory.last_choice + "."
			if rival.has("relieved"):
				rival_panel.tooltip_text += "\nFinishing " + rival.relieved + "’s seat."
			if memory.has("past_boss_color"):
				rival_panel.tooltip_text += "\nFaced you with the " + game.color(memory.past_boss_color).name + " deck."
		var nameplate := Emphasis.Speech.display_name(rival.name)
		if game.is_classic():
			if rival.get("team",-1) == 0: nameplate += " · PARTNER"
			if front_settings != null and front_settings.values.show_ai_labels: nameplate += " · AI"
		elif rival.has("relieved"):
			nameplate += " · RELIEF"
		var guest_portrait: bool = game.state.get("visitor_duel", {}).has("guest")
		var numbered: bool = front_settings != null and front_settings.values.large_indices
		var name_size := 16
		if guest_portrait: nameplate = Emphasis.Speech.display_name(rival.name)
		if numbered and not boss: nameplate = "P%d · " % (seat+1) + nameplate
		var name_width := 136 if boss else 145
		while name_size > 13 and PIXEL.get_string_size(nameplate,HORIZONTAL_ALIGNMENT_LEFT,-1,name_size).x > name_width:
			name_size -= 1
		var rival_name := label_at(board,nameplate,Rect2(corner+Vector2(66,4),Vector2(name_width,22)),name_size,accent,false,false)
		rival_name.name = "RivalName%d" % seat
		rival_name.tooltip_text = nameplate + "\nTitle opponent" if boss else nameplate
		if boss:
			rival_name.accessibility_description = "Title opponent · Seat %d" % (seat+1)
			if numbered: label_at(board,"P%d" % (seat+1),Rect2(corner+Vector2(192,29),Vector2(19,18)),12,accent,true,false).name = "BossSeatIndex"
		rival_name.mouse_filter = Control.MOUSE_FILTER_PASS
		var description: String = rival.last
		var score: Dictionary = pile_scores[rival.get("team",seat)]
		var score_copy := "%d pts" % score.points
		if score.team: score_copy = "%d team pts" % score.points
		var rival_detail := label_at(board,score_copy if description.is_empty() else score_copy+"  ·  "+description,Rect2(corner+Vector2(66,50 if boss else 54),Vector2(92 if boss else 109,17)),11,Color("#dec0a3"))
		rival_detail.mouse_filter = Control.MOUSE_FILTER_PASS
		rival_detail.tooltip_text = score_copy
		var note: String = rival.get("tell","") if description.is_empty() else description
		if not note.is_empty(): rival_detail.tooltip_text += "\n"+note
		if game.secret_power() and undealt.is_empty(): rival_detail.tooltip_text += "\nOpen hand · "+", ".join(rival.hand.map(func(card): return Rules.label(card)))
		var actor: String = rival.name
		var seat_area := Rect2(corner+Vector2(8,12),CharacterSprites.PORTRAIT_SIZE)
		portrait_frame(seat_area, accent)
		HUD.rule(board,Rect2(corner+Vector2(62,10),Vector2(1,57)))
		speech_anchors[seat] = corner + Vector2(0,87 if boss else 79)
		draw_remark(seat, actor, speech_anchors[seat], accent)
		var sprite := character_sprite(board, actor, "portrait", seat_area)
		if not sprite:
			label_at(board, actor.left(1), seat_area, 26, accent, true)
		if sprite and not game.is_classic() and not game.match_in_progress():
			var busy := game.NightRoster.busy(game,actor,game.venue().id)
			var talk := portrait_target(board,seat_area,"Talk to " + actor if busy.is_empty() else busy,open_comments.bind(actor))
			talk.disabled = locked or not busy.is_empty()
		for i in range(rival.hand.size()):
			var hand_center := card_mid + Vector2((i-1.5)*(11.5 if boss else 15),2)
			var hand_key := str(seat) + ":" + str(i)
			if game.secret_power() or game.collectible_reveals_card(rival.seat,rival.hand[i].id) or game.state.get("deck_trait",{}).get("shown","") == rival.hand[i].id:
				var revealed := card_widget(board, rival.hand[i], hand_center, .36, true)
				revealed.mouse_filter = Control.MOUSE_FILTER_PASS
				revealed.disabled = true
				hand_views[hand_key] = revealed
			else:
				hand_views[hand_key] = texture_at(board, back_art, Rect2(hand_center - Vector2(8, 10), Vector2(16, 22)))
			hand_views[hand_key].visible = not undealt.has(hand_key)
		hand_labels[seat] = label_at(board,hand_caption(seat),Rect2(corner+Vector2(66,28),Vector2(41,17)),10,INK)
		seat_positions[seat] = card_mid
		pile_positions[seat] = center+(Vector2(69,0) if boss else Vector2(87,4))
		draw_pile(seat,rival.pile.size(),score)

func draw_pile(seat: int, count: int, score: Dictionary) -> void:
	var center: Vector2 = pile_positions[seat]
	if count == 0:
		panel(board, Rect2(center - Vector2(10, 9), Vector2(20, 18)), Color.TRANSPARENT, LINE)
	for index in range(mini(count, 4)):
		texture_at(board,back_art,Rect2(center-Vector2(9,11+index*2),Vector2(18,24))).name = "ScoredCard%d_%d" % [seat,index]
	var width := 60.0 if seat == 0 else 42.0
	label_at(board,str(count)+" WON",Rect2(center+Vector2(-width/2,15),Vector2(width,17)),12,GOLD,true).name = "ScoredCount%d" % seat
	var hover := PileHover.new()
	hover.name = "ScoredPile%d" % seat
	hover.position = center + Vector2(-width / 2,-18)
	hover.size = Vector2(width,50)
	hover.mouse_filter = Control.MOUSE_FILTER_PASS
	var unit := "point" if score.points == 1 else "points"
	hover.points_text = "%d %s%s" % [score.points,unit," this deal" if score.deal_only else ""]
	if score.team: hover.points_text = "Team · " + hover.points_text
	hover.place_text = ("Tied for " if score.tied else "") + PLACE_NAMES[score.place-1] + " place"
	hover.place_colour = PLACE_COLOURS[score.place-1]
	hover.tooltip_style = HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(9,7))
	hover.tooltip_text = hover.points_text + "\n" + hover.place_text
	hover.accessibility_name = "Your scored pile" if seat == 0 else str(game.state.players[seat].name)+"’s scored pile"
	hover.accessibility_description = hover.tooltip_text
	board.add_child(hover)

func update_deck_style() -> void:
	styled_deck = card_art.match_deck(game)
	var festival_back := card_art.match_back_prize(game)
	if back_art == null or festival_back != back_festival or back_deck != styled_deck:
		back_deck = styled_deck
		back_festival = festival_back
		back_art = card_art.equipped_back(game,styled_deck,festival_back)

func card_widget(parent: Control, item: Dictionary, center: Vector2, ratio: float, marked: bool, action := Callable()) -> Button:
	var dimensions := CARD_SIZE * ratio
	var widget := InspectableCard.new()
	widget.position = center - dimensions / 2
	parent.add_child(widget)
	widget.setup_face(card_art.face(styled_deck, item), dimensions)
	var contents := Rules.cards_in([item])
	var boss_card := contents.any(func(card): return card.has("boss_print") or card.has("boss_foil"))
	var item_card := contents.any(func(card): return card.has("deal_item"))
	var printed := contents.filter(func(card): return card.has("variant"))
	var charm := game.equipped_collectible()
	var charm_card: bool = charm.get("kind") == "card" and contents.any(func(card): return card.id == charm.slot)
	var foil := Rect2(Vector2.ZERO, dimensions)
	if item.has("joker"):
		card_sheen(widget, foil, 4, CardFoil.WILD)
		if item.has("as_card"):
			var rank := Rules.label(item)
			var font_size := maxi(8, roundi(11 * ratio))
			var width := ceilf(PIXEL.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 4 * ratio
			var tag := Rect2(Vector2(dimensions.x - width - 3 * ratio, 3 * ratio), Vector2(width, 15 * ratio))
			var strip := panel(widget, tag, Color(DARK, .92), WILD_FOIL)
			label_at(strip, rank, Rect2(Vector2.ZERO, tag.size), font_size, WILD_FOIL, true)
	elif boss_card:
		card_sheen(widget, foil, 0, CardFoil.BOSS)
	elif item_card and not game.table_item().used:
		card_sheen(widget, foil, 0, CardFoil.ITEM)
	elif not printed.is_empty():
		var imprint: Dictionary = printed[0]
		var edition: Dictionary = game.color(game.state.color).variants.get(imprint.variant, {})
		var pattern := imprint_foil(edition)
		card_sheen(widget, foil, int(imprint.get("tier", 0)), pattern)
	elif charm_card:
		card_sheen(widget, foil, charm.tier, CardFoil.CHARM)
	if item.has("cards"):
		label_at(widget, "B" + Rules.RANKS[item.rank] + ("s" if item.get("multiple", false) else ""), Rect2(Vector2.ZERO, dimensions), roundi(17 * ratio), Color("#292237"), true)
	if marked and not action.is_valid():
		panel(widget, Rect2(Vector2.ZERO, dimensions), Color.TRANSPARENT, GOLD, 3)
	if front_settings != null and front_settings.values.large_indices:
		var build := item.has("cards")
		var strip := panel(widget,Rect2(Vector2(2,2)*ratio,Vector2(43,26 if not build else 44)*ratio),Color("#faf1d7"),DARK,1)
		var ink := Color("#831b35") if item.get("suit","") in ["♦","♥"] else Color("#151a24")
		var index: String = ("B" + Rules.RANKS[item.rank] + ("s" if item.get("multiple",false) else "")) if build else Rules.label(item)
		label_at(strip,index,Rect2(Vector2.ZERO,Vector2(43,25)*ratio),roundi((13 if Rules.joker_free(item) else 20)*ratio),ink,true)
		if build:
			var owner := "YOU" if item.owner == 0 else "P%d" % (item.owner+1)
			label_at(strip,owner,Rect2(Vector2(0,23)*ratio,Vector2(43,18)*ratio),roundi(12*ratio),DARK,true)
	widget.tooltip_lines = card_tooltip_lines(item)
	widget.tooltip_text = "\n".join(widget.tooltip_lines.map(func(line): return line.text))
	widget.accessibility_name = Rules.build_label(item) if item.has("cards") else Rules.card_name(item)
	if action.is_valid():
		CardSelection.mark(widget, marked)
		widget.pressed.connect(action)
		if not reduced_motion():
			widget.enable_lift()
	else:
		widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
		widget.focus_mode = Control.FOCUS_NONE
	return widget

func card_tooltip(item: Dictionary) -> String:
	return "\n".join(card_tooltip_lines(item).map(func(line): return line.text))

func card_tooltip_lines(item: Dictionary) -> Array[Dictionary]:
	if Rules.joker_free(item):
		return [
			{"text": "Wildcard Joker", "ink": INK},
			{"text": "Takes the highest-scoring legal face for your move. Trailing fixes its face for this deal.", "ink": WILD_FOIL.lightened(.22)},
		]
	var build := item.has("cards")
	var notes: Array[Dictionary] = [{"text": Rules.build_label(item) if build else Rules.card_name(item), "ink": INK}]
	if build:
		var rank: String = Rules.RANKS[item.rank]
		var instruction := "Capture all its groups together. Their value is fixed." if item.get("multiple",false) else "Capture the whole group with a matching card."
		notes[0].text = ("%s build · %s" % ["Multiple" if item.get("multiple",false) else "Single", rank]) + "\n" + instruction
	if item.has("joker"):
		notes.append({"text": "Wildcard · Fixed to this face for the deal.", "ink": WILD_FOIL.lightened(.22)})
	var mode: String = game.state.get("house", {}).get("scoring", "classic")
	var capture_points := 0
	var set_ranks: Array[String] = []
	for card in Rules.cards_in([item]):
		capture_points += Rules.capture_points(card, mode)
		if mode == "diamond" and card.rank in [1,6,7]:
			var rank: String = Rules.RANKS[card.rank]
			if not set_ranks.has(rank):
				set_ranks.append(rank)
		var printing: Dictionary = game.color(game.state.color).variants.get(card.get("variant", ""), {})
		if not printing.is_empty():
			var ability: String = "One extra match point when collected." if game.is_classic() else printing.text
			var tier: int = card.get("tier", 0)
			if game.Ladder.card_count_title(game):
				ability = "Decorative edition for this title match."
			elif tier > 0 and not game.is_classic():
				ability += " Upgrade adds +%d base contract points when this card scores." % tier
			notes.append({"text": printing.name + " · " + ability, "ink": foil_colour(imprint_foil(printing), tier).lightened(.22)})
		if card.has("boss_print"):
			var text: String = "Tournament foil · " + card.boss_print.name if game.Ladder.card_count_title(game) else "Boss ability · " + card.boss_print.name + "\n" + card.boss_print.text
			notes.append({"text": text,
				"ink": BOSS_FOIL.lightened(.30)})
		if card.has("boss_foil"):
			notes.append({"text": "Tournament foil · " + card.boss_foil.name, "ink": BOSS_FOIL.lightened(.30)})
		if card.has("deal_item"):
			var signature := game.signature_item()
			if not signature.is_empty():
				var used: bool = game.table_item().used
				notes.append({"text": signature.name + " · " + ("Already used this deal." if used else signature.text),
					"ink": Color("#c5b4b7") if used else ITEM_FOIL})
		var charm := game.equipped_collectible()
		if charm.get("kind") == "card" and card.id == charm.slot:
			var effect := "Displayed at the title table." if game.Ladder.card_count_title(game) else Loot.text(charm)
			notes.append({"text": charm.name + " · " + effect, "ink": foil_colour(CardFoil.CHARM, charm.tier).lightened(.22)})
	if capture_points > 0:
		notes.insert(1, {"text": "%d Cassino point%s when captured." % [capture_points, "" if capture_points == 1 else "s"],
			"ink": SCORING_INK})
	for rank in set_ranks:
		notes.append({"text": "Collect all four %ss for 2 Cassino points." % rank, "ink": SCORING_INK})
	if notes.size() == 1:
		notes.append({"text": "No individual Cassino points.", "ink": Color("#c5b4b7")})
	return notes

func select_hand(card: Dictionary) -> void:
	if locked:
		return
	if not playing.is_empty(): selected.clear()
	playing = {} if playing == card else card
	render()

func select_table(card: Dictionary) -> void:
	if locked:
		return
	if selected.has(card):
		selected.erase(card)
	else:
		selected.append(card)
	render()

func draw_actions() -> void:
	if playing.is_empty():
		footer_hint("Choose a hand card · %d selected" % selected.size() if not selected.is_empty() else "Choose a hand card or select table cards")
		return
	var moves := Rules.moves(game.state.table, game.player(), playing, selected.duplicate())
	if moves.is_empty():
		footer_hint("No legal move for this selection",true)
		return
	var reply_hand := game.vampire_reply_hand()
	var risks := moves.map(func(move): return game.exposes_sweep(move,reply_hand))
	if true in risks:
		draw_sweep_warning(moves.size()>1,reply_hand)
	if moves.size() > 2:
		var chooser := OptionButton.new()
		chooser.position = Vector2(285,PLAY_ACTION_Y)
		chooser.size = Vector2(270,PLAY_ACTION_HEIGHT)
		board.add_child(chooser)
		HUD.style_action(chooser,HUD.ActionStyle.TABLE_TOOL)
		for i in moves.size():
			chooser.add_item(("! " if risks[i] else "")+move_caption(moves[i]))
			if moves[i].type == "capture" and not game.is_classic() and not game.is_guest_duel():
				chooser.get_popup().set_item_tooltip(i, Burst.Meter.TIP)
		var popup := chooser.get_popup()
		popup.about_to_popup.connect(func():
			var top := chooser.get_screen_transform().origin.y
			popup.position.y = maxi(0,roundi(top) - popup.size.y - 3), CONNECT_DEFERRED)
		chooser.tooltip_text = "Select the capture or build to play."
		chooser.set_meta("pad_zone","action")
		var play := button(board,"PLAY",Rect2(565,PLAY_ACTION_Y,110,PLAY_ACTION_HEIGHT),func(): play_move(moves[chooser.selected]),true)
		HUD.style_action(play,HUD.ActionStyle.PLAY)
		play.set_meta("pad_zone","action")
		return
	var captions := moves.map(func(move): return move_caption(move))
	var font_size := board.get_theme_default_font_size()
	var widths: Array[float] = []
	for i in moves.size():
		if risks[i]: captions[i] = "! "+captions[i]
		var text_width := PIXEL.get_string_size(captions[i],HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		widths.append(clampf(ceilf(text_width)+32,104,182))
	var gap := 8.0
	var full_width := gap*(moves.size()-1)
	for width in widths: full_width += width
	var x := (Stage.SIZE.x-full_width)/2.0
	for i in range(moves.size()):
		var move: Dictionary = moves[i]
		var text: String = captions[i]
		var action := button(board,text,Rect2(x,PLAY_ACTION_Y,widths[i],PLAY_ACTION_HEIGHT),func(): play_move(move),true)
		x += widths[i]+gap
		HUD.style_action(action,HUD.ActionStyle.PLAY if moves.size() == 1 else HUD.ActionStyle.TABLE_TOOL)
		if move.card.has("joker"): action.tooltip_text = text+" · "+Rules.card_name(move.card)
		if move.type == "trail": action.name = "TrailAction"
		if risks[i]:
			action.tooltip_text = text + " · The next opponent can sweep."
			action.accessibility_name = action.tooltip_text
		if move.type == "capture" and not game.is_classic() and not game.is_guest_duel():
			action.tooltip_text = (action.tooltip_text + "\n" + Burst.Meter.TIP).strip_edges()
		action.set_meta("pad_zone","action")

func draw_sweep_warning(several_moves: bool, reply_hand: Array) -> void:
	var ink := Color("#ffb7bd")
	var strip := panel(board,Rect2(177,172,606,27),Color("#301e30"),ink)
	strip.name = "SweepWarning"
	for seat: int in speech_anchors:
		var caption := board.get_node_or_null("Speech%d" % seat) as Control
		if caption: keep_sweep_warning_clear(caption)
	var message := "Vampire sight · This play leaves a sweep."
	if several_moves: message = "Vampire sight · Plays marked ! leave a sweep."
	var safe_trail := false
	if not selected.is_empty():
		for trail in Rules.moves(game.state.table,game.player(),playing,[]):
			if trail.type == "trail" and not game.exposes_sweep(trail,reply_hand):
				safe_trail = true
	var badge := panel(strip,Rect2(5,3,21,21),ink)
	label_at(badge,"!",Rect2(0,0,21,21),18,Color("#301e30"),true)
	var words := label_at(strip,message,Rect2(32,0,427 if safe_trail else 566,27),14,ink)
	words.name = "WarningText"
	strip.accessibility_name = message
	if safe_trail:
		var prepare := button(strip,"PREPARE TRAIL",Rect2(463,2,140,23),func():
			selected.clear()
			render()
			board.get_node("TrailAction").grab_focus())
		prepare.add_theme_font_size_override("font_size",12)
		prepare.size = Vector2(140,23)
		prepare.tooltip_text = "Clear the table selection. Review your trail before playing it."
		prepare.set_meta("pad_zone","action")

func move_caption(move: Dictionary) -> String:
	var caption := "TRAIL"
	if move.type == "capture":
		caption = "CAPTURE" if game.is_classic() or game.is_guest_duel() or game.Ladder.card_count_title(game) else "CAPTURE +" + str(game.capture_score(move).points)
	elif move.type == "build": caption = Rules.build_label(move.build).to_upper()
	if move.card.has("joker"): caption += " · " + Rules.label(move.card)
	return caption

func retry_reason() -> String:
	if game.state.has("next_qualifier_credit"):
		return "First in Cassino. The scorer carries %d campaign points into your next qualifier. Win that deal and reach the posted target with the credit." % game.state.next_qualifier_credit
	if game.state.get("alternate_cut",false):
		var advice := {"carriage":"Vale counts spades. Hold one back when the table offers only a single low spade.", "salon":"Leave June an awkward trail. A sweep is worth a Cassino point even when you already have the campaign score.", "casino":"Marcel likes to take with a court. Count the queens and kings before offering him a pair."}
		return "Score target met. You still need outright first in Cassino. The deal passes across the table for the rematch. " + str(advice[game.venue().id])
	var shortfall := maxi(0, game.target() - int(game.state.score) - int(game.state.get("qualifier_credit",0)))
	var needs_place: bool = not game.state.get("first_place", true)
	if game.state.has("runoff_offer"):
		return "Your next deal is a heads-up qualifier against %s. Finish outright first and reach the campaign target to meet the venue champion." % game.state.runoff_offer
	if needs_place and game.state.count > 1 and game.state.get("runner_up_finishes",0) == 1:
		return "One top-two finish is on file. Another top-two finish at or above the campaign target earns a heads-up runoff. An outright win at target takes you straight to the champion."
	if needs_place and shortfall > 0:
		return "Finish outright first and make up %d campaign points." % shortfall
	if needs_place:
		return "Score target met. Finish outright first in Cassino to advance."
	if game.state.get("close_finish", 0) > 0:
		if game.late_retry_venue():
			var marks: int = game.state.close_finish
			var next_rate := roundi(100 * game.close_finish_allowance(marks))
			var allowance := "First in Cassino, %d campaign points short. This venue takes %d%% off the base target next time." % [shortfall,next_rate]
			if next_rate < 20: allowance += " Further first-place finishes can raise the allowance to 20%."
			return allowance + " Boss pressure still counts."
		if game.state.level >= 9:
			return "Missed by %d. First-place finishes below target here: %d. Two earn an 8%% base-target allowance and four earn 16%%. Boss pressure still counts." % [shortfall,game.state.close_finish]
		return "Missed by %d. Two close first-place finishes earn an 8%% target allowance here (%d/2)." % [shortfall, game.state.close_finish]
	return "Missed by %d points." % shortfall

func open_table_briefing() -> void:
	story_overlay()
	overlay.set_meta("opening_brief", true)
	var opening: bool = game.persona_id().is_empty() and game.state.color == "red" and game.state.level == 1
	if opening and not game.Ninth.active(game) and game.profile.get("guided", false) and not game.apartment().get("met_at_tram",false) and (game.backstories.journal(game.profile).origin.is_empty() or game.venue().id not in game.circuit_file().get("guided_addresses",[])):
		if game.backstories.journal(game.profile).origin.is_empty():
			focus_dialogue(Narrative.PROLOGUE, "ANSWER NELL", choose_career_origin,0,true)
		else:
			var opening_lines := Narrative.PROLOGUE.duplicate()
			opening_lines.append_array(origin_exchange())
			focus_dialogue(opening_lines, "FOLLOW NELL", finish_tram_intro)
	else:
		draw_table_briefing()

func origin_exchange() -> Array:
	var id: String = game.backstories.journal(game.profile).origin
	var entry := game.backstories.origin(game.profile)
	if entry.is_empty() or not Narrative.ORIGIN_REPLY.has(id): return []
	var motive: String = entry.motive
	if game.Ninth.active(game):
		return [{"speaker":"You","text":game.Ninth.MOTIVES.get(id,"Make a living playing Cassino.")}]
	return [{"speaker":"You","text":"I came to " + motive.left(1).to_lower() + motive.substr(1)},{"speaker":"Nell","text":Narrative.ORIGIN_REPLY[id]}]

func finish_tram_intro() -> void:
	game.apartment().met_at_tram = true
	save_state()
	draw_table_briefing()

func choose_career_origin() -> void:
	clear(overlay)
	conversation_stage("Nell")
	label_at(overlay, "WHAT BROUGHT YOU HERE?", Rect2(390, 82, 510, 42), 27, GOLD)
	var origins: Dictionary = game.backstories.content.origins
	var rows := dialogue_rows(Rect2(390, 140, 515, 320))
	rows.add_to_group(&"dialogue_requires_answer")
	for id in origins:
		var entry: Dictionary = origins[id]
		var pick := dialogue_reply(rows, entry.name + " · " + entry.job, func():
			if game.backstories.choose_origin(game.profile, id):
				game.attach_rivals()
				save_state()
			focus_dialogue(origin_exchange(), "FOLLOW NELL", finish_tram_intro))
		pick.tooltip_text = game.backstories.description(entry)

func study_invitation(entry: Dictionary, speaker: String, back: Callable) -> void:
	var postal: bool = entry.id == game.Overseas.POSTAL_ID and ScoreStudy.offered(game,entry)
	if not postal and entry != ScoreStudy.next_offer(game):
		back.call()
		return
	var previous: String = game.state.get("study_at_table","")
	if not postal: game.state.study_at_table = entry.id
	if not ScoreStudy.encounter(game,entry):
		if previous.is_empty(): game.state.erase("study_at_table")
		back.call()
		return
	clear(overlay)
	conversation_stage(speaker)
	label_at(overlay,speaker,Rect2(389,104,510,42),29,actor_accent(speaker))
	var prose := story_column(Rect2(389,174,510,225))
	prose.add_to_group(&"dialogue_requires_answer")
	var introduction := "" if speaker == entry.speaker else "This one’s from %s’s book. Here, read the line under the cards." % entry.speaker
	story_paragraph(prose,introduction,"“" + str(entry.invitation) + "”",false,{},entry.speaker)
	var goal := ScoreStudy.objective(entry)
	var prize := "Forbidden Knowledge" if entry.reward.has("knowledge") else ScoreStudy.reward_text(game,entry)
	var terms := {goal:Emphasis.STARS[entry.stars-1],prize:Emphasis.puzzle_reward(game,entry)}
	story_paragraph(prose,"",goal+" · Reward: "+prize,false,terms)
	button(overlay,"ANOTHER TIME",Rect2(389,500,170,34),back)
	button(overlay,"TRY THE HAND",Rect2(703,500,190,34),func():
		clear(overlay)
		var study := preload("res://scripts/score_puzzle_panel.gd").new()
		overlay.add_child(study)
		study.setup(game,false,back,entry,front_settings),true).grab_focus()

func draw_table_briefing() -> void:
	clear(overlay)
	panel(overlay, Rect2(133, 79, 694, 455), DARK, GOLD, 2)
	var room := game.venue()
	label_at(overlay, "%s · TABLE %02d" % [game.chapter().name, game.state.level], Rect2(160, 100, 634, 24), 16, GOLD)
	label_at(overlay, room.name, Rect2(160, 128, 634, 44), 31)
	var content := story_column(Rect2(160, 183, 634, 328))
	var boss := game.boss()
	var introduction := game.house_introduction()
	if room.id == "jazz":
		if game.Overseas.bandstand(game) and not game.Overseas.book(game).has("heard_set"):
			story_paragraph(content,"Tonight’s guest","Odette Bell is playing her Saturday set. There’s a stool by the bandstand if you want to listen before the cards are dealt.")
		var band := game.BlueNote.book(game)
		if band.get("recovered",false): story_paragraph(content,"On the bandstand","Leon raises the brass bell as the drummer counts them in. There’s a fresh railway label on his case.")
		elif band.has("recovered"): story_paragraph(content,"On the bandstand","Pearl splits the trumpet solo between the piano and the snare. Leon keeps time with the dancers.")
	if game.NightMail.at_bar(game):
		var note := game.NightMail.journal(game)
		story_paragraph(content,"The late edition",note if note != "" else game.NightMail.PLATFORM[game.NightMail.find_route(game)])
	if room.id == "boiler":
		var evening := game.Evening.book(game)
		var crowd := "An old fitter and his grandson are laying out the Plate final on the bar with shirt buttons. Both insist on playing Finch." if evening.has("final") else "The shift whistle goes. Nobody moves until the wireless man gives the Plate score."
		if not evening.has("final") and game.Requests.local_present(game,"marnie"): crowd += " Marnie is watching from the bar."
		if game.Evening.raining(game): crowd = "The porter shakes rain from his umbrella. " + crowd
		if game.Evening.travelling_with_nell(game): crowd += " Nell hangs her coat beside yours and takes a place at the rail."
		story_paragraph(content,"At the rail",crowd)
	if game.state.has("entry_greeting"):
		story_paragraph(content,"At the door",game.state.entry_greeting)
	if game.state.level == 4 and game.circuit_file().has("nell_qualifier"):
		story_paragraph(content, "The morning qualifier", Narrative.NELL_RESULTS[game.circuit_file().nell_qualifier])
	var setup := "Finish first in Cassino and reach %d campaign points to move on." % game.target()
	if boss.is_empty() and room.has("champion"):
		setup = "Finish first and reach %d campaign points to face %s for the venue title." % [game.target(), game.boss_at(game.state.level).name]
	if boss.is_empty() and room.has("champion") and game.state.count > 1 and game.state.level > game.progress(game.state.color).cleared:
		setup += " Finish in the top two twice at target, or once with %d campaign points, to earn a heads-up runoff." % game.runoff_score()
		if game.violet_runoff_available():
			setup += " This house also offers a runoff for second at target, or within one Cassino point of the leader at 90% of target."
	if game.state.has("runoff_level"):
		setup = "Heads-up runoff against %s. " % game.state.runoff_opponent + setup
	if not boss.is_empty():
		setup = "%s meets you one-on-one. %s %s" % [game.state.players[1].name, game.boss_rule_text(), setup]
	if game.first_stake_available():
		if not game.apartment().get("met_at_tram",false):
			for line in origin_exchange(): story_paragraph(content,line.speaker,line.text,false,{},line.speaker,true)
		var contact: String = game.opening_contact()
		var terms_text: String = Narrative.FIRST_STAKE
		var people := [contact,"Cellar cashier","Osric Bell"]
		if game.Ninth.active(game):
			terms_text = "Osric Bell offers an independent two-credit loan."
			if contact.to_lower() in game.first_stake_choices():
				terms_text = "%s has offered to put up the entry for six credits from your first winning purse. " % contact + terms_text
			else: people.erase(contact)
		story_paragraph(content, "The entry money", terms_text,false,{},"",false,people)
		setup += " Cassino points decide first place. The campaign score is the separate target. Victory credits pay the bar and the next door. Spend the Cassino points from a win on your deck."
	elif not game.Company.arrival(game).is_empty():
		story_paragraph(content, "", VenueStories.TABLE_OPENINGS.get(room.id, ""))
	var lines := game.table_story_lines()
	if not lines.is_empty() and lines[0].get("speaker", "") == "":
		var passage: Dictionary = lines.pop_front()
		story_paragraph(content, "", passage.text)
	var briefing_site := ["cellar","boiler","billiards","lock-in","speakeasy","jazz","carriage","salon","casino","penthouse","vault","host"].find(room.id) + 1
	if not game.Ninth.active(game) and Narrative.BRIEFINGS.has(briefing_site) and not game.Company.arrival(game).is_empty():
		story_paragraph(content, "On the circuit", Narrative.BRIEFINGS[briefing_site])
	if game.state.level == 12:
		story_paragraph(content, "Final opponent" if game.Ninth.active(game) else "Settlement opponent", "%s has accepted the seat. %s" % [game.state.players[1].name,game.state.players[1].tell])
	var merchant: String = game.visitors.TRADING_STOPS.get(room.id,"")
	if merchant != "" and merchant in game.visitor_guests() and game.visitors.has_offer(game.progress(game.state.color),merchant,game.state.level):
		var seller: Dictionary = game.visitors.npc(merchant)
		story_paragraph(content, "At the bar", "%s offers permanent card changes. Open Visitors to inspect the stock." % seller.name)
	if game.Following.enabled(game) and not game.Harbour.book(game).get("seen",{}).has(room.id):
		story_paragraph(content,"Around the table",game.Harbour.CUSTOMS[room.id][0])
	var rail: String = game.Following.rail(game)
	if rail != "": story_paragraph(content,"In the crowd",rail)
	if game.state.get("unsupported_target",0) > 0:
		if game.Ninth.active(game):
			setup += " Independent entry adds %d to this target. Visit two private societies or help someone resolve a local statement in their favour to earn the ordinary target on your next deal." % game.state.unsupported_target
		else:
			setup += " Unbacked entry adds %d to this target. Take district statements in Actions → Private Rooms → Interviews. Two districts, or one completed witness statement, earn the ordinary target on your next deal." % game.state.unsupported_target
	var difficulty := clampi(floori((game.state.level-1)/2.0) + int(not boss.is_empty()),0,5)
	if game.state.get("qualifier_credit",0) > 0: setup += " Your last first-place finish counts for %d campaign points this deal." % game.state.qualifier_credit
	if game.state.get("qualifying_allowance",0) > 0:
		setup += " Earlier first-place finishes took %d points off this target." % game.state.qualifying_allowance
	var marks := {"Finish first":difficulty,"reach %d campaign points" % game.target():difficulty, "%d campaign points" % game.runoff_score():mini(5,difficulty+1)}
	story_paragraph(content, "At this table", setup,false,marks)
	var rule: Array = game.DeckTrait.TRAITS[game.state.color]
	story_paragraph(content,rule[0],rule[1])
	var start_briefing := func():
		var speeches := lines.filter(func(line):
			var actor: String = line.get("speaker","")
			return not (line.get("memory","").begins_with("intro/") and game.apartment().get("personal_introductions",{}).has(actor) and line.text == game.first_words(actor)))
		focus_dialogue(speeches, "START DEAL", func():
			game.heard_briefing(lines)
			game.state.briefing_seen = true
			save_state()
			close_collection(true))
	var sit := func():
		if introduction.is_empty():
			start_briefing.call()
			return
		focus_dialogue([introduction],"CONTINUE",func():
			var heard: Dictionary = game.apartment().get_or_add("house_introductions",{})
			heard[introduction.key] = true
			save_state()
			if save_error:
				heard.erase(introduction.key)
				return
			start_briefing.call(),0,true)
	if game.first_stake_available():
		content.add_to_group(&"dialogue_requires_answer")
		critical_badge(Vector2(765,139))
		var backers := game.first_stake_choices()
		for index in backers.size():
			var backer: String = backers[index]
			var offer: Dictionary = Narrative.ENTRY_TERMS[backer]
			var canonical: bool = game.Ninth.active(game)
			var caption: String = ("Bell · two credits" if backer == "bell" else "%s · six credits" % offer.actor) if canonical else offer.label
			var area := Rect2(154+216*index,FOOTER_Y,208,FOOTER_HEIGHT) if canonical else Rect2(154+328*index,FOOTER_Y,321,FOOTER_HEIGHT)
			var pick := button(overlay, caption, area, func():
				if game.take_first_stake(backer):
					save_state()
					var witness := "osric" if backer == "bell" else "nell"
					var receipt: String = offer.receipt
					if canonical and backer == "bell" and game.opening_contact() == "Kit":
						receipt = "Bell pays the cashier two credits on your behalf. You owe him two when you first win here. He gives you the signed copy."
					if not canonical:
						receipt += "\n\n" + Narrative.ENTRY_NOTES[backer]
						receipt += "\n\nFiled in your journal under “%s”." % game.statements.cases[witness].title
					focus_dialogue([{"speaker":"Entry receipt", "text":receipt}], "CONTINUE" if entered_from_rail else "TAKE YOUR SEAT", sit))
			pick.set_meta("table_footer", true)
			if index == 0:
				pick.grab_focus()
		if game.Ninth.active(game):
			var decline := button(overlay,"PLAY WITHOUT A BACKER",Rect2(586,FOOTER_Y,222,FOOTER_HEIGHT),func():
				game.Ninth.record(game).declined_stake = true
				save_state()
				if save_error:
					game.Ninth.record(game).erase("declined_stake")
					draw_table_briefing()
				else: sit.call())
			decline.set_meta("table_footer",true)
	else:
		var seat := button(overlay, "CONTINUE" if entered_from_rail else "TAKE YOUR SEAT", Rect2(593, FOOTER_Y, 201, FOOTER_HEIGHT), sit, true)
		seat.set_meta("table_footer", true)
		seat.grab_focus()
	layout_edge_controls()

func last_public_result() -> Dictionary:
	if not game.story_available() or game.is_guest_duel(): return {}
	return game.progress(game.state.color).get("venue_results",{}).get(game.venue().id,{})

func remember_public_result() -> void:
	if not game.story_available() or game.is_guest_duel() or game.state.get("practice",false) or game.state.get("standings",[]).is_empty(): return
	var standings := []
	for row in game.state.standings:
		standings.append("#%d  %s · %d Cassino points" % [row.place,row.name,row.points])
		var parts: Dictionary = row.parts
		standings.append("Cassinos & aces %d · Most cards %d · Most spades %d · Sweeps %d" % [parts.specials,parts.cards,parts.spades,parts.sweeps])
	var record := {"standings":"\n".join(standings),"contract":"%d / %d campaign points" % [game.state.score + int(game.state.get("qualifier_credit",0)),game.target()],"payout":public_payout(),"forfeited":game.state.get("left_match",false)}
	record.slip = game.ScoreSlip.featured(game.state).duplicate(true)
	record.missed_target = game.state.result == "lost" and not record.forfeited and game.state.get("first_place",false)
	if game.state.result == "lost" and not record.forfeited: record.next_fixture = retry_reason()
	game.progress(game.state.color).get_or_add("venue_results",{})[game.venue().id] = record

func public_payout() -> String:
	if game.state.get("left_match",false): return "Forfeit · No rewards"
	var line := "%d credits · %d Cassino points" % [game.state.get("placement_credits",0),game.state.get("won_cassino_points",0)]
	if game.state.get("replay_payout",false): line += " · Replay rate 25%"
	if game.state.get("stake_paid",0): line += " · %d credits to your backer" % game.state.stake_paid
	if game.state.get("debt_paid",0): line += " · %d repaid" % game.state.debt_paid
	return line

func show_last_public_result() -> void:
	remember_public_result()
	var record := last_public_result()
	if record.is_empty(): return
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	if overlay.has_meta("score_slip_ticket"): overlay.remove_meta("score_slip_ticket")
	overlay.set_meta("last_result_review",true)
	panel(overlay,Rect2(137,77,686,445),DARK,GOLD,2)
	label_at(overlay,"LAST RESULT",Rect2(163,94,623,41),27,GOLD)
	var rows := story_column(Rect2(164,149,630,296))
	story_paragraph(rows,game.venue().name,record.standings)
	story_paragraph(rows,"Campaign target",record.contract)
	story_paragraph(rows,"Payout",record.payout)
	if record.has("next_fixture"): story_paragraph(rows,"Next fixture",record.next_fixture)
	if not record.get("slip",{}).is_empty():
		button(overlay,"SEE THE HAND",Rect2(165,458,273,40),show_score_slip.bind(record.slip,false))
	button(overlay,"BACK TO VENUE",Rect2(496,458,296,40),close_collection).grab_focus()

func open_score_tally() -> void:
	if locked or is_instance_valid(overlay):
		return
	var standings: Array = game.state.get("standings", [])
	if standings.is_empty():
		return
	if table_comments_enabled() and not game.state.has("table_close_lines") and not game.state.get("forfeited",false) and not game.state.get("left_match",false):
		game.state.table_close_lines = reactions.closing(game)
	game.state.tally_seen = true
	if career_fixture_finished(): game.state.career_result_page = "tally"
	remember_public_result()
	save_state()
	story_overlay()
	draw_score_tally()

func draw_score_tally(review_deal := false) -> void:
	clear(overlay)
	if overlay.has_meta("score_slip_ticket"): overlay.remove_meta("score_slip_ticket")
	var custom_final := finished_custom_match()
	if custom_final: overlay.set_meta("tournament_tab","final_deal" if review_deal else "result_tally")
	var standings: Array = game.state.standings
	var forfeited: bool = game.state.get("left_match",false)
	var public_result: bool = game.story_available() and not game.is_guest_duel() and not game.state.get("practice",false)
	var ladder_final: bool = game.state.has("ladder_result")
	var career_final := not ladder_final and career_fixture_finished()
	if ladder_final:
		overlay.set_meta("career_result_back", draw_ladder_result)
	elif career_final:
		overlay.set_meta("career_result_back", open_career_match_summary)
	elif game.is_guest_duel():
		overlay.set_meta("career_result_back", continue_match_result)
	var inset := -25 if public_result else (4 - standings.size()) * 33
	panel(overlay, Rect2(111, 65 + inset, 738, 467 - 2 * inset), DARK, GOLD, 2)
	var heading := "MATCH FORFEITED" if forfeited else "FALSE CLAIM · FORFEIT" if game.state.get("forfeited",false) else "TABLE STANDINGS"
	label_at(overlay,heading,Rect2(138,85+inset,600,40),30,GOLD)
	var tally_note: String = game.state.get("chest_receipt","Cassino points determine placement")
	var tally_names := {}
	if not career_final and not familiar_chest_receipt().is_empty(): tally_note = familiar_chest_receipt()
	if custom_final:
		tally_note = "Deal %d · Cassino points earned this deal" % game.state.level
	if game.is_guest_duel():
		var duel: Dictionary = game.state.visitor_duel
		if duel.has("variant") or duel.get("friendly",{}).get("deals",1) > 1:
			var rival := match_seat_name(1)
			tally_note = "Match total · You %d · %s %d" % [game.state.totals[0],rival,game.state.totals[1]]
			tally_names = {"You":seat_accent(0),rival:seat_accent(1)}
		elif duel.get("restricted",false):
			tally_note = "Deal %d of %d · Match margin %+d" % [duel.round,duel.get("deals",3),duel.margin]
		if not game.match_in_progress() and not game.state.get("forfeited",false):
			var outcome: String = {"guest_win":"Match won","guest_loss":"Match lost","guest_draw":"Match drawn"}.get(game.state.result,"")
			if not outcome.is_empty():
				tally_note = outcome if tally_note == "Cassino points determine placement" else outcome+" · "+tally_note
	if forfeited:
		tally_note = "You forfeited the match. Deal %d points are shown below." % game.state.level if custom_final else "You placed last. No rewards earned."
	if tally_names.is_empty() or forfeited:
		label_at(overlay,tally_note,Rect2(140,130+inset,672,24),16)
	else:
		named_line(overlay,tally_note,Rect2(140,130+inset,672,24),16,tally_names)
	var slip := game.ScoreSlip.featured(game.state)
	if not slip.is_empty():
		button(overlay,"SEE THE HAND",Rect2(635,86+inset,185,36),show_score_slip.bind(slip,false)).tooltip_text = "Revisit a scoring capture from this deal."
	var count := overlay.get_child(0).create_tween()
	var animate := not reduced_motion()
	var farewell: Array = game.state.get("table_close_lines",[]) if table_comments_enabled() else []
	for index in range(standings.size()):
		var row: Dictionary = standings[index]
		var y := 168 + inset + index * (56 if public_result else 69)
		HUD.plate(overlay,Rect2(138,y,684,54 if public_result else 61),HUD.FELT.darkened(.31) if row.seat == 0 else HUD.LACQUER,HUD.TEAL.darkened(.24) if row.seat == 0 else HUD.BRONZE)
		label_at(overlay, "#%d" % row.place, Rect2(150, y + 5, 52, 48), 24, PLACE_COLOURS[row.place-1], true)
		var line := {}
		for remark in farewell:
			if (game.state.players[remark.seat].get("team",remark.seat)) == row.seat:
				line = remark
				break
		var scorer := label_at(overlay,row.name,Rect2(220,y+1,476 if line.is_empty() else 198,33),
			FrontSettings.reading_size(19 if not line.is_empty() else 21),INK if game.partnerships() else seat_accent(row.seat),false,false)
		scorer.name = "TallyName%d" % int(row.seat)
		HUD.fit_label(scorer)
		if not line.is_empty():
			var spoken := label_at(overlay,wrap_table_comment(line.text),Rect2(425,y+1,284,34),13,actor_accent(line.actor))
			spoken.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			spoken.max_lines_visible = 2
			spoken.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			spoken.accessibility_name = line.actor + " · " + line.text
		var parts: Dictionary = row.parts
		var detail := "Cassinos & aces %d  ·  Most cards %d  ·  Most spades %d" % [parts.specials, parts.cards, parts.spades]
		match game.state.get("house", {}).get("scoring", "classic"):
			"spade": detail = "Cassinos & aces %d · Most cards %d · Spade points %d" % [parts.specials, parts.cards, parts.spades]
			"diamond": detail = "Seven & sets %d · Most cards %d · Most diamonds %d" % [parts.specials, parts.cards, parts.spades]
		if game.state.sweep_scoring:
			detail += "  ·  Sweeps %d" % parts.sweeps
		if parts.get("well_fed",0): detail += " · Well fed +1"
		if parts.get("charter",0): detail += " · %s +%d" % [game.secret_capture_label(),parts.charter]
		if parts.get("pack",0): detail += " · Deck +%d" % parts.pack
		if parts.get("tide_egg",0): detail += " · Turning Tide +%d" % parts.tide_egg
		HUD.fit_label(label_at(overlay,detail,Rect2(220,y+35,492,20),14,INK))
		var points: int = row.points
		var total := label_at(overlay, str(0 if animate else points), Rect2(722, y + 4, 84, 48), 31, GOLD, true)
		if animate:
			count.tween_method(func(value: float):
				if is_instance_valid(total): total.text = str(roundi(value)), 0.0, float(points), .30)
			count.tween_callback(func(): score_sound("count"))
	if not animate:
		count.kill()
	if ladder_final:
		button(overlay,"MATCH SUMMARY",Rect2(525,482-inset,296,34),draw_ladder_result,true).grab_focus()
		return
	if not game.tournament_series().is_empty():
		if review_deal:
			overlay.set_meta("series_back",show_match_deals)
			button(overlay,"BACK TO DEALS",Rect2(525,482-inset,296,34),show_match_deals,true).grab_focus()
			return
		if custom_final or game.tournament_series().get("fixture_filed",false):
			button(overlay,"TOURNAMENT SUMMARY",Rect2(525,482-inset,296,34),show_series,true).grab_focus()
			return
	if custom_final:
		var next := show_match_deals if review_deal else show_custom_match_summary
		var caption := "BACK TO DEALS" if review_deal else custom_summary_title()
		button(overlay,caption,Rect2(525,482-inset,296,34),next,true).grab_focus()
		return
	if forfeited and career_final:
		button(overlay,"MATCH SUMMARY",Rect2(575,482-inset,246,34),open_career_match_summary,true).grab_focus()
		return
	if forfeited:
		var captions := {"bar":"VISIT BAR","floor":"BACK TO VENUE"}
		var next := exit_match if after_forfeit.is_empty() else return_to_venue_floor.bind(after_forfeit)
		button(overlay,captions.get(after_forfeit,result_return_caption()),Rect2(575,482-inset,246,34),next,true).grab_focus()
		return
	if public_result:
		var last_row := 168 + inset + (standings.size()-1) * 56 + 54
		var detail := story_column(Rect2(140,last_row+6,682,495-last_row-6))
		detail.add_theme_constant_override("separation",3)
		var summary := ["Campaign target · %d / %d campaign points" % [game.state.score + int(game.state.get("qualifier_credit",0)),game.target()],"Payout · "+public_payout()]
		if game.state.result == "lost": summary.append(retry_reason())
		elif not game.state.get("signature_awarded","").is_empty(): summary.append("Unlocked · "+str(game.state.signature_awarded))
		for i in summary.size():
			var line := Label.new()
			line.text = game.Ninth.display(game,summary[i])
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.add_theme_font_size_override("font_size",FrontSettings.reading_size(16))
			line.add_theme_color_override("font_color",GOLD if i == 0 else INK)
			detail.add_child(line)
	elif game.is_guest_duel() and game.state.visitor_duel.has("cutting_result"):
		var response := story_column(Rect2(140,424-inset,495,90))
		story_paragraph(response,"At the scorer’s rail",game.state.visitor_duel.cutting_result)
		if game.state.visitor_duel.has("delivery_receipt"):
			story_paragraph(response,"Delivery received",game.state.visitor_duel.delivery_receipt)
		if game.state.visitor_duel.has("delivery_notice"):
			story_paragraph(response,"At the delivery desk",game.state.visitor_duel.delivery_notice)
	elif game.is_guest_duel() and game.state.visitor_duel.has("delivery_notice"):
		var desk := story_column(Rect2(140,424-inset,495,90))
		story_paragraph(desk,"At the delivery desk",game.state.visitor_duel.delivery_notice)
	elif game.is_guest_duel() and game.state.visitor_duel.has("delivery_receipt"):
		var receipt := story_column(Rect2(140,443-inset,490,76))
		story_paragraph(receipt, "Delivery received", game.state.visitor_duel.delivery_receipt)
	elif game.is_guest_duel() and (game.state.visitor_duel.has("guest") or game.state.visitor_duel.has("asylum")):
		var receipt := story_column(Rect2(140,421-inset,490,95))
		story_paragraph(receipt,game.duel_opponent().name,game.state.visitor_duel.outcome)
	elif game.is_guest_duel():
		var result_rows := story_column(Rect2(140,424-inset,494,88))
		story_paragraph(result_rows,"",sentence(game.state.visitor_duel.outcome))
	if career_final:
		button(overlay,"MATCH SUMMARY",Rect2(575,482-inset,246,34),open_career_match_summary,true).grab_focus()
		return
	var proceed := continue_match_result if game.is_guest_duel() or (game.story_available() and not game.state.get("practice",false)) else close_collection
	var caption := "OPEN CHEST" if public_result and game.state.has("victory_reward") and familiar_chest_receipt().is_empty() else "BACK TO VENUE" if public_result else "CONTINUE"
	if game.is_guest_duel(): caption = "NEXT DEAL" if game.match_in_progress() else result_return_caption()
	button(overlay,caption,Rect2(575,482-inset,246,34),proceed,true).grab_focus()

func finished_custom_match() -> bool:
	return game.is_classic() and practice_drill < 0 and (game.state.result in ["won","practice_done"] or game.state.get("left_match",false))

func custom_summary_title() -> String:
	return "TOURNAMENT SUMMARY" if game.is_tournament() else "MATCH SUMMARY"

const MatchAward = preload("res://scripts/match_award.gd")

func match_award(outcome: String, caption: String, area: Rect2, placement: int, names := {}) -> void:
	var award := MatchAward.new()
	overlay.add_child(award)
	award.setup(outcome,game.Ninth.display(game,caption),area,reduced_motion(),placement,names,game)
	if game.state.get("match_summary_seen",false): return
	game.state.match_summary_seen = true
	save_state()
	if not effects_on: return
	match outcome:
		"win":
			play_score_group(ScoreDirector.Acoustics.sample("trumpet_three",.68,0),-16,1,"ScoreTrumpet")
			play_score_group(ScoreDirector.Acoustics.sample("cymbal_tap",.52,0),-18,1,"ScoreCymbals")
		"loss":
			play_score_group(ScoreDirector.Acoustics.sample("brush_sweep",.25,0),-16,1,"ScorePercussion")
			play_score_group(ScoreDirector.Acoustics.sample("upright_bass",.36,0),-19,.92,"ScoreRhythm")
		_:
			score_sound("count",.45)

func custom_entrant(seat: int) -> String:
	if not game.partnerships():
		return match_seat_name(seat)
	var partners: Array = game.state.players.filter(func(player): return player.team == seat)
	return " & ".join(partners.map(func(player): return match_seat_name(player.seat)))

func match_seat_name(seat: int) -> String:
	var name: String = game.state.players[seat].name
	return name if seat == 0 else Emphasis.Speech.display_name(name)

func match_name_colours() -> Dictionary:
	var colours := {}
	for player in game.state.players:
		colours[match_seat_name(player.seat)] = seat_accent(player.seat)
	return colours

func show_custom_match_summary() -> void:
	if not game.tournament_series().is_empty():
		show_series()
		return
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	overlay.set_meta("tournament_tab","standings")
	if overlay.has_meta("score_slip_ticket"): overlay.remove_meta("score_slip_ticket")
	var state := game.state
	var entries := []
	var totals: Array = state.totals
	var surrendered: bool = state.get("left_match",false) or state.get("forfeited",false)
	for seat in totals.size():
		entries.append({"seat":seat,"name":custom_entrant(seat),"score":totals[seat],"dq":seat == 0 and surrendered})
	entries.sort_custom(func(a,b):
		if a.dq != b.dq: return not a.dq
		return a.score > b.score if a.score != b.score else a.seat < b.seat)
	var leaders := entries.filter(func(row): return not row.dq and row.score == entries[0].score)
	var player_first: bool = not surrendered and totals[0] == entries[0].score
	var outcome := "loss"
	if player_first: outcome = "tie" if leaders.size() > 1 else "win"
	var winner_names := ", ".join(leaders.map(func(row): return row.name))
	var headline := ("Joint first place · " if leaders.size() > 1 else "Winning pair · " if game.partnerships() else "Winner · ") + winner_names
	var title := custom_summary_title()
	var placement := MatchAward.rank_at(entries,0)
	if game.Festivals.is_fixture(game):
		var fixture: Dictionary = state.house.festival
		title = "FESTIVAL · " + game.Festivals.fixture_title(fixture.id,fixture.round).to_upper()
		var edition := game.Festivals.part(game,fixture.id,fixture.year)
		var competition: String = game.Festivals.catalogue()[fixture.id].contest
		if not edition.get("out",false) and not edition.get("won",false):
			outcome = "advance" if competition in ["knockout","bracket"] or (competition == "cinema_groups" and edition.round == 3) else "scheduled"
			if game.Ladder.active(game):
				headline = game.Festivals.fixture_title(fixture.id,int(edition.round)) + " is ready."
			else:
				var next := game.Festivals.fixture_night(fixture.id,fixture.year,edition)
				headline = ("Deciding deal · " if edition.get("league",{}).has("decider") else "Next fixture · ") + game.Festivals.HISTORY.date_for_night(next)
		elif edition.has("league"):
			outcome = "win" if edition.get("won",false) else "loss"
			placement = game.Festivals.league_placement(edition,surrendered)
			headline = "You and %s won the league." % edition.league.pairs[0][1] if outcome == "win" else "League standings · Your pair finished %d of %d" % [placement,edition.league.pairs.size()]
		elif edition.has("aggregate") and not surrendered:
			outcome = "win" if edition.get("won",false) else "loss"
			placement = 1 if outcome == "win" else 2
			headline = "Two-leg aggregate · Your pair %d · Opponents %d" % [edition.aggregate[0],edition.aggregate[1]]
		elif edition.has("swiss") and not surrendered:
			outcome = "win" if edition.get("won",false) else "loss"
			placement = game.Series.rank(edition.swiss,range(edition.swiss.names.size())).find(0)+1
			headline = "Swiss standings · You finished %d of %d" % [placement,edition.swiss.names.size()]
		elif competition == "cinema_groups" and int(fixture.round) < 3 and not surrendered:
			outcome = "loss"
			placement = game.Series.rank(edition.cinema,edition.cinema.groups[0]).find(0)+1
			headline = "Group A · You finished %d of %d" % [placement,edition.cinema.groups[0].size()]
	var inset := (4-entries.size())*24
	panel(overlay,Rect2(95,42+inset,770,516-2*inset),DARK,GOLD,2)
	label_at(overlay,title,Rect2(122,55+inset,716,35),27,GOLD)
	var entrants := match_name_colours()
	match_award(outcome,headline,Rect2(122,98+inset,716,83),placement,entrants)
	var format_note := "Deal %d of %d" % [state.level,state.house.get("deals",3)]
	if state.get("practice",false):
		format_note = "Practice deal"
	elif game.target_race():
		format_note = "First to %d %s · Finished on deal %d" % [state.goal,"point" if state.goal == 1 else "points",state.level]
	elif state.level > int(state.house.get("deals",3)):
		format_note = "Decided in overtime · Deal %d" % state.level
	var ruleset: String = state.house.get("template","Classic")
	label_at(overlay,"%s · %s" % [ruleset,format_note],Rect2(122,189+inset,716,31),18,INK)
	label_at(overlay,"PLACE",Rect2(123,233+inset,75,20),14,GOLD)
	label_at(overlay,"PAIR" if game.partnerships() else "PLAYER",Rect2(208,233+inset,365,20),14,GOLD)
	label_at(overlay,"FINAL DEAL",Rect2(584,233+inset,108,20),14,GOLD,true)
	label_at(overlay,"MATCH TOTAL",Rect2(700,233+inset,130,20),14,GOLD,true)
	var final_points := {}
	for standing in state.standings: final_points[standing.seat] = standing.points
	var place := 1
	for index in entries.size():
		var row: Dictionary = entries[index]
		if index > 0 and (row.score != entries[index-1].score or row.dq): place = index+1
		var y := 260 + inset + index*48
		HUD.plate(overlay,Rect2(122,y,716,43),HUD.FELT.darkened(.31) if row.seat == 0 else HUD.LACQUER,HUD.TEAL.darkened(.24) if row.seat == 0 else HUD.BRONZE)
		label_at(overlay,"#%d" % place,Rect2(133,y,67,43),22,PLACE_COLOURS[place-1])
		var entrant: String = row.name
		if row.dq: entrant += " · False claim" if state.get("forfeited",false) else " · Forfeit"
		var area := Rect2(208,y,367,43)
		if game.partnerships():
			named_line(overlay,entrant,area,17,entrants)
		else:
			var name_plate := label_at(overlay,entrant,area,20,seat_accent(row.seat),false,false)
			name_plate.name = "SummaryName%d" % int(row.seat)
			name_plate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_plate.tooltip_text = entrant
			name_plate.mouse_filter = Control.MOUSE_FILTER_PASS
		label_at(overlay,str(final_points.get(row.seat,"—")),Rect2(584,y,108,43),19,INK,true)
		label_at(overlay,"%d %s" % [row.score,"pt" if row.score == 1 else "pts"],Rect2(700,y,130,43),21,INK,true)
	button(overlay,"DEAL BREAKDOWN",Rect2(122,493-inset,238,39),show_match_deals)
	if game.Festivals.is_fixture(game):
		button(overlay,"RETURN TO FESTIVAL",Rect2(585,493-inset,254,39),leave_table,true).grab_focus()
		return
	button(overlay,"PLAY AGAIN",Rect2(382,493-inset,203,39),func():
		remove_table_overlay()
		advance(),true)
	button(overlay,"MAIN MENU",Rect2(637,493-inset,201,39),leave_table).grab_focus()

func show_match_deals() -> void:
	clear(overlay)
	if overlay.has_meta("series_back"): overlay.remove_meta("series_back")
	overlay.set_meta("tournament_tab","deals")
	if overlay.has_meta("score_slip_ticket"): overlay.remove_meta("score_slip_ticket")
	panel(overlay,Rect2(95,60,770,480),DARK,GOLD,2)
	label_at(overlay,"DEAL BREAKDOWN",Rect2(122,80,711,40),30,GOLD)
	var state := game.state
	var scores: Dictionary = state.get("deal_scores",{}).duplicate()
	var latest := str(state.level)
	if not scores.has(latest) and not state.get("standings",[]).is_empty():
		var last: Array = state.totals.duplicate()
		for row in state.standings: last[row.seat] = row.points
		scores[latest] = last
	var earlier: Array = state.totals.duplicate()
	for deal: Array in scores.values():
		for i in deal.size(): earlier[i] -= deal[i]
	var labels := PackedStringArray()
	for i in earlier.size(): labels.append(custom_entrant(i))
	var rows := story_column(Rect2(122,137,710,311))
	var names := match_name_colours()
	var grid := GridContainer.new()
	grid.columns = labels.size()+1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("v_separation",12)
	rows.add_child(grid)
	var cell := func(copy: String,ink: Color):
		var entry := Label.new()
		entry.text = copy
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entry.add_theme_font_size_override("font_size",17)
		entry.add_theme_color_override("font_color",ink)
		grid.add_child(entry)
	cell.call("Deal",GOLD)
	for index in labels.size():
		if game.partnerships():
			Emphasis.paragraph(grid,labels[index],INK,names,17,[],game)
		else:
			cell.call(labels[index],seat_accent(index))
	# Earlier save versions kept the total and final tally, not individual deals.
	if scores.size() < state.level:
		cell.call("Earlier combined",INK)
		for score in earlier: cell.call(str(score),INK)
	for n in range(1,state.level+1):
		if not scores.has(str(n)): continue
		cell.call(str(n),INK)
		for score in scores[str(n)]: cell.call(str(score),INK)
	cell.call("Total",GOLD)
	for score in state.totals: cell.call(str(score),GOLD)
	if not state.get("standings",[]).is_empty():
		button(overlay,"FINAL DEAL TALLY",Rect2(125,478,245,38),draw_score_tally.bind(true))
	button(overlay,"BACK TO STANDINGS",Rect2(524,478,307,38),show_custom_match_summary,true).grab_focus()

const TournamentSeries = preload("res://scripts/tournament_series.gd")

func series_heading(series: Dictionary) -> String:
	if series.get("fixture_filed",false):
		return TournamentSeries.last_played(series).get("label",TournamentSeries.heading(series))
	return TournamentSeries.heading(series)

func series_name(series: Dictionary, id: int) -> String:
	var name := str(series.names[id]) if id == 0 else Emphasis.Speech.display_name(series.names[id])
	if series.partners: name += " & " + Emphasis.Speech.display_name(series.names[id+2])
	return name

func series_name_colours(series: Dictionary) -> Dictionary:
	var colours := {}
	for index in series.names.size():
		var name := str(series.names[index]) if index == 0 else Emphasis.Speech.display_name(series.names[index])
		colours[name] = seat_accent(0) if index == 0 else actor_accent(series.names[index])
	return colours

func series_table(series: Dictionary, ids: Array, title: String, area: Rect2) -> void:
	HUD.plate(overlay,area,HUD.LACQUER,HUD.BRONZE)
	label_at(overlay,title,Rect2(area.position+Vector2(10,5),Vector2(area.size.x-120,24)),16,GOLD)
	label_at(overlay,"PTS     +/−",Rect2(area.end.x-106,area.position.y+5,98,24),14,GOLD,true)
	var ordered := TournamentSeries.rank(series,ids)
	var names := series_name_colours(series)
	var place := 1
	for index in ordered.size():
		var id: int = ordered[index]
		if index > 0 and (series.format != "standard" or not TournamentSeries.same_rank(series,id,ordered[index-1])):
			place = index+1
		var y := area.position.y+31+index*23
		var ink := GOLD if id == 0 else INK
		var name := "%d. %s" % [place,series_name(series,id)]
		var cell_area := Rect2(area.position.x+10,y,area.size.x-116,23)
		if series.partners:
			named_line(overlay,name,cell_area,15,names)
		else:
			var entry := label_at(overlay,name,cell_area,15,names[series_name(series,id)],false,false)
			entry.tooltip_text = name
			entry.mouse_filter = Control.MOUSE_FILTER_PASS
		label_at(overlay,"%2d     %+d" % [series.points.get(str(id),0),series.margin.get(str(id),0)],
			Rect2(area.end.x-106,y,98,23),15,ink,true)

func series_bracket(series: Dictionary, offset: int) -> void:
	for round in range(3):
		var x := 111+round*249
		var y := 176+offset
		label_at(overlay,TournamentSeries.ROUNDS[round].to_upper(),Rect2(x,y,235,26),16,GOLD,true)
		var pairs: Array = series.bracket[round] if round < series.bracket.size() else []
		var scores := {}
		for result in series.history:
			if result.label != TournamentSeries.ROUNDS[round]: continue
			for index in result.table.size(): scores[result.table[index]] = result.scores[index]
		for fixture in [4,2,1][round]:
			var pair: Array = pairs[fixture] if fixture < pairs.size() else []
			var top: int = y+30+[0,31,93][round]+fixture*[62,124,0][round]
			var outline := GOLD if 0 in pair else HUD.BRONZE
			HUD.plate(overlay,Rect2(x,top,235,52),HUD.LACQUER,outline)
			for seat in range(2):
				var id: int = pair[seat] if not pair.is_empty() else -1
				var name := series_name(series,id) if id >= 0 else "Winner %s %d" % ["QF" if round == 1 else "SF",fixture*2+seat+1]
				var ink := GOLD if id == 0 else INK
				var name_ink := seat_accent(0) if id == 0 else actor_accent(series.names[id]) if id > 0 else ink
				var cell := label_at(overlay,name,Rect2(x+8,top+3+seat*23,191,23),14,name_ink,false,false)
				cell.tooltip_text = name
				cell.mouse_filter = Control.MOUSE_FILTER_PASS
				label_at(overlay,str(scores.get(id,"—")),Rect2(x+200,top+3+seat*23,27,23),14,ink,true)

func series_history(series: Dictionary, offset: int) -> void:
	var rows := story_column(Rect2(111,176+offset,735,300-offset))
	var names := series_name_colours(series)
	if series.history.is_empty():
		story_paragraph(rows,"","Match results appear here as they are filed.")
	for index in range(series.history.size()-1,-1,-1):
		var match_row: Dictionary = series.history[index]
		var scores := PackedStringArray()
		for seat in match_row.table.size():
			scores.append("%s %d" % [series_name(series,match_row.table[seat]),match_row.scores[seat]])
		story_paragraph(rows,match_row.label+" · Simulated" if match_row.simulated else match_row.label,"  ·  ".join(scores),false,names)

func show_series(page := "standings") -> void:
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	if overlay.has_meta("tournament_tab"): overlay.remove_meta("tournament_tab")
	var series := game.tournament_series()
	var finished := finished_custom_match()
	var filed: bool = series.get("fixture_filed",false)
	overlay.set_meta("series_back",leave_table if finished and page == "standings" else close_collection if page == "standings" else show_series)
	panel(overlay,Rect2(90,43,780,515),DARK,GOLD,2)
	var name := TournamentSeries.title(series.format)
	label_at(overlay,name.to_upper()+" TOURNAMENT",Rect2(112,56,735,33),27,GOLD)
	var note := series_heading(series)
	var place := 0
	if finished and not series.get("withdrawn",false) and not game.state.get("left_match",false):
		match series.format:
			"standard":
				place = 1+series.table.filter(func(id): return id != 0 and TournamentSeries.rank(series,[0,id])[0] != 0).size()
			"knockout": place = 1 if series.leaders == [0] else 4-series.eliminated.find(0)
			"championship":
				if series.leaders == [0]: place = 1
				elif series.bracket.size() == 3 and series.bracket[2][0].has(0): place = 2
	var awarded := place > 0 and page == "standings"
	var offset := 30 if awarded else 0
	var names := series_name_colours(series)
	if finished:
		var leaders := PackedStringArray()
		for id in series.leaders: leaders.append(series_name(series,id))
		note = "Tournament forfeited" if game.state.get("left_match",false) or series.get("withdrawn",false) else ("Champion · " if leaders.size() == 1 else "Joint winners · ") + ", ".join(leaders)
		if series.has("exit_stage"): note = series.exit_stage + " exit  ·  " + note
		if awarded:
			match_award("win" if series.leaders == [0] else "tie" if 0 in series.leaders else "loss",note,Rect2(112,87,735,74),place,names)
		elif 0 not in series.leaders and not leaders.is_empty(): note = "Better luck next time!  ·  " + note
	elif filed:
		var last := TournamentSeries.last_played(series)
		note += " · " + "–".join(last.scores.map(func(score): return str(score))) + "   →   "
		note += "Next match" if series.format == "standard" else TournamentSeries.heading(series) if series.format == "championship" else "Final" if series.table.size() == 2 else "Three players remain"
	if not awarded:
		if finished: named_line(overlay,note,Rect2(112,96,735,34),17,names)
		else: label_at(overlay,note,Rect2(112,96,735,34),17,INK)
	button(overlay,"STANDINGS",Rect2(111,135+offset,160,31),show_series.bind("standings"),page == "standings")
	button(overlay,"MATCH RESULTS",Rect2(282,135+offset,172,31),show_series.bind("results"),page == "results")
	if not series.bracket.is_empty():
		button(overlay,"BRACKET",Rect2(465,135+offset,153,31),show_series.bind("bracket"),page == "bracket")
	if page == "bracket":
		series_bracket(series,offset)
	elif page == "results":
		series_history(series,offset)
	elif series.format == "championship":
		for index in series.groups.size():
			series_table(series,series.groups[index],"GROUP "+TournamentSeries.GROUPS[index],
				Rect2(112+index%2*375,175+offset+floori(index/2.0)*134,360,128))
		label_at(overlay,"Win 3 · Draw 1 · Loss 0   |   Top two advance. Ties use +/−, then the draw.",Rect2(112,448+offset,735,28),15,INK)
	elif series.format == "standard":
		series_table(series,series.table,"LEAGUE TABLE",Rect2(112,176+offset,735,133))
		var points: String = ["","", "3 for a win, 1 for a draw, 0 for a loss.","3 / 1 / 0 league points by place.","3 / 2 / 1 / 0 league points by place."][series.table.size()]
		label_at(overlay,points,Rect2(112,327+offset,735,25),16,INK)
		label_at(overlay,"Cassino point difference breaks ties in the league table.",Rect2(112,356+offset,735,25),16,INK)
	else:
		var ordered: Array = series.table + series.eliminated.duplicate()
		for index in ordered.size():
			var id: int = ordered[index]
			var status := "Eliminated" if id in series.eliminated else "Champion" if finished and id in series.leaders else "Still in play"
			label_at(overlay,series_name(series,id)+"  ·  "+status,Rect2(118,181+offset+index*43,700,37),19,names[series_name(series,id)],false,false)
		label_at(overlay,"The lowest scorer leaves after each match. A tie for last adds a deal.",Rect2(112,380+offset,735,38),16,INK)
	if (filed or finished) and not game.state.get("deal_scores",{}).is_empty():
		button(overlay,"DEAL BREAKDOWN",Rect2(325,504,220,36),show_match_deals)
	if finished:
		button(overlay,"PLAY AGAIN",Rect2(111,504,192,36),continue_series,true)
		button(overlay,"MAIN MENU",Rect2(657,504,190,36),leave_table).grab_focus()
	elif filed:
		button(overlay,"SAVE & MENU",Rect2(111,504,205,36),leave_table)
		button(overlay,"NEXT MATCH",Rect2(657,504,190,36),continue_series,true).grab_focus()
	else:
		button(overlay,"BACK TO TABLE",Rect2(642,504,205,36),close_collection,true).grab_focus()

func continue_series() -> void:
	save_state()
	if save_error:
		if not overlay.has_node("ResultSaveError"):
			var notice := label_at(overlay,"Couldn’t save. Try again.",Rect2(350,474,310,24),15,GOLD,true)
			notice.name = "ResultSaveError"
		return
	remove_table_overlay()
	advance()

func career_fixture_finished() -> bool:
	return not game.is_classic() and not game.state.get("practice",false) and not game.state.get("standings",[]).is_empty() and not game.state.result.is_empty() and not game.match_in_progress()

func set_career_result_page(page: String) -> bool:
	var previous: String = game.state.get("career_result_page","tally")
	game.state.career_result_page = page
	save_state()
	if save_error:
		game.state.career_result_page = previous
		game.capture_snapshot()
		if not overlay.has_node("ResultSaveError"):
			var notice := label_at(overlay,"Couldn’t save. Try again.",Rect2(141,518,470,21),15,GOLD)
			notice.name = "ResultSaveError"
		return false
	return true

func open_career_match_summary() -> void:
	if set_career_result_page("summary"): draw_career_match_summary()

func review_career_tally() -> void:
	if set_career_result_page("tally"): draw_score_tally()

func draw_career_match_summary() -> void:
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	overlay.set_meta("career_result_back",review_career_tally)
	var state := game.state
	var duel: Dictionary = state.get("visitor_duel",{})
	var forfeited: bool = state.get("left_match",false)
	var lose: bool = state.result in ["lost","guest_loss"] or forfeited or state.get("forfeited",false)
	var outcome := "loss" if lose else "tie" if state.result == "guest_draw" else "win"
	var venue_name: String = game.venue().name if duel.is_empty() else Journeys.destination(game).name
	var opponent := Emphasis.Speech.display_name(state.players[1].name)
	var subheading := ""
	if forfeited: subheading = "Match forfeited · Last place"
	elif state.get("forfeited",false): subheading = "False claim · Match forfeited"
	elif duel.is_empty():
		if lose and state.get("first_place",false): subheading = "First in Cassino · Campaign target missed"
		elif lose:
			var placement: int = state.standings.filter(func(row): return row.seat == 0)[0].place
			subheading = "Joint first · An outright win was required" if placement == 1 else "You finished %s in Cassino" % PLACE_NAMES[placement-1]
		elif not game.boss().is_empty(): subheading = "Title match won"
		else: subheading = "Campaign fixture won"
	elif outcome == "tie": subheading = "You drew with %s" % opponent
	elif lose:
		if duel.get("tide",-1) == 3 and state.players[0].points > state.players[1].points:
			subheading = "You won the deal by one point. The seat required two."
		else: subheading = "%s wins the match" % opponent
	else: subheading = "You defeated %s" % opponent
	panel(overlay,Rect2(113,53,734,492),DARK,GOLD,2)
	label_at(overlay,"MATCH SUMMARY",Rect2(139,73,681,40),29,GOLD)
	var position := 1
	if lose and (forfeited or state.get("forfeited",false)):
		position = state.players.size()
	elif not duel.is_empty() and (duel.has("variant") or duel.get("friendly",{}).get("deals",1) > 1):
		position = 2 if state.totals[1] > state.totals[0] else 1
	elif duel.get("restricted",false) and duel.get("deals",3) > 1:
		position = 2 if duel.get("margin",0) < 0 else 1
	else:
		for standing in state.standings:
			if standing.seat == 0:
				position = standing.place
				break
	var entrants := match_name_colours()
	match_award(outcome,subheading,Rect2(140,123,679,92),position,entrants if not duel.is_empty() else {})
	var lines := story_column(Rect2(143,231,674,238))
	if duel.is_empty():
		if lose and not forfeited:
			story_paragraph(lines,"Next fixture",retry_reason() + " Return to the venue and choose Take Your Seat when you’re ready.")
		var order := PackedStringArray()
		for row in state.standings:
			order.append("#%d  %s · %d %s" % [row.place,match_seat_name(row.seat),row.points,"pt" if row.points == 1 else "pts"])
		story_paragraph(lines,venue_name,"\n".join(order),false,entrants)
		var receipt := "Payout · " + public_payout()
		if not forfeited:
			receipt = "Campaign target · %d / %d points\n" % [state.score + int(state.get("qualifier_credit",0)),game.target()] + receipt
		story_paragraph(lines,"",receipt)
		if lose and not forfeited and needs_deck_retry_advice():
			story_paragraph(lines,"Before the next deal",deck_retry_advice())
		preload("res://scripts/campaign_lessons.gd").inline_tip(game,lines,"results")
	elif forfeited:
		story_paragraph(lines,venue_name,"You left the match. No prize awarded.")
	else:
		var score := ""
		if duel.has("variant") or duel.get("friendly",{}).get("deals",1) > 1:
			score = "%s %d · %s %d" % [state.players[0].name,state.totals[0],opponent,state.totals[1]]
			var deals: int = duel.get("round",1)
			score += " · %d %s" % [deals,"deal" if deals == 1 else "deals"]
		elif duel.get("restricted",false) and duel.get("deals",3) > 1:
			score = "%d deals · Your aggregate margin: %+d points" % [duel.round,duel.margin]
		else:
			for row in state.standings:
				if not score.is_empty(): score += " · "
				score += "%s %d" % [match_seat_name(row.seat),row.points]
		story_paragraph(lines,venue_name,score,false,entrants)
		if not duel.get("outcome","").is_empty(): story_paragraph(lines,"",sentence(duel.outcome))
	button(overlay,"DEAL STATS",Rect2(144,482,190,38),review_career_tally)
	var caption := result_return_caption() if not duel.is_empty() else "BACK TO VENUE"
	var next := continue_match_result
	if forfeited:
		var destination: String = state.get("forfeit_destination",after_forfeit)
		caption = {"bar":"VISIT BAR","floor":"BACK TO VENUE"}.get(destination,result_return_caption())
		next = exit_match if destination.is_empty() else return_to_venue_floor.bind(destination)
	elif state.has("victory_reward"):
		var chest_note := familiar_chest_receipt()
		if chest_note.is_empty(): caption = "OPEN CHEST"
		else: story_paragraph(lines,"",chest_note)
	button(overlay,caption,Rect2(530,482,285,38),next,true).grab_focus()

func continue_match_result() -> void:
	if game.state.get("awaiting_seat",false):
		close_collection()
		return
	var checkpoint := "post_private_result" if game.is_guest_duel() else "post_result_floor"
	game.state[checkpoint] = true
	save_state()
	if save_error:
		game.state.erase(checkpoint)
		game.capture_snapshot()
		label_at(overlay,"Couldn’t save. Try again.",Rect2(141,517,470,26),16,GOLD)
		return
	close_collection(false,true)

func show_score_slip(slip: Dictionary, after: bool, from_ticket := false) -> void:
	clear(overlay)
	overlay.set_meta("score_slip_ticket",from_ticket)
	panel(overlay,Rect2(110,62,740,474),DARK,GOLD,2)
	card_widget(overlay,slip.card,Vector2(167,111),1.0,false)
	label_at(overlay,"Your capture" if slip.actor=="You" else slip.actor + "’s capture",Rect2(206,75,605,40),27,GOLD)
	label_at(overlay,"Played  ·  "+ Rules.card_name(slip.card),Rect2(206,114,605,35),18,INK)
	var rows := story_column(Rect2(141,158,677,299))
	var cards: Array = slip.left if after else slip.before
	story_paragraph(rows,"Left on the cloth" if after else "On the cloth","Empty." if cards.is_empty() else "")
	var felt := HFlowContainer.new()
	rows.add_child(felt)
	for card in cards:
		var cell := Control.new()
		cell.custom_minimum_size = CARD_SIZE
		felt.add_child(cell)
		card_widget(cell,card,CARD_SIZE/2,1.0,not after and card in slip.taken)
	if after:
		story_paragraph(rows,"Taken",game.ScoreSlip.account(slip))
		var points := " · ".join(slip.stamps)
		if points: story_paragraph(rows,"On the score slip",points)
		if cards.size() == 1:
			story_paragraph(rows,"",Rules.spoken_label(cards[0]) + " stayed on the cloth. No sweep.")
		if slip.has("lead"):
			story_paragraph(rows,"The running count","That take put %s ahead by %d on points already secured." % ["you" if slip.actor=="You" else slip.actor,slip.lead])
		var missed: bool = last_public_result().get("missed_target",false) if overlay.get_meta("last_result_review",false) else game.state.result == "lost" and game.state.get("first_place",false)
		if missed:
			story_paragraph(rows,"Qualification","You finished first in Cassino. The campaign score fell short of the target.")
	else:
		story_paragraph(rows,"","The gold edges mark the cards taken.")
	var archive: bool = overlay.get_meta("last_result_review",false)
	button(overlay,"LAST RESULT" if archive else "TITLE TICKET" if from_ticket else "SCORE TALLY",Rect2(141,471,195,39),show_last_public_result if archive else show_qualifier_ticket if from_ticket else draw_score_tally)
	button(overlay,"SHOW CAPTURE" if not after else "LAY IT OUT AGAIN",Rect2(559,471,260,39),show_score_slip.bind(slip,not after,from_ticket)).grab_focus()

func show_ladder_aftermath() -> void:
	var result: Dictionary = game.state.ladder_result
	if result.kind == "occult":
		draw_ladder_result()
		return
	var fixture: Dictionary = game.state.ladder_fixture
	if game.Ladder.Story.active(game) and result.outcome == "win":
		draw_ladder_result()
		return
	var line: String = fixture.get("won_line" if result.outcome == "win" else "lost_line","")
	if ladder_aftermath_seen or result.outcome == "forfeit" or line.is_empty() or fixture.kind == "exhibition" \
			or (game.Ladder.host_title(fixture) and result.outcome == "win") \
			or (game.state.get("ladder_reseat",false) and result.outcome != "win"):
		draw_ladder_result()
		return
	ladder_aftermath_seen = true
	if not is_instance_valid(overlay): story_overlay()
	clear(overlay)
	overlay.set_meta("ladder_aftermath",true)
	var speaker: String = fixture.opponents[0]
	conversation_stage(speaker)
	overlay.get_node("DialogueBox").set_meta("greeted",true)
	label_at(overlay,speaker,Rect2(394,88,510,42),28,GOLD)
	story_paragraph(story_column(Rect2(394,151,510,248)),"",line,false,{},speaker)
	preload("res://scripts/dialogue_actions.gd").install_skip(overlay.get_node("DialogueBox"),draw_ladder_result)
	button(overlay,"VIEW RESULT",Rect2(681,422,218,40),draw_ladder_result,true).grab_focus()

func draw_ladder_result() -> void:
	if not is_instance_valid(overlay): story_overlay()
	overlay.remove_meta("ladder_aftermath")
	overlay.remove_meta("career_result_back")
	overlay.remove_meta("score_slip_ticket")
	clear(overlay)
	var result: Dictionary = game.state.ladder_result
	if result.kind == "occult":
		draw_tide_result(result)
		return
	var passed: bool = result.outcome == "win"
	var title_won: bool = passed and result.kind == "boss"
	var championship: bool = title_won and game.Ladder.host_title(game.state.ladder_fixture)
	var first_view := not bool(game.state.get("match_summary_seen",false))
	var place := clampi(int(result.place),1,PLACE_NAMES.size())
	var note := ""
	match result.outcome:
		"win":
			note = "Final Cassino count · %d–%d" % [result.best,result.get("runner",game.state.standings[1].points)] if championship else \
				"Title match won · 1st place" if title_won else "Fixture won · 1st place"
		"draw": note = "Joint first · An outright win is required"
		"forfeit": note = "Match forfeited · Last place"
		_: note = "First in Cassino · Campaign target missed" if result.finished_first else "Finished %s in Cassino · 1st required" % PLACE_NAMES[place-1]
	if result.kind == "heat" and result.outcome == "loss" and result.finished_first:
		var next_target: int = game.Ladder.next_fixture(game).target
		if next_target < int(result.target):
			note = "First in Cassino · Rematch target %d" % next_target
	panel(overlay,Rect2(110,52,740,489),DARK,GOLD,2)
	if championship:
		label_at(overlay,"CHAMPIONSHIP FINAL",Rect2(134,64,528,36),26,GOLD).name = "SummaryHeading"
		HUD.fit_label(label_at(overlay,game.Ladder.champion_headline(game),Rect2(135,96,554,32),
			FrontSettings.reading_size(16),INK))
		var trophy := texture_at(overlay,game.Ladder.trophy_art(result.venue),Rect2(720,61,91,138))
		trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		trophy.name = "SummaryTrophy"
	else:
		label_at(overlay,"MATCH SUMMARY",Rect2(134,67,348,38),28,GOLD).name = "SummaryHeading"
		var venue := label_at(overlay,result.label,Rect2(492,70,334,33),17,INK)
		venue.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match_award("tie" if result.outcome == "draw" else "win" if passed else "loss",note,
		Rect2(134,130,552,69) if championship else Rect2(134,112,692,86),place)

	HUD.plate(overlay,Rect2(134,213,338,244),HUD.LACQUER,HUD.BRONZE)
	label_at(overlay,"CASSINO STANDINGS",Rect2(148,223,260,28),17,GOLD)
	for index in game.state.standings.size():
		var row: Dictionary = game.state.standings[index]
		var y: int = 254+index*40
		var yours := int(row.seat) == 0
		HUD.plate(overlay,Rect2(147,y,312,38),HUD.FELT.darkened(.31) if yours else HUD.WALNUT,
			HUD.TEAL.darkened(.24) if yours else HUD.BRONZE.darkened(.3))
		label_at(overlay,PLACE_NAMES[int(row.place)-1],Rect2(154,y,47,38),16,PLACE_COLOURS[int(row.place)-1],true)
		var scorer := label_at(overlay,row.name,Rect2(204,y+1,194,36),FrontSettings.reading_size(15),seat_accent(row.seat),false,false)
		scorer.name = "SummaryName%d" % int(row.seat)
		HUD.fit_label(scorer)
		label_at(overlay,"%d %s" % [row.points,"PT" if row.points == 1 else "PTS"],Rect2(399,y,53,38),15,INK,true)
	if result.kind == "boss" and not passed:
		label_at(overlay,"Title seat reserved",Rect2(150,418,305,25),14,INK)
	else:
		label_at(overlay,"Outright first secured" if result.finished_first else "Outright first required",Rect2(150,418,305,25),14,INK)
	draw_ladder_purse(result,championship)
	if title_won and first_view and not reduced_motion():
		var flourish := preload("res://scripts/title_celebration.gd").new()
		overlay.add_child(flourish)
		flourish.begin(championship)

	button(overlay,"DEAL STATS",Rect2(134,478,183,39),draw_score_tally).tooltip_text = "See how the Cassino points were counted."
	if championship:
		var closing := button(overlay,"CLOSING SCENE",Rect2(550,478,276,39),leave_table)
		HUD.style_action(closing,HUD.ActionStyle.PRIMARY)
		closing.grab_focus()
		return
	if title_won and result.venue == "asylum" and game.Asylum.ladder_night_pending(game):
		var invitation := button(overlay,"AFTER HOURS",Rect2(550,478,276,39),leave_table)
		HUD.style_action(invitation,HUD.ActionStyle.PRIMARY)
		invitation.grab_focus()
		return
	if title_won and not game.Ladder.title_upgrade(game).is_empty():
		var workshop := button(overlay,"TITLE UPGRADES",Rect2(550,478,276,39),leave_table)
		HUD.style_action(workshop,HUD.ActionStyle.PRIMARY)
		workshop.grab_focus()
		return
	var next := "NEXT FIXTURE" if passed else "RESEAT & REDRAW"
	var destination := "campaign" if passed else "retry"
	if result.kind == "exhibition":
		if not passed:
			destination = "retry_exhibition"
		elif game.Ladder.complete(game) or game.credits_available() < game.Ladder.fee_due(game):
			next = "PLAY ANOTHER EXHIBITION"
			destination = "exhibition"
		else:
			next = "NEXT CAMPAIGN MATCH"
	button(overlay,"APARTMENT",Rect2(329,478,209,39),leave_table)
	var proceed := button(overlay,next,Rect2(550,478,276,39),func():
		set_meta("ladder_continue",destination)
		leave_table())
	HUD.style_action(proceed,HUD.ActionStyle.PRIMARY)
	if not passed: proceed.tooltip_text = "Keep your deck, outfit and keepsake. Start a fresh opening draw."
	proceed.grab_focus()

func draw_tide_result(result: Dictionary) -> void:
	var won: bool = result.outcome == "win"
	panel(overlay,Rect2(110,94,740,411),DARK,GOLD,2)
	label_at(overlay,"THE TIDE OBSERVATORY",Rect2(136,110,675,44),28,GOLD).name = "SummaryHeading"
	var note := "The count holds. The other seat is empty." if won else "The chair is still occupied. A win needs a two-point lead."
	if result.outcome == "forfeit": note = "You left before the count. The seat is still open."
	match_award("win" if won else "tie" if result.outcome == "draw" else "loss",note,Rect2(136,166,688,85),result.place)
	HUD.plate(overlay,Rect2(136,266,688,133),HUD.LACQUER,HUD.BRONZE)
	label_at(overlay,"FINAL CASSINO COUNT",Rect2(158,277,641,26),16,GOLD)
	HUD.fit_label(label_at(overlay,game.persona_name(),Rect2(158,315,252,50),FrontSettings.reading_size(22),seat_accent(0),false,false))
	label_at(overlay,str(result.best),Rect2(410,315,47,50),25,INK,true)
	HUD.rule(overlay,Rect2(473,316,1,46))
	label_at(overlay,"Cthulhu",Rect2(489,315,246,50),22,seat_accent(1),false,false).name = "SummaryName1"
	label_at(overlay,str(result.runner),Rect2(744,315,47,50),25,INK,true)
	if won:
		var robes: String = game.Wardrobe.CTHULHU_ROBES_NAME
		var prize := label_at(overlay,robes+" earned · Legendary",Rect2(158,368,641,22),15,Loot.COLOURS[5])
		prize.name = "SummaryAttire"
		Loot.hover(prize,game.Wardrobe.use_tooltip(game,game.Wardrobe.CULTIST_ROBES))
	button(overlay,"DEAL STATS",Rect2(136,427,183,39),draw_score_tally)
	if not won: button(overlay,"APARTMENT",Rect2(331,427,199,39),leave_table)
	button(overlay,"SEE THE ENDING" if won else "RESEAT & REDRAW",Rect2(544,427,280,39),func():
		set_meta("ladder_continue","tide_ending" if won else "tide_retry")
		leave_table(),true).grab_focus()

func draw_ladder_purse(result: Dictionary, championship: bool) -> void:
	HUD.plate(overlay,Rect2(487,213,339,244),HUD.LACQUER,HUD.BRONZE)
	if result.get("card_count_title",false):
		label_at(overlay,"TITLE CONDITION",Rect2(502,221,306,25),16,GOLD)
		label_at(overlay,"Outright first at Cassino",Rect2(502,246,306,34),19,INK)
	else:
		label_at(overlay,"CAMPAIGN TARGET",Rect2(502,221,306,25),16,GOLD)
		var threshold := int(result.target) - int(result.score)
		var score := "—" if result.outcome == "forfeit" else "%d / %d" % [result.score,result.target]
		var condition := "Target met" if threshold <= 0 else "%d %s short" % [threshold,"point" if threshold == 1 else "points"]
		var total := label_at(overlay,score,Rect2(502,246,174,34),23)
		total.name = "SummaryCampaignScore"
		HUD.fit_label(total)
		if result.outcome != "forfeit":
			var status := label_at(overlay,condition,Rect2(680,250,131,27),14,HUD.TEAL if threshold <= 0 else GOLD)
			HUD.fit_label(status)
			if int(result.get("pressure",0)) > 0:
				status.tooltip_text = "Includes +%d pressure from rival captures." % result.pressure
				status.mouse_filter = Control.MOUSE_FILTER_PASS
	HUD.rule(overlay,Rect2(502,285,309,1))
	label_at(overlay,"PAYOUT",Rect2(502,293,124,24),16,GOLD)
	label_at(overlay,"%d credits" % result.credits,Rect2(661,289,150,30),19,INK,true).name = "SummaryPayout"
	var bonus: int = result.get("capture_bonus",0)
	if bonus > 0:
		var drinks_bonus: int = result.get("drink_bonus",0)
		var purse := "Win purse %d · Capture +%d" % [result.credits-bonus,bonus-drinks_bonus]
		if drinks_bonus > 0: purse += " · Drinks +%d" % drinks_bonus
		label_at(overlay,purse,Rect2(502,319,310,20),13,INK)
	if not str(result.trophy).is_empty():
		var reward: String = result.get("keepsake","")
		if reward.is_empty(): reward = game.Wardrobe.name_for(game,result.attire)
		var trophy: Texture2D = null if championship else game.Ladder.trophy_art(result.venue)
		if trophy:
			var picture := texture_at(overlay,trophy,Rect2(502,343,49,49))
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			picture.name = "SummaryTrophy"
		var x := 502 if championship else 561
		label_at(overlay,result.trophy,Rect2(x,343,810-x,23),15,GOLD)
		var host: String = game.state.get("ladder_fixture",{}).get("host","")
		if result.venue == "asylum" and not host.is_empty():
			var item: Dictionary = game.loot.item(game.Ladder.asylum_prize_id(host))
			var keepsake := texture_at(overlay,Loot.icon(generated_art,item),Rect2(x,366,26,27))
			keepsake.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			keepsake.name = "SummaryKeepsake"
			Loot.hover(keepsake,Loot.tooltip(item,"",true))
			x += 31
		var prize := label_at(overlay,reward,Rect2(x,369,810-x,21),14,Emphasis.ItemNames.colour(reward,INK,game))
		Loot.hover(prize,Emphasis.ItemNames.tooltip(reward,game))
		var deck_id: String = result.get("deck_reward","")
		if not deck_id.is_empty() and deck_id != "secret":
			var deck_prize := label_at(overlay,"%s deck unlocked" % game.color(deck_id).name,Rect2(x,389,810-x,19),14,card_art.deck_accent(deck_id,INK))
			deck_prize.name = "SummaryDeckReward"
			HUD.fit_label(deck_prize)
		if not str(result.get("keepsake","")).is_empty() and int(result.get("attire",-1)) >= 0:
			var outfit: String = game.Wardrobe.name_for(game,result.attire)
			var clothing := label_at(overlay,outfit,Rect2(557,391,253,19),14,Emphasis.ItemNames.colour(outfit,INK,game))
			clothing.name = "SummaryAttire"
			Loot.hover(clothing,game.Wardrobe.use_tooltip(game,result.attire))
	if not str(result.lockbox).is_empty():
		var box_name := str(result.lockbox).capitalize()+" lockbox" if result.lockbox != "title" else "Lockbox"
		var y := 406 if not str(result.trophy).is_empty() else 351
		if overlay.has_node("SummaryAttire") or overlay.has_node("SummaryDeckReward"): y = 417
		var box_art := texture_at(overlay,Loot.texture(generated_art,"loot_closed"),Rect2(503,y,42,34))
		box_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var box_note := label_at(overlay,box_name+" earned",Rect2(555,y+4,254,25),15,game.Ladder.box_colour(result.lockbox))
		box_note.name = "SummaryLockbox"
		Loot.hover(box_note,"Open it from the apartment Collection.")

func draw_result() -> void:
	var state: Dictionary = game.state
	var result_area := Rect2(436,542,493,45)
	if state.has("ladder_result"):
		var result: Dictionary = state.ladder_result
		var caption: String = {"win":"MATCH WON","loss":"MATCH LOST","draw":"MATCH TIED","forfeit":"MATCH FORFEITED"}.get(result.outcome,"MATCH COMPLETE")
		if result.outcome == "win" and state.ladder_fixture.kind == "boss":
			caption = "TITLE WON"
		label_at(board,caption,Rect2(550,561,382,27),16,GOLD)
		draw_result_actions([["MATCH SUMMARY",draw_ladder_result,true]])
		return
	if finished_custom_match():
		label_at(board,"MATCH FORFEITED" if state.get("left_match",false) or state.get("forfeited",false)
			else "PRACTICE COMPLETE" if state.result == "practice_done" else "MATCH COMPLETE",result_area,16,GOLD)
		draw_result_actions([[custom_summary_title(),finish_presentation,true]])
		return
	var series := game.tournament_series()
	if series.get("fixture_filed",false):
		label_at(board,"FIXTURE COMPLETE",result_area,16,GOLD)
		draw_result_actions([["SCORE TALLY",open_score_tally,false],["TOURNAMENT SUMMARY",show_series,true]])
		return
	if state.get("left_match",false):
		label_at(board,"MATCH FORFEITED · LAST PLACE",result_area,17,GOLD)
		var available := [["SCORE TALLY",open_score_tally,false]]
		if game.story_available():
			available.append(["RETRY TABLE",advance,false])
		available.append([result_return_caption(),exit_match,true])
		draw_result_actions(available)
		return
	var passed: bool = state.result != "lost"
	var result := "TABLE CLEARED" if passed else "RETRY REQUIRED"
	var next := "WORLD MAP" if passed else "RETRY TABLE"
	if game.is_guest_duel():
		result = "VISITOR DUEL WON" if state.result == "guest_win" else "VISITOR DUEL TIED" if state.result == "guest_draw" else "VISITOR DUEL LOST"
		if state.visitor_duel.get("town","")=="ward": result = "WARD SCOREBOOK"
		next = result_return_caption()
		if state.visitor_duel.has("variant"):
			result = "DEAL SCORED" if state.result == "variant_next" else "PRIVATE GAME WON" if state.result == "guest_win" else "FALSE CLAIM · FORFEIT" if state.get("forfeited",false) else "PRIVATE GAME LOST"
			if state.result == "variant_next": next = "NEXT DEAL"
		if state.visitor_duel.has("room"):
			var duel: Dictionary = state.visitor_duel
			if duel.restricted:
				result = "WITNESS RETURN MATCH · Margin %+d" % duel.margin if duel.get("deals",3)==1 else "PRIVATE SERIES · Deal %d/3 · Aggregate %+d" % [duel.round,duel.margin]
			else:
				result = "PUBLIC QUALIFIER" if duel.get("perspective",-1) < 0 else "PERSPECTIVE DEAL"
			if duel.restricted and duel.round < duel.get("deals",3):
				next = "NEXT DEAL"
		if game.friendly_match() and not state.get("forfeited",false):
			result = {"variant_next":"DEAL SCORED","guest_win":"FRIENDLY MATCH WON","guest_loss":"FRIENDLY MATCH LOST","guest_draw":"FRIENDLY MATCH DRAWN"}.get(state.result,result)
			if state.result == "variant_next": next = "NEXT DEAL"
	elif state.get("practice", false):
		result = "PRACTICE COMPLETE"
		next = "MAIN MENU"
	elif game.is_classic():
		result = "DEAL SCORED"
		next = "NEXT DEAL"
		if series.get("decider",false): next = "TIEBREAK DEAL"
	elif state.result == "won":
		result = game.color(state.color).name.to_upper() + " CAMPAIGN CLEARED"
		next = "WORLD MAP"
	if state.has("runoff_offer") and state.result == "lost": result = "RUNOFF EARNED · " + str(state.runoff_offer)
	var tally: Array = state.players.map(func(entry): return "%s %d" % [match_seat_name(entry.seat),entry.points])
	if state.get("visitor_duel",{}).has("variant") or (game.friendly_match() and state.visitor_duel.friendly.get("deals",1) > 1):
		tally = state.players.map(func(entry): return "%s %d" % [match_seat_name(entry.seat),state.totals[entry.seat]])
	elif game.partnerships():
		var team_scores: Array = state.team_points
		tally = ["Your team %d" % team_scores[0], "Opposing team %d" % team_scores[1]]
	named_line(board,result+"  ·  Cassino: "+", ".join(tally),result_area,14,match_name_colours(),GOLD)
	var available := []
	if not state.get("standings", []).is_empty():
		available.append(["SCORE TALLY",open_score_tally,false])
	if state.has("runoff_offer") and state.result == "lost":
		next = "PLAY RUNOFF"
	if state.result == "lost":
		available.append(["RETRY ADVICE",open_retry_advice,false])
	var next_action := leave_table if state.get("practice",false) else exit_match if game.story_available() and passed and return_to_front.has_connections() else advance
	available.append([next,next_action,true])
	if game.story_available() and not state.get("practice",false):
		if state.result == "lost":
			available.append(["LEAVE VENUE",exit_match,false,"Return to the world map. You can come back to retry."])
		available.append(["LOOK AROUND",leave_seat,false,"Visit the venue floor. Your result is already recorded."])
	draw_result_actions(available)

func draw_result_actions(actions: Array) -> void:
	# These use the play row, between the Journal and the item slot.
	var width := minf(245.0,(640.0 - PLAY_ACTION_GAP * (actions.size() - 1)) / actions.size())
	var left := (Stage.SIZE.x - actions.size() * width - (actions.size() - 1) * PLAY_ACTION_GAP) / 2.0
	for index in actions.size():
		var entry: Array = actions[index]
		var action := button(board,entry[0],Rect2(left + index * (width + PLAY_ACTION_GAP),PLAY_ACTION_Y,width,PLAY_ACTION_HEIGHT),entry[1])
		action.add_theme_font_size_override("font_size",14 if actions.size() >= 4 else 16)
		HUD.style_action(action,HUD.ActionStyle.PLAY if entry[2] else HUD.ActionStyle.TABLE_TOOL)
		action.tooltip_text = entry[3] if entry.size() > 3 else entry[0]

func warn_expiring(boundary: String, action: Callable) -> bool:
	var calls := game.Requests.expiring(game,boundary)
	if calls.is_empty(): return false
	story_overlay()
	panel(overlay,Rect2(152,110,656,371),DARK,GOLD,2)
	label_at(overlay,"UNRESOLVED INTERACTIONS",Rect2(178,131,603,47),25,GOLD)
	var rows := story_column(Rect2(179,193,600,191))
	story_paragraph(rows,"","Proceed? These opportunities may close permanently.")
	for entry in calls: story_paragraph(rows,"",entry.subject)
	button(overlay,"OPEN JOURNAL",Rect2(176,415,182,40),draw_social_log.bind(close_collection)).grab_focus()
	button(overlay,"GO BACK",Rect2(371,415,155,40),close_collection)
	button(overlay,"PROCEED",Rect2(542,415,235,40),func():
		for entry in calls: game.state.get_or_add("acknowledged_calls",[]).append(entry.key)
		remove_table_overlay()
		action.call())
	return true

func advance() -> void:
	if locked or is_instance_valid(overlay) or open_pending_change():
		return
	var final_decided: bool = game.revisit_level == 0 and game.Ninth.active(game) and game.state.level == game.LEVELS and game.Ninth.record(game).has("ending")
	if game.Ninth.pending(game):
		story_overlay()
		draw_ninth_seat()
		return
	if final_decided and not game.state.get("filed_final",false) and begin_film("ninth_"+game.Ninth.record(game).ending,"ninth_end"): return
	if game.vane_scene_due() and game.state.level == 9 and warn_expiring("hearing",advance): return
	if not game.Ninth.active(game) and (game.vane_scene_due() or (game.story_available() and game.state.result == "cleared" and Narrative.DEPOSITIONS.has(game.state.level) and not game.depositions().has(str(game.state.level)))):
		story_overlay()
		show_case_scene(game.state.level)
		return
	if game.story_available() and not game.Ninth.active(game) and game.state.result in ["cleared", "won"] and Narrative.DECISIONS.has(game.state.level) and not game.state.get("chapter_story_seen", false):
		story_overlay()
		show_inquiry()
		return
	playing = {}
	selected.clear()
	if game.is_guest_duel():
		var duel: Dictionary = game.state.visitor_duel
		if duel.get("tide",-1) == 3 and duel.round_index == 5:
			var fate: String = game.Tide.book(game).fate
			if film.catalog.has(fate) and begin_film(fate,"tide"): return
		var route := Journeys.destination(game)
		var finished := game.state
		game.advance()
		save_state()
		if save_error:
			game.state = finished
			game.capture_snapshot()
			render()
		elif game.is_guest_duel():
			render()
			animate_deal(true)
		else:
			return_after_private(duel,route,duel.get("outcome",""))
		return
	if game.story_available() and game.state.result in ["cleared", "won"] and return_to_front.has_connections():
		var previous_profile := game.profile.duplicate(true)
		var previous_state := game.state.duplicate(true)
		var visit := game.revisit_level
		var home_color := game.return_color
		game.file_victory()
		save_state()
		if save_error:
			game.profile = previous_profile
			game.state = previous_state
			game.revisit_level = visit
			game.return_color = home_color
			game.state.erase("acknowledged_calls")
			render()
		else:
			set_meta("homecoming_pending",visit == 0)
			return_to_front.emit()
		return
	var saved_series := game.state.duplicate(true) if not game.tournament_series().is_empty() else {}
	game.advance()
	if game.story_available() and game.state.result.is_empty():
		game.state.venue_seated = true
	save_state()
	if save_error and not saved_series.is_empty():
		game.state = saved_series
		game.capture_snapshot()
		render()
		return
	render()
	animate_deal(true)

func travel_side(route: Dictionary, outbound: bool, arrived: Callable) -> void:
	if route.get("stay_at_table",false):
		arrived.call()
		return
	if travel_between_tables.has_connections():
		var previous_site: String = game.venue_on_route(game.state.visitor_duel.paused.level,game.state.visitor_duel.paused).id if outbound else game.venue().id
		if previous_site == route.site:
			route.transport = "foot"
			route.indoors = true
		travel_between_tables.emit(route,outbound,arrived)
	else: arrived.call()

func take_side_seat() -> void:
	travel_side(Journeys.destination(game),true,close_collection.bind(true))

func draw_ninth_seat() -> void:
	if game.state.level == game.LEVELS and not film_history("ninth_final_table").has("ninth_final_table"):
		if begin_film("ninth_final_table","ninth_decision"): return
	clear(overlay)
	var site: String = game.venue().id
	var plot: Dictionary = game.Ninth.record(game)
	var final: bool = game.state.level == game.LEVELS
	var scene: Dictionary = game.Ninth.SCENES.get(site,{})
	var title: String = scene.get("title","The Ninth Seat")
	var passage: Dictionary = {"speaker":"The Host","text":""} if final else game.Ninth.scene_copy(game,site)
	var speaker: String = passage.speaker
	var prose: String = passage.text
	if site == "jazz" and speaker == "June": game.NightRoster.see(game,"June",site)
	if site == "carriage" and game.Ninth.june_at_train(game): game.NightRoster.see(game,"June",site)
	var options: Array = []
	if final:
		if not plot.has("publication"):
			speaker = "You" if game.playing_as("Ren Navarro") else "Ren Navarro" if game.Ninth.publication_contact(game) else ""
			title = "What goes in the paper"
			prose = "The Gazette will stand behind the story. I’ll name the organisers and keep my sources to myself. How much can I print?" if game.Ninth.publish_available(game) else "The championship result goes to the sports desk. The case against the patrons needs a source willing to go on record."
			if game.playing_as("Ren Navarro") and game.Ninth.publish_available(game): prose = "You have enough for the Gazette to stand behind this. The organisers’ names can go in. You keep your sources’ names in your pocket and decide how much the paper should print."
			if speaker.is_empty():
				prose = "Ren won’t take your account." if game.Ninth.publication_declined(game) else "Ren isn’t here to take your account."
				prose += " The league has already sent the public result to the paper."
			if game.Ninth.publish_available(game):
				options.append(["human","Publish what the patrons did. Keep the diagrams private."])
				if game.Ninth.research_available(game): options.append(["research","Publish the story and the research."])
			options.append(["none","Keep the story private."])
		else:
			prose = "Your last match was yours. This is a different offer. Take the empty chair and you could have %s. I cannot promise what else would change." % game.Ninth.temptation(game)
			var endings: Array = game.Ninth.final_options(game)
			if "complicity" in endings:
				prose += " If you would rather watch, there’s a place for you in our gallery. Someone else will sit down, and I’ll ask you to keep this room out of the public draw."
			if game.playing_as("The Host"):
				speaker = "You"
				prose = "You’ve put this invitation in front of other players. Tonight there’s one at your place. You could sit down and learn who occupied the first empty chair. No one has offered to tell you what else would change."
				if "complicity" in endings: prose += " Your gallery place is still on the list. The next name is already written below yours."
			for ending in endings:
				options.append([ending,game.Ninth.ENDINGS[ending][1]])
			if game.Ninth.can_sign_palace_account(game):
				options.append(["sign_account","Put my name to the Gazette account."])
	else:
		options = game.Ninth.replies(game)
	if not speaker.is_empty() and speaker != "You" and not game.patron_available(speaker):
		speaker = ""
		prose = "The Host’s invitation is on the table. The final match has been scored. The offer concerns what might happen if you take the empty chair."
	conversation_stage(speaker)
	if speaker not in ["","You"] and scene.has("introduction"):
		overlay.get_node("DialogueBox").set_meta("first_words",scene.introduction)
	label_at(overlay,title,Rect2(390,82,507,57),26,GOLD)
	var body := story_column(Rect2(390,145,506,174))
	if passage.has("lead_in"): story_paragraph(body,"",passage.lead_in)
	if not prose.is_empty(): story_paragraph(body,speaker,prose)
	if final and plot.get("publication","") in ["human","research"]:
		if plot.has("palace_signature"):
			story_paragraph(body,"","You fold your signed statement into the galley proof." if game.playing_as("Ren Navarro") else "Ren folds your signed statement into the galley proof.")
		else:
			story_paragraph(body,"","You’ve left your own name off the account. There’s still time to sign it." if game.playing_as("Ren Navarro") else "Ren has left your name off the proof. There’s still time to sign it.")
	for line: Array in passage.get("exchange",[]):
		story_paragraph(body,line[0],line[1],false,{},line[0],not str(line[0]).is_empty())
	if site == "vault":
		for plan in game.Ninth.PREPARATIONS:
			if not game.Ninth.available_plan(game,plan): story_paragraph(body,"",game.Ninth.preparation_hint(game,plan))
	var choices := dialogue_rows(Rect2(390,334,515,170))
	choices.add_to_group(&"dialogue_requires_answer")
	for option in options:
		var choice: String = option[0]
		var intimidates: bool = not final and game.Ninth.reply_action(site,choice) == "press_mara"
		var caption: String = "Intimidation · " + str(option[1]) if intimidates else option[1]
		var reply := dialogue_reply(choices,caption,func(): answer_ninth_seat(site,choice,final))
		if intimidates: preload("res://scripts/statement_panel.gd").style_reply(reply,"Intimidation")
		if game.Ninth.critical_reply(game,choice): QuestIndicators.decision(reply)
		if choices.get_child_count() == 1: reply.grab_focus()
	if final and not plot.has("publication") and plot.choices.has("vault"):
		dialogue_reply(choices,"Confirm plans with your allies first.",draw_ninth_preparation)
	if not final:
		var questions := [false,true] if site == "penthouse" else [false]
		for keep_roll: bool in questions:
			var question: Dictionary = game.Ninth.knowledge_question(game,site,keep_roll)
			if question.is_empty(): continue
			var enquiry := dialogue_reply(choices,question.caption,func():
				var previous := game.profile.duplicate(true)
				if game.Ninth.ask_knowledge_question(game,site,keep_roll).is_empty(): return
				save_state()
				if save_error:
					game.profile = previous
					game.capture_snapshot()
					draw_ninth_seat()
				else:
					focus_dialogue([{"speaker":speaker,"text":question.body}],"RETURN TO THE CONVERSATION",draw_ninth_seat,0,true))
			if question.caption.begins_with("Forbidden knowledge"):
				preload("res://scripts/statement_panel.gd").style_reply(enquiry,"Forbidden knowledge")
		if game.Ninth.knowledge_question(game,site).is_empty() and plot.get("knowledge_questions",{}).has(site) and not speaker.is_empty():
			story_paragraph(body,speaker,plot.knowledge_questions[site])

func draw_ninth_preparation() -> void:
	clear(overlay)
	var dorian_present := game.patron_available("Dorian Quill")
	conversation_stage("Dorian Quill" if dorian_present else "")
	label_at(overlay,"Plans for the final table",Rect2(390,88,510,46),26,GOLD)
	var rows := dialogue_rows(Rect2(390,153,514,320))
	for option in game.Ninth.SCENES.vault.choices:
		var plan: String = option[0]
		if not game.Ninth.available_plan(game,plan):
			story_paragraph(rows,"",game.Ninth.preparation_hint(game,plan))
			continue
		var caption: String = option[1]
		if not dorian_present and plan == "plan_revelation": caption = "Use the archive copies to prepare an independent observation."
		if not dorian_present and plan == "plan_restoration": caption = "Prepare an attempt with June’s notes and the archive copies."
		if plan == "plan_severance" and game.Ninth.interruption_compromised(game): caption = "Use Pearl’s signal in place of the Vigil’s plan."
		var reply := dialogue_reply(rows,caption,func():
			var previous := game.profile.duplicate(true)
			if not game.Ninth.prepare(game,plan): return
			save_state()
			if save_error:
				game.profile = previous
				game.capture_snapshot()
				draw_ninth_preparation()
			else: draw_ninth_seat())
		if rows.get_child_count() == 1: reply.grab_focus()
	dialogue_reply(rows,"Return to the final table.",draw_ninth_seat)

func answer_ninth_seat(site: String, choice: String, final: bool) -> void:
	var previous := game.profile.duplicate(true)
	var publishing: bool = final and not game.Ninth.record(game).has("publication")
	var accepted: bool
	if publishing: accepted = game.Ninth.publish(game,choice)
	elif final and choice == "sign_account": accepted = game.Ninth.sign_palace_account(game)
	elif final: accepted = game.Ninth.finish(game,choice)
	else: accepted = game.Ninth.choose(game,choice)
	if not accepted: return
	var ending_film := final and not publishing and choice != "sign_account"
	if ending_film:
		game.state.film_resume = {"key":"ninth_"+choice,"shot":0,"destination":"ninth_end","archive":-1}
	save_state()
	if save_error:
		if ending_film: game.state.erase("film_resume")
		game.profile = previous
		game.capture_snapshot()
		draw_ninth_seat()
		label_at(overlay,"Couldn’t save. Try again.",Rect2(390,534,514,32),17,INK)
		return
	if publishing or choice == "sign_account":
		draw_ninth_seat()
	elif ending_film:
		draw_film()
	else:
		var stay := overlay.get_meta("campaign_from_floor",false) as bool
		focus_dialogue([{"speaker":"","text":game.Ninth.record(game).scene_notes[site]}],"CONTINUE",func():
			close_collection()
			if not stay: advance())

func evidence_reply(rows: VBoxContainer, level: int, back: Callable) -> void:
	if not game.evidence_question(level): return
	var entry: Array = Narrative.EVIDENCE_QUESTIONS[level]
	var answer := dialogue_reply(rows,"Forbidden knowledge · " + str(entry[2]),func():
		if game.ask_evidence_question(level):
			focus_dialogue([{"speaker":"The night ledger","text":entry[3]}],"RETURN TO THE QUESTION",back,0,true))
	preload("res://scripts/statement_panel.gd").style_reply(answer,"Forbidden knowledge")

func show_case_scene(level: int, archive := -1) -> void:
	clear(overlay)
	var rivalry := Narrative.VANE_SCENES.has(level)
	var scene: Dictionary = Narrative.VANE_SCENES[level] if rivalry else Narrative.DEPOSITIONS[level]
	conversation_stage(scene.get("speaker","Elias Vane"))
	if archive >= 0: overlay.get_node("DialogueBox").set_meta("archived",true)
	label_at(overlay, scene.title, Rect2(391, 92, 498, 49), 26, GOLD)
	var body := story_column(Rect2(391, 160, 515, 164))
	if scene.get("critical",false): critical_badge(Vector2(888,75))
	var transition := ""
	if archive < 0:
		var destinations := {7:["carriage","After the game Mara takes you down to the ferry landing."], 11:["vault","Vale meets you outside after closing and walks you to the Exchange."]}
		if destinations.has(level) and game.venue().id != destinations[level][0]:
			transition = destinations[level][1] + " "
	story_paragraph(body, scene.get("speaker","Elias Vane"), transition + scene.body + (" " + game.vane_recollection(level) if rivalry else ""))
	var replies := dialogue_rows(Rect2(391, 337, 515, 134))
	replies.add_to_group(&"dialogue_requires_answer")
	for key in scene.choices:
		var option := dialogue_reply(replies, scene.choices[key][0], func():
			var resolved := game.resolve_vane(key, level) if rivalry else game.take_deposition(level, key)
			if resolved:
				save_state()
				var outcome: String = scene.choices[key][1]
				if level == 9:
					outcome += " " + Narrative.VANE_FATES[game.vane_record().fate]
				var witness: String = "Alice Dyer" if level == 7 and key == "ashore" else "Ruth Dyer" if level == 11 else scene.get("speaker","Elias Vane")
				focus_dialogue([{"speaker":witness, "text":Narrative.HEARING_REPLIES[level][key]}, {"speaker":"The night ledger", "text":outcome}], "CONTINUE", func():
					if archive >= 0:
						draw_circuit(archive)
					else:
						close_collection()
						advance()))
		if replies.get_child_count() == 1:
			option.grab_focus()

	evidence_reply(replies,level,show_case_scene.bind(level,archive))

func draw_circuit(index: int, section := "") -> void:
	if not section.is_empty():
		case_section = section
	clear(overlay)
	panel(overlay, Rect2(72, 40, 816, 522), DARK, GOLD, 2)
	var canonical: bool = game.Ninth.active(game)
	label_at(overlay,overlay.get_meta("private_landing","PRIVATE ROOMS" if canonical else "CIRCUIT CASE FILE"),Rect2(93,57,650,37),26,GOLD)
	if overlay.get_meta("hearing_checklist",false):
		button(overlay,"BACK TO HEARING",Rect2(670,58,191,32),show_inquiry).grab_focus()
	else:
		var back := close_collection if overlay.has_meta("from_venue_floor") else draw_table_menu
		button(overlay, "BACK", Rect2(771, 58, 90, 32), back)
	var local_room := overlay.has_meta("private_landing") and canonical
	var visited := 0
	if local_room:
		var details := story_column(Rect2(94,110,207,356))
		var detail: String = game.PrivateAccess.ROOM_DETAILS.get(game.venue().id,"")
		if not detail.is_empty(): story_paragraph(details,"Inside the room",detail)
	else:
		for i in game.Circuit.ROOMS.size():
			if game.circuit_access(i):
				button(overlay, game.Circuit.ROOMS[i][0], Rect2(94, 112 + visited * 48, 207, 41), func(): draw_circuit(i), i == index)
				visited += 1
		if visited < game.Circuit.ROOMS.size():
			label_at(overlay, "%d of %d districts visited" % [visited, game.Circuit.ROOMS.size()], Rect2(94, 112 + visited * 48, 207, 32), 15, INK, true)
	label_at(overlay, "%d credits" % game.credits_available(), Rect2(94, 493, 207, 34), 20, GOLD, true)
	var sections := ["Tables","Society"] if canonical else ["Tables","Interviews","Dossier"]
	if case_section not in sections: case_section = "Tables"
	for n in sections.size():
		var title: String = sections[n]
		if title == "Tables" and overlay.get_meta("hearing_checklist",false): continue
		var control := button(overlay, title.to_upper(), Rect2(322 + n * 181, 104, 174, 34), func(): draw_circuit(index, title), case_section == title)
		if case_section == title:
			control.grab_focus()
	var column := story_column(Rect2(322, 151, 538, 383))
	match case_section:
		"Tables": draw_private_tables(column, index)
		"Society": draw_ninth_society(column,index)
		"Interviews": draw_case_interviews(column, index)
		"Dossier": draw_case_dossier(column, index)

func society_return_visit(column: VBoxContainer, district: int, plot: Dictionary, key: String) -> void:
	var follow_up: Array = game.Ninth.society_return(game,district)
	if plot.get("society_returns",{}).has(key):
		story_paragraph(column,"Since your visit",game.Ninth.SOCIETY_RETURNS[district][int(plot.society_work[key])][1])
	elif not follow_up.is_empty():
		dialogue_reply(column,follow_up[0],func():
			plot.get_or_add("society_returns",{})[key] = game.apartment().night
			save_state()
			if save_error: plot.society_returns.erase(key)
			draw_circuit(district,"Society"))
	else:
		story_paragraph(column,"Next visit","Come back on a later meeting night to see what came of your decision.")

func draw_ninth_society(column: VBoxContainer, district: int) -> void:
	var society: Array = game.Ninth.SOCIETIES[district]
	var description: String = society[1]
	if game.Ninth.staying(game.progress(game.state.color)):
		if district == 1: description = "The directors keep a supper table for their guests. The match steward takes sporting entries separately."
		if district == 4: description = "Former Palace staff and the families of people lost in the flood meet behind the service door."
		if district == 6: description = "The surviving patrons keep their own gallery at the Palace. The porter still keeps the guest list."
	story_paragraph(column,society[0],description)
	var drawers_reply: String = game.Ninth.bereaved_door_reply(game) if district == 5 and game.at_private_room(5) else ""
	if drawers_reply.is_empty() and (district in [0,2,3] or not game.Ninth.staying(game.progress(game.state.color))):
		preload("res://scripts/campaign_lessons.gd").inline_tip(game,column,"society")
	var plot: Dictionary = game.Ninth.record(game)
	var key := str(district)
	if not game.Ninth.can_meet_society(game,district):
		var directions: String = game.Ninth.society_story_barrier(game,district)
		if directions.is_empty(): directions = game.private_hostility(district)
		if directions.is_empty(): directions = drawers_reply
		if directions.is_empty():
			var sponsor: String = game.Ninth.MEMBERS[district]
			directions = game.private_room_directions(district)+" A private-table invitation or the confidence of the local community will get you in."
			if game.Ninth.society_sponsor_available(game,district):
				directions += " "+sponsor+" can also introduce someone they trust."
		var title := "How to visit"
		if district == 1 and not game.Ninth.public_palace_edition(game).is_empty():
			if game.at_private_room(district):
				title = "At the sponsors’ table"
			else:
				directions = game.private_room_directions(district)
		story_paragraph(column,title,directions)
		return
	if not drawers_reply.is_empty(): story_paragraph(column,"At the door",drawers_reply)
	var later: String = game.Ninth.society_after_title(game,district)
	if not later.is_empty():
		var heading: String = {1:"At the sponsors’ table",4:"At the service door",5:"At the family drawers",6:"At the gallery rail"}[district]
		story_paragraph(column,heading,later)
		var previous: String = game.Ninth.championship_society_note(game,district)
		if not previous.is_empty():
			story_paragraph(column,"Before the championship",previous)
			if district == 1:
				if plot.get("society_returns",{}).has(key):
					story_paragraph(column,"Your championship visit",game.Ninth.SOCIETY_RETURNS[district][int(plot.society_work[key])][1])
			else:
				society_return_visit(column,district,plot,key)
		if district == 6 and plot.societies.has(key):
			dialogue_reply(column,"Read your pre-championship briefing.",func():
				var notes := []
				for patron in game.Ninth.PATRONS: notes.append({"speaker":"Your notes before the championship","text":patron[0]+" · "+patron[1]})
				focus_dialogue(notes,"BACK",draw_circuit.bind(district,"Society")))
		return
	if plot.societies.has(key):
		story_paragraph(column,"Your visit",society[2])
		if district == 6:
			for patron in game.Ninth.PATRONS:
				story_paragraph(column,patron[0],patron[1])
		var work: Array = game.Ninth.society_work_text(game,district)
		if plot.get("society_work",{}).has(key):
			story_paragraph(column,"What the society did",work[2+int(plot.society_work[key])])
			society_return_visit(column,district,plot,key)
		elif game.Ninth.society_work_available(game,district):
			for choice in 2:
				dialogue_reply(column,work[choice],func():
					var previous := game.profile.duplicate(true)
					if not game.Ninth.complete_society_work(game,district,choice): return
					save_state()
					if save_error:
						game.profile = previous
						game.capture_snapshot()
					draw_circuit(district,"Society"))
		else:
			story_paragraph(column,"Next visit","Return on another evening to hear how you can help.")
		if district == 0 and game.CellarLife.fellowship_ready(game):
			var gathering := game.CellarLife.record(game,"fellowship")
			if gathering.is_empty():
				dialogue_reply(column,"Sit with Hettie after the meeting.",cellar_fellowship)
			elif game.apartment().night > int(gathering.night):
				story_paragraph(column,"Hettie Pike",game.CellarLife.fellowship_outcome(gathering.choice),false,{},"Hettie Pike",true)
			else:
				story_paragraph(column,"Hettie Pike","I’ll tell the other players what we agreed and see who comes.",false,{},"Hettie Pike",true)
		return
	if district == 4 and game.Ninth.vigil_wants_declaration(game):
		if not game.patron_available("Silas Key") or game.Social.refuses(game,"Silas Key"):
			story_paragraph(column,"","The porter won’t discuss an evacuation route with a Palace guest until Silas can hear their account.")
			return
		story_paragraph(column,"Silas Key","Your name is on Marcel’s directors’ list. I don’t need you to give up your seat. I need to know who’s paying for it before I tell you which door the staff will use.")
		dialogue_reply(column,"Tell Silas what Marcel offered you.",func():
			var previous := game.profile.duplicate(true)
			if not game.Ninth.tell_vigil_about_sponsor(game): return
			save_state()
			if save_error:
				game.profile = previous
				game.capture_snapshot()
			draw_circuit(district,"Society"))
		dialogue_reply(column,"Keep your arrangement private.",draw_circuit.bind(district,"Tables"))
		return
	if district == 4 and plot.get("vigil_sponsor_declared",false):
		story_paragraph(column,"Silas Key","Your seat can stay where it is. Keep the route here, and if Marcel asks about the cooks, send him to me.")
	dialogue_reply(column,"Meet the society",func():
		var previous := game.profile.duplicate(true)
		if game.Ninth.meet_society(game,district):
			save_state()
			if save_error:
				game.profile = previous
				game.capture_snapshot()
			draw_circuit(district,"Society"))

func visit_private_entrance(district: int, title: String) -> void:
	if locked or game.match_in_progress() or is_instance_valid(overlay): return
	story_overlay()
	overlay.set_meta("private_landing",title)
	overlay.set_meta("from_venue_floor",true)
	draw_circuit(district,"Tables")

func enter_private_annex(index: int, site: String) -> void:
	if game.enter_local_circuit(index,true,-1,site):
		playing = {}
		selected.clear()
		save_state()
		take_side_seat()

func draw_key_cupboard_door(index: int, message := "") -> void:
	clear(overlay)
	var access = game.PrivateAccess
	var known: bool = access.knows_password(game)
	var attended: bool = access.organiser_at_door(game)
	conversation_stage(access.ORGANISER if attended else "")
	label_at(overlay,"The Key Cupboard",Rect2(390,93,516,40),26,GOLD)
	var body := story_column(Rect2(390,148,516,127))
	if not attended:
		story_paragraph(body,"","Percy isn’t taking callers at the cupboard tonight. Try the door on another open evening.")
		var back := dialogue_rows(Rect2(390,293,516,158))
		dialogue_reply(back,"Return to the rail",draw_circuit.bind(index,"Tables")).grab_focus()
		return
	game.NightRoster.see(game,access.ORGANISER,access.CUPBOARD)
	var line := "Good evening. What did Martin tell you to ask for?"
	if not known:
		line = "A name on the scorer’s list is one thing. I still need the phrase. Ask Martin at the bar. I can’t tell you myself."
	elif not game.local_qualification(access.CUPBOARD).invited:
		line = "You’ve got the phrase right. Now I need your name on the scorer’s list. You can play the free qualifier out front."
	if not message.is_empty(): line = message
	story_paragraph(body,"",line,false,{},access.ORGANISER,true)
	var replies := dialogue_rows(Rect2(390,293,516,158))
	if known:
		var terms := game.private_terms(index,access.CUPBOARD)
		var qualified: bool = game.local_qualification(access.CUPBOARD).invited
		var restriction := game.private_hostility(index,access.CUPBOARD)
		var enter := dialogue_reply(replies,"Say ‘%s’ and pay %d credits." % [access.PASSWORD,terms.due],enter_private_annex.bind(index,access.CUPBOARD))
		enter.disabled = not qualified or game.progress(game.state.color).credits < terms.due or not restriction.is_empty() or game.fatigued()
		if enter.disabled: enter.tooltip_text = restriction if not restriction.is_empty() else "Bring the invitation, cover the stake and be fit to play."
		var membership := game.membership_seat_notice(access.CUPBOARD)
		if not membership.is_empty():
			enter.disabled = true
			enter.tooltip_text = membership
			story_paragraph(replies,"",membership)
	if access.can_buy_guidance(game):
		var bribe := dialogue_reply(replies,"Persuasion · Offer %d credits for a copy of the scorer’s instructions." % access.GUIDANCE_COST,func():
			var result := "Percy won’t take the money."
			if access.buy_guidance(game):
				result = "Percy passes a copy under the door. ‘A signed exhibit receipt can stand in for the five qualifying scores. You’ll still need Martin’s phrase.’"
			draw_key_cupboard_door(index,result))
		preload("res://scripts/statement_panel.gd").style_reply(bribe,"Persuasion")
		bribe.disabled = game.progress(game.state.color).credits < access.GUIDANCE_COST
	dialogue_reply(replies,"Return to the rail",draw_circuit.bind(index,"Tables")).grab_focus()

func draw_private_tables(column: VBoxContainer, index: int) -> void:
	preload("res://scripts/campaign_lessons.gd").inline_tip(game,column,"private")
	var room := game.circuit_room(index)
	var at_host := game.at_private_room(index)
	var room_barrier := game.private_hostility(index)
	var directions := game.private_room_directions(index)
	if not at_host: story_paragraph(column,"Room address",directions)
	if overlay.has_meta("private_landing") and game.Circuit.district(game.venue().id) == index:
		var site: String = game.venue().id
		var return_scene: String = game.PrivateAccess.return_scene(game,site)
		if not return_scene.is_empty(): story_paragraph(column,"On your return",return_scene)
		var contacts: Array = game.off_duty_cast(site).filter(func(actor): return game.off_duty_contact(actor,site))
		for actor in game.staff.private_contacts(game,site):
			if actor not in contacts and game.off_duty_contact(actor,site): contacts.append(actor)
		if not contacts.is_empty():
			story_paragraph(column,"","AT THE RAIL")
			for actor: String in contacts:
				room_contact(column,actor,off_duty_conversation.bind(actor,draw_circuit.bind(index,"Tables")))
	var spec: Array = game.Circuit.ROOMS[index]
	var file := game.circuit_file()
	var carrier: String = file.get("courier","")
	if game.statements.cases.has(carrier):
		story_paragraph(column,"Exhibit entrusted to you · "+str(game.statements.cases[carrier].exhibit),game.statements.directions(game,carrier))
	var cutting := game.NightMail.book(game)
	if index == game.Circuit.district("carriage") and cutting.get("heard",false) and not cutting.has("request_closed") and game.venue_reached("carriage"):
		if cutting.get("settled",false):
			story_paragraph(column,"The scorer’s rail",game.NightMail.filed_result(game))
		elif game.venue().id == "carriage" and not game.NightMail.inquiry_active(game):
			character_sprite(overlay,"The purser","portrait",Rect2(Vector2(154,443),CharacterSprites.PORTRAIT_SIZE))
			story_paragraph(column,"The Purser’s Cabin · scorer’s rail","The purser clips Mae’s cutting above the qualifying table. ‘Take a seat and win a hearing. Whose name shall I put to the correction?’",not cutting.has("choice"))
			if cutting.has("testified"):
				story_paragraph(column,"Your demonstration","The purser lays the red king across the sweep tick. ‘I see it now. Shall I read that correction aloud, or close the book?’",false,{},"The purser")
			elif cutting.has("proof") and not cutting.has("choice"):
				dialogue_reply(column,game.NightMail.testimony(game),func():
					if game.NightMail.testify(game): draw_circuit(index))
			if not cutting.has("choice"):
				for key in game.NightMail.ACTIONS:
					var option := Button.new()
					option.text = game.NightMail.ACTIONS[key]
					option.tooltip_text = "Lodge this decision for the Purser’s Cabin qualifier."
					option.pressed.connect(func():
						if game.NightMail.decide(game,key): save_state()
						draw_circuit(index))
					column.add_child(option)
			else:
				story_paragraph(column,"Decision lodged",game.NightMail.ACTIONS[cutting.choice] + ". Win the free Purser’s Cabin qualifier below.")
	var terms := game.private_terms(index)
	if terms.note != "": story_paragraph(column,"Witness backing · " + str(spec[0]),terms.note)
	var membership := game.membership_seat_notice(game.venue().id)
	if not membership.is_empty(): story_paragraph(column,"Venue membership",membership)
	for restricted in [false, true]:
		var enter := Button.new()
		enter.text = "Enter three-deal private table · %d credits · purse %d" % [terms.due, terms.purse] if restricted else "Play free public qualifier · " + str(spec[0])
		if restricted and terms.get("decider",false): enter.text = "One-deal return match · %d credits · purse %d" % [terms.due,terms.purse]
		enter.disabled = locked or game.match_in_progress() or not at_host or (restricted and (not room.invited or game.progress(game.state.color).credits < terms.due))
		enter.tooltip_text = "Qualify on your median or deliver a trusted witness’s exhibit. Entry costs %d credits for three deals." % spec[2] if restricted else "Play a free qualifier toward this district’s private invitation."
		var exhibit := game.statements.carried_exhibit_for(game,"d%d" % index)
		if not restricted and exhibit != "":
			enter.text += " · Deliver exhibit"
			enter.tooltip_text = "Win this deal and the scorer will sign for the "+exhibit+"."
		if restricted and terms.note != "": enter.tooltip_text = terms.note
		if restricted and terms.get("decider",false): enter.tooltip_text += " Your witness arranged one deciding deal."
		if not at_host: enter.tooltip_text = directions
		elif game.match_in_progress(): enter.tooltip_text = "Finish your active match before taking another seat."
		if restricted and not room_barrier.is_empty():
			enter.disabled = true
			enter.tooltip_text = room_barrier
		if at_host and not membership.is_empty():
			enter.disabled = true
			enter.tooltip_text = membership
		enter.pressed.connect(func():
			if game.enter_local_circuit(index, restricted):
				playing = {}
				selected.clear()
				save_state()
				take_side_seat())
		column.add_child(enter)
	story_paragraph(column, spec[0], "Qualify by meeting the house benchmark with the median of your last five scores. Public matches and free heads-up qualifiers have separate records. Sweep bonuses do not count. If a witness entrusts you with an exhibit, win the qualifier to earn an invitation.")
	var metric := str(game.Circuit.median(room.scores)) if room.scores.size() == 5 else "—"
	story_paragraph(column, "Private prize · " + spec[4], ("Win the deciding deal." if terms.get("decider",false) else "Win on total points across three deals.") + " Your share of the purse is %d credits." % terms.purse)
	var invitation := "Qualifying"
	if room.invited: invitation = "Invited" if room_barrier.is_empty() else "Invitation withdrawn"
	story_paragraph(column, "Venue record", "%d/5 qualifiers · Median %s / %d · %s" % [room.scores.size(), metric, game.Circuit.BENCHMARK[index], invitation])
	for site in game.Circuit.DISTRICTS[index]:
		if game.PrivateAccess.protected_room(game,site) and not game.PrivateAccess.discovered(game): continue
		var history: Array = room.get("public", {}).get(site, [])
		var site_median := str(game.Circuit.median(history)) if history.size() == 5 else "—"
		for chapter in game.content.chapters:
			for venue in chapter.venues:
				if venue.id == site:
					story_paragraph(column, venue.name + " → " + (game.Circuit.ANNEXES[site][0] if game.Circuit.ANNEXES.has(site) else spec[0]), "%d/5 deals · Median %s / %d" % [history.size(), site_median, game.Circuit.PUBLIC_BENCHMARK[site]])
		if game.Circuit.ANNEXES.has(site) and game.venue_reached(site):
			var annex: Array = game.Circuit.ANNEXES[site]
			var here := game.at_private_room(index,site)
			var annex_route := game.private_room_directions(index,site)
			var canonical: bool = game.Ninth.active(game)
			var description: String = game.Ninth.LOCAL_EXHIBITS[site][0] if canonical else annex[3]
			story_paragraph(column, annex[2], description if room.get("annexes", {}).has(site) else "Exclusive local exhibit awarded for winning this private final.")
			if room.get("annexes", {}).has(site):
				var receipt: Array = game.Ninth.LOCAL_EXHIBITS[site].slice(1) if canonical else game.Circuit.ANNEX_RECEIPTS[site]
				if room.get("receipts", {}).has(site):
					story_paragraph(column, "Custody", receipt[1] if room.receipts[site] else "The clerk seals the original and gives you a numbered receipt.")
				elif here:
					for entrusted in [false, true]:
						var file_item := Button.new()
						file_item.text = receipt[0] if entrusted else "Seal the original with the clerk"
						file_item.pressed.connect(func():
							var previous: Dictionary = game.profile.duplicate(true)
							if game.file_local_exhibit(site, entrusted):
								save_state()
								if save_error:
									game.profile = previous
									game.capture_snapshot()
								draw_circuit(index))
						column.add_child(file_item)
			var qualification := game.local_qualification(site)
			var qualifier := Button.new()
			qualifier.text = "Free qualifier · %s · %d/5" % [annex[0], qualification.scores.size()]
			qualifier.disabled = locked or game.match_in_progress() or not here or not membership.is_empty()
			qualifier.tooltip_text = annex_route if not here else "Finish your active match before taking another seat." if game.match_in_progress() else "Play a free qualifier at this venue."
			if here and not membership.is_empty(): qualifier.tooltip_text = membership
			var exhibit := game.statements.carried_exhibit_for(game,site)
			if exhibit != "":
				qualifier.text += " · Deliver exhibit"
				if not qualifier.disabled: qualifier.tooltip_text = "Win this deal and the scorer will sign for the "+exhibit+"."
			qualifier.pressed.connect(func():
				if game.enter_local_circuit(index, false, -1, site):
					playing = {}
					selected.clear()
					save_state()
					take_side_seat())
			column.add_child(qualifier)
			var median := str(game.Circuit.median(qualification.scores)) if qualification.scores.size() == 5 else "—"
			story_paragraph(column, "Local invitation", "%s · qualifier median %s / %d" % ["Invited" if qualification.invited else "Qualifying", median, game.Circuit.BENCHMARK[index]])
			var local_terms := game.private_terms(index,site)
			if local_terms.note != "": story_paragraph(column,"Witness backing · " + str(annex[0]),local_terms.note)
			var local := Button.new()
			local.text = "%s · enter for %d · purse %d" % [annex[0], local_terms.due, local_terms.purse]
			if local_terms.get("decider",false): local.text = "%s · one-deal return · %d credits" % [annex[0],local_terms.due]
			local.disabled = locked or game.match_in_progress() or not here or not qualification.invited or game.progress(game.state.color).credits < local_terms.due
			local.tooltip_text = "Bring this room’s invitation and %d credits to play for %s." % [spec[2], annex[2]]
			if local_terms.note != "": local.tooltip_text = local_terms.note
			if not here: local.tooltip_text = annex_route
			elif game.match_in_progress(): local.tooltip_text = "Finish your active match before taking another seat."
			if game.private_hostility(index,site) != "":
				local.disabled = true
				local.tooltip_text = game.private_hostility(index,site)
			if canonical and here and game.PrivateAccess.protected_room(game,site):
				local.text = "Speak to Percy at the Key Cupboard"
				local.tooltip_text = "Ask the organiser about entry."
				local.disabled = locked or game.match_in_progress()
				local.pressed.connect(draw_key_cupboard_door.bind(index))
			else:
				if here and not membership.is_empty():
					local.disabled = true
					local.tooltip_text = membership
				local.pressed.connect(enter_private_annex.bind(index,site))
			column.add_child(local)
	if file.evidence.has(spec[4]):
		var award: Dictionary = game.PrivateAccess.DISTRICT_AWARDS[index] if game.Ninth.active(game) else {}
		story_paragraph(column, spec[4], award.get("description",spec[5]))
		var options: Array = award.get("choices",game.Circuit.DISCLOSURES[index])
		if room.has("disclosure"):
			var receipt: Array = options[int(room.disclosure)]
			story_paragraph(column, receipt[0], receipt[1])
		elif at_host:
			for pick in options.size():
				var response := Button.new()
				response.text = options[pick][0]
				response.pressed.connect(func():
					var previous: Dictionary = game.profile.duplicate(true)
					if game.file_disclosure(index, pick):
						save_state()
						if save_error:
							game.profile = previous
							game.capture_snapshot()
						draw_circuit(index))
				column.add_child(response)

func open_witness_statements(index: int, back: Callable, witness := "") -> void:
	clear(overlay)
	var paper := panel(overlay, Rect2(80, 44, 800, 512), DARK, GOLD, 2)
	var book := preload("res://scripts/statement_panel.gd").new()
	overlay.add_child(book)
	book.setup(game, Rect2(107, 67, 746, 463), back, index,paper)
	if not witness.is_empty():
		book.interview(witness)

func draw_case_interviews(column: VBoxContainer, index: int) -> void:
	var file := game.circuit_file()
	var scene: Array = game.Circuit.INTERVIEWS[index]
	if not game.at_private_room(index):
		var directions := game.private_room_directions(index,"","Interviews")
		story_paragraph(column,"Witness address",directions)
		if file.interviews.has(str(index)):
			var special: bool = file.interviews[str(index)]
			var filed: String = game.Circuit.INTERVIEW_EXHIBITS[index][2] if file.get("interview_exhibits",{}).has(str(index)) else scene[8 if special else 4]
			story_paragraph(column,scene[0]+" · "+scene[1],filed)
		return
	var statements := Button.new()
	statements.text = "District witness statements"
	statements.tooltip_text = "Speak to local witnesses or read their filed testimony."
	statements.pressed.connect(open_witness_statements.bind(index, draw_circuit.bind(index, "Interviews")))
	column.add_child(statements)
	story_paragraph(column, scene[0] + " · " + scene[1], scene[2], not file.interviews.has(str(index)) and index in [1,3],{},scene[0])
	if file.interviews.has(str(index)):
		var special: bool = file.interviews[str(index)]
		var response: String = scene[8] if special else scene[4]
		if index == 3 and not special and file.get("audience") == "supper_guard":
			response = "Your accusation is heard in public. At the staff door two supper volunteers take the clerk between them. He gives his deposition in person next morning. June still holds you responsible for naming her witnesses."
		if file.get("interview_exhibits",{}).has(str(index)):
			story_paragraph(column,game.Circuit.INTERVIEW_EXHIBITS[index][1],game.Circuit.INTERVIEW_EXHIBITS[index][2]+" "+game.statements.lead_line(game,game.Circuit.INTERVIEW_EXHIBITS[index][3],true))
		else:
			story_paragraph(column, scene[7] if special else scene[3], response,false,{},scene[0])
		var witness: String = scene[0]
		if game.at_night_post(witness,game.venue().id) and Rumours.available(game,witness):
			room_contact(column,witness,case_contact.bind(witness,response,draw_circuit.bind(index,"Interviews")))
		var referral := game.district_referral(index)
		if referral != "": story_paragraph(column,"The clerk’s referral slip",referral)
		story_paragraph(column,"Evidence filed",scene[9])
	else:
		for special in [false, true]:
			if special and not game.special_interview(index):
				continue
			var skill: String = scene[5] if special else "Standard"
			var answer := Button.new()
			answer.text = game.Circuit.reply_caption(skill, scene[7] if special else scene[3])
			answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			preload("res://scripts/statement_panel.gd").style_reply(answer, skill)
			answer.pressed.connect(func():
				if game.interview(index, special):
					save_state()
					draw_circuit(index))
			column.add_child(answer)
		if game.can_compare_interview(index):
			var exhibit := Button.new()
			exhibit.text = "Forbidden knowledge · " + str(game.Circuit.INTERVIEW_EXHIBITS[index][1])
			exhibit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			preload("res://scripts/statement_panel.gd").style_reply(exhibit,"Forbidden knowledge")
			exhibit.pressed.connect(func():
				if game.interview(index,true,true):
					save_state()
					draw_circuit(index))
			column.add_child(exhibit)
	if index == 3:
		story_paragraph(column, "An audience with the Host", "“Eighteen credits for the fare home. Everyone takes something after their first hearing.” He lays an envelope beside the register.", not file.has("audience") and ("supper_guard" in game.audience_options() or "terms" in game.audience_options() or not file.interviews.has("3")))
		if file.has("audience"):
			var reply: Dictionary = game.Circuit.AUDIENCE[file.audience]
			story_paragraph(column, reply.line, reply.reply)
		else:
			for key in game.audience_options():
				var reply: Dictionary = game.Circuit.AUDIENCE[key]
				var answer := Button.new()
				answer.text = game.Circuit.reply_caption(reply.skill, reply.line)
				answer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				preload("res://scripts/statement_panel.gd").style_reply(answer, reply.skill)
				answer.pressed.connect(func():
					if game.resolve_audience(key):
						save_state()
						draw_circuit(index))
				column.add_child(answer)
	if game.Circuit.PERSPECTIVES.has(index):
		var episode: Array = game.Circuit.PERSPECTIVES[index]
		story_paragraph(column, episode[0] + " · " + episode[1], episode[2], not file.perspectives.has(str(index)))
		if file.perspectives.has(str(index)):
			var version := int(file.perspectives[str(index)] == episode[4])
			story_paragraph(column, file.perspectives[str(index)], game.Circuit.PERSPECTIVE_RESULTS[index][version])
		else:
			for pick in 2:
				var play := Button.new()
				play.text = "Play as " + episode[0] + " · " + episode[3 + pick]
				play.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				play.disabled = locked or game.match_in_progress() or overlay.get_meta("hearing_checklist",false)
				if game.match_in_progress(): play.tooltip_text = "Finish your active match before taking another seat."
				play.pressed.connect(func():
					if game.enter_local_circuit(index, false, pick):
						playing = {}
						selected.clear()
						save_state()
						take_side_seat())
				column.add_child(play)

func draw_case_dossier(column: VBoxContainer, index: int) -> void:
	var file := game.circuit_file()
	story_paragraph(column, "Next lead", game.case_lead())
	var items := 0
	for location in game.Circuit.ROOMS:
		items += int(file.evidence.has(location[4]))
	story_paragraph(column, "District records", "%d/7 authenticated exhibits · %d/7 interviews · %d/2 chapter decisions" % [items, file.interviews.size(), int(game.inquiry().has("4")) + int(game.inquiry().has("8"))])
	var decisions := 0
	var local_receipts := 0
	for district in game.Circuit.ROOMS.size():
		var record := game.circuit_room(district)
		decisions += int(record.has("disclosure"))
		local_receipts += record.get("receipts", {}).size()
	story_paragraph(column, "Custody of evidence", "%d/7 district decisions · %d/5 local exhibits filed · %d/4 public depositions" % [decisions, local_receipts, game.depositions().size()])
	story_paragraph(column, "Witness profiles", "%d/3 perspective deals filed. Select a witness to inspect their records." % file.perspectives.size())
	var actors := game.Circuit.PROFILE_CLUES.keys().filter(game.knows_case_subject)
	if actors.is_empty():
		story_paragraph(column,"","Discover testimony or meet a witness to see their record here.")
	else:
		var profiles := OptionButton.new()
		for actor in actors:
			profiles.add_item("%s · %d%%" % [actor, game.case_profile(actor)])
		profiles.select(maxi(0,actors.find(dossier_actor)))
		column.add_child(profiles)
		var details := Label.new()
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(details)
		var select_actor := func(selected_index: int):
			dossier_actor = actors[selected_index]
			var records := game.case_clues(dossier_actor)
			var lines := PackedStringArray()
			for key in records:
				lines.append(key if records[key] else "Undiscovered record")
			details.text = "\n".join(lines)
		profiles.item_selected.connect(select_actor)
		select_actor.call(profiles.selected)
	if overlay.get_meta("hearing_checklist",false): return
	if game.inquiry().has("12") and game.inquiry()["12"] != "witness" and game.witness_ready():
		story_paragraph(column,"The settlement petition","",true)
		var petition := Button.new()
		petition.text = "Reopen the settlement · Enter Len as witness"
		petition.pressed.connect(func():
			if game.reopen_settlement():
				save_state()
				play_witness_theme()
				if begin_film("witness","petition",index): return
				focus_dialogue([{"speaker": "The night ledger", "text": Narrative.DECISIONS[12].witness[1] + " " + game.settlement_epilogue()}], "BACK TO CASE FILE", func(): draw_circuit(index)))
		column.add_child(petition)
	for level in [1,5,6,7,9,10,11]:
		if not game.record_available(level):
			continue
		var rivalry := Narrative.VANE_SCENES.has(level)
		var entry: Dictionary = Narrative.VANE_SCENES[level] if rivalry else Narrative.DEPOSITIONS[level]
		var record := game.vane_record() if rivalry else game.depositions()
		if record.has(str(level)):
			var decision: Array = entry.choices[record[str(level)]]
			story_paragraph(column, entry.title, decision[1])
		else:
			var recover := Button.new()
			recover.text = "Hear testimony · " + entry.title
			recover.disabled = (level == 5 and not record.has("1")) or (level == 9 and not record.has("5"))
			recover.pressed.connect(func(): show_case_scene(level,index))
			column.add_child(recover)
	for level in [4, 8]:
		if game.record_available(level) and not game.inquiry().has(str(level)):
			var chapter: Dictionary = Narrative.CHAPTER_ENDINGS[level]
			story_paragraph(column, "Table %d · %s’s statement" % [level,chapter.speaker], chapter.text,true)
			for pick in Narrative.DECISIONS[level]:
				var response := Button.new()
				var answer: Array = Narrative.DECISIONS[level][pick]
				response.text = answer[0]
				response.pressed.connect(func():
					if game.file_chapter(level, pick):
						save_state()
						if begin_film(film.chapter_key(level,pick),"archive",index): return
						focus_dialogue([{"speaker":chapter.speaker, "text":answer[1]}], "FILE STATEMENT", func(): draw_circuit(index)))
				column.add_child(response)
	if not file.endings.is_empty():
		story_paragraph(column, "Settlements recorded", ", ".join(file.endings.keys().map(func(key): return Narrative.DECISIONS[12][key][0])))
	story_paragraph(column, "Patron’s audience", "Filed" if file.has("audience") else "Speak to the Host in the Archive Vault district.")
	var rivalry: Dictionary = file.get("vane", {})
	if rivalry.has("fate"):
		story_paragraph(column, "Elias Vane", Narrative.VANE_FATES[rivalry.fate])
	if file.has("kitchen_promise"):
		story_paragraph(column, "Kitchen witnesses", "Promise " + file.kitchen_promise)
	for actor in file.people:
		if actor in ["Len", "Palace clerk"]:
			story_paragraph(column, actor, file.people[actor].status.capitalize())

func show_inquiry() -> void:
	if is_instance_valid(overlay): overlay.remove_meta("hearing_checklist")
	update_soundtrack()
	var level: int = game.state.level
	var record := game.inquiry()
	if level == 12 and not record.has("12") and begin_film("hearing","chapter"): return
	if record.has(str(level)):
		if begin_film(film.chapter_key(level,record[str(level)]),"chapter"): return
		var outcome: String = Narrative.DECISIONS[level][record[str(level)]][1]
		if level == 4 and game.circuit_file().has("first_stake"):
			outcome += " " + Narrative.EARLY_INVITATION
		if level == 12:
			outcome += " " + game.settlement_epilogue()
		focus_dialogue([{"speaker": "The night ledger", "text": outcome}], "CLOSE THE LEDGER", func():
			game.state.chapter_story_seen = true
			save_state()
			close_collection()
			advance())
		return
	clear(overlay)
	var testimony: Dictionary = Narrative.CHAPTER_ENDINGS[level]
	conversation_stage(testimony.speaker)
	overlay.get_node("DialogueBox").set_meta("archived",true)
	critical_badge(Vector2(870,88))
	label_at(overlay, "Signed by " + testimony.speaker, Rect2(390, 84, 465, 35), 26, GOLD)
	var body := story_column(Rect2(390, 135, 514, 140))
	var account: String = testimony.text
	if level == 12 and game.district_backing() < 2:
		account += " The printer needs a second district source or a finished witness statement before she can run the books. The Palace is already calling in the quay rents."
	if level == 8 and record.has("4"):
		var opening := "He got Nell’s letter. Said he knew the smell before he broke the seal." if record["4"] == "letter" else "He asked if Nell had written. I had to look him in the eye and say no."
		account = opening + " " + account
	if level == 12 and game.circuit_file().get("audience") == "favour":
		account += " The cashier has brought your 18-credit fare receipt. Publish or walk away and he collects what you carry, with a relief shift for each credit short. The Ninth Seat assumes the debt; the witness ruling cancels it."
	story_paragraph(body, "", account)
	if level == 12 and "witness" not in game.inquiry_options():
		button(overlay, "REVIEW SETTLEMENT CHECKLIST", Rect2(390, 432, 514, 38), func():
			overlay.set_meta("hearing_checklist",true)
			draw_circuit(6, "Dossier"))
	var replies := dialogue_rows(Rect2(390, 281, 514, 144))
	replies.add_to_group(&"dialogue_requires_answer")
	for choice in game.inquiry_options():
		var terms: Dictionary = Narrative.GUARANTEES.get(choice, {})
		var caption: String = Narrative.DECISIONS[level][choice][0] if terms.is_empty() else game.Circuit.reply_caption(terms.skill, terms.line)
		if choice == "sign" and game.circuit_file().endings.has("sign"):
			caption = "Take the Ninth Seat · retainer already collected"
		var option := dialogue_reply(replies, caption, func():
			if game.decide_inquiry(choice):
				save_state()
				show_inquiry())
		if not terms.is_empty():
			preload("res://scripts/statement_panel.gd").style_reply(option, terms.skill)
		if replies.get_child_count() == 1:
			option.grab_focus()

	evidence_reply(replies,level,show_inquiry)

func queue_advance() -> void:
	if not is_inside_tree() or game.state.get("awaiting_seat",false): return
	if not locked and game.state.get("lantern_interrupted",false):
		lantern_scene()
		return
	if pause_after_play and not locked and not is_instance_valid(overlay):
		open_pause()
		return
	if not locked and not is_instance_valid(overlay) and game.state.result.is_empty():
		if game.needs_opening_draw():
			animate_deal(true)
			return
		if not undealt.is_empty():
			deliver_packet(game.state.last.is_empty())
			return
	if locked or game.state.get("awaiting_seat",false) or not game.state.result.is_empty() or game.state.turn == 0 or is_instance_valid(overlay):
		return
	locked = true
	render()
	await get_tree().create_timer(table_time(.35)).timeout
	if not is_inside_tree(): return
	if pause_after_play and not is_instance_valid(overlay):
		locked = false
		render()
		open_pause()
	elif not is_instance_valid(overlay):
		var move := game.opponent_move()
		locked = false
		if not move.is_empty():
			play_move(move)
	else:
		locked = false
		render()

func move_feedback(move: Dictionary, combo: Dictionary, actor: String, swept := false, scoring := "") -> Dictionary:
	if scoring.is_empty(): scoring = game.state.get("house",{}).get("scoring","classic")
	return preload("res://scripts/score_receipt.gd").from_move(move,combo,actor,swept,scoring)

func play_move(move: Dictionary) -> void:
	if locked or game.needs_opening_draw() or game.state.get("awaiting_seat",false) or game.state.get("lantern_interrupted",false):
		return
	locked = true
	var seat: int = game.state.turn
	var mover := game.player()
	var combo := {}
	if move.type == "capture":
		var counted_sweep := Burst.Meter.scoring_sweep(game.state,move)
		var cards := [move.card] + Rules.cards_in(move.items)
		var mode: String = game.state.get("house",{}).get("scoring","classic")
		if seat == 0 and not game.is_classic() and not game.is_guest_duel() and not game.Ladder.card_count_title(game):
			combo = game.capture_score(move,"",false,true)
		else:
			var quality := Burst.Meter.proximity(game.state,mover,cards,counted_sweep)
			combo.peak_proximity = quality
			combo.peak_intensity = Burst.Meter.intensity(quality)
			if mode == "diamond": combo.prior_sets = Burst.Meter.diamond_sets(mover.pile)
		combo.capture_cassino = Burst.Meter.captured_points(cards,mover.pile,mode) + int(counted_sweep) + int(combo.get("tide_points",0))
	var prior_sweeps: int = mover.sweeps
	var score_sweeps: bool = game.state.sweep_scoring
	var source: Vector2 = card_positions.get(move.card.id, seat_positions[seat]) if seat == 0 else seat_positions[seat]
	var previous := card_positions.duplicate()
	var pile: Vector2 = pile_positions[seat]
	playing = {}
	selected = []
	if seat == 0 and coaching():
		game.state.coach_turn = game.state.get("coach_turn", 0) + 1
	var scoring: String = game.state.get("house",{}).get("scoring","classic")
	var draws_one: bool = game.state.get("house",{}).get("draw",false) and not game.state.deck.is_empty()
	var refill := game.take_turn(move)
	if not tracked_step.is_empty(): refresh_tracker = true
	if game.state.get("title_notice", false):
		save_error = game.save_move() != OK
		if move.type == "capture":
			# finish() has already dealt the title hands. Keep the qualifier's
			# board and credited capture on screen until its last award lands.
			var qualifier_feedback := move_feedback(move,combo,mover.name,score_sweeps and mover.sweeps > prior_sweeps,scoring)
			if not (await score_reveal(qualifier_feedback)): return
		locked = false
		render()
		animate_deal(true)
		return
	if refill:
		prepare_packet(false)
	elif draws_one and game.state.result.is_empty():
		undealt["%d:%d" % [seat, mover.hand.size()-1]] = true
	if game.Ladder.at_tide(game) and game.Ladder.Story.active(game):
		open_seat_occult_remark(move,seat,mover.sweeps > prior_sweeps)
	elif game.Ladder.fixture_active(game) and game.Ladder.Story.active(game) and game.Ladder.host_title(game.state.ladder_fixture):
		open_seat_host_remark(move,seat,combo.get("points",0))
	elif table_comments_enabled() and not mover.hand.any(func(card): return card.id == move.card.id):
		var response := reactions.react(game.state.players, mover, move, game.state.get("house",{}),
			combo.get("points",0), mover.sweeps > prior_sweeps, Time.get_ticks_msec(), game)
		if not response.is_empty():
			show_remark(response.seat,response.actor,response.text)
			if response.has("reply"):
				var reply: Dictionary = response.reply
				show_remark(reply.seat,reply.actor,reply.text)
		game.state.table_speech_pace = reactions.checkpoint()
	game.postpone_lantern()
	var feedback := move_feedback(move, combo, mover.name, score_sweeps and mover.sweeps > prior_sweeps, scoring)
	var example: Dictionary = game.state.get("signature_example",{})
	if not example.is_empty():
		feedback.actor = mover.name
		feedback.signature_text = "%s · +%d pressure" % [example.title,example.pressure]
		feedback.signature = true
	var residue := {}
	if not game.state.result.is_empty() and game.state.table.is_empty() and game.state.last_capture >= 0:
		var leftover := Rules.cards_in(move.remaining)
		if move.type == "trail":
			leftover.append(move.card)
		elif move.type == "build":
			leftover.append_array(move.build.cards)
		if not leftover.is_empty():
			var recipient: String = game.state.players[game.state.last_capture].name
			residue = move_feedback({"type": "capture", "card": leftover[0], "items": leftover.slice(1), "awarded": true}, {}, recipient)
			if not residue.is_empty():
				residue.marks = "LAST TAKE" if residue.marks.is_empty() else "LAST TAKE · " + residue.marks
	save_error = game.save_move() != OK
	render()
	if reduced_motion():
		sound(move.type if move.type != "trail" else "play")
		if not feedback.is_empty():
			if not (await score_reveal(feedback)): return
		if not residue.is_empty():
			if not (await score_reveal(residue)): return
		if not undealt.is_empty() and not game.state.get("lantern_interrupted",false):
			deliver_packet(false)
			return
		locked = false
		render()
		finish_presentation()
		return
	var middle := Vector2(480, 309)
	var stop: Vector2 = card_positions.get(move.card.id, middle)
	var landed: Control = card_views.get(move.card.id)
	if landed:
		landed.modulate.a = .13
	if move.type == "capture":
		stop = middle
		sound("play")
		fly(move.card, source, middle, .19)
		await get_tree().create_timer(table_time(.18)).timeout
		fly(move.card, middle, pile, .24)
		var stagger := minf(.055, .20 / maxf(1, move.items.size() - 1))
		var delay := 0.0
		for item in move.items:
			var bundled: bool = item.has("cards")
			fly(item, previous.get(item.id, middle), pile, .32 if bundled else .27, delay, bundled)
			delay += stagger
		sound("capture")
		await get_tree().create_timer(table_time(.33 + delay - stagger)).timeout
		if not feedback.is_empty():
			if not (await score_reveal(feedback)): return
	elif move.type == "build":
		sound("play")
		fly(move.card, source, stop, .23)
		for item in move.items:
			fly(item, previous.get(item.id, middle), stop, .27)
		await get_tree().create_timer(table_time(.27)).timeout
		sound("build")
		if not feedback.is_empty():
			if not (await score_reveal(feedback)): return
	else:
		sound("play")
		fly(move.card, source, stop, .25)
		await get_tree().create_timer(table_time(.27)).timeout
	if not residue.is_empty():
		if not (await score_reveal(residue)): return
	if is_instance_valid(landed):
		landed.modulate.a = 1.0
	if not undealt.is_empty() and not game.state.get("lantern_interrupted",false):
		deliver_packet(false)
	else:
		locked = false
		render()
		finish_presentation()

func offer_variant_lesson(opening: bool) -> bool:
	if game.friendly_match(): return false
	var name := game.Evenings.variant(game.state)
	if name.is_empty() or not game.state.result.is_empty() or game.apartment().get("learned_variants",{}).has(name):
		return false
	if not is_instance_valid(overlay):
		story_overlay()
		overlay.set_meta("variant_lesson",true)
		draw_variant_lesson(name,opening,false)
	return true

func draw_variant_lesson(name: String, opening: bool, recap: bool, from_table_menu := false) -> void:
	clear(overlay)
	var host: String = game.state.players[1].name
	conversation_stage(host)
	label_at(overlay, name.to_upper() + " CASSINO",Rect2(392,96,515,42),27,GOLD)
	var rows := story_column(Rect2(392,153,515,307))
	var lines: Array = game.Evenings.LESSONS[name]
	if recap:
		for index in range(1,lines.size()):
			story_paragraph(rows,host if index == 1 else "",lines[index])
	else:
		story_paragraph(rows,host,lines[0])
	if from_table_menu:
		button(overlay,"BACK",Rect2(382,492,305,42),draw_table_menu,true).grab_focus()
		return
	var ready := button(overlay,"START DEAL" if recap else "START DEAL · I know the rules",Rect2(382,492,305,42),func():
		game.apartment().get_or_add("learned_variants",{})[name] = true
		save_state()
		close_collection(opening,not opening),true)
	HUD.style_action(ready,HUD.ActionStyle.PLAY)
	ready.grab_focus()
	if not recap:
		button(overlay,"Give me a recap",Rect2(699,492,217,42),draw_variant_lesson.bind(name,opening,true))

func lantern_scene() -> void:
	if is_instance_valid(overlay): return
	if game.lantern_closed() and begin_film("raid","raid"): return
	story_overlay()
	draw_lantern_report()

func draw_lantern_report() -> void:
	clear(overlay)
	overlay.set_meta("lantern_raid",true)
	var closed := game.lantern_closed()
	if closed:
		music.stop()
		if effects_on and DisplayServer.get_name() != "headless":
			effects.stream = preload("res://assets/audio/foley/tram_bell.wav")
			effects.play()
	conversation_stage("Pearl Finch" if closed else "Sylvie Day")
	label_at(overlay,"THE PAPER LANTERN",Rect2(392,91,510,29),18,GOLD)
	label_at(overlay,"Hands off the cards" if closed else "The seals are unbroken",Rect2(392,129,510,52),30)
	var body := story_column(Rect2(392,195,512,261))
	if closed:
		var line := "‘One of the intruders recognised a man we buried after the flood. Dropped her bag and ran. The others kept looking for the expedition materials.’" if game.Ninth.active(game) else "‘One said, “What the tide took.” The others answered, “We enter again.” Then she asked for the blue counterfoil. I thought she meant the cash book. She never so much as looked at the till.’"
		story_paragraph(body,"Sylvie Day",line)
		story_paragraph(body,"Pearl Finch","‘House is shut. Same seats after we’ve slept. Take a look at your signature on that fold before you go. When we come back, you get those very cards. Nobody pays twice.’")
		if game.Ninth.active(game):
			var report: String = game.Ninth.raid_report(game)
			if report.is_empty():
				body.add_to_group(&"dialogue_requires_answer")
				for option in game.Ninth.SCENES.speakeasy.choices:
					var pick: String = option[0]
					var reply := dialogue_reply(body,option[1],func():
						var previous := game.profile.duplicate(true)
						if not game.Ninth.choose_raid(game,pick): return
						save_state()
						if save_error:
							game.profile = previous
							game.capture_snapshot()
						draw_lantern_report())
					if option == game.Ninth.SCENES.speakeasy.choices[0]: reply.grab_focus()
				return
			story_paragraph(body,"",report)
	else:
		if game.Ninth.active(game):
			var lead := "‘Hester kept the bag they dropped. Ask her what she found after the count.’" if game.Ninth.chapter_actor_available(game,"speakeasy") else "‘Pearl put the account of the search with the scorer. Ask to read it after the count.’"
			story_paragraph(body,"Sylvie Day",lead)
		else:
			story_paragraph(body,"Sylvie Day","‘That woman knew which drawer stuck. She put her knee to it just like I do. I’ve been looking at every regular’s shoes since breakfast.’")
			story_paragraph(body,"Pearl Finch","‘Count the money if you like. Every penny’s there. The constable just brought the guest book back. See those two blue threads where a leaf’s been torn out?’")
		story_paragraph(body,"","Sylvie breaks the signed seals in front of the players. Your cards come back in their old order. The scorer puts her finger beside the last entry.")
	var act := button(overlay,"WORLD MAP" if closed else "RESUME THE DEAL",Rect2(530,491,372,44),func():
		if closed:
			leave_table()
		else:
			game.state.erase("lantern_interrupted")
			save_state()
			if save_error:
				game.state.lantern_interrupted = true
				return
			close_collection(false,true),true)
	act.grab_focus()

func finish_presentation() -> void:
	if game.state.get("awaiting_seat",false): return
	if game.state.has("ladder_result"):
		show_ladder_aftermath()
		return
	if finished_custom_match():
		if game.state.get("match_summary_seen",false): show_custom_match_summary()
		else: open_score_tally()
		return
	if game.tournament_series().get("fixture_filed",false):
		if game.state.get("tally_seen",false): show_series()
		else: open_score_tally()
		return
	if career_fixture_finished() and not game.state.get("post_result_floor",false) and not game.state.get("post_private_result",false):
		if game.state.get("career_result_page","") == "summary":
			draw_career_match_summary()
		else:
			open_score_tally()
		return
	if game.state.get("left_match",false):
		open_score_tally()
		return
	if game.state.get("lantern_interrupted",false):
		lantern_scene()
		return
	if offer_variant_lesson(false): return
	var unread_tally: bool = not game.state.result.is_empty() and not game.state.get("tally_seen",false) and not game.state.get("standings",[]).is_empty()
	if (game.story_available() or game.is_guest_duel()) and unread_tally:
		open_score_tally()
	elif game.state.has("victory_reward"):
		open_rewards()
	elif open_pending_change():
		return
	elif game.is_guest_duel() and game.state.get("post_private_result",false):
		advance()
	elif game.story_available() and game.state.get("post_result_floor",false):
		return_to_venue_floor("floor")
	elif unread_tally:
		open_score_tally()
	else:
		if not open_pending_change():
			queue_advance()

func film_history(key: String) -> Dictionary:
	if key in ["Daybreak","Drowned"]:
		return game.Tide.book(game).get_or_add("films",{})
	return game.circuit_file().get_or_add("films",{})

func begin_film(key: String, destination: String, archive := -1) -> bool:
	if key.is_empty(): return false
	var history := film_history(key)
	# Older reordered careers filed this film at fixture nine, potentially on
	# a different floor. A venue-specific receipt distinguishes the real showing.
	if history.has(key) and (key != "ninth_palace" or str(history[key]) == "casino" or game.venue_at(9).id == "casino"):
		return false
	if key == "ninth_opening":
		game.circuit_file().opening_contact = game.opening_contact()
	game.state.film_resume = {"key":key,"shot":0,"destination":destination,"archive":archive}
	save_state()
	if not is_instance_valid(overlay): story_overlay()
	draw_film()
	return true

func draw_film() -> void:
	refresh_objective_display()
	room_weather.quiet()
	var checkpoint: Dictionary = game.state.film_resume
	if checkpoint.key in ["Daybreak", "Drowned"]:
		update_soundtrack()
	film.draw(self,checkpoint.key,checkpoint.shot,func():
		checkpoint.shot += 1
		save_state()
		draw_film(),finish_film)

func finish_film() -> void:
	if not game.state.has("film_resume"): return
	var checkpoint: Dictionary = game.state.film_resume
	var seen := film_history(checkpoint.key)
	var previous_seen: Variant = seen.get(checkpoint.key)
	if checkpoint.key != "ninth_palace" or game.venue().id == "casino":
		seen[checkpoint.key] = "casino" if checkpoint.key == "ninth_palace" else true
	var introductions: Dictionary = game.apartment().get_or_add("personal_introductions",{})
	var introduced: String = {"ninth_opening":game.opening_contact(),"ninth_bellwether":"Ren Navarro"}.get(checkpoint.key,"")
	var spoke := not introduced.is_empty() and film.resolved(game,checkpoint.key).any(func(beat): return beat[0] == introduced)
	var new_introduction := spoke and not introductions.has(introduced)
	if new_introduction: introductions[introduced] = true
	var before_sightings: Dictionary = game.apartment().get("night_sightings",{}).duplicate(true)
	var before_knowledge: Dictionary = {}
	var kit_opening: bool = checkpoint.key == "ninth_opening" and spoke and introduced == "Kit"
	if kit_opening:
		game.NightRoster.see(game, "Kit", game.venue().id)
		before_knowledge = game.Ninth.record(game).get("knowledge",{}).duplicate(true)
		game.Ninth.Knowledge.receive(game,"len/repair_docket","Kit","shown on arrival","player","firsthand")
	game.state.erase("film_resume")
	mix_room_weather()
	save_state()
	if save_error:
		if previous_seen == null: seen.erase(checkpoint.key)
		else: seen[checkpoint.key] = previous_seen
		if new_introduction: introductions.erase(introduced)
		if kit_opening:
			game.apartment().night_sightings = before_sightings
			game.Ninth.record(game).knowledge = before_knowledge
		game.state.film_resume = checkpoint
		draw_film()
		label_at(overlay,"Couldn’t save. Try again.",Rect2(214,561,500,34),17,GOLD)
		return
	match checkpoint.destination:
		"opening": close_collection(true)
		"venue_floor":
			remove_table_overlay()
			render()
		"chapter": show_inquiry()
		"ninth_end":
			close_collection()
			advance()
		"ninth_decision": draw_ninth_seat()
		"raid": draw_lantern_report()
		"archive": draw_circuit(checkpoint.archive,"Dossier")
		"petition":
			focus_dialogue([{"speaker":"The night ledger","text":Narrative.DECISIONS[12].witness[1]+" "+game.settlement_epilogue()}],"BACK TO CASE FILE",func(): draw_circuit(checkpoint.archive,"Dossier"))
		"tide":
			close_collection()
			advance()

func show_qualifier_ticket() -> void:
	game.substitute_hostile_opponents()
	clear(overlay)
	if overlay.has_meta("score_slip_ticket"): overlay.remove_meta("score_slip_ticket")
	overlay.set_meta("title_notice",true)
	var champion := game.boss().duplicate()
	var seat: Dictionary = game.state.players[1]
	if seat.has("refused_by"):
		champion.name = seat.name
		champion.introduction = seat.tell
	var tally: Dictionary = game.state.get("qualifier_summary",{})
	panel(overlay, Rect2(170,150,620,296), DARK, GOLD, 2)
	label_at(overlay, str(TableAppearance.resolve(game).name).to_upper(), Rect2(194,172,397 if tally.has("slip") else 572,28),18,GOLD,true)
	label_at(overlay, "Qualifier won", Rect2(194,207,572,48),32,INK,true)
	if not tally.is_empty():
		var carry := " (includes %d carried)" % tally.credit if tally.get("credit",0)>0 else ""
		label_at(overlay,"First with %d Cassino points  ·  Campaign score %d / %d%s" % [tally.cassino,tally.score,tally.target,carry],Rect2(190,266,580,38),16,INK,true)
	label_at(overlay,"Royal Cassino against %s" % champion.name,Rect2(190,307,580,36),22,GOLD,true)
	label_at(overlay,"Your title seat is reserved, including after a loss.",Rect2(190,345,580,30),17,INK,true)
	var parting: Array = tally.get("banter",[])
	if not parting.is_empty():
		var line: Dictionary = parting[0]
		label_at(overlay,line.actor+" · "+line.text,Rect2(190,373,580,18),13,actor_accent(line.actor),true)
	var look_around: Button
	if return_to_front.has_connections():
		button(overlay,"WORLD MAP",Rect2(193,393,154,36),leave_table).tooltip_text = "Return to this venue later to play the reserved match."
		look_around = button(overlay,"LOOK AROUND",Rect2(356,393,154,36),leave_seat)
		look_around.tooltip_text = "Visit the floor. Your title ticket is still reserved."
	var prompt := "FACE " + str(champion.name).to_upper()
	var face := button(overlay,prompt,Rect2(521,393,243,36),func():
		focus_dialogue([{"speaker":champion.name,"text":champion.get("introduction",champion.tell) + " " + game.boss_rule_text()}],"TAKE YOUR SEAT",func():
			var was_seated: bool = game.state.get("venue_seated",false)
			game.state.erase("title_notice")
			game.state.venue_seated = true
			save_state()
			if save_error:
				game.state.title_notice = true
				if not was_seated: game.state.erase("venue_seated")
				game.capture_snapshot()
				show_qualifier_ticket()
				return
			close_collection(true)),true)
	face.add_theme_font_size_override("font_size",16)
	(look_around if look_around else face).grab_focus()

func hand_caption(seat: int) -> String:
	var player: Dictionary = game.state.players[seat]
	var count: int = player.hand.size()
	if not undealt.is_empty():
		for i in player.hand.size():
			if undealt.has("%d:%d" % [seat,i]): count -= 1
	if seat != 0: return "%d HELD" % count
	return "YOUR HAND · %d" % count

func prepare_packet(opening: bool) -> void:
	undealt.clear()
	for player: Dictionary in game.state.players:
		for index in player.hand.size():
			var key := "%d:%d" % [player.seat,index]
			undealt[key] = true
			if hand_views.has(key): hand_views[key].hide()
		if hand_labels.has(player.seat): hand_labels[player.seat].text = hand_caption(player.seat)
	if opening:
		for item: Dictionary in game.state.table:
			undealt[item.id] = true
			if card_views.has(item.id): card_views[item.id].hide()

func animate_deal(opening: bool) -> void:
	if game.state.get("awaiting_seat",false) or not game.state.result.is_empty(): return
	prepare_packet(opening)
	if opening and game.state.get("title_notice", false) and not is_instance_valid(overlay):
		story_overlay()
		show_qualifier_ticket()
		return
	if opening and game.state.result.is_empty() and not is_instance_valid(overlay):
		if begin_film(film.arrival(game),"opening"): return
	if opening and game.story_available() and game.state.level % 4 == 0 and not game.state.get("briefing_seen",false) and not game.house_introduction().is_empty() and not is_instance_valid(overlay):
		open_table_briefing()
		return
	if opening and offer_variant_lesson(true): return
	if opening and open_pending_change(true):
		return
	if opening and game.story_available() and not game.state.get("briefing_seen", false) and not is_instance_valid(overlay):
		if game.house_introduction().is_empty() and game.table_story_lines().is_empty() and not game.first_stake_available() and not game.state.has("entry_greeting"):
			game.heard_briefing([])
			game.state.briefing_seen = true
			save_state()
		else:
			open_table_briefing()
			return
	if opening and game.needs_opening_draw() and not is_instance_valid(overlay):
		open_opening_cut()
		return
	deliver_packet(opening)

func open_opening_cut() -> void:
	story_overlay()
	overlay.set_meta("opening_cut",true)
	draw_opening_cut()

var cut_generation := 0

const CUT_HOVER_LIFT := Vector2(0,-22)
const CUT_PICK_LIFT := Vector2(0,-32)

func draw_opening_cut(message := "", revealing := false) -> void:
	cut_generation += 1
	clear(overlay)
	update_deck_style()
	var draw: Dictionary = game.state.opening_draw
	var active := Game.OpeningDraw.active(draw)
	panel(overlay,Rect2(66,157,828,290),DARK,GOLD,2)
	label_at(overlay,"DRAW FOR FIRST PLAY",Rect2(89,164,782,37),26,GOLD,true)
	var instructions := "Only the tied players draw again."
	var announced := -1
	if revealing:
		announced = draw.draws.back().seat
		instructions = "You drew a card." if announced == 0 else "%s drew a card." % cut_seat_name(announced)
	elif active == 0: instructions = "Choose any face-down card."
	elif active > 0:
		announced = active
		instructions = "%s is drawing a card." % cut_seat_name(active)
	elif draw.winner >= 0:
		announced = draw.winner
		instructions = "You play first." if announced == 0 else "%s plays first." % cut_seat_name(announced)
	var lead_ink := seat_accent(announced) if message.is_empty() and announced >= 0 else INK
	label_at(overlay,message if not message.is_empty() else instructions,Rect2(89,203,782,23),18,lead_ink,true,false).name = "CutLead"
	var slots: Array = draw.cards
	var empty_slots := 0
	var overlaps := 0
	for index in slots.size():
		if slots[index].is_empty(): empty_slots += 1
		elif index > 0 and not slots[index-1].is_empty(): overlaps += 1
	var groups := slots.size() - empty_slots - overlaps
	var card_size := Vector2(51,70)
	var gap_width := 14.2
	var row_width := card_size.x + gap_width*(slots.size()-1)
	var fixed_width := groups*card_size.x + empty_slots*gap_width
	# Keep complete end cards on both sides of a gap. Tighten the overlap
	# first, scaling the spread only if many redraws exhaust that space.
	var scale := minf(1.0, row_width / maxf(1.0,fixed_width + overlaps*8.0))
	card_size *= scale
	gap_width *= scale
	var stride := minf(gap_width,(row_width - fixed_width*scale) / maxi(1,overlaps))
	var x := 89.0
	var card_positions := []
	for index in slots.size():
		if slots[index].is_empty():
			x += gap_width
			continue
		var location := Rect2(Vector2(x,258),card_size)
		var overlaps_next: bool = index + 1 < slots.size() and not slots[index+1].is_empty()
		var exposed_width := stride if overlaps_next else card_size.x
		x += exposed_width
		var back := texture_at(overlay,back_art,location)
		back.name = "CutBack%d" % index
		if active != 0 or revealing: continue
		var pick := Button.new()
		pick.name = "CutCard%d" % index
		pick.position = location.position
		pick.size = Vector2(exposed_width,card_size.y)
		pick.flat = true
		pick.accessibility_name = "Face-down card %d" % (index+1)
		pick.tooltip_text = pick.accessibility_name
		pick.pressed.connect(select_opening_card.bind(index))
		overlay.add_child(pick)
		pick.mouse_entered.connect(preview_cut_card.bind(back))
		pick.mouse_exited.connect(clear_cut_preview.bind(back))
		pick.focus_entered.connect(func():
			var pad := get_tree().root.get_node_or_null("Gamepad")
			if pad and pad.active: preview_cut_card(back))
		pick.focus_exited.connect(clear_cut_preview.bind(back))
		card_positions.append(pick)
	for i in draw.draws.size():
		var selection: Dictionary = draw.draws[i]
		var reveal_x: float = 100.0 + 190*i
		if revealing and i == draw.draws.size()-1: break
		texture_at(overlay,card_art.face(styled_deck,selection.card),Rect2(reveal_x,348,43,58)).name = "CutFace%d" % i
		label_at(overlay,cut_seat_name(selection.seat),Rect2(reveal_x+50,347,134,24),15,seat_accent(selection.seat),false,false).name = "CutName%d" % i
		label_at(overlay,Rules.label(selection.card),Rect2(reveal_x+50,374,134,27),17,INK)
	var note := "Ace high · Big Cassino beats every card"
	if not revealing and not draw.draws.is_empty() and draw.draws.back().card.id == "♦10": note = "Big Cassino ends the draw."
	label_at(overlay,note,Rect2(85,411,790,25),14,INK,true)
	if revealing: return
	var actions := button(overlay,"ACTIONS",Rect2(695,468,175,42),open_table_menu)
	HUD.style_action(actions,HUD.ActionStyle.QUIET)
	if not message.is_empty():
		button(overlay,"TRY AGAIN",Rect2(363,468,234,42),draw_opening_cut,true).grab_focus()
	elif draw.winner >= 0:
		var deal := button(overlay,"DEAL",Rect2(363,468,234,42),finish_opening_cut,true)
		HUD.style_action(deal,HUD.ActionStyle.PLAY)
		deal.grab_focus()
	elif not draw.ties.is_empty():
		var redraw := button(overlay,"REDRAW",Rect2(363,468,234,42),redraw_opening_cut,true)
		HUD.style_action(redraw,HUD.ActionStyle.PLAY)
		redraw.grab_focus()
	elif active == 0:
		for i in card_positions.size():
			var pick: Button = card_positions[i]
			pick.focus_neighbor_left = pick.get_path_to(card_positions[posmod(i-1,card_positions.size())])
			pick.focus_neighbor_right = pick.get_path_to(card_positions[(i+1)%card_positions.size()])
		if not card_positions.is_empty(): card_positions[0].grab_focus()
	else:
		var screen := overlay
		var generation := cut_generation
		await get_tree().create_timer(table_time(.49)).timeout
		if generation == cut_generation and is_instance_valid(screen) and overlay == screen and screen.get_meta("opening_cut",false) and screen.is_inside_tree():
			select_opening_card(-1)

func cut_seat_name(seat: int) -> String:
	return "You" if seat == 0 else game.Ninth.display(game,Emphasis.Speech.display_name(game.state.players[seat].name))

func preview_cut_card(back: TextureRect) -> void:
	if back.get_parent() != overlay or overlay.has_node("CutFlight"): return
	clear_cut_preview()
	var preview := texture_at(overlay,back.texture,back.get_rect())
	preview.name = "CutPreview"
	preview.set_meta("source",weakref(back))
	preview.z_index = 1
	back.hide()
	var target := preview.position + CUT_HOVER_LIFT
	if reduced_motion(): preview.position = target
	else: preview.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).tween_property(preview,"position",target,.12)

func clear_cut_preview(back: TextureRect = null) -> void:
	if not is_instance_valid(overlay): return
	var preview := overlay.get_node_or_null("CutPreview") as TextureRect
	if not preview: return
	var source := preview.get_meta("source").get_ref() as TextureRect
	if back and back != source: return
	if is_instance_valid(source): source.show()
	preview.hide()
	preview.name = "SpentCutPreview"
	preview.queue_free()

func select_opening_card(index: int) -> void:
	if not game.needs_opening_draw() or not is_instance_valid(overlay) or not overlay.get_meta("opening_cut",false) or overlay.has_node("CutFlight"): return
	var draw: Dictionary = game.state.opening_draw
	var active := Game.OpeningDraw.active(draw)
	if active < 0 or (active == 0) != (index >= 0): return
	var previous := draw.duplicate(true)
	var success := Game.OpeningDraw.pick(draw,index) if index >= 0 else Game.OpeningDraw.blind_pick(draw)
	if not success: return
	save_state()
	if save_error:
		game.state.opening_draw = previous
		game.capture_snapshot()
		draw_opening_cut("Couldn’t save this draw. Try again.")
		return
	sound("deal")
	var selection: Dictionary = draw.draws.back()
	var source := overlay.get_node_or_null("CutBack%d" % selection.index) as TextureRect
	if reduced_motion() or not source:
		draw_opening_cut()
		return
	animate_cut_pick(source,selection.card,draw.draws.size()-1)

func animate_cut_pick(source: TextureRect, card: Dictionary, reveal_index: int) -> void:
	var origin := source.get_rect()
	var current := origin
	var preview := overlay.get_node_or_null("CutPreview") as TextureRect
	if preview and preview.get_meta("source").get_ref() == source:
		current.position = preview.position
	clear_cut_preview()
	var flight := texture_at(overlay,source.texture,current)
	flight.name = "CutFlight"
	flight.z_index = 2
	source.hide()
	for control in overlay.get_children():
		if control is Button: control.hide()
	var lifted := origin.position + CUT_PICK_LIFT
	var lift := flight.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	lift.tween_property(flight,"position",lifted,table_time(.18))
	lift.tween_callback(func():
		if flight.get_parent() == overlay: fly_cut_card(Rect2(lifted,origin.size),flight.texture,card,reveal_index))

func fly_cut_card(lifted: Rect2, cover: Texture2D, card: Dictionary, reveal_index: int) -> void:
	if not is_instance_valid(overlay) or not overlay.has_node("CutFlight"): return
	var old_positions := {}
	for back: TextureRect in overlay.find_children("CutBack*","TextureRect",false,false):
		old_positions[back.name] = back.position
	draw_opening_cut("",true)
	var flight := texture_at(overlay,cover,lifted)
	flight.name = "CutFlight"
	flight.z_index = 2
	var destination := Vector2(100.0 + 190*reveal_index,348)
	var move := flight.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for back: TextureRect in overlay.find_children("CutBack*","TextureRect",false,false):
		move.tween_property(back,"position",back.position,table_time(.22)).from(old_positions.get(back.name,back.position))
	move.tween_property(flight,"position",destination,table_time(.34))
	move.tween_property(flight,"size",Vector2(43,58),table_time(.34))
	move.chain().tween_callback(func(): flight.pivot_offset = flight.size*.5)
	move.chain().tween_property(flight,"scale:x",.03,table_time(.11))
	move.chain().tween_callback(func():
		flight.texture = card_art.face(styled_deck,card)
		DeckArt.apply_back_finish(flight,false))
	move.chain().tween_property(flight,"scale:x",1.0,table_time(.13))
	move.chain().tween_callback(func():
		if flight.get_parent() == overlay: draw_opening_cut())

func redraw_opening_cut() -> void:
	if not game.needs_opening_draw() or game.state.opening_draw.ties.is_empty(): return
	var previous: Dictionary = game.state.opening_draw.duplicate(true)
	Game.OpeningDraw.redraw(game.state.opening_draw)
	save_state()
	if save_error:
		game.state.opening_draw = previous
		game.capture_snapshot()
		draw_opening_cut("Couldn’t save this draw. Try again.")
		return
	draw_opening_cut()

func finish_opening_cut() -> void:
	if not game.needs_opening_draw() or game.state.opening_draw.winner < 0: return
	var previous := game.state.duplicate(true)
	game.complete_opening_draw()
	save_state()
	if save_error:
		game.state = previous
		game.capture_snapshot()
		draw_opening_cut("Couldn’t save the opening player. Try again.")
		return
	remove_table_overlay()
	animate_deal(true)

func deliver_packet(opening: bool) -> void:
	if reduced_motion():
		undealt.clear()
		sound("deal")
		locked = false
		if opening: speak_opening()
		render()
		queue_advance()
		return
	locked = true
	render()
	var order := game.refill_order()
	var table_cards: Array = game.state.table
	var packet_size := table_cards.size() if opening else 0
	for seat in order: packet_size = maxi(packet_size,game.state.players[seat].hand.size())
	var last_flight: Tween
	for index in packet_size:
		var dealt := false
		for seat in order:
			if opening and seat == game.state.dealer and index < table_cards.size():
				var id: String = table_cards[index].id
				if undealt.has(id):
					last_flight = deal_back(id, card_views)
					dealt = true
					await get_tree().create_timer(table_time(.045)).timeout
					if not is_inside_tree() or is_queued_for_deletion(): return
			var key := "%d:%d" % [seat,index]
			if not undealt.has(key): continue
			last_flight = deal_back(key, hand_views, seat)
			dealt = true
			await get_tree().create_timer(table_time(.055)).timeout
			if not is_inside_tree() or is_queued_for_deletion():
				return
		if dealt: sound("deal")
	if last_flight and last_flight.is_running():
		await last_flight.finished
	if not is_inside_tree() or is_queued_for_deletion(): return
	locked = false
	if opening: speak_opening()
	render()
	queue_advance()

func score_reveal(combo: Dictionary) -> bool:
	var burst := Burst.new()
	score_director.begin()
	score_director.jazz_preset = clampi(int(front_settings.values.jazz_preset),0,7) if front_settings else 0
	score_director.tempo_bpm = ScoreHarmony.tempo_bpm(music.stream.resource_path) if music.playing and music.stream else 0.0
	burst.orchestra = score_director
	combo.audio_goal = game.target()
	burst.setup(combo,reduced_motion(),func(_cue,_value,_pitch=1): pass,shake_board,generated_art,front_settings.values.brisk_play if front_settings else false)
	flight.add_child(burst)
	if combo.get("signature",false):
		burst.span = maxf(burst.span,1.65)
		for card in card_views.values():
			panel(burst,Rect2(card.global_position - burst.global_position,card.size),Color.TRANSPARENT,GOLD,2)
	for index in burst.chain.size():
		var beat: Dictionary = burst.chain[index]
		var card := card_widget(burst, beat.card, beat.center, burst.card_scale, false)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		burst.bind_face(index,card)
	var completed: bool = await burst.presentation_finished
	if is_instance_valid(burst): burst.queue_free()
	return completed and is_inside_tree() and not is_queued_for_deletion()

func shake_board(tier: int) -> void:
	var tween := create_tween()
	var last := Vector2.ZERO
	var offset_board := func(offset: Vector2): board.position = (size - Stage.SIZE) / 2 + offset
	for index in range(6):
		var ripple := float(tier) * 1.8 * (1.0 - index / 6.0)
		var offset := Vector2.from_angle(index * 2.39) * ripple
		tween.tween_method(offset_board, last, offset, .034)
		last = offset
	tween.tween_method(offset_board, last, Vector2.ZERO, .045)

func play_score_group(voice: AudioStreamWAV, gain: float, tuning: float, group: String, offset := 0.0) -> void:
	if not effects_on: return
	var player: AudioStreamPlayer = score_groups[group]
	if not player.playing: player.play()
	var mixer := player.get_stream_playback() as AudioStreamPlaybackPolyphonic
	if mixer: mixer.play_stream(voice,offset,gain,tuning)

func duck_table_music(db: float) -> void:
	if not is_instance_valid(music): return
	var target := db if effects_on else 0.0
	if target == 0 and score_music_duck < -.15 and is_inside_tree():
		if score_duck_release and score_duck_release.is_running(): return
		score_duck_release = create_tween()
		score_duck_release.tween_method(apply_score_duck,score_music_duck,0.0,.35)
		return
	if score_duck_release and score_duck_release.is_running(): score_duck_release.kill()
	apply_score_duck(target)

func apply_score_duck(db: float) -> void:
	score_music_duck = db
	music.volume_db = (front_settings.music_db() if front_settings else -9.0) + db

func stop_score_performance() -> void:
	for player: AudioStreamPlayer in score_groups.values():
		player.stop()

func score_sound(cue: String, energy := 0.0) -> void:
	if not effects_on: return
	var id := "accented_snare" if cue == "meter_full" else "rim_click"
	var rr: int = score_director.takes.get(id,0)
	score_director.takes[id] = rr+1
	play_score_group(ScoreDirector.Acoustics.sample(id,energy,rr),-11,1,"ScorePercussion")

func deal_back(key: String, views: Dictionary, seat := -1) -> Tween:
	# The travelling back and the reveal share one clock, including at brisk speed.
	var slot: Control = views[key]
	var back := texture_at(flight, back_art, Rect2(stock_position - STOCK_SIZE / 2, STOCK_SIZE))
	var delivery := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var duration := table_time(.25)
	var counter: Control = board.get_node("StockBadge")
	if slot.get_rect().end.y > counter.position.y:
		# Cards bound for the felt or near seat leave the stock sideways, then descend clear of the counter.
		var lead := duration * .26
		var clear_x := counter.position.x - maxf(STOCK_SIZE.x, slot.size.x) - 2.0
		delivery.tween_property(back, "position:x", clear_x, lead).set_trans(Tween.TRANS_LINEAR)
		duration -= lead
	delivery.tween_property(back,"position",slot.position,duration)
	delivery.parallel().tween_property(back,"size",slot.size,duration)
	delivery.tween_callback(func():
		back.queue_free()
		undealt.erase(key)
		if views.has(key): views[key].show()
		if hand_labels.has(seat): hand_labels[seat].text = hand_caption(seat))
	return delivery

func fly(item: Dictionary, from: Vector2, to: Vector2, duration: float, delay := 0.0, bundled := false) -> void:
	duration = table_time(duration)
	delay = table_time(delay)
	var ghost := card_widget(flight, item, from, .8, false)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if bundled:
		panel(ghost, Rect2(Vector2.ZERO, ghost.size).grow(2), Color.TRANSPARENT, GOLD, 2).mouse_filter = Control.MOUSE_FILTER_IGNORE
	tween.tween_property(ghost, "position", to - ghost.size / 2, duration).set_delay(delay)
	tween.tween_property(ghost, "modulate:a", .2, duration * .65).set_delay(delay + duration * .35)
	tween.chain().tween_callback(ghost.queue_free)

func mix_room_weather() -> void:
	if not is_visible_in_tree() or not background.texture or game.state.has("film_resume") or (is_instance_valid(overlay) and overlay.get_meta("pause_music",false)):
		room_weather.quiet()
		return
	var room := background.texture.resource_path.get_file().get_basename()
	var night: int = game.state.get("weather_night",1) if game.is_classic() else game.apartment().night
	room_weather.mix(room,night,effects.volume_db,effects_on and practice_drill < 0 and not game.state.get("practice",false))

func update_soundtrack() -> void:
	mix_room_weather()
	var venue := Journeys.venue_cue(game.venue().id)
	if is_instance_valid(overlay) and overlay.get_meta("pause_music", false):
		venue = "pause"
	elif game.state.get("film_resume", {}).get("key", "") in ["Daybreak", "Drowned"]:
		venue = "ending_" + str(game.state.film_resume.key).to_lower()
	elif game.is_guest_duel() and game.state.visitor_duel.has("town"):
		venue = game.Town.music(game.state.visitor_duel.town)
	elif game.is_guest_duel() and game.state.visitor_duel.has("asylum"):
		venue = "private_3"
	elif game.Ladder.at_asylum(game):
		venue = "private_3"
	elif game.Ladder.at_tide(game):
		venue = "observatory_march"
	elif game.is_guest_duel() and (game.state.visitor_duel.has("annex") or game.state.visitor_duel.has("local_qualifier")):
		venue = "annex_" + str(game.state.visitor_duel.get("annex", game.state.visitor_duel.get("local_qualifier", "")))
	elif game.is_guest_duel() and game.state.visitor_duel.has("room"):
		venue = "private_%d" % int(game.state.visitor_duel.room)
	elif game.is_guest_duel():
		venue = "private_%d" % game.Circuit.district(game.venue().id)
	elif game.story_available() and game.state.result == "won":
		venue = "ending_" + str(game.inquiry().get("12", "leave"))
	if venue.begins_with("private_"):
		venue = Journeys.table_cue(game.state.get("visitor_duel",{}),venue)
	if not music_on:
		music.stop()
		return
	if venue_audio == venue and (music.playing or DisplayServer.get_name() == "headless"):
		return
	var track := load("res://assets/audio/" + venue + ".ogg") as AudioStreamOggVorbis
	track.loop = true
	music.stream = track
	if DisplayServer.get_name() != "headless":
		music.play(paused_position if venue == paused_track else 0.0)
	if venue != "pause":
		paused_track = ""
	venue_audio = venue

func play_witness_theme() -> void:
	if music_on:
		venue_audio = "ending_witness"
		music.stream = load("res://assets/audio/ending_witness.ogg")
		music.stream.loop = true
		if DisplayServer.get_name() != "headless":
			music.play()

func toggle_music() -> void:
	music_on = not music_on
	if front_settings:
		front_settings.values.music_muted = not music_on
		if music_on and front_settings.values.music == 0:
			front_settings.values.music = FrontSettings.DEFAULTS.music
			music.volume_db = front_settings.music_db()+score_music_duck
		front_settings.store()
	update_soundtrack()

func toggle_fx() -> void:
	effects_on = not effects_on
	if not effects_on:
		score_director.finish_performance()
		effects.stop()
		for player: AudioStreamPlayer in score_groups.values(): player.stop()
		bar_audio.stop()
		if is_instance_valid(tide_audio): tide_audio.stop()
	if front_settings:
		front_settings.values.effects_muted = not effects_on
		if effects_on and front_settings.values.effects == 0:
			front_settings.values.effects = FrontSettings.DEFAULTS.effects
			effects.volume_db = front_settings.effects_db()
			bar_audio.volume_db = effects.volume_db - 8
		front_settings.apply_score_volume()
		front_settings.store()

	mix_room_weather()

func sound(kind: String) -> void:
	if effects_on and DisplayServer.get_name() != "headless":
		TableFoley.play(effects, kind)

func open_collection() -> void:
	if locked or game.is_guest_duel():
		return
	if is_instance_valid(overlay):
		return
	story_overlay()
	draw_collection()

func player_sheet_available() -> bool:
	return not locked and game.can_switch_campaign_deck() and not game.match_in_progress()

func open_player_sheet() -> void:
	if not player_sheet_available() or is_instance_valid(overlay): return
	story_overlay()
	var sheet := PlayerSheet.new()
	overlay.add_child(sheet)
	sheet.setup(game,func():
		close_collection()
		var portrait := board.get_node_or_null("PlayerPortrait") as Button
		if portrait and not portrait.disabled: portrait.grab_focus(),func(id: String) -> bool:
		if not player_sheet_available() or not game.switch_campaign_deck(id): return false
		if return_to_front.has_connections(): return_to_front.emit()
		else:
			playing = {}
			selected.clear()
			close_collection(true)
		return true)

func remove_table_overlay() -> void:
	if suspended_table_page.is_empty():
		board.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		board.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	refresh_tracker = true
	remove_child(overlay)
	overlay.queue_free()
	overlay = null
	remove_child(modal_shade)
	modal_shade.queue_free()
	modal_shade = null
	collection_view = null
	if suspended_table_page.is_empty(): refresh_objective_display()

func close_collection(animate_opening := false, after_reward := false) -> void:
	remove_table_overlay()
	render()
	if after_reward:
		finish_presentation()
	elif animate_opening and game.state.result.is_empty() and game.state.last.is_empty():
		animate_deal(true)
	else:
		if not open_pending_change():
			queue_advance()

func draw_collection() -> void:
	clear(overlay)
	var state: Dictionary = game.state
	if game.is_classic():
		draw_match_details()
		return
	var entry := game.color(state.color)
	var collection := game.progress(state.color)
	panel(overlay, Rect2(39, 35, 882, 530), DARK, GOLD, 2)
	label_at(overlay, entry.name.to_upper() + " DECK", Rect2(61, 52, 430, 33), 29)
	label_at(overlay, "%s  ·  %d changed cards · %d credits · %d standing" % [entry.plan, collection.equipped.size(), collection.credits, collection.standing],
		Rect2(63, 85, 707, 24), 17, GOLD)
	button(overlay, "CLOSE", Rect2(803, 54, 92, 31), close_collection)
	var switch_hint := label_at(overlay,"Switch decks from your portrait between matches.",Rect2(66,119,415,30),15,HUD.QUIET_INK)
	switch_hint.tooltip_text = "Your portrait opens your character sheet at the apartment or on the venue floor."
	switch_hint.mouse_filter = Control.MOUSE_FILTER_PASS
	if collection.get("deck_changes",{}).get("prompts_paused",false):
		var resume := button(overlay,"RESUME DECK OFFERS",Rect2(492,119,360,30),func():
			if game.Changes.resume_prompts(game):
				close_collection()
			else:
				draw_collection()
				label_at(overlay,"Could not save. Try again.",Rect2(490,81,286,30),16,GOLD))
		resume.tooltip_text = "Show saved offers and future deck changes for this deck."
		var waiting := game.Changes.pending(game)
		if not waiting.is_empty() and not game.Changes.affordable(game,waiting):
			resume.tooltip_text += " " + game.Changes.held_receipt(game,waiting)
	else:
		var deck_rule: Array = game.DeckTrait.TRAITS[state.color]
		var switch_note := label_at(overlay,str(deck_rule[0])+" · "+game.DeckTrait.status(state),Rect2(492,119,405,30),15,GOLD)
		switch_note.tooltip_text = deck_rule[1]
		var held := game.Changes.pending(game)
		if not held.is_empty() and not game.Changes.affordable(game,held):
			switch_note.text = "Card offer held · " + str(held.source)
			switch_note.tooltip_text = game.Changes.held_receipt(game,held)
		switch_note.mouse_filter = Control.MOUSE_FILTER_PASS
	var rule: Array = game.DeckTrait.TRAITS[state.color]
	var collection_title := label_at(overlay, "YOUR CARDS · %d CP · %d/3 JOKERS" % [game.Changes.ledger(collection).points,game.joker_count(state.color)], Rect2(66, 164, 300, 22), 18, GOLD)
	collection_title.tooltip_text = "%s · %s\n%s" % [rule[0],rule[1],game.DeckTrait.status(state)]
	collection_title.mouse_filter = Control.MOUSE_FILTER_PASS
	var agenda := game.agenda()
	var agenda_label := label_at(overlay, "%s · %d/%d" % [agenda.title, agenda.count, agenda.target], Rect2(638, 523, 245, 22), 15, GOLD)
	agenda_label.tooltip_text = agenda.arc + "\n" + agenda.goal + "\nCapture Study: " + str(collection.study)
	agenda_label.mouse_filter = Control.MOUSE_FILTER_PASS
	label_at(overlay, "CAMPAIGN ROUTE", Rect2(638, 164, 245, 22), 18, GOLD)
	for level in range(12):
		var venue := game.venue_at(level + 1)
		var description := "TITLE DUEL" if (level + 1) % 4 == 0 else "QUALIFIER + TITLE"
		var message := "%02d  %s · %s" % [level + 1, venue.name, description]
		label_at(overlay, message, Rect2(638, 194 + level * 25, 263, 22), 15,
			GOLD if level + 1 == state.level else Color("#c7d8b8") if level < collection.cleared else INK)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(66, 193)
	scroll.size = Vector2(552, 344)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	overlay.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for act in range(1,4):
		if collection.get("act_jokers",{}).get(str(act),"") == "added":
			var line := HBoxContainer.new()
			rows.add_child(line)
			var icon := TextureRect.new()
			icon.custom_minimum_size = Vector2(38,52)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.texture = card_art.face(state.color,{"joker":true})
			line.add_child(icon)
			var caption := Label.new()
			caption.text = "Act %s Joker · Permanent wildcard" % ["I","II","III"][act-1]
			line.add_child(caption)
			card_sheen(icon, Rect2(0, 0, 38, 52), 4, CardFoil.WILD)
	for suit in Rules.SUITS:
		for rank in range(1,14):
			var slot: String = suit + str(rank)
			var variant: Dictionary = entry.variants.get(collection.equipped.get(slot,""),{})
			var row := Label.new()
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.text = "%s   %s" % [slot_label(slot), variant.get("name","Standard card")]
			if not variant.is_empty():
				row.text += "\n" + str(variant.text)
				row.add_theme_color_override("font_color",GOLD)
			rows.add_child(row)
			if not variant.is_empty():
				var tier: int = game.Changes.ledger(collection).tiers.get(variant.id,0)
				row.text += " · " + Collectibles.NAMES[tier]
				if tier < game.Changes.TIER_COSTS.size():
					var cost: int = game.Changes.TIER_COSTS[tier]
					var buy := Button.new()
					buy.text = "Upgrade to %s · %d Cassino points" % [Collectibles.NAMES[tier+1],cost]
					buy.disabled = game.Changes.ledger(collection).points < cost or game.is_guest_duel()
					buy.tooltip_text = "Each tier adds 1 base contract point when this card scores. Click to review."
					rows.add_child(buy)
					buy.pressed.connect(confirm_tier.bind(slot,tier,cost))

func confirm_tier(slot: String, tier: int, cost: int) -> void:
	clear(overlay)
	panel(overlay,Rect2(191,156,578,262),DARK,GOLD,2)
	label_at(overlay,"UPGRADE " + slot_label(slot),Rect2(227,174,505,45),28,GOLD)
	bounded_text(overlay,"%s → %s. Spend %d Cassino points for +1 base contract point when this card scores, starting next deal." % [Collectibles.NAMES[tier],Collectibles.NAMES[tier+1],cost],Rect2(228,237,502,89),19)
	button(overlay,"BACK",Rect2(226,342,124,40),draw_collection)
	button(overlay,"UPGRADE PERMANENTLY",Rect2(384,342,346,40),func():
		if game.Changes.polish(game,slot,tier):
			card_ceremony("Upgrade",slot,slot,tier+1,draw_collection)
		else:
			draw_collection())

func open_retry_advice() -> void:
	story_overlay()
	panel(overlay, Rect2(115,90,730,420), DARK,GOLD,2)
	label_at(overlay,"RETRY ADVICE",Rect2(150,113,650,40),28,GOLD)
	var lines := story_column(Rect2(150,168,650,252))
	story_paragraph(lines,"Next fixture",retry_reason())
	if needs_deck_retry_advice():
		story_paragraph(lines,"Before the next deal",deck_retry_advice())
	story_paragraph(lines,"Playing this deck",str(game.Variety.PLAYBOOK[game.state.color][1]))
	button(overlay,"BACK",Rect2(658,442,140,40),close_collection).grab_focus()

func needs_deck_retry_advice() -> bool:
	var short: bool = game.state.score + int(game.state.get("qualifier_credit",0)) < game.target()
	return short and (game.state.get("first_place",false) or game.late_retry_venue())

func deck_retry_advice() -> String:
	return "Open View Deck at the table and check your equipped card edits and saved offers. Card upgrades can raise your campaign score. Keep enough credits for your next venue membership."

func open_pending_change(opening := false) -> bool:
	if locked or is_instance_valid(overlay) or game.state.has("victory_reward"):
		return false
	if not game.story_available() or game.state.get("practice",false) or game.state.get("awaiting_seat",false): return false
	var act := game.pending_joker()
	if act:
		open_joker_award(act,opening)
		return true
	if game.progress(game.state.color).get("deck_changes",{}).get("prompts_paused",false): return false
	var offer := game.Changes.pending(game)
	if offer.is_empty() or not game.Changes.affordable(game,offer):
		return false
	story_overlay()
	overlay.set_meta("deck_change",true)
	save_state()
	draw_deck_change(offer,opening)
	return true

func open_joker_award(act: int, opening: bool) -> void:
	story_overlay()
	overlay.set_meta("deck_change",true)
	draw_joker_award(act,opening,"",true)

func draw_joker_award(act: int, opening: bool, choice := "", animate_face := false) -> void:
	clear(overlay)
	if overlay.has_meta("joker_review"): overlay.remove_meta("joker_review")
	panel(overlay,Rect2(110,65,740,464),DARK,GOLD,2)
	label_at(overlay,"ACT %s  ·  THE WILD CARD" % ["I","II","III"][act-1],Rect2(143,90,670,45),30,GOLD)
	var face := texture_at(overlay,card_art.face(game.state.color,{"joker":true}),Rect2(163,158,169,234))
	card_sheen(face, Rect2(0, 0, 169, 234), 4, CardFoil.WILD)
	if animate_face and not reduced_motion():
		face.pivot_offset = face.size*.5
		face.scale = Vector2(.12,.84)
		face.rotation = -.16
		var reveal := face.create_tween().set_parallel(true)
		reveal.tween_property(face,"rotation",0,.56).set_trans(Tween.TRANS_SINE)
		reveal.tween_property(face,"scale",Vector2.ONE,.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	label_at(overlay,game.color(game.state.color).name+" Joker",Rect2(365,151,450,45),26,GOLD)
	bounded_text(overlay,"Add one permanent card to this deck. Anyone at its tables can draw it. Select a capture or build and the Joker takes the most valuable legal face. Take a ten and it can score as another Big Cassino.",Rect2(365,209,438,156),19)
	var count_label := label_at(overlay,"%d of 3 Jokers already in this deck" % game.joker_count(game.state.color),Rect2(365,363,440,30),18,GOLD)
	var message := label_at(overlay,"Passing gives up this act’s Joker permanently.",Rect2(154,411,668,31),17)
	var choose := func(add: bool):
		if overlay.has_meta("joker_filed"): return
		if not overlay.has_meta("joker_review") or not game.decide_joker(act,add):
			message.text = "Could not save this decision. Please try again."
			return
		overlay.set_meta("joker_filed",true)
		for control in overlay.get_children():
			if control is Button: control.disabled = true
		message.text = "Filed in your deck. In play from the next deal." if add else "The house takes back the card."
		var exit := overlay.create_tween()
		if not reduced_motion():
			exit.tween_property(face,"position",Vector2(587,383) if add else Vector2(93,70),.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			exit.parallel().tween_property(face,"scale",Vector2(.14,.14),.48)
			exit.parallel().tween_property(face,"modulate:a",0.0,.48)
		exit.tween_interval(.28)
		exit.tween_callback(close_collection.bind(opening,not opening and not game.state.result.is_empty()))
	if choice.is_empty():
		button(overlay,"ADD TO DECK",Rect2(167,459,284,42),draw_joker_award.bind(act,opening,"add"),true).grab_focus()
		button(overlay,"PASS PERMANENTLY",Rect2(473,459,309,42),draw_joker_award.bind(act,opening,"pass"))
	else:
		overlay.set_meta("joker_review",[act,opening])
		var add := choice == "add"
		count_label.hide()
		message.position.y = 366
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		message.size.y = 52
		message.text = "Add this Joker permanently to every future deal with this deck?" if add else "Give up this act’s Joker for the rest of this career?"
		button(overlay,"GO BACK",Rect2(167,419,284,36),draw_joker_award.bind(act,opening)).grab_focus()
		var confirm := button(overlay,"CONFIRM ADD" if add else "CONFIRM PASS",Rect2(467,419,318,36),choose.bind(add),true)
		confirm.tooltip_text = "This choice is permanent."

func draw_deck_change(offer: Dictionary, opening: bool, selected_index := -1) -> void:
	clear(overlay)
	panel(overlay,Rect2(66,57,828,483),DARK,GOLD,2)
	label_at(overlay,"CHANGE YOUR DECK",Rect2(92,76,490,40),29,GOLD)
	label_at(overlay,offer.source,Rect2(520,80,349,32),17)
	bounded_text(overlay,"Choose one for the next deal. Other offers expire. Balance: %d Cassino points." % game.Changes.ledger(game.progress(game.state.color)).points,Rect2(92,122,774,44),18)
	var wallet := game.progress(game.state.color)
	var variants: Dictionary = game.color(game.state.color).variants
	for i in offer.choices.size():
		var pick: Dictionary = offer.choices[i]
		var x: int = 91 + 396*i
		panel(overlay,Rect2(x,174,380,276),SHADE,GOLD if i==selected_index else LINE,2)
		var slot: String = pick.slot
		var face := {"suit":slot.left(1),"rank":int(slot.substr(1))}
		texture_at(overlay,card_art.face(game.state.color,face),Rect2(x+16,190,52,72))
		var title: String = "Transmute %s → %s" % [slot_label(pick.from),slot_label(slot)] if pick.kind == "Transmute" else pick.kind+" "+slot_label(slot)
		label_at(overlay,title,Rect2(x+84,191,282,30),21,GOLD)
		bounded_text(overlay,variants[pick.id].name,Rect2(x+84,226,282,44),17)
		var description := "Add this ability to the standard card."
		if pick.kind == "Replace":
			var old: Dictionary = variants[wallet.equipped[slot]]
			description = "Remove %s (%s)." % [old.name,old.text]
		elif pick.kind == "Transmute":
			description = "Move the ability from %s to %s. %s becomes standard." % [slot_label(pick.from),slot_label(slot),slot_label(pick.from)]
		var body := story_column(Rect2(x+15,274,350,113))
		story_paragraph(body,"",description+"\n"+str(variants[pick.id].text))
		if i == 0: preload("res://scripts/campaign_lessons.gd").inline_tip(game,body,"edits")
		button(overlay,("SELECTED" if i==selected_index else "SELECT") + " · %d CP" % pick.cost,Rect2(x+15,399,350,37),draw_deck_change.bind(offer,opening,i),i==selected_index).tooltip_text = description
	var apply := button(overlay,"APPLY PERMANENTLY",Rect2(564,473,296,43),func():
		if game.Changes.apply(game,offer.number,selected_index):
			var pick: Dictionary = offer.choices[selected_index]
			card_ceremony(pick.kind,pick.get("from",pick.slot),pick.slot,game.Changes.ledger(wallet).tiers.get(pick.id,0),close_collection.bind(opening,not opening and not game.state.result.is_empty()))
		else:
			overlay.get_node("OfferStatus").text = "Could not save. Try again.",true)
	var pass_pair := func(pause_prompts: bool):
		if game.Changes.pass_offer(game,offer.number,pause_prompts):
			close_collection(opening,not opening and not game.state.result.is_empty())
		else:
			overlay.get_node("OfferStatus").text = "Could not save. Try again."
	button(overlay,"PASS BOTH",Rect2(94,473,148,43),pass_pair.bind(false)).tooltip_text = "Discard this pair permanently and keep your points."
	button(overlay,"PASS & PAUSE OFFERS",Rect2(252,473,292,43),pass_pair.bind(true)).tooltip_text = "Discard this pair. Keep later offers until you select Resume Deck Offers under View Deck."
	label_at(overlay,"",Rect2(94,518,748,22),15,GOLD).name = "OfferStatus"
	apply.disabled = selected_index < 0 or game.Changes.ledger(wallet).points < offer.choices[selected_index].cost
	apply.tooltip_text = "Keep the selected change and give up the other offer."

func imprint_foil(edition: Dictionary) -> CardFoil:
	match edition.get("family", ""):
		"draft", "keystone", "scaffold", "salvage", "reverse":
			return CardFoil.BUILD
		"broom", "closeout", "afterglow", "trap", "crown":
			return CardFoil.SWEEP
		"bridge", "cadence", "coda", "sequence", "relay", "page":
			return CardFoil.STREAK
		"till", "commission", "ledger":
			return CardFoil.PURSE
		"facets", "palette", "spectrum", "chameleon":
			return CardFoil.SUITS
	if edition.get("seal") == "echo":
		return CardFoil.SWEEP
	return CardFoil.IMPRINT

func foil_colour(pattern: CardFoil, tier: int) -> Color:
	match pattern:
		CardFoil.BOSS: return BOSS_FOIL
		CardFoil.WILD: return WILD_FOIL
		CardFoil.ITEM: return ITEM_FOIL
	return Collectibles.COLOURS[tier]

func card_sheen(parent: Control, area: Rect2, tier: int, pattern := CardFoil.IMPRINT) -> void:
	var foil := ColorRect.new()
	var padding := area.size.x * .065 if pattern == CardFoil.BOSS else 0.0
	var bounds := area.grow(padding)
	foil.position = bounds.position
	foil.size = bounds.size
	foil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := ShaderMaterial.new()
	shader.shader = preload("res://scripts/card_sheen.gdshader")
	shader.set_shader_parameter("tint", foil_colour(pattern, tier))
	shader.set_shader_parameter("pattern", pattern)
	shader.set_shader_parameter("inset", Vector2.ONE * padding / bounds.size)
	shader.set_shader_parameter("motion",0.0 if reduced_motion() else 1.0)
	foil.material = shader
	parent.add_child(foil)

func ceremony_face(slot: String, position_at: Vector2) -> TextureRect:
	var item := {"suit":slot.left(1),"rank":int(slot.substr(1))}
	return texture_at(overlay,card_art.face(game.state.color,item),Rect2(position_at,Vector2(112,156)))

func card_ceremony(kind: String, source: String, target: String, tier: int, complete: Callable) -> void:
	clear(overlay)
	overlay.set_meta("deck_change",true)
	panel(overlay,Rect2(190,87,580,415),DARK,Collectibles.COLOURS[tier],3)
	var title: String = {"Transmute":"TRANSMUTED","Replace":"REPLACED","Upgrade":"UPGRADED"}[kind]
	label_at(overlay,title,Rect2(213,106,534,49),32,Collectibles.COLOURS[tier],true)
	var center := Vector2(424,181)
	var face := ceremony_face(target,center)
	card_sheen(face,Rect2(Vector2.ZERO,face.size),tier)
	label_at(overlay,slot_label(source) + "  →  " + slot_label(target) if source != target else slot_label(target) + " · " + Collectibles.NAMES[tier],Rect2(213,366,534,46),24,GOLD,true)
	var sequence := overlay.create_tween()
	if reduced_motion():
		sequence.tween_interval(0.18)
	else:
		match kind:
			"Replace":
				var old := ceremony_face(source,center)
				face.position.x += 150
				sequence.tween_property(old,"rotation",-.32,.22)
				sequence.parallel().tween_property(old,"position:x",center.x-145,.30)
				sequence.parallel().tween_property(old,"modulate:a",0.0,.32)
				sequence.tween_property(face,"position",center,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			"Transmute":
				var old := ceremony_face(source,center-Vector2(100,0))
				face.position.x += 100
				face.modulate.a = 0
				for i in 9:
					var spark := label_at(overlay,"✦",Rect2(center.x-56,center.y+29+i*11,26,24),18,Collectibles.COLOURS[tier])
					sequence.parallel().tween_property(spark,"position:x",center.x+146,.38).set_delay(i*.025)
					sequence.parallel().tween_property(spark,"modulate:a",0.0,.26).set_delay(.26+i*.025)
				sequence.parallel().tween_property(old,"modulate:a",0.0,.55)
				sequence.parallel().tween_property(face,"modulate:a",1.0,.55)
				sequence.tween_property(face,"position",center,.28)
			"Upgrade":
				face.pivot_offset = face.size/2
				face.scale = Vector2(.74,.74)
				sequence.tween_property(face,"scale",Vector2.ONE,.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				for i in 12:
					var offset := Vector2.RIGHT.rotated(i*TAU/12)
					var star := label_at(overlay,"✦",Rect2(center+face.size/2+offset*55,Vector2(28,28)),22,Collectibles.COLOURS[tier])
					sequence.parallel().tween_property(star,"position",star.position+offset*62,.46)
					sequence.parallel().tween_property(star,"modulate:a",0.0,.46)
		sequence.tween_interval(.32)
	sequence.tween_callback(func():
		overlay.set_meta("deck_change",false)
		complete.call())

func start_drill() -> void:
	puzzle = TutorialPlays.new(practice_drill)
	game = puzzle.game
	show_drill()

func show_drill() -> void:
	puzzle_card = {}
	puzzle_selection = []
	render()
	if not is_instance_valid(overlay):
		story_overlay()
	draw_puzzle()

func draw_puzzle() -> void:
	clear(overlay)
	panel(overlay, Rect2(111, 62, 738, 481), DARK, GOLD, 2)
	label_at(overlay, puzzle.lesson[0], Rect2(137, 79, 540, 45), 29, GOLD)
	button(overlay, "BACK", Rect2(738, 87, 85, 34), leave_table)
	var instruction: String = puzzle.instruction()
	bounded_text(overlay, instruction, Rect2(137, 126, 685, 61), 17)
	label_at(overlay, "TABLE", Rect2(141, 192, 110, 22), 15, GOLD)
	var table_widgets := []
	for i in range(puzzle.game.state.table.size()):
		var item: Dictionary = puzzle.game.state.table[i]
		var target := card_widget(overlay, item, Vector2(286 + i * 57, 234), .89, puzzle_selection.has(item), func():
			if puzzle_selection.has(item):
				puzzle_selection.erase(item)
			else:
				puzzle_selection.append(item)
			draw_puzzle())
		target.disabled = puzzle.done
		table_widgets.append(target)
	var gesture := CardSelection.new()
	gesture.setup(overlay, Rect2(138,201,681,71), puzzle.game.state.table, table_widgets, puzzle_selection,
		func(): return not puzzle.done,
		func(value):
			puzzle_selection = value
			draw_puzzle())
	label_at(overlay, "YOUR HAND", Rect2(141, 305, 115, 22), 15, GOLD)
	var human: Dictionary = puzzle.game.state.players[0]
	for i in range(human.hand.size()):
		var item: Dictionary = human.hand[i]
		var widget := card_widget(overlay, item, Vector2(286 + i * 57, 344), .89, puzzle_card == item, func():
			if not puzzle_card.is_empty(): puzzle_selection.clear()
			puzzle_card = item
			draw_puzzle())
		widget.disabled = puzzle.done
		gesture.register_hand(widget,func(targets):
			puzzle_card = item
			puzzle_selection = targets
			draw_puzzle())
	var status := "Move %d / %d" % [puzzle.turns + 1, puzzle.lesson[7]]
	var rival_line: String = puzzle.game.state.players[1].last
	if not rival_line.is_empty():
		label_at(overlay, "Rival · " + rival_line, Rect2(532, 391, 285, 25), 14, INK)
	if puzzle.done:
		status = "SOLVED" if puzzle.won else "TRY ANOTHER LINE"
	label_at(overlay, status, Rect2(140, 392, 574, 27), 18, GOLD)
	if puzzle.done:
		button(overlay, "RESET PUZZLE", Rect2(141, 444, 166, 42), start_drill)
	elif puzzle_card.is_empty():
		label_at(overlay, "Choose a card from your hand.", Rect2(141, 449, 675, 28), 17, GOLD)
	else:
		var moves := Rules.moves(puzzle.game.state.table, human, puzzle_card, puzzle_selection.duplicate())
		if moves.is_empty():
			label_at(overlay, "No legal play with these cards.", Rect2(141, 449, 675, 28), 17, GOLD)
		for i in range(moves.size()):
			var move: Dictionary = moves[i]
			var caption: String = Rules.build_label(move.build).to_upper() if move.type == "build" else move.type.to_upper()
			button(overlay, caption, Rect2(141 + i * 163, 444, 154, 42), func():
				puzzle.play(move)
				puzzle_card = {}
				puzzle_selection = []
				draw_puzzle(), true)

func draw_match_details() -> void:
	var state: Dictionary = game.state
	var house: Dictionary = state.get("house",{})
	var title := "TOURNAMENT DETAILS" if game.is_tournament() else "MATCH DETAILS"
	var sheet := panel(overlay, Rect2(212, 126, 536, 348), DARK, GOLD, 2)
	label_at(overlay,title,Rect2(241,150,460,43),30,GOLD)
	var description := "Playing deck · Standard pack"
	if game.Ladder.fixture_active(game): description = "Playing deck · " + game.color(state.color).name
	if state.has("custom_pack"):
		description = "%s · +1 per seat per deal. %s" % [game.color(state.color).name, game.DeckTrait.custom_goal(state.color,house)]
	if game.secret_power():
		description = game.color(state.color).name + " · See every rival hand. Your captures score +3 each."
	var details := story_column(Rect2(243,199,465,169))
	story_paragraph(details,"",description)
	var format := "%d-deal tournament" % house.get("deals",3) if game.is_tournament() and not game.target_race() else "Play to %d points" % state.get("goal",21)
	if not game.tournament_series().is_empty():
		format = "First to %d per match" % state.goal if game.target_race() else "%d deal(s) per match" % house.get("deals",1)
	if game.Ladder.at_tide(game):
		story_paragraph(details,"","Royal Cassino · One deal. Win by two Cassino points.")
		story_paragraph(details,"","Jacks, queens and kings count as 11, 12 and 13 when taking or building.")
	else: story_paragraph(details,"","%s · %s" % [house.get("template","Classic"),format])
	story_paragraph(details,"","Sweeps %s   ·   Drinks %s" % [
		"on" if state.sweep_scoring else "off", "on the house" if game.drinks_enabled() else "off"])
	var keepsake: String = state.get("ladder_keepsake","")
	if not keepsake.is_empty(): story_paragraph(details,"","Keepsake · "+keepsake)
	if not game.tournament_series().is_empty():
		button(overlay,"STANDINGS",Rect2(243,392,202,42),show_series)
	var close := button(overlay,"CLOSE",Rect2(472,392,235,42),close_collection)
	HUD.style_action(close,HUD.ActionStyle.QUIET)
	close.grab_focus()
	preload("res://scripts/dialogue_layout.gd").use_stage(sheet,null,true)

func story_overlay() -> void:
	board.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	board.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	for child in board.get_children():
		if child.has_meta("seat_speech"): child.hide()
	if is_instance_valid(spectator): spectator.suspend(true)
	pause_after_play = false
	modal_shade = ColorRect.new()
	modal_shade.color = Color("#10101be9")
	add_child(modal_shade)
	modal_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = Control.new()
	add_child(overlay)
	Stage.center(overlay)
	refresh_objective_display()
	get_viewport().update_mouse_cursor_state()

func use_move_voucher() -> void:
	if locked or not game.voucher_turn():
		return
	var move := game.redeem_advice()
	if move.is_empty():
		return
	playing = move.card
	selected = move.items.duplicate()
	clear(overlay)
	var sheet := panel(overlay,Rect2(148,144,664,302),DARK,GOLD,2)
	label_at(overlay,"MOVE VOUCHER",Rect2(178,167,570,38),26,GOLD)
	var action: String = Rules.build_label(move.build) if move.type == "build" else str(move.type).capitalize()
	var line := "%s · Play the %s." % [action, Rules.card_name(move.card)]
	if not move.items.is_empty():
		line += " Select " + ", ".join(move.items.map(func(item): return Rules.spoken_label(item))) + "."
	var explanation := story_column(Rect2(178,224,595,145))
	story_paragraph(explanation,"",line + "\n\n" + game.Strategy.advice(game.state,move))
	button(overlay,"BACK TO TABLE",Rect2(542,387,238,38),close_collection,true).grab_focus()
	preload("res://scripts/dialogue_layout.gd").use_stage(sheet,null,true)

func focus_dialogue(lines: Array, finish_label: String, finished: Callable, index := 0, needs_answer := false, social := false, rumour_back := Callable()) -> VBoxContainer:
	if lines.is_empty():
		finished.call()
		return null
	clear(overlay)
	modal_shade.color = Color("#10101b8f")
	var line: Dictionary = lines[index]
	var speaker: String = line.get("speaker", line.get("name", ""))
	if line.has("witness_lead") and not game.statements.hear_lead(game,line.witness_lead,speaker):
		line = {"speaker":speaker,"text":line.text + "\n\nThe note could not be saved. You can ask again."}
	elif line.has("visitor_id"):
		var visit: Dictionary = game.progress(game.state.color).visitors.meetings.get(str(game.state.level),{}).get(line.visitor_id,{})
		if not visit.is_empty():
			visit.last_spoken = line.text
			visit.merge(line.get("heard_flags",{}),true)
			if line.has("topic"):
				if line.topic not in visit.spoken_topics: visit.spoken_topics.append(line.topic)
				game.visitor_topics_heard(line.visitor_id)[line.topic] = true
			save_state()
	var more := index + 1 < lines.size()
	var action_text := "CONTINUE" if more else finish_label
	var font := overlay.get_theme_default_font()
	var copy := game.Ninth.display(game,line.text)
	var greeting := game.opening_greeting(speaker,copy) if not copy.is_empty() else ""
	var display_name := Emphasis.Speech.display_name(speaker)
	var action_width := maxf(120,font.get_string_size(action_text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36)
	var has_rumour := not more and rumour_back.is_valid() and Rumours.available(game,speaker)
	var width := 562.0
	var figure := conversation_stage(speaker)
	overlay.get_node("DialogueBox").set_meta("measured_greeting",greeting)
	if not figure and (speaker in ["You","The night ledger"] or game.playing_as(speaker)):
		var texture := generated_art.texture("item_low_table_ledger") if speaker == "The night ledger" else original_portrait()
		var fallback := texture_at(overlay,texture,Rect2(0,116,350,350))
		fallback.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		overlay.get_node("DialogueBox").set_meta("dialogue_artwork",weakref(fallback))
	if not speaker.is_empty(): label_at(overlay,display_name,Rect2(389,104,width-40,42),29,actor_accent(speaker))
	var prose := story_column(Rect2(389,174,width-40,250))
	if needs_answer: prose.add_to_group(&"dialogue_requires_answer")
	story_paragraph(prose,"",line.text,false,{},speaker,true)
	if social and not more and not needs_answer: challenge_reply(prose,speaker)
	if lines.size() > 1:
		label_at(overlay, "%d / %d" % [index + 1, lines.size()], Rect2(392, 503, 120, 25), 15, GOLD)
	if has_rumour:
		rumour_choice(prose,speaker,rumour_back)
	action_width = minf(action_width,width-36)
	var proceed := button(overlay, action_text, Rect2(369+width-18-action_width, 500, action_width, 34), func():
		if more:
			focus_dialogue(lines, finish_label, finished, index + 1, needs_answer,social,rumour_back)
		else:
			modal_shade.color = Color("#10101be9")
			finished.call(), true)
	var leaves_scene := action_text.begins_with("BACK") or action_text in ["CLOSE","RETURN TO THE CONVERSATION","LEAVE CONVERSATION"]
	var role := HUD.ActionStyle.QUIET if leaves_scene else HUD.ActionStyle.PRIMARY
	if action_text in ["CONTINUE","START DEAL"]: role = HUD.ActionStyle.PLAY
	HUD.style_action(proceed,role)
	proceed.grab_focus()
	return prose

func challenge_reply(rows: VBoxContainer, actor: String) -> void:
	var play := Callable() if game.match_in_progress() else start_private_challenge
	preload("res://scripts/challenge_offer.gd").add_to(rows, game, actor, play)

func remaining_visitor_topics(id: String, visit: Dictionary) -> Array:
	var guest := game.visitors.npc(id)
	var topics: Array = guest.dialogue
	var biography := game.biography_lines(id)
	if not game.visitors.has_offer(game.progress(game.state.color), id, game.state.level):
		var known := game.backstories.heard(game.profile, id)
		if not known.is_empty():
			topics = biography.slice(0, known.size())
	if not visit.has("spoken_topics"):
		# Older saves retain the last line and any biography revealed at this meeting.
		visit.spoken_topics = []
		var previous: String = visit.get("last_spoken", "")
		for line in guest.dialogue + biography:
			if previous.ends_with(line): visit.spoken_topics.append(line)
		if visit.get("discovery_spoken", false) and visit.has("discovery"):
			visit.spoken_topics.append(visit.discovery)
	var heard := game.visitor_topics_heard(id)
	var remaining := []
	for index in topics.size():
		var topic: String = topics[(int(visit.line) + index) % topics.size()]
		if heard.has(topic) or topic in remaining: continue
		remaining.append(topic)
	return remaining

func speak_with_visitor(id: String) -> void:
	var guest := game.visitors.npc(id)
	var busy := game.NightRoster.busy(game,guest.name,game.venue().id)
	if not busy.is_empty():
		focus_dialogue([{"text":busy}],"BACK",close_collection)
		return
	if refuse_conversation(guest.name,draw_staff.bind(false)): return
	if game.Household.distant(game,guest.name):
		draw_visitors(id)
		return
	var visit := game.visitor_visit(id)
	var topics := remaining_visitor_topics(id, visit)
	var heard := game.visitor_topics_heard(id)
	var lines := []
	var say := func(line: String, flags := {}, topic := ""):
		var page := {"speaker":guest.name,"text":line,"visitor_id":id,"heard_flags":flags}
		if not topic.is_empty(): page.topic = topic
		lines.append(page)
	if visit.has("recognition") and not visit.get("recognition_spoken", false):
		say.call(visit.recognition,{"recognition_spoken":true})
	if visit.has("reply"):
		say.call(visit.reply)
		visit.erase("reply")
		visit.erase("introduction")
	elif visit.has("introduction"):
		if not visit.has("last_spoken"):
			var intro: String = visit.introduction
			if not topics.is_empty():
				intro = topics[0]
				say.call(intro,{},topics.pop_front())
			else: say.call(intro)
		visit.erase("introduction")
	var witness := game.statements.record(game, id)
	if witness.has("ending") and visit.get("statement_recalled", "") != witness.ending:
		match witness.ending:
			"exposed": say.call("I read the named copy. So did the Palace. We can play, but don’t ask me for help.")
			"backed": say.call("I kept the copy you signed. If you want a word about the table, ask me.")
			"sealed": say.call("The seal was still on my statement this morning. I checked.")
		if not lines.is_empty(): lines.back().heard_flags.statement_recalled = witness.ending
	if witness.has("trade") and not visit.get("working_copy_recalled", false):
		if not witness.trade.agreed:
			match game.statements.trades[id].dispute:
				"stop": say.call("We disagreed about where my copy belonged. Someone else will carry my papers.")
				"stay": say.call("I still wish you’d filed it my way. Come and sit down. We’ve work left to do.")
				"second": say.call("I’ve seen the staff account. We can talk about the delivery again." if not game.statements.staff_source(game,id).is_empty() else "I want the people who handled it to give their account too. Then we can talk about the delivery.")
		elif witness.trade.custody == "expert":
			say.call("I found your signature on the technical report. My copy came back on the terms we agreed. I kept both receipts.")
		else:
			say.call(game.statements.trades[id].reason)
		if not lines.is_empty(): lines.back().heard_flags.working_copy_recalled = true
	var recall := game.settlement_recollection(id)
	if recall != "" and visit.get("settlement_recalled","") != recall:
		say.call(recall,{"settlement_recalled":recall})
	if game.statements.available(game,id) and not game.statements.has_lead(game,id) and (id != "milo" or not CrateInvestigation.replaces_old_case(game)):
		say.call(str(game.statements.cases[id].request)+" "+game.statements.lead_line(game,id,false,true))
		lines.back().witness_lead = id
	if visit.has("discovery") and not visit.get("discovery_spoken", false):
		if heard.has(visit.discovery):
			visit.discovery_spoken = true
		else:
			var queued := lines.find_custom(func(page): return page.get("topic","") == visit.discovery)
			if queued >= 0: lines[queued].heard_flags.discovery_spoken = true
			else: say.call(visit.discovery,{"discovery_spoken":true},visit.discovery)
	if lines.is_empty() and not visit.get("heard_strategy", false):
		var advice := game.friendly_tip(id, true)
		if advice != "":
			say.call(advice,{"heard_strategy":true})
	if lines.is_empty() and not topics.is_empty():
		say.call(topics[0],{},topics[0])
	save_state()
	focus_dialogue(lines, "CONTINUE", func(): draw_visitors(id))

func open_event() -> void:
	if locked or is_instance_valid(overlay) or game.is_classic():
		return
	var event := game.current_event()
	if event.get("status", "") in ["quiet","ignored","expired",""]:
		return
	story_overlay()
	var copy: String = event.text if event.status == "pending" else Memory.event_recap(event.outcome,event.speaker)
	focus_dialogue([{"speaker": event.speaker, "text": copy}],
		"VIEW CHOICES" if event.status == "pending" else "CONTINUE", func(): draw_event(event))

func draw_event(event: Dictionary, return_to := Callable()) -> void:
	var back := return_to if return_to.is_valid() else close_collection
	var exit_caption := "Back" if return_to.is_valid() else ("Back to the venue" if game.state.get("awaiting_seat",false) else "Back to the table")
	var redraw := draw_event.bind(event,return_to)
	clear(overlay)
	conversation_stage(event.speaker)
	label_at(overlay, game.venue().name.to_upper() + " · " + event.speaker, Rect2(390, 95, 516, 25), 17, GOLD)
	label_at(overlay, event.title, Rect2(390, 130, 516, 39), 29)
	var body := story_column(Rect2(390, 189, 516, 106))
	var task_marks := {}
	if event.status == "pending" and Emphasis.QUEST_TIERS.has(event.type):
		task_marks[event.text] = Emphasis.QUEST_TIERS[event.type]
	story_paragraph(body, "", event.text if event.status == "pending" else Memory.event_recap(event.outcome,event.speaker),false,task_marks,event.speaker,event.status=="pending")
	if event.status == "pending":
		if VenueStories.QUESTS.has(event.type):
			Emphasis.paragraph(body,"First completion pays 8 credits + a card change",INK,{"pays 8 credits":Emphasis.credits(8),"a card change":2},16)
		var replies := dialogue_rows(Rect2(390, 336, 516, 134))
		var back_button := dialogue_reply(replies,exit_caption,back)
		back_button.set_meta("back_action",true)
		rival_hand_reply(replies,event.speaker,redraw)
		floor_investigation_replies(replies,event.speaker,redraw)
		if not return_to.is_valid() and event.get("rematch",false) and not game.match_in_progress():
			var topic := game.personal_conversation(event.speaker,true)
			if not topic.is_empty():
				dialogue_reply(replies,topic[0],talk_personally.bind(event.speaker,redraw,true))
		var appointment := game.table_encounter()
		if not game.match_in_progress() and appointment.get("status","") == "pending" and game.social_actor(appointment.actor) == event.speaker:
			dialogue_reply(replies,appointment.title,func():
				game.meet_table_visitor()
				draw_table_encounter())
		for choice in game.event_options(event):
			var option := dialogue_reply(replies, choice.label, func():
				if game.resolve_event(choice.id,event):
					save_state()
					if choice.id == "pass":
						back.call()
					else:
						redraw.call())
			option.disabled = not choice.enabled
	else:
		var collection := game.progress(game.state.color)
		label_at(overlay, "%d credits · %d standing · %d debt" % [collection.credits, collection.standing, collection.debt],
			Rect2(390, 330, 516, 25), 18, GOLD)
		var followups := dialogue_rows(Rect2(390,367,516,111))
		rumour_choice(followups,event.speaker,redraw)
		rival_hand_reply(followups,event.speaker,redraw)
		floor_investigation_replies(followups,event.speaker,redraw)
		case_replies(followups,game.backstories.ids.get(event.speaker,""),redraw)
		button(overlay,"BACK" if return_to.is_valid() else ("BACK TO VENUE" if game.state.get("awaiting_seat",false) else "BACK TO THE TABLE"),Rect2(390,493,516,41),back,true)

const CrateInvestigation = preload("res://scripts/cellar_investigation.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")

func floor_investigation_replies(rows: VBoxContainer, actor: String, back: Callable) -> void:
	if not LocalInvestigations.on_floor(game): return
	local_case_replies(rows,actor,back)
	wash_ticket_reply(rows,actor,back)
	ringside_reply(rows,actor,back)
	crate_investigation_reply(rows,actor,back)
	disputed_sweep_reply(rows,actor,back)
	clock_case_reply(rows,actor,back)

func local_case_replies(rows: VBoxContainer, actor: String, back: Callable) -> void:
	if not LocalInvestigations.on_floor(game): return
	for topic in LocalInvestigations.topics(game,actor,game.venue().id):
		var choice := dialogue_reply(rows,topic.caption,open_local_case_topic.bind(topic,actor,back))
		if topic.action != "after" and not topic.get("declined",false):
			QuestIndicators.quest(choice,{"symbol":"?" if topic.action == "report" else "!","colour":QuestIndicators.OPTIONAL,"tip":LocalInvestigations.definitions()[topic.id].title})

func open_local_case_topic(topic: Dictionary, actor: String, back: Callable) -> void:
	match topic.action:
		"offer":
			var opening := LocalInvestigations.exchange(game,topic.id,"hear_offer",actor)
			if opening.is_empty():
				focus_dialogue([{"text":"The request could not be saved. Open the conversation to try again."}],"BACK",back)
				return
			var options := cellar_story(actor,opening,back)
			var case: Dictionary = LocalInvestigations.definitions()[topic.id]
			dialogue_reply(options,case.get("accept","I’ll look into it."),answer_local_case.bind(topic,actor,back))
			dialogue_reply(options,case.get("refuse","I can’t take this on."),func():
				if not LocalInvestigations.exchange(game,topic.id,"decline_offer",actor).is_empty(): back.call()
				else: focus_dialogue([{"text":"Your answer could not be saved. You can try again."}],"BACK",back))
		"report":
			report_local_case(topic.id,actor,[],back)
		_:
			answer_local_case(topic,actor,back)

func answer_local_case(topic: Dictionary, actor: String, back: Callable) -> void:
	var text := LocalInvestigations.exchange(game,topic.id,topic.action,actor)
	if not text.is_empty() and topic.action == "offer":
		var brief := LocalInvestigations.brief(game,topic.id)
		focus_dialogue([{"text":brief.title+" · "+brief.objective}],"BACK",back)
		return
	if text.is_empty(): text = "This account could not be recorded. Return to the conversation to try again."
	focus_dialogue([{"speaker":actor,"text":text}],"BACK",back)

func look_at_local_records(entries: Array) -> void:
	if locked or is_instance_valid(overlay) or not LocalInvestigations.on_floor(game): return
	story_overlay()
	var choices := cellar_story("","The clerk left these papers beside the service hatch.",close_collection)
	for entry in entries:
		dialogue_reply(choices,entry.caption,read_local_case_file.bind(entry))

func read_local_case_file(topic: Dictionary) -> void:
	if locked or not LocalInvestigations.on_floor(game): return
	var text := LocalInvestigations.exchange(game,topic.id,topic.action)
	if text.is_empty(): text = "The copy could not be recorded. The papers are still here."
	if not is_instance_valid(overlay): story_overlay()
	focus_dialogue([{"text":text}],"BACK TO VENUE",close_collection)

func report_local_case(id: String, actor: String, answers: Array, back: Callable) -> void:
	if not LocalInvestigations.topics(game,actor,game.venue().id).any(func(entry): return entry.id == id and entry.action == "report"):
		back.call()
		return
	var case: Dictionary = LocalInvestigations.definitions()[id]
	var index := answers.size()
	if index < case.findings.size():
		var question: Array = case.findings[index]
		var choices := cellar_story(actor,question[0],back)
		for answer in question[1].size():
			dialogue_reply(choices,question[1][answer],report_local_case.bind(id,actor,answers+[answer],back))
		return
	var summary := PackedStringArray()
	for i in answers.size(): summary.append(case.findings[i][1][answers[i]])
	var closing: String = case.closing if actor == case.owner[0] or case.get("conversation_only",false) else "I can record your account and pass it on. Tell me who else should see it."
	var prompt := closing if summary.is_empty() else "Your account\n"+" ".join(summary)+"\n\n"+closing
	var options := cellar_story(actor,prompt,back)
	for branch: Dictionary in LocalInvestigations.filing_choices(game,case):
		var decision := dialogue_reply(options,branch.caption,func():
			var text := LocalInvestigations.submit(game,id,actor,answers,branch.key)
			if text.is_empty(): text = "Your account could not be saved. Nothing was filed."
			focus_dialogue([{"text":text}],"BACK",back))
		if branch.get("critical",true): QuestIndicators.decision(decision)

func inspect_shift_records() -> void:
	if locked or is_instance_valid(overlay) or not ClockCase.records_available(game): return
	var copy := ClockCase.collect_records(game)
	story_overlay()
	focus_dialogue([{"text":"\n\n".join(copy) if not copy.is_empty() else "The inspection could not be recorded. The vouchers are still at the hatch."}],"BACK TO VENUE",close_collection)

func clock_case_reply(rows: VBoxContainer, actor: String, back: Callable) -> void:
	var topic := ClockCase.next_topic(game,actor)
	if topic.is_empty(): return
	var reply := dialogue_reply(rows,topic,func():
		var line := ClockCase.ask(game,actor)
		focus_dialogue([{"speaker":actor,"text":line if not line.is_empty() else "The answer could not be recorded. Open the conversation to try again."}],"BACK",back))
	QuestIndicators.quest(reply,{"symbol":"!","colour":QuestIndicators.OPTIONAL,"tip":ClockCase.TITLE})
const Ringside = preload("res://scripts/ringside_investigation.gd")

func ringside_reply(rows: VBoxContainer, actor: String, back: Callable) -> void:
	var topic := Ringside.prompt(game,actor)
	if topic.is_empty(): return
	dialogue_reply(rows,topic[1],func():
		if topic[0] == "opening":
			var options := cellar_story(actor,Ringside.OPENING,back)
			dialogue_reply(options,"I’ll ask Ivy what she saw.",ringside_exchange.bind(actor,"opening",back))
		elif topic[0] == "report":
			ringside_report([],back)
		else:
			ringside_exchange(actor,topic[0],back))

func ringside_exchange(actor: String, step: String, back: Callable) -> void:
	var result := Ringside.exchange(game,actor,step)
	if result.is_empty(): result = "The account could not be saved. Reopen the conversation to try again."
	focus_dialogue([{"speaker":actor,"text":result}],"BACK",back)

func ringside_report(answers: Array, back: Callable) -> void:
	var step := answers.size()
	if step < Ringside.QUESTIONS.size():
		var question: Array = Ringside.QUESTIONS[step]
		var rows := cellar_story(Ringside.IDA,question[0],back)
		for finding: Array in question[1]:
			dialogue_reply(rows,finding[1],ringside_report.bind(answers + [finding[0]],back))
		return
	var rows := cellar_story(Ringside.IDA,"Here's what I heard you say. “"+Ringside.account(answers)+"” Do you want me to put it in front of the board? Once we file it, the promoter will get a copy.",back)
	for choice in Ringside.FILE_OPTIONS.size():
		var decision := dialogue_reply(rows,Ringside.FILE_OPTIONS[choice],func():
			var result := Ringside.submit(game,answers,choice)
			if result.is_empty(): result = "The account could not be saved. Reopen the conversation to try again."
			else:
				var reward: int = Ringside.record(game).reward
				if reward > 0: result += " You receive %d credits for supported findings." % reward
			focus_dialogue([{"text":result}],"BACK",back))
		QuestIndicators.decision(decision)

func wash_ticket_reply(rows: VBoxContainer, actor: String, back: Callable) -> void:
	var topic := WashTicket.prompt(game,actor)
	if topic.is_empty(): return
	dialogue_reply(rows,topic[1],wash_ticket_conversation.bind(actor,topic[0],back))

func wash_ticket_conversation(actor: String, topic: String, back: Callable) -> void:
	match topic:
		"opening":
			var replies := cellar_story(actor,WashTicket.OPENING,back)
			dialogue_reply(replies,"I’ll ask Roy about the delivery.",wash_ticket_exchange.bind(actor,"opening",back))
		"report":
			var replies := cellar_story(actor,"Did the Palace send them that colour or did something happen on the way down?",back)
			for finding: String in WashTicket.FINDINGS:
				dialogue_reply(replies,WashTicket.FINDINGS[finding],wash_ticket_disposition.bind(finding,back))
		_:
			wash_ticket_exchange(actor,topic,back)

func wash_ticket_exchange(actor: String, action: String, back: Callable) -> void:
	var answer := WashTicket.exchange(game,actor,action)
	if answer.is_empty(): answer = "The account could not be saved. Reopen the conversation to try again."
	focus_dialogue([{"speaker":actor,"text":answer}],"BACK",back)

func wash_ticket_disposition(finding: String, back: Callable) -> void:
	var replies := cellar_story(WashTicket.OWNER,"What do you want me to put in front of the board? Once I sign, the Palace will have a copy.",back)
	for disposition: String in WashTicket.DISPOSITIONS:
		var pick := dialogue_reply(replies,WashTicket.DISPOSITIONS[disposition],func():
			var result := WashTicket.submit(game,finding,disposition)
			if result.is_empty(): result = "The account could not be saved. Reopen the conversation to try again."
			focus_dialogue([{"text":result}],"BACK",back))
		QuestIndicators.decision(pick)

func crate_investigation_reply(rows: VBoxContainer, actor: String, back: Callable) -> void:
	var subject := CrateInvestigation.prompt(game,actor)
	if subject.is_empty(): return
	var reply := dialogue_reply(rows,subject.question,crate_investigation_open.bind(actor,subject.id,back))
	reply.set_meta("investigation_topic",subject.id)

func crate_investigation_open(actor: String, topic_id: String, back: Callable) -> void:
	match topic_id:
		"opening":
			var choices := cellar_story(actor,CrateInvestigation.OPENING,back)
			dialogue_reply(choices,"I’ll ask Ida what she saw.",crate_investigation_speak.bind(actor,topic_id,back))
			dialogue_reply(choices,"I can’t look into it tonight.",back)
		"report":
			crate_investigation_report([],back)
		_:
			crate_investigation_speak(actor,topic_id,back)

func crate_investigation_speak(actor: String, action: String, back: Callable) -> void:
	var answer := CrateInvestigation.exchange(game,actor,action)
	if answer.is_empty(): answer = "Your account could not be saved. Reopen the conversation to try again."
	focus_dialogue([{"speaker":actor,"text":answer}],"BACK",back)

func disputed_sweep_reply(rows: VBoxContainer, actor: String, back: Callable) -> void:
	if actor != "The purser" or not game.NightMail.inquiry_active(game) or not game.NightMail.at_bar(game): return
	var job := game.NightMail.book(game)
	if job.has("choice"): return
	if not job.has("scorer_statement"):
		dialogue_reply(rows,"What did the scorer see on Mae’s last hand?",record_disputed_sweep_account.bind(false,back))
		return
	if not job.has("scorer_amendment"):
		dialogue_reply(rows,"Leo says the tray hid a king when the scorer called it clear.",record_disputed_sweep_account.bind(true,back))
	dialogue_reply(rows,"Give the purser your account of the hand.",disputed_sweep_report.bind([],back))

func record_disputed_sweep_account(amend: bool, back: Callable) -> void:
	var line := game.NightMail.take_scorer_account(game,amend)
	if line.is_empty(): line = "I couldn’t enter the account. Come back and ask again."
	focus_dialogue([{"speaker":"The purser","text":line}],"BACK",back)

func disputed_sweep_report(findings: Array, back: Callable) -> void:
	var actor := "The purser"
	var step := findings.size()
	var questions: Array = game.NightMail.FINDINGS
	if step < questions.size():
		var question: Array = questions[step]
		var replies := cellar_story(actor,question[0],back)
		for index in question[1].size():
			dialogue_reply(replies,question[1][index],disputed_sweep_report.bind(findings+[index],back))
		return
	var replies := cellar_story(actor,"I can read your account to the passengers, keep it in the sealed returns, or leave the published result alone. Which do you want?",back)
	for choice: String in game.NightMail.ACTIONS:
		var decision := dialogue_reply(replies,game.NightMail.ACTIONS[choice],finish_disputed_sweep_report.bind(findings,choice,back))
		QuestIndicators.decision(decision)

func finish_disputed_sweep_report(findings: Array, choice: String, back: Callable) -> void:
	var line := "The account could not be saved. You can try again."
	if game.NightMail.file_findings(game,findings,choice):
		var bonus: int = game.NightMail.book(game).factual_bonus
		line = game.NightMail.filed_result(game)
		if bonus > 0: line += " The clerk paid %d credits for the findings you could support." % bonus
	focus_dialogue([{"speaker":"The purser","text":line}],"BACK",back)

func crate_investigation_report(findings: Array, back: Callable) -> void:
	var actor := CrateInvestigation.GIVER
	var step := findings.size()
	var questions: Array = CrateInvestigation.QUESTIONS
	if step < questions.size():
		var question: Array = questions[step]
		var choices := cellar_story(actor,question[0],back)
		for index in question[1].size():
			dialogue_reply(choices,question[1][index],crate_investigation_report.bind(findings + [index],back))
		return
	var choices := cellar_story(actor,"Now you’ve told me what you think happened. Do you want me to take it to the yard committee, keep to the cashier’s book or leave the account with me?",back)
	for disposition: String in CrateInvestigation.DISPOSITIONS:
		var decision := dialogue_reply(choices,CrateInvestigation.DISPOSITIONS[disposition][0],func():
			var answer := CrateInvestigation.submit(game,findings,disposition)
			if answer.is_empty(): answer = "Your account could not be saved. Reopen the conversation to try again."
			focus_dialogue([{"speaker":actor,"text":answer}],"BACK",back))
		QuestIndicators.decision(decision)

func case_replies(rows: VBoxContainer, id: String, back: Callable) -> void:
	if id == "milo" and CrateInvestigation.replaces_old_case(game): return
	if id == "edwin" and game.Ninth.active(game) and not ClockCase.preserves_old_case(game): return
	if not game.statements.available(game,id): return
	if game.statements.Reckonings.scene(game,id) != "":
		dialogue_reply(rows,"Hear what happened afterwards",open_witness_statements.bind(game.statements.cases[id].district,back,id))
		return
	var scene := game.statements.next_scene(game,id)
	var district: int = game.statements.cases[id].district
	if scene.has("wait") and game.statements.has_lead(game,id):
		dialogue_reply(rows,"Check on "+str(game.statements.cases[id].title),open_witness_statements.bind(district,back,id)).tooltip_text = scene.lead
		return
	if not scene.has("options"): return
	var first_contact: bool = game.statements.record(game,id).get("history",[]).is_empty()
	var subject: String = game.statements.cases[id].title
	dialogue_reply(rows,("Hear what happened · " if first_contact else "Discuss ")+subject,open_witness_statements.bind(district,back,id))
	if first_contact: return
	for answer in scene.options:
		if answer.id != "compare" or scene.critical: continue
		var ask := dialogue_reply(rows,"Forbidden knowledge · "+str(answer.line),func():
			if game.statements.resolve(game,id,scene.id,"compare"):
				open_witness_statements(district,back,id))
		preload("res://scripts/statement_panel.gd").style_reply(ask,"Forbidden knowledge")
		break

func rival_profile(id: String, speaker: String) -> void:
	if game.statements.Reckonings.scene(game,id) != "":
		open_witness_statements(game.statements.cases[id].district,close_collection,id)
		return
	if not game.statements.trade_source(game,id).is_empty():
		open_npc_profile(id,close_collection,"ASK ABOUT THE CASE",open_witness_statements.bind(game.statements.cases[id].district,close_collection,id))
		return
	var entry := ScoreStudy.next_offer(game)
	if not entry.is_empty() and entry.speaker == speaker:
		open_npc_profile(id,close_collection,"Ask about the hand",study_invitation.bind(entry,speaker,close_collection))
		return
	open_npc_profile(id, close_collection)

func preparation_reply(rows: VBoxContainer, actor: String, back: Callable) -> void:
	var offer := game.Ninth.preparation_visit(game,actor)
	if offer.is_empty(): return
	dialogue_reply(rows,offer[3],func():
		if game.Ninth.agree_preparation_visit(game,actor):
			focus_dialogue([{"speaker":actor,"text":offer[4]}],"BACK",back)
		else: back.call())

func rumour_choice(rows: VBoxContainer, actor: String, back: Callable) -> void:
	if Rumours.available(game,actor):
		Rumours.decorate(dialogue_reply(rows,Rumours.CAPTION,show_rumour.bind(actor,back)),game,actor)

func show_rumour(actor: String, back: Callable, supplied := {}) -> void:
	clear(overlay)
	conversation_stage(actor)
	label_at(overlay,actor,Rect2(390,92,508,44),27,actor_accent(actor))
	var rows := story_column(Rect2(390,156,508,260))
	var reply := Rumours.ask(game,actor) if supplied.is_empty() else supplied
	Rumours.show_reply(rows,game,reply,INK)
	var responses := Rumours.responses(game,actor,reply)
	for choice: String in responses:
		dialogue_reply(rows,responses[choice],func(): show_rumour(actor,back,Rumours.respond(game,actor,reply,choice)))
	overlay.set_meta("rumour_back",back)
	button(overlay,"BACK TO CONVERSATION",Rect2(608,484,284,38),func():
		overlay.remove_meta("rumour_back")
		back.call(),true).grab_focus()

func case_contact(actor: String, recap: String, back: Callable) -> void:
	var resume := case_contact.bind(actor,recap,back)
	focus_dialogue([{"speaker":actor,"text":recap}],"BACK TO INTERVIEWS",back,0,false,false,resume)

func open_comments(speaker: String) -> void:
	if game.match_in_progress() or game.is_classic() or locked or is_instance_valid(overlay):
		return
	if not game.NightRoster.busy(game,speaker,game.venue().id).is_empty(): return
	if not game.state.players.slice(1).any(func(seat): return seat.name == speaker):
		return
	var id: String = game.backstories.ids.get(speaker, "")
	var has_profile := game.story_available() and game.personas.entries.has(id)
	story_overlay()
	if refuse_conversation(speaker,close_collection): return
	if TableReactions.relationship(game,speaker,false) == "distant":
		var line := game.Household.professional_line()
		if speaker == "Mara" and game.circuit_file().get("kitchen_promise") == "broken":
			line = game.kitchen_greeting(game.circuit_file())
			if not hear_table_line(speaker,line): line = "We can play cards. Cut when you’re ready."
		professional_comments(speaker,id,line,has_profile)
		return
	var advice := game.friendly_tip(speaker, false, true) if game.story_available() else ""

	var account: String = game.Harbour.rival_line(game,speaker)
	if account != "" and game.Harbour.local_title(game).get("heard","") != account:
		game.Harbour.local_title(game).heard = account
		save_state()
		focus_dialogue([{"speaker":speaker,"text":account}],"CONTINUE",func(): continue_comments(speaker,id,advice,has_profile))
	else: continue_comments(speaker,id,advice,has_profile)

func professional_comments(speaker: String, id: String, line: String, has_profile: bool) -> void:
	focus_dialogue([{"speaker":speaker,"text":line}], "VIEW PROFILE" if has_profile else "BACK TO TABLE",
		rival_profile.bind(id,speaker) if has_profile else close_collection,0,false,false,
		professional_comments.bind(speaker,id,line,has_profile))

func hear_table_line(speaker: String, line: String) -> bool:
	var by_speaker: Dictionary = game.apartment().get_or_add("passages_heard",{}).get_or_add(speaker,{})
	if by_speaker.has(line): return false
	by_speaker[line] = true
	save_state()
	return true

func continue_comments(speaker: String,id: String,advice: String,has_profile: bool) -> void:
	if not advice.is_empty(): save_state()
	var seat: Dictionary = game.state.players.filter(func(p): return p.name == speaker)[0]
	var hand: Dictionary = seat.get("recalled_hand",{})
	var memory := game.contact_greeting(speaker,game.venue().id,advice)
	var greeting: String = advice if advice!="" else seat.get("tell","Your move.")
	if not hand.is_empty():
		var mentions: Dictionary = game.apartment().get_or_add("remembered_hand_mentions",{})
		var mentioned: Dictionary = mentions.get_or_add(speaker,{})
		var key := JSON.stringify(hand).sha256_text()
		if not mentioned.has(key):
			mentioned[key] = true
			greeting = "I kept the score slip from that hand. We can look at it if you like."
			if not advice.is_empty(): greeting = advice + "\n\n" + greeting
			save_state()
	if not memory.is_empty(): greeting = memory + "\n\n" + greeting
	var replies := focus_dialogue([{"speaker":speaker, "text":greeting}],
		"VIEW PROFILE" if has_profile else "BACK TO TABLE", rival_profile.bind(id,speaker) if has_profile else close_collection,0,false,game.story_available(),
		continue_comments.bind(speaker,id,advice,has_profile))

	# Story and testimony screens have their own entry points; only idle table talk has this aside.
	if game.story_available() and game.statements.Reckonings.scene(game,id)=="" and not game.state.get("lantern_interrupted",false):
		personal_aside(replies,speaker,close_collection)
		blue_note_social_replies(replies,speaker,continue_comments.bind(speaker,id,advice,has_profile))

	var topic := game.personal_conversation(speaker)
	if not topic.is_empty():
		dialogue_reply(replies,topic[0],talk_personally.bind(speaker,continue_comments.bind(speaker,id,advice,has_profile)))

	if not hand.is_empty():
		var friendly := TableReactions.relationship(game,speaker,false) == "friend"
		dialogue_reply(replies,"REVIEW THE OLD HAND",review_rival_hand.bind(speaker,hand,friendly)).tooltip_text="Review the public cards from your previous game."

func review_rival_hand(speaker: String, hand: Dictionary, friendly: bool, back := Callable(), answer := "") -> void:
	clear(overlay)
	conversation_stage(speaker)
	label_at(overlay,"The old score slip",Rect2(390,88,508,42),26,GOLD)
	var column := story_column(Rect2(390,145,505,278))
	var other := Memory.practice_trail(hand) if friendly and not hand.human_took else {}
	if answer.is_empty():
		story_paragraph(column,speaker,Memory.recollection(hand),false,{},speaker,true)
		var taken := ", ".join(hand.taken.map(func(c): return Rules.spoken_label(c)))
		story_paragraph(column,"","Cards taken · " + taken)
	if not other.is_empty():
		if answer=="":
			story_paragraph(column,speaker,"Leave the other cards where they were. Suppose you held these two. Which would you trail to break that capture?",false,{},speaker,true)
			var options := [other,hand.face] if int(other.rank)%2==0 else [hand.face,other]
			for c in options:
				dialogue_reply(column,"Trail "+Rules.card_name(c),review_rival_hand.bind(speaker,hand,friendly,back,c.id))
		elif answer==other.id:
			story_paragraph(column,speaker,"Exactly. Leave %s there and my %s can’t pick up the same group. That’s worth counting before you trail." % [Rules.label(other),Rules.label(hand.card)],false,{},speaker,true)
		else:
			story_paragraph(column,speaker,"That’s the trail you made that night. Watch what happens to my capture if you change just that card.",false,{},speaker,true)
			dialogue_reply(column,"Try the hand again.",review_rival_hand.bind(speaker,hand,friendly,back))
	button(overlay,"BACK TO CONVERSATION" if back.is_valid() else "BACK TO TABLE",Rect2(625,487,264,37),back if back.is_valid() else close_collection).grab_focus()

func start_private_challenge() -> void:
	playing = {}
	selected.clear()
	take_side_seat()

func slot_label(slot: String) -> String:
	if slot.begins_with("joker-"): return "Joker"
	return Rules.RANKS[int(slot.substr(1))] + slot.left(1)

func open_boss_deck() -> void:
	if locked or is_instance_valid(overlay) or game.boss().is_empty():
		return
	story_overlay()
	var boss := game.boss()
	var kit: Dictionary = Bosses.KITS[boss.id]
	panel(overlay, Rect2(113, 85, 734, 434), DARK, GOLD, 2)
	character_sprite(overlay, boss.name, "portrait", Rect2(Vector2(755,145),CharacterSprites.PORTRAIT_SIZE))
	label_at(overlay, boss.name + " · " + kit.title, Rect2(136, 101, 592, 39), 28, GOLD)
	label_at(overlay, kit.plan, Rect2(138, 146, 688, 26), 19)
	var forecast := game.boss_forecast()
	label_at(overlay, "◆ %d exposed abilities · Up to +%d from those cards on the next capture."
		% [forecast.exposed, forecast.visible], Rect2(138, 176, 688, 22), 15)
	button(overlay, "CLOSE", Rect2(738, 106, 87, 31), close_collection)
	var row := 0
	for slot in game.boss_loadout():
		var print_data: Dictionary = game.boss_loadout()[slot]
		label_at(overlay, slot_label(slot) + " · " + print_data.name,
			Rect2(144, 209 + 37 * row, 672, 20), 16, GOLD)
		label_at(overlay, print_data.text, Rect2(144, 229 + 37 * row, 672, 16), 13)
		row += 1
	var deck := game.color(game.state.color)
	var prize: Dictionary = deck.variants[deck.boss_prizes[boss.id]]
	label_at(overlay, "DUEL PRIZE · " + slot_label(prize.slot) + " " + prize.name,
		Rect2(138, 440, 688, 26), 17, GOLD)
	var limit := " · +%d per capture cap" % forecast.limit if forecast.limit < 999 else ""
	var description := label_at(overlay, prize.text + "\nPressure room +%d%s" % [forecast.remaining, limit],
		Rect2(138, 466, 680, 42), 15)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size = Vector2(680, 42)

func open_visitors(visitor_id := "") -> void:
	var available := game.visitor_guests()
	if locked or game.match_in_progress() or is_instance_valid(overlay) or available.is_empty() or (not visitor_id.is_empty() and visitor_id not in available):
		return
	story_overlay()
	speak_with_visitor(available[0] if visitor_id.is_empty() else visitor_id)

func draw_visitors(id: String) -> void:
	var guest: Dictionary = game.visitors.npc(id)
	if refuse_conversation(guest.name,draw_staff.bind(false)): return
	clear(overlay)
	var visit := game.visitor_visit(id)
	var collection := game.progress(game.state.color)
	var offer := game.visitor_offer(id)
	var figure := conversation_stage(guest.name)
	label_at(overlay, game.venue().name + " · Visitors", Rect2(393, 74, 420, 32), 26, GOLD)
	button(overlay, "CLOSE", Rect2(822, 75, 87, 31), close_collection).grab_focus()
	var roster := game.visitor_guests()
	if roster.size() > 1:
		var picker := OptionButton.new()
		picker.position = Vector2(548,114)
		picker.size = Vector2(210,32)
		picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		picker.fit_to_longest_item = false
		for visitor in roster:
			picker.add_item(game.visitors.npc(visitor).name)
		picker.select(roster.find(id))
		picker.item_selected.connect(func(index): speak_with_visitor(roster[index]))
		picker.tooltip_text = "Choose a visitor to speak with."
		overlay.add_child(picker)
	var caption := "PROFILE · %d%%" % game.profile_completion(id)
	var profile_button := button(overlay, caption, Rect2(768, 114, 136, 32),
		func(): open_npc_profile(id, func(): draw_visitors(id)))
	profile_button.add_theme_font_size_override("font_size", 14)
	if figure:
		var target := portrait_target(figure, Rect2(Vector2.ZERO,figure.size), caption, func(): open_npc_profile(id, func(): draw_visitors(id)))
		target.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label_at(overlay, guest.name, Rect2(393, 154, 510, 34), 27)
	label_at(overlay, guest.job, Rect2(393, 189, 510, 23), 17, GOLD)
	
	var spoken: String = visit.get("last_spoken", visit.get("introduction", visit.get("reply", guest.dialogue[visit.line])))
	if game.Household.distant(game,guest.name):
		spoken=game.Household.professional_line()
		visit=visit.duplicate()
		visit.memory=""
		visit.erase("discovery")
	var replies := dialogue_rows(Rect2(393,221,510,269))
	crate_investigation_reply(replies,guest.name,draw_visitors.bind(id))
	if guest.name == "Osric Bell":
		var stake := game.CellarLife.bell_stake_reply(game)
		if not stake.is_empty():
			dialogue_reply(replies,"Ask Bell about your opening stake.",func():
				focus_dialogue([{"speaker":guest.name,"text":stake}],"BACK",draw_visitors.bind(id)))
	ringside_reply(replies,guest.name,draw_visitors.bind(id))
	local_case_replies(replies,guest.name,draw_visitors.bind(id))
	if game.statements.has_lead(game,id): case_replies(replies,id,draw_visitors.bind(id))
	story_paragraph(replies, guest.personality, "“" + spoken + "”" + ("\n\n" + visit.memory if not visit.memory.is_empty() else ""))
	if visit.has("discovery") and visit.get("discovery_spoken",false):
		story_paragraph(replies, "What they shared", visit.discovery)
	var more_to_say: bool = not remaining_visitor_topics(id, visit).is_empty() or (visit.has("discovery") and not visit.get("discovery_spoken",false)) or (not visit.get("heard_strategy", false) and game.can_share_strategy(id, true))
	var outcome: String = offer.text if visit.status == "open" else sentence(visit.outcome)
	if offer.conversation: outcome = "Here to talk." if more_to_say else "You’ve caught up for now."
	if not outcome.is_empty():
		var marks := {}
		if guest.offer == "quest" and visit.status == "open":
			var tier: int = Emphasis.QUEST_TIERS[guest.trait]
			var origin := game.backstories.origin(game.profile)
			tier += int(guest.trait == origin.get("hard","")) - int(guest.trait == origin.get("easy",""))
			marks[VenueStories.QUESTS[guest.trait]] = clampi(tier,0,5)
			marks[guest.item] = 3
			marks["6 credits"] = Emphasis.credits(6)
			marks["a card change"] = 2
			marks["Drinks voucher"] = 3
		story_paragraph(replies, "", outcome,false,marks)
	if game.statements.Reckonings.scene(game,id)=="": personal_aside(replies,guest.name,draw_visitors.bind(id))
	challenge_reply(replies,guest.name)
	var topic := [] if game.match_in_progress() else game.personal_conversation(guest.name,true)
	if not topic.is_empty():
		dialogue_reply(replies,topic[0],talk_personally.bind(guest.name,draw_visitors.bind(id),true))
	rumour_choice(replies,guest.name,draw_visitors.bind(id))
	story_paragraph(replies,"","%d credits · %d debt · %d visitor keepsakes" % [
		collection.credits, collection.debt, collection.visitors.items.size()])
	if more_to_say and not game.Household.distant(game,guest.name):
		button(overlay, "KEEP TALKING", Rect2(380,495,140,36), speak_with_visitor.bind(id))
	if offer.conversation:
		return
	if visit.status == "open":
		var declined: bool = visit.get("commission_declined",false)
		var pass_button := button(overlay, "PASS", Rect2(528,495,68,36), func():
			if not game.talk_to_visitor(id, false): return
			visit.erase("introduction")
			save_state()
			speak_with_visitor(id))
		pass_button.disabled = declined
		var accept := button(overlay, "I’VE RECONSIDERED" if declined else guest.action, Rect2(603,495,315,36), func():
			if not game.talk_to_visitor(id, true):
				return
			save_state()
			if game.is_guest_duel():
				playing = {}
				selected.clear()
				focus_dialogue([{"speaker": guest.name, "text": guest.accept_line}], "START DUEL",
					take_side_seat)
			else:
				visit.erase("introduction")
				speak_with_visitor(id), true)
		accept.add_theme_font_size_override("font_size",14)
		accept.disabled = not offer.enabled
		accept.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		button(overlay, "VIEW KEEPSAKES", Rect2(615, 495, 229, 36), func(): draw_keepsakes(id))

func open_npc_profile(id: String, back: Callable, action_caption := "", extra: Callable = Callable()) -> void:
	if not is_instance_valid(overlay):
		story_overlay()
	clear(overlay)
	game.backstories.mark_read(game.profile, id)
	save_state()
	collection_view = LootView.new()
	overlay.add_child(collection_view)
	collection_view.setup(game, generated_art, {"reduced": reduced_motion(), "sound": effects_on}, func():
		collection_view = null
		back.call())
	collection_view.profile_action = func():
		collection_view = null
		extra.call()
	if not extra.is_valid():
		collection_view.profile_action = Callable()
	collection_view.profile_action_label = action_caption
	collection_view.show_profiles(id, true)

func open_tracked_thread(key: String) -> void:
	if locked or is_instance_valid(overlay): return
	story_overlay()
	draw_campaign_journal(close_tracked_thread,key)

func close_tracked_thread() -> void:
	close_collection()
	var tracker := board.get_node_or_null("TrackedObjective")
	var tracked := tracker.title as Button if tracker else null
	if tracked and tracked.is_visible_in_tree() and not tracked.disabled: tracked.grab_focus()

func draw_campaign_journal(back: Callable, thread_key := "") -> void:
	clear(overlay)
	var book := preload("res://scripts/campaign_journal.gd").new()
	overlay.add_child(book)
	var reopen := draw_campaign_journal.bind(back)
	book.open_request = open_log_request
	book.setup(game,back,draw_story_journal.bind("player",reopen),Callable(),thread_key)

func draw_story_journal(id: String, back: Callable) -> void:
	clear(overlay)
	var stories := game.backstories
	var journal := stories.journal(game.profile)
	if stories.unread(game.profile, id):
		stories.mark_read(game.profile, id)
		save_state()
	panel(overlay, Rect2(91, 54, 778, 493), DARK, GOLD, 2)
	label_at(overlay, "STORY JOURNAL", Rect2(114, 64, 483, 36), 26, GOLD)
	label_at(overlay, "New meetings reveal more. Trust can bring some stories forward.", Rect2(116, 99, 605, 20), 14, INK)
	button(overlay, "BACK", Rect2(749, 74, 94, 30), back)
	var index := story_column(Rect2(115, 126, 216, 395))
	story_entry_button(index, "YOUR STORY", "player", id, back)
	for known in stories.content.cast:
		if journal.cast.has(known):
			var name: String = stories.content.cast[known].name
			story_entry_button(index, name + (" · NEW" if stories.unread(game.profile, known) else ""), known, id, back)

	var profile_name: String = game.persona_name()
	var entry: Dictionary = stories.content.cast.get(id, {})
	var title: String = profile_name if id == "player" else entry.get("name", "")
	label_at(overlay, title, Rect2(357, 122, 392, 42), 25, INK)
	if id != "player":
		character_sprite(overlay, title, "portrait", Rect2(Vector2(789,118),CharacterSprites.PORTRAIT_SIZE))
	var entries := story_column(Rect2(358, 180, 481, 340))
	if id == "player":
		story_paragraph(entries, "The night ledger", game.story_stakes())
		if game.Asylum.barred(game): story_paragraph(entries,"The returned key","Still Kindred. You live in the harbour flat. The Voermans have closed their doors to you.")
		elif game.Asylum.partner(game):
			story_paragraph(entries,"The third key","Kindred. "+str(game.guests.cast[game.Asylum.book(game).sire].name)+" embraced you. You own an equal share of the Asylum and live upstairs.")
		if game.circuit_file().has("nell_qualifier"):
			story_paragraph(entries, "Nell’s ticket", Narrative.NELL_RESULTS[game.circuit_file().nell_qualifier])
		if game.statements.cases.has(game.circuit_file().get("courier","")):
			story_paragraph(entries, "Exhibit you agreed to carry", game.case_lead())
		var stake: Dictionary = game.circuit_file().get("first_stake", {})
		if not stake.is_empty():
			var terms: Dictionary = Narrative.ENTRY_TERMS[stake.backer]
			story_paragraph(entries, "First purse · " + ("settled" if stake.paid else "outstanding"), terms.receipt)
		var record := game.inquiry()
		for milestone in Narrative.CHAPTER_ENDINGS:
			if record.has(str(milestone)):
				var choice: Array = Narrative.DECISIONS[milestone][record[str(milestone)]]
				story_paragraph(entries, choice[0], choice[1])
				if milestone == 4 and not stake.is_empty():
					story_paragraph(entries, "The Bellwether postmark", Narrative.EARLY_INVITATION)
		if record.has("12"):
			story_paragraph(entries, "At the Copper Cellar", game.settlement_epilogue())
		if not game.persona_id().is_empty():
			var persona_profile := Button.new()
			persona_profile.text = "VIEW CHARACTER PROFILE"
			persona_profile.custom_minimum_size.y = 41
			persona_profile.pressed.connect(func(): open_npc_profile(game.persona_id(), func(): draw_story_journal("player", back)))
			entries.add_child(persona_profile)
			return
		var origin: String = journal.origin
		if origin.is_empty():
			story_paragraph(entries, "Choose what brought you here", "Choose once for this career. More entries follow as you clear chapters.")
			for choice in stories.content.origins:
				var option := Button.new()
				option.text = stories.content.origins[choice].name + " · " + stories.content.origins[choice].job
				option.tooltip_text = stories.description(stories.content.origins[choice])
				option.custom_minimum_size.y = 37
				option.pressed.connect(func():
					if stories.choose_origin(game.profile, choice):
						game.attach_rivals()
						save_state()
						draw_story_journal("player", back))
				entries.add_child(option)
			return
		var origin_data: Dictionary = stories.content.origins[origin]
		if game.Ninth.active(game):
			story_paragraph(entries,"My reason for playing",game.Ninth.origin_profile(origin,origin_data))
		else:
			for i in range(stories.player_chapters(game.profile)):
				story_paragraph(entries, stories.PLAYER_LABELS[i], origin_data.beats[i])
	else:
		var reveals := stories.heard(game.profile, id)
		var biography := game.biography_lines(id)
		for i in range(reveals.size()):
			story_paragraph(entries, stories.LABELS[i] + " · " + reveals[i].venue, "“" + biography[i] + "”")

func dialogue_rows(area: Rect2) -> VBoxContainer:
	var rows := story_column(area)
	rows.add_theme_constant_override("separation", 3)
	return rows

func dialogue_reply(rows: VBoxContainer, caption: String, callback: Callable) -> Button:
	var reply := button(rows, caption, Rect2(), callback)
	reply.alignment = HORIZONTAL_ALIGNMENT_LEFT
	reply.custom_minimum_size.y = 28
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	reply.add_theme_font_size_override("font_size", FrontSettings.reading_size(16))
	reply.tooltip_text = caption
	var marks := Emphasis.phrases(caption)
	if not marks.is_empty():
		var tint: Color = Emphasis.PALETTE[marks.values().max()]
		reply.add_theme_color_override("font_color",tint)
		reply.add_theme_color_override("font_hover_color",tint.lightened(.14))
	return reply

func story_column(area: Rect2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	overlay.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 9)
	scroll.add_child(rows)
	return rows

func story_entry_button(rows: VBoxContainer, caption: String, id: String, current: String, back: Callable) -> void:
	var item := Button.new()
	item.text = caption
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y = 34
	item.disabled = id == current
	item.pressed.connect(func(): draw_story_journal(id, back))
	rows.add_child(item)

func critical_badge(at: Vector2) -> void:
	var badge := CriticalDecision.new()
	overlay.add_child(badge)
	badge.position = at

func story_paragraph(rows: VBoxContainer, heading: String, prose: String, critical := false, tiers := {}, voice := "", direct := false, voices := []) -> void:
	heading = game.Ninth.display(game,heading)
	prose = game.Ninth.display(game,prose)
	var box := overlay.get_node_or_null("DialogueBox") if is_instance_valid(overlay) else null
	if box and not box.has_meta("archived") and not box.has_meta("greeted") and not prose.is_empty():
		box.set_meta("greeted",true)
		var actor: String = box.get_meta("speaker","")
		var greeting: String = box.get_meta("measured_greeting") if box.has_meta("measured_greeting") else game.opening_greeting(actor,prose,box.get_meta("first_words",""))
		if greeting != "":
			Emphasis.paragraph(rows,greeting,INK,{},18,Emphasis.Speech.ranges(greeting,actor,true),game)
	if not heading.is_empty():
		var caption := Label.new()
		caption.text = heading
		caption.add_theme_font_size_override("font_size", 15)
		caption.add_theme_color_override("font_color", Emphasis.Speech.label_colour(heading,GOLD,game))
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if critical:
			var header := HBoxContainer.new()
			rows.add_child(header)
			header.add_child(CriticalDecision.new())
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			header.add_child(caption)
		else:
			rows.add_child(caption)
	if prose.is_empty(): return
	var marks := Emphasis.phrases(prose,tiers)
	if voice=="" and Emphasis.Speech.cast.has(heading):
		voice=heading
	elif voice=="" and is_instance_valid(overlay) and overlay.has_node("DialogueBox"):
		voice=overlay.get_node("DialogueBox").get_meta("speaker","")
	var spans:=Emphasis.Speech.ranges(prose,voice,direct,voices)
	if not marks.is_empty() or not spans.is_empty() or not Emphasis.ItemNames.mentions(prose).is_empty():
		Emphasis.paragraph(rows,prose,INK,marks,18,spans,game)
		return
	var line := Label.new()
	line.text = prose
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", FrontSettings.reading_size(18))
	line.add_theme_color_override("font_color", INK)
	rows.add_child(line)

func draw_keepsakes(return_to: String) -> void:
	clear(overlay)
	panel(overlay, Rect2(175, 94, 610, 407), DARK, GOLD, 2)
	label_at(overlay, "VISITOR KEEPSAKES", Rect2(197, 119, 417, 37), 26, GOLD)
	button(overlay, "BACK", Rect2(674, 120, 87, 35), func(): draw_visitors(return_to))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(197, 172)
	scroll.size = Vector2(560, 302)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var items: Dictionary = game.progress(game.state.color).visitors.items
	var fan_gifts := {}
	if game.Following.enabled(game):
		if game.SailLoft.book(game).has("gift"):
			fan_gifts[game.SailLoft.GIFT] = game.SailLoft.gift_tip(game)
		for who in game.Following.Supporters.FANS:
			var fan: Dictionary = game.Following.Supporters.record(game,who)
			if fan.has("gift"): fan_gifts[who+" · "+str(fan.gift)] = game.Following.Supporters.gift_tooltip(game,who,fan.gift)
	for gift in fan_gifts:
		var keepsake := Label.new()
		keepsake.text = gift
		keepsake.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(keepsake)
		Loot.hover(keepsake,fan_gifts[gift])
	if items.is_empty() and fan_gifts.is_empty():
		var empty := Label.new()
		empty.text = "No keepsakes yet."
		list.add_child(empty)
	for item in items:
		var matching := game.visitors.catalog.filter(func(guest): return guest.item == item)
		var key := "memento_" + str(matching[0].id) if not matching.is_empty() else ""
		object_row(list,key,"%s ×%d" % [item,items[item]],game.visitors.keepsake_tooltip(item,items[item]))

func object_row(parent: VBoxContainer, key: String, description: String, tip: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	Loot.hover(row,tip)
	var icon := TextureRect.new()
	icon.texture = Loot.texture(generated_art, key)
	icon.custom_minimum_size = Vector2(47, 47)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	Loot.hover(icon,tip)
	var words := Label.new()
	words.text = description
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(words)
	Loot.hover(words,tip)

func sentence(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

func open_table_encounter() -> void:
	if locked or is_instance_valid(overlay) or game.table_encounter().is_empty():
		return
	var event := game.table_encounter()
	var actor := game.social_actor(event.actor)
	var clash := game.NightRoster.conflict(game,actor,game.venue().id)
	if not clash.is_empty():
		story_overlay()
		focus_dialogue([{"speaker":game.staff.crew(game).bar,"text":clash}],"BACK TO TABLE",close_collection)
		return
	game.NightRoster.see(game,actor,game.venue().id)
	game.meet_table_visitor()
	save_state()
	story_overlay()
	var speech: String = event.get("introduction", "") + event.body
	focus_dialogue([{"speaker": game.social_actor(event.actor), "text": speech}],
		"VIEW CHOICES", draw_table_encounter,0,event.status == "pending")

func draw_table_encounter() -> void:
	clear(overlay)
	var event := game.table_encounter()
	var name := game.social_actor(event.actor)
	conversation_stage(name)
	label_at(overlay, name + " · Table visitor", Rect2(390, 95, 410, 25), 16, GOLD)
	label_at(overlay, event.title, Rect2(390, 132, 520, 42), 28)
	if event.status != "pending": button(overlay, "CLOSE", Rect2(823, 91, 85, 32), close_collection)
	var copy: String = event.get("introduction", "") + event.body if event.status == "pending" else event.outcome
	if event.get("lost", 0) > 0 and event.status == "pending":
		copy += " Missing: %d credits." % event.lost
	if event.status == "pending":
		if event.kind == "market" and not game.offer_card().is_empty():
			copy += " Offered: " + game.print_label(game.offer_card()) + "."
		elif event.kind == "buyer":
			var spare := game.trade_card()
			if not spare.is_empty():
				copy += " Wanted: " + game.print_label(spare) + "."
	story_paragraph(story_column(Rect2(390, 188, 515, 106)), "", copy)
	var money: Dictionary = game.progress(game.state.color)
	label_at(overlay, "%d credits · %d items in satchel" % [money.credits, game.social_log().satchel.size()],
		Rect2(390, 300, 515, 24), 15, GOLD)
	var replies := dialogue_rows(Rect2(390, 333, 515, 139))
	floor_investigation_replies(replies,name,draw_table_encounter)
	if not game.match_in_progress():
		var topic := game.personal_conversation(name,true)
		if topic.size() == 4 and topic[3] is String and topic[3] == "side_talk":
			dialogue_reply(replies,topic[0],talk_personally.bind(name,draw_table_encounter,true))
	for option in game.encounter_choices():
		var choice := dialogue_reply(replies, option.label, func():
			if game.resolve_table_encounter(option.id):
				save_state()
				draw_table_encounter())
		choice.disabled = not option.enabled
	if event.status == "pending":
		replies.add_to_group(&"dialogue_requires_answer")
		return
	rumour_choice(replies,name,draw_table_encounter)
	case_replies(replies,event.actor,draw_table_encounter)
	button(overlay, "JOURNAL", Rect2(757, 495, 149, 36), func(): draw_social_log(draw_table_encounter))

func draw_table_journal(seated: bool) -> void:
	var caption := preload("res://scripts/campaign_journal.gd").badge(game)
	var area := Rect2(20,FOOTER_Y,146,FOOTER_HEIGHT)
	if seated:
		area = Rect2(154 if game.state.result.is_empty() else SIDE_ACTION_INSET,PLAY_ACTION_Y,SIDE_ACTION_WIDTH,PLAY_ACTION_HEIGHT)
	var book := button(board,caption,area,open_social_log,caption != "JOURNAL")
	book.add_theme_font_size_override("font_size",14)
	book.disabled = seated and locked
	book.tooltip_text = "Open your Journal. The number counts new or updated threads."

func open_social_log() -> void:
	if locked or is_instance_valid(overlay) or not game.story_available():
		return
	story_overlay()
	draw_social_log(close_collection)

func open_log_request(entry: Dictionary) -> void:
	if entry.kind in ["marnie","leon","mae"]:
		overlay.set_meta("local_request_from_log",true)
	match entry.kind:
		"venue": draw_event(entry.record)
		"visitor":
			game.meet_table_visitor()
			save_state()
			draw_table_encounter()
		"commission": speak_with_visitor(entry.id)
		"marnie": draw_boiler_pass()
		"leon": draw_blue_note()
		"mae": draw_disputed_capture(false)

func draw_social_log(back: Callable) -> void:
	var first_open := not game.circuit_file().has("journal_view")
	draw_campaign_journal(back)
	if first_open: overlay.get_node("CampaignJournal").show_section("Threads")

func draw_drink_tray() -> void:
	if not game.drinks_enabled(): return
	var service := game.drink_state()
	var match_id: int = service.get("id", -1)
	if seen_drink_match != match_id:
		seen_drink_match = match_id
		seen_drink_arrivals = 0
	var newly_served: bool = service.arrivals > seen_drink_arrivals
	seen_drink_arrivals = service.arrivals
	var servings: Array = service.servings
	var waiting: bool = not game.is_classic() and game.staff.deliveries(game) > int(service.get("staff_deliveries_seen", 0))
	if game.state.result.is_empty():
		var prompt := button(board,"DRINKS",DRINKS_ACTION,open_drink_menu)
		prompt.name = "DrinksAction"
		prompt.add_theme_font_size_override("font_size",14)
		prompt.size = DRINKS_ACTION.size
		HUD.style_action(prompt,HUD.ActionStyle.TABLE_TOOL)
		configure_drinks_button(prompt)
	if servings.is_empty():
		return
	var displayed := mini(6, servings.size())
	var rows := ceili(displayed / 2.0)
	var row_height := 45
	var heading_height := 26
	var hidden := servings.size() - displayed
	var height := heading_height + rows * row_height + (18 if hidden > 0 else 0)
	var tray_area := Rect2(DRINKS_ACTION.position - Vector2(0, height + 7), Vector2(DRINKS_ACTION.size.x, height))
	var tray := HUD.plate(board, tray_area, HUD.LACQUER, HUD.BRASS if newly_served else HUD.BRONZE)
	tray.name = "DrinkTray"
	tray.mouse_filter = Control.MOUSE_FILTER_PASS
	var details := PackedStringArray()
	for glass in servings:
		var drink: Dictionary = game.drinks.index[glass.id]
		var timing := drink_timing(glass, service.lap)
		var detail := "%s · %s · %s" % [drink.name,timing,glass.source]
		if game.drink_score_active() and glass.get("order",false) and glass.status != "empty":
			detail += " · " + DrinkService.qualifier_text(drink,"qualifier" if game.qualifier_drinks_active() else "exhibition")
		details.append(detail)
	tray.tooltip_text = "\n".join(details)
	var heading := Rect2(5, 3, tray.size.x - 10, 20)
	if waiting:
		var delivery := button(tray, "TRAY SERVICE", heading, func():
			if not locked and not is_instance_valid(overlay):
				story_overlay()
				draw_staff(true), true)
		delivery.add_theme_font_size_override("font_size",12)
		delivery.size = heading.size
		delivery.disabled = locked
		delivery.tooltip_text = "%s has delivered your drink. Speak to your server." % game.staff.crew(game).server
	else:
		label_at(tray, "DRINK TRAY", heading, 13, GOLD, true)
	for slot in range(displayed):
		var glass: Dictionary = servings[slot]
		var drink: Dictionary = game.drinks.index[glass.id]
		var row := floori(slot / 2.0)
		var column := 0 if slot == displayed - 1 and displayed % 2 == 1 else -1 if slot % 2 == 0 else 1
		var position := Vector2(roundf(tray.size.x / 2) + column * 27, heading_height + row * row_height)
		if glass.status == "pending":
			var ticket := generated_art.texture("ticket")
			if ticket:
				var pending := texture_at(tray, ticket, Rect2(position + Vector2(-16, 4), Vector2(32, 22)))
				pending.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			else:
				label_at(tray, "…", Rect2(position + Vector2(-20, 0), Vector2(40, 28)), 23, GOLD, true)
		else:
			var art_key: String = "empty_" + drink.glass if glass.status == "empty" else drink.get("art", "drink_" + drink.id)
			var glass_art := Loot.texture(generated_art, art_key)
			var sprite := texture_at(tray, glass_art, Rect2(position + Vector2(-14, 0), Vector2(28, 27)))
			sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			if newly_served and glass.status == "live" and glass.due == service.lap and not reduced_motion():
				sprite.position.y -= 2
				sprite.modulate.a = .25
				var animation := create_tween().set_parallel()
				animation.tween_property(sprite, "position:y", position.y, .22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				animation.tween_property(sprite, "modulate:a", 1.0, .22)
		var status := "DUE %d" % maxi(1, glass.due - service.lap) if glass.status == "pending" else "EMPTY" if glass.status == "empty" else "%d LEFT" % glass.remaining
		label_at(tray, status, Rect2(position + Vector2(-25, 27), Vector2(50, 15)),11,
			HUD.QUIET_INK if glass.status == "empty" else DrinkService.colour(drink),true)
	if hidden > 0:
		label_at(tray, "+%d more" % hidden, Rect2(5, heading_height + rows * row_height, tray.size.x - 10, 16), 12, GOLD, true)
	if newly_served and effects_on and DisplayServer.get_name() != "headless":
		bar_audio.stream = load("res://assets/audio/pour.wav")
		bar_audio.play()

func drink_timing(glass: Dictionary, lap: int) -> String:
	if glass.status == "pending":
		return "Due in %d" % maxi(1, glass.due - lap)
	if glass.status == "empty":
		return "Empty until the match ends"
	return "%d rounds left" % glass.remaining

func configure_drinks_button(control: Button) -> void:
	control.disabled = locked or not game.state.result.is_empty()
	if not game.state.result.is_empty():
		control.tooltip_text = "The match is over."
	elif game.regular_drink_limit_reached():
		var reason: String = game.DRINK_LIMIT
		if game.has_drink_chit(): reason += " Use your %s for an eligible drink." % game.signature_item().name
		if game.can_use_drink_voucher(): reason += " You can spend a drinks voucher on an eligible drink."
		if not game.has_drink_chit() and not game.can_use_drink_voucher():
			control.disabled = true
			control.set_meta("inspect_unavailable",true)
		control.tooltip_text = reason
	else:
		control.tooltip_text = "Browse the drinks for this match."
	if control.disabled:
		control.add_theme_stylebox_override("disabled",HUD.frame(HUD.WALNUT,HUD.BRONZE.darkened(.25)))
		control.add_theme_color_override("font_disabled_color", Color("#9d98a0"))

func open_drink_menu() -> void:
	if not game.drinks_enabled() or locked or is_instance_valid(overlay):
		return
	story_overlay()
	begin_drink_list()

func begin_drink_list(back := Callable(), caption := "CLOSE") -> void:
	if back.is_valid():
		overlay.set_meta("drinks_back",back)
		overlay.set_meta("drinks_back_caption",caption)
	voucher_menu = game.regular_drink_limit_reached() and not game.has_drink_chit() and game.can_use_drink_voucher()
	drink_group = "All types"
	draw_drink_menu()

func close_drink_list() -> void:
	var back: Callable = overlay.get_meta("drinks_back",close_collection)
	overlay.remove_meta("drinks_back")
	overlay.remove_meta("drinks_back_caption")
	back.call()

func draw_drink_menu() -> void:
	clear(overlay)
	var service := game.drink_state()
	var standard := game.is_classic() or game.is_guest_duel()
	var seated: bool = not game.state.get("awaiting_seat",false)
	var nested := overlay.has_meta("drinks_back")
	panel(overlay, Rect2(72, 51, 816, 501), DARK, GOLD, 2)
	label_at(overlay, "DRINKS · " + game.venue().name, Rect2(98, 71, 365, 34), 22, GOLD)
	if not game.is_classic() and not nested and not game.Ladder.fixture_active(game):
		button(overlay, "VISIT BAR", Rect2(471, 74, 128, 32), visit_bar).tooltip_text = "Leave the table to talk with " + game.staff.crew(game).bar
		button(overlay, "SERVER", Rect2(609, 74, 127, 32), func(): draw_staff(true)).tooltip_text = "Speak to " + game.staff.crew(game).server
	var back_caption: String = overlay.get_meta("drinks_back_caption","CLOSE")
	button(overlay, back_caption, Rect2(691 if nested else 762, 74, 170 if nested else 99, 32), close_drink_list)
	var balance := "House tab" if game.is_classic() else "%d credits" % game.credits_available()
	if not game.signature_item().is_empty() and game.table_item().orders > 0:
		balance += " · %d chit orders left" % game.table_item().orders
	if not standard and not game.Ladder.active(game) and not game.state.get("practice",false) and game.revisit_level == 0 and game.state.level < game.LEVELS:
		balance += " · Next door %d" % game.entrance_quote(game.state.level+1).due
	label_at(overlay, balance, Rect2(99, 111, 312, 22), 14, INK)
	if standard:
		label_at(overlay, "One regular order per match",
			Rect2(402, 112, 458, 20), 13, GOLD)
		label_at(overlay, "Drinks affect rival tactics. The table’s scoring rules still apply.", Rect2(99, 134, 758, 21), 15, GOLD)
	elif seated:
		var felt: Array = game.state.table.map(func(item): return Rules.label(item))
		var shown := "  ".join(felt.slice(0,7)) if not felt.is_empty() else "empty"
		if felt.size() > 7: shown += "  +%d more" % (felt.size()-7)
		var table_line := label_at(overlay,"Table · " + shown,Rect2(402,112,458,20),15,GOLD)
		table_line.mouse_filter = Control.MOUSE_FILTER_PASS
		table_line.tooltip_text = "Public table · " + "  ".join(felt) if not felt.is_empty() else "The table is empty."
		var standing := game.campaign_position()
		var rank_text := "tied for " if standing.ties > 1 else ""
		rank_text += str(["first","second","third","fourth"][standing.place-1])
		var position := "If scored now: %s on %d Cassino points" % [rank_text,standing.points]
		if not game.Ladder.card_count_title(game): position += " · Campaign score %d / %d" % [game.state.score,game.target()]
		HUD.fit_label(label_at(overlay,position,Rect2(99,134,548,21),15,GOLD))
		var hand: Array = game.state.players[0].hand.map(func(card): return Rules.label(card))
		label_at(overlay,"Your hand · " + "  ".join(hand),Rect2(648,134,212,21),15,GOLD)
	else:
		label_at(overlay,"Take your seat to see the cards and order a drink.",Rect2(99,134,758,21),15,GOLD)
	var voucher_only := game.regular_drink_limit_reached() and not game.has_drink_chit() and game.can_use_drink_voucher()
	if voucher_only: voucher_menu = true
	if voucher_only:
		label_at(overlay, "VOUCHERS · %d" % game.drink_vouchers(), Rect2(99,164,206,32),18,GOLD)
	elif game.can_use_drink_voucher():
		var switch_menu := button(overlay, "HOUSE MENU" if voucher_menu else "VOUCHERS · %d" % game.drink_vouchers(), Rect2(98, 164, 206, 32), func():
			voucher_menu = not voucher_menu
			drink_group = "All types"
			draw_drink_menu())
		switch_menu.tooltip_text = "Choose an eligible drink for one voucher. Browsing is free."
	else:
		label_at(overlay, "House selection", Rect2(99, 164, 206, 32), 18, GOLD)
	var filter := OptionButton.new()
	filter.position = Vector2(319, 164)
	filter.size = Vector2(248, 32)
	var groups := ["All types", "Soft drinks & coffee", "Beer & cider", "Wine", "Spirits", "Cocktails"]
	if voucher_menu:
		groups.append("Collection recipes")
	filter.tooltip_text = "Filter the drinks by type"
	for index in range(groups.size()):
		filter.add_item(groups[index])
		if groups[index] == drink_group:
			filter.select(index)
	filter.item_selected.connect(func(index):
		drink_group = groups[index]
		draw_drink_menu())
	overlay.add_child(filter)
	if not voucher_menu: label_at(overlay, service.notice, Rect2(579, 164, 280, 32), 14, GOLD)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(99, 210)
	scroll.size = Vector2(762, 314)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	overlay.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	scroll.add_child(rows)
	if voucher_menu:
		story_paragraph(rows, "", "Spend one drinks voucher on an eligible drink. Browsing is free.")
		preload("res://scripts/campaign_lessons.gd").inline_tip(game,rows,"vouchers")
	elif game.regular_drink_limit_reached() and game.has_drink_chit():
		story_paragraph(rows, "", "Extra orders use your %s. The price on each eligible drink includes the discount." % game.signature_item().name)
	if game.story_available() and seated:
		var standing := game.campaign_position()
		var staff: Dictionary = game.staff.crew(game)
		var shortfall: int = game.target() - game.state.score - game.state.get("qualifier_credit",0)
		if standing.place == 1 and standing.ties == 1 and shortfall > 0:
			story_paragraph(rows,staff.server,staff.score_advice % shortfall,false,{},staff.server,true)
		elif (standing.place > 1 or standing.ties > 1) and shortfall <= 0:
			story_paragraph(rows,staff.server,staff.place_advice,false,{},staff.server,true)
	if not service.servings.is_empty():
		var status := "Your table"
		var marks := {}
		for glass: Dictionary in service.servings:
			var drink: Dictionary = game.drinks.index[glass.id]
			status += "\n%s · %s · %s" % [drink.name,drink_timing(glass,service.lap),glass.source]
			marks[drink.name] = DrinkService.colour(drink)
		Emphasis.paragraph(rows,status,GOLD,marks)
	var menu := DrinkCards.grid(rows)
	for drink in game.drinks.index.values():
		if drink_group != "All types" and drink.group != drink_group:
			continue
		if not voucher_menu and not game.drinks.available(game.venue().id, drink):
			continue
		draw_menu_item(menu, drink)

func draw_engagement(id: String, answer := "") -> void:
	if game.guests.present(game) != id:
		draw_staff(false)
		return
	clear(overlay)
	var guest: Dictionary = game.guests.cast[id]
	if refuse_conversation(guest.name,draw_staff.bind(false)): return
	var seen := game.NightRoster.see(game,guest.name,game.venue().id)
	if game.Town.meet(game,id) or seen: save_state()
	conversation_stage(guest.name)
	label_at(overlay,guest.name,Rect2(394,85,507,46),28,GOLD)
	var body := story_column(Rect2(394,143,506,122))
	story_paragraph(body,"",game.guests.opening(game,id) if answer == "" else answer,false,{},guest.name,answer=="" or guest.topics.any(func(row): return row[1]==answer))
	if game.Asylum.snubs(game,id):
		button(overlay,"BACK TO BAR",Rect2(382,494,145,38),draw_staff.bind(false)).grab_focus()
		return
	var questions := story_column(Rect2(394,276,506,185))
	var topic := game.personal_conversation(guest.name,true)
	if not topic.is_empty():
		dialogue_reply(questions,topic[0],talk_personally.bind(guest.name,draw_engagement.bind(id,answer),true))
	personal_choices(questions,guest.name,draw_engagement.bind(id,answer))
	local_case_replies(questions,guest.name,draw_engagement.bind(id,answer))
	rumour_choice(questions,guest.name,draw_engagement.bind(id,answer))
	for i in guest.topics.size():
		if not game.guests.topic_available(game,id,i): continue
		var question: Array = guest.topics[i]
		var heard: bool = game.guests.book(game).topics.get(id,{}).has(str(i))
		var ask := dialogue_reply(questions,question[0],func():
			if heard:
				draw_engagement(id,question[1])
			elif game.guests.topic(game,id,i):
				save_state()
				draw_engagement(id,question[1]))
		if heard: DialogueTopics.muted(ask,"Already discussed. Ask again to hear the answer.")
	if game.guests.can_compare(game,id):
		var comparison: Array = game.guests.COMPARISONS[id]
		var answer_button := dialogue_reply(questions,"Forbidden knowledge · " + str(comparison[3]),func():
			if game.guests.compare(game,id): draw_engagement(id,comparison[4]))
		preload("res://scripts/statement_panel.gd").style_reply(answer_button,"Forbidden knowledge")
	var paid: bool = game.profile.get("guest_purses",{}).has(id)
	label_at(overlay,"One deal · no entry fee",Rect2(539,490,200,21),14)
	label_at(overlay,"Exhibition · purse collected" if paid else "First win · %d credits" % game.credit_reward(game.guests.PURSE),Rect2(539,512,200,21),14,GOLD if paid else Emphasis.PALETTE[Emphasis.credits(game.guests.PURSE)])
	button(overlay,"BACK TO BAR",Rect2(382,494,145,38),draw_staff.bind(false))
	var play := button(overlay,"PLAY HEADS-UP",Rect2(742,494,176,38),func():
		if game.guests.enter(game,id):
			playing = {}
			selected.clear()
			save_state()
			focus_dialogue([{"speaker":guest.name,"text":guest.dialogue[1]}],"START DUEL",take_side_seat))
	play.disabled = game.match_in_progress() or (game.state.turn != 0 and not game.state.get("awaiting_seat",false)) or game.state.get("guest_played",false)
	play.tooltip_text = "Finish your active match before taking another seat." if game.match_in_progress() else "One invitation per public deal."
	var membership := game.membership_seat_notice(game.venue().id)
	if not membership.is_empty():
		play.disabled = true
		play.tooltip_text = membership

func rival_hand_reply(rows: VBoxContainer,who: String,back: Callable) -> void:
	if not game.story_available() or game.state.get("practice",false) or game.match_in_progress(): return
	if not game.patron_available(who) or game.NightRoster.busy(game,who,game.venue().id) != "" or game.Social.refuses(game,who): return
	var relationship := TableReactions.relationship(game,who,false)
	if relationship == "distant" or game.Household.distant(game,who): return
	var hand: Dictionary = game.progress(game.state.color).rivals.get(who,{}).get("remembered_hand",{})
	if not hand.is_empty():
		dialogue_reply(rows,"Review the old hand together.",review_rival_hand.bind(who,hand,relationship == "friend",back)).tooltip_text = "Review the cards that were played in public."

func personal_choices(rows: VBoxContainer,who: String,back: Callable) -> void:
	if game.match_in_progress(): return
	var site: String = game.venue().id
	date_recollection_reply(rows,who,back)
	rival_hand_reply(rows,who,back)
	if not game.Household.can_flirt(game,who) and not game.Household.proposal_pending(game,who) and not game.Household.date_due(game,who) and not game.Household.friendship_available(game,who,site): return
	var scene:=preload("res://scripts/household_dialogue.gd")
	if game.Household.can_flirt(game,who):
		var flirt:=dialogue_reply(rows,"Seduction · "+game.Household.advance_line(game,who),scene.flirt.bind(self,who,back,false))
		preload("res://scripts/statement_panel.gd").style_reply(flirt,"Charm")
	dialogue_reply(rows,"Stay for a quiet moment together.",scene.show.bind(self,who,back,false))

func personal_aside(rows: VBoxContainer, who: String, back: Callable, site := "") -> void:
	if game.match_in_progress(): return
	if site.is_empty(): site = str(game.venue().id)
	date_recollection_reply(rows,who,back,site)
	if not game.Household.can_flirt(game,who) and not game.Household.proposal_pending(game,who) and not game.Household.date_due(game,who) and not game.Household.friendship_available(game,who,site): return
	var quiet := dialogue_reply(rows,"A QUIET MOMENT",preload("res://scripts/household_dialogue.gd").show.bind(self,who,back,false,"quiet","",site))
	quiet.tooltip_text = "Talk privately between hands."

func date_recollection_reply(rows: VBoxContainer,who: String,back: Callable,site := "") -> void:
	var line := ""
	var question := ""
	match game.venue().id:
		"boiler":
			line = game.Household.boiler_date_memory(game,who)
			question = "Ask about the evening by the water."
		"billiards":
			line = game.Household.rail_date_memory(game,who)
			question = "Ask about the duet." if who == "Connie Reed" else "Speak about the evening by the baker’s shop."
		"lock-in":
			if who == "Mara":
				line = game.Household.mara_supper_memory(game)
				question = "Ask about the supper at the end of the counter."
			elif who == "Martin Fuse":
				line = game.Household.martin_walk_memory(game)
				question = "Ask about your walk down the service lane."
	var recollection: Dictionary = game.Household.venue_date_recollection(game,who,site)
	if not recollection.is_empty():
		question = recollection.topic
		line = recollection.line
	if not line.is_empty():
		dialogue_reply(rows,question,func():
			focus_dialogue([{"speaker":who,"text":line}],"BACK",back))

func draw_circuit_regular(who: String, reply := "") -> void:
	if not game.Following.available(game,who): return
	if refuse_conversation(who,draw_staff.bind(false)): return
	game.NightRoster.see(game,who,game.venue().id)
	clear(overlay)
	conversation_stage(who)
	label_at(overlay,who,Rect2(392,104,508,45),30,actor_accent(who))
	var speech := story_column(Rect2(392,163,515,131))
	if reply.is_empty():
		reply = game.Following.greeting(game,who)
		if who == "Hettie Pike" and game.Harbour.holding_chalk(game): reply = game.Harbour.CHALK_HAND
	story_paragraph(speech,"",reply,false,{},who,reply==game.Following.greeting(game,who))
	var rows := dialogue_rows(Rect2(392,306,515,152))
	challenge_reply(rows,who)
	rumour_choice(rows,who,draw_circuit_regular.bind(who,reply))
	var topic := game.personal_conversation(who)
	if not topic.is_empty() and (game.Following.phase(game,who) != "meeting" or (who == "Mabel Reed" and game.Ninth.active(game))):
		dialogue_reply(rows,topic[0],talk_personally.bind(who,draw_circuit_regular.bind(who,reply)))
	if game.Household.distant(game,who):
		button(overlay,"BACK TO THE BAR",Rect2(630,490,275,38),draw_staff.bind(false))
		return
	local_case_replies(rows,who,draw_circuit_regular.bind(who))
	if game.Following.phase(game,who) != "meeting" and (reply=="" or reply==game.Following.greeting(game,who)):
		personal_choices(rows,who,draw_circuit_regular.bind(who))
	if who in ["Hettie Pike","Dev Malik"] and not game.Asylum.discovered(game) and Rumours.available(game,who):
		dialogue_reply(rows,"Where do you go after the late game?",func():
			var answer := "The Asylum. The laundry girls taught me the steps there. Look for the brass canopy on your World Map." if who == "Hettie Pike" else "The Asylum. Get off when you see the brass canopy. I’ve marked the stop on your World Map."
			var rumour := Rumours.ask(game,who,"asylum")
			if not rumour.get("filed",false): answer = rumour.get("line","Ask me another evening.")
			draw_circuit_regular(who,answer))
	regular_invitation_replies(rows,who)
	if who in game.Following.Supporters.FANS:
		if who == "Hettie Pike":
			var memory := game.CellarLife.hettie_date_memory(game)
			if not memory.is_empty():
				dialogue_reply(rows,"Ask Hettie about the walk by the washhouse.",func():
					focus_dialogue([{"speaker":who,"text":memory}],"BACK",draw_circuit_regular.bind(who)))
		if who == "Hettie Pike" and game.Harbour.holding_chalk(game):
			dialogue_reply(rows,"Chalk one point for the ace.",mark_elsies_slate.bind(1))
			dialogue_reply(rows,"Chalk two: the ace and a sweep.",mark_elsies_slate.bind(2))
		if who == "Hettie Pike" and game.Harbour.elsie_action(game) != "":
			dialogue_reply(rows,game.Harbour.elsie_action(game),talk_elsie)
		var bond: String = game.Following.phase(game,who)
		match bond:
			"private":
				dialogue_reply(rows,"I've got time now. Tell me about your regulars.",answer_regular.bind(who,"reopen"))
			"unmet":
				dialogue_reply(rows,"I'm sorry I kept you waiting. May I sit down?",answer_regular.bind(who,"apologise"))
			"missed":
				dialogue_reply(rows,"I should have answered your letter.",answer_regular.bind(who,"apologise"))
			"club":
				var options: Array = game.Following.Supporters.FANS[who].choices
				dialogue_reply(rows,options[0],answer_regular.bind(who,"first"))
				dialogue_reply(rows,options[1],answer_regular.bind(who,"second"))
		if bond in ["club","member"]:
			dialogue_reply(rows,"Thank you for the gift. I'd like to keep my fixtures private now.",answer_regular.bind(who,"retire"))
		if bond in game.Following.Supporters.CAN_END:
			critical_badge(Vector2(875,105))
			dialogue_reply(rows,"Stop following me. Find somebody else to cheer for.",answer_regular.bind(who,"reject"))
	button(overlay,"BACK TO THE BAR",Rect2(630,490,275,38),draw_staff.bind(false)).tooltip_text = "Return to the bartender"

func mark_elsies_slate(points: int) -> void:
	var reply: String = game.Harbour.mark_slate(game,points)
	save_state()
	draw_circuit_regular("Hettie Pike",reply)

func talk_elsie() -> void:
	var reply: String = game.Harbour.elsie(game)
	save_state()
	draw_circuit_regular("Hettie Pike",reply)

func keep_room_custom() -> void:
	var line: String = game.Harbour.keep_custom(game)
	save_state()
	draw_staff(false,line)

func regular_invitation_replies(rows: VBoxContainer,who: String,back := Callable()) -> void:
	match game.Following.phase(game,who):
		"acquainted": dialogue_reply(rows,"I’d like to come along as a friend.",answer_regular.bind(who,"friend",back))
		"new":
			var invitation: String = "Help Mabel hold the fixture board." if who == "Mabel Reed" and game.Ninth.active(game) else game.Following.REGULARS[who][4]
			dialogue_reply(rows,invitation,answer_regular.bind(who,"yes",back))
			dialogue_reply(rows,"I'd like some space tonight.",answer_regular.bind(who,"pass",back))
		"meeting":
			if game.Household.can_flirt(game,who,true):
				var date := dialogue_reply(rows,"I'd like us to be more than friends.",answer_regular.bind(who,"romance",back))
				preload("res://scripts/statement_panel.gd").style_reply(date,"Charm")
			dialogue_reply(rows,"I like spending time with you as friends.",answer_regular.bind(who,"friend",back))

func answer_regular(who: String,choice: String,back := Callable()) -> void:
	var reply: String = game.Following.speak(game,who,choice)
	save_state()
	if back.is_valid():
		focus_dialogue([{"speaker":who,"text":reply}],"BACK",back)
	else:
		draw_circuit_regular(who,reply)

func show_supporter(who: String) -> void:
	if game.Following.Supporters.spectator(game) != who: return
	game.NightRoster.see(game,who,game.venue().id)
	clear(overlay)
	conversation_stage(who)
	label_at(overlay,who,Rect2(392,104,508,45),30,actor_accent(who))
	var words := story_column(Rect2(392,173,515,180))
	story_paragraph(words,"At the rail",game.Following.Supporters.rail_line(game,who),false,{},who)
	var replies := dialogue_rows(Rect2(392,365,510,102))
	challenge_reply(replies,who)
	rumour_choice(replies,who,show_supporter.bind(who))
	local_case_replies(replies,who,show_supporter.bind(who))
	button(overlay,"BACK TO THE BAR",Rect2(630,490,275,38),draw_staff.bind(false)).grab_focus()

func listen_to_coda(back: Callable) -> void:
	if not game.Overseas.hear_set(game): return
	if not is_instance_valid(overlay): story_overlay()
	focus_dialogue([{"speaker":"Odette Bell","text":"The drummer comes in two beats early. Odette holds the break and brings him back in with her. ‘We count that bit differently on the river,’ she says. He buys her supper to settle the argument."}],"BACK",back)
	if music_on:
		venue_audio = "orleans_coda"
		music.stream = preload("res://assets/audio/blue_note_pickup.wav")
		if not music.finished.is_connected(end_coda): music.finished.connect(end_coda,CONNECT_ONE_SHOT)
		music.play()

func end_coda() -> void:
	if venue_audio == "orleans_coda": update_soundtrack()

func circuit_contact(id: String) -> void:
	var reply: String = game.Following.visit_contact(game,id)
	save_state()
	draw_staff(false,reply)

func staff_enquiry(rows: VBoxContainer, actor: String, question: String, answer: String, present: Callable, tip := "") -> void:
	var option := dialogue_reply(rows,question,DialogueTopics.open.bind(game,actor,question,answer,present))
	if not tip.is_empty(): option.tooltip_text = tip
	DialogueTopics.enquiry(option,game,actor,answer)

func staff_enquiries(actor: String, server: bool, answer := "") -> void:
	clear(overlay)
	conversation_stage(actor)
	label_at(overlay,actor,Rect2(392,119,508,45),30,actor_accent(actor))
	if not answer.is_empty():
		story_paragraph(story_column(Rect2(392,172,515,108)),"",answer,false,{},actor,true)
	var rows := dialogue_rows(Rect2(392,287,515,173))
	for enquiry in staff_questions(actor,server):
		staff_enquiry(rows,actor,enquiry[0],enquiry[1],staff_enquiries.bind(actor,server,enquiry[1]))
	button(overlay,"BACK",Rect2(632,491,270,38),draw_staff.bind(server,"","",false,"room")).grab_focus()

func staff_questions(actor: String,server: bool) -> Array:
	var enquiries: Array = Narrative.CELLAR_ENQUIRIES.get(actor,[]).duplicate()
	if enquiries.is_empty():
		var crew: Dictionary = game.staff.crew(game)
		if server:
			enquiries = [["What should I watch for on the cloth?",crew.advice]]
			if crew.has("background"):
				enquiries.append(["How did you come to work here?",crew.background])
		else:
			enquiries = [["What’s this room like on a match night?",crew.welcome],["What have the regulars been talking about?",crew.rumour]]
	if not server and game.Ninth.active(game):
		var history := preload("res://scripts/world_history.gd").bar_history(game.venue().id)
		if not history.is_empty(): enquiries.append([history.question,history.reply])
	return enquiries

func refuse_conversation(actor: String, back: Callable) -> bool:
	if not game.Social.refuses(game,actor): return false
	focus_dialogue([{"speaker":actor,"text":game.Social.refusal(game,actor)}],"BACK",back,0,false,true)
	return true

func read_lantern_copy() -> void:
	var site: String = game.venue().id
	var note := game.lantern_archive_copy(site)
	if game.file_lantern_interview(site):
		focus_dialogue([{"text":note}],"BACK TO ACTIONS",draw_table_menu)

func draw_restitution(back: Callable) -> void:
	clear(overlay)
	panel(overlay,Rect2(180,92,600,430),DARK,GOLD,2)
	label_at(overlay,"Speak to the steward",Rect2(205,114,545,44),25,GOLD)
	var rows := story_column(Rect2(205,172,545,245))
	story_paragraph(rows,"","Eight credits pays for delivery. I’ll take your sealed apology round on their next shift. Look in your post for their answer.")
	for actor in game.apartment().get("relationships",{}):
		if game.apartment().relationships[actor].get("apology","") == "pending":
			story_paragraph(rows,"","Your letter to %s is waiting for delivery." % actor)
		if not game.Social.can_make_amends(game,actor): continue
		var choice := dialogue_reply(rows,"Send an apology to %s · 8 credits" % actor,func():
			if game.make_amends(actor): draw_restitution(back))
		choice.disabled = game.progress(game.state.color).credits < 8
		if game.relationship_value(actor) == 1:
			dialogue_reply(rows,"Lodge a complaint about %s" % actor,confirm_grievance.bind(actor,back))
	button(overlay,"BACK",Rect2(524,454,224,38),back).grab_focus()

func confirm_grievance(actor: String, back: Callable) -> void:
	clear(overlay)
	panel(overlay,Rect2(209,156,540,270),DARK,GOLD,2)
	label_at(overlay,"Sign a complaint about %s?" % actor,Rect2(230,172,495,48),24,GOLD)
	bounded_text(overlay,"The steward will give them your name. They will remember that you put it in writing.",Rect2(232,233,494,77),19)
	button(overlay,"PUT IT ON RECORD",Rect2(232,338,253,43),func():
		if game.file_grievance(actor): draw_restitution(back))
	button(overlay,"GO BACK",Rect2(510,338,215,43),draw_restitution.bind(back)).grab_focus()

func talk_personally(actor: String, back: Callable, at_contact := false) -> void:
	var topic := game.personal_conversation(actor,at_contact)
	if topic.is_empty(): return
	draw_personal_question(actor,topic,func(index: int):
		var reply := game.answer_personal_conversation(actor,topic[0],index,at_contact)
		var text := reply if not reply.is_empty() else "The conversation could not be saved. You can try again."
		focus_dialogue([{"speaker":actor,"text":text}],"BACK",back,0,false,true),back)

func draw_personal_question(actor: String, topic: Array, answer: Callable, back: Callable) -> void:
	clear(overlay)
	conversation_stage(actor)
	label_at(overlay,Emphasis.Speech.display_name(actor),Rect2(392,119,508,45),30,actor_accent(actor))
	story_paragraph(story_column(Rect2(392,172,515,100)),"",topic[1],false,{},actor,true)
	var rows := dialogue_rows(Rect2(392,281,515,189))
	for index in topic[2].size():
		dialogue_reply(rows,topic[2][index][0],answer.bind(index))
	button(overlay,"BACK",Rect2(632,491,270,38),back).grab_focus()

func off_duty_patrons() -> void:
	var site: String = game.venue().id
	clear(overlay)
	panel(overlay,Rect2(207,105,546,397),DARK,GOLD,2)
	label_at(overlay,"Between deals",Rect2(229,122,500,44),26,GOLD)
	var rows := dialogue_rows(Rect2(229,183,500,245))
	for actor: String in game.off_duty_cast(site):
		if game.off_duty_contact(actor,site):
			room_contact(rows,actor,off_duty_conversation.bind(actor))
	button(overlay,"BACK TO BAR",Rect2(494,449,235,37),draw_staff.bind(false)).grab_focus()

func blue_note_social_replies(rows: VBoxContainer, actor: String, resume: Callable) -> void:
	if game.venue().id != "jazz" or game.match_in_progress(): return
	if actor == "Bess Snow" and game.BlueNote.bess_boundary(game).is_empty():
		var line: String = game.BlueNote.coat_return(game)
		if not line.is_empty():
			dialogue_reply(rows,"Did the coat get home safely?",func():
				focus_dialogue([{"speaker":actor,"text":line}],"BACK",resume))
	if actor == "Otto Reed":
		var topic: String = game.BlueNote.piano_topic(game)
		if not topic.is_empty():
			dialogue_reply(rows,topic,func():
				var reply: String = game.BlueNote.piano_conversation(game)
				if not reply.is_empty(): focus_dialogue([{"speaker":actor,"text":reply}],"BACK",resume))
	if actor == "Odette Bell":
		var line: String = game.BlueNote.odette_booking(game)
		if not line.is_empty():
			dialogue_reply(rows,"Ask Odette about her next engagement.",func():
				focus_dialogue([{"speaker":actor,"text":line}],"BACK",resume))
	if actor == "Leon Bellamy":
		if game.Requests.local_present(game,"leon") and game.Requests.local_pending(game,"leon"):
			dialogue_reply(rows,"Ask about the missing trumpet.",func():
				overlay.set_meta("local_request_return",{"callback":resume,"label":"BACK TO LEON"})
				draw_blue_note())
		var livelihood: String = game.BlueNote.livelihood(game)
		if not livelihood.is_empty():
			dialogue_reply(rows,"Ask Leon about his next booking.",func():
				focus_dialogue([{"speaker":actor,"text":livelihood}],"BACK",resume))
	if actor == "Lionel Ash" and game.Ninth.ash_meeting_booked(game) and game.Ninth.lionel_at_blue_note(game):
		dialogue_reply(rows,"Ask about the unsigned invitation.",func():
			var reply := "I’ve left your line in the register blank. See me at the service door when we’ve finished here." if game.Ninth.ash_meeting_open(game) else "A place in the register can wait a night. I’ll leave yours blank till we can meet by the service door."
			if game.Ninth.ash_sponsorship_withdrawn(game):
				reply = "I meant what I said when we put the key down. Give the secretary back his note. I won’t introduce you on a different night."
			focus_dialogue([{"speaker":actor,"text":reply},{"text":game.Ninth.ash_meeting_lead(game)}],"BACK",resume))

func night_mail_social_replies(rows: VBoxContainer, actor: String, resume: Callable) -> void:
	if game.venue().id != "carriage" or game.match_in_progress(): return
	if actor == "Mae Orr":
		if game.Requests.local_present(game,"mae") and game.Requests.local_pending(game,"mae"):
			dialogue_reply(rows,"Ask Mae about the disputed sweep.",func():
				overlay.set_meta("local_request_return",{"callback":resume,"label":"BACK TO MAE"})
				draw_disputed_capture(false))
		var report: String = game.NightMail.mae_return(game)
		if not report.is_empty():
			dialogue_reply(rows,"Ask Mae what went into the next edition.",func():
				focus_dialogue([{"speaker":actor,"text":report}],"BACK",resume))
	var topic: String = game.NightMail.work_topic(game,actor)
	if not topic.is_empty():
		dialogue_reply(rows,topic,func():
			var line: String = game.NightMail.work_conversation(game,actor)
			if not line.is_empty(): focus_dialogue([{"speaker":actor,"text":line}],"BACK",resume))

func off_duty_conversation(actor: String, return_to := Callable(), continuing := false) -> void:
	var site: String = game.venue().id
	var back := return_to if return_to.is_valid() else off_duty_patrons
	if not game.off_duty_contact(actor,site) and not (continuing and LocalInvestigations.can_speak(game,actor,site)):
		back.call()
		return
	if not game.NightRoster.busy(game,actor,site).is_empty(): return
	if refuse_conversation(actor,back): return
	if game.NightRoster.see(game,actor,site): save_state()
	clear(overlay)
	conversation_stage(actor)
	label_at(overlay,Emphasis.Speech.display_name(actor),Rect2(392,109,510,44),27,actor_accent(actor))
	var greeting := game.contact_greeting(actor,site)
	var mabel := actor == "Mabel Reed" and game.Ninth.active(game) and game.Following.available(game,actor)
	if mabel: greeting = game.Following.greeting(game,actor)
	if actor == "Enid Rusk" and site == "carriage" and game.Ninth.active(game):
		var railway_report: String = game.NightMail.enid_return(game)
		if not railway_report.is_empty(): greeting = railway_report
	var exhibit := VenueStories.palace_exchange(game,actor)
	var previous_exchange: bool = not exhibit.is_empty() and game.Ninth.record(game).get("palace_conversations",{}).has(actor)
	if previous_exchange: greeting = exhibit[2]
	var sky: Array = []
	if actor == "Sylvia Crane" and site == "penthouse" and game.Ninth.active(game):
		sky = VenueStories.sky_topics(game)
		var plot: Dictionary = game.Ninth.record(game)
		if not plot.choices.has("penthouse"):
			var asked: Dictionary = plot.get("sky_floor",{})
			match game.Ninth.sylvia_comparison(game):
				"reported": greeting = "Your figures are in the left column, Tesla’s on the right. I put a name over each." if asked.has("arrival") else "I have your account of the receiver here, in your name. My exposure book is on the shelf."
				"carried": greeting = "I copied the time off your receiver roll before I gave it back. It’s here beside the call sign."
				"posted": greeting = "I’ve kept Tesla’s copy with my exposure book. His clock time is in the margin."
				_:
					if asked.has("fixture"): greeting = "You can bring that chair a little closer once the table’s clear."

	if not greeting.is_empty(): story_paragraph(story_column(Rect2(392,155,510,65)),"",greeting,false,{},actor,true)
	var topic := game.personal_conversation(actor,true)
	var rows := dialogue_rows(Rect2(392,222,510,235))
	var resume := off_duty_conversation.bind(actor,back,continuing)
	for event: Dictionary in game.pending_venue_events():
		if event.speaker == actor and event.get("rematch",false):
			dialogue_reply(rows,"Discuss the rematch",draw_event.bind(event,resume))
	blue_note_social_replies(rows,actor,resume)
	night_mail_social_replies(rows,actor,resume)
	if actor == "Marcel Finch" and game.Ninth.can_disclose_vigil_plan(game):
		var disclosure := dialogue_reply(rows,"Tell Marcel about the Vigil’s rehearsal.",func():
			var options := cellar_story(actor,"I can ask the steward to attend to that passage if you tell me. The workers will know I’ve been warned. Are you willing to put them in that position?",resume)
			var confirm := dialogue_reply(options,"Tell him which passage the Vigil rehearsed.",func():
				var before := game.profile.duplicate(true)
				if not game.Ninth.disclose_vigil_plan(game): return
				save_state()
				if save_error:
					game.profile = before
					game.capture_snapshot()
					focus_dialogue([{"text":"Your decision could not be saved. You kept the plan to yourself."}],"BACK",resume)
				else:
					focus_dialogue([{"speaker":actor,"text":"I’ll put the steward there myself. He can send the staff back to the ordinary stairs. I won’t put your name on the instruction."}],"BACK",resume))
			QuestIndicators.decision(confirm)
			dialogue_reply(options,"Keep the Vigil’s plan private.",resume))
		QuestIndicators.decision(disclosure)
	if actor == "June" and game.Ninth.june_reserves_her_word(game):
		dialogue_reply(rows,"Ask June where things stand.",func():
			var answer := "You can come and talk to me between sets. I’m still leaving the women to decide who they let into the drawers."
			if game.relationship_value(actor) >= 8:
				var plot: Dictionary = game.Ninth.record(game)
				var previous: int = plot.get("bereaved_renewed",-1)
				plot.bereaved_renewed = game.apartment().night
				save_state()
				if save_error:
					if previous < 0: plot.erase("bereaved_renewed")
					else: plot.bereaved_renewed = previous
					game.capture_snapshot()
					return
				answer = "I’ve had time to think. Tell the woman at the drawers I’ll put my name beside yours again."
			focus_dialogue([{"speaker":actor,"text":answer}],"BACK",resume))
	if game.Ninth.offers_bereaved_introduction(game,actor):
		dialogue_reply(rows,game.Ninth.BEREAVED_ASK,func():
			if not game.Ninth.receive_bereaved_introduction(game): return
			save_state()
			if save_error:
				game.Ninth.record(game).erase("bereaved_introduction")
				return
			focus_dialogue([{"speaker":actor,"text":game.Ninth.BEREAVED_REPLY}],"BACK",resume))
	wash_ticket_reply(rows,actor,resume)
	ringside_reply(rows,actor,resume)
	crate_investigation_reply(rows,actor,resume)
	disputed_sweep_reply(rows,actor,resume)
	clock_case_reply(rows,actor,resume)
	local_case_replies(rows,actor,off_duty_conversation.bind(actor,back,true))
	for key: String in sky:
		dialogue_reply(rows,VenueStories.SKY_FLOOR[key][0],func():
			var previous := game.profile.duplicate(true)
			if not VenueStories.discuss_sky(game,key): return
			save_state()
			if save_error:
				game.profile = previous
				game.capture_snapshot()
				resume.call()
			else:
				focus_dialogue([{"speaker":actor,"text":VenueStories.SKY_FLOOR[key][1]}],"BACK",resume))
	if actor == "Enid Rusk" and site == "carriage" and game.Ninth.active(game):
		var topic_id: String = game.Ninth.enid_topic(game)
		if not topic_id.is_empty():
			var question := "June offered to hold a door." if topic_id == "promise" else "I found this score at the Blue Note."
			dialogue_reply(rows,question,func():
				var previous := game.profile.duplicate(true)
				if not game.Ninth.tell_enid(game,topic_id): return
				save_state()
				if save_error:
					game.profile = previous
					game.capture_snapshot()
					resume.call()
					return
				var answer := "If June makes it, I’ll have the porter ask her to wait at the outside door after the count. If she stands on the step, I can reach the latch from inside." if topic_id == "promise" else "Three names for one tune? Let me see. I don’t recognise it. Sit on the aisle if you’re playing. The scorer calls the seats from this end."
				focus_dialogue([{"speaker":actor,"text":answer}],"BACK",resume))

	if not exhibit.is_empty() and not previous_exchange:
		dialogue_reply(rows,exhibit[0],func():
			var previous := game.profile.duplicate(true)
			var plot: Dictionary = game.Ninth.record(game)
			plot.get_or_add("palace_conversations",{})[actor] = game.apartment().night
			if actor == "Alice Dyer":
				game.Ninth.Knowledge.receive(game,"dyer/train_photograph","Alice Dyer","private conversation at the Palace","player","reported")
			elif actor == "Ruth Dyer":
				game.Ninth.Knowledge.receive(game,"dyer/thomas","Ruth Dyer","private conversation at the Palace","player","reported")
			save_state()
			if save_error:
				game.profile = previous
				game.capture_snapshot()
				resume.call()
			else:
				focus_dialogue([{"speaker":actor,"text":exhibit[1]}],"BACK",resume))

	challenge_reply(rows,actor)
	if not topic.is_empty(): dialogue_reply(rows,topic[0],talk_personally.bind(actor,resume,true))
	var exhibition := game.CellarLife.exhibition_talk(game,actor)
	if not exhibition.is_empty():
		dialogue_reply(rows,exhibition[1],cellar_exhibition.bind(actor,resume))
	if actor == "Beatrice Pike" and site == "cellar":
		if game.CellarLife.stool_meeting(game) and game.CellarLife.contact(game,"Dot Pike"):
			dialogue_reply(rows,"Could Dot take the scorer’s stool?",cellar_stool_meeting.bind(resume))
		var supper_topic: String = {"introduction":"Who’s the sixth plate for?","decision":"Can we talk about making supper a regular thing?","preparing":"How are you getting on with supper?","served":"Who came to supper?"}.get(game.CellarLife.supper_stage(game),"")
		if not supper_topic.is_empty(): dialogue_reply(rows,supper_topic,cellar_supper.bind(resume))
		var supper_date: String = {"invite":"Could we share a meal when you’re off duty?","meeting":"Sit with Beatrice after her shift.","together":"Ask Beatrice about your next evening together.","friends":"Offer to bring the good tea next time.","parted":"Ask if Beatrice would still like a cup of tea."}.get(game.CellarLife.beatrice_date_stage(game),"")
		if not supper_date.is_empty():
			var invitation := dialogue_reply(rows,supper_date,cellar_date.bind(resume))
			if game.CellarLife.beatrice_date_stage(game) == "invite":
				invitation.text = "Seduction · " + supper_date
				preload("res://scripts/statement_panel.gd").style_reply(invitation,"Charm")
	if actor == "Nell" and game.CellarLife.contact(game,actor):
		if game.CellarLife.available(game,"bus"):
			dialogue_reply(rows,"Why doesn’t the last bus stop by the laundry?",cellar_bus.bind(resume))
		elif game.CellarLife.bus_ready(game):
			dialogue_reply(rows,"Go with Nell to the laundry steps.",cellar_bus.bind(resume))
		elif game.CellarLife.record(game,"bus").has("choice"):
			dialogue_reply(rows,"How did you get on at the depot?",cellar_bus.bind(resume))
		if game.CellarLife.may_invite(game):
			dialogue_reply(rows,"Could we go down to the pier together?",func():
				if game.CellarLife.invite(game):
					focus_dialogue([{"speaker":"Nell","text":"Come to Sunset Pier on Sunday evening. I’ll be by the rail. The Cellar’s shut and I’d like one evening where nobody asks either of us for a score."}],"BACK TO NELL",resume)
				else: resume.call())
		if game.CellarLife.can_make_pier_amends(game):
			dialogue_reply(rows,"I left you waiting at the pier. I’m sorry.",func():
				if game.CellarLife.make_pier_amends(game):
					focus_dialogue([{"speaker":"Nell","text":"I’ll be down there on Sunday either way. Come if you mean to come. Leave it there if you don’t."}],"BACK TO NELL",resume)
				else: resume.call())
		if not game.CellarLife.courtship(game).is_empty():
			dialogue_reply(rows,"Ask Nell about the pier.",func():
				focus_dialogue([{"speaker":"Nell","text":game.CellarLife.courtship(game)}],"BACK TO NELL",resume))
	preparation_reply(rows,actor,resume)
	rumour_choice(rows,actor,resume)
	if game.Ninth.active(game):
		var case_id: String = {"Elias Vane":"vane","Ruth Dyer":"ruth_dyer","Palace clerk":"palace_clerk"}.get(actor,"")
		if not case_id.is_empty() and game.statements.available(game,case_id):
			if (site == "casino" and previous_exchange) or (site == "vault" and actor == "Palace clerk") or game.statements.has_lead(game,case_id):
				if game.statements.has_lead(game,case_id):
					case_replies(rows,case_id,resume)
				else:
					var opening: Dictionary = game.statements.PERSONAL_OPENINGS[case_id]
					dialogue_reply(rows,opening.question,func():
						if game.statements.hear_lead(game,case_id,actor):
							focus_dialogue([{"speaker":actor,"text":opening.answer}],"BACK",resume)
						else: resume.call())
	if game.Ninth.recovered_witness(game,actor):
		var witness_id := "alice_dyer" if actor == "Alice Dyer" else "len"
		case_replies(rows,witness_id,resume)
	if mabel: regular_invitation_replies(rows,actor,resume)
	personal_choices(rows,actor,resume)
	button(overlay,"BACK",Rect2(660,489,243,37),back).grab_focus()

func cellar_story(actor: String, copy: String, back: Callable) -> VBoxContainer:
	clear(overlay)
	conversation_stage(actor)
	label_at(overlay,actor,Rect2(392,92,510,52),26,actor_accent(actor))
	story_paragraph(story_column(Rect2(392,150,510,159)),"",copy,false,{},actor,true)
	button(overlay,"BACK",Rect2(650,488,251,35),back)
	return dialogue_rows(Rect2(392,317,510,154))

func cellar_exhibition(actor: String, back: Callable) -> void:
	var scene := game.CellarLife.exhibition_talk(game,actor)
	if scene.is_empty():
		back.call()
		return
	clear(overlay)
	conversation_stage(actor)
	label_at(overlay,actor,Rect2(392,111,505,44),27,actor_accent(actor))
	story_paragraph(story_column(Rect2(392,167,510,147)),"",scene[2],false,{},actor,true)
	var rows := dialogue_rows(Rect2(392,322,510,143))
	for index in scene[3].size():
		dialogue_reply(rows,scene[3][index][0],func():
			var line := game.CellarLife.finish_exhibition_talk(game,actor,scene[0],index)
			if line.is_empty(): line = "The conversation could not be saved. You can try again."
			focus_dialogue([{"speaker":actor,"text":line}],"BACK",back))
	button(overlay,"BACK",Rect2(632,491,270,38),back).grab_focus()

func cellar_bus(back: Callable) -> void:
	var plan := game.CellarLife.record(game,"bus")
	if plan.has("choice"):
		focus_dialogue([{"speaker":"Nell","text":game.CellarLife.bus_outcome(plan.choice).trim_suffix(" — Nell")}],"BACK TO NELL",back)
		return
	if game.CellarLife.bus_ready(game):
		var rows := cellar_story("Nell","The driver says nobody gets off here. Of course they don’t. There isn’t a stop. Hettie’s at the washhouse door with the girls from the late shift. Will you come count with me? Ida’s brother might give some of them a lift if we can’t get the stop.",back)
		var choices := {"count":"Count the people leaving the late shift.","lift":"Ask Ida’s brother what room he has in the van.","alone":"Tell Nell you can’t stay tonight."}
		for choice in choices:
			dialogue_reply(rows,choices[choice],func():
				if game.CellarLife.settle_bus(game,choice):
					cellar_bus(back)
				else: back.call())
		return
	var rows := cellar_story("Nell","They moved the last stop to the market. The laundry girls get off shift just as it pulls away. I asked the depot to try the old stop again. Will you come back to the Cellar on an evening before the meeting? I’d like somebody else there when we count who needs it.",back)
	dialogue_reply(rows,"I can come back before the meeting.",func():
		if game.CellarLife.start_bus(game):
			focus_dialogue([{"speaker":"Nell","text":"Come find me at the bar after work on %s. If you can’t make it, I’ll go to the depot myself." % game.CellarLife.bus_visit_dates(game)}],"BACK TO NELL",back)
		else: back.call())

func cellar_stool(back: Callable) -> void:
	var story := game.CellarLife.record(game,"stool")
	if story.has("choice"):
		var later := game.CellarLife.stool_return(game)
		focus_dialogue([{"speaker":"Dot Pike" if not later.is_empty() else "","text":later if not later.is_empty() else game.CellarLife.stool_outcome(story.choice)}],"BACK TO DOT",back)
		return
	if story.get("stage","") == "asked":
		focus_dialogue([{"speaker":"Dot Pike","text":"Aunt Bea keeps the chalk. Ida can point her out when she’s here. Ask if she’ll give me one hand to call. I’d do it myself, but she’s halfway through counting before I get the words out."}],"BACK TO DOT",back)
		return
	var opening := "I count the practice hands when the stairs are empty."
	if game.apartment().outfit == 4:
		opening = "Stay in those kitchen whites, would you? I want to see if anyone listens when neither of us looks like a paying customer."
	elif game.Wardrobe.garment(game)[2] == 2:
		opening = "That coat’ll get you a chair at the front. If you stand with me, I’d like them to look at me when I call the count."
	var rows := cellar_story("Dot Pike",opening+" Aunt Bea says I’ve got a good head for it, then fetches the chalk out of my hand when the room fills. Would you stay while I call one? If you want, we can ask her to listen after closing first.",back)
	dialogue_reply(rows,"I’ll ask Beatrice to give you a hand to call.",func():
		if game.CellarLife.ask_about_stool(game): cellar_stool(back))

func cellar_stool_meeting(back: Callable) -> void:
	if not game.CellarLife.stool_meeting(game): return
	var rows := cellar_story("Beatrice Pike","Dot asked you, did she? I thought she liked doing the practice hands because it was quiet. She can have my seat. Shall I call her up now, or give her a hand to count after they’ve all gone?",back)
	var choices := {"public":"Stand by while Dot calls a hand to the room.","quiet":"Suggest a trial just for Dot and Beatrice after closing.","decline":"Let Dot decide how to ask Beatrice."}
	for choice in choices:
		dialogue_reply(rows,choices[choice],func():
			if not game.CellarLife.settle_stool(game,choice):
				back.call()
				return
			var exchange: Array = []
			match choice:
				"public":
					exchange = [{"speaker":"Dot Pike","text":"Two for Big Cassino. Yes, two. I counted the pack before I fetched your cups."},
						{"speaker":"Beatrice Pike","text":"I was going to shout it down for you. You’ve got the stairs listening already. Take the chalk for the next hand."}]
				"quiet":
					exchange = [{"speaker":"Dot Pike","text":"Aunt Bea, it’s not the sums I’m afraid of getting wrong. It’s the sums in front of you."},
						{"speaker":"Beatrice Pike","text":"Then I’ll sit beside you tomorrow instead of standing over you. You can tell me where I’ve added wrong for a change."}]
				"decline":
					exchange = [{"speaker":"Dot Pike","text":"Ida? Will you stay after closing? I want to call a hand with somebody listening. Let Aunt Bea listen from the kitchen if she likes."}]
			focus_dialogue(exchange,"BACK TO BEATRICE",back))

func cellar_fellowship() -> void:
	var back := draw_circuit.bind(0,"Society")
	if not game.CellarLife.fellowship_ready(game):
		back.call()
		return
	var rows := cellar_story("Hettie Pike","Three of us finish at the laundry after the Fellowship deals. Move the game later and the folk with the early shift won’t see a hand. Dev can carry us the score if we keep it early. What would you do?",back)
	dialogue_reply(rows,"Try one late table each week.",func():
		game.CellarLife.choose_fellowship(game,"late")
		back.call())
	dialogue_reply(rows,"Keep the early table. Ask Dev to bring the score to the laundry.",func():
		game.CellarLife.choose_fellowship(game,"early")
		back.call())

func cellar_supper(back: Callable) -> void:
	var stage: String = game.CellarLife.supper_stage(game)
	if stage == "decision":
		var dinner := game.CellarLife.supper(game)
		if not dinner.get("discussed",false):
			dinner.discussed = true
			save_state()
			if save_error: dinner.erase("discussed")
		var rows := cellar_story("Beatrice Pike","Ida says feed whoever comes and leave a penny bowl by the pegs. What’s in it pays for the next pot, if there’s enough. Dot says take a week’s money in advance, upstairs where nobody sees. Then I know how many to cook for, and I can set a plate aside. Which would you try?",back)
		for option in [["round","Put a penny bowl by the door. Let everyone eat."],["subscriptions","Let Dot take private subscriptions. Keep one plate free."],["leave","Leave the first supper to Beatrice’s judgement."]]:
			dialogue_reply(rows,option[1],func():
				if game.CellarLife.choose_supper(game,option[0]): cellar_supper(back)
				else: back.call())
		return
	var line := "I started at Mrs Ellis’s boarding house, when six meant seven if the cabman called late. She liked feeding him. She used to tell me off for paying for it out of the kitchen tin. I’ve had both her jobs long enough to understand why."
	if game.apartment().outfit == 4:
		line = "Those whites look as if you’ve worked a pot wash. Do you ever get to eat what you serve? I started at Mrs Ellis’s boarding house. I used to wait for the cabman only because she wouldn’t let me cook for myself."
	if stage == "preparing":
		line = "I’ve placed the order. Come back after I’ve served it and I’ll tell you who stayed to wash their bowl."
	elif stage == "served":
		line = game.CellarLife.supper_result(game.CellarLife.supper(game).choice)
	if stage.is_empty():
		back.call()
		return
	focus_dialogue([{"speaker":"Beatrice Pike","text":line}],"BACK TO BEATRICE",back)

func cellar_date(back: Callable) -> void:
	match game.CellarLife.beatrice_date_stage(game):
		"invite":
			if game.CellarLife.beatrice_date(game,"invite"):
				focus_dialogue([{"speaker":"Beatrice Pike","text":"I can leave the kitchen early next time you’re here. Ask Ida for me on another evening when the Cellar’s open. We’ll have tea upstairs. I’m warning you now, I won’t talk about matches."}],"BACK TO BEATRICE",back)
		"meeting":
			var rows := cellar_story("Beatrice Pike","I bought these cakes where no one knows I can bake. I’d like to do this again. If you ask me to supper, I want to hear where we’re going, not when you expect it on the table. I had enough of that before I had my own kitchen. Do you mind?",back)
			for option in [["together","Come out for supper with me. We’ll both have the evening off."],["friends","I’d like tea and cake again, as friends."]]:
				var reply := dialogue_reply(rows,option[1],func():
					if game.CellarLife.beatrice_date(game,option[0]): cellar_date(back)
					else: back.call())
				if option[0] == "together": QuestIndicators.decision(reply,true)
		"together":
			focus_dialogue([{"speaker":"Beatrice Pike","text":game.CellarLife.beatrice_tea_reply(game)}],"BACK TO BEATRICE",back)
		"friends":
			focus_dialogue([{"speaker":"Beatrice Pike","text":"Yes. You choose the cakes next time and I’ll bring a different story. I know one about Mrs Ellis and a man who tried to pay his board in ferrets."}],"BACK TO BEATRICE",back)
		"parted":
			focus_dialogue([{"speaker":"Beatrice Pike","text":"There’s a pot on if you want a cup. I’ve kept our table by the bridge for my evening off. I’d like to go there on my own for a little while."}],"BACK TO BEATRICE",back)
		_: back.call()

func show_bess_ticket() -> void:
	if not game.Asylum.advance_job(game,4): return
	var reply := "That’s my sister’s coat. Our landlady took her other one for rent. Look, my half fits the tear. I’ll sign the back. Tell the Asylum she wants the coat, but she doesn’t want her address on their list."
	if game.Social.refuses(game,"Bess Snow") or not game.BlueNote.bess_boundary(game).is_empty():
		reply = "That’s my sister’s coat. I’ll sign for her and leave the address blank. Take this back to the Asylum. Anything else can wait."
	focus_dialogue([{"speaker":"Bess Snow","text":reply}],"BACK TO SERVICE",draw_staff.bind(true))

func draw_staff(server: bool, reply := "", voice := "", direct := false, return_topic := "") -> void:
	if not server and game.story_available() and game.match_in_progress():
		confirm_leave_match("","bar")
		return
	if game.is_classic() or not game.drinks_enabled(): return
	clear(overlay)
	var crew: Dictionary = game.staff.crew(game)
	var speaker: String = crew.server if server else crew.bar
	var coat_ticket: bool = speaker == "Bess Snow" and game.Asylum.can_show_coat_ticket(game)
	var staff_address: String = game.staff.workplace(game)
	var on_shift := game.at_night_post(speaker,staff_address)
	if on_shift: game.NightRoster.see(game,speaker,staff_address)
	var unavailable := not on_shift or refuse_conversation(speaker,close_collection)
	if unavailable:
		if not on_shift:
			focus_dialogue([{"text":"%s isn’t here tonight." % Emphasis.Speech.display_name(speaker)}],"BACK TO TABLE",close_collection)
		var other: String = crew.bar if server else crew.server
		if game.at_night_post(other,staff_address) and not game.Social.refuses(game,other):
			var next := button(overlay,"VISIT BAR" if server else "FIND SERVER",Rect2(395,472,235,40),draw_staff.bind(not server))
			next.tooltip_text = "Speak to " + other
		if not server and game.story_available() and game.venue().id == "jazz":
			var job := game.BlueNote.book(game)
			if job.has("route") and not job.has("recovered") and not job.has("request_closed"):
				button(overlay,"Go to the parcels window",Rect2(395,430,235,36),blue_note_window)
			elif not job.has("request_closed") and game.Requests.local_present(game,"leon"):
				button(overlay,"LEON’S TRUMPET",Rect2(395,430,235,36),draw_blue_note)
		if coat_ticket:
			button(overlay,"Show Bess the half-ticket",Rect2(392,420,345,39),show_bess_ticket).grab_focus()
		return
	conversation_stage(speaker)
	label_at(overlay,"TABLE SERVICE" if server else "AT THE BAR",Rect2(392,89,505,24),16,GOLD)
	label_at(overlay,speaker,Rect2(392,119,508,45),30)
	var topics := preload("res://scripts/staff_topics.gd").new()
	topics.setup(dialogue_rows(Rect2(392,280,515,183)))
	var replies := topics.main
	wash_ticket_reply(replies,speaker,draw_staff.bind(server))
	clock_case_reply(replies,speaker,draw_staff.bind(server))
	local_case_replies(replies,speaker,draw_staff.bind(server))
	ringside_reply(replies,speaker,draw_staff.bind(server))
	if game.BlueNote.discussion(game,speaker):
		dialogue_reply(replies,"What did the carrier bring in for the band?",blue_note_delivery_account.bind(speaker,server))
	crate_investigation_reply(replies,speaker,draw_staff.bind(server))
	if not server and reply.is_empty(): preload("res://scripts/campaign_lessons.gd").inline_tip(game,topics.people,"bar")
	if game.story_available() and not game.Household.distant(game,speaker):
		var enquiry := dialogue_reply(topics.room,"Can I ask you about this place?",staff_enquiries.bind(speaker,server))
		if staff_questions(speaker,server).all(func(q): return DialogueTopics.read_before(game,speaker,game.Ninth.display(game,q[0]),q[1])):
			DialogueTopics.muted(enquiry,"You have heard these answers. You can ask again.")
	if not server and game.CellarLife.contact(game,"Nell"):
		dialogue_reply(topics.people,"Speak to Nell",off_duty_conversation.bind("Nell",draw_staff.bind(false)))
	if not server and game.off_duty_contact("Beatrice Pike",staff_address):
		dialogue_reply(topics.people,"Speak to Beatrice Pike",off_duty_conversation.bind("Beatrice Pike",draw_staff.bind(false)))
	var small_talk := [] if game.match_in_progress() else game.personal_conversation(speaker)
	if not small_talk.is_empty():
		dialogue_reply(replies,small_talk[0],talk_personally.bind(speaker,draw_staff.bind(server)))
	if speaker == "Dot Pike" and game.CellarLife.contact(game,speaker):
		if game.CellarLife.available(game,"stool") or game.CellarLife.record(game,"stool").get("stage","") in ["asked","settled"]:
			dialogue_reply(replies,"Talk to Dot about calling the score.",cellar_stool.bind(draw_staff.bind(server)))
	var date_memory := game.CellarLife.staff_date_memory(game,speaker)
	if not date_memory.is_empty():
		var topic := "Ask about the operetta." if speaker == "Ida Sill" else "Ask Dot about the walk home."
		dialogue_reply(replies,topic,func():
			focus_dialogue([{"speaker":speaker,"text":date_memory}],"BACK",draw_staff.bind(server)))
	if speaker == "Vi Croft" and game.CellarLife.enabled(game):
		var depot := game.CellarLife.rail_notice(game)
		if not depot.is_empty():
			dialogue_reply(replies,"Has there been news from the bus depot?",draw_staff.bind(false,depot,speaker,true))
	if coat_ticket: dialogue_reply(replies,"Show Bess the half-ticket from the Asylum.",show_bess_ticket)
	blue_note_social_replies(replies,speaker,draw_staff.bind(server))
	night_mail_social_replies(replies,speaker,draw_staff.bind(server))
	if not server and not game.statements.room_changes(game).is_empty():
		dialogue_reply(topics.room,"LOOK AROUND",draw_room_changes).tooltip_text = "See what has changed here since the statements were filed."
	var guest := game.guests.present(game)
	if not server and guest != "":
		var visitor := dialogue_reply(topics.people,game.guests.cast[guest].name,draw_engagement.bind(guest))
		visitor.tooltip_text = "Speak privately or play a heads-up deal."
	elif not server:
		var caller := game.guests.waiting_rematch(game)
		if caller != "":
			dialogue_reply(topics.people,"CALL FOR A REMATCH",func():
				if game.guests.call_back(game,caller):
					save_state()
					draw_engagement(caller)).tooltip_text = "Send the calling card left by " + str(game.guests.cast[caller].name)
	if not server and game.story_available() and game.apartment().has("upset_wire") and game.venue().id != game.apartment().upset_wire.venue:
		var report: Dictionary = game.apartment().upset_wire
		var wire := "You were the one who beat %s? My regulars laid out your %s taking %s on this very counter." % [report.opponent,report.play.card,report.play.taken]
		staff_enquiry(topics.room,speaker,"THE SPORTS WIRE",wire,draw_staff.bind(false,wire,speaker,true),"Ask what the regulars remember of your match.")
	if not server:
		if game.Harbour.custom_ready(game):
			dialogue_reply(replies,game.Harbour.CUSTOMS[game.venue().id][1],keep_room_custom)
		if game.Following.enabled(game) and game.venue().id == "boiler" and game.SailLoft.book(game).has("gift") and not game.SailLoft.book(game).get("shown",false):
			dialogue_reply(replies,"Show Gus May’s brass twelve.",func():
				var answer: String = game.SailLoft.show_check(game)
				save_state()
				draw_staff(false,answer))
		var watcher: String = game.Following.Supporters.spectator(game)
		if watcher != "":
			dialogue_reply(topics.people,"Look for "+watcher+" at the rail",show_supporter.bind(watcher))
		for who in game.Following.REGULARS:
			if game.Following.available(game,who):
				dialogue_reply(topics.people,"Speak to "+who,draw_circuit_regular.bind(who)).tooltip_text = "Join the conversation at the rail"
		var contact: String = game.Following.contact(game)
		if contact != "":
			dialogue_reply(replies,"Who claims the grey umbrella?" if contact == "grey_umbrella" else "When are the sealed returns collected?",circuit_contact.bind(contact))
	if game.Following.enabled(game):
		var season: int = game.Harbour.phase(game)
		var address: String = game.venue().id
		if not server and address in ["cellar","carriage"] and not game.Harbour.book(game).get("saw_sort",false):
			dialogue_reply(topics.room,"Look at the hand-corrected fixture card.",func():
				game.Harbour.book(game).saw_sort = true
				save_state()
				draw_staff(false,"See the seven? The foot broke off the printer's sort. His apprentice dips a nib in violet ink and puts a foot on every one. That's a whole afternoon on the seventh.",speaker,true))
		if not server and season >= 0 and address in ["cellar","boiler"]:
			var argument := "Mercer had to leave something. Could she have built instead? Only if she held the capturing card. Show me her hand before you call it a blunder." if address == "cellar" else "Finch kept the other two. All the clever building in the world won't bring Little Cassino back after that."
			if season == 3:
				argument = "Mercer counted both nines. The laundry stood up before she even reached for hers." if address == "cellar" else "Finch had a nine to cover the build. Perfectly sound play. Mercer having one too doesn't make Finch a fool."
			dialogue_reply(topics.room,"What did you make of Finch and Mercer?",draw_staff.bind(false,argument,speaker,true))
		if server and not game.Harbour.local_title(game).is_empty() and (game.staff.delivered(game) or game.circuit_file().get("service_accounts",{}).has(address)):
			dialogue_reply(topics.room,"What did the sports desk miss?",draw_staff.bind(true,game.Harbour.server_line(game),speaker,true))
	var line := reply
	if line.is_empty():
		if not server:
			line = crew.welcome
			if game.story_available() and game.venue().id == "boiler":
				line = "Finch by two, did you hear? The lad at the hatch has it down as three. I've sent him back to count on his fingers." if game.Evening.book(game).has("final") else "Twenty to nineteen. If you want a drink, point at it. They’ll have my hide if I talk over the last hand."
				if speaker == "Gus Vale" and game.Ninth.active(game) and game.revisit_level == 0 and game.progress(game.state.color).cleared < game.state.level and game.circuit_file().get("setbacks",{}).get("boiler",0) > 0:
					var evening := game.Ninth.record(game)
					if not evening.has("gus_saw_result") and not game.Household.distant(game,speaker):
						line = "Saw your name on the scorer’s slip. Mine’s in that book six times before my first win. You want the chair again, I’ll shift my coat."
						evening.gus_saw_result = true
						save_state()
						if save_error: evening.erase("gus_saw_result")
			elif speaker == "Ida Sill" and game.CellarLife.enabled(game) and game.CellarLife.record(game,"stool").get("choice","") == "public":
				line = "Put the cup down a moment. Dot’s doing the count. Beatrice says she can do it from there again tomorrow."
			elif speaker == "Martin Fuse" and game.Ninth.mara_withholds_backing(game):
				line = "Mara told me what you said. There’s a hot plate if you want one. Nobody on shift is going to talk to you about the Palace."
		elif game.staff.delivered(game):
			line = crew.delivery + " " + crew.offer
		elif game.staff.ticket(game):
			line = "I’ve given the bar your ticket. " + crew.offer
		else:
			line = "Pick something from the drinks list and I’ll bring it to your chair."
	var scene_detail := ""
	if reply.is_empty() and not server:
		scene_detail = game.Following.tell(game)
	if server and game.staff.deliveries(game) > int(game.drink_state().get("staff_deliveries_seen", 0)):
		game.drink_state().staff_deliveries_seen = game.staff.deliveries(game)
		save_state()
	var speech := story_column(Rect2(392,176,515,95))
	if reply=="" and game.Household.distant(game,speaker):
		line=game.Household.professional_line()
		scene_detail=""
	elif reply=="" and not server:
		var household: Dictionary=game.Relationships.find(game,game.Relationships.npc_key(game,crew.server))
		if household.get("kind","")=="home" and household.owner!=game.persona_id():
			line+=" "+crew.server+" asked for the early shift. They’re having supper at home with "+game.Relationships.player_name(game,household.owner)+"."
	var crate_update := CrateInvestigation.say_after(game,speaker)
	if reply.is_empty() and speaker == WashTicket.CARRIER and WashTicket.record(game).get("roy_blamed",false):
		line = "I’m on glass duty now. The Palace tells me laundry delivery was extra pay, so it doesn’t count as a cut. Try telling that to my landlord."
	if reply.is_empty() and not crate_update.is_empty(): line = crate_update
	if reply.is_empty() and speaker == "Otto Reed" and game.BlueNote.book(game).get("otto_named",false):
		line = "I’ve left the shelf behind me clear. After what you told the station, any case a porter brings has to go straight to Pike."
	if reply.is_empty() and speaker == ClockCase.SERVER and ClockCase.record(game).get("leo_blamed",false):
		line = "I’ve got the same trays, but they took my voucher round away after your account. Two extra wages a week, gone. Ask the office who got it if you want somebody’s name."
	if reply.is_empty():
		var greeting := game.contact_greeting(speaker,staff_address,line)
		if not greeting.is_empty():
			if not server and line == crew.welcome: line = greeting
			else: story_paragraph(speech,"",greeting,false,{},speaker,true)
	story_paragraph(speech,"",line,false,{},speaker if voice.is_empty() else voice,direct or reply.is_empty())
	if not scene_detail.is_empty():
		story_paragraph(speech,"",scene_detail,false,{},speaker)
		game.Following.observe_setting(game)
	if not server:
		var packet := ScoreStudy.entry_for(game.Overseas.POSTAL_ID)
		if ScoreStudy.offered(game,packet) and not game.profile.get("score_puzzles",{}).get(packet.id,{}).get("solved",false):
			dialogue_reply(topics.cards,"May I see Verbeeck’s sealed sheet?",study_invitation.bind(packet,speaker,draw_staff.bind(false)))
		if game.Overseas.bandstand(game):
			dialogue_reply(topics.room,"Listen to the visiting pianist.",listen_to_coda.bind(draw_staff.bind(false)))
		var study := ScoreStudy.next_offer(game)
		if not study.is_empty():
			dialogue_reply(topics.cards,"Ask about the cards set out for a puzzle.",study_invitation.bind(study,speaker,draw_staff.bind(false)))
	if reply=="" and not game.state.get("lantern_interrupted",false) and not (speaker=="Bess Snow" and game.Asylum.stage(game)==4):
		personal_aside(replies,speaker,draw_staff.bind(server),staff_address)
	var choices: Dictionary = game.staff.options(game, server)
	for action in choices:
		var act := str(action)
		var caption: String = choices[action]
		var subject := topics.room if act in ["background","rumour"] or act.begins_with("address/") else replies if act in ["quest","reminder","voucher","ticket","account","copy"] else topics.cards
		var fact: String = game.staff.information(game,crew,act)
		if not fact.is_empty():
			staff_enquiry(subject,speaker,caption,fact,draw_staff.bind(server,fact,speaker,true))
			continue
		var choose := func():
			var answer: String = game.staff.respond(game,server,act)
			save_state()
			var is_speech := act.begins_with("address/") or act in ["rumour","tip","comp","quest","reminder","voucher"]
			draw_staff(server,answer,speaker,is_speech)
		if act == "rumour":
			staff_enquiry(subject,speaker,caption,crew.rumour,choose)
		else:
			dialogue_reply(subject,caption,choose)
	var service_site: String = game.staff.site(game)
	if game.story_available() and game.circuit_file().get("service_accounts",{}).get(service_site) == "signed":
		var witness: String = game.staff.accounts[service_site].witness
		if game.statements.available(game,witness):
			dialogue_reply(replies,"Read the signed account · " + str(game.statements.cases[witness].title),open_witness_statements.bind(game.statements.cases[witness].district,draw_staff.bind(server),witness))
	var drinks_list := button(overlay, "DRINKS LIST", Rect2(381,496,155,32),
		begin_drink_list.bind(draw_staff.bind(server,reply,voice,direct),"BACK TO SERVER" if server else "BACK TO BAR"))
	configure_drinks_button(drinks_list)
	var colleague: String = crew.bar if server else crew.server
	if game.at_night_post(colleague,staff_address):
		dialogue_reply(topics.people,"Speak to "+colleague,visit_bar if server else draw_staff.bind(true))
	var company := button(overlay,"PEOPLE HERE",Rect2(546,496,156,32),topics.open.bind(topics.people))
	company.tooltip_text = "Find the staff and patrons who are here this evening."
	var waiting: bool = game.state.get("awaiting_seat",false)
	button(overlay,"BACK TO VENUE" if waiting else "RETURN TO TABLE",Rect2(712,496,205,32),close_collection).tooltip_text = "Return to the venue floor." if waiting else "Resume the current deal."

	var site: String = game.venue().id
	if not server and game.off_duty_cast(site).any(func(actor): return game.off_duty_contact(actor,site)):
		dialogue_reply(topics.people,"Who’s free to talk between deals?",off_duty_patrons).tooltip_text = "Speak to people who have a moment away from their work."
	if game.lantern_interview_available(site) and server == (site == "speakeasy"):
		var lead: Array = game.LANTERN_INQUIRY[site]
		var filed := game.LANTERN_STAGES.find(site) < int(game.apartment().get("lantern_inquiry",0))
		var caption: String = game.LANTERN_REVISITS[site][0] if filed else lead[1]
		dialogue_reply(replies,caption,func():
			if not game.file_lantern_interview(site): return
			clear(overlay)
			conversation_stage(lead[0])
			label_at(overlay,lead[0],Rect2(392,94,510,44),27,GOLD)
			var body := story_column(Rect2(392,151,511,310))
			story_paragraph(body,"The Lantern counterfoil",game.LANTERN_REVISITS[site][1] if filed else lead[2])
			story_paragraph(body,"In your journal",game.lantern_inquiry_note())
			button(overlay,"BACK TO SERVICE",Rect2(629,493,275,38),draw_staff.bind(server)).grab_focus()).tooltip_text = "Follow the lead from the Paper Lantern."
	if game.story_available() and game.venue().id == "speakeasy" and not game.Ninth.active(game) and game.apartment().has("lantern_raid_night") and not game.lantern_closed():
		var account := "I had the till counted before the constable got his hat off. He still wrote ‘attempted robbery’. Our bookbinder was the only one who asked what colour the torn edge was." if not server else "They asked for a child’s fare. A child doesn’t go on our guest list. I keep wondering who put a tram ticket in that book, and who watched them do it."
		if game.apartment().get("lantern_inquiry",0) == 3:
			account = "Silas sent word about his carbon. That’s why she left my till alone. All that money on the floor, and the thing worth taking was a receipt."
			if server: account = "That scrap off the felt led all the way to the Witness Room. Pearl’s given me a dry envelope for anything else I find."
		staff_enquiry(replies,speaker,"THE RAID",account,draw_staff.bind(server,account),"Ask about the search during the postponed deal.")
	if game.Ninth.active(game) and game.venue().id == "speakeasy" and game.Ninth.raid_known(game) and not game.lantern_closed():
		var account: String = game.Ninth.lantern_staff_account(game,speaker)
		if not account.is_empty():
			staff_enquiry(replies,speaker,"THE RAID",account,draw_staff.bind(server,account),"Ask what the staff saw during the raid.")

	if not server and game.story_available() and game.venue().id == "boiler":
		var pass_job := game.Evening.book(game)
		if (pass_job.get("offer_reply","") == "accepted" or pass_job.get("request_started",false)) and not pass_job.has("pass_checked") and not pass_job.has("choice") and not pass_job.has("request_closed"):
			dialogue_reply(replies,"Compare Marnie’s pass with a passenger ticket.",func():
				if game.Evening.check_pass(game,"bar"):
					draw_staff(false,"Here’s mine from this morning. See the round hole by the fare? Your friend’s got a square one. That admits a trunk to the luggage van. She’d have to ride in it.",speaker,true))
	if not server and game.Requests.local_present(game,"marnie") and (not game.Evening.book(game).has("request_closed") or game.Evening.book(game).has("choice")):
		dialogue_reply(replies,"ASK MARNIE" if game.apartment().mail.has("arches_pass") else "MARNIE’S PASS",draw_boiler_pass).tooltip_text = "Talk to Marnie beside the match wireless."

	if not server and game.story_available() and game.venue().id == "jazz":
		var trumpet := game.BlueNote.book(game)
		if trumpet.has("route") and not trumpet.has("request_closed") and not trumpet.has("recovered"):
			dialogue_reply(replies,"Go to the parcels window beside the bar.",blue_note_window)
	if not server and game.Requests.local_present(game,"leon") and not game.BlueNote.book(game).has("request_closed"):
		dialogue_reply(replies,"LEON’S TRUMPET",draw_blue_note).tooltip_text = "Speak to the trumpet player about the missing instrument."

	if game.NightMail.at_bar(game):
		var cutting := game.NightMail.book(game)
		if (not server and game.Requests.local_present(game,"mae") and not cutting.get("settled",false)) or (server and cutting.has("route")):
			dialogue_reply(replies,"ASK ABOUT THE KING" if server else "THE DISPUTED SWEEP",draw_disputed_capture.bind(server)).tooltip_text = "Show Leo the cutting." if server else "See the cards Mae has laid out on the bar."

	if not server and speaker == "Martin Fuse" and game.PrivateAccess.can_ask_directions(game):
		dialogue_reply(topics.room,"Where do the locksmiths play?",func():
			if game.PrivateAccess.discover(game):
				draw_staff(false,"Behind that short door at the end of the bar. They call it the Key Cupboard. Percy checks the names himself.",speaker,true,"room")
			else:
				draw_staff(false,"The directions couldn’t be saved. Ask again.",speaker,true,"room"))
	if not server and speaker == "Martin Fuse" and game.PrivateAccess.can_learn(game):
		dialogue_reply(topics.room,"What should I say to Percy at the Key Cupboard?",func():
			if game.PrivateAccess.teach(game):
				draw_staff(false,"Say ‘%s’ when Percy asks. That only gets you past the door. The scorer still has to invite you." % game.PrivateAccess.PASSWORD,speaker,true,"room")
			else:
				draw_staff(false,"The phrase couldn’t be saved. Ask again.",speaker,true,"room"))
	elif not server and speaker == "Martin Fuse" and game.PrivateAccess.can_offer_favour(game):
		var favour := dialogue_reply(topics.room,"Persuasion · Offer %d credits for a word with Percy." % game.PrivateAccess.FAVOUR_OFFER,func():
			if game.PrivateAccess.offer_favour(game):
				draw_staff(false,"Put your money away. Percy lets me carry the keys because I don’t sell what goes on behind his door. If you want his chair, win it.",speaker,true,"room")
			else:
				draw_staff(false,"The conversation couldn’t be saved. Try again.",speaker,true,"room"))
		preload("res://scripts/statement_panel.gd").style_reply(favour,"Persuasion")
		favour.disabled = game.progress(game.state.color).credits < game.PrivateAccess.FAVOUR_OFFER
		favour.tooltip_text = "You only pay if Martin accepts." if not favour.disabled else "You need %d credits to make this offer." % game.PrivateAccess.FAVOUR_OFFER
	preparation_reply(topics.room,speaker,draw_staff.bind(server,reply,voice,direct,"room"))
	rumour_choice(topics.room,speaker,draw_staff.bind(server,reply,voice,direct,"room"))
	challenge_reply(replies,speaker)
	var room_subject: Button
	for pair in [[topics.room,"About the bar and its regulars"],[topics.cards,"Cards and favours"]]:
		if pair[0].get_child_count():
			var subject := dialogue_reply(replies,pair[1],topics.open.bind(pair[0]))
			if pair[0] == topics.room: room_subject = subject
	company.disabled = topics.people.get_child_count() == 0
	if company.disabled: company.tooltip_text = "No other patrons or staff are free to talk here."
	for group in [topics.room,topics.people,topics.cards]:
		dialogue_reply(group,"← Back to the conversation",topics.open.bind(replies))
	for option: Node in replies.get_children():
		if option is Button and not option.disabled:
			option.grab_focus()
			break
	if return_topic == "room" and room_subject:
		room_subject.grab_focus()
		topics.open(topics.room)

func back_from_local_request(server := false) -> void:
	if overlay.has_meta("local_request_return"):
		var return_to: Callable = overlay.get_meta("local_request_return").callback
		overlay.remove_meta("local_request_return")
		return_to.call()
	elif overlay.has_meta("local_request_from_log"):
		overlay.remove_meta("local_request_from_log")
		draw_campaign_journal(close_collection)
	else:
		draw_staff(server)

func local_request_back_label(server := false) -> String:
	if overlay.has_meta("local_request_return"): return overlay.get_meta("local_request_return").label
	if overlay.has_meta("local_request_from_log"): return "BACK TO REQUESTS"
	return "BACK TO SERVICE" if server else "BACK TO BAR"

func local_offer(kind: String, resume: Callable, clarify := false) -> void:
	var offer: Dictionary = game.Requests.LOCAL_OFFERS[kind]
	var record := game.Requests.local_record(game,kind)
	clear(overlay)
	conversation_stage(offer.actor)
	label_at(overlay,offer.title,Rect2(392,90,510,47),27,GOLD)
	var body := story_column(Rect2(392,146,510,181))
	if not game.Requests.hear_local_offer(game,kind):
		story_paragraph(body,"","This request couldn’t be recorded. You can return to the bar and try again.")
		button(overlay,local_request_back_label(),Rect2(682,495,225,37),back_from_local_request).grab_focus()
		return
	var declined: bool = record.get("offer_reply","") == "declined"
	story_paragraph(body,"",offer.refusal if declined else offer.prompt,false,{},offer.actor,true)
	if clarify: story_paragraph(body,"",offer.terms,false,{},offer.actor,true)
	var rows := dialogue_rows(Rect2(392,337,510,142))
	var accept := dialogue_reply(rows,"I’ve reconsidered" if declined else offer.accept,func():
		if game.Requests.reply_to_local(game,kind,true): resume.call()
		else: story_paragraph(body,"","The answer could not be saved. Try again."))
	accept.grab_focus()
	if not clarify:
		dialogue_reply(rows,"What would helping involve?",local_offer.bind(kind,resume,true))
	if not declined:
		dialogue_reply(rows,"Decline for now",func():
			if game.Requests.reply_to_local(game,kind,false): local_offer(kind,resume)
			else: story_paragraph(body,"","The answer could not be saved. Try again."))
	button(overlay,local_request_back_label(),Rect2(682,495,225,37),back_from_local_request)

func draw_disputed_capture(server: bool, correction := "", consulting := false) -> void:
	if not server and not game.Requests.local_present(game,"mae"):
		focus_dialogue([{"text":"Mae isn’t free for the disputed sweep tonight. Come back when she’s on the Night Mail."}],local_request_back_label(),back_from_local_request)
		return
	clear(overlay)
	conversation_stage("Leo Birch" if server else "Mae Orr")
	var job := game.NightMail.book(game)
	if not server and not job.has("route") and job.get("offer_reply","") != "accepted":
		local_offer("mae",draw_disputed_capture.bind(false))
		return
	var title := "Leo Birch · The tray" if server else "Mae Orr · The disputed sweep"
	label_at(overlay,title,Rect2(392,84,515,45),26,GOLD)
	var column := story_column(Rect2(392,139,515,141 if not server and not job.has("route") else 275))
	if server:
		game.NightMail.interview(game)
		if not job.get("heard",false):
			var refusal := game.Social.refusal(game,"Leo Birch") if game.Social.refuses(game,"Leo Birch") else "Leo hasn’t filed an account. You can ask him again."
			story_paragraph(column,"Beside the service hatch",refusal)
			button(overlay,"BACK",Rect2(682,495,225,37),draw_staff.bind(true)).grab_focus()
			return
		story_paragraph(column,"Beside the service hatch",game.NightMail.leos_account(game))
		if not job.get("settled",false): story_paragraph(column,"Leo’s request","‘Take Mae’s cutting to the purser. I’d like my name kept out of the papers. What you tell the scorer is up to you.’",false,{},"Leo Birch")
		story_paragraph(column,"In your journal",game.NightMail.journal(game))
		if game.NightMail.can_reconstruct(game):
			dialogue_reply(column,"Lay the hand out with Leo.",leo_practice)
	elif job.has("route"):
		story_paragraph(column,"The fold in the paper",game.NightMail.INTRO[job.route] if job.route != "reader" else "Mae folds the cutting around the king. ‘Leo saw where this finished. Take that to him before the late edition goes to bed.’")
		story_paragraph(column,"In your journal",game.NightMail.journal(game))
	else:
		var question := "Which card stayed on the cloth?" if correction.is_empty() else correction
		story_paragraph(column,"Last hand of the railway cup","“Five takes the two and the three. We printed one for Little Cassino, one for a sweep. That put Alice behind, twenty-one to twenty.” Mae lays out the hand. “" + question + "”")
		var source: Array = game.NightMail.SOURCES.get(game.NightMail.find_route(game),[])
		if not source.is_empty():
			if consulting: story_paragraph(column,"At the service hatch",source[1])
			else: button(overlay,source[0],Rect2(382,495,287,37),draw_disputed_capture.bind(false,correction,true))
		label_at(overlay,"MAE PLAYED",Rect2(394,287,129,25),15,GOLD,true)
		card_widget(overlay,game.NightMail.FIVE,Vector2(443,392),1.45,false)
		label_at(overlay,"ON THE TABLE",Rect2(541,287,330,25),15,GOLD,true)
		for i in 3:
			var card: Dictionary = game.NightMail.FELT[i]
			var inspect := card_widget(overlay,card,Vector2(576+i*133,392),1.45,false,func():
				if game.NightMail.take_cutting(game,card.id):
					save_state()
					draw_disputed_capture(false)
				else:
					draw_disputed_capture(false,"That pair went into her pocket. What did she leave behind?"))
			inspect.tooltip_text = "Point to the " + Rules.card_name(card)
	if server or job.has("route"):
		rumour_choice(dialogue_rows(Rect2(392,447,515,33)),"Leo Birch" if server else "Mae Orr",draw_disputed_capture.bind(server,correction,consulting))
	button(overlay,local_request_back_label(server),Rect2(682,495,225,37),back_from_local_request.bind(server))

func leo_practice(picks := [], response := "", done := false) -> void:
	var source = game.NightMail
	if not source.can_reconstruct(game): return
	clear(overlay)
	conversation_stage("Leo Birch")
	label_at(overlay,"Leo’s tray",Rect2(390,88,510,40),26,GOLD)
	var column := story_column(Rect2(390,141,512,135))
	story_paragraph(column,"",response if response!="" else "‘Be the scorer for a minute. Here’s Mae’s five. Touch the cards she took, then make the capture. I’ll lift the tray.’",false,{},"Leo Birch")
	card_widget(overlay,source.FIVE,Vector2(433,335),1.05,false)
	for i in source.FELT.size():
		var card: Dictionary = source.FELT[i]
		if done and picks.has(card): continue
		var choose := func():
			var next := picks.duplicate()
			if next.has(card): next.erase(card)
			else: next.append(card)
			leo_practice(next)
		var tile := card_widget(overlay,card,Vector2(579+104*i,335),1.05,picks.has(card),choose)
		tile.disabled=done
	if not done:
		button(overlay,"MAKE THE CAPTURE",Rect2(389,414,245,38),func():
			if not Rules.capture(source.FIVE,picks):
				leo_practice(picks,"‘The five can take a five or a sum of five. Try laying just those cards on my tray.’")
			else: finish_leo_hand(picks,false)).grab_focus()
		button(overlay,"SHOW ME, LEO",Rect2(644,414,249,38),finish_leo_hand.bind(source.FELT.slice(0,2),true))
	button(overlay,"BACK TO SERVICE",Rect2(646,484,247,38),draw_disputed_capture.bind(true))

func finish_leo_hand(picks: Array, assisted: bool) -> void:
	if game.NightMail.prove_hand(game,picks,assisted):
		leo_practice(picks,"Leo slides the two and three under Mae’s five. The king stays put. ‘One point for Little Cassino. Nothing for a sweep. Twenty apiece. I’ll lend you the cards if you want to show the purser.’",true)
	else: leo_practice(picks,"The demonstration could not be recorded. Try again.")

func blue_note_delivery_account(actor: String, server: bool) -> void:
	var copy := game.BlueNote.take_account(game,actor)
	if copy.is_empty(): copy = "I couldn’t put that on record. Come and ask again."
	focus_dialogue([{"speaker":actor,"text":copy}],"BACK",draw_staff.bind(server))

func blue_note_clerk_account(amend: bool) -> void:
	var copy := game.BlueNote.take_account(game,"Lenox Pike",amend)
	if copy.is_empty(): copy = "I couldn’t write the account down. Ask again."
	focus_dialogue([{"speaker":"Lenox Pike","text":copy}],"BACK TO THE WINDOW",blue_note_window)

func inspect_blue_note_horns() -> void:
	var copy := game.BlueNote.inspect_horns(game)
	if copy.is_empty(): copy = "The inspection wasn’t recorded. Try again at the window."
	focus_dialogue([{"text":copy}],"BACK TO THE WINDOW",blue_note_window)

func read_blue_note_docket() -> void:
	var copy := game.BlueNote.take_account(game,"Carrier’s docket")
	if copy.is_empty(): copy = "The docket wasn’t recorded. Try again at the window."
	focus_dialogue([{"text":copy}],"BACK TO THE WINDOW",blue_note_window)

func draw_blue_note_inquiry() -> void:
	var job := game.BlueNote.book(game)
	clear(overlay)
	var replies := cellar_story("Lenox Pike","Pike lifts the hatch grille. Two black cases stand against the shelf. The band’s second set is about to start.",back_from_local_request)
	if not job.has("clerk"):
		dialogue_reply(replies,"Why won’t you release Leon’s case?",blue_note_clerk_account.bind(false))
	elif not job.has("otto"):
		story_paragraph(replies,"Pike’s account",job.clerk,false,{},"Lenox Pike")
		if game.BlueNote.delivery_source(game).is_empty():
			dialogue_reply(replies,"May I see the carrier’s docket?",read_blue_note_docket)
	else:
		if not job.has("amendment"):
			var counterpoint := "The carrier’s docket lists both cases at Hatch Four." if job.delivery_witness == "Carrier’s docket" else "%s saw H4 on both labels. Could it mean the hatch?" % job.get("delivery_witness","Otto Reed")
			dialogue_reply(replies,counterpoint,blue_note_clerk_account.bind(true))
		else:
			dialogue_reply(replies,"Check the serial numbers under both bells.",inspect_blue_note_horns)
		dialogue_reply(replies,"Give Pike your account of the two cases.",report_blue_note_findings.bind([]))

func report_blue_note_findings(findings: Array) -> void:
	var step := findings.size()
	var questions: Array = game.BlueNote.QUESTIONS
	if step < questions.size():
		var question: Array = questions[step]
		var replies := cellar_story("Lenox Pike",question[0],blue_note_window)
		for answer in question[1].size():
			dialogue_reply(replies,question[1][answer],report_blue_note_findings.bind(findings+[answer]))
		return
	var replies := cellar_story("Lenox Pike","Will you have me enter a complaint, issue the release under my own name or leave both cases here?",blue_note_window)
	critical_badge(Vector2(878,101))
	for choice: String in game.BlueNote.DISPOSITIONS:
		dialogue_reply(replies,game.BlueNote.DISPOSITIONS[choice],finish_blue_note_findings.bind(findings,choice))

func finish_blue_note_findings(findings: Array, choice: String) -> void:
	if not game.BlueNote.file_findings(game,findings,choice):
		focus_dialogue([{"speaker":"Lenox Pike","text":"I couldn’t save that account. Ask again at the window."}],"BACK TO THE WINDOW",blue_note_window)
		return
	var job := game.BlueNote.book(game)
	var copy: String = job.finding_result
	if job.bonus > 0: copy += " The receipts clerk paid %d credits for the findings you could support." % job.bonus
	focus_dialogue([{"speaker":"Lenox Pike","text":copy}],"BACK TO BAR",draw_staff.bind(false))

func draw_blue_note() -> void:
	if game.BlueNote.book(game).has("request_closed"): return
	var job := game.BlueNote.book(game)
	if not job.has("route") and job.get("offer_reply","") != "accepted":
		local_offer("leon",draw_blue_note)
		return
	game.BlueNote.begin(game)
	if not job.has("route"):
		focus_dialogue([{"speaker":"Leon Bellamy","text":"I couldn’t save the request. Ask me again."}],local_request_back_label(),back_from_local_request)
		return
	var route: Dictionary = game.BlueNote.ROUTES[job.route]
	clear(overlay)
	conversation_stage("Leon Bellamy")
	label_at(overlay,"The second set",Rect2(392,90,510,48),28,GOLD)
	var column := story_column(Rect2(392,154,510,175))
	if job.has("recovered"):
		var settled: String = route.outcome if job.recovered else "Leon lays two spoons across his knee. Pearl calls a number he can play with those. His empty chair waits beside the piano."
		story_paragraph(column,"On the bandstand",job.get("finding_result",settled))
	elif game.BlueNote.inquiry_active(game):
		story_paragraph(column,"Leon Bellamy",job.leon,false,{},"Leon Bellamy",true)
	else:
		story_paragraph(column,"Leon Bellamy","The parcels window is just past the bar. I’ll bring my band ticket. Could you speak to the clerk? I’ve asked twice and he says it’ll take more than my name to get the case released.",false,{},"Leon Bellamy",true)
	rumour_choice(dialogue_rows(Rect2(392,413,510,33)),"Leon Bellamy",draw_blue_note)
	button(overlay,local_request_back_label(),Rect2(671,495,229,37),back_from_local_request)

func blue_note_window() -> void:
	var job := game.BlueNote.book(game)
	if not game.story_available() or game.venue().id != "jazz" or not job.has("route") or job.has("recovered") or job.has("request_closed"): return
	if not job.get("at_hatch",false):
		job.at_hatch = true
		if game.save() != OK:
			job.erase("at_hatch")
			game.capture_snapshot()
			return
	if game.BlueNote.inquiry_active(game):
		draw_blue_note_inquiry()
		return
	var route: Dictionary = game.BlueNote.ROUTES[job.route]
	clear(overlay)
	conversation_stage("Leon Bellamy")
	label_at(overlay,"The parcels window",Rect2(392,90,510,48),28,GOLD)
	var column := story_column(Rect2(392,154,510,175))
	story_paragraph(column,"Left luggage","The clerk lifts the grille. Leon lays his band ticket on the counter. "+route.scene)
	column.add_to_group(&"dialogue_requires_answer")
	critical_badge(Vector2(794,104))
	button(overlay,route.action,Rect2(392,354,510,40),func():
		if game.BlueNote.resolve(game,true): save_state()
		draw_blue_note())
	button(overlay,"Leave the case in the clerk’s keeping",Rect2(392,407,510,40),func():
		if game.BlueNote.resolve(game,false): save_state()
		draw_blue_note())

func draw_boiler_pass(advice := "") -> void:
	var ledger := game.Evening.book(game)
	if ledger.has("request_closed") and not ledger.has("choice"): return
	if not ledger.has("choice") and not ledger.get("request_started",false) and ledger.get("offer_reply","") != "accepted":
		local_offer("marnie",draw_boiler_pass)
		return
	game.Evening.book(game).request_started = true
	clear(overlay)
	conversation_stage("Marnie Flint")
	label_at(overlay,"Marnie · Left luggage",Rect2(391,90,500,48),28,GOLD)
	var column := story_column(Rect2(391,152,510,174))
	if ledger.has("choice"):
		var replies := {"warn":"She slips the pass into her cuff. “Give me an envelope. There’s a name I ought to write down for you.”","report":"The porter takes the bundle. Marnie moves her chair to the other end of the bar.","follow":"You memorise the seller’s hat. He usually walks home beneath the last arch."}
		story_paragraph(column,"",game.Evening.RETURN_LINES[ledger.choice] if game.apartment().mail.has("arches_pass") else replies[ledger.choice])
	elif not ledger.has("pass_checked"):
		story_paragraph(column,"Marnie Flint","Hold on to it for me. The bartender came in by train. Ask to see a passenger ticket and put the two side by side. I’d rather know before I hand that fellow my wages.",false,{},"Marnie Flint",true)
		if ledger.get("punch",false): story_paragraph(column,"The conductor’s timetable","You remember the square luggage punch. A ticket from this train will let Marnie see the difference for herself.")
		if game.Evening.travelling_with_nell(game):
			button(overlay,"Ask Nell quietly",Rect2(391,346,508,34),func():
				if game.Evening.check_pass(game,"nell"):
					draw_boiler_pass("Here, use my ticket. Round for a passenger. Marnie’s would get a suitcase through, but they wouldn’t take her."))
	else:
		column.add_to_group(&"dialogue_requires_answer")
		critical_badge(Vector2(878,101))
		story_paragraph(column,"","Marnie holds out a pasteboard pass with a square hole. “His whole bundle’s punched like this. Shall I put it away, or do we tell somebody?”")
		if advice != "": story_paragraph(column,"Nell",advice)
		else: story_paragraph(column,"The tickets","The passenger ticket has a round hole. The square punch on Marnie’s pass is for luggage.")
		var choices := {"warn":"Warn Marnie privately","report":"Call the porter","follow":"Watch the seller on your way home"}
		for i in choices.size():
			var key: String = choices.keys()[i]
			button(overlay,choices[key],Rect2(391,365+i*34,508,31),func():
				if game.Evening.choose(game,key): save_state()
				draw_boiler_pass())
		return
	rumour_choice(dialogue_rows(Rect2(391,365,508,33)),"Marnie Flint",draw_boiler_pass.bind(advice))
	button(overlay,local_request_back_label(),Rect2(671,494,229,33),back_from_local_request)

func draw_room_changes() -> void:
	clear(overlay)
	panel(overlay, Rect2(108, 65, 745, 470), DARK, GOLD, 2)
	label_at(overlay, game.venue().name, Rect2(136, 85, 675, 44), 27, GOLD)
	var body := story_column(Rect2(136, 145, 675, 295))
	for change in game.statements.room_changes(game):
		story_paragraph(body, change.case_title, change.text)
		game.circuit_file().get_or_add("story_heard", {})[change.memory] = true
	save_state()
	button(overlay, "BACK TO THE BAR", Rect2(612, 465, 204, 37), func(): draw_staff(false))

func draw_menu_item(menu: GridContainer, drink: Dictionary) -> void:
	var message := game.can_order_drink(drink.id, voucher_menu)
	var delay := game.drink_delay(drink, voucher_menu)
	var duration := game.drink_duration(drink, voucher_menu)
	var arrival := "Served in %d round%s" % [delay,"" if delay == 1 else "s"]
	if delay == 0:
		arrival = "Served on seating" if game.state.get("awaiting_seat",false) else "Served this turn"
	var timing := "%s\nLasts %d round%s" % [arrival,duration,"" if duration == 1 else "s"]
	var preparation := PackedStringArray()
	if game.drink_score_active():
		preparation.append(DrinkService.qualifier_text(drink,"qualifier" if game.qualifier_drinks_active() else "exhibition"))
	var usable := maxi(0,game.remaining_drink_turns() - delay)
	if game.state.turn == 0 and message.is_empty() and usable < duration:
		preparation.append(("Short pour, %d turn%s at the reduced price" if not voucher_menu and not game.is_classic() else "Only %d turn%s of use this deal") % [usable,"" if usable == 1 else "s"])
	var campaign := game.story_available() or game.Ladder.fixture_active(game)
	if delay == 0 and message.is_empty() and campaign and not playing.is_empty() and not selected.is_empty():
		for move in Rules.moves(game.state.table,game.player(),playing,selected):
			if move.type == "capture":
				preparation.append("Selected capture %d → %d" % [game.capture_score(move).points,game.capture_score(move,drink.id,voucher_menu).points])
				break
	var card_count_title := game.Ladder.card_count_title(game)
	var effect := DrinkService.effect_text(drink,game.is_classic() or game.is_guest_duel(),game.qualifier_drinks_active())
	if card_count_title:
		effect = "Refreshment during the title match."
	elif campaign:
		match DrinkService.modifier(drink,game.qualifier_drinks_active()).effect:
			"ai_build","ai_capture","ai_memory": effect = "Rival tactics · " + effect
			"ai_pressure": effect = ("Boss pressure · " + effect) if not game.boss().is_empty() else "Boss pressure · No boss cards at this table."
			"credit": effect = "Victory credits · " + effect
			_: effect = "Campaign score · " + effect
	var caption := "SPEND 1 VOUCHER" if voucher_menu else "CHIT · %d" % game.drink_cost(drink) if game.voucher_covers(drink) else "ORDER" if game.drink_cost(drink) == 0 else "ORDER · %d" % game.drink_cost(drink)
	if not message.is_empty():
		if not voucher_menu and not game.drinks.available(game.venue().id, drink):
			caption = "NOT SERVED"
		elif not voucher_menu and not game.drinks.unlocked(game.service_profile(), drink):
			caption = "LOCKED"
			preparation.append(game.drinks.requirement(game.service_profile(), drink))
		else:
			match message:
				CassinoCampaign.DRINK_LIMIT: caption = "LIMIT REACHED"
				"Not enough rounds left for service": caption = "TOO LATE"
				"Not enough credits": caption = "NEED CREDITS"
				"Order on your turn": caption = "WAIT FOR TURN"
				"Take your seat to order": pass
				"Available for title matches with boss cards.": caption = "TITLE MATCH"
				_: caption = "UNAVAILABLE"
	var control := DrinkCards.card(menu,generated_art,drink,effect,"\n".join(preparation),timing,caption)
	control.accessibility_name = "%s · %s" % [caption,drink.name]
	control.disabled = not message.is_empty()
	control.tooltip_text = message if control.disabled else timing
	if not control.disabled and voucher_menu:
		control.tooltip_text = "Spend one drinks voucher on %s. No credits charged.\n%s." % [drink.name,timing]
	if not control.disabled and campaign and not voucher_menu:
		control.tooltip_text += " · "+game.purchase_balance(game.drink_cost(drink))
	control.pressed.connect(func():
		if game.order_drink(drink.id, voucher_menu):
			voucher_menu = false
			drink_group = "All types"
			save_state()
			overlay.remove_meta("drinks_back")
			overlay.remove_meta("drinks_back_caption")
			if game.is_classic():
				close_collection()
			else:
				render()
				draw_staff(true))

func draw_item_slot(signature: Dictionary) -> void:
	if signature.is_empty():
		return
	var item := game.table_item()
	var ready := game.item_access().is_empty()
	var marker := "ITEM READY" if ready else "ITEM CARD"
	if item.orders > 0:
		marker = "%d CHIT ORDERS" % item.orders
	elif item.guard > 0:
		marker = "%d COVERED" % item.guard
	elif item.armed:
		marker = "ITEM ARMED"
	elif item.used:
		marker = "ITEM USED"
	var item_button := button(board, marker, SIGNATURE_ACTION, open_item, ready)
	item_button.name = "SignatureItemAction"
	item_button.add_theme_font_size_override("font_size", 14)
	HUD.style_action(item_button,HUD.ActionStyle.PLAY if ready else HUD.ActionStyle.TABLE_TOOL)
	item_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item_button.size = SIGNATURE_ACTION.size
	item_button.tooltip_text = slot_label(signature.slot) + " · " + signature.name + " · " + signature.text
	item_button.disabled = locked

func open_item() -> void:
	if locked or is_instance_valid(overlay) or game.signature_item().is_empty():
		return
	story_overlay()
	draw_item()

func draw_item() -> void:
	clear(overlay)
	var signature := game.signature_item()
	var item := game.table_item()
	var sheet := panel(overlay, Rect2(172, 123, 616, 345), DARK, GOLD, 2)
	label_at(overlay, "✚  " + signature.name, Rect2(199, 151, 550, 41), 28, GOLD)
	label_at(overlay, game.color(game.state.color).name + " signature item · " + slot_label(signature.slot),
		Rect2(200, 200, 560, 28), 19)
	var icon := texture_at(overlay, Loot.texture(generated_art, "deal_" + game.state.color),
		Rect2(632, 239, 119, 109))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Loot.hover(icon, signature.name + "\n" + signature.text)
	story_paragraph(story_column(Rect2(200,239,405,104)),"",signature.text)
	var status := game.item_access()
	if status.is_empty():
		status = "Ready. Using the item leaves the card in play."
	elif not item.notice.is_empty():
		status = item.notice
	label_at(overlay, status, Rect2(200, 354, 552, 25), 16, GOLD)
	button(overlay, "BACK", Rect2(200, 384, 124, 37), close_collection)
	var activate := button(overlay, "USE ITEM", Rect2(611, 384, 146, 37), func():
		if game.use_item():
			save_state()
			render()
			if game.table_item().orders > 0:
				voucher_menu = false
				drink_group = "All types"
				draw_drink_menu()
			else:
				draw_item(), true)
	activate.disabled = not game.item_access().is_empty()
	preload("res://scripts/dialogue_layout.gd").use_stage(sheet,null,true)

func open_seat_occult_remark(move: Dictionary, seat: int, swept: bool) -> void:
	if not game.state.result.is_empty() or move.type != "capture": return
	var cards := [move.card]+Rules.cards_in(move.items)
	var heard: Dictionary = game.state.get_or_add("tide_remarks",{})
	var cue := -1
	if game.state.deck.is_empty() and heard.has("1"):
		cue = 2
	elif swept or cards.any(func(card): return Rules.scoring_id(card) == "♦10"):
		cue = 1
	elif seat == 0 and cards.any(func(card): return card.rank == 1):
		cue = 0
	if cue < 0 or heard.has(str(cue)): return
	heard[str(cue)] = true
	if table_comments_enabled():
		var lines := game.Ladder.Story.lines("tide/during")
		show_remark(1,"Cthulhu",lines[cue][1],3600)
	if not reduced_motion():
		if tide_light and tide_light.is_running(): tide_light.kill()
		tide_light = create_tween().set_trans(Tween.TRANS_SINE)
		var light := Color.WHITE.lerp(Color(.41,.74,.81),.34+cue*.24)
		tide_light.tween_property(background,"modulate",light,.42)
		tide_light.tween_property(background,"modulate",Color.WHITE,1.5+cue*.3)
	if effects_on and DisplayServer.get_name() != "headless":
		if not is_instance_valid(tide_audio):
			tide_audio = AudioStreamPlayer.new()
			tide_audio.stream = preload("res://assets/audio/blue_note_pickup.wav")
			add_child(tide_audio)
		tide_audio.pitch_scale = .84-cue*.09
		tide_audio.volume_db = effects.volume_db-31+cue*4
		tide_audio.play()

func open_seat_host_remark(move: Dictionary, seat: int, captured_score: int) -> void:
	if not table_comments_enabled() or not game.state.result.is_empty(): return
	var cue := ""
	var line := ""
	if seat == 0 and move.type == "capture" and captured_score >= 100:
		cue = "capture"
		line = "Excellent play."
	elif game.state.deck.is_empty():
		var standing := game.campaign_position()
		if standing.ties > 1:
			cue = "close"
			line = "I suspected we'd have a good game."
		elif standing.place == 1 and game.state.players[1].hand.size() <= 1:
			cue = "finish"
			line = "You've earned every inch of this."
	if cue.is_empty(): return
	var heard: Dictionary = game.state.get_or_add("open_seat_host_remarks",{})
	if heard.has(cue): return
	heard[cue] = true
	show_remark(1,"The Host",line)
