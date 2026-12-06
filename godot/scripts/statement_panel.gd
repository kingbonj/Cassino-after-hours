extends ScrollContainer

const HUD = preload("res://scripts/brass_hud.gd")
const Layout = preload("res://scripts/dialogue_layout.gd")
const CriticalDecision = preload("res://scripts/critical_decision.gd")
const QuestChoices = preload("res://scripts/journal_quest_state.gd")
const Rumours = preload("res://scripts/rumours.gd")
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const Circuit = preload("res://scripts/circuit_inquiry.gd")
var game: CassinoCampaign
var rows: VBoxContainer
var back: Callable
var district := -1
var page_area: Rect2
var file_heading: Label
var paper: Panel
var paper_area: Rect2
const Figure = preload("res://scripts/standing_figure.gd")
var speaker_art: Figure
var art := preload("res://scripts/character_art.gd").new()

func setup(career: CassinoCampaign, area: Rect2, on_leave: Callable, location := -1, backing: Panel = null) -> void:
	game = career
	back = on_leave
	district = location
	page_area = area
	paper = backing
	if paper: paper_area = paper.get_rect()
	speaker_art = Figure.new()
	speaker_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	speaker_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_sibling(speaker_art)
	tree_exiting.connect(func():
		if is_instance_valid(speaker_art): speaker_art.queue_free(),CONNECT_ONE_SHOT)
	name = "WitnessStatement"
	if not page_exit:
		page_exit = Button.new()
		page_exit.text = "BACK"
		page_exit.position = Vector2(area.end.x-92,area.position.y-42)
		page_exit.size = Vector2(92,34)
		add_sibling(page_exit)
		page_exit.pressed.connect(back)
	page_exit.tooltip_text = "Leave statements. Your filed answers are saved."
	position = area.position
	size = area.size
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_focus = true
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 4)
	add_child(rows)
	if file_heading and paper:
		Layout.use_stage(paper,null,true,0,910.0)
	else:
		rows.minimum_size_changed.connect(fit_interview, CONNECT_DEFERRED)
	index_page()

func stage_witness(name_tag: String) -> void:
	if file_heading: file_heading.hide()
	rows.alignment = BoxContainer.ALIGNMENT_END
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var width := minf(260,page_area.size.x * .34)
	position = page_area.position + Vector2(width+14,0)
	size = page_area.size - Vector2(width+14,0)
	speaker_art.present(name_tag,art.standing(name_tag),maxf(8,page_area.position.x-80),width+68)

	fit_interview.call_deferred()

func fit_interview() -> void:
	if not is_inside_tree() or not paper or file_heading: return
	var height := clampf(ceilf(rows.get_combined_minimum_size().y)+2,30,page_area.size.y)
	size.y = height
	if speaker_art.visible:
		position.y = page_area.end.y - height
		var bounds := get_rect().grow(14)
		paper.position = bounds.position
		paper.size = bounds.size
	else:
		position.y = page_area.position.y
		paper.position = paper_area.position
		paper.size = Vector2(paper_area.size.x,position.y-paper.position.y+height+15)

var page_exit: Button


func reset() -> void:
	if page_exit: page_exit.show()
	rows.alignment = BoxContainer.ALIGNMENT_BEGIN
	rows.size_flags_vertical = Control.SIZE_FILL
	if file_heading: file_heading.show()
	speaker_art.hide()
	if not file_heading:
		if paper:
			paper.position = paper_area.position
			paper.size = paper_area.size
		position = page_area.position
		size = page_area.size
	for node in rows.get_children():
		rows.remove_child(node)
		node.queue_free()
	scroll_vertical = 0

func prose(copy: String) -> Label:
	var label := Label.new()
	label.text = copy
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(label)
	return label

const SOURCE := Color("#97cde1")
const EXHIBIT := Color("#f2ca83")
const CONSEQUENCE := Color("#b7dab3")

func note(heading: String, copy: String, colour: Color, source: String, actor := "") -> Control:
	var line := heading + " · " + copy
	var spans := Emphasis.Speech.ranges(line,actor)
	var label: Control
	if spans.is_empty():
		label = prose(line)
		label.add_theme_color_override("font_color",colour)
		label.add_theme_font_size_override("font_size",16)
	else:
		label = Emphasis.paragraph(rows,line,colour,{},16,spans,game)
	label.tooltip_text = source
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	label.accessibility_description = source
	return label

func spoken(copy: String, who: String, font_size := 17) -> void:
	Emphasis.paragraph(rows,copy,Color.WHITE,Emphasis.phrases(copy),font_size,Emphasis.Speech.ranges(copy,who),game)

func action(caption: String, callback := Callable()) -> Button:
	var b := Button.new()
	b.text = caption
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 29
	b.add_theme_font_size_override("font_size", 16)
	if callback.is_valid(): b.pressed.connect(callback)
	rows.add_child(b)
	return b

static func style_reply(button: Button, skill: String) -> void:
	button.set_meta("dialogue_skill", skill)
	var ink := Color(Circuit.PALETTE[skill])
	for state in ["normal","hover","pressed"]:
		var fill := HUD.WALNUT if state == "normal" else HUD.LACQUER
		button.add_theme_stylebox_override(state,HUD.inset(fill,ink,Vector2(11,3)))
	button.add_theme_stylebox_override("focus",HUD.focus_frame())
	button.add_theme_color_override("font_color", ink.lightened(.34))
	button.add_theme_color_override("font_hover_color", ink.lightened(.55))

func index_page() -> void:
	reset()
	action("Leave statements", back).grab_focus()
	preload("res://scripts/campaign_lessons.gd").inline_tip(game,rows,"statements")
	var witnesses := game.statements.cases.keys()
	witnesses = witnesses.filter(func(id): return game.statements.has_lead(game,id))
	for id in witnesses:
		var arc: Dictionary = game.statements.cases[id]
		if (district >= 0 and arc.district != district) or not game.statements.available(game, id):
			continue
		var file := game.statements.record(game, id)
		var scene := game.statements.next_scene(game, id)
		var status := " · filed" if file.has("ending") else ""
		if scene.has("wait"):
			status = " · filed for tonight" if scene.later_night else " · awaiting table %d" % scene.wait
		var entry := action("%s · %s%s" % [game.statements.witness_name(game, id), arc.title, status], interview.bind(id))
		entry.tooltip_text = scene.get("lead",arc.premise)

func interview(id: String, new_reply := "", clarification := false) -> void:
	reset()
	var file := game.statements.record(game, id)
	var arc: Dictionary = game.statements.cases[id]
	var scene := game.statements.next_scene(game, id)
	var name_tag: String = game.statements.witness_name(game, id)
	var reckoning: String = game.statements.Reckonings.scene(game,id)
	var absent := reckoning.is_empty() and not game.statements.can_help(game,id)
	var written := file_heading != null or absent
	var introduction: bool = file.get("offer","") != "accepted" and new_reply.is_empty() and file.get("history",[]).is_empty() and (scene.has("options") or scene.has("wait")) and reckoning == ""
	var browse := action("Back to statements",index_page)
	browse.tooltip_text = "Browse the other statements. Your filed replies are saved."
	var head := HBoxContainer.new()
	rows.add_child(head)
	if written:
		var photo := TextureRect.new()
		photo.custom_minimum_size = CharacterArt.PORTRAIT_SIZE
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.texture = art.texture(name_tag,"portrait")
		head.add_child(photo)
	else:
		stage_witness(name_tag)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(headings)
	var witness := Label.new()
	var display_name := Emphasis.Speech.display_name(name_tag)
	witness.text = display_name + " · written deposition" if absent else "Statement filed by "+display_name if written else display_name
	witness.add_theme_font_size_override("font_size",15)
	witness.add_theme_color_override("font_color",SOURCE)
	headings.add_child(witness)
	var title := Label.new()
	title.text = arc.title
	title.add_theme_font_size_override("font_size",22)
	title.add_theme_color_override("font_color",EXHIBIT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headings.add_child(title)
	if not written and new_reply.is_empty():
		var greeting := game.contact_greeting(name_tag,game.venue().id)
		if greeting != "": spoken(greeting,name_tag)
	if introduction:
		if written:
			note("From "+display_name+"’s account","“"+str(arc.opening)+"”",SOURCE,"Filed in the witness’s own words.",name_tag)
			preload("res://scripts/campaign_lessons.gd").inline_tip(game,rows,"statements")
		else:
			spoken("“"+str(arc.opening)+"”",name_tag)
		if not written and not game.statements.hear_lead(game,id,name_tag):
			prose("The conversation could not be saved. Reopen it to try again.")
		if game.statements.has_lead(game,id):
			game.statements.set_interview_offer(game,id,"offered")
		if clarification:
			spoken("“"+str(arc.explanation)+"”",name_tag)
		else:
			action(("Read their explanation" if written else str(arc.clarifying_question)),interview.bind(id,"",true))
		spoken("“"+str(arc.request)+"”",name_tag)
		note("When to follow up","If you accept, the first written account will be ready at your apartment desk tomorrow evening.",SOURCE,"You can return to the witness after their account arrives.")
		var declined: bool = file.get("offer","") == "declined"
		if declined:
			var replies := {
				"nell": "All right. I’ll ask at the depot myself. If you change your mind, you know where I sit.",
				"osric": "Leave the buckle shut, then. I’ll keep the packet where it is. Tell me if you reconsider.",
				"milo": "Fair enough. I’ll keep the pay slips together in case you want another look."
			}
			if replies.has(id) and not written:
				spoken("“" + replies[id] + "”",name_tag)
			else:
				prose("You declined this request. You can reconsider while the statement is available.")
		action("I’ve reconsidered" if declined else "Look into it", decide_offer.bind(id,true)).grab_focus()
		if not declined:
			action("Decline for now", decide_offer.bind(id,false))
		return
	if file.get("offer","") == "abandoned":
		note("Investigation closed","You put this statement aside. Your existing notes remain on file.",SOURCE,"You ended this investigation.")
		action("Read the minutes", minutes.bind(id))
		return
	if reckoning != "":
		var lines: Array = game.statements.Reckonings.SCENES[reckoning]
		spoken(lines[0],name_tag)
		for pick in 2:
			action(lines[pick+1],func():
				if game.statements.Reckonings.answer(game,id,reckoning,pick): interview(id,lines[pick+3]))
		return
	if new_reply != "": spoken(new_reply,name_tag)
	if id == "ellis" and game.can_compare_lantern_receipt():
		action("Match Silas’s dispatch number to Ellis’s door book",func():
			if game.file_lantern_door_receipt(): interview(id,game.lantern_door_result()))
	if scene.get("critical",false):
		head.add_to_group(&"dialogue_requires_answer")
		page_exit.hide()
		browse.hide()
		head.add_child(preload("res://scripts/critical_decision.gd").new())
	var history: Array = file.get("history",[])
	if history.is_empty() and not scene.get("follow",false):
		note("Why you’re here",arc.premise,SOURCE,"What " + name_tag + " reported when the case began.")
	if not history.is_empty() and not scene.get("follow",false):
		note("Last recorded result",history.back().reaction,CONSEQUENCE,"After your reply: " + str(history.back().line),name_tag)
	var source := game.statements.trade_source(game,id)
	if not source.is_empty() and not scene.has("options"):
		offer_comparison(id,source)
	if not written and not file_heading and not scene.has("options") and Rumours.available(game,name_tag):
		Rumours.decorate(action(Rumours.CAPTION,rumour.bind(id,name_tag)),game,name_tag)
	if scene.is_empty():
		var trail := game.statements.whereabouts(game,id)
		if file.has("ending") and not trail.is_empty():
			prose(trail)
		if file.get("ending") == "backed":
			var room := game.statements.destination(id)
			note("Case document",arc.exhibit,EXHIBIT,game.statements.exhibit_use(game,id))
			var instruction := "%s. Take the %s to the public qualifier for %s and win a deal for a private invitation." % [arc.commission.purpose, arc.exhibit, room]
			match file.get("commission", ""):
				"delivered":
					prose("Delivery signed for at %s. %s. %s" % [room, arc.commission.purpose,game.statements.receipt_terms(game,id)])
					if not file.get("receipt_reported",false):
						action("Report the signed receipt",func():
							if game.statements.report_delivery(game,id,not written): interview(id)
							else: prose("The report could not be saved. You can try again."))
					else:
						note("Receipt reported",game.statements.delivery_report(game,id),CONSEQUENCE,"The exhibit has already been filed.",name_tag)
				"declined": prose("You declined to carry the exhibit.")
				"carrying":
					prose(instruction)
					prose(game.statements.directions(game,id))
					action("Return the exhibit unopened · close this delivery", return_exhibit.bind(id))
				_:
					if game.statements.can_refer(game, id):
						prose(instruction)
						if game.circuit_file().get("courier", "").is_empty():
							action("Carry the exhibit", referral.bind(id, true))
						else:
							prose("Finish your current delivery to carry this exhibit.")
						action("Decline this delivery permanently", referral.bind(id, false))
		action("Read the minutes", minutes.bind(id))
		return
	if scene.has("wait"):
		page_exit.grab_focus()
		note("Follow up later",scene.lead,SOURCE,"The next part of this witness’s account.")
		action("Read the minutes", minutes.bind(id))
		action("Close this investigation", confirm_abandon.bind(id))
		return
	if not scene.follow and file.get("exposure", 0) >= 3:
		prose("At the witness’s request a second clerk is present. Both copies will carry his signature.")
	if scene.follow:
		note("What followed",scene.prompt,CONSEQUENCE,"The result of your previous reply.",name_tag)
		prose("What would you like to do next?")
	else:
		if scene.beat.has("lead"): note("What you came to check",scene.beat.lead,SOURCE,arc.title)
		if absent:
			note("From the written deposition",scene.prompt,SOURCE,"Read this entry without contacting the witness.")
		else:
			spoken("“" + str(scene.prompt) + "”",name_tag,19)
	if written and not scene.follow and not scene.get("critical",false): prose("Choose a reply to add to the file, or come back to it later.")
	for option in scene.options:
		var choose := action(Circuit.reply_caption(option.skill, option.line), answer.bind(id, scene.id, option.id))
		style_reply(choose, option.skill)
		if option.skill == "Forbidden knowledge":
			var method: String = "carbon" if option.id == "carbon" else game.statements.knowledge[id].source if option.id == "compare" else "tally"
			choose.tooltip_text = {"chair":"Learned at The Ninth Chair puzzle table.","carbon":"Learned from Quinn’s Two Addresses puzzle.","tally":"Learned by blotting the dock tally.","reflection":"Learned by comparing the Winter photograph with its reflection."}[method]
	if not source.is_empty() and not scene.get("critical",false): offer_comparison(id,source)

	if not history.is_empty() or file.has("trade") or game.statements.has_corroboration(game,id):
		var toggle := action("Evidence so far")
		var evidence := VBoxContainer.new()
		rows.add_child(evidence)
		var first := rows.get_child_count()
		if file.has("trade"):
			note("Source",file.trade.source,SOURCE,"How this working copy reached you.")
			note("Finding",game.statements.trades[id].finding,EXHIBIT,"What the witness showed you in the working copy.")
			note("Filed",game.statements.working_result(id,file),CONSEQUENCE,"The terms you chose for this document.")
		if file.has("demonstration"):
			note("Witness’s request",game.statements.trades[id].reason,SOURCE,name_tag + " gave these instructions when you compared the records.")
		if file.get("proof",false):
			note("Case document",arc.exhibit,EXHIBIT,game.statements.exhibit_use(game,id))
		if game.statements.has_corroboration(game,id):
			note("Supporting account",game.statements.corroborating_source(game,id),EXHIBIT,"Earlier testimony that supports this case.")
		for entry in history:
			note("Your statement",entry.line,SOURCE,"Your recorded reply to " + name_tag + ".")
			note("What followed",entry.reaction,CONSEQUENCE,"The result of that reply.",name_tag)
		while rows.get_child_count()>first:
			rows.get_child(first).reparent(evidence)
		evidence.hide()
		toggle.toggle_mode = true
		toggle.tooltip_text = "Read where the evidence came from and what your earlier choices changed."
		toggle.toggled.connect(func(open: bool):
			evidence.visible = open
			toggle.text = "Close evidence notes" if open else "Evidence so far"
			if open: scroll_to_notes.call_deferred(toggle))

func confirm_abandon(id: String) -> void:
	reset()
	var decision := CriticalDecision.new()
	decision.add_to_group(&"dialogue_requires_answer")
	rows.add_child(decision)
	page_exit.hide()
	note("Close this investigation?",CriticalDecision.ABANDON_WARNING,CONSEQUENCE,CriticalDecision.CAPTION)
	action("Keep the statement open",interview.bind(id)).grab_focus()
	action("Close investigation permanently",func():
		if QuestChoices.abandon(game,"witness/"+id): interview(id)
		else: prose("The decision could not be saved."))

func decide_offer(id: String, accept: bool) -> void:
	if game.statements.decide_interview_offer(game,id,accept):
		interview(id)
	else:
		prose("The decision could not be saved. Your previous choice still stands.")

func rumour(id: String, actor: String) -> void:
	reset()
	stage_witness(actor)
	Rumours.show_reply(rows,game,Rumours.ask(game,actor),Color.WHITE)
	action("Back to conversation",interview.bind(id)).grab_focus()

func scroll_to_notes(toggle: Button) -> void:
	if is_instance_valid(toggle) and toggle.is_inside_tree() and toggle.button_pressed:
		scroll_vertical = roundi(toggle.position.y)

func offer_comparison(id: String, source: String) -> void:
	var investigate := action(game.statements.trades[id].action,working_copy.bind(id))
	investigate.add_theme_color_override("font_color",EXHIBIT)
	investigate.tooltip_text = source
	investigate.accessibility_description = source

func working_copy(id: String, compared := false) -> void:
	reset()
	if not compared: action("Leave statement",back)
	var source := game.statements.trade_source(game,id)
	if source.is_empty():
		interview(id)
		return
	if not file_heading: stage_witness(game.statements.witness_name(game,id))
	var method: Dictionary = game.statements.trades[id]
	note("Source",source,SOURCE,"How you obtained access to this working copy.")
	var speaker := game.statements.witness_name(game,id)
	if not compared:
		spoken("“"+str(method.reason)+"”",speaker)
	if id == "milo" and game.Ninth.active(game) and not compared:
		note("Two slips for load 16","The wash ticket lists three chipped bottles from load 16. The loading slip lists the same three from load 16 as a new deduction.",EXHIBIT,"Compare the load number before filing.")
		action("Ask why load 16 was charged twice.",working_copy.bind(id,true)).grab_focus()
		action("Ask whether the second slip is for another load.",func():
			prose("Milo taps the two stamps. ‘Sixteen on both. Same tray, same bottles. There’d be another load number if they were different.’"))
		return
	if not compared:
		action("Examine it together" if not file_heading else "Examine the working copy",working_copy.bind(id,true)).grab_focus()
		action("Put it down for now",interview.bind(id))
		return
	note("What you found",method.finding,EXHIBIT,"The result of the comparison you just requested.")
	prose("Who should be able to read this copy?")
	var decision := CriticalDecision.new()
	decision.add_to_group(&"dialogue_requires_answer")
	rows.add_child(decision)
	page_exit.hide()
	var paths := ["sealed","open"]
	if game.statements.shares_method(game,id): paths.append("expert")
	for custody in paths:
		var caption := "Seal the working copy with the source" if custody == "sealed" else "Place the working copy on the public record"
		if custody == "expert":
			caption = "Submit your own signed technical opinion"
			if game.persona_id() == "": caption += " · " + str(game.backstories.origin(game.profile).job)
		action(caption,func():
			var filed := game.statements.file_work(game,id,custody)
			if not filed:
				working_copy(id,compared)
				prose("The working copy could not be saved.")
				return
			reset()
			if not file_heading: stage_witness(game.statements.witness_name(game,id))
			note("Working copy filed",method.finding,EXHIBIT,source)
			note("Your decision",game.statements.working_result(id,game.statements.record(game,id)),CONSEQUENCE,"Recorded in this witness’s minutes.")
			action("Back to statements",index_page).grab_focus()
			action("Return to desk" if district < 0 else "Return to case file",back)
			action("Continue interview",interview.bind(id)))

func answer(id: String, scene_id: String, which: String) -> void:
	var filed := game.statements.resolve(game, id, scene_id, which)
	interview(id)
	if not filed:
		prose("Statement could not be filed. Check the current choices and that the save is writable.")

func minutes(id: String) -> void:
	reset()
	action("Leave statement",back)
	action("Return to the witness file", interview.bind(id)).grab_focus()
	var file := game.statements.record(game,id)
	var receipt: Dictionary = game.circuit_file().get("reckonings",{}).get(id,{})
	if not receipt.is_empty():
		var meeting: Array = game.statements.Reckonings.SCENES[receipt.scene]
		spoken(meeting[0],game.statements.witness_name(game,id))
		prose(meeting[1+int(receipt.pick)])
		spoken(meeting[3+int(receipt.pick)],game.statements.witness_name(game,id))
	if id == "ellis" and game.apartment().get("lantern_door_receipt",false): prose(game.lantern_door_result())
	if file.has("trade"):
		note("Source",file.trade.source,SOURCE,"How the working copy reached you.")
		note("Finding",game.statements.trades[id].finding,EXHIBIT,"What you learned by comparing the records.")
		note("Filed",game.statements.working_result(id,file),CONSEQUENCE,"The custody you chose for this exhibit.")
	for entry in file.get("history", []):
		note("You",entry.line,SOURCE,"Your recorded reply." if entry.skill == "Standard" else entry.skill+" reply in this interview.")
		note("What followed",entry.reaction,CONSEQUENCE,"Recorded after your reply.",game.statements.witness_name(game,id))

func referral(id: String, carry: bool) -> void:
	game.statements.decide_referral(game, id, carry)
	interview(id)

func return_exhibit(id: String) -> void:
	game.statements.return_exhibit(game, id)
	interview(id)
