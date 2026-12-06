extends Panel

const HUD = preload("res://scripts/brass_hud.gd")
const Layout = preload("res://scripts/dialogue_layout.gd")
const Lessons = preload("res://scripts/campaign_lessons.gd")
const GuideTalks = preload("res://scripts/evening_conversations.gd")
const Rumours = preload("res://scripts/rumours.gd")
const Loot = preload("res://scripts/collectibles.gd")
const Speech = preload("res://scripts/spoken_text.gd")
const CriticalDecision = preload("res://scripts/critical_decision.gd")
const StoryStatus = preload("res://scripts/journal_story_status.gd")
const SocialStatus = preload("res://scripts/journal_social_status.gd")
const Brief = preload("res://scripts/journal_thread_brief.gd")
const Choices = preload("res://scripts/journal_quest_state.gd")
const Terms = preload("res://scripts/journal_terms.gd")
const ItemNames = preload("res://scripts/item_names.gd")
const GOLD := Color("#efc47e")
var game: CassinoCampaign
var rows: VBoxContainer
var scroll: ScrollContainer
var toolbar: HBoxContainer
var footer: HBoxContainer
var leave: Callable
var contacts: Callable
var case_file: Callable
var open_request: Callable
var archives: Callable
var at_home := false
var threads := {}
var threads_tab: Button
var tab_buttons := {}
var section_id := "Campaign"
var page_id := "section"
var thread_id := ""
var list_position := {}
var notes_button: Button
var notes_panel: VBoxContainer


func setup(career: CassinoCampaign, close: Callable, open_contacts := Callable(), open_case := Callable(), initial_thread := "") -> void:
	name = "CampaignJournal"
	game = career
	leave = func():
		remember_view()
		close.call()
	contacts = open_contacts
	case_file = open_case
	theme = HUD.skin()
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ItemNames.bind_context(self,game)
	add_theme_stylebox_override("panel",HUD.frame(HUD.WALNUT,HUD.BRASS,2))
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right"]: margin.add_theme_constant_override("margin_"+side,24)
	for side in ["top","bottom"]: margin.add_theme_constant_override("margin_"+side,16)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation",12)
	column.add_child(header)
	var title := Label.new()
	title.text = "CAMPAIGN JOURNAL"
	title.add_theme_color_override("font_color",GOLD)
	title.add_theme_font_size_override("font_size",26)
	header.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(tabs)
	var exit := action(header,"CLOSE",leave,HUD.ActionStyle.QUIET)
	exit.custom_minimum_size = Vector2(104,38)
	HUD.divider(column)
	toolbar = HBoxContainer.new()
	column.add_child(toolbar)
	toolbar.hide()
	var group := ButtonGroup.new()
	for section in ["Campaign","Threads","Story","Collection","Decks"]:
		var tab := Button.new()
		if section == "Threads": threads_tab = tab
		tab_buttons[section] = tab
		tab.text = section
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = section == "Campaign"
		tab.custom_minimum_size.y = 38
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		HUD.style_action(tab,HUD.ActionStyle.TAB)
		tab.pressed.connect(show_section.bind(section))
		tabs.add_child(tab)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRONZE,Vector2(8,5)))
	column.add_child(scroll)
	footer = HBoxContainer.new()
	column.add_child(footer)
	footer.hide()
	fit_to_stage()
	get_viewport().size_changed.connect(fit_to_stage,CONNECT_DEFERRED)
	rows = VBoxContainer.new()
	rows.theme = HUD.skin(FrontSettings.reading_size(16))
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",9)
	scroll.add_child(rows)
	refresh_threads()
	if initial_thread != "" and threads.has(initial_thread):
		open_thread(initial_thread)
		return
	show_section("Campaign")
	tabs.get_child(0).grab_focus()
	var saved: Dictionary = game.circuit_file().get("journal_view",{})
	if saved.get("career","") == game.state.get("color","") and tab_buttons.has(saved.get("section","")):
		show_section(saved.section)
		var saved_list: Dictionary = saved.get("list",{}).duplicate()
		match saved.get("page","section"):
			"archive": show_archive()
			"invitations": show_invitations()
			"thread","abandon":
				if threads.has(saved.get("thread","")):
					open_thread(saved.thread)
					if saved.get("notes",false) and is_instance_valid(notes_button): notes_button.pressed.emit()
		list_position = saved_list
		restore_position.call_deferred(saved.get("position",{}))

func fit_to_stage() -> void:
	var area := Layout.available_area(get_parent_control()).grow(-Layout.MARGIN)
	size = Vector2(minf(1020,area.size.x),area.size.y)
	position = (area.get_center()-size*.5).round()

func page_position() -> Dictionary:
	var focus := get_viewport().gui_get_focus_owner() as Button
	var target := ""
	if focus and is_ancestor_of(focus): target = str(focus.get_meta("thread_key",focus.text))
	return {"scroll":scroll.scroll_vertical,"target":target}

func restore_position(place: Dictionary, reveal_target := false) -> void:
	if not is_inside_tree() or place.is_empty(): return
	for node in find_children("*","Button",true,false):
		if node.is_visible_in_tree() and str(node.get_meta("thread_key",node.text)) == place.target:
			node.grab_focus()
			scroll.scroll_vertical = place.scroll
			if reveal_target and rows.is_ancestor_of(node): scroll.ensure_control_visible(node)
			return
	scroll.scroll_vertical = place.scroll

func remember_view() -> void:
	game.circuit_file().journal_view = {"section":section_id,"page":page_id,"thread":thread_id,"list":list_position,
		"position":page_position(),"career":game.state.get("color",""),"notes":is_instance_valid(notes_panel) and notes_panel.visible}

func open_outside(callback: Callable) -> void:
	remember_view()
	callback.call()

func return_to_list() -> void:
	var position := list_position.duplicate()
	if private_match(thread_id): show_invitations()
	elif threads.get(thread_id,{}).get("status","") != "": show_archive()
	else: show_section("Threads")
	restore_position.call_deferred(position,true)

func go_back() -> void:
	match page_id:
		"thread": return_to_list()
		"abandon": open_thread(thread_id)
		"archive","invitations": show_section("Threads")
		"copies": show_section("Story")
		_: leave.call()

func clear_page() -> void:
	notes_button = null
	notes_panel = null
	for column in [rows,toolbar,footer]:
		for child in column.get_children():
			column.remove_child(child)
			child.queue_free()
	toolbar.hide()
	footer.hide()
	scroll.scroll_vertical = 0

func entry(title: String, body := "", tip := "", ink := GOLD, artwork: Texture2D = null) -> void:
	var target := rows
	if artwork:
		var section := HBoxContainer.new()
		section.add_theme_constant_override("separation",12)
		rows.add_child(section)
		var icon := TextureRect.new()
		icon.texture = artwork
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(52,52)
		section.add_child(icon)
		if not tip.is_empty(): Loot.hover(icon,tip)
		target = VBoxContainer.new()
		target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		section.add_child(target)
	var heading := Label.new()
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_theme_color_override("font_color",ink)
	target.add_child(heading)
	if not tip.is_empty(): Loot.hover(heading,tip)
	if body != "":
		var line := Label.new()
		line.text = game.Ninth.display(game,body)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		target.add_child(line)
		if not tip.is_empty(): Loot.hover(line,tip)

func link(title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(callback)
	rows.add_child(button)
	return button

func show_section(section: String) -> void:
	page_id = "section"
	section_id = section
	thread_id = ""
	tab_buttons[section].button_pressed = true
	clear_page()
	match section:
		"Campaign":
			if archives.is_valid(): action(footer,"Reading archive",open_outside.bind(archives),HUD.ActionStyle.QUIET)
			var waiting := game.QuestRewards.pending(game)
			if not waiting.is_empty():
				var review := action(toolbar,"Review quest rewards (%d)" % waiting.size(),game.quest_reward_ready.emit,HUD.ActionStyle.PRIMARY)
				var titles := PackedStringArray()
				for offer in waiting.values(): titles.append(offer.title)
				review.tooltip_text = "Waiting for acceptance\n" + "\n".join(titles)
				for offer in waiting.values(): entry(offer.title,"",game.QuestRewards.inspection(game,offer))
			if game.is_guest_duel():
				var appointment := preload("res://scripts/journeys.gd").destination(game)
				var next := "resume the deal" if game.state.result.is_empty() else "review the result"
				entry("Reserved table · " + str(appointment.name),"Open the World Map to %s. Your public campaign will be waiting afterwards." % next)
				return
			var career := game.progress(game.state.color if game.return_color.is_empty() else game.return_color)
			var filed: String = game.Ninth.completed_ending(career,career.get("snapshot",{}))
			if not filed.is_empty():
				entry("Championship record",game.Ninth.ENDINGS[filed][0]+" · "+game.Ninth.ENDINGS[filed][2])
				var ongoing := game.apartment_lead()
				if not ongoing.is_empty(): entry("Where you left off",ongoing)
				return
			entry("Next table",game.public_objective())
			Lessons.inline_tip(game,rows,"journal")
			var attempts: Dictionary = game.progress(game.state.color).get("campaign_attempts",{}).get(str(game.frontier()),{})
			if not attempts.is_empty():
				var qualifiers := int(attempts.get("qualifiers",0))
				var losses := int(attempts.get("losses",0))
				var forfeits := int(attempts.get("forfeits",0))
				entry("This campaign leg","%d %s won · %d %s · %d %s" % [
					qualifiers,"qualifier" if qualifiers == 1 else "qualifiers",
					losses,"loss" if losses == 1 else "losses",
					forfeits,"forfeit" if forfeits == 1 else "forfeits"])
			var lead := game.apartment_lead()
			if not lead.is_empty(): entry("Where you left off",lead)
		"Threads":
			Lessons.inline_tip(game,rows,"threads")
			refresh_threads()
			var matches := threads.keys().filter(private_match)
			if not matches.is_empty():
				var fresh := matches.filter(func(key): return marker(game,threads,key) != "").size()
				var inbox := action(toolbar,"Private match invitations",show_invitations)
				if fresh: inbox.text += " (%d new)" % fresh
			var finished := threads.keys().filter(func(key): return not private_match(key) and threads[key].status != "").size()
			if finished: action(toolbar,"Quest archive (%d)" % finished,show_archive)
			for group in ["Active threads","Heard about","Available conversations","Filed references"]:
				var heading_added := false
				for unread in [true,false]:
					for key in threads:
						var item: Dictionary = threads[key]
						if item.status != "" or thread_shelf(game,key,item) != group: continue
						var marker_text := marker(game,threads,key)
						if unread != (marker_text != ""): continue
						if not heading_added:
							entry(group)
							heading_added = true
						var title: String = item.title if marker_text == "" else marker_text+" · "+item.title
						if Choices.active(game) == key: title = "Tracking · "+title
						var button := link(title,open_thread.bind(key))
						button.set_meta("thread_key",key)
						if unread: button.add_theme_color_override("font_color",GOLD)
				if group == "Active threads" and not heading_added: entry("No active leads","New leads appear here when you discover them.")
		"Story":
			entry("The circuit so far",game.story_stakes())
			var wharf := game.Week.wharf_record(game)
			if wharf.get("addresses",false):
				var source: String = wharf.get("address_source",game.Company.guide(game))
				entry("Directions from "+source,"The Tide Office and Net Loft share the wall on Old Oil Quay. Follow the planks past the menders to Sunset Pier. The rod is available every day.")
			if contacts.is_valid(): link("Player and contacts",open_outside.bind(contacts))
			for note in game.social_log().notes: entry(str(note))
			if game.Ninth.active(game):
				for site in game.Ninth.record(game).choices:
					var scene: Dictionary = game.Ninth.SCENES[site]
					entry(scene.title,game.Ninth.outcome(game,site,game.Ninth.record(game).choices[site]))
				return
			for level in range(1,game.LEVELS+1):
				var page: String = game.circuit_file().get("night_copy",{}).get(str(level),"")
				if page != "" and game.circuit_file().get("copy_read",{}).has(str(level)):
					entry(game.venue_at(level).name,page)
				var choice: String = game.inquiry().get(str(level),"")
				if game.Narrative.DECISIONS.get(level,{}).has(choice):
					entry("Your decision",game.Narrative.DECISIONS[level][choice][1])
			for key in game.Company.available_comparisons(game):
				link("Compare records · "+str(game.Company.COMPARISONS[key][0]),review_copies.bind(key))
		"Collection":
			var collection := Loot.account(game.profile)
			for id in collection.owned:
				var item: Dictionary = game.loot.by_id.get(id,{})
				if not item.is_empty():
					var status := "Equipped" if collection.equipped == id else "×%d owned" % collection.owned[id]
					entry(item.name,Loot.effect_text(item),Loot.tooltip(item,status))
			var keepsakes: Dictionary = game.progress(game.state.color).visitors.items
			for item in keepsakes: entry(item,"",game.visitors.keepsake_tooltip(item,keepsakes[item]))
			for id: String in game.apartment().get("festival_souvenirs",{}):
				var event := id.get_slice("/",1)
				var festival: Dictionary = game.Festivals.catalogue().get(event,{})
				if not festival.is_empty():
					entry(festival.souvenir[0],id.get_slice("/",2)+" edition",festival.souvenir[0]+"\n"+festival.souvenir[1],
						ItemNames.colour(festival.souvenir[0]),game.Festivals.artwork(event,"souvenir"))
			for id: String in game.profile.get("festival_claimed",{}):
				var prize: String = game.profile.festival_claimed[id]
				var equipped: bool = game.profile.get("festival_card_back","") == id
				entry(prize,"Equipped" if equipped else "",prize+"\nLegendary card back. Equip it here to use it at campaign tables.",ItemNames.colour(prize))
				link("Use regular card back" if equipped else "Equip "+prize,set_festival_back.bind("" if equipped else id))
			var private_prizes: Dictionary = game.profile.get("private_prizes",{})
			for who in private_prizes:
				var giver := Speech.display_name(who)
				var prize: String = private_prizes[who]
				entry(prize,"",prize+"\nKeepsake won in a private game with "+giver+".")
			var tide := game.Tide.book(game)
			for fragment in tide.fragments:
				entry(fragment,"",fragment+"\n"+game.Tide.piece_use(game,false))
			for champion in tide.get("inlays",{}):
				var inlay: String = tide.inlays[champion]
				entry(inlay,"",inlay+"\n"+game.Tide.piece_use(game,true))
			if tide.egg: entry("Fabergé egg","","Fabergé egg\n"+game.Tide.observatory_objective(game))
			for site in game.Town.ledger(game):
				var souvenir: String = game.Town.record(game,site).get("keepsake","")
				if souvenir != "" and game.Town.sites.has(site):
					entry(souvenir,"",game.Town.keepsake_tip(game,site))
			for item in game.Asylum.book(game).get("items",[]):
				entry(item,"",item+"\n"+game.Asylum.gift_use(game,item))
			for item in game.social_log().satchel:
				entry(item,"",item+"\nWhen a buyer visits your table, choose to sell a piece of junk for 3 credits. The buyer takes the oldest piece in your satchel.")
			for who in game.Following.Supporters.FANS:
				var gift: String = game.Following.Supporters.record(game,who).get("gift","")
				if gift != "": entry(gift,"From "+who,game.Following.Supporters.gift_tooltip(game,who,gift))
			if game.SailLoft.book(game).has("gift"):
				entry(game.SailLoft.GIFT,"",game.SailLoft.gift_tip(game))
			if rows.get_child_count() == 0: entry("No keepsakes or collectibles recorded yet.")
			var guide := Lessons.inline_tip(game,rows,"collection")
			if guide: rows.move_child(guide,0)
		"Decks":
			Lessons.inline_tip(game,rows,"decks")
			for deck in game.unlocked_decks():
				var ability: Array = game.DeckTrait.TRAITS[deck.id]
				entry(deck.name+(" · Current deck" if deck.id == game.state.color else ""),ability[0]+" · "+ability[1])
				var changes: Dictionary = game.progress(deck.id).equipped
				for slot in changes:
					var card: Dictionary = deck.variants.get(changes[slot],{})
					if not card.is_empty(): entry(slot+" · "+card.name,card.get("text",""))

func set_festival_back(id: String) -> void:
	var previous: String = game.profile.get("festival_card_back","")
	game.profile.festival_card_back = id
	if game.save() != OK:
		game.profile.festival_card_back = previous
		entry("The card back couldn’t be saved. Try again.")
		return
	show_section("Collection")

func review_copies(key: String, feedback := "") -> void:
	if key not in game.Company.available_comparisons(game): return
	page_id = "copies"
	clear_page()
	action(toolbar,"← Back to story",show_section.bind("Story"),HUD.ActionStyle.QUIET).grab_focus()
	var comparison: Array = game.Company.COMPARISONS[key]
	entry(comparison[0],comparison[1])
	var notes: Dictionary = game.circuit_file().get("copy_comparisons",{})
	if notes.get(key,false):
		entry("Your finding",comparison[4])
		return
	if notes.has(key):
		entry("Check both records again","The copies don’t support that reading on their own.")
	if feedback != "": entry(feedback)
	for pick in 2:
		if pick == 1 and notes.has(key): continue
		link(comparison[2+pick],func():
			if game.Company.compare_copies(game,key,pick == 0): review_copies(key)
			else: review_copies(key,"The note couldn’t be saved. Try again."))

static func private_match(key: String) -> bool:
	return key.begins_with("variant_") or key.begins_with("friendly/")

func show_invitations() -> void:
	page_id = "invitations"
	section_id = "Threads"
	clear_page()
	refresh_threads()
	action(toolbar,"← All threads",show_section.bind("Threads"),HUD.ActionStyle.QUIET).grab_focus()
	entry("Private match invitations")
	for group in ["Awaiting your reply","Requested matches","Arranged matches","Past invitations"]:
		var first := true
		for key: String in threads:
			if not private_match(key): continue
			var item: Dictionary = threads[key]
			var category := "Arranged matches"
			if item.status != "": category = "Past invitations"
			elif item.get("invitation_offer",false): category = "Awaiting your reply"
			elif key.begins_with("friendly/") and game.private_games.calls(game).get(key.trim_prefix("friendly/")) != "invited": category = "Requested matches"
			if category != group: continue
			if first:
				entry(group)
				first = false
			var caption: String = item.title
			var badge := marker(game,threads,key)
			if badge != "": caption = badge + " · " + caption
			if Choices.active(game) == key: caption = "Tracking · " + caption
			if item.status != "": caption = str(item.status) + " · " + caption
			link(caption,open_thread.bind(key)).set_meta("thread_key",key)

func show_archive() -> void:
	page_id = "archive"
	section_id = "Threads"
	clear_page()
	refresh_threads()
	action(toolbar,"← Active threads",show_section.bind("Threads"),HUD.ActionStyle.QUIET).grab_focus()
	entry("Quest archive")
	for category in ["Completed","Closed","Abandoned","Filed"]:
		var first := true
		for key in threads:
			var item: Dictionary = threads[key]
			if private_match(key) or item.status != category: continue
			if first:
				entry(category)
				first = false
			link(item.title,open_thread.bind(key)).set_meta("thread_key",key)

const CrateInvestigation = preload("res://scripts/cellar_investigation.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const Ringside = preload("res://scripts/ringside_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")

static func thread_status(game: CassinoCampaign,key: String,item: Dictionary) -> String:
	if Choices.abandoned(game,key): return "Abandoned"
	if key.begins_with(game.Festivals.PREFIX): return game.Festivals.status(game,key)
	if key.begins_with("personal_evening/"): return item.get("appointment_status","")
	if LocalInvestigations.owns_key(key) and LocalInvestigations.record(game,key.trim_prefix(LocalInvestigations.PREFIX)).has("filing"): return "Completed"
	if key == CrateInvestigation.KEY and CrateInvestigation.record(game).get("stage","") == "completed": return "Completed"
	if key == WashTicket.KEY and WashTicket.record(game).has("finding"): return "Completed"
	if key == ClockCase.KEY and ClockCase.record(game).has("filing"): return "Completed"
	if key == Ringside.KEY and Ringside.record(game).has("outcome"): return "Completed"
	if not item.get("requests",[]).is_empty(): return ""
	var result := StoryStatus.status(game,key,item)
	if result.is_empty(): result = SocialStatus.status(game,key,item)
	return result

func refresh_threads() -> void:
	threads = collect_threads(game)
	update_badge()

static func collect_threads(game: CassinoCampaign) -> Dictionary:
	var threads := {}
	for key: String in game.apartment().get("festivals",{}):
		var edition: Dictionary = game.apartment().festivals[key]
		if edition.has("read"): threads[key] = game.Festivals.thread(game,key,edition)
	var personal_work := preload("res://scripts/origin_work.gd").journal(game)
	if not personal_work.is_empty(): threads["origin_work"] = personal_work
	for site: String in game.Town.sites:
		if not game.Town.discovered(game,site) or game.Town.record(game,site).get("stage",0) != 3: continue
		var key := "weekly_scorecard/" + site
		var venue: Dictionary = game.Town.site(game,site)
		var paid: bool = game.Town.record(game,site).get("paid_week",-1) == game.Town.week(game)
		var objective := "Return to %s after the new weekly scorecard is posted on Monday." % venue.name if paid else "Visit %s when %s is on duty and try the weekly scorecard. Open %s." % [venue.name,venue.actor,game.Town.hours(site)]
		add_part(threads,key,venue.name + " weekly scorecard","Repeatable activity","A correct solution earns credits once per in-game week.")
		add_part(threads,key,venue.name + " weekly scorecard","Next step",objective)
	var canonical: bool = game.Ninth.active(game)
	if canonical:
		var plot: Dictionary = game.Ninth.record(game)
		var knowledge = game.Ninth.Knowledge
		knowledge.ensure_earlier_save(game)
		for site in plot.choices:
			var scene: Dictionary = game.Ninth.SCENES[site]
			var note: String = plot.get("scene_notes",{}).get(site,"")
			if site == "casino" and plot.choices[site] == "defend_dyers" and (note.is_empty() or note == scene.lead):
				# An old save may lack the conversation. Tonight’s roster cannot reconstruct it.
				note = "You backed the Dyers at Finch’s exhibition."
			elif note.is_empty(): note = game.Ninth.outcome(game,site,plot.choices[site])
			if (site in ["billiards","lock-in"] and note == scene.lead) or plot.choices[site] == "station_referral":
				note = game.Ninth.outcome(game,site,plot.choices[site])
			if site == "carriage" and note == scene.lead:
				note = game.Ninth.outcome(game,site,plot.choices[site])
			if site == "jazz": note = knowledge.blue_note_account(game)
			if site in ["jazz","carriage"]:
				add_part(threads,"knowledge/find_len","Len’s disappearance",scene.title,note)
			add_part(threads,"ninth_seat",game.Ninth.TITLE,scene.title,note)
			if site == "lock-in" and plot.choices[site] == "press_mara":
				var boundary := "Mara still serves you at the Blind Door. She withdrew her backing at the Glass Palace."
				boundary += " Your name is already on the Palace register." if game.admission_book().has("casino") else " Pay the Palace membership when you take your seat."
				add_part(threads,"ninth_seat",game.Ninth.TITLE,"Mara · Blind Door",boundary)
			if site == "jazz":
				var message := Brief.enid_message_note(game)
				add_part(threads,"knowledge/find_len","Len’s disappearance","Enid Rusk · Night Mail",message)
				add_part(threads,"ninth_seat",game.Ninth.TITLE,"Enid Rusk · Night Mail",message)
			if site == "billiards" and plot.choices[site] == "station_referral":
				var referral := "You left Nell’s envelope sealed at the Green Rail. The porters ate at Mara’s kitchen after the search."
				if not plot.choices.has("lock-in"): referral = knowledge.blind_door_lead(game)
				add_part(threads,"knowledge/find_len","Len’s disappearance","The porters’ supper book · Green Rail",referral)
		var platform := game.Ninth.LastCarriage.book(game)
		if platform.get("stage","") == "resolved":
			add_part(threads,"knowledge/find_len","Len’s disappearance","Return to the far platform",platform.get("report",""))
		var exhibition: Dictionary = plot.get("palace_conversations",{})
		if exhibition.has("Elias Vane"):
			var lead := "Elias saw a keel laid with his father. He never attended a launch. He suggested asking Marcel where the shipyard print came from."
			add_part(threads,"knowledge/finch_exhibition","Finch’s exhibition","Elias Vane · Shipyard display",lead,palace_talk_night(exhibition,"Elias Vane"))
		if exhibition.has("Ruth Dyer"):
			add_part(threads,"knowledge/finch_exhibition","Finch’s exhibition","Ruth Dyer · Between deals","Ruth kept Thomas’s little blue coat when water reached the laundry ledger. She remembers turning back its cuffs.",palace_talk_night(exhibition,"Ruth Dyer"))
		if exhibition.has("Alice Dyer"):
			var account := "Alice recognised her own face in the passenger’s print. She could not give you the boy’s name."
			if plot.choices.get("carriage") == "save_both": account += " She kept the print in her inside pocket."
			add_part(threads,"knowledge/night_mail","The closed line","Alice Dyer · Glass Palace",account,palace_talk_night(exhibition,"Alice Dyer"))
		var sky_talk: Dictionary = plot.get("sky_floor",{})
		if sky_talk.get("fixture",false):
			add_part(threads,"knowledge/observatory","Timing the observations","Sylvia Crane · Observatory","Sylvia explained how she records the exposure times. The public fixture comes before the viewing.",sky_talk.get("fixture_night",0))
		add_part(threads,"knowledge/observatory","Timing the observations","Conversation with Sylvia",Brief.receiver_comparison_note(game),sky_talk.get("receiver_night",0))
		if sky_talk.get("arrival",false):
			add_part(threads,"knowledge/observatory","Timing the observations","Sylvia · After the post","Sylvia checked the posted time against the one you had given her.",sky_talk.get("arrival_night",0))
		for id: String in knowledge.JOURNAL:
			var accounts: Array = knowledge.sources(game,id)
			if accounts.is_empty(): continue
			var entry: Array = knowledge.JOURNAL[id]
			var topic: Array = knowledge.JOURNAL_TOPICS[id]
			var prose: String = entry[1]
			if plot.choices.has(knowledge.CLOSED_LEADS.get(id,"")):
				prose = prose.get_slice(". Ask ",0).get_slice(". Follow ",0).get_slice(". Compare them ",0)
				if not prose.ends_with("."): prose += "."
			if id == "len/letter":
				prose = knowledge.rail_letter_account(game)
			elif id == "lantern/tags": prose = knowledge.lantern_tag_account(game)
			elif id == "len/return":
				var letter: Array = game.apartment().mail.get("ninth_len_return_"+game.state.color,[])
				if not letter.is_empty() and letter[0] == "Len · Off the train":
					entry = ["Len’s note from the station"]
					prose = "Len is staying above the station. He drew his old house three times and put the front door somewhere different each time."
			elif id == "june/bellwether": prose = knowledge.blue_note_lead(game)
			elif id == "town/future_signal":
				var workshop: Dictionary = plot.get("town",{})
				if workshop.has("tesla"):
					prose += " You kept the roll to check against the broadcast." if workshop.tesla == 0 else " Tesla kept the roll when he shut the receiver down."
					if plot.has("receiver_due"):
						add_part(threads,"receiver_bulletin","Tomorrow’s opening deal","Nikola Tesla · Generating Room","Tesla disconnected the aerial. The roll still printed ‘WCCR. Ferry eight, Rail three.’ The teams were due to play the following evening.")
						if plot.has("receiver_heard"):
							add_part(threads,"receiver_bulletin","Tomorrow’s opening deal","WCCR · Circuit Wire","The announcer gave Ferry eight, Rail three for the opening deal.")
						if plot.has("receiver_returned"):
							add_part(threads,"receiver_bulletin","Tomorrow’s opening deal","Nikola Tesla · Generating Room","You brought the score back. Tesla dated the matching figures.")


			var thread_key: String = topic[0] if topic[0] in ["lantern_raid","tide_light"] else "knowledge/"+topic[0]
			add_part(threads,thread_key,topic[1],str(entry[0])+" · "+str(accounts[0].source),prose)
			if id == "len/letter" and game.apartment().mail.has("ninth_len_"+game.state.color):
				add_part(threads,thread_key,topic[1],"Apartment post · Nell",knowledge.nell_letter_update(game))
			if id == "len/letter":
				add_part(threads,thread_key,topic[1],"Conversation with Nell",knowledge.nell_conversation_note(game))
		add_observatory_post(threads,game,"town/future_signal","Sylvia Crane","private copy","Tesla’s letter to Sylvia",Brief.receiver_post_note(game))
		add_observatory_post(threads,game,"palace/sky_pair","Dorian Quill","authorised copies","Sylvia’s prints for Dorian",Brief.sky_post_note(game))
		for receipt: Dictionary in knowledge.sources(game,"dyer/train_photograph"):
			if receipt.channel == "letter from the docks" and receipt.source == "Alice Dyer":
				add_part(threads,"knowledge/night_mail","The closed line","Alice’s letter from the docks","Alice wrote that she recognised her coat in the photograph. She still couldn’t name the boy.",receipt.get("night",0))
		for receipt: Dictionary in knowledge.sources(game,"dyer/train_photograph","Ruth Dyer"):
			if receipt.channel != "family conversation at the exhibition": continue
			var account := ""
			if receipt.source == "Alice Dyer":
				if plot.choices.get("carriage") == "save_both":
					account = "Alice showed Ruth the passenger’s print. She recognised herself holding the boy’s hand, but couldn’t give him a name."
				else:
					account = "Alice described the passenger’s picture to Ruth. She recognised her own coat and couldn’t name the boy."
			elif receipt.source == "the player":
				account = "You told Ruth about the passenger’s photograph of Alice with a boy. You couldn’t tell her who he was."
			add_part(threads,"knowledge/night_mail","The closed line","Ruth Dyer · Finch’s exhibition",account,receipt.get("night",0))
		if not platform.is_empty():
			var search_title: String = game.Ninth.LastCarriage.TITLE
			var crossing := "You got Alice Dyer off the train. Len was still aboard when it pulled away." if plot.choices.get("carriage") == "save_alice" else "The train left before you could bring either passenger off."
			add_part(threads,"last_carriage",search_title,"Nell · Velvet Salon",crossing+" Nell wants to go back for Len. She’s finding out when the train stops at the far platform.")
			add_part(threads,"last_carriage",search_title,"Night Mail platform",platform.get("report",""))
			threads.last_carriage.objective = game.Ninth.LastCarriage.objective(game)
			threads.last_carriage.case_state = [platform.stage,threads.last_carriage.objective]
		add_part(threads,"cutting_shed","Room for the nets","May Salter · Old Whaling Station",game.Ninth.shed_lead(game))
		var ward: Array = game.Ninth.WardCase.notes(game)
		if not ward.is_empty():
			for entry: Array in ward:
				add_part(threads,"ward_patient",game.Ninth.WardCase.TITLE,entry[0],entry[1])
		elif plot.has("ward_visit") or plot.get("town",{}).has("ward"):
			var nurse: String = game.Town.host(game,"ward")
			var heading := nurse+" · Ward Seven"
			var title: String = game.Ninth.WardCase.TITLE
			add_part(threads,"ward_patient",title,heading,"Mrs Harrow was helping with trays, although her husband’s file records her death before the Palace tournament. A patient who remembered an operation the staff could not identify asked for help stopping Harrow’s examinations.")
			if plot.get("town",{}).has("ward"):
				var answer: int = plot.town.ward
				add_part(threads,"ward_patient",title,"Your decision",game.Ninth.town_scene(game,"ward")[3+answer])
		if plot.get("town",{}).has("light") and not game.Tide.book(game).has("widows_light"):
			var watch: String = game.Town.host(game,"light")
			add_part(threads,"widows_light","The light offshore",watch+" · Widow’s Light","Return to Widow’s Light on a later watch (%s). %s wants to compare the new bearing with an entry in the old log." % [game.Town.hours("light"),watch])
		for part: Array in game.CellarLife.journal(game):
			add_part(threads,part[0],part[1],part[2],part[3])
		if plot.has("bereaved_introduction"):
			add_part(threads,"ninth_seat",game.Ninth.TITLE,"June’s introduction","June invited you to the family drawers in the Vault of Claims at the Counting Room. The society meets there. The families decide which accounts they share.",int(plot.bereaved_introduction))
			if plot.has("bereaved_renewed"):
				add_part(threads,"ninth_seat",game.Ninth.TITLE,"June’s renewed introduction",Brief.FAMILY_RENEWAL_NOTE,int(plot.bereaved_renewed))
			add_part(threads,"ninth_seat",game.Ninth.TITLE,"Visiting the family drawers",Brief.family_drawers_access(game))
		for district in plot.societies:
			var society: Array = game.Ninth.SOCIETIES[int(district)]
			add_part(threads,"ninth_seat",game.Ninth.TITLE,society[0],society[2])
			if plot.get("society_work",{}).has(district):
				add_part(threads,"ninth_seat",game.Ninth.TITLE,"Work with the "+str(society[0]),game.Ninth.society_work_text(game,int(district))[2+int(plot.society_work[district])])
				if plot.get("society_returns",{}).has(district):
					add_part(threads,"ninth_seat",game.Ninth.TITLE,society[0]+" · Return visit",game.Ninth.SOCIETY_RETURNS[int(district)][int(plot.society_work[district])][1])
		for actor: String in plot.get("prepared_visits",{}):
			var preparation: Array = game.Ninth.PREPARATION_VISITS[actor]
			var note := Brief.timing_session_note(game) if actor == "Sylvia Crane" else str(preparation[4])
			if actor == "Pearl Finch": note = "Pearl showed you the Paper Lantern’s bell switch. She promised to teach the Palace servers the three-ring signal and count them out before Vale touches the table."
			if actor == "Ruth Dyer": note = "At the Glass Palace you told Ruth about the two mothers. She asked for two envelopes and promised to bring both families’ accounts to Dorian under their own names."
			var night := int(plot.prepared_visits[actor])
			add_part(threads,"ninth_seat",game.Ninth.TITLE,actor+" · Championship preparation",note,night)
			if actor == "Sylvia Crane":
				add_part(threads,"knowledge/observatory","Timing the observations","Timing the exposure",note,night)
		if plot.has("vigil_disclosure_night"):
			add_part(threads,"ninth_seat",game.Ninth.TITLE,"The Vigil’s rehearsal","You told Marcel which passage the Vigil rehearsed. The workers closed their private table and called off the rehearsal. The public fixture remains open.",int(plot.vigil_disclosure_night))
		var changes: Array = plot.get("final_plan_changes",[])
		add_part(threads,"ninth_seat",game.Ninth.TITLE,"Plans at the final table",game.Ninth.final_plan_note(game),0 if changes.is_empty() else int(changes.back().night))
		add_part(threads,"ninth_seat",game.Ninth.TITLE,"The Harbour Gazette",Brief.publication_note(game))
		if plot.has("ending"):
			var result: String = game.Ninth.summary(game)
			var personal: String = game.Ninth.recorded_aftermath(game,plot.ending)
			if not personal.is_empty(): result += " "+personal
			add_part(threads,"ninth_seat",game.Ninth.TITLE,"The final tournament",result)
	if not CrateInvestigation.record(game).is_empty():
		threads[CrateInvestigation.KEY] = {"title":CrateInvestigation.TITLE,"parts":CrateInvestigation.notes(game),"requests":[]}
	if canonical:
		for id: String in LocalInvestigations.definitions():
			if LocalInvestigations.record(game,id).is_empty(): continue
			threads[LocalInvestigations.key(id)] = {"title":LocalInvestigations.definitions()[id].title,"parts":LocalInvestigations.notes(game,id),"requests":[]}
	if not WashTicket.record(game).is_empty():
		threads[WashTicket.KEY] = {"title":WashTicket.TITLE,"parts":WashTicket.notes(game),"requests":[]}
	if not ClockCase.record(game).is_empty():
		threads[ClockCase.KEY] = {"title":ClockCase.TITLE,"parts":ClockCase.notes(game),"requests":[]}
	if not Ringside.record(game).is_empty():
		threads[Ringside.KEY] = {"title":Ringside.TITLE,"parts":Ringside.notes(game),"requests":[]}
	for id in game.statements.cases:
		if id == "milo" and CrateInvestigation.replaces_old_case(game): continue
		if id == "ruth_dyer" and WashTicket.current(game): continue
		if id == "edwin" and canonical and not ClockCase.preserves_old_case(game): continue
		if game.statements.has_lead(game,id):
			var key := "witness/"+str(id)
			threads[key] = {"title":game.statements.cases[id].title+" · "+Speech.display_name(game.statements.witness_name(game,id)),"witness":id,"parts":[],"requests":[]}
			# A sponsor's receipt or a champion's introduction can be kept for
			# later without announcing a second job alongside the next fixture.
			if canonical and game.statements.record(game,id).is_empty() and not game.statements.has_corroboration(game,id) and game.statements.Reckonings.scene(game,id).is_empty():
				var ledger := game.circuit_file()
				var automatic: bool = id == game.statements.stake_lead(ledger) or ledger.get("champion_references",{}).has(id)
				threads[key].filed_reference = automatic and id not in ledger.get("spoken_leads",[]) and id not in ledger.get("work_contacts",[]) and game.statements.staff_source(game,id).is_empty()
			threads[key].case_state = [game.statements.can_help(game,id),game.statements.record(game,id),game.statements.lead_source(game,id),game.statements.has_corroboration(game,id),game.statements.Reckonings.scene(game,id),game.statements.next_scene(game,id).get("id",""),game.statements.available(game,id),game.circuit_file().get("champion_references",{}).get(id,"")]
	var household := game.Household.book(game)
	for who: String in household.get("social_attempts",{}):
		var appointment: Dictionary = household.social_attempts[who]
		if not appointment.has("date_site"): continue
		var key := "personal_evening/"+who
		var display: String = game.Social.NAMES.get(who,who)
		var place := game.Household.appointment_place(game,appointment.date_site,who)
		var friends: bool = appointment.get("friend_appointment",false)
		var title := "An evening with "+display
		var summary := "You and %s agreed to meet as friends at %s." % [display,place] if friends else "You and %s agreed to meet away from the table." % display
		add_part(threads,key,title,display+" · "+place,summary,int(appointment.date_invited))
		var history: Dictionary = game.Following.book(game).people.get(who,{})
		var kept: bool = appointment.has("date_kept") or appointment.get("friends",false) and history.has("met")
		if kept:
			var together: bool = appointment.has("date_kept")
			var scene := game.Household.venue_courtship(who)
			add_part(threads,key,title,"The evening · "+place,scene.date if together else scene.friend,int(history.get("met",appointment.date_invited)))
			var separation: String = household.get("separations",{}).get(who,"")
			if not separation.is_empty(): add_part(threads,key,title,display,separation)
			threads[key].appointment_status = "Completed"
		elif game.circuit_file().people.get(who,{}).get("status","alive") == "dead" or not game.Household.confidence_breach(game,who).is_empty() or (who == "Mara" and game.Ninth.mara_withholds_backing(game)):
			add_part(threads,key,title,display,"The evening you arranged will not take place.")
			threads[key].appointment_status = "Closed"
		elif not game.patron_available(who) or game.Social.refuses(game,who) or game.Household.distant(game,who):
			add_part(threads,key,title,display,"The evening is on hold. %s can’t see you at present." % display)
		else:
			var day: String = game.NightRoster.next_chat_day(game,who,appointment.date_site)
			var next := "Speak to %s at %s on a later evening when they are free." % [display,place]
			if game.Household.date_due(game,who) and game.Household.contact_free(game,who,appointment.date_site):
				next = "Speak to %s at %s this evening." % [display,place]
			elif not day.is_empty():
				next = "Speak to %s at %s on %s when they are free." % [display,place,day]
			add_part(threads,key,title,"Next step",next)
		threads[key].summary = summary
	for who: String in household.get("separations",{}):
		var appointment: Dictionary = household.get("social_attempts",{}).get(who,{})
		if appointment.has("date_site"): continue
		var key := "personal_evening/"+who
		var display: String = game.Social.NAMES.get(who,who)
		var loss: int = household.get("bereavements",{}).get(who,0)
		add_part(threads,key,"A life shared with "+display,display,household.separations[who],loss)
		threads[key].appointment_status = "Closed" if loss > 0 or game.circuit_file().people.get(who,{}).get("status","alive") == "dead" else "Completed"
	for who: String in game.Household.book(game).get("shared_evenings",{}):
		var meeting := game.Household.evening_request(game,who)
		var display: String = game.Social.NAMES.get(who,who)
		var title := "An evening at home with "+display
		var past := {}
		for missed in meeting.get("missed_nights",[]):
			past[int(missed)] = "The evening you set aside on night %d passed without the two of you keeping it." % int(missed)
		for postponed in meeting.get("postponed_nights",[]):
			past[int(postponed)] = "%s couldn’t be at home on night %d. The evening was postponed." % [display,int(postponed)]
		var dates := past.keys()
		dates.sort()
		for night in dates:
			add_part(threads,"shared_evening/"+who,title,display+" · Apartment",past[night])
		var note := ""
		if meeting.status == "kept": note = game.Household.shared_evening_text(game,who)
		elif game.Household.resident(game) != who: note = "%s has left the household. The evening you planned will not take place." % display
		elif game.Household.evening_status(game,who) == "missed": note = "Speak to %s at home to agree another evening." % display
		elif meeting.status == "postponed": note = "Speak to %s at home to choose another evening when their shift allows." % display
		else:
			var tonight: int = game.apartment().night
			var due: int = meeting.night
			note = "You promised %s an evening together. Speak to them at home" % display
			if due == tonight and not game.Household.home_tonight(game):
				note = "%s couldn’t make it home tonight. Check the Calendar after resting for a new date." % display
			elif due == tonight: note += " tonight."
			else: note += " on %s (night %d)." % [game.Household.evening_day(game,due),due]
		add_part(threads,"shared_evening/"+who,title,display+" · Apartment",note)
	var file := game.circuit_file()
	for index in (0 if canonical else game.Circuit.INTERVIEWS.size()):
		if not file.interviews.has(str(index)): continue
		var interview: Array = game.Circuit.INTERVIEWS[index]
		var account: String = interview[8 if file.interviews[str(index)] else 4]
		if file.get("interview_exhibits",{}).has(str(index)): account = game.Circuit.INTERVIEW_EXHIBITS[index][2]
		elif index == 3 and not file.interviews[str(index)] and file.get("audience") == "supper_guard":
			account = "The supper volunteers escorted the clerk out. He gave his deposition in person."
		add_part(threads,"district_records","Who signed the flood papers?",str(interview[0])+" · "+str(interview[1]),account)
		var slip := game.district_referral(index)
		if slip != "": add_part(threads,"district_records","Who signed the flood papers?","The clerk’s referral slip",slip)
	for exhibit in ({} if canonical else file.get("evidence_sources",{})):
		if not file.evidence.has(exhibit): continue
		var note: Dictionary = file.evidence_sources[exhibit]
		if note.kind != "Exhibit": continue
		add_part(threads,"district_records","Who signed the flood papers?",note.source,
			"%s was filed at %s on night %d." % [exhibit,note.venue,note.night])
	var petition_key := "petition_"+str(game.state.color)
	if game.apartment().read.has(petition_key) and game.apartment().mail.has(petition_key):
		var ruling := game.PETITION_DIRECTIONS if game.petition_pending() else "The signed petition is on file."
		add_part(threads,"district_records","Who signed the flood papers?","Vale’s petition",game.apartment().mail[petition_key][1]+"\n"+ruling)
	for id in GuideTalks.EVENTS:
		var letter := GuideTalks.post_key(game,id)
		var history: Array = file.get("guide_talks",{}).get(id,[])
		if not game.apartment().read.has(letter) and history.is_empty(): continue
		var discussion: Dictionary = GuideTalks.EVENTS[id]
		var title: String = discussion.title
		var key := "guide/"+str(id)
		add_part(threads,key,title,"Your guide’s note",GuideTalks.NOTES[id])
		for step in history.size():
			add_part(threads,key,title,GuideTalks.line(id,step,history[step],false),GuideTalks.line(id,step,history[step],true))
		if history.size() == 3:
			var pick: int = history.back()
			var contact: String = GuideTalks.EXHIBITS[id][1] if pick == 2 else discussion.actors[pick]
			add_part(threads,key,title,"Where the papers went","See “"+str(game.statements.cases[contact].title)+"” in Journal → Threads for the account that received them.")
		elif GuideTalks.pending(game) == id:
			var guide := game.Company.guide_actor(game)
			var visit: Dictionary = game.apartment().get("guide_call",{})
			var next := "Read the guide’s note in apartment Post to request a visit. When they call, open Talk to Guide."
			if guide.is_empty() or not game.Company.can_visit_home(game,guide): next = "Your guide is unavailable to visit. Keep the note with the case."
			elif visit.get("actor","") == guide and visit.get("night",-1) >= game.apartment().night: next = "Your guide arranged to call on night %d. Check the apartment door that evening. If you miss each other, request another visit from their note in Post." % visit.night
			add_part(threads,key,title,"Continue the conversation",next)
		else: add_part(threads,key,title,"Filed for your next visit","Your guide has a more recent case to discuss first. This note stays on file.")
	var contacts_to_ask := Rumours.local_contacts(game)
	if not contacts_to_ask.is_empty() and game.apartment().read.has("local_introductions") and game.apartment().mail.has("local_introductions"):
		var names := PackedStringArray()
		for contact in contacts_to_ask: names.append("%s tends bar at %s (%s). Ask about the places the regulars go after closing." % [contact.actor,contact.venue,game.Week.hours(contact.site)])
		names.append("Before taking your seat, visit the bar. Ask the bartender about the bar and its regulars, then ask about rumours.")
		var signed_by := str(game.apartment().mail.local_introductions[1]).rsplit(" — ",true,1)[-1]
		add_part(threads,"local_introductions","People to ask","From "+signed_by+" · Apartment Post","\n".join(names))
	var kitchen_letter := "kitchen_names_" + str(game.state.color)
	if game.apartment().read.has(kitchen_letter):
		var meeting: Dictionary = game.circuit_file().get("reckonings",{}).get("mara",{})
		var reckoning := "mara/broken"
		var note: String
		if meeting.get("scene","") == reckoning:
			note = game.statements.Reckonings.SCENES[reckoning][3+int(meeting.pick)]
		elif game.statements.Reckonings.scene(game,"mara") == reckoning:
			note = "Mrs Pike heard her name read at the hearing. Mara wants to know why you broke your promise. Reply to Mara’s letter in apartment Post to meet her at the kitchen hatch."
		else:
			note = "Mara’s letter is still on file. The meeting at the kitchen hatch is no longer available."
		add_part(threads,"kitchen_names","The names on the kitchen sheet","Mara · Apartment Post",note)
	var railway := game.Evening.book(game)
	if railway.has("choice"):
		var note: Array = game.apartment().mail.get("arches_pass",[])
		add_part(threads,"railway_pass","The railway pass","Marnie Flint · Boiler Room",("You warned Marnie about the square punch." if railway.choice == "warn" else "You reported the square-punched passes to the porter." if railway.choice == "report" else "You followed the seller under the railway arches.")+" "+("Look for the follow-up in apartment Post." if note.is_empty() or not game.apartment().read.has("arches_pass") else str(note[1])))
	if not railway.has("choice"):
		add_part(threads,"railway_pass","The railway pass","Marnie Flint · Boiler Room",game.Requests.local_journal(game,"marnie"))
	var quay := game.Week.wharf_record(game)
	if quay.has("ledger"):
		var next := "One line in the Mercy Ann’s paybook is blank. Someone sewed blue net twine through that page. Take it to the menders at the Net Loft to see whether they recognise the splice."
		if quay.has("resolved"): next = "Filed. The tide clerk restored M. Glass to the crew register."
		elif quay.has("register"): next = "The menders identified the galley splice. Under the old galley bench at Sunset Pier you found a name. Bring the rubbing to the tide clerk at the Tide Office and compare it with the blank line."
		elif quay.has("knot"): next = "The tag on the splice reads ‘galley’. The menders remember where the galley bench went when the ship was broken up. At Sunset Pier, inspect the bench nearest the old slip."
		add_part(threads,"mercy_ann","The Mercy Ann’s missing hand","From the Tide Office paybook · Old Oil Quay",next)
	if game.apartment().read.has(game.SailLoft.INVITE) or game.SailLoft.book(game).has("stage"):
		var loft := game.SailLoft.book(game)
		var next := "May is handing the keys back and needs help moving the poker chairs. Her letter gives the address above Pike’s sail loft. World Map → Salter’s Draw Rooms."
		if game.QuestRewards.pending(game).has("sail_loft/brass_check"):
			next = "May has closed the poker room. Open Journal → Campaign → Review quest rewards to accept May’s brass No. 12."
		elif loft.has("gift"):
			next = "May gave you the brass No. 12 when the poker room closed. Gus tends bar across the road at the Boiler Room. Show him the number and ask who used to sit there. Open "+game.Week.hours("boiler")+"." if not loft.get("shown",false) else game.SailLoft.OUTCOMES[loft.choice][2]
		add_part(threads,"sail_loft","One last evening","May Salter’s invitation · Apartment Post",next)
	for site in game.circuit_file().get("service_accounts",{}):
		var signed_copy: bool = game.circuit_file().service_accounts[site] == "signed"
		var staff: Dictionary = game.staff.roster[site]
		var witness: String = game.staff.accounts[site].witness
		var account: Dictionary = game.staff.accounts[site]
		var address := game.staff.address(game,site)
		var subject: String = game.statements.cases[witness].title if threads.has("witness/"+witness) else "The staff account at "+address
		add_part(threads,"witness/"+witness,subject,staff.bar+" at "+address,account.bar)
		if signed_copy:
			add_part(threads,"witness/"+witness,game.statements.cases[witness].title,staff.server+"’s signed account",account.server)
		else:
			threads["witness/"+witness].parts.append(["Find the server","At %s (%s), open People Here at the bar before taking your seat and ask %s what they remember." % [address,game.Week.hours(site) if site in game.Week.HOURS else "appointment only",staff.server]])
	for i in game.Tide.TRAILS.size():
		var trail: Array = game.Tide.TRAILS[i]
		var step: int = game.Tide.book(game).steps[i]
		if step == 0: continue
		var lead := game.Tide.trail_lead(game,i)
		if step == 1: lead += " At home, "+["rest for the night.","tune the radio to Circuit Wire.","check Post."][i]
		if i == 2 and step == 3:
			var missing := game.Tide.missing_inlays(game)
			if not missing.is_empty():
				var room: Dictionary = missing[0]
				var witness: String = room.champion.witness
				if not game.champion_reference(witness).is_empty():
					lead += "\n"+str(game.champion_leads(witness).front())
				else: lead += "\nWin the title at "+str(room.name)+" on this circuit for the maker’s signed reference."
		var source: String = ["The fitter’s time sheet","The band’s note on your scorecard","The receipt under the last chip"][i]
		if i == 2 and game.Tide.book(game).has("widows_light"): source = game.Town.host(game,"light")+" · Widow’s Light watch log"
		var subject: String = source if step == 1 and i != 0 else trail[5]
		add_part(threads,"tide/"+str(i),subject,source,lead)
	if game.Tide.book(game).egg:
		add_part(threads,"observatory","The Tide Observatory","The assembled egg · Keeper’s instructions",game.Tide.observatory_objective(game))
	var rumours := Rumours.leads(game)
	for key in rumours:
		var row: Dictionary = rumours[key]
		var place := "The Lantern raid" if key == "lantern_raid" else Rumours.address_name(game,key)
		var wording: String = Rumours.display(game,row.reply).text
		if key != "lantern_raid" and not game.Town.record(game,key).has("stage") and not (key == "asylum" and game.Asylum.stage(game) > 0):
			wording += "\n"+Rumours.destination_path(key)+" → "+place+"\n"+Rumours.next_contact(game,key)
		add_part(threads,key,place,"Heard from "+", ".join(row.sources),wording)
	add_part(threads,"lantern_raid","The Lantern raid","Pearl’s sealed hand · Paper Lantern",game.lantern_inquiry_note())
	if game.Asylum.discovered(game):
		var stage := game.Asylum.stage(game)
		var club_title := "The Asylum"
		if stage in [1,2,3]: club_title = "The missing encore money"
		elif stage in [4,5,6]: club_title = "The second cloakroom ticket"
		elif stage >= 7: club_title = "The third chair at the Asylum"
		var lead: String = game.Asylum.lead(game)
		if not game.Asylum.barred(game):
			lead = (lead+"\n" if lead != "" else "") + game.Asylum.SHIFT_HOURS
		add_part(threads,"asylum",club_title,"At the Asylum",lead)
		if threads.has("asylum"):
			threads.asylum.title = club_title
			var date: Dictionary = game.Asylum.book(game).get("courtship",{})
			if not date.is_empty():
				var host: String = game.guests.cast[date.sister].name
				var summary := "You won the partners’ game. You asked %s to share supper after closing." % host
				add_part(threads,"asylum",club_title,"Supper after closing",summary,date.night)
				if date.get("stage","") in ["friends","agreed"]:
					var outcome := "You agreed to remain friends. %s kept your gallery invitation in place." % host if date.stage == "friends" else "%s asked you to visit her again to talk about the upstairs rooms." % host
					add_part(threads,"asylum",club_title,"Your answer at supper",outcome,date.get("supper_night",date.night))
					summary += " "+outcome
				threads.asylum.courtship_summary = summary
				threads.asylum.objective = game.Asylum.lead(game)
	var mail_case := game.NightMail.journal(game)
	var band_case := game.BlueNote.journal(game)
	add_part(threads,"night_mail","The disputed sweep","Mae Orr · The Night Mail",game.Requests.local_journal(game,"mae") if mail_case.is_empty() else mail_case)
	if threads.has("night_mail"): threads.night_mail.case_state = game.NightMail.accounts(game)
	add_part(threads,"blue_note","Leon’s missing trumpet","Leon Bellamy · The Blue Note",game.Requests.local_journal(game,"leon") if band_case.is_empty() else band_case)
	if threads.has("blue_note") and game.BlueNote.inquiry_active(game):
		threads.blue_note.case_state = game.BlueNote.account_notes(game)
		var trumpet_count := game.BlueNote.book(game)
		if trumpet_count.get("recovered",false):
			add_part(threads,"blue_note_reference","Leon’s letter of introduction","Leon Bellamy · The Blue Note",band_case)
	for id in game.Town.ledger(game):
		if not rumours.has(id) and game.apartment().mail.has("address_"+id):
			add_part(threads,id,game.Town.sites[id].name,"Visiting card from "+str(game.Town.sites[id].actor),"World Map → "+str(game.Town.sites[id].name)+"\n"+Rumours.next_contact(game,id))
		elif not rumours.has(id) and game.Town.record(game,id).get("address",false) and not game.Town.record(game,id).has("stage"):
			add_part(threads,id,game.Town.sites[id].name,"Address in your notebook",Rumours.destination_path(id)+" → "+str(game.Town.sites[id].name)+"\n"+Rumours.next_contact(game,id))
		var directions := game.Town.directions(game,id)
		if directions != "":
			var title: String = game.Town.sites[id].title
			add_part(threads,id,title,"From %s at %s" % [game.Town.host(game,id),game.Town.sites[id].name],directions)
			threads[id].title = title+" · "+str(game.Town.sites[id].name)
	add_commissions(game,threads)
	add_correspondence(game,threads)
	for lead in game.social_log().get("leads",[]):
		var original := game.encounters.description(lead.id)
		var key := "appointment/"+str(lead.id)+"/"+str(lead.level)
		var who := game.social_actor(lead.target)
		var detail := str(original.get("body",""))
		var appointment := "Meet %s at %s for campaign table %d. The house opens %s. Check the requests at the venue." % [who,lead.venue_name,lead.level,game.Week.hours(lead.venue)]
		if lead.status != "pending":
			appointment = lead.get("outcome",{"missed":"The fixture passed before you met.","declined":"You called off the appointment.","broken":"You sold the parcel.","complete":"You kept the appointment."}.get(lead.status,"The appointment has ended."))
		elif not game.Company.present(game,lead.target):
			appointment = "The meeting at %s is off. %s is unavailable." % [lead.venue_name,who]
		add_part(threads,key,original.get("title","A promise to "+game.social_actor(lead.source)),"From "+game.social_actor(lead.source),detail+"\n"+appointment)
	for request in game.Requests.entries(game):
		var key: String = {"mae":"night_mail","leon":"blue_note","marnie":"railway_pass","carbon":"witness/vane"}.get(request.kind,"")
		if request.kind == "visitor" and request.record.has("lead"):
			key = "appointment/"+str(request.record.lead)+"/"+str(game.state.level)
		if key == "":
			key = "request/"+str(request.get("key",request.subject))
		var title: String = request.subject
		if request.kind == "venue": title = str(request.record.title)+" · "+Speech.display_name(request.record.speaker)
		if request.kind == "visitor": title = str(request.record.title)+" · "+Speech.display_name(game.social_actor(request.record.actor))
		if request.kind == "commission": title = VenueStories.QUESTS[game.visitors.npc(request.id).trait]+" for "+str(game.visitors.npc(request.id).name)
		var item: Dictionary = threads.get_or_add(key,{"title":title,"parts":[],"requests":[]})
		if request.kind in ["mae","leon","marnie"]: item.title = {"mae":"The disputed sweep","leon":"Leon’s missing trumpet","marnie":"The railway pass"}[request.kind]
		item.requests.append(request)
		item.known = true
	StoryStatus.restore(game,threads)
	SocialStatus.restore(game,threads)
	Choices.restore_archived(game,threads)
	for key in threads:
		threads[key].heard_only = Choices.heard_only(game,key)
		threads[key].status = thread_status(game,key,threads[key])
	# Historic records used the event title alone. Identify both speakers when
	# different conversations have the same archived title on an older save.
	var by_title := {}
	for item: Dictionary in threads.values():
		if item.status != "" and not item.parts.is_empty():
			by_title.get_or_add(item.title,[]).append(item)
	for matches: Array in by_title.values():
		if matches.size() > 1:
			for item: Dictionary in matches:
				item.title += " · "+Speech.display_name(str(item.parts.front()[0]))
	return threads

static func add_commissions(game: CassinoCampaign,threads: Dictionary) -> void:
	for job in game.progress(game.state.color).visitors.quests:
		var guest := game.visitors.npc(job.id)
		var venue := game.venue_at(job.level)
		var goal: String = VenueStories.QUESTS[job.trait]
		var body := "%s asked to see this play at %s, campaign table %d. Take a seat there and demonstrate it during the deal. %s%s." % [guest.name,venue.name,job.level,goal,game.commission_terms(job.trait)]
		if job.done: body = "You demonstrated the play and earned "+str(guest.item)+"."
		else:
			if job.level <= game.progress(game.state.color).cleared:
				body = "%s is still waiting to see the play. On the World Map, return to %s (%s) and choose Ranked Replay. %s%s." % [guest.name,venue.name,game.Week.hours(venue.id),goal,game.commission_terms(job.trait)]
			if job.get("demonstrated",false): body += " Your first demonstration counted."
		var key := "commission/%s/%d" % [job.id,job.level]
		add_part(threads,key,goal+" for "+str(guest.name),"Commission from "+str(guest.name),body)
		if not job.done:
			var fixture := "ranked replay" if job.level <= game.progress(game.state.color).cleared else "public match"
			threads[key].objective = "%s during a %s at %s%s." % [goal,fixture,venue.name,game.commission_terms(job.trait)]
			if job.get("demonstrated",false): threads[key].objective += " One more demonstration is due."
	for key in game.progress(game.state.color).events:
		var event: Dictionary = game.progress(game.state.color).events[key]
		if event.get("status","") not in ["quest","completed"] or not VenueStories.QUESTS.has(event.get("type","")): continue
		var level := str(key).get_slice(":",0).to_int()
		var venue := game.venue_at(level)
		var note: String = event.get("body",event.get("text",""))
		if event.status == "completed": note += "\n"+str(event.outcome)
		elif key == game.state.get("event_key",str(game.state.level)) and game.state.result.is_empty(): note += "\nAt this table in %s, %s asked you to demonstrate a play. %s." % [venue.name,event.speaker,VenueStories.QUESTS[event.type]]
		elif level <= game.progress(game.state.color).cleared and not str(key).contains(":title"):
			note += "\nReturn to %s on the World Map (%s). Choose Ranked Replay and demonstrate the play: %s." % [venue.name,game.Week.hours(venue.id),VenueStories.QUESTS[event.type]]
		else: note += "\nThe challenge was for that deal at "+str(venue.name)+"."
		var thread_key := "challenge/"+str(key)
		add_part(threads,thread_key,str(event.title)+" · "+Speech.display_name(event.speaker),str(event.speaker)+" · "+str(venue.name),note)
		if event.status == "quest":
			var goal: String = VenueStories.QUESTS[event.type]
			if key == game.state.get("event_key",str(game.state.level)) and game.state.result.is_empty():
				threads[thread_key].objective = "%s during the current deal at %s." % [goal,venue.name]
			elif level <= game.progress(game.state.color).cleared and not str(key).contains(":title"):
				threads[thread_key].objective = "%s during a ranked replay at %s. Open %s." % [goal,venue.name,game.Week.hours(venue.id)]
	for who in game.private_games.calls(game):
		var note := "You challenged %s. They collect score slips and asked for a winning public result. Their invitation will come to apartment Post." % who
		if not game.private_games.admitted(game,who): note = "The private game is off. "+str(who)+" is unavailable."
		elif game.private_games.calls(game)[who] == "invited":
			note = "You have a game arranged with %s. %s" % [who,game.private_games.directions(game,who)]
			if game.profile.get("private_prizes",{}).has(who): note += " You have already won their keepsake."
		add_part(threads,"friendly/"+str(who),"A seat for two · "+str(who),"Your private challenge",note)
	var bar := game.staff.ledger(game)
	if bar.has("band_stops"):
		var note := "They say Otto’s band played for nothing. The serving staff kept the receipts. "+game.staff.receipt_lead(game)
		if game.profile.get("band_voucher_paid",false): note = "You brought Otto the signed receipts from both houses. He gave you a drinks voucher."
		add_part(threads,"band_receipts","Did the band play for nothing?","Otto · Blue Note bar",note)

static func add_correspondence(game: CassinoCampaign,threads: Dictionary) -> void:
	var home := game.apartment()
	if game.itinerary().get("story_revision",0) == game.Ninth.REVISION and home.read.has("ash_candidate") and home.mail.has("ash_candidate"):
		var key := "ash_candidate"
		add_part(threads,key,"Ash’s unsigned invitation","The secretary’s note","The secretary pencilled your name beside the words ‘potential initiate’. The sponsor’s line is empty.")
		var result := game.Ninth.ash_result(game)
		if not result.is_empty():
			add_part(threads,key,"Ash’s unsigned invitation","Your correspondence",result)
		var choice: String = game.Ninth.record(game).get("ash","")
		var state: String = game.Ninth.Knowledge.ash_tip(game).get("state","")
		var receipt := "ninth_tip_"+str(game.state.color)
		if state == "pending":
			threads[key].objective = "Check apartment Post after your next rest."
		elif game.Ninth.ash_meeting_booked(game):
			threads[key].objective = game.Ninth.ash_meeting_lead(game)
		elif choice in ["","expose"] and home.mail.has(receipt) and not home.read.has(receipt):
			threads[key].objective = "Read the envelope from the Gazette in apartment Post."
		elif choice == "":
			threads[key].objective = "Open the secretary’s invitation in apartment Post to decide how to answer."
		else:
			threads[key].archived_status = "Closed" if choice == "withdraw" or (choice == "expose" and state != "delivered") else "Completed"
		var followup := game.Ninth.ash_followup_key(game)
		if home.mail.has(followup) and game.Ninth.ASH_FOLLOWUPS.has(choice):
			var scene: Array = game.Ninth.ASH_FOLLOWUPS[choice]
			var plot := game.Ninth.record(game)
			if home.read.has(followup) or plot.has("ash_answer"):
				add_part(threads,followup,scene[1],scene[0],home.mail[followup][1])
			else:
				add_part(threads,followup,scene[1],"Apartment Post","A letter from %s is waiting in your post." % scene[0])
			if plot.has("ash_answer_delivered") and home.read.has(followup):
				add_part(threads,followup,scene[1],"Your answer",scene[3+int(plot.ash_answer)][1])
				threads[followup].archived_status = "Completed"
			elif plot.has("ash_answer"):
				if plot.has("ash_answer_delivered"):
					threads[followup].objective = "Read the result in apartment Post."
				elif game.Ninth.ash_answer_can_reach(game,choice,int(plot.ash_answer)):
					threads[followup].objective = "Your answer is in the outgoing post. Check again after a later rest."
				else:
					threads[followup].objective = "Your answer is still sealed. It can be sent when %s is available again." % scene[0]
			elif not home.read.has(followup):
				threads[followup].objective = "Read the letter from %s in apartment Post." % scene[0]
			else:
				var can_answer: bool = game.Ninth.ash_answer_can_reach(game,choice,0) or game.Ninth.ash_answer_can_reach(game,choice,1)
				threads[followup].objective = "Decide what to do with the letter in apartment Post." if can_answer else "The letter is on file. A reply cannot reach "+str(scene[0])+" at present."
	if game.itinerary().get("story_revision",0) != game.Ninth.REVISION and home.get("clue",0) >= 2:
		var note := "The folded slip had a thumbprint in copper dust. Its writer promised the other copy of the tally if you returned to the Copper Cellar and won. Go there on the World Map (%s) and choose Ranked Replay." % game.Week.hours("cellar")
		if home.clue >= 3:
			note = "You won the return match. The carbon copy is waiting in apartment Post."
			if home.read.has("receipt"): note = "You held the second tally up to the light. Both sheets carry the same signature."
		add_part(threads,"threshold","The second tally","The folded score slip under your door",note)
	for name in game.Evenings.INVITES:
		var key: String = "variant_"+name
		if not home.read.has(key) or not home.mail.has(key): continue
		var venue := game.venue_at(game.Evenings.venue_level(game,name))
		var directions := "World Map → %s (%s). Approach %s from the venue floor." % [venue.name,game.Week.hours(venue.id),game.Evenings.ENTRANCE]
		var hold := game.Evenings.unavailable(game,name,true)
		if home.get("variant_wins",{}).has(name): directions = "You won the invited match."
		elif hold != "": directions += " "+hold
		add_part(threads,key,home.mail[key][0],"Private invitation",str(home.mail[key][1])+"\n"+directions)
		if game.Evenings.booked(game,name):
			add_part(threads,key,home.mail[key][0],"Your reply","You accepted the invitation to play at %s." % venue.name)
		else:
			threads[key].invitation_offer = true
	for id in game.Following.FAVORS:
		var key: String = "ash_"+id
		if not home.read.has(key) or not home.mail.has(key): continue
		var note := game.Following.entry(game,id)
		if game.Following.status(game,id) == "learned": note += " Open this letter in apartment Post to answer."
		add_part(threads,"request/"+key,game.Following.FAVORS[id][1],"The unsigned letter",game.Following.FAVORS[id][2]+"\n"+note)
	for who in game.Following.Supporters.FANS:
		var key: String = "fan_fixture_"+who
		if not home.read.has(key): continue
		var fan: Dictionary = game.Following.Supporters.FANS[who]
		var note := game.Following.Supporters.note(game,who)
		var bond: String = game.Following.Supporters.record(game,who).get("bond","")
		if bond == "club": note = fan.parcel+"\n"+note
		if bond in ["club","unmet","missed"]:
			var site: String = game.Following.REGULARS[who][1]
			note += " The house opens "+game.Week.hours(site)+"."
			if not game.at_night_post(who,site) or (who == "Hettie Pike" and game.Harbour.away(game)): note += " They are away from this bar tonight. Try another opening night."
		if bond == "private": note = "You asked for some space. There is no visit arranged."
		if bond == "hurt": note = "You asked them to stop coming to your fixtures."
		if bond == "cordial": note = "You spoke again and made peace."
		add_part(threads,"request/"+key,"A seat at the "+fan.fixture,who,fan.request+"\n"+note)

	for id in game.Following.SETTINGS:
		var key: String = "ash_"+id
		if not home.read.has(key): continue
		var signs := game.Following.book(game)
		var finding: String = game.Following.CODES[id][2]+"\n"+game.Following.SERVICE_MARKS[id]
		var setting: Dictionary = game.Following.SETTINGS[id]
		if signs.get("observed_signs",{}).has(id):
			finding += "\n"+str(setting.note)
			if not signs.get("settings",{}).has(id):
				finding += " Look for that mark when they lay the private table. "+game.private_room_directions(setting.room)
		if signs.get("settings",{}).has(id):
			finding += "\n"+str(setting.result if signs.settings[id] else setting.passed)
		add_part(threads,key,game.Following.CODES[id][1],"Unstamped post",finding)
	for key in ["antwerp_sheet","orleans_request"]:
		if not home.read.has(key) or not home.mail.has(key): continue
		var note: String = home.mail[key][1]
		if key == "antwerp_sheet":
			if game.profile.get("score_puzzles",{}).get(game.Overseas.POSTAL_ID,{}).get("solved",false):
				note += "\nYou solved Lena’s two-card position."
			else: note += "\nThe Copper Cellar opens "+game.Week.hours("cellar")+". Ask Ida for Verbeeck’s sheet at the bar."
		elif game.Overseas.book(game).has("broadcast"): note += "\nYou heard the dedication on the wireless."
		add_part(threads,key,home.mail[key][0],"Apartment Post",note)
	for who in game.Following.REGULARS:
		var key: String = "stand_"+who
		var met: bool = game.Following.book(game).people.get(who,{}).has("night")
		if not home.read.has(key) and not met and not home.read.has("date_"+who): continue
		var regular: Array = game.Following.REGULARS[who]
		var phase := game.Following.phase(game,who)
		var title := "A note from the rail · "+str(who)
		var note: String = str(home.mail[key][1]) if home.read.has(key) and home.mail.has(key) else str(regular[3])
		if who == "Mabel Reed" and game.Ninth.active(game):
			var date: Array = game.Following.DATES[who]
			var hours: String = " The Paper Lantern opens "+game.Week.hours(regular[1])+"."
			match phase:
				"new": note = "Mabel Reed letters the fixture boards. Ask after her at the Paper Lantern."+hours
				"invited": note = "You helped Mabel with the fixture board. Find her on another lettering shift to get to know her."+hours
				"meeting":
					title = date[0]
					note = date[1]+hours if home.read.has("date_"+who) else "Mabel has sent a note. Read it in apartment Post."
				"romance": note = "You shared tea behind the fixture board and agreed to see each other again."
				"friend": note = "You and Mabel agreed to keep seeing each other as friends." if not game.Following.mabel_parted(game) else "You and Mabel have gone back to separate homes."
				_: note = "There is no meeting arranged."
		elif phase == "new":
			note += "\nThe house opens "+game.Week.hours(regular[1])+"."
			if not game.at_night_post(who,regular[1]): note += " They are elsewhere tonight."
		elif who in game.Following.DATES:
			var date: Array = game.Following.DATES[who]
			if phase in ["invited","meeting","romance","friend"]: title = date[0]
			match phase:
				"invited","meeting":
					note = regular[3]+"\n"+str(regular[5])
					if home.read.has("date_"+who): note += "\n"+str(date[1])+" The house opens "+game.Week.hours(regular[1])+"."
					else: note += "\nCheck apartment Post for the promised time."
				"romance","friend": note = date[3 if phase == "romance" else 4]
				_: note = "There is no meeting arranged."
		else:
			if home.read.has("fan_fixture_"+who): continue
			if phase == "friendly": note = regular[3]+"\n"+str(regular[5])
			else: note = "There is no fixture arranged together."
		var source: String = str(who)+" · "+str(regular[2]) if met else "Circuit desk · From the rail"
		add_part(threads,("request/fan_fixture_" if who in game.Following.Supporters.FANS else "regular/")+str(who),title,source,note)
	var slate := game.Harbour.diary(game)
	add_part(threads,"elsie","Elsie’s first score slate","Hettie Pike · Copper Cellar",slate)
	for id in game.guests.book(game).introduced:
		if not game.guests.signed_slip(game,id): continue
		var guest: Dictionary = game.guests.cast[id]
		var venue := game.staff.address(game,guest.venue)
		var note := "%s left a calling card with the bartender after your match at %s. On another visit, ask the bartender to call them back before you take your seat. The house opens %s." % [guest.name,venue,game.Week.hours(guest.venue)]
		if game.Asylum.snubs(game,id): note = "The Voermans have withdrawn their support."
		elif game.guests.book(game).wins.has(id): note = "You won the exhibition. "+str(guest.name)+" offered to help at the final table."
		add_part(threads,"guest/"+str(id),"An exhibition with "+str(guest.name),"The signed score slip",note)

static func add_observatory_post(threads: Dictionary, game, subject: String, recipient: String, channel: String, heading: String, body: String) -> void:
	if body.is_empty(): return
	var night := 0
	for receipt: Dictionary in game.Ninth.Knowledge.sources(game,subject,recipient):
		if receipt.channel == channel:
			night = int(receipt.get("night",0))
			break
	add_part(threads,"knowledge/observatory","Timing the observations",heading,body,night)

static func palace_talk_night(exhibition: Dictionary, actor: String) -> int:
	# Older careers marked a conversation with a boolean and did not date it.
	var recorded = exhibition.get(actor)
	return recorded if recorded is int else 0

static func add_part(threads: Dictionary,key: String, title: String, heading: String, body: String, night := 0) -> void:
	if body == "": return
	var item: Dictionary = threads.get_or_add(key,{"title":title,"parts":[],"requests":[]})
	item.parts.append([heading,body])
	if night > 0: item.get_or_add("filing_dates",{})[heading] = night

static func version(item: Dictionary) -> String:
	var calls := []
	for request in item.requests: calls.append([request.kind,request.subject,request.place])
	return JSON.stringify([item.get("known",true),item.get("case_state",[]),item.parts,calls]).sha256_text()

static func thread_shelf(game: CassinoCampaign,key: String,item: Dictionary) -> String:
	if private_match(key): return "Private match invitations"
	if Choices.active(game) == key: return "Active threads"
	if key == "local_introductions" or item.get("heard_only",false): return "Heard about"
	if item.get("filed_reference",false): return "Filed references"
	if key.begins_with("request/") and not item.requests.is_empty() and item.requests.front().kind in ["visitor","venue","commission"]:
		return "Available conversations"
	return "Active threads"

static func marker(game: CassinoCampaign, threads: Dictionary, key: String) -> String:
	if threads[key].get("status","") != "" or threads[key].get("filed_reference",false): return ""
	var seen: Dictionary = game.circuit_file().get("journal_read",{})
	if not seen.has(key): return "NEW" if threads[key].get("known",true) else ""
	return "UPDATED" if seen[key] != version(threads[key]) else ""

static func unread_count(game: CassinoCampaign, threads: Dictionary) -> int:
	var count := 0
	for key in threads:
		if marker(game,threads,key) != "": count += 1
	return count

static func badge(career: CassinoCampaign) -> String:
	var context := "%s/%s/%s/%s" % [career.state.color,career.state.level,career.revisit_level,career.apartment().night]
	var cached: Dictionary = career.get_meta("journal_badge",{})
	if cached.get("context","") != context:
		var unread := unread_count(career,collect_threads(career))
		cached = {"context":context,"text":"JOURNAL (%d)" % unread if unread else "JOURNAL"}
		career.set_meta("journal_badge",cached)
	return cached.text

func update_badge() -> void:
	var count := unread_count(game,threads)
	threads_tab.text = "Threads (%d)" % count if count else "Threads"

func action(bar: HBoxContainer, caption: String, callback: Callable, role := HUD.ActionStyle.STANDARD) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 32
	HUD.style_action(button,role)
	button.pressed.connect(callback)
	bar.add_child(button)
	bar.show()
	return button

func open_thread(key: String) -> void:
	if page_id in ["section","archive","invitations"] and section_id == "Threads":
		list_position = page_position()
		list_position.target = key
	page_id = "thread"
	section_id = "Threads"
	thread_id = key
	tab_buttons.Threads.button_pressed = true
	clear_page()
	var item: Dictionary = threads[key]
	var brief := Brief.describe(game,key,item)
	var status: String = item.status
	var closed := status != ""
	var match_invitation := private_match(key)
	action(toolbar,"← Private match invitations" if match_invitation else "← Quest archive" if closed else ("← All threads" if thread_shelf(game,key,item) == "Heard about" or item.get("invitation_offer",false) else "← Active threads"),return_to_list,HUD.ActionStyle.QUIET).grab_focus()
	entry(item.title)
	var terms := Terms.catalogue(game,item,key,brief.objective)
	var hints := {}
	Terms.append(rows,game.Ninth.display(game,brief.summary),terms,hints)
	if closed:
		entry(status)
	elif brief.objective != "":
		entry("Invitation" if item.get("invitation_offer",false) else "Next step")
		Terms.append(rows,game.Ninth.display(game,brief.objective),terms,hints)
	var details := PackedStringArray()
	if not closed and brief.route != "": details.append(brief.route)
	for term in hints: details.append(term+" · "+str(hints[term]))
	if not details.is_empty():
		var help := Label.new()
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		help.text = "\n".join(details)
		rows.add_child(help)
		help.hide()
		var question := action(toolbar,"?",func(): help.visible = not help.visible)
		question.tooltip_text = help.text
		question.accessibility_name = "Route and reference notes"
	var active := Choices.active(game) == key
	if not closed and not item.get("heard_only",false) and not item.get("invitation_offer",false) and (brief.objective != "" or active):
		action(footer,"Stop tracking" if active else ("Track match" if match_invitation else "Track quest"),func():
			if Choices.track(game,"" if active else key):
				Lessons.learnt(game,"threads")
				Lessons.learnt(game,"journal")
				open_thread(key)
			else: entry("Could not save tracking."))
	if not closed and Choices.can_abandon(game,key):
		var caption := "Abandon quest"
		if match_invitation: caption = "Decline invitation" if item.get("invitation_offer",false) else "Cancel match"
		action(footer,caption,confirm_abandon.bind(key),HUD.ActionStyle.QUIET)
	if item.has("witness") and not closed and case_file.is_valid() and game.statements.available(game,item.witness):
		action(footer,"Open statement",open_outside.bind(case_file.bind(item.witness)))
	var log_entries := Brief.case_notes(game,key,item)
	if not log_entries.is_empty():
		var notes := VBoxContainer.new()
		notes.add_theme_constant_override("separation",8)
		var toggle := action(footer,"Case notes",func():
			if notes.get_child_count() == 0:
				for note: Array in log_entries:
					var heading := Label.new()
					heading.text = note[0]
					heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					heading.add_theme_color_override("font_color",GOLD)
					notes.add_child(heading)
					Terms.append(notes,game.Ninth.display(game,note[1]),terms,{})
			notes.visible = not notes.visible)
		notes_panel = notes
		notes_button = toggle
		toggle.tooltip_text = "Read the invitation and what happened afterwards." if match_invitation else "Read what has happened in this quest, in order."
		rows.add_child(notes)
		notes.hide()
	if not closed and key == "lantern_raid" and at_home and game.can_compare_lantern_receipt():
		link("Compare Silas’s dispatch with the door book",func():
			if game.file_lantern_door_receipt():
				refresh_threads()
				open_thread(key)
			else: entry("Could not save the comparison","Try again."))
	if not closed and not item.requests.is_empty():
		for request in item.requests:
			if request.kind in ["mae","leon","marnie"]: entry(request.subject,request.place)
		entry("Requests")
		if open_request.is_valid():
			preload("res://scripts/conversation_requests_view.gd").populate(rows,game,at_home,func(request): open_outside(open_request.bind(request)),refresh_thread.bind(key),item.requests)
		else:
			for request in item.requests: entry(request.subject,request.place)
	var seen: Dictionary = game.circuit_file().get_or_add("journal_read",{})
	var stamp := version(item)
	if seen.get(key,"") != stamp:
		var old: String = seen.get(key,"")
		seen[key] = stamp
		if game.save() != OK:
			if old == "": seen.erase(key)
			else: seen[key] = old
			entry("Could not save the read marker.")
	update_badge()

func refresh_thread(key: String) -> void:
	refresh_threads()
	if threads.has(key): open_thread(key)
	else: show_section("Threads")

func confirm_abandon(key: String) -> void:
	if not threads.has(key) or not Choices.can_abandon(game,key): return
	page_id = "abandon"
	clear_page()
	var title: String = threads[key].title
	var match_invitation := private_match(key)
	var offered: bool = match_invitation and threads[key].get("invitation_offer",false)
	var header := HBoxContainer.new()
	header.add_child(CriticalDecision.new())
	var caption := Label.new()
	caption.text = CriticalDecision.CAPTION
	caption.add_theme_color_override("font_color",GOLD)
	header.add_child(caption)
	rows.add_child(header)
	if match_invitation:
		var decision := "Decline" if offered else "Cancel"
		entry("%s “%s”?" % [decision,title],"This permanently ends the invitation. You cannot return to this match or claim its reward through this invitation.")
	elif key == WashTicket.KEY:
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING+" Ruth will have to contest the licence decision without your correction.")
	elif key == ClockCase.KEY:
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING+" The porters won’t get a correction from the Reading Room.")
	elif key == Ringside.KEY:
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING+" Ida and the novice will have to dispute the doctor’s fee themselves.")
	elif key == "origin_work":
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING+" The work stays with its owner. You give up the follow-up conversation.")
	elif key == "last_carriage":
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING+" Nell will cancel your place at the platform. You give up this chance to bring Len home.")
	elif key == "cutting_shed":
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING+" May will decide how to use the shed without you.")
	else:
		entry("Abandon “%s”?" % title,CriticalDecision.ABANDON_WARNING)
	action(footer,"Keep invitation" if match_invitation else "Keep quest",open_thread.bind(key)).grab_focus()
	var caption_text := "Yes, abandon"
	if match_invitation: caption_text = "Yes, decline invitation" if offered else "Yes, cancel match"
	action(footer,caption_text,func():
		if Choices.abandon(game,key,threads[key]):
			refresh_threads()
			if threads.has(key): open_thread(key)
			else: show_section("Threads")
		else:
			open_thread(key)
			entry("Could not save your reply." if match_invitation else "Could not abandon this quest."))
