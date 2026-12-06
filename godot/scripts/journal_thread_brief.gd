extends RefCounted

const CrateInvestigation = preload("res://scripts/cellar_investigation.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const Ringside = preload("res://scripts/ringside_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")
const GuideTalks = preload("res://scripts/evening_conversations.gd")
const FAMILY_RENEWAL_NOTE := "June offered to vouch for you again at the family drawers."

static func family_drawers_access(game) -> String:
	if game.Ninth.society_sponsor_available(game,5): return ""
	var line := "June is no longer vouching for you." if game.patron_available("June") else "June is unavailable to vouch for you."
	if game.Ninth.june_apology(game) == "pending":
		line += " The steward has your apology for her next shift."
	elif game.Ninth.june_reserves_her_word(game):
		line += " She agreed to speak to you again. Her introduction is still withdrawn."
	var barrier: String = game.private_hostility(5)
	if not barrier.is_empty(): return line+" "+barrier
	match game.Ninth.society_credential(game,5):
		"standing": return line+" The performers will vouch for you at the family drawers. You can visit without June."
		"invitation": return line+" Your separate private-table invitation still admits you to the family drawers."
	return line+" You’ll need someone else to vouch for you. The families admit guests on the musicians’ list or with a private-table invitation of their own."

static func enid_message_note(game) -> String:
	match game.Ninth.record(game).get("enid_message",""):
		"promise": return "You passed June’s message to Enid. If June reaches the train, the porter will ask her to wait at the outside door after the count."
		"score": return "You showed Enid the Blue Note score. She didn’t recognise the tune."
	return ""

static func rescue_summary(game) -> String:
	var plot: Dictionary = game.Ninth.record(game)
	var recap: String
	match plot.choices.get("carriage",""):
		"save_alice": recap = "You brought Alice Dyer home. The Night Mail pulled away with Len still aboard."
		"save_len": recap = "You brought Len home. When the crew reached the carriage again, they found Alice Dyer dead."
		"save_both": recap = "Both Alice Dyer and Len made it onto the platform and came home."
		"leave_train": recap = "The Night Mail left with Len and Alice Dyer aboard. Neither came home that night."
		_: return ""
	if game.Ninth.LastCarriage.book(game).get("stage","") == "resolved" or plot.get("second_rescue",false):
		recap += " On a later visit to the platform, you and Nell brought Len home."
	return recap

static func receiver_comparison_note(game) -> String:
	match game.Ninth.sylvia_comparison(game):
		"reported": return "You told Sylvia what you remembered of the receiver bulletin. She entered the time under your name."
		"carried": return "You showed Sylvia the original roll. She copied the time mark into her book and handed it back."
		"posted": return "Sylvia had Tesla’s copy when you spoke. She pointed out his time mark beside the score."
	return ""

static func timing_session_note(game) -> String:
	if game.Ninth.record(game).get("prepared_visits",{}).has("Sylvia Crane"):
		return "You called the seconds while Sylvia worked the shutter. You kept your timing slip for the final. Sylvia kept hers in the camera case."
	return ""

static func publication_note(game) -> String:
	var signature := " You signed your account for the Gazette." if game.Ninth.record(game).has("palace_signature") else ""
	var player_is_editor: bool = game.playing_as("Ren Navarro")
	match game.Ninth.record(game).get("publication",""):
		"none": return "You kept your account out of the Gazette."
		"human":
			var account := "You published what the Palace patrons did." if player_is_editor else "You gave Ren your account of what the Palace patrons did."
			return account+" The research stayed private."+signature
		"research":
			var topics := PackedStringArray()
			var subject_names := {"palace/plates":"the engraved plates","palace/histories":"the three histories","palace/sky_pair":"the two skies"}
			for subject: String in subject_names:
				var receipts: Array = game.Ninth.Knowledge.sources(game,subject,"The Harbour Gazette") if player_is_editor else []
				# Earlier Ren careers filed the publication copies under their own name.
				if receipts.is_empty(): receipts = game.Ninth.Knowledge.sources(game,subject,"Ren Navarro")
				for receipt in receipts:
					if receipt.channel == "research supplied for publication" and receipt.get("via","") == "player":
						topics.append(subject_names[subject])
						break
			var account := "You published the patrons’ actions and the research." if player_is_editor else "You authorised Ren to publish the patrons’ actions and the research."
			if not topics.is_empty():
				var last := topics[topics.size()-1]
				topics.resize(topics.size()-1)
				var subjects := last if topics.is_empty() else ", ".join(topics)+" and "+last
				account += (" The account covers " if player_is_editor else " You told Ren about ")+subjects+"."
			return account+signature
	return ""

static func receiver_post_note(game) -> String:
	if game.Ninth.sylvia_has_copy(game): return "Tesla’s copy reached Sylvia at the Observatory."
	var plot: Dictionary = game.Ninth.record(game)
	var dispatch: Dictionary = plot.get("knowledge_dispatches",{}).get("town/future_signal/Nikola Tesla/Sylvia Crane",{})
	match dispatch.get("state",""):
		"pending": return "Tesla has sent a private copy to Sylvia at the Observatory."
		"undelivered": return "Tesla’s copy could not be delivered."
	return ""

static func sky_post_note(game) -> String:
	if game.Ninth.dorian_has_prints(game): return "Dorian received the prints at the Counting Room."
	var dispatch: Dictionary = game.Ninth.record(game).get("knowledge_dispatches",{}).get("palace/sky_pair/Sylvia Crane/Dorian Quill",{})
	match dispatch.get("state",""):
		"pending": return "Sylvia has sent Dorian copies of both prints."
		"undelivered": return "The courier could not deliver the prints to Dorian."
	return ""

# Only use discoveries already admitted to this career's journal.
static func describe(game: CassinoCampaign, key: String, thread: Dictionary) -> Dictionary:
	if key.begins_with(game.Festivals.PREFIX): return thread
	if key.begins_with("personal_evening/"):
		var entries: Array = thread.get("parts",[])
		var last: Array = entries.back() if not entries.is_empty() else ["",""]
		var objective: String = last[1] if last[0] == "Next step" else ""
		return {"title":thread.title,"summary":thread.get("summary",last[1]),"objective":objective,"route":""}
	if key == CrateInvestigation.KEY: return CrateInvestigation.brief(game)
	if LocalInvestigations.owns_key(key) and not thread.has("archived_summary"): return LocalInvestigations.brief(game,key.trim_prefix(LocalInvestigations.PREFIX))
	if key == WashTicket.KEY and not thread.has("archived_summary"): return WashTicket.brief(game)
	if key == ClockCase.KEY and not thread.has("archived_summary"): return ClockCase.brief(game)
	if key == Ringside.KEY and not thread.has("archived_summary"): return Ringside.brief(game)
	var parts: Array = thread.get("parts", [])
	var brief := {"title": str(thread.title), "summary": "", "objective": "", "route": ""}
	if thread.has("archived_summary"):
		brief.summary = thread.archived_summary
		return brief
	if key.begins_with("variant_") and game.Evenings.INVITES.has(key.trim_prefix("variant_")):
		_invitation(game, key.trim_prefix("variant_"), brief)
	elif thread.has("witness"):
		_witness(game, thread.witness, brief)
	else:
		if not parts.is_empty():
			_read_note(str(parts.back()[1]), brief)
			if brief.summary.is_empty() and parts.size() > 1:
				var prior := {"summary":"","objective":"","route":""}
				_read_note(str(parts[-2][1]), prior)
				brief.summary = prior.summary
		if key.begins_with("tide/"):
			_egg_trail(game,key.trim_prefix("tide/").to_int(),brief)
		if key == "lantern_raid" and game.Ninth.active(game) and game.lantern_closed():
			brief.summary = "Intruders stopped play at the Paper Lantern. Pearl sealed the unfinished hand."
			brief.objective = "Rest at the apartment, then return to the Paper Lantern to finish the match."
		if key == "receiver_bulletin":
			var plot: Dictionary = game.Ninth.record(game)
			brief.summary = str(parts.back()[1])
			if plot.has("receiver_returned"):
				brief.objective = ""
			elif plot.has("receiver_heard"):
				if not game.patron_available("Nikola Tesla"):
					brief.objective = "There is no visiting date for Tesla. You still have the roll."
				elif game.Social.refuses(game,"Nikola Tesla") or game.Household.distant(game,"Nikola Tesla"):
					brief.objective = "Tesla is unwilling to discuss the bulletin with you."
				elif not game.Town.host_present(game,"tesla"):
					brief.objective = game.Town.host_absence(game,"tesla") + " Bring the figures to the Generating Room when Tesla returns."
				else:
					brief.objective = "Take the score back to Tesla at the Generating Room to compare it with the roll."
			elif game.apartment().night < plot.receiver_due:
				brief.objective = "After your next rest, tune the apartment wireless to WCCR · Circuit Wire and listen for the Ferry match result."
			else:
				brief.objective = "Tune the apartment wireless to WCCR · Circuit Wire and listen to the Ferry match result."
		if key == "knowledge/observatory":
			var plot: Dictionary = game.Ninth.record(game)
			var account := PackedStringArray()
			var floor_talk: Dictionary = plot.get("sky_floor",{})
			if floor_talk.get("fixture",false):
				account.append("Sylvia explained how she records the exposure times.")
			elif game.Ninth.Knowledge.learned(game,"town/future_signal"):
				account.append("Tesla’s disconnected receiver printed a score for the next evening’s match.")
			var comparison := receiver_comparison_note(game)
			if not comparison.is_empty(): account.append(comparison)
			if game.Ninth.sylvia_comparison(game) != "posted":
				var post := receiver_post_note(game)
				if not post.is_empty(): account.append(post)
			if floor_talk.get("arrival",false):
				account.append("Sylvia checked the posted time against the one you had given her.")
			var timing := timing_session_note(game)
			if not timing.is_empty(): account.append(timing)
			if plot.choices.has("penthouse") and game.Ninth.Knowledge.learned(game,"palace/sky_pair"):
				account.append("Two photographs from one night show different stars above the same roof. Both sleeves give the same exposure time.")
				var prints := sky_post_note(game)
				if not prints.is_empty(): account.append(prints)
			if not account.is_empty(): brief.summary = " ".join(account)
			if thread.get("status","").is_empty(): brief.objective = _public_step(game)
		if key == "observatory":
			var tide := game.Tide.book(game)
			if tide.round < game.Tide.FIELD.size():
				brief.summary = "The assembled egg secured your invitation to the Tide Observatory."
				if tide.round > 0: brief.summary += " You have won %d of the six seats." % tide.round
				if tide.round >= 4 and int(tide.get("vestments",0)) < 2:
					var step := int(tide.get("vestments",0))
					var garment: String = game.Wardrobe.CLOTHES[[34,33][step]][0]
					brief.objective = "Wear the %s and visit the Keeper’s Stair for the fitting." % garment
				else:
					brief.objective = "Present the egg at the Tide Observatory to play %s." % game.Tide.FIELD[tide.round][0]
					if tide.round >= 4 and game.apartment().outfit != 35:
						brief.objective = "Put on the finished robes, then present the egg at the Tide Observatory to play %s." % game.Tide.FIELD[tide.round][0]
		if key == "sail_loft" and not game.SailLoft.book(game).has("gift"):
			brief.objective = "Visit May Salter at Salter’s Draw Rooms to help her clear out the chairs."
		if key == "knowledge/finch_exhibition" and not game.Ninth.record(game).choices.has("casino"):
			var accounts := PackedStringArray()
			for part: Array in parts: accounts.append(part[1])
			brief.summary = " ".join(accounts)
			brief.objective = _public_step(game)
		if key == "ninth_seat" and not game.Ninth.record(game).has("ending"):
			brief.objective = _public_step(game)
		if key == "asylum" and thread.has("courtship_summary"):
			brief.summary = thread.courtship_summary
			brief.route = "World Map → The Asylum → The owners’ booth. " + game.Asylum.SHIFT_HOURS
		if thread.has("objective"):
			brief.objective = thread.objective
		var requests: Array = thread.get("requests", [])
		if not requests.is_empty() and (str(brief.objective).is_empty() or key.begins_with("request/")):
			var request: Dictionary = requests.front()
			if str(brief.summary).is_empty():
				brief.summary = str(request.get("record", {}).get("body",request.subject))
			if request.kind in ["venue","visitor"]:
				var who: String = request.record.speaker if request.kind == "venue" else game.social_actor(request.record.actor)
				brief.objective = "At %s, open this request and answer %s before leaving the fixture." % [request.place,who]
			elif game.Requests.at_venue(request.kind):
				brief.objective = "Answer the request at %s." % request.place
			else:
				var deadline := str(request.place).get_slice(" · ",1)
				brief.objective = "Answer the request at the apartment%s." % (" " + deadline if deadline != "" else "")
		if str(brief.summary).is_empty() and not parts.is_empty():
			brief.summary = str(parts.back()[0])
	if thread.get("status","") != "":
		if key == "knowledge/find_len" and game.Ninth.record(game).choices.has("carriage"):
			brief.summary = rescue_summary(game)
		brief.objective = ""
		brief.route = ""
	else:
		_apply_current_step(game,key,brief)
	return brief

static func _public_step(game: CassinoCampaign) -> String:
	if game.is_guest_duel():
		return "Return to the public fixture at %s after leaving this private table." % game.venue_at(game.frontier()).name
	return game.public_objective(false)

# Use the same saved milestones as the people and rooms that accept the action.
static func _apply_current_step(game: CassinoCampaign,key: String,brief: Dictionary) -> void:
	if game.Town.sites.has(key):
		var stage: int = game.Town.record(game,key).get("stage",0)
		if stage in [1,2]:
			var setting: Dictionary = game.Town.site(game,key)
			brief.summary = "%s asked you to help. “%s”" % [setting.actor,setting.opening]
			if stage == 2: brief.summary += " "+game.Town.FIELD_NOTES[key]
			brief.objective = game.Town.objective(game,key)
		elif stage == 0:
			var site: Dictionary = game.Town.site(game,key)
			if not game.Town.request_hold(game,key).is_empty():
				brief.objective = preload("res://scripts/rumours.gd").next_contact(game,key)
				brief.route = ""
			else:
				brief.objective = "Speak to %s at %s. Open %s." % [site.actor,site.name,game.Town.hours(key)]
				if game.Town.open(game,key) and not game.Town.host_present(game,key):
					brief.objective += " "+game.Town.host_absence(game,key)
		return
	match key:
		"knowledge/find_len":
			var plot: Dictionary = game.Ninth.record(game)
			var choices: Dictionary = plot.choices
			if choices.has("billiards") and not choices.has("lock-in"):
				brief.summary = game.Ninth.Knowledge.rail_letter_account(game)
				var conversation := game.Ninth.Knowledge.nell_conversation_note(game)
				if not conversation.is_empty(): brief.summary += " "+conversation
				var post := game.Ninth.Knowledge.nell_letter_update(game)
				if not post.is_empty(): brief.summary += " "+post
			elif choices.has("jazz") and not choices.has("carriage"):
				brief.summary = game.Ninth.Knowledge.blue_note_account(game)
				var message := enid_message_note(game)
				if not message.is_empty(): brief.summary = message
			elif choices.has("lock-in") and not choices.has("jazz"):
				brief.summary = plot.get("scene_notes",{}).get("lock-in","")
				if choices["lock-in"] == "read_kitchen_record" or brief.summary.is_empty() or brief.summary == game.Ninth.SCENES["lock-in"].lead:
					brief.summary = game.Ninth.outcome(game,"lock-in",choices["lock-in"])
			# Len’s leads before the Night Mail are advanced by the public fixture.
			# The opening evidence can be read well before the first title.
			if not choices.has("carriage"):
				brief.objective = _public_step(game)
		"ward_patient":
			if not game.Ninth.WardCase.record(game).is_empty():
				brief.summary = "A patient asked for help making a complaint about Dr Harrow’s evening interviews. The nurse showed you Mrs Harrow’s signed death notice while Mrs Harrow was working just across the ward."
			brief.objective = game.Ninth.ward_patient_objective(game)
		"night_mail": _disputed_sweep(game,brief)
		"cellar_stool":
			if game.CellarLife.record(game,"stool").get("stage","") == "asked":
				brief.summary = "Dot counts the practice hands. She wants her aunt to give her a turn when the room is full."
				brief.objective = game.CellarLife.stool_lead(game)
		"blue_note","blue_note_reference": _missing_trumpet(game,brief,key == "blue_note_reference")
		"mercy_ann":
			var file := game.Week.wharf_record(game)
			if file.has("register"): brief.objective = "Take the rubbing to the tide clerk at the Tide Office to put the missing name back in the register."
			elif file.has("knot"): brief.objective = "Inspect the old galley bench beside the slip at Sunset Pier."
			elif file.has("ledger"): brief.objective = "Take the blue twine from the paybook to the menders at the Net Loft."
		"railway_pass":
			if game.Evening.book(game).has("choice") and not game.apartment().read.has("arches_pass"):
				brief.objective = "Check apartment Post for news of the square-punched passes."
			elif game.Evening.book(game).get("offer_reply","") == "accepted" and not game.Evening.book(game).has("choice"):
				brief.objective = game.Requests.local_journal(game,"marnie")
		"sail_loft":
			var visit := game.SailLoft.book(game)
			if game.QuestRewards.pending(game).has("sail_loft/brass_check"):
				brief.summary = "You helped May close the poker room. She offered you her brass No. 12."
				brief.objective = "Open Journal → Campaign → Review quest rewards to accept May’s brass No. 12."
			elif visit.has("gift") and not visit.get("shown",false):
				brief.objective = "Show May’s brass No. 12 to Gus at the Boiler Room and ask who sat there."
		"band_receipts":
			if not game.profile.get("band_voucher_paid",false): brief.objective = game.staff.receipt_lead(game)
		"antwerp_sheet":
			brief.objective = "Ask Ida at the Copper Cellar bar for Verbeeck’s sheet and solve the two-card position."
		"local_introductions":
			var contacts := preload("res://scripts/rumours.gd").local_contacts(game)
			if not contacts.is_empty():
				brief.objective = "Ask %s at %s where the regulars go after closing." % [contacts[0].actor,contacts[0].venue]

static func _disputed_sweep(game: CassinoCampaign,brief: Dictionary) -> void:
	var job := game.NightMail.book(game)
	if not job.has("route") or job.has("request_closed"): return
	brief.summary = "Mae’s cutting credits her with a sweep. Leo Birch served at the disputed table."
	if job.get("settled",false):
		brief.summary = game.NightMail.filed_result(game)
		brief.objective = "Read the follow-up to the ruling in apartment Post."
	elif job.get("heard",false):
		brief.summary = "Leo said he found a king under his tray. Mae’s printed score credits her with a sweep."
		if job.has("proof"): brief.summary += " You checked the capture with Leo."
		if game.NightMail.inquiry_active(game):
			brief.route = "World Map → The Night Mail → Visit Bar → People Here → Who’s free to talk. Arthur Beck works Monday, Tuesday, Wednesday, Friday and Sunday."
			brief.objective = "Give Arthur Beck your account of the hand. You can first put Leo’s statement to him." if job.has("scorer_statement") else game.NightMail.HEARING
			return
		brief.route = game.NightMail.DIRECTIONS
		if job.has("choice"):
			brief.summary += " Your decision is on file."
			brief.objective = "Win the free qualifier for The Purser’s Cabin at the Night Mail so the scorer enters your decision."
		else: brief.objective = "At the free qualifier for The Purser’s Cabin, show the scorer the cutting and decide how to record the hand."
	elif not game.venue_reached("carriage"): brief.objective = "Reach the Night Mail. Find Leo Birch under People Here at the bar and show him the cutting."
	elif game.Social.refuses(game,"Leo Birch"): brief.objective = "Keep Mae’s cutting. Leo Birch is unwilling to discuss the hand."
	else: brief.objective = "Find Leo Birch under People Here at the Night Mail bar and show him the cutting. Ask what was under his tray."

static func _missing_trumpet(game: CassinoCampaign,brief: Dictionary, reference: bool) -> void:
	var job := game.BlueNote.book(game)
	if not job.has("route") or job.has("request_closed"): return
	var route: Dictionary = game.BlueNote.ROUTES[job.route]
	brief.summary = "Leon’s trumpet is at the parcels window. The clerk won’t release it on a band ticket."
	if job.has("findings") and not reference:
		brief.summary = job.finding_result
		brief.objective = ""
		return
	if not job.has("recovered"):
		if not game.venue_reached("jazz"): brief.objective = "Reach the Blue Note on the circuit and ask for Leon at the bar."
		elif game.BlueNote.inquiry_active(game):
			brief.objective = game.BlueNote.inquiry_objective(game)
		elif job.get("at_hatch",false):
			brief.summary += " "+str(route.scene)
			brief.objective = "Return to the parcels window beside the Blue Note bar. Speak to the clerk about the trumpet."
		else: brief.objective = "Go to the parcels window beside the Blue Note bar. Help Leon identify his trumpet case for the clerk."
		return
	if not job.recovered:
		brief.summary = job.get("finding_result","Leon played the shortened set without his trumpet.")
		brief.objective = "Read the Blue Note programme in apartment Post."
		return
	brief.summary = str(job.get("finding_result",route.outcome))+" Leon played the second set."
	if not game.apartment().mail.has("band_reference"):
		brief.objective = "Rest at the apartment and check Post for the promised introduction."
	elif not job.get("filed",false):
		brief.objective = "Open Post and read the letter of introduction from %s." % route.contact
	else:
		var district: int = route.district
		var room: String = game.Circuit.ROOMS[district][0]
		var deck: String = game.color(job.color).name
		brief.summary += " Your name is on the guest list for %s." % room
		if game.state.color != job.color: brief.objective = "Return to the %s circuit to use the reference at %s." % [deck,room]
		elif not game.circuit_access(district): brief.objective = "Reach table %d on the %s circuit to use your reference at %s." % [game.statements.opening_level(game,district),deck,room]
		else:
			var venue := game.venue_at(game.private_room_level(district))
			brief.objective = "Win a fixture at %s in %s using Leon’s reference." % [room,venue.name]
			brief.route = game.private_room_directions(district)

const INVITATION_STORIES := {
	"moss":"%s has arranged a supper game at the porter's side table. The winner signs the supper ledger.",
	"osric":"%s has borrowed the supper room for a game where each player keeps their own running score.",
	"ren":"%s keeps a pack beside the piano and has invited you to play after the band's last set.",
	"vera":"%s has invited you to play after the last set. She deals a replacement every time either player lays a card.",
	"ida":"%s inherited her corner man's pegging board. She's invited you to play Spade Cassino so she can put it to use again.",
	"gideon":"%s wants to play with a clean pack and a pegging board so you can both check the spade count.",
	"marnie":"%s found a forty-card pack behind a false cabinet bottom. She wants to show you the game it was made for.",
	"milo":"%s has taken the courts out of the kitchen pack to teach you the game he plays with his father."
}

static func _invitation(game: CassinoCampaign, variant: String, brief: Dictionary) -> void:
	var host: String = game.Evenings.host_id(game,variant)
	var who: String = game.visitors.npc(host).name
	var venue: Dictionary = game.venue_at(game.Evenings.venue_level(game,variant))
	brief.summary = INVITATION_STORIES[host] % who
	if game.apartment().get("declined_variants",{}).has(variant):
		brief.summary += " You declined the invitation."
		return
	if game.apartment().get("variant_wins", {}).has(variant):
		brief.summary += " You won the match."
		return
	brief.summary += " The table is at %s. Opening evenings: %s." % [venue.name,game.Week.hours(venue.id)]
	brief.route = "World Map → %s. Approach %s from the venue floor.\nOpen %s." % [venue.name,game.Evenings.ENTRANCE,game.Week.hours(venue.id)]
	if game.state.get("visitor_duel",{}).get("variant","") == variant:
		brief.objective = "Finish your %s Cassino match with %s." % [variant,who]
		return
	if not game.Evenings.booked(game,variant):
		var barrier: String = game.Evenings.booking_barrier(game,variant)
		brief.objective = barrier if not barrier.is_empty() else "You haven’t replied. You can accept the invitation in apartment Post."
		return
	brief.summary += " You accepted the invitation."
	var hold: String = game.Evenings.unavailable(game,variant,true)
	if not hold.is_empty():
		brief.objective = hold
	elif not game.Week.open(venue.id, game.apartment().night):
		brief.objective = "Meet %s at %s in %s on an opening night to play %s Cassino." % [who,game.Evenings.ENTRANCE,venue.name,variant]
	else:
		brief.objective = "Meet %s at %s in %s to play %s Cassino." % [who,game.Evenings.ENTRANCE,venue.name,variant]

static func _maker(game: CassinoCampaign,room: Dictionary,brief: Dictionary) -> void:
	var host: Dictionary = room.champion
	var id: String = host.witness
	var case := game.champion_investigation(id)
	var title: String = case.get("title",game.statements.cases[id].title)
	var who: String = game.statements.witness_name(game,id)
	brief.summary += " Champion’s reference · %s signed a reference for “%s”." % [host.name,title]
	var pending: String = game.Tide.pending_inlay_lead(game,room)
	if not pending.is_empty():
		brief.objective = pending
	elif game.champion_case_filed(room):
		brief.objective = "Return to %s and challenge %s to the title rematch." % [room.name,host.name]
	elif not case.is_empty():
		brief.objective = game.champion_leads(id).front()
	elif not game.statements.available(game,id):
		brief.objective = "Keep the reference until campaign table %d, when you can open %s’s statement." % [game.statements.opening_level(game,game.statements.cases[id].district),who]
	elif game.can_file_champion_carbon(room):
		brief.objective = "Open “%s · A signed reference” in apartment Post%s. File the maker’s carbon to arrange the rematch." % [host.name," under Match receipts and references" if game.Ninth.active(game) else ""]
	elif game.statements.awaiting_first_statement(game,game.statements.record(game,id)):
		brief.objective = "Rest at home. %s will have the first account for “%s” the following evening." % [who,title]
	elif not game.statements.trade_source(game,id).is_empty():
		brief.objective = "Open the statement “%s” at the apartment desk and choose “%s”." % [title,game.statements.trades[id].action]
	else:
		brief.objective = "Finish %s’s statement, “%s”, at the apartment desk to arrange the rematch." % [who,title]

static func _egg_trail(game: CassinoCampaign,index: int,brief: Dictionary) -> void:
	var tide := game.Tide.book(game)
	var step: int = tide.steps[index]
	if step == 3 and index == 2:
		var remaining := game.Tide.missing_inlays(game)
		var needs_white: bool = game.progress("white").cleared < game.LEVELS
		var white := "Before the keeper can invite you, win the White circuit’s final table."
		if not remaining.is_empty():
			var room: Dictionary = remaining.front()
			brief.summary = "%s has your address for the invitation. The egg still needs %d champion %s." % [game.Tide.keeper(game,index),remaining.size(),"inlay" if remaining.size()==1 else "inlays"]
			if not game.champion_reference(room.champion.witness).is_empty():
				_maker(game,room,brief)
			else:
				brief.objective = "Win the title at %s for %s’s signed reference." % [room.name,room.champion.name]
			if needs_white: brief.summary += " "+white
		elif needs_white:
			brief.objective = white
	elif step == 4:
		var host: String = game.Tide.keeper(game,index)
		var venue: Dictionary = game.venue_at((index+1)*4) if index < 2 else {"id":"service_stair","name":"The Keeper’s Stair"}
		var conflict: String = game.NightRoster.conflict(game,host,venue.id)
		brief.summary = "%s sent you a private invitation." % host
		brief.objective = conflict if conflict != "" else "Meet %s at %s for the invited match." % [host,venue.name]
		brief.route = game.Tide.appointment_address(game,index)

static func _witness(game: CassinoCampaign,id: String, brief: Dictionary) -> void:
	var cases = game.statements
	var arc: Dictionary = cases.cases[id]
	var record: Dictionary = cases.record(game,id)
	var who: String = cases.witness_name(game,id)
	brief.summary = arc.premise
	var conversations: Array = record.get("history",[])
	if record.has("ending"):
		brief.summary += " " + str(arc.endings.get(record.ending,record.ending))
	elif not conversations.is_empty():
		brief.summary += " " + str(conversations.back().reaction)
	if game.circuit_file().get("champion_references",{}).has(id):
		for level in range(1,game.LEVELS+1):
			var room := game.venue_at(level)
			if room.get("champion",{}).get("witness","") == id and not game.Tide.book(game).get("inlays",{}).has(room.id):
				_maker(game,room,brief)
				# An exhibit already carried has its own outstanding commitment.
				if record.get("commission","") not in ["carrying","delivered"]: return
				break
	match record.get("commission",""):
		"carrying":
			brief.route = cases.directions(game,id)
			var site: String = arc.commission.site
			var annex: bool = game.Circuit.ANNEXES.has(site)
			var district: int = game.Circuit.district(site) if annex else site.substr(1).to_int()
			var venue: String = game.venue_at(game.private_room_level(district,site if annex else "")).name
			brief.objective = "Take %s to %s. Win the qualifier for %s so the scorer can sign your receipt." % [arc.exhibit,venue,cases.destination(id)]
			if str(brief.route).begins_with("Keep the exhibit"): brief.objective = brief.route
			if record.get("returned_unsigned",false): brief.summary += " The scorer returned the exhibit unsigned after your loss."
			return
		"delivered":
			brief.summary += " The scorer at %s signed for %s." % [cases.destination(id),arc.exhibit]
			if record.get("receipt_reported",false): brief.summary += " " + cases.delivery_report(game,id)
			if not record.get("receipt_reported",false): brief.objective = "Open %s’s statement and report the signed receipt." % who
			return
		"declined": return
	if record.get("offer","") == "abandoned": return
	if cases.can_refer(game,id):
		brief.objective = "Answer the delivery offer in %s’s statement at the apartment desk." % who if game.circuit_file().get("courier","") == "" else "Finish your current delivery before accepting %s’s offer." % who
	elif not record.has("ending") or cases.Reckonings.scene(game,id) != "":
		var scene: Dictionary = cases.next_scene(game,id,true)
		if not cases.available(game,id,true):
			brief.objective = "Return to the apartment desk at campaign table %d to read %s’s statement." % [cases.opening_level(game,arc.district),who]
		elif scene.has("wait"): brief.objective = scene.lead
		elif not cases.can_help(game,id) and cases.Reckonings.scene(game,id).is_empty():
			brief.objective = "Read %s’s written deposition at the apartment desk." % who
		else:
			brief.objective = "Open %s’s statement at the apartment desk." % who
			if not scene.get("follow",false) and scene.get("beat",{}) is Dictionary and scene.get("beat",{}).has("lead"):
				brief.objective = str(scene.beat.lead)+" "+str(brief.objective)
	else: brief.objective = cases.whereabouts(game,id)

# Older saves and authored threads also contain notes in plain prose. Keep the
# original in history and separate explicit directions from the recorded event.
const ACTION_VERBS := [
	"accept","answer","ask","bring","carry","check","choose","collect","compare","deliver",
	"demonstrate","enter","find","finish","follow","give","go","inspect","join","keep",
	"call","come","equip","get","listen","look","meet","open","play","present","reach","read","reply","report","rest",
	"return","select","show","speak","take","talk","tell","tune","use","visit","wait","watch","wear","win"
]

static func _action(text: String) -> bool:
	var word := text.strip_edges().get_slice(" ",0).to_lower()
	return word in ACTION_VERBS

static func _read_note(body: String, brief: Dictionary) -> void:
	var account := PackedStringArray()
	var actions := PackedStringArray()
	var directions := PackedStringArray()
	for raw in body.split("\n",false):
		for fragment in raw.split(". ",false):
			var sentence := fragment.strip_edges()
			if sentence.is_empty(): continue
			if sentence.right(1) not in [".","!","?","”","’"]: sentence += "."
			if "→" in sentence or sentence.begins_with("Opening nights") or sentence.begins_with("The house opens "):
				directions.append(sentence)
				continue
			var instruction := sentence.get_slice(" · ",1)
			if not instruction.is_empty() and _action(instruction):
				actions.append(instruction)
			elif _action(sentence) or (", " in sentence and _action(sentence.get_slice(", ",1))):
				actions.append(sentence)
			else:
				account.append(sentence)
	brief.summary = " ".join(account)
	brief.objective = " ".join(actions)
	brief.route = "\n".join(directions)

# Dated discoveries are ordered by their saved night. Older, undated sources
# retain their filing order without assigning them a fictional date.
static func case_notes(game: CassinoCampaign,key: String,thread: Dictionary) -> Array:
	if thread.has("archived_notes"): return thread.archived_notes
	if key == CrateInvestigation.KEY: return CrateInvestigation.notes(game)
	if LocalInvestigations.owns_key(key): return LocalInvestigations.notes(game,key.trim_prefix(LocalInvestigations.PREFIX))
	if key == WashTicket.KEY: return WashTicket.notes(game)
	if key == ClockCase.KEY: return ClockCase.notes(game)
	if key == Ringside.KEY: return Ringside.notes(game)
	if key == "ward_patient" and not game.Ninth.WardCase.record(game).is_empty(): return game.Ninth.WardCase.notes(game)
	if key == "night_mail" and game.NightMail.book(game).has("route"): return game.NightMail.accounts(game)
	if key == "blue_note" and game.BlueNote.inquiry_active(game): return game.BlueNote.account_notes(game)
	var notes := []
	if key.begins_with("variant_") and game.Evenings.INVITES.has(key.trim_prefix("variant_")):
		var variant := key.trim_prefix("variant_")
		var home := game.apartment()
		var who: String = game.visitors.npc(game.Evenings.host_id(game,variant)).name
		if home.read.has(key) and home.mail.has(key):
			var letter := str(home.mail[key][1]).get_slice("\n",0)
			var opening := letter.find("“")
			if opening >= 0: letter = letter.substr(opening)
			notes.append(["Invitation from "+who,letter])
		if game.Evenings.booked(game,variant):
			notes.append(["Your reply","You accepted the invitation to play with %s." % who])
		if home.get("variant_wins",{}).has(variant):
			notes.append(["Match result","You beat %s at %s Cassino and earned %s." % [who,variant,game.Evenings.INVITES[variant][4]]])
		elif home.get("declined_variants",{}).has(variant):
			notes.append(["Your reply","You declined the invitation."])
		return notes
	if thread.has("witness"):
		return _witness_notes(game,thread)
	if game.Town.sites.has(key):
		return _town_notes(game,key,thread)
	var filing_dates: Dictionary = thread.get("filing_dates",{}).duplicate()
	if game.Ninth.active(game) and (key.begins_with("knowledge/") or key in ["lantern_raid","tide_light"]):
		var knowledge = game.Ninth.Knowledge
		if key == "knowledge/find_len":
			var chapter_nights: Dictionary = game.Ninth.record(game).get("chapter_nights",{})
			for site in ["jazz","carriage"]:
				filing_dates[game.Ninth.SCENES[site].title] = int(chapter_nights.get(site,0))
			var platform: Array = knowledge.sources(game,"len/second_rescue")
			if not platform.is_empty(): filing_dates["Return to the far platform"] = int(platform[0].get("night",0))
			var message_id := "rail/rescue_plan" if game.Ninth.record(game).get("enid_message","") == "promise" else "june/disputed_score"
			for receipt: Dictionary in knowledge.sources(game,message_id,"Enid Rusk"):
				if receipt.channel in ["message from June","shown the band’s disputed score"]:
					filing_dates["Enid Rusk · Night Mail"] = int(receipt.get("night",0))
					break
			for receipt: Dictionary in knowledge.sources(game,"len/letter","Nell"):
				if receipt.channel == "letter from the player":
					filing_dates["Apartment post · Nell"] = int(receipt.get("night",0))
					break
		for id in knowledge.JOURNAL_TOPICS:
			var topic: String = knowledge.JOURNAL_TOPICS[id][0]
			if topic != key and "knowledge/"+topic != key: continue
			var accounts: Array = knowledge.sources(game,id)
			if accounts.is_empty(): continue
			var source: Dictionary = accounts.front()
			var heading: String = str(knowledge.JOURNAL[id][0])+" · "+str(source.source)
			filing_dates[heading] = int(source.get("night",0))
	var dated := []
	for part in thread.get("parts",[]):
		var heading := str(part[0])
		var historical := {"summary":"","objective":"","route":""}
		_read_note(str(part[1]),historical)
		if str(historical.summary).is_empty(): continue
		var night: int = filing_dates.get(heading,0)
		if night > 0: dated.append([night,dated.size(),heading,historical.summary])
		else: _add_note(notes,heading,historical.summary)
	dated.sort_custom(func(a,b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	for fact in dated: _add_note(notes,"Night %d · %s" % [fact[0],fact[2]],fact[3])
	return notes

static func _add_note(notes: Array, heading: String, body: String) -> void:
	if not body.strip_edges().is_empty() and [heading,body] not in notes: notes.append([heading,body])

static func _town_notes(game: CassinoCampaign,id: String,thread: Dictionary) -> Array:
	var notes := []
	var site: Dictionary = game.Town.site(game,id)
	var record: Dictionary = game.Town.record(game,id)
	for part in thread.get("parts",[]):
		var heading := str(part[0])
		if heading.begins_with("Heard from "):
			_add_note(notes,heading,str(part[1]).get_slice("\n",0))
		elif heading.begins_with("Visiting card") or heading == "Address in your notebook":
			_add_note(notes,heading,"You learnt where to find %s." % site.name)
	var stage := int(record.get("stage",0))
	if stage > 0:
		_add_note(notes,"What %s asked" % site.actor,"“%s”" % site.opening)
	if stage >= 2:
		_add_note(notes,"At "+str(game.Town.sites[site.target].name),game.Town.FIELD_NOTES[id])
	if stage == 3 and record.has("choice"):
		var choice: int = record.choice
		_add_note(notes,"Your choice",str(site.choices[choice])+". "+str(site.outcomes[choice]))
		if record.has("keepsake"): _add_note(notes,"Keepsake","You received the %s." % record.keepsake)
	if stage == -1: _add_note(notes,"Quest closed","You withdrew from the request.")
	return notes

static func _witness_notes(game: CassinoCampaign,thread: Dictionary) -> Array:
	var id: String = thread.witness
	var cases = game.statements
	var arc: Dictionary = cases.cases[id]
	var record: Dictionary = cases.record(game,id)
	var who: String = cases.witness_name(game,id)
	var notes := []
	_add_note(notes,"How the case reached you",cases.lead_source(game,id))
	for part in thread.parts:
		if part[0] != "Find the server": _add_note(notes,part[0],part[1])
	_add_note(notes,who+"’s request",arc.request)
	if cases.has_corroboration(game,id):
		_add_note(notes,"Supporting account",cases.corroborating_source(game,id))
	var ledger := game.circuit_file()
	var reference: String = ledger.get("champion_references",{}).get(id,"")
	if reference != cases.lead_source(game,id): _add_note(notes,"Champion’s reference",reference)
	for topic in ledger.get("guide_talks",{}):
		var choices: Array = ledger.guide_talks[topic]
		if choices.size() != 3: continue
		var pick: int = choices[2]
		var recipient: String = GuideTalks.EXHIBITS[topic][1] if pick == 2 else GuideTalks.EVENTS[topic].actors[pick]
		if recipient == id:
			_add_note(notes,"From your guide · "+str(GuideTalks.EVENTS[topic].title),GuideTalks.line(topic,2,pick,true))
	var trade: Dictionary = record.get("trade",{})
	var exchanges: Array = record.get("history",[])
	for index in range(exchanges.size()+1):
		if not trade.is_empty() and index == int(trade.get("after_exchange",exchanges.size())):
			_add_note(notes,"Working copy",str(trade.source)+"\n"+str(cases.trades[id].finding)+" "+str(cases.working_result(id,record)))
		if index == exchanges.size(): break
		var step: Dictionary = exchanges[index]
		var heading := "Your exchange with "+who
		if int(step.get("night",0)) > 0: heading = "Night %d · %s" % [step.night,who]
		_add_note(notes,heading,"Your choice: %s\n%s" % [step.line,step.reaction])
	if record.has("ending"):
		var outcome: String = arc.endings.get(record.ending,"")
		if exchanges.is_empty() or not str(exchanges.back().reaction).ends_with(outcome):
			_add_note(notes,"Outcome",outcome)
	if record.get("proof",false) or record.has("commission"): _add_note(notes,"Exhibit on file",arc.exhibit)
	if record.get("commission","") in ["carrying","delivered"]:
		_add_note(notes,"Delivery accepted","You agreed to carry %s to %s." % [arc.exhibit,cases.destination(id)])
	if record.get("returned_unsigned",false): _add_note(notes,"Unsigned exhibit","The scorer handed back the exhibit after you lost the qualifier.")
	match record.get("commission",""):
		"declined": _add_note(notes,"Delivery declined","You declined to carry the exhibit.")
		"delivered":
			_add_note(notes,"Signed receipt","The scorer at %s signed for %s. %s." % [cases.destination(id),arc.exhibit,arc.commission.purpose])
			_add_note(notes,"Terms of entry",cases.receipt_terms(game,id))
	if record.get("receipt_reported",false): _add_note(notes,"Report filed",cases.delivery_report(game,id))
	if record.get("offer","") == "abandoned": _add_note(notes,"Case closed","You abandoned the investigation.")
	return notes
