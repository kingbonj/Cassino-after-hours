class_name VenueStories
extends RefCounted

const QUESTS = {
	"sweep": "Sweep the table",
	"build": "Create a build",
	"haul": "Take at least three table cards in one capture",
	"streak": "Reach a three-capture streak",
	"switch": "Switch between a face card and a numeral on consecutive captures",
	"treasure": "Capture Big Cassino or Little Cassino",
	"variety": "Include at least three suits in one capture",
	"own_build": "Capture a build you made",
}

const TABLE_OPENINGS := {
	"cellar": "A saucer goes round for the pianist. The man at the till puts a shirt button in and Nell gives him change as solemnly as if it were a sovereign.",
	"boiler": "The night fitter warms two pies on the return pipe. His chalked pressure readings end halfway up a brick. The next brick is newer.",
	"billiards": "There is blue chalk in the grain of the banister. Kit sees you rubbing your thumb and hands you his own clean handkerchief.",
	"lock-in": "Outside, a constable tries the brass handle. Mara lifts the pot off the stove before the lid can rattle. The constable goes on.",
	"speakeasy": "Ellis hangs your coat with the lining out. There have been three brown coats through the door tonight and just the one ticket.",
	"jazz": "The trumpet player misses her entry to wave at somebody upstairs. For two bars the double bass has the room to itself.",
	"carriage": "A tea glass ticks against the saucer at each joint in the rail. Vale folds a cancelled ticket under it before he deals.",
	"salon": "The maid turns the silver photograph frames towards the wall for the game. She leaves one facing the room. It shows the staff at the first Salon final, all in their shirtsleeves.",
	"casino": "On the public side of the grille they pay in coin. On the other side the clerk cuts nine little squares of blotting paper and lays one by each pen.",
	"penthouse": "Celeste opens a silver cigarette case. Inside is a tram ticket punched for the street you can see between her shoes, eleven floors down.",
	"vault": "One wheel on the records trolley squeals. The porter knows where every desk is in the dark by the voices that ask him to oil it.",
	"host": "The clerk leaves two glasses and a jug on the sill. As the door closes you can still hear him asking somebody in the passage about the football.",
}

# What the local says while the scorer finds the challenger's name.
const TITLE_RAIL := {
	"cellar": ["Nell", "See that saucer on the kitchen hatch? Beatrice Pike puts the Cellar rent in it penny by penny. Eat on tick if you like; she remembers hunger better than debts. Get past this first table and she’ll wash her hands, sit right here and defend her title. That’ll be Royal Cassino."],
	"boiler": ["Alf Wick", "The stokers rent this floor by the shift. We vote on everything except who gets the title chair. Ambrose Flint earned that the winter the league had to play through the pump alarm. Half of us heard him call his build of nine through two floors of brick. He’ll still tell you about the nine."],
	"billiards": ["Vi Croft", "See the bare patch above the cues? The billiard committee took their plaque down after Connie Reed caught them rolling a ball downhill to settle a bet. She made them level the floor. It’s their club, but it’s Connie’s chalk that signs the title slate."],
	"lock-in": ["Will Lark", "The landlord owns the lock. Mara owns the stewpot, pays my wages and tells me when to turn the key. Last final she made a fellow finish his supper before she’d take his last card. Left him a clean plate and an empty table. Your bowl’s by the hatch."],
	"speakeasy": ["Sylvie Day", "Pearl runs the Lantern from behind that till. Hester Bloom brings the flowers and takes the title chair when the shop shuts. See the carnation in yesterday’s loser’s lapel? Hester bought it herself. He’s come back to watch her play."],
	"jazz": ["Bess Snow", "We put the balcony rent through the band tin. When the landlord comes up short, Lionel Ash shows him the figures on the back of the set list. Watch the drummer when Lionel plays for the title. He counts the space between captures like bars of rest."],
	"carriage": ["Edna Spur", "Railway property ends at the green baize. On this side the staff club holds the lease. Our title holder, Enid Rusk, once stopped the chairman’s supper to give a porter back a miscounted spade. He still sends her a Christmas card. The chairman eats in another carriage."],
	"salon": ["Jean Clare", "The subscribers pay for the velvet. June decides where we put the chairs. Last final she had me move the front row back so a girl on the stairs could see the suits. Three patrons asked for their money back. The girl’s here again tonight."],
	"casino": ["Roy Mott", "The Palace owns every chip on this floor. Marcel Finch is the one cashier they’ll let open a sealed rack. Ask a patron about our champion and you’ll hear what a gentleman he is. Ask a cashier. We’re the ones who stay late while he counts again."],
	"penthouse": ["Elsie March", "The penthouse lease has nine names on it. Try ringing for any of them when the lift sticks. Sylvia Crane gets you home. When she wins a title she lets the kitchen lads ride up for the view. They’ve polished the glass already."],
	"vault": ["Min Shaw", "The trustees have one key to the Counting Room. Dorian Quill has the other. I’ve seen him keep six directors waiting while he found a widow’s penny. Took Big Cassino off me with the very same look. I’d trust him with my wages. You can keep the chair."],
	"host": ["Alma Veil", "The nine subscribers hold the lease together. Only the Host can call a settlement table. When he last took the chair, he let a scorer finish correcting him in front of the whole rail. Then he made her initial the correction. She kept that pencil."]
}

const TABLE_TIPS := {
	"cellar":"Watch what’s left after a capture. A clean cloth or one lonely card suits the house.",
	"boiler":"One card hardly moves the gauge. Two in the same take and you’ll hear the fitters whistle.",
	"billiards":"Count what’s left before you trail. A clean sweep is worth chalking twice round here.",
	"lock-in":"See a single card left by the stewpot? That’s as much to the house’s taste as a sweep.",
	"speakeasy":"I keep a flower for each suit. When the champion takes with a different suit, I change the flower.",
	"jazz":"Listen for the second capture running. That’s where the band comes in.",
	"carriage":"Put a build down and keep an eye on it. The champion likes collecting somebody else’s ticket.",
	"salon":"Watch the suits change between captures. And don’t leave a build out for the house to pinch.",
	"casino":"On this floor we count a queen as twelve. The cashier watches what a court can carry off.",
	"penthouse":"See the build going up? The house likes to ride its own build all the way down.",
	"vault":"Even from the back you can tell when the diamond ten or the little spade changes hands. The clerks lean forward.",
	"host":"Count the house’s captures running. Three on the trot is trouble. So is handing over either Cassino."
}

const CHALLENGER_REPUTATION := {
	"Elias Vane": "The name drawn opposite yours is Elias Vane. The gallery knows his father’s guarantee by heart. The players know Elias for calling a build loud enough for the cheap seats to hear.",
	"Vale": "Vale has signed for the house tonight. The porters bet he can tell you every spade that’s gone. Nobody’s yet collected the other side of that bet.",
	"June": "June has taken the house seat. There’s a queue for the hearing where the dance queue used to be. Half of them came just to watch her change suits."
}

const SIGNED_HEARING := {
	"Vale":"I’ve put my name down for the house and counted the seats twice. Yours is the one by the rail. Bring the pin. When the clerk reads the draw you’ll hear it as well as I do.",
	"June":"Jean sent the ribbon on from the Salon, so you’ll know which chair is yours. I’ve offered to play the house side. Do wear the pin. Even the drummer had to show his.",
	"Elias Vane":"I wrote my own name on the house slip this time. Nobody held the pencil for me. Come to the hearing and bring the pin. I’d like you there when the clerk calls the draw."
}

const FINAL_INVITES := {
	4: "Come round after the last supper sitting. I’ve put two bowls and a fresh pack aside. Knock at the hatch. I can hear that from the stove.",
	8: "The patrons wanted to sell the chair beside me. Jean has tied my red ribbon across it instead. Give her your name when you come up.",
	12: "The settlement book is ready. You have earned the public chair. The name drawn for the house chair will be read at the rail. Bring the pin; the clerk enters both players before the cut."
}

var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stories.json"))
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func chapter_event(venue: String, speakers: Array, scripted := "", eligible := Callable(), returning := {}) -> Dictionary:
	var pool: Array = content.venues[venue].filter(func(event):
		return event.speaker in speakers and (not eligible.is_valid() or eligible.call(event)))
	if not returning.is_empty() and returning.speaker in speakers and (not eligible.is_valid() or eligible.call(returning)):
		pool.append(returning)
	var matching := pool.filter(func(event): return event.id == scripted)
	if matching.is_empty() and (pool.is_empty() or rng.randf() >= .26):
		return {"status": "quiet"}
	var event: Dictionary = (matching[0] if not matching.is_empty() else pool[rng.randi_range(0, pool.size() - 1)]).duplicate()
	event.status = "pending"
	return event

func line(speaker: String, category: String, seen: Dictionary) -> String:
	var pool: Array = content.voices.get(speaker, {}).get(category, [])
	if pool.is_empty():
		return ""
	var key := speaker + ":" + category
	var used: Array = seen.get(key, [])
	var available := pool.filter(func(entry): return not used.has(entry))
	if available.is_empty():
		used = [used.back()]
		available = pool.filter(func(entry): return not used.has(entry))
	var chosen: String = available[rng.randi_range(0, available.size() - 1)]
	used.append(chosen)
	seen[key] = used
	return chosen

func met(quest: String, move: Dictionary, turn: Dictionary) -> bool:
	if quest == "build":
		return move.type == "build"
	if move.type != "capture":
		return false
	var cards := [move.card] + CassinoRules.cards_in(move.items)
	match quest:
		"sweep": return move.remaining.is_empty()
		"haul": return cards.size() >= 4
		"streak": return turn.streak >= 3
		"switch": return turn.previous_rank > 0 and (turn.previous_rank > 10) != (move.card.rank > 10)
		"treasure": return cards.any(func(card): return CassinoRules.scoring_id(card) in ["♦10", "♠2"])
		"own_build": return move.items.any(func(item): return item.get("owner", -1) == 0)
		"variety": return cards.map(func(card): return card.suit).reduce(
			func(suits: Dictionary, suit) -> Dictionary:
				suits[suit] = true
				return suits, {}).size() >= 3
	return false

# The shipyard exhibit, the passenger's photograph and Ruth's possessions each
# have their own witness. Talking to one visitor does not inform the others.
static func palace_exchange(game, actor: String) -> Array:
	if game.venue().id != "casino" or not game.off_duty_contact(actor,"casino"): return []
	var plot: Dictionary = game.Ninth.record(game)
	match actor:
		"Alice Dyer":
			var rescue: String = plot.choices.get("carriage","")
			if rescue not in ["save_alice","save_both"]: return []
			var reply := "A fellow on the train held out a photograph. My face, right down to the nick in my eyebrow. That little lad had both hands round mine. I don’t remember his name."
			if rescue == "save_both": reply += " It’s in my inside pocket. I can show you the nick. I’d sooner you left it with me."
			var question := "What do you remember of the picture on the train?" if game.Ninth.Knowledge.learned(game,"dyer/train_photograph") else "What do you remember of the passenger in your carriage?"
			if game.Ninth.Knowledge.sources(game,"dyer/train_photograph").any(func(account): return account.channel == "letter from the docks"):
				question = "You recognised your coat in the photograph. What else could you make out?"
			return [question,reply,"I keep thinking about the boy in the photograph. Nobody had to tell him whose hand to take."]
		"Ruth Dyer":
			return ["What did you keep from the laundry?","My cutting shears. The big ledger went in the water. Thomas’s little blue coat was hanging above it and I could still reach the peg. I used to turn the cuffs back twice for him.","You know that little blue coat I told you about? I still buy thread when I see it in the right shade. Got a whole drawer of the stuff."]
		"Elias Vane":
			return ["Were you there when they took that picture of the launch?","Look at the white line on the hull. Half our yard would have worked on her for a year. I’ve watched them lay a keel with my father, but I’ve never attended a launching. You’ll have to ask Marcel where the print came from.","I told you I’d never attended a launching. I wish I had. I should like to see my father there with his sleeves rolled up."]
	return []

const SKY_FLOOR := {
	"fixture":["What can I see after the fixture?","Sit in the chair by the cabinet when we’ve counted the last hand. You’ll be level with the telescope. I write the clock time on each sleeve before I put the plate away. Saves me having to trust my memory in the morning."],
	"posted":["Did Tesla’s copy reach you?","Yes. He’s put the receiver time on the left. I’ll use that column when I compare his figures with my exposure book. His receiver wasn’t pointed at the sky. A matching time would still leave us with two quite different observations."],
	"carried":["I brought the roll from Tesla’s workshop.","Let me unroll it on the baize. There’s his time mark, just before the score. I’ll take that down in my book. Roll it up the same way, please. It’s yours to keep."],
	"reported":["Tesla kept the roll. Can I tell you what I saw?","Go on. I’ll put your name beside the time you remember. When I have his figures I can check the two. Leave the page open for me, would you?"],
	"verbal":["I kept the roll. May I tell you what it printed?","Go on. I’ll put your name beside the time you remember. You can leave the paper in your pocket."],
	"arrival":["Have you checked the copy against what I told you?","Yes, it came in the post. I’ve put Tesla’s time beside the one you gave me. You can see which came off the machine and which I wrote down from our conversation."]
}

static func sky_topics(game) -> Array:
	if game.venue().id != "penthouse" or not game.off_duty_contact("Sylvia Crane","penthouse"): return []
	var plot: Dictionary = game.Ninth.record(game)
	var asked: Dictionary = plot.get("sky_floor",{})
	if plot.choices.has("penthouse"):
		if game.Ninth.sylvia_comparison(game) == "reported" and game.Ninth.sylvia_has_copy(game) and not asked.has("arrival"): return ["arrival"]
		return []
	var topics := []
	if not asked.has("fixture"): topics.append("fixture")
	if not game.Ninth.Knowledge.learned(game,"town/future_signal"): return topics
	var origins: Array = game.Ninth.Knowledge.sources(game,"town/future_signal","Sylvia Crane")
	var posted := origins.any(func(row): return row.channel == "private copy")
	var previous: String = game.Ninth.sylvia_comparison(game)
	if not previous.is_empty():
		if previous == "reported" and posted and not asked.has("arrival"): topics.append("arrival")
	elif posted: topics.append("posted")
	elif plot.get("town",{}).get("tesla",-1) == 0: topics.append_array(["carried","verbal"])
	else: topics.append("reported")
	return topics

static func discuss_sky(game, id: String) -> bool:
	if id not in sky_topics(game): return false
	record_sky_comparison(game,"reported" if id == "verbal" else id)
	return true

static func record_sky_comparison(game, id: String) -> void:
	var asked: Dictionary = game.Ninth.record(game).get_or_add("sky_floor",{})
	if id in ["fixture","arrival"]:
		if id == "arrival": asked.receiver = "reported"
		asked[id] = true
		asked[id+"_night"] = game.apartment().night
	else:
		asked.receiver = id
		asked.receiver_night = game.apartment().night
		if id in ["carried","reported"]:
			game.Ninth.Knowledge.receive(game,"town/future_signal","Nikola Tesla","inspected receiver roll" if id == "carried" else "player’s workshop account","Sylvia Crane","firsthand" if id == "carried" else "reported","player")
