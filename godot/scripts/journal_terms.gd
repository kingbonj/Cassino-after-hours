extends RefCounted

const ItemNames = preload("res://scripts/item_names.gd")

const Speech = preload("res://scripts/spoken_text.gd")
const Visits = preload("res://scripts/harbour_visits.gd")
const PLACE := Color("#88d7d2")
const OBJECT := Color("#efc47e")

static func catalogue(game, thread: Dictionary, key := "", objective := "") -> Dictionary:
	var terms := {}
	for chapter in game.content.chapters:
		for venue in chapter.venues:
			var tip := "%s. Open %s." % [venue.type, game.Week.hours(venue.id)]
			terms[venue.name] = [PLACE,tip]
			var boss: String = venue.get("champion",{}).get("name","")
			if not boss.is_empty(): terms[boss] = [Speech.colour(boss),"House champion at "+str(venue.name)+"."]
			var staff: Dictionary = game.staff.roster.get(venue.id,{})
			if staff.has("bar"):
				terms[staff.bar] = [Speech.colour(staff.bar),"Tends the bar at "+str(venue.name)+"."]
				terms[staff.server] = [Speech.colour(staff.server),"Waits tables at "+str(venue.name)+"."]
			terms[str(venue.name).trim_prefix("The ")] = [PLACE,tip]
	for id in game.Week.QUAY_ADDRESSES:
		terms[game.Week.QUAY_ADDRESSES[id]] = [PLACE,"Open "+game.Week.hours(id)+"."]
	for site in Visits.sites.values():
		var days := PackedStringArray()
		for day in site.days: days.append(game.Week.DAYS[day])
		terms[site.name] = [PLACE,"Open "+", ".join(days)+"."]
		if site.id == "ward":
			terms["Ward Seven"] = [PLACE,"Visiting ward at the Harbour Infirmary. Open "+", ".join(days)+"."]
	for guest in game.visitors.catalog:
		terms[guest.name] = [Speech.colour(guest.name),guest.job]
	for actor in Speech.cast:
		if not terms.has(actor): terms[actor] = [Speech.colour(actor),"Named in this entry: "+Speech.display_name(actor)]
	for actor in game.private_games.prizes:
		terms[game.private_games.prizes[actor]] = [OBJECT,"Personal keepsake from "+str(actor)+"."]
	for item in game.loot.catalog:
		terms[item.name] = [game.loot.COLOURS[item.tier],game.loot.tooltip(item)]
	if thread.has("witness"):
		var arc: Dictionary = game.statements.cases[thread.witness]
		terms[arc.exhibit] = [OBJECT,game.statements.exhibit_use(game,thread.witness)]
		if game.statements.record(game,thread.witness).get("commission","") == "delivered":
			terms["signed receipt"] = terms[arc.exhibit]
	if not objective.is_empty():
		var objects: Array = []
		match key:
			"night_mail": objects = ["Mae’s cutting","the cutting"]
			"mercy_ann": objects = ["the rubbing","blue twine","paybook"]
			"railway_pass": objects = ["square-punched pass","square-punched passes"]
			"sail_loft": objects = ["May’s brass No. 12"]
			"band_receipts": objects = ["band receipts","receipts"]
			"tesla": objects = ["receiving strip"]
			"press": objects = ["1891 exercise book","bell verse"]
			"ward": objects = ["duplicate score slips","spare sports slips"]
			"reading": objects = ["chalk tally","chalk scores"]
			"hotel": objects = ["sealed note"]
			"cinema": objects = ["score ledger","league ledger"]
			"whaling": objects = ["chair inventory"]
			"asylum": objects = ["the stubs","the Asylum’s half of the ticket","signed ticket","gallery card"]
			"blue_note": objects = ["trumpet case","letter of introduction","Leon’s reference"]
		for item: String in objects: terms[item] = [OBJECT,objective]
	terms["pegging board"] = [OBJECT,"The players move pegs along the board to keep a running score."]
	for variant in game.Evenings.LESSONS:
		terms[variant+" Cassino"] = [OBJECT,game.Evenings.LESSONS[variant][1]]
	return terms

static func append(parent: Control, prose: String, catalogue_items: Dictionary, hints: Dictionary) -> void:
	var rich := RichTextLabel.new()
	rich.fit_content = true
	rich.scroll_active = false
	rich.mouse_filter = Control.MOUSE_FILTER_PASS
	rich.accessibility_name = prose
	rich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rich.add_theme_font_override("normal_font",preload("res://assets/art/CassinoPixel.ttf"))
	rich.add_theme_font_size_override("normal_font_size",FrontSettings.reading_size(16))
	parent.add_child(rich)
	var hits := []
	for term: String in catalogue_items:
		if term.is_empty(): continue
		var start := prose.findn(term)
		while start >= 0:
			var end := start + term.length()
			if (start == 0 or not prose.substr(start-1,1).is_valid_identifier()) and (end == prose.length() or not prose.substr(end,1).is_valid_identifier()):
				hits.append([start,end,term])
			start = prose.findn(term,end)
	hits.sort_custom(func(a,b): return a[0]<b[0] if a[0]!=b[0] else a[1]>b[1])
	var cursor := 0
	for hit in hits:
		if hit[0] < cursor: continue
		ItemNames.append(rich,prose.substr(cursor,hit[0]-cursor))
		var term: String = hit[2]
		var tip: String = catalogue_items[term][1]
		rich.push_hint(tip)
		rich.push_color(catalogue_items[term][0])
		ItemNames.append(rich,prose.substr(hit[0],hit[1]-hit[0]))
		rich.pop()
		rich.pop()
		hints[term] = tip
		cursor = hit[1]
	ItemNames.append(rich,prose.substr(cursor))
