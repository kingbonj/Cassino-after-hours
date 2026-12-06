extends RefCounted

const HUD = preload("res://scripts/brass_hud.gd")
const PAGES := {
	"bar":["Choose People Here to see who is free to talk. Ask a person about local rumours to hear what they know.","The drinks list shows each price and effect. After delivery the server may have something else to say."],
	"edits":["Inspect both changes and their costs. Select one to see which card it affects before committing.","Apply Permanently spends Cassino points and gives up the other offer. Passing both keeps your points."],
	"loot":["The reveal tells you what entered your collection. A duplicate can leave junk or an empty chest.","Read the item’s effect before equipping it. The Collection page of your Journal lists what you own."],
	"vouchers":["A drinks voucher buys one order. A move voucher highlights a recommended play on your turn.","Open the drinks list to choose a voucher order, or Actions at the table to spend a move voucher. You still confirm the move."],
	"venue":["Talk to people or visit the bar before playing. Take Your Seat starts the fixture and shows any one-time venue membership fee.","Once play begins, leaving your seat forfeits the game. After the result you can stay and talk without a penalty."],
	"wardrobe":["Select an outfit you own to see its dress standard and effect.","Choose Wear this outfit before leaving. Inspect the venue on the World Map for its entry requirements."],
	"asylum":["The bandstand, rail and owners’ booth are separate places to visit. Choose a portrait to speak to the person there.","Check the proprietors’ hours if the booth is empty. The gallery takes a private invitation."],
	"map":["Choose a building on the map to see its hours, next opening and entry terms. Places lists known addresses and festivals.","Select Travel or Visit to go there. You can inspect a closed venue and open its Calendar entry. Use the zoom buttons and drag the streets to look around."],
	"journal":["The next public fixture is listed here. Open Threads for the leads you’ve heard.","Open a thread to read what happened and what you can do next. Track it to keep that objective on screen."],
	"threads":["Choose a named thread to see who gave you the lead and what they asked.","Track one objective at a time. Finished threads move to the quest archive, where their notes stay readable."],
	"statements":["Read the speaker’s account first. Your case notes record who said what.","Follow the current lead in the Journal. If somebody asks you to take an exhibit to a qualifier, check the venue and hand it in there."],
	"post":["Personal letters appear here. Match receipts are filed together at the bottom. Open any letter to read it.","You can leave letters for later. If someone invites you to a match, reading the invitation leaves the decision open until you accept."],
	"society":["Read who meets here and the conditions for a visit. A private-table invitation or a member’s confidence can get you through the door.","After your first meeting, return on a different evening. The group’s next request and its answer arrive on later visits."],
	"private":["Check the host, house rules and entry terms before taking a seat.","If this is your first game under these rules, ask the host for a recap. Leaving after the deal begins forfeits the match."],
	"collection":["Look through the items and keepsakes you’ve actually found. Focus or hover for their details.","An item’s description tells you whether it has a table effect. A keepsake can simply remember who gave it to you."],
	"decks":["Choose a deck you’ve unlocked and read its effect. Edited cards are listed under their deck.","A card change bought with Cassino points stays in that deck. Inspect each offer before choosing which one to keep."],
	"results":["Cassino points decide your place. Campaign points fill the target. Public fixtures require both an outright win and the posted target.","Back to Venue lets you take the next seat, talk or leave. From home, the Journal still shows the next fixture."],
	"calendar":["Look for tonight’s appointments and the venues that are open. Choose Show on map beside an address to find it.","Rest at the apartment to advance one evening. Check an invitation’s date before you rest."],
	"pier":["Choose your spot and cast. Watch the float and listen for the bite before reeling in.","Miss the first bite and the fish gets another chance. Your Catch Book keeps each species’ best size. Rest after ten catches."]
}

const FILE := "user://campaign-guides.cfg"
static var preferences: ConfigFile

static func preference_book() -> ConfigFile:
	if preferences == null:
		preferences = ConfigFile.new()
		var error := preferences.load(FILE)
		if error not in [OK,ERR_FILE_NOT_FOUND]: push_warning("Could not read first-use guide preferences: "+error_string(error))
	return preferences

static func remember(game, subject: String, step: int) -> void:
	var config := preference_book()
	if config.get_value(game.save_path.sha256_text(),subject,0) == step: return
	config.set_value(game.save_path.sha256_text(),subject,step)
	var error := config.save(FILE)
	if error != OK: push_warning("Could not save first-use guide preference: "+error_string(error))

static func learnt(game, subject: String) -> void:
	if FrontSettings.campaign_tips and game.story_available() and not game.state.get("practice",false):
		remember(game,subject,PAGES[subject].size())

static func inline_tip(game, rows: VBoxContainer, subject: String) -> Control:
	if not FrontSettings.campaign_tips or not game.story_available() or game.state.get("practice",false): return null
	var section: String = game.save_path.sha256_text()
	var config := preference_book()
	if config.get_value(section,subject,0) >= PAGES[subject].size(): return null
	var strip := PanelContainer.new()
	strip.name = "ActivityGuide"
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	strip.add_theme_stylebox_override("panel",HUD.inset(HUD.FELT,HUD.BRASS,Vector2(9,4)))
	rows.add_child(strip)
	var line := HBoxContainer.new()
	strip.add_child(line)
	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size",FrontSettings.reading_size(15))
	line.add_child(hint)
	var next := Button.new()
	var skip := Button.new()
	line.add_child(next)
	line.add_child(skip)
	skip.text = "Skip"
	skip.tooltip_text = "Dismiss this guide. You can turn all first-use guides off in Settings."
	var update := func():
		var step: int = config.get_value(section,subject,0)
		hint.text = PAGES[subject][step]
		next.text = "Next" if step == 0 else "Got it"
		next.tooltip_text = "Read the next instruction." if step == 0 else "Finish this guide."
	var finish := func():
		remember(game,subject,PAGES[subject].size())
		var target: Control
		if next.has_focus() or skip.has_focus():
			target = skip.find_next_valid_focus()
		strip.hide()
		strip.queue_free()
		if is_instance_valid(target) and target.is_inside_tree() and not strip.is_ancestor_of(target): target.grab_focus()
	next.pressed.connect(func():
		if int(config.get_value(section,subject,0))+1 >= PAGES[subject].size(): finish.call()
		else:
			remember(game,subject,int(config.get_value(section,subject,0))+1)
			update.call())
	skip.pressed.connect(finish)
	update.call()
	return strip

static func placed_tip(game, parent: Control, subject: String, area: Rect2) -> Control:
	var row := VBoxContainer.new()
	row.position = area.position
	row.size = area.size
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.name = "LocationGuide"
	parent.add_child(row)
	if not inline_tip(game,row,subject):
		row.free()
		return null
	return row
