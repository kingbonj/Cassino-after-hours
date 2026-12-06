extends RefCounted

const Players = preload("res://scripts/player_profiles.gd")

static func list(front, message := "") -> void:
	var index := Players.read()
	if index.players.is_empty():
		edit(front)
		return
	var back: Callable = front.start_screen if front.account_id.is_empty() else front.main_menu
	front.sheet("player_profiles","PLAYER PROFILES",back)
	front.words("Three career slots per player",Rect2(139,109,676,33),17)
	var rows := scrolling_rows(front,Rect2(137,152,680,278))
	var portraits: RefCounted = front.Game.Backstories.new()
	for id: String in index.players:
		var player: Dictionary = index.players[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",10)
		rows.add_child(row)
		var portrait := TextureRect.new()
		portrait.texture = portraits.portrait(player)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(50,50)
		row.add_child(portrait)
		var use: Button = row_action(front,row,str(player.player_name),func():
			if Players.activate(id) == OK: front.use_player_profile(id)
			else: list(front,"Could not open that profile."),248,id == index.active)
		if id == index.active: use.grab_focus()
		row_action(front,row,"EDIT",edit.bind(front,id),114)
		row_action(front,row,"DELETE",confirm_delete.bind(front,id),115)
	front.words(message,Rect2(139,435,670,35),16)
	front.action("CREATE PROFILE",Rect2(137,478,246,43),edit.bind(front),true)

static func edit(front, id := "") -> void:
	var player := Players.identity(id)
	var fresh := player.is_empty()
	var first: bool = Players.read().players.is_empty()
	if fresh:
		player = front.player_identity() if first and not Players.read().imported else {"player_name":"","registry_portrait":0,"accent":0}
	var back: Callable = front.start_screen if first else list.bind(front)
	front.sheet("profile_editor","CREATE PROFILE" if fresh else "EDIT PROFILE",back)
	front.words("Name",Rect2(140,120,120,41))
	var name := LineEdit.new()
	name.name = "PlayerName"
	name.accessibility_name = "Player name"
	name.max_length = 32
	name.placeholder_text = "Your name"
	name.text = "" if fresh and player.player_name == "You" else str(player.player_name)
	name.position = Vector2(263,120)
	name.size = Vector2(309,41)
	front.ui.add_child(name)
	front.words("Hand accent",Rect2(140,173,124,40))
	var accent: OptionButton = front.player_accent_picker(Rect2(263,173,309,40),player.accent)
	var book: RefCounted = front.Game.Backstories.new()
	var selected := [clampi(player.registry_portrait,0,book.AVATARS.size()-1)]
	var preview: TextureRect = front.player_portrait_preview(book.portrait(player),Rect2(Vector2(640,219),CharacterArt.REGISTRATION_PORTRAIT_SIZE),accent.selected)
	var caption: Label = front.words(book.AVATARS[selected[0]],Rect2(601,356,205,32),16,front.INK,true)
	front.words("Portrait",Rect2(140,223,149,33))
	front.player_portrait_picker(book,Rect2(140,263,62,62),6,selected[0],func(index):
		selected[0] = index
		preview.texture = book.portrait({"registry_portrait":index})
		caption.text = book.AVATARS[index])
	var feedback: Label = front.words("",Rect2(140,416,666,45),16)
	var save: Callable = func():
		var cleaned := name.text.strip_edges()
		if cleaned.is_empty():
			feedback.text = "Enter a name for this profile."
			name.grab_focus()
			return
		var identity := {"player_name":cleaned,"registry_portrait":selected[0],"accent":accent.selected}
		var error := Players.create(identity,front.Game.slot_path(front.settings.values.slot)) if fresh else Players.edit(id,identity)
		if error != OK:
			feedback.text = "Could not save the profile. Try again."
		elif fresh: front.use_player_profile(Players.read().active)
		else: list(front)
	front.action("CREATE PROFILE" if fresh else "SAVE PROFILE",Rect2(137,473,248,46),save,true).name = "SaveProfile"
	name.text_submitted.connect(func(_text): save.call())
	name.grab_focus()

static func confirm_delete(front,id: String) -> void:
	var player := Players.identity(id)
	if player.is_empty(): return
	front.sheet("profile_delete","DELETE PROFILE?",list.bind(front))
	front.words("%s’s career saves, unlocks and achievements will be permanently deleted." % player.player_name,Rect2(141,161,665,96),22)
	var feedback: Label = front.words("",Rect2(141,272,663,40),17)
	front.action("KEEP PROFILE",Rect2(140,356,270,47),list.bind(front),true).grab_focus()
	front.action("DELETE PROFILE",Rect2(542,356,270,47),func():
		var active: bool = front.account_id == id
		if Players.remove(id) != OK:
			feedback.text = "Could not delete the profile. Your saves are still registered."
			return
		front.settings.values.player_cursors.erase(id)
		front.settings.store()
		if active:
			var next: String = Players.read().active
			if next.is_empty():
				front.account_id = ""
				front.awards.reset()
				edit(front)
			else: front.use_player_profile(next)
		else: list(front))

static func scrolling_rows(front, area: Rect2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	front.ui.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",7)
	scroll.add_child(rows)
	return rows

static func row_action(front,row: Container,caption: String,run: Callable,width: int,primary := false) -> Button:
	var button: Button = front.action(caption,Rect2(),run,primary)
	button.custom_minimum_size = Vector2(width,46)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.reparent(row,false)
	return button

const SECTIONS := ["Keepsakes","Attire","Trophies","Fish","Puzzles","Achievements"]
const RECORDS := "Table Records"
const Badges = preload("res://scripts/achievement_display.gd")
const Puzzles = preload("res://scripts/score_puzzle.gd")
const Fishing = preload("res://scripts/pier_fishing.gd")
const HUD = preload("res://scripts/brass_hud.gd")

static func keepsake_index(game: CassinoCampaign) -> Dictionary:
	game.Ladder.register_item_catalogue(game)
	var tide = game.Ladder.TideRoute
	var items: Array = game.Ladder.lockbox_items(game) + tide.catalogue() + [tide.EGG,tide.TRADE_ITEM]
	for host: String in game.Asylum.SISTERS: items.append(game.Ladder.asylum_prize(host))
	for id: String in Fishing.KEEPSAKES: items.append(Fishing.keepsake(id))
	items.append_array(Fishing.Gear.rods())
	var index := {}
	for item: Dictionary in items: index[item.id] = item
	for id: String in game.Festivals.catalogue():
		var prize: Dictionary = game.Festivals.keepsake_reward(id)
		index[prize.id] = prize
		# Festival editions award the same design. The profile counts it once.
		index[prize.id+"/souvenir"] = game.Festivals.keepsake_reward(id,0)
	return index

static func earned_keepsakes(game: CassinoCampaign,account: Dictionary,index: Dictionary) -> Dictionary:
	var found := {}
	for saved_id: String in account.items:
		var id := saved_id
		if id.begins_with("festival/") and id.get_slice_count("/") == 3 and id.get_slice("/",2).is_valid_int():
			id = game.Festivals.PREFIX+id.get_slice("/",1)+"/souvenir"
		if index.has(id): found[id] = true
	for festival: String in account.prizes:
		var id: String = game.Festivals.PREFIX+festival
		if index.has(id): found[id] = true
	return found

static func completion(game: CassinoCampaign,account: Dictionary) -> Dictionary:
	var keepsakes := keepsake_index(game)
	var attire := {}
	for slot in game.Wardrobe.CLOTHES.size(): attire[str(slot)] = slot
	var trophies := {}
	for index in game.Ladder.title_count():
		var title := game.Ladder.title_sheet(index)
		trophies[title.venue] = title.trophy
	var fish := {}
	for species: Array in Fishing.SPECIES: fish[species[0]] = species[0]
	var puzzles := {}
	for entry: Dictionary in Puzzles.catalogue: puzzles[entry.id] = entry.title
	var achievements := game.honours.catalogue(game)
	var earned := game.honours.account_awards(game,account).duplicate()
	var counted := {}
	var records := {}
	var archived := {}
	for id: String in achievements:
		if id in Badges.RECORD_IDS: records[id] = achievements[id]
		elif game.honours.counts_towards_completion(id): counted[id] = achievements[id]
		elif earned.has(id): archived[id] = achievements[id]
	if earned.has(game.Ladder.CLEAN_CIRCUIT) and not game.colors().all(func(deck): return account.clears.has(deck.id)):
		archived[game.Ladder.CLEAN_CIRCUIT] = achievements[game.Ladder.CLEAN_CIRCUIT]
		earned.erase(game.Ladder.CLEAN_CIRCUIT)
	var sections := {
		"Keepsakes":section_count(keepsakes,earned_keepsakes(game,account,keepsakes)),
		"Attire":section_count(attire,account.attire),
		"Trophies":section_count(trophies,account.titles),
		"Fish":section_count(fish,account.fish),
		"Puzzles":section_count(puzzles,account.puzzles),
		"Achievements":section_count(counted,earned),
		RECORDS:section_count(records,earned),
	}
	var found := 0
	var total := 0
	for section in SECTIONS:
		found += sections[section].found.size()
		total += sections[section].total
	return {"sections":sections,"archived":archived,"found":found,"total":total,
		"percent":floori(100.0*found/maxi(1,total))}

static func section_count(index: Dictionary,owned: Dictionary) -> Dictionary:
	var found := {}
	for id: String in index:
		if owned.has(id): found[id] = index[id]
	return {"found":found,"total":index.size()}

static func collection(front, selected := "Keepsakes") -> void:
	var game: CassinoCampaign = front.current_ladder_game()
	var account: Dictionary = game.honours.recover_career_account(game)
	var progress := completion(game,account)
	var section: Dictionary = progress.sections[selected]
	front.sheet("achievements" if selected == "Achievements" else "profile_collection","PROFILE COLLECTION",front.collection_menu)
	var title: Label = front.words(front.player_identity().player_name,Rect2(139,106,440,33),17)
	HUD.fit_label(title)
	var percent: Label = front.words("%d%% complete" % progress.percent,Rect2(587,103,229,36),25,front.GOLD)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.name = "ProfileCompletion"
	var fraction: Label = front.words("%d / %d" % [progress.found,progress.total],Rect2(587,137,229,22),15,front.INK)
	fraction.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fraction.name = "ProfileCompletionCount"
	for i in SECTIONS.size():
		var name: String = SECTIONS[i]
		section_button(front,name,progress.sections[name],160+51*i,name == selected)
	HUD.rule(front.ui,Rect2(137,469,212,1))
	section_button(front,RECORDS,progress.sections[RECORDS],480,selected == RECORDS)
	front.words(selected,Rect2(373,160,442,36),21,front.GOLD)
	HUD.plate(front.ui,Rect2(369,199,451,326),HUD.WALNUT,HUD.BRONZE)
	var rows := scrolling_rows(front,Rect2(373,203,443,318))
	rows.name = "ProfileEntries"
	var archived: Dictionary = progress.archived if selected == "Achievements" else {}
	if section.found.is_empty() and archived.is_empty():
		front.words("Nothing recorded yet.",Rect2(374,211,431,38),17)
		return
	for entry: Dictionary in discoveries(front,game,account,selected,section.found):
		front.LadderView.collection_entry(rows,entry)
	if not archived.is_empty():
		var heading := Label.new()
		heading.text = "Archived achievements"
		heading.add_theme_color_override("font_color",front.GOLD)
		rows.add_child(heading)
		for entry: Dictionary in discoveries(front,game,account,selected,archived):
			front.LadderView.collection_entry(rows,entry)

static func section_button(front, title: String, count: Dictionary, y: int, active: bool) -> void:
	var label := "%s  %d / %d" % [title,count.found.size(),count.total]
	var button: Button = front.action(label,Rect2(137,y,212,42),collection.bind(front,title),active)
	button.name = "ProfileSection"+title.replace(" ","")
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size",16)
	if active: button.grab_focus()

static func discoveries(front,game: CassinoCampaign,account: Dictionary,section: String,found: Dictionary) -> Array:
	var entries := []
	for id: String in found:
		var entry: Dictionary
		match section:
			"Keepsakes":
				var item: Dictionary = found[id]
				var tier := int(item.tier)
				entry = {"name":item.name,"detail":Collectibles.rarity_name(item),"ink":Collectibles.COLOURS[tier],
					"tip":Collectibles.tooltip(item,"",true),"art":Collectibles.icon(front.art,item)}
			"Attire":
				var index: int = found[id]
				var tip := game.Wardrobe.ladder_tooltip(index,account.unlocks.has("secret"))
				entry = {"name":tip.get_slice("\n",0),"detail":tip.get_slice("\n",1),"tip":tip,"art":front.home.wardrobe_art(index)}
			"Trophies":
				entry = {"name":found[id],"detail":"Venue title","tip":"","art":game.Ladder.trophy_art(id)}
			"Fish":
				entry = {"name":found[id],"detail":"%d cm personal best" % account.fish[id],"tip":""}
			"Puzzles":
				entry = {"name":found[id],"detail":"Solved","tip":""}
			"Achievements", RECORDS:
				var logo := Badges.icon(id,49)
				entry = {"name":found[id][0],"detail":found[id][1],"tip":"","art":logo.texture,"art_material":logo.material}
				logo.free()
		entries.append(entry)
	entries.sort_custom(func(a,b): return str(a.name).naturalnocasecmp_to(b.name) < 0)
	return entries
