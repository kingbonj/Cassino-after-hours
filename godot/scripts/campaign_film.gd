extends RefCounted

const Stage = preload("res://scripts/stage_layout.gd")
var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/campaign_films.json"))

func arrival(game) -> String:
	if not game.story_available() or game.revisit_level != 0 or game.state.get("practice",false) or game.state.get("briefing_seen",false) or not game.state.result.is_empty():
		return ""
	if game.Ninth.active(game):
		if game.cleared_venue(): return ""
		if game.state.level == 1: return "ninth_opening"
		if game.state.level == 5: return "ninth_bellwether"
		return {"cellar":"ninth_cellar_exhibition","casino":"ninth_palace","host":"ninth_host"}.get(game.venue().id,"")
	var key := "arrival%d" % game.state.level
	return key if catalog.has(key) else ""

func chapter_key(level: int, decision: String) -> String:
	return decision if level == 12 else "close%d" % level

func resolved(game, key: String) -> Array:
	if key.begins_with("ninth_"):
		if key == "ninth_final_table": return game.Ninth.finale_introductions(game)
		if key == "ninth_opening":
			var opening: Array = catalog[key].beats.duplicate(true)
			var venue: Dictionary = game.venue()
			var contact: String = game.opening_contact()
			var as_nell: bool = game.playing_as("Nell")
			if venue.id != "cellar":
				opening[0][1] = "A wireless in an open window calls the last sweep. Over the passengers’ argument you hear your stop called. Your first fixture is at %s." % venue.name
				opening[1][1] = "I’m Nell. Win the fixture you’re drawn for tonight and you can work your way to the Blind Door. Mara cooked at the Palace the night my brother Len disappeared. When you get there, I’d like you to ask her about him."
			if as_nell and contact == "Nell":
				opening[1] = ["You","I can get to the Blind Door through the public circuit. If anybody knows where Len went that night, it’s Mara."]
			elif not game.Ninth.chapter_actor_willing(game,contact):
				opening[1] = ["Street","A missing-person notice names Len and gives the Copper Cellar for replies. Beneath it a porter has pinned a list of tonight’s fixtures."]
			elif contact == "Kit":
				opening.pop_back()
				var dialogue: Array = catalog[key].kit_with_nell if as_nell else catalog[key].kit_beats
				opening.append_array(dialogue.duplicate(true))
				if game.playing_as("Mara"):
					opening[1][1] = "Mara. Mind the end of that bench. One more good kick and I’ll be fitting the leg again. Is that your qualifier ticket?"
					var next_fixture := "Win your qualifier and Beatrice Pike will play you for the house title." if venue.id == "cellar" else "Play the fixture here first."
					var tell_your_story := "After the count you can decide what to tell the scorer about that shift." if venue.id == "lock-in" else "When the circuit takes you back to the Blind Door, you can decide what to tell the scorer about that shift."
					opening.back()[1] = "His sister Nell’s still looking for him. You were in the Palace kitchen that night. " + next_fixture + " " + tell_your_story
				elif venue.id != "cellar":
					var lead := "Win your opening fixture and keep going until you can ask Mara at the Blind Door."
					if venue.id == "lock-in":
						lead = "Mara runs the Blind Door. Play your fixture here, then try asking her yourself."
					var family := "" if as_nell else "His sister Nell’s still looking for him. "
					opening.back()[1] = family + "I saw Mara working the Palace kitchen that night. " + lead
				if game.first_stake_available():
					opening.back()[1] += " I’ve a little put by from a lock job if the entry money’s short."
			if venue.id == "cellar" and not game.playing_as("Alice Dyer"):
				opening.append(catalog.ninth_cellar_exhibition.beats[0])
			return opening
		if key == "ninth_cellar_exhibition" and game.playing_as("Alice Dyer"):
			return [["Street","An exhibition scorer leaves a chair drawn out beside the rail. A fresh score sheet waits beneath his pencil.","","cellar"]]
		if key == "ninth_bellwether":
			var arrivals: Array = catalog[key].beats.duplicate(true)
			var site: String = game.venue().id
			var room := "jazz" if site == "jazz" else "journeys/" + site
			var bearer := "The doorman"
			if site == "carriage":
				bearer = "The railway porter"
				arrivals[0][1] = "At the Night Mail, a railway porter checks your Bellwether invitation against the carriage list. The back of the card shows a single empty chair."
			elif site == "jazz":
				bearer = "The door clerk"
				arrivals[0][1] = "At the Blue Note, the door clerk checks your Bellwether invitation against the draw. The back of the card shows a single empty chair."
				arrivals[1][1] = "Tonight’s band programme is tucked under the fixture list. It names June on piano."
			if not game.playing_as("June") and game.Ninth.june_willing(game) and game.Ninth.Knowledge.june_received_copy(game):
				arrivals[1][1] = bearer + " hands you a folded note from June. “Connie sent me a copy of Len’s letter. Ask for me at the Blue Note after the band finishes.”"
			if game.Ninth.chapter_contact_available(game,"Ren Navarro",site):
				var greeting := "" if game.apartment().get("personal_introductions",{}).has("Ren Navarro") else "I’m Ren, from the paper. "
				arrivals.append(["Ren Navarro",greeting+"Ever had someone put up your entrance money? The Palace is paying for players I watched all last season. If anybody offers you terms in writing, keep the envelope."])
			for beat: Array in arrivals: beat.append_array(["",room])
			return arrivals
		if key == "ninth_palace":
			if game.venue().id != "casino":
				return [["Street","Your next public fixture is here at %s." % game.venue().name,"","journeys/"+game.venue().id]]
			return catalog[key].beats.filter(func(beat): return beat[0] == "Street" or game.Ninth.chapter_contact_available(game,beat[0],"casino"))
		var ending := key.trim_prefix("ninth_")
		if game.Ninth.ENDINGS.has(ending): return game.Ninth.ending_beats(game,ending)
		return catalog[key].beats
	if game.Ninth.active(game) and key == "raid":
		var place := "Hester makes room for a man still wearing the Palace kitchen’s work badge." if game.Ninth.chapter_actor_available(game,"speakeasy") else "A man still wearing the Palace kitchen’s work badge takes the only free chair by the service door."
		return [
			["Street",place+" He takes off his coat. ‘I helped carry the Meridian’s plates upstairs,’ he says. ‘I know where they keep them now.’"],
			["Street","Before he can point the room out on Hester’s plan, masked intruders push through the florist’s door."],
			["Sylvie Day","They went straight for the cabinet. Never even looked at the till."],
			["Pearl Finch","Leave the cards where they are. Get the staff out through the side door."]
		]
	var beats := []
	for row in catalog[key].beats:
		if row[0].begins_with("$"):
			beats.append(branch(game,row[0],key))
		else:
			beats.append(row)
	if key == "arrival5" and game.persona_id().is_empty() and game.inquiry().has("4"):
		var origin: Dictionary = game.backstories.origin(game.profile)
		if not origin.is_empty(): beats.append(["You",origin.beats[1]])
	if key == "arrival5" and game.circuit_file().has("first_stake"):
		beats.append(["You","Keep my ticket for a moment, June. There were two copies when I entered the Cellar. If my result goes to the rail office too, I want to see which book they put it in."])
	if key == "arrival9" and game.inquiry().has("8"):
		var why := "Len got his pencil back. I want him to see who bought the hours he wrote down." if game.inquiry()["8"] == "station" else "I read the signature aloud. It cost Nell her brother. I owe her the name on the other side of that payment."
		beats.append(["You",why])
	if key == "witness" and game.circuit_file().has("amended_from"):
		var terms: Dictionary = game.Narrative.GUARANTEES.get(game.circuit_file().get("guarantee",""),{})
		if not terms.is_empty():
			var recollection: String = game.settlement_recollection(terms.actor)
			var speaker: String = game.statements.witness_name(game,terms.actor)
			if game.circuit_person(speaker).status != "alive":
				beats.append(["Insert","Attached to the amended order, the original agreement in "+speaker+"’s hand. "+str(terms.letter),"guarantee"])
			elif recollection != "": beats.append([speaker,recollection])
	if key in ["publish","sign","leave","witness"]:
		if key == game.inquiry().get("12") and game.relief_account() != "":
			beats.append(["Street",game.relief_account()])
		if game.circuit_file().get("first_stake",{}).get("paid",false):
			var carbon := {
				"publish":"Ren, set the two halves of my entry slip side by side. People know what a game at the Cellar costs. Let them see what went through the relief book.",
				"sign":"I kept my first receipt. Leave it on the desk. When that caller comes in on Saturday, show me where his payment goes.",
				"leave":"This is the copy the cashier gave me when I won my first purse. Keep it, Nell. If anyone comes back to charge for that seat, it’s paid.",
				"witness":"Here’s my first entry slip for the families’ book. You can put my name beside the amount. I was there when it changed hands."
			}
			beats.append(["You",carbon[key]])
		var account: String = game.circuit_file().get("hearing_work",{}).get(key,"")
		if account != "": beats.append(["Insert",account,"hearing_account"])
		var testimony: Dictionary = game.depositions()
		if testimony.has("7"):
			if testimony["7"] == "ashore":
				beats.append(["Alice Dyer","I’m signing for my own wages this time. Mother, hold the paper flat."])
			else:
				beats.append(["Ruth Dyer","They made a space for Alice’s signature. I laid her shift card there. Nobody tried to give it back."])
		if game.inquiry().has("8") and key != "witness":
			if game.inquiry()["8"] == "station":
				beats.append(["Len","Six years they wrote my hours down for me. Give me the pen, Nell. I’ll finish this week myself."])
			else:
				beats.append(["Insert","Nell wraps Len’s last wage slip around his chalk. She puts it in the till beneath the coins.","len_chalk"])
		var kitchen: String = game.circuit_file().get("kitchen_promise","")
		var meeting: Dictionary = game.circuit_file().get("reckonings",{}).get("mara",{})
		if not meeting.is_empty():
			beats.append(["Street",game.statements.Reckonings.AFTER_HEARING[meeting.scene][int(meeting.pick)]])
		elif kitchen == "kept":
			beats.append(["Street","Mara lays two places at the kitchen table. Your spoon is still in the drawer where you left it."])
		elif kitchen == "broken":
			beats.append(["Street","There’s a supper tin on the step with your name on the lid. From inside you hear Mara draw the bolt."])
		if game.vane_record().has("carbon_outcome"):
			beats.append(["Ruth Dyer",branch(game,"$custody")[1]])
	return beats

func branch(game, cue: String, film_key := "") -> Array:
	var inquiry: Dictionary = game.inquiry()
	var file: Dictionary = game.circuit_file()
	var letter: bool = inquiry.get("4") == "letter"
	var saved: bool = inquiry.get("8") == "station"
	match cue:
		"$stake":
			match file.get("first_stake",{}).get("backer",""):
				"nell": return ["You","Nell put her share of our purse straight into a fare envelope. She wrote both amounts on the back, so either of us could check."]
				"bell": return ["You","Bell put me down for two credits. Nell kept her stake. I could tell which of us owed what by looking at his slip."]
			return ["You","At our table you can ask the scorer to read the names back. Who reads them back to the Palace?"]
		"$elias":
			match game.vane_record().get("1",""):
				"share": return ["You","Elias and I put our names on Alice’s line together. A printer can fit a third name if somebody stands there and waits."]
				"challenge": return ["You","When Elias read that result out, the room laughed. All Alice got for doing the work was a line Bell had to write in afterwards."]
			return ["You","Somewhere between the score sheet and the paper a person can lose a whole line."]
		"$letter":
			if not inquiry.has("4"): return ["Mara","Here’s the address inside the gum flap. I haven’t given it to anybody."]
			return ["Mara","Nell wrote on the paper from our chip supper. Even on the sorting floor Len will know whose hands folded that."] if letter else ["Mara","I’ll put the address inside my apron. If Nell asks me at supper, I’ll have to find a way to sit through it."]
		"$letter5":
			if not inquiry.has("4"): return ["June","Six seasons. Same staff number on every stamp. Keep the ticket against the lamp and you can read it."]
			return ["June","Len sent back a corner of Nell’s letter. He’s drawn a carriage window on it, with a latch on the outside."] if letter else ["June","He asked whether there was a letter from home. I could tell him Nell was still playing. I couldn’t give him her handwriting."]
		"$medicine":
			match game.depositions().get("6",""):
				"seal": return ["Ellis","That blank strip is where the boy lives. The original still has the address. Only the dispensary needs it."]
				"print": return ["Ellis","The printer set the time in bold figures. June had to take the boy out by the staff stairs."]
			return ["Ellis","This copy goes to the dispensary. Odd place for a sports result, wouldn’t you say?"]
		"$train":
			if not inquiry.has("8"): return ["June","The porter has gone to ask for the shift sheet. Wait here where he can find us."]
			return ["Len","Give us a minute. I’ve spent six years listening for that bell. My legs still think I ought to stand up."] if saved else ["June","The porter brought back his wage slip. They wouldn’t give me his coat. Said it belonged to the railway."]
		"$train8":
			if not inquiry.has("8"): return ["You","I’ll take down the number on the slip. Whoever comes back for the pay will need it."]
			return ["Len","Give me that pencil. I remember the day they moved my mark from one column to the other."] if saved else ["You","Then we take the slip. They can answer for his time in front of the people who paid."]
		"$alice":
			match game.depositions().get("7",""):
				"ashore": return ["Alice Dyer","I’ve got the pass in my own pocket. If that clerk says I’m still aboard his ferry, I want to hear him say it to my face."]
				"record": return ["Ruth Dyer","They gave us Alice’s boots. The porter got the size right. It’s the first thing the office ever got right about her."]
			return ["Ruth Dyer","My daughter’s name is in that crew book. I’d like to hear what rate they think they paid her."]
		"$train9":
			if not inquiry.has("8"): return ["You","Two queues at the same hatch. I’ll ask the clerk which book he puts our names in."]
			return ["You","Len put his own account on paper. This clerk is going to have to read two versions."] if saved else ["You","I’ll ask for the scorer’s wage account while the hatch is open. The railway owes this street an answer."]
		"$custody":
			match game.vane_record().get("carbon_outcome",""):
				"family": return ["Ruth Dyer","Six women carried that office copy. Nobody lost a shift. I brought you their names so you’d know who stood with you."]
				"kept": return ["Ruth Dyer","Elias stayed until the registrar initialled the correction. He washed his own cup afterwards. Never seen him do that before."]
				"broken": return ["Ruth Dyer","Elias gave his father the copy. That’s his account to settle. Yours is the chair by the stove. Come on, it’s getting cold."]
				"unanswered": return ["Ruth Dyer","I waited till the tea went cold. Then I took the envelope to the registrar myself. That little square is his RECEIVED stamp."]
			return ["Ruth Dyer","I brought the wash-house accounts. Read the address on the top bill before I show you the one underneath."]
		"$ruth":
			if not game.depositions().has("11"): return ["Vale","There’s a place at the rail for people with unpaid claims. Ruth can bring her own invoices when she’s ready."]
			return ["Vale","Ruth has the number. If they shut the door, she can call her claim through the keyhole."] if game.depositions().get("11") == "ruth" else ["Vale","Look for the Palace debit beside the laundry claim. The clerk may turn the page before you’ve read both."]
		"$printed_seat":
			if game.vane_record().has("5"):
				return ["Insert","Under the blotter is a printer’s order for the Bellwether tickets. Your name and Alice’s were set before the first deal. Beside the list of reserves, Vane senior initialled the charge. The space for the winner was left blank.","bellwether"]
			if file.has("first_stake") and inquiry.has("4"):
				return ["Insert","A pin still holds the Bellwether envelope to the committee order. The postmark is a day older than the signed result. Someone had reserved a place before the scorer knew who would fill it.","postmark"]
			return ["Insert","The clerk has two columns on his sheet. Entries are set in type. Results are written in chalk. He still has to ask the scorer for the last figure.","score_sheet"]
		"$finalist":
			var opponent: String = file.get("hearing_finalist",game.state.get("settlement_rival",{}).get("name",""))
			match opponent:
				"Elias Vane": return [opponent,"Father wanted my name above yours on this sheet. He can read the result in the paper like everyone else. Here, you take it to the rail."]
				"June": return [opponent,"Count them where the gallery can see. Last time I let a hand go by, the papers called it an accident."]
				"Vale": return [opponent,"That’s my count on the left. Date it before it goes past the rail. I’ve seen what a minute can cost a family."]
				"Sable": return [opponent,"My score goes on the sheet before I take the seal out of that drawer. Would somebody at the rail check my addition?"]
				"The Host": return [opponent,"Father always put the losing hand away face down. Turn mine over. I want them to see what it cost me to sit here."]
			return ["Street","Both scores go up on the board. A woman at the rail copies them onto the back of a tram ticket."]
		"$terms":
			var terms: Dictionary = game.Narrative.GUARANTEES.get(file.get("guarantee",""),{})
			if not terms.is_empty() and terms.ending == inquiry.get("12"):
				return ["Insert",terms.letter,"guarantee"]
			match inquiry.get("12"):
				"sign": return ["You","Have the street office send the caller up. I want to hear where that water will go."]
				"publish": return ["You","The vote goes on the front page. Send a copy to every house on the old riverbed."]
			return ["You","Keep the ledger where anyone tall enough to reach the till can ask to see it."]
		"$witness":
			if not inquiry.has("8"): return ["Nell","Put the chalk by the book. Anyone who comes in after closing can leave a name for me."]
			return ["Len","I’ll do the writing, Nell. First name, family name. Take as long as you like."] if saved else ["Nell","Leave Len’s chalk on the sill. When someone asks who used to sit here, I want to be the one who tells them."]
		"$quay":
			var wet := film_key == "Drowned"
			if game.state.get("visitor_duel",{}).get("paused",{}).get("story_revision",0) == game.Ninth.REVISION:
				return ["Street","From the quay the public Observatory is still visible. None of your papers mention the room you just left." if not wet else "Water covers the lower steps. On the landing there is a dry envelope with yesterday’s date."]
			match game.Tide.public_ruling(game):
				"publish": return ["Street","A typesetter carries the formes for the quay edition up two flights. There are still people who need those addresses." if wet else "The press starts up. Under yesterday’s printed addresses a fresh line gives the time the quay gates opened."]
				"sign": return ["Street","Above the watermark on the street office door, your signature is still legible. A neighbour nails the relief rota beside it." if wet else "Your agreement is back on the street office counter. The first caller wants to know whose shift it is to sound the all-clear."]
				"leave": return ["Street","The porter who waited outside the hearing has the upstairs landing open. One by one, wet shoes come off at his door." if wet else "The porter who waited outside the hearing unlocks the quay gate. This morning you can walk the rest of the way home together."]
				"witness": return ["Street","Water reaches the second shelf at Nell’s. She lifts the wages book higher. The Palace claim is void, and those families are still owed their pay." if wet else "At Nell’s the wages book lies open under the amended accounts. The first woman off the quay takes the pencil and signs for her own pay."]
			return ["Street","At the quay a porter chalks the highest water mark above the landing." if wet else "The first tram across the quay stops for a porter with his shoes in one hand."]
		"$promise":
			var tide: Dictionary = game.Tide.book(game)
			var promise: Array = game.Tide.PROMISES.get(tide.get("promise",""),[])
			if promise.is_empty(): return ["You","There’s still a light on at the landing. Somebody kept watch."]
			var outcome: String = tide.fate if film_key.is_empty() else film_key
			return ["Street",promise[2 if outcome == "Drowned" else 3]]
	return []

func figure_in_frame(table, stage: Control, actor: String, centre_x: float, mirror: bool) -> TextureRect:
	var texture: Texture2D = table.dialogue_figure(actor)
	if not texture: return null
	var image := preload("res://scripts/standing_figure.gd").new()
	stage.add_child(image)
	image.present(actor,texture,centre_x-175,350)
	if actor == "You" or table.game.playing_as(actor): table.game.Asylum.apply_appearance(table.game,image)
	image.flip_h = mirror
	image.set_meta("film_character",actor)
	return image

func draw(table, key: String, index: int, next: Callable, finish: Callable) -> void:
	var scene: Dictionary = catalog[key]
	var beats := resolved(table.game,key)
	index = clampi(index,0,beats.size()-1)
	var beat: Array = beats[index]
	var voice: String = beat[0]
	var player_name: String = table.game.persona_name()
	var is_player: bool = voice == "You" or (not table.game.persona_id().is_empty() and voice == player_name)
	var wide := voice == "Street"
	var insert := voice == "Insert"
	var illustration: String = beat[2] if beat.size() > 2 else scene.get("insert","")
	var motion: bool = not table.reduced_motion()
	var root: Control = table.overlay
	table.clear(root)
	var scenery := Control.new()
	scenery.name = "FilmScenery"
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scenery.clip_contents = true
	root.add_child(scenery)
	Stage.cover_viewport(scenery,1.0)
	table.cover_table_with(scenery)
	var frame := Control.new()
	frame.position = Vector2(30,48) if wide or insert else Vector2(0,180)
	frame.size = Vector2(900,384) if wide or insert else Vector2(960,390)
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var room: String = beat[3] if beat.size() > 3 else scene.room
	var tide_quay := key in ["Drowned","Daybreak"] and index == beats.size()-1
	if tide_quay:
		room = "tide_" + key.to_lower() + "_quay"
	var painting: Texture2D = table.generated_art.texture("venue_"+room)
	if room=="apartment" and table.game.Asylum.partner(table.game): painting=load(table.game.Asylum.SUITE)
	elif painting == null: painting = load("res://assets/art/"+room+".png")
	var back := Stage.backdrop(scenery)
	back.texture = painting
	back.name = "FilmBackdrop"
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	Stage.animate_room(back,room,motion)
	if motion:
		back.offset_left = -28
		back.offset_right = 28
		var slide := back.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
		slide.tween_property(back,"offset_left",-48 if index % 2 else -8,5.0)
		slide.tween_property(back,"offset_right",8 if index % 2 else 48,5.0)
	if insert:
		var shade: Panel = table.panel(scenery,Rect2(),Color("#11132184"))
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var plate := TextureRect.new()
		plate.name = "EvidencePlate"
		plate.texture = load("res://assets/art/inserts/"+illustration+".png")
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.size = Vector2(612,344)
		plate.position = Vector2(144,4)
		frame.add_child(plate)
		if illustration == "bellwether":
			# The printed form leaves these names for the current save.
			var names: Label = table.label_at(plate,player_name+"  /  Alice Dyer",Rect2(235,164,256,26),17,Color("#282021"))
			var typeface := preload("res://assets/art/DejaVuSerif-Bold.ttf")
			names.add_theme_font_override("font",typeface)
			var length := typeface.get_string_size(names.text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
			names.add_theme_font_size_override("font_size",mini(17,floori(17 * names.size.x / maxf(1,length))))
		if motion:
			plate.pivot_offset = plate.size / 2
			plate.scale = Vector2(.96,.96)
			plate.create_tween().set_trans(Tween.TRANS_SINE).tween_property(plate,"scale",Vector2.ONE,3)
	elif not wide:
		var speaker := "You" if is_player else voice
		var centre := 178.0 if is_player else 782.0
		var listener := ""
		if is_player:
			for other in range(index-1,-1,-1):
				var previous: String = beats[other][0]
				if previous not in ["Insert","Street","You",player_name]:
					listener = previous
					break
		else: listener = "You"
		if listener != "":
			var image := figure_in_frame(table,root,listener,782.0 if is_player else 178.0,is_player)
			if image: image.modulate = Color("#aaa0a5")
		var portrait := figure_in_frame(table,root,speaker,centre,not is_player)
		if portrait and motion:
			var final_x := portrait.position.x
			portrait.position.x += 24 if is_player else -24
			portrait.modulate.a = .1
			var enter := portrait.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			enter.tween_property(portrait,"position:x",final_x,.5)
			enter.tween_property(portrait,"modulate:a",1.0,.34)
	if wide and (key in ["arrival1","arrival5","close8","arrival9"] or key == "Drowned" and not tide_quay or key == "Daybreak" and index == 0):
		var exposure := preload("res://scripts/film_exposure.gd").new()
		scenery.add_child(exposure)
		exposure.stage(key,motion)
	table.panel(root,Rect2(30,5,table.PIXEL.get_string_size(scene.title,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+26,38),Color("#171621db"))
	table.label_at(root,scene.title,Rect2(35,6,870,37),24,table.GOLD)
	var dialogue := Rect2(220,381,520,171) if not (wide or insert) else Rect2(95,434,770,118)
	var caption_panel: Panel = table.panel(root,dialogue,table.DARK,table.GOLD)
	var inset := dialogue.grow(-16)
	var speaker_label: Label
	if not (wide or insert):
		var name := player_name if is_player else voice
		if not is_player and table.game.Ninth.PARTNER_ENDINGS.has(voice):
			name = table.Emphasis.Speech.display_name(voice)
		speaker_label = table.label_at(root,name,Rect2(inset.position,Vector2(inset.size.x,27)),21,table.GOLD)
		inset.position.y += 32
		inset.size.y -= 32
	var caption_ink: Color = table.INK if wide or insert else table.Emphasis.Speech.colour("You" if is_player else voice,table.game)
	var caption: Label = table.bounded_text(root,beat[1],inset,FrontSettings.reading_size(20),caption_ink)
	caption.max_lines_visible = -1
	caption.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var extra := maxf(0,caption.get_line_count() * (caption.get_line_height() + caption.get_theme_constant("line_spacing")) - inset.size.y + 2)
	if extra > 0:
		caption_panel.position.y -= extra
		caption_panel.size.y += extra
		caption.position.y -= extra
		caption.size.y = inset.size.y + extra
		if speaker_label: speaker_label.position.y -= extra
	table.button(root,"PAUSE GAME",Rect2(45,561,155,34),table.open_pause).tooltip_text = "Pause this scene and open game settings."
	var skip: Button = table.button(root,"SKIP SCENE",Rect2(220,561,146,34),finish)
	skip.tooltip_text = "Return to the story after this scene."
	var last := index == beats.size()-1
	var first_arrival := key == "ninth_opening"
	# Keep the first arrival's advance control clear of the venue's Leave button.
	var advance_x := 760 if first_arrival else 586
	var advance: Button = table.button(root,"CONTINUE" if last else "NEXT",Rect2(advance_x,561,154,34),finish if last else next,true)
	advance.grab_focus()
	var timer := Timer.new()
	timer.one_shot = true
	root.add_child(timer)
	var reading: int = table.front_settings.values.film_reading if table.front_settings else 1
	var seconds_per_word := .65 if reading == 2 else .40
	timer.wait_time = maxf(4.5,2.0 + str(beat[1]).split(" ",false).size() * seconds_per_word)
	timer.timeout.connect(finish if last else next)
	var automatic: bool = table.game.state.get("film_resume",{}).get("auto",reading > 0 and not first_arrival)
	var toggle: Button = table.button(root,"HOLD TEXT" if automatic else "AUTO PLAY",Rect2(381,561,155,34),func():
		var enabled := timer.is_stopped() or timer.paused
		if table.game.state.has("film_resume"):
			table.game.state.film_resume.auto = enabled
			table.save_state()
		if timer.is_stopped(): timer.start()
		timer.paused = not enabled
		root.get_node("Playback").text = "HOLD TEXT" if enabled else "AUTO PLAY")
	toggle.name = "Playback"
	toggle.tooltip_text = "Pause or resume timed subtitles and scene cuts."
	if automatic: timer.start()
