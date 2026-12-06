extends RefCounted
## Each spoken turn uses the matching standing artwork and the shared dialogue layout.
const Story = preload("res://scripts/ladder_story.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const Dialogue = preload("res://scripts/dialogue_actions.gd")
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const ARCHIVE_PHOTO := "res://assets/art/ladder_tide/len_championship_photo.png"

static func scene(home, rows: Array, backdrop: Texture2D, next: Callable, fields := {}, key := "", offset := 0,
		context_name := "ladder_dialogue", caption := "CONTINUE") -> void:
	if rows.is_empty():
		next.call()
		return
	var data := Story.context(home.game,fields)
	var line: Array = rows[offset]
	var speaker: String = str(line[0]).format(data)
	var player := speaker == "Player"
	var actor := "You" if player else Emphasis.Speech.colour_key(speaker)
	var heading: String = home.game.persona_name() if player else Emphasis.Speech.display_name(actor)
	home.conversation(context_name,actor,"Cloverleaf" if heading.is_empty() else heading,backdrop,true,player)
	var front = home.front
	if key == "tide/arrival": front.soundtrack.stop()
	var tide_music := key == "tide/arrival" and offset == rows.size() - Story.lines("tide/approach").size()
	if (key == "lock-in/before_title" and offset == 8) or tide_music:
		if front.settings.values.effects > 0 and not front.settings.values.effects_muted and DisplayServer.get_name() != "headless":
			var motif := AudioStreamPlayer.new()
			motif.stream = preload("res://assets/audio/blue_note_pickup.wav")
			motif.volume_db = -19
			motif.pitch_scale = .82
			front.ui.add_child(motif)
			motif.play()
	if key == "speakeasy/between" and offset >= 5:
		var image: TextureRect = front.picture(load(ARCHIVE_PHOTO),Rect2(66,17,232,157))
		image.name = "ChampionshipPhotograph"
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var body = home.conversation_choices(Rect2(388,142,510,326))
	var words: String = str(line[1]).format(data)
	Emphasis.paragraph(body,words,HUD.PAPER,{},20,[],home.game).name = "DialogueTurn"
	var more := offset+1 < rows.size()
	var go := scene.bind(home,rows,backdrop,next,fields,key,offset+1,context_name,caption) if more else next
	front.ui.set_meta("menu_back",next)
	var box: Panel = front.ui.get_node("DialogueBox")
	Dialogue.install_skip(box,next)
	Dialogue.header_rule(box)
	HUD.rule(box,Rect2()).name = "DialogueFooterRule"
	if rows.size() > 1:
		front.words("%d / %d" % [offset+1,rows.size()],Rect2(389,489,156,36),16,HUD.QUIET_INK)
	var advance := Dialogue.text_button(front,"CONTINUE" if more else caption,Rect2(565,487,333,38),go,HUD.ActionStyle.PLAY,true)
	advance.name = "StoryAdvance"
	advance.grab_focus()

static func choices(home, actor: String, heading: String, body: String, backdrop: Texture2D, options: Array, message := "", context_name := "ladder_dialogue") -> void:
	home.conversation(context_name,actor,heading,backdrop,true)
	var rows = home.conversation_choices(Rect2(389,143,509,382))
	rows.add_theme_constant_override("separation",10)
	if not body.is_empty(): Emphasis.paragraph(rows,body,HUD.PAPER,{},18)
	if not message.is_empty(): Emphasis.paragraph(rows,message,HUD.BRASS,{},16)
	var replies: Container = rows
	if options.size() > 6:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",12)
		grid.add_theme_constant_override("v_separation",8)
		rows.add_child(grid)
		replies = grid
	for option: Array in options:
		var width := 236 if replies is GridContainer else 486
		var button := Dialogue.text_button(home.front,option[0],Rect2(0,0,width,38),option[1])
		button.reparent(replies,false)
		button.tooltip_text = option[2] if option.size() > 2 else ""
		if option == options.front(): button.grab_focus()
