extends RefCounted

const Week = preload("res://scripts/harbour_week.gd")
const Rules = preload("res://scripts/rules.gd")
const FIELD_NOTES := {
	"whaling":"The inventory calls it the relief hand’s chair. No name has been rubbed out. The crew meant it to pass on.",
	"wire":"Julian stops the reel as a striped cuff reaches across the cloth. The player slides the ten of diamonds onto her pile. The home players wear plain cuffs.",
	"light":"Through the doorway, the tender’s lamp disappears against the bright square of the mess window.",
	"tesla":"The receiving strip carries six separate pinpricks. The final one sits beneath a jammed brass finger.",
	"press":"Inside an 1891 exercise book, E.M. has written the bell verse. A school prize label dates the page.",
	"ward":"The hotel desk saves the duplicate score slips from the steamer parcels. A whole bundle fits in one hand.",
	"reading":"Above the cutting bench, chalk scores run all the way to the roof brace. The players signed in nicknames.",
	"hotel":"May puts the sealed note inside her coat. The crew pass a cap without asking for the qualifier’s room number.",
	"cinema":"The league ledger records a draw. Beneath the two scores are two signatures for equal halves of the gate."
}

static var sites: Dictionary = load_sites()

static func load_sites() -> Dictionary:
	var result: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour_visits.json"))
	for s in result.values(): s.days=PackedInt32Array(s.days)
	return result
const ADDRESSES := {"tesla":"tesla","lovecraft":"press"}

static func ledger(game) -> Dictionary:
	return game.apartment().get_or_add("harbour_visits",{})

const SERVICES := {"whaling":"Crew book · Thursday game","light":"Watch log · Sunday game","ward":"Ask after bed seven","reading":"Consult the league ledger","hotel":"Ask about your next venue","press":"Read the annotated galley","tesla":"Inspect the counter","cinema":"Watch the harbour reel","wire":"Listen at the monitor"}

static func keepsake_tip(game,id: String) -> String:
	var site_data := site(game,id)
	var directions := "At %s, choose “%s” while %s is on duty." % [site_data.name,SERVICES[id],site_data.actor]
	if not host_present(game,id): directions += " " + host_absence(game,id)
	return str(site_data.item) + "\n" + directions

static func record(game, id: String) -> Dictionary:
	return ledger(game).get(id,{})

# A playable local may return here on their own career. Their colleague takes the shift.
const RELIEF := {"ward":"Bess Snow","hotel":"Jean Clare","reading":"Edna Spur","light":"Min Shaw"}

static func host(game,id: String) -> String:
	var actor: String=sites[id].actor
	if game.persona_id()!="" and game.persona_name()==actor: return RELIEF.get(id,actor)
	return actor

static func site(game,id: String) -> Dictionary:
	var name:=host(game,id)
	if name==sites[id].actor: return sites[id]
	var setting: Dictionary=sites[id].duplicate()
	setting.actor=name
	return setting

# A field note, gift, fee and relationship change belong to the same checkpoint.
static func write(game,id: String,changes: Dictionary,fee:=0,goodwill:=false) -> bool:
	var logbook:=ledger(game)
	var existed:=logbook.has(id)
	var original:=record(game,id)
	var next:=original.duplicate()
	next.merge(changes,true)
	logbook[id]=next
	var wallet: Dictionary=game.progress(game.state.color)
	wallet.credits+=fee
	var person: Dictionary=game.circuit_person(host(game,id)) if goodwill else {}
	if goodwill: person.trust+=1
	var stage_completed: bool = changes.get("stage",0) in [2,3]
	var actor := host(game,id)
	var prior_relationship: Dictionary = game.apartment().get("relationships",{}).get(actor,{}).duplicate(true)
	if stage_completed: game.award_relationship_stage(actor)
	var new_shed: bool = id == "whaling" and changes.get("stage",0) == 2 and game.Ninth.start_shed_window(game)
	if game.save()==OK: return true
	if new_shed: game.Ninth.record(game).erase("cutting_shed")
	if stage_completed:
		var relationships: Dictionary = game.apartment().relationships
		if prior_relationship.is_empty(): relationships.erase(actor)
		else: relationships[actor] = prior_relationship
	if existed: logbook[id]=original
	else: logbook.erase(id)
	wallet.credits-=fee
	if goodwill: person.trust-=1
	game.capture_snapshot()
	return false

static func discovered(game, id: String) -> bool:
	if not sites.has(id) or game.state.is_empty() or game.is_classic() or game.state.get("practice",false): return false
	if not record(game,id).is_empty() or dispensary_open(game,id): return true
	if not game.persona_id().is_empty() and game.persona_name() == sites[id].actor: return true
	if id == "ward" and game.apartment().mail.has("night_dispensary"): return true
	for source: String in ledger(game):
		if sites.has(source) and sites[source].target == id and record(game,source).has("stage"): return true
	if id in ADDRESSES.values():
		var guest: String = ADDRESSES.find_key(id)
		var history: Dictionary = game.guests.book(game)
		return history.introduced.has(guest) or history.topics.has(guest) or history.wins.has(guest)
	return false

static func meet(game, guest: String) -> bool:
	if not ADDRESSES.has(guest): return false
	var id: String = ADDRESSES[guest]
	var entry: Dictionary = ledger(game).get_or_add(id,{})
	if entry.has("address"): return false
	entry.address = true
	game.apartment().mail["address_"+id] = [sites[id].name+" · Visiting card",sites[id].actor+" has left an address and visiting hours. Find it on the World Map. Open "+hours(id)+"."]
	return true

static func closure(game, id: String) -> String:
	return Week.closed_days(sites[id].days, game.apartment().night)

static func open(game, id: String) -> bool:
	return discovered(game,id) and Week.weekday(game.apartment().night) in sites[id].days

static func host_present(game, id: String) -> bool:
	return open(game,id) and game.at_night_post(host(game,id),"town_"+id)

static func host_busy(game, id: String) -> String:
	return game.NightRoster.busy(game,host(game,id),"town_"+id) if host_present(game,id) else ""

static func host_absence(game, id: String) -> String:
	var actor := host(game,id)
	if game.circuit_file().people.get(actor,{}).get("status","alive") != "alive":
		return "There is no visiting date listed for %s." % actor
	var day: String = game.NightRoster.next_chat_day(game,actor,"town_"+id)
	var line := "%s is away this evening." % actor
	if not day.is_empty(): line += " The next regular visiting evening is %s." % day
	return line

static func dispensary_open(game, id: String) -> bool:
	return id == "ward" and game.Asylum.uses_blood_supply(game)

static func can_visit(game, id: String) -> bool:
	return open(game,id) or dispensary_open(game,id)

static func hours(id: String) -> String:
	var days := PackedStringArray()
	for d in sites[id].days: days.append(Week.DAYS[int(d)].left(3))
	return "Daily" if days.size()==7 else ", ".join(days)

static func art(id: String) -> String:
	return "res://assets/art/harbour_visits/"+id+".webp"

static func thumbnail(id: String) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas=load("res://assets/art/harbour_visits/directory.webp")
	var index: int=sites.keys().find(id)
	tile.region=Rect2((index%3)*456,floori(index/3.0)*204,456,204)
	tile.filter_clip=true
	return tile

static func music(id: String) -> String:
	return "town/" + id

# Each small address has its own exterior and the camera follows its approach.
const APPROACH_MOVES := {
	"whaling":Vector2(.13,-.07), "wire":Vector2(.24,.02), "light":Vector2(.15,-.015),
	"tesla":Vector2(-.19,.045), "press":Vector2(.035,-.20), "ward":Vector2(-.12,-.08),
	"reading":Vector2(.09,-.12), "hotel":Vector2(.14,.04), "cinema":Vector2(-.09,-.11)
}

static func route(id: String) -> Dictionary:
	var s: Dictionary = sites[id]
	return {"key":"town_"+id,"site":s.street,"transport":s.mode,"name":s.name,
		"approach":"res://assets/art/journeys/town_"+id+"_hd.png","camera":APPROACH_MOVES[id],
		"interior":art(id),"music":music(id),"passage":[s.approach,s.homeward]}

static func start(game, id: String) -> bool:
	if not host_present(game,id) or game.Social.refuses(game,host(game,id)) or record(game,id).has("stage"): return false
	return write(game,id,{"stage":1,"request":"accepted"})

static func refuse(game, id: String) -> bool:
	if not host_present(game,id) or record(game,id).has("stage") or record(game,id).get("request","") == "declined":
		return false
	return write(game,id,{"request":"declined"})

static func refusal(id: String) -> String:
	match id:
		"whaling": return "Fair enough. I’ll leave the chair where it is. Tell me if you want to look later."
		"ward": return "That’s all right. You can still come and play with us on visiting nights."
		"reading": return "I’ll keep the book on the desk for now. You can come back if you reconsider."
	return "Very well. If you change your mind, ask me next time you’re here."

static func field_available(game, id: String, at: String) -> bool:
	if not sites.has(id) or sites[id].target != at or not open(game,at) or record(game,id).get("stage",0) != 1: return false
	if not request_hold(game,id).is_empty(): return false
	return id not in ["hotel","wire"] or host_present(game,at)

static func collect(game, id: String, at: String) -> bool:
	if not field_available(game,id,at): return false
	return write(game,id,{"stage":2})

static func settle(game, id: String, choice: int) -> bool:
	if not host_present(game,id) or game.Social.refuses(game,host(game,id)) or choice not in [0,1] or record(game,id).get("stage",0)!=2: return false
	return write(game,id,{"stage":3,"choice":choice,"keepsake":sites[id].item},0,true)

static func request_hold(game,id: String) -> String:
	var actor := host(game,id)
	if not game.patron_available(actor): return host_absence(game,id) + " The request is on hold."
	if game.Social.refuses(game,actor): return "%s has put the request on hold." % actor
	return ""

static func objective(game,id: String) -> String:
	var s: Dictionary = site(game,id)
	var stage: int = record(game,id).get("stage",0)
	if stage in [1,2]:
		var hold := request_hold(game,id)
		if not hold.is_empty(): return hold
	match stage:
		1: return s.errand+" Open "+hours(s.target)+"."
		2:
			if not host_present(game,id): return host_absence(game,id)+" Bring what you found to "+s.name+" on their next shift."
			return "Return to "+s.actor+" at "+s.name+" with what you found. Open "+hours(id)+"."
		3: return str(s.outcomes[int(record(game,id).choice)])+" Keepsake · "+s.item
	return ""

static func directions(game,id: String) -> String:
	var s: Dictionary = site(game,id)
	var stage := int(record(game,id).get("stage",0))
	if stage == -1: return "You withdrew from this request."
	if stage == 0: return ""
	var notes := PackedStringArray(["First conversation · “"+str(s.opening)+"”"])
	if stage >= 2: notes.append("At "+str(sites[s.target].name)+" · "+str(FIELD_NOTES[id]))
	if stage < 3:
		var hold := request_hold(game,id)
		if not hold.is_empty():
			notes.append(hold)
			return "\n".join(notes)
	match stage:
		1:
			notes.append(objective(game,id))
			notes.append("World Map → %s. Choose Follow a lead, then %s." % [sites[s.target].name,s.field])
			if id in ["hotel","wire"] and open(game,s.target) and not host_present(game,s.target):
				notes.append(host_absence(game,s.target))
		2:
			notes.append("World Map → %s → Speak to %s. Open %s." % [s.name,s.actor,hours(id)])
			if open(game,id) and not host_present(game,id): notes.append(host_absence(game,id))
		3:
			notes.append("Your decision · "+str(s.choices[int(record(game,id).choice)]))
			notes.append(objective(game,id))
	return "\n".join(notes)


static func week(game) -> int:
	return floori((game.apartment().night-1)/7.0)

# Neighbours use ordinary Cassino. They set one four-card scoring problem per week.
static func hand(game, id: String) -> Dictionary:
	var salt: int = sites.keys().find(id) + week(game)
	var rank := 5 + posmod(salt,6)
	var low := 1 + posmod(week(game)*3+salt,rank-1)
	var values: Array
	match posmod(salt,5):
		0: values=[low,rank-low,rank,rank+1]
		1: values=[1,2,rank-3,rank+1]
		2: values=[low,rank-low,1,rank-1]
		3: values=[rank,rank,rank-1,rank+1]
		_: values=[rank-2,2,rank+1,rank+2]
	var table := []
	for i in 4:
		table.append({"id":Rules.SUITS[i]+str(values[i]),"rank":values[i],"suit":Rules.SUITS[i]})
	table = table.slice(posmod(salt,4))+table.slice(0,posmod(salt,4))
	var played_suit: String=Rules.SUITS.filter(func(suit): return not table.any(func(card): return card.id==suit+str(rank)))[0]
	return {"played":{"id":played_suit+str(rank),"rank":rank,"suit":played_suit},"table":table}

static func capture_count(deal: Dictionary, mask: int) -> int:
	var cards := []
	for i in deal.table.size():
		if mask & (1<<i): cards.append(deal.table[i])
	return cards.size() if Rules.capture(deal.played,cards) else 0

static func weekly_available(game,id: String) -> bool:
	return host_present(game,id) and record(game,id).get("stage",0)==3 and record(game,id).get("paid_week",-1)!=week(game) and not game.fatigued()

static func score(game,id: String, mask: int) -> int:
	if not weekly_available(game,id) or mask<0 or mask>15: return 0
	var deal := hand(game,id)
	var count:=capture_count(deal,mask)
	if count==0: return 0
	for other in range(1,16):
		if capture_count(deal,other)>count: return 0
	var fee: int = game.credit_reward(2)
	return fee if write(game,id,{"paid_week":week(game)},fee) else -1

const TABLES := {
	"whaling":{"name":"May Salter","trait":"collector","personality":"Counts what goes into each pile.","dialogue":["Pull your chair nearer the stove.","No pennies on this one. Your cut.","Another for the crew book."]},
	"light":{"name":"Silas Wick","trait":"builder","personality":"Builds before the relief bell.","dialogue":["Put your cards where the lamp can reach them.","The next watch can wait a hand.","I kept the matching card."]},
	"ward":{"name":"Juno Maddox","trait":"collector","personality":"Keeps the captured cards in sight so the patients can check the count.","dialogue":["Turn the cards towards the beds, would you?","Hear that pencil? They’ve marked the sweep already.","Leave the last pile out a moment. They want to count it."]}
}
const SCOREBOOKS := {"whaling":"crew book","light":"watch log","ward":"ward scorebook"}

static func opponent(game,id: String) -> Dictionary:
	var player: Dictionary=TABLES[id].duplicate()
	player.name=host(game,id)
	return player

static func table_available(game,id: String) -> bool:
	if not TABLES.has(id) or not host_present(game,id) or game.Social.refuses(game,host(game,id)): return false
	if game.fatigued() or not game.story_available() or game.revisit_level or game.state.has("victory_reward") or game.state.has("film_resume"): return false
	if id=="ward": return true
	return record(game,id).get("stage",0)==3 and Week.weekday(game.apartment().night)==(3 if id=="whaling" else 6)

static func sit(game,id: String) -> bool:
	if not table_available(game,id): return false
	var paused: Dictionary = game.state
	game.state={"color":paused.color,"level":paused.level,"dealer":1,"sweep_scoring":true,"varied_route":paused.get("varied_route",false),"route_prefix":paused.get("route_prefix",0),"visitor_duel":{"town":id,"from_home":true,"stake":0,"paused":paused}}
	game.start_table()
	if game.save()==OK: return true
	game.state=paused
	game.capture_snapshot()
	return false

static func finish_table(game) -> void:
	var duel: Dictionary=game.state.visitor_duel
	var mine: int=game.state.players[0].points
	var theirs: int=game.state.players[1].points
	game.state.result="guest_win" if mine>theirs else "guest_draw" if mine==theirs else "guest_loss"
	duel.outcome="%s %d, %s %d. Signed in the %s." % [game.persona_name(),mine,host(game,duel.town),theirs,SCOREBOOKS[duel.town]]
	var rec: Dictionary = ledger(game).get_or_add(duel.town,{})
	rec.last_hand=duel.outcome
	rec.games=int(rec.get("games",0))+1
	if duel.town!="ward" and mine>theirs and rec.get("win_week",-1)!=week(game):
		rec.win_week=week(game)
		var prize: int=game.credit_reward(4)
		game.progress(game.state.color).credits+=prize
		duel.outcome+=" This week’s purse is yours · %d credits." % prize
