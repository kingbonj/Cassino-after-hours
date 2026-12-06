extends RefCounted

const PERSONAL_NAMES = {"The purser": "Arthur Beck", "Tram schoolgirl": "Winnie Hale", "Palace clerk": "Edith Moss", "Gallery porter": "Albert Shaw", "The conductor": "Walter Reed", "Keeper": "Jonah Ward", "Cellar cashier": "Rose Ellis", "Asylum cornet player": "Frank Mercer"}
const NPC_AUTHORING = preload("res://data/npc_authoring.json")

static func display_name(actor: String) -> String:
	var identity := actor_key(actor)
	return NPC_AUTHORING.data.get(identity,{}).get("display_name",PERSONAL_NAMES.get(identity,actor))

static func actor_key(actor: String) -> String:
	if NPC_AUTHORING.data.has(actor): return actor
	var role: Variant = PERSONAL_NAMES.find_key(actor)
	if role != null: return role
	for identity: String in NPC_AUTHORING.data:
		if NPC_AUTHORING.data[identity].get("display_name","") == actor: return identity
	return actor

static func npc_stat(actor: String, field: String, fallback: float) -> float:
	return float(NPC_AUTHORING.data.get(actor_key(actor),{}).get(field,fallback))

# At display boundaries a whole NPC label keeps its save identity. Embedded
# prose keeps its authored spelling, so names that are also words stay intact.
static func display_label(copy: String) -> String:
	if NPC_AUTHORING.data.is_empty(): return copy
	var divider := copy.find(" · ")
	var first := copy.left(divider) if divider >= 0 else copy
	var suffix := copy.substr(divider) if divider >= 0 else ""
	for prefix: String in ["Talk to ","Speak to ","About ","From ","Challenge "]:
		if first.begins_with(prefix):
			var actor := first.trim_prefix(prefix)
			var caption := name_if_authored(actor)
			if caption != actor: return prefix+caption+suffix
	return name_if_authored(first)+suffix

static func name_if_authored(copy: String) -> String:
	if NPC_AUTHORING.data.has(copy): return display_name(copy)
	for identity: String in NPC_AUTHORING.data:
		if copy == PERSONAL_NAMES.get(identity,identity): return display_name(identity)
	return copy

static var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/speech_colors.json"))
# Curly apostrophes and contractions inside a line are not closing quotation marks.
static var quotes := RegEx.create_from_string("“[^”\\n]+”|‘[^‘\\n]*?[.!?,…]’(?![\\p{L}\\p{N}])|‘(?:’(?=[\\p{L}\\p{N}])|[^’\\n])+’(?![\\p{L}\\p{N}])|\"[^\"\\n]+\"|(?<![\\p{L}\\p{N}])'(?:'(?=[\\p{L}\\p{N}])|[^'\\n])+'(?![\\p{L}\\p{N}])")
static var aliases := {}
static var public_names := {}
static var before_quote: RegEx
static var after_quote: RegEx
static var action_before: RegEx
static var written := RegEx.create_from_string("(?i)\\b(?:writes?|written|pencilled|stamped|reads?|printed|marked|labelled|headed|the word|the words)\\s*$")

static func prepare_names() -> void:
	if before_quote: return
	var first_names := {}
	for actor: String in cast:
		aliases[actor]=actor
		var first := actor.get_slice(" ",0)
		first_names[first]=actor if not first_names.has(first) else ""
	for first: String in first_names:
		if first_names[first]!="" and first!="The": aliases[first]=first_names[first]
	aliases["You"]="You"
	aliases["Bell"]="Osric Bell"
	aliases["Jeanette"]="Jeanette Voerman"
	aliases["Therese"]="Therese Voerman"
	for actor: String in cast:
		public_names[display_name(actor)] = actor
	for actor: String in PERSONAL_NAMES:
		if cast.has(actor): public_names[PERSONAL_NAMES[actor]] = actor
	var names: Array=aliases.keys()
	names.sort_custom(func(a:String,b:String): return a.length()>b.length())
	var name := "("+"|".join(names).replace(".","\\.")+")"
	var verb := "(?:(?:say|ask|whisper|murmur|call|tell|shout|add|mutter|answer|warn|insist)s?|reply|replies)"
	action_before=RegEx.create_from_string("(?:^|[.!?]\\s+)"+name+"\\s+(?:holds|puts|lays|folds|slides|raises|leans|draws|shows|waits|turns|sets|taps|counts|hands|looks|takes|shakes|nods|points)\\b[^.!?\\n]*[.!?,:]\\s*$")
	before_quote=RegEx.create_from_string("\\b"+name+"\\s+"+verb+"[,.: ]*?$")
	after_quote=RegEx.create_from_string("^[, ]*(?:"+name+"\\s+"+verb+"\\b|"+verb+"\\s+"+name+"\\b)")

static func colour(actor: String, game = null) -> Color:
	if actor == "You" and game != null: return player_colour(game)
	return Color(cast.get(colour_key(actor),{}).get("accent","#f4b977"))

static func player_colour(game) -> Color:
	if game.is_classic() and game.state.has("quick_player"):
		return FrontSettings.accent_colour(game.state.quick_player.get("accent",0))
	if not game.persona_id().is_empty(): return colour(game.persona_name())
	return FrontSettings.accent_colour(game.profile.get("accent",0))

static func colour_key(actor: String) -> String:
	if cast.has(actor): return actor
	prepare_names()
	return public_names.get(actor,aliases.get(actor,actor))

# A heading or a nameplate can use an authored alias or carry a short label.
static func label_colour(copy: String, fallback: Color, game = null) -> Color:
	var name := copy.get_slice(" · ",0).strip_edges()
	for prefix in ["Talk to ","Speak to ","About ","From ","Challenge "]:
		name = name.trim_prefix(prefix)
	if name == "You" and game != null: return player_colour(game)
	if not cast.has(colour_key(name)): return fallback
	return colour(name,game)

static func tint_name_button(button: Button, game = null) -> void:
	var base := button.get_theme_color("font_color")
	var accent := label_colour(button.text,base,game)
	if accent == base: return
	for style in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		button.add_theme_color_override(style,accent)

# A source can supply a name per quotation when the voices change. An empty
# entry marks quoted writing. Without a speaker or a speech tag, keep the ink.
static func ranges(copy: String, actor := "", direct := false, voices := []) -> Array:
	var found := []
	var hits := quotes.search_all(copy)
	if hits.is_empty():
		if direct and (cast.has(colour_key(actor)) or actor=="You"): found.append([0,copy.length(),actor])
		return found
	prepare_names()
	for i in hits.size():
		var hit: RegExMatch=hits[i]
		var who: String=actor
		var start:=hit.get_start()
		var end:=hit.get_end()
		if i<voices.size():
			who=voices[i]
		else:
			var previous_end: int = hits[i-1].get_end() if i>0 else 0
			var prior:=copy.substr(previous_end,start-previous_end)
			var following:=copy.substr(end,(hits[i+1].get_start() if i+1<hits.size() else copy.length())-end)
			if written.search(prior): continue
			var tag:=before_quote.search(prior)
			if tag: who=aliases[tag.get_string(1)]
			else:
				tag=after_quote.search(following) if i+1==hits.size() or before_quote.search(following)==null else null
				if tag: who=aliases[tag.get_string(1) if tag.get_string(1)!="" else tag.get_string(2)]
				elif who=="":
					tag=action_before.search(prior)
					if tag: who=aliases[tag.get_string(1)]
		if cast.has(colour_key(who)) or who=="You":
			found.append([start,end,who])
	return found
