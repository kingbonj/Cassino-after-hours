extends RefCounted

const INVITATION_INTERVAL := 7
const HOUSE_INVITATIONS := {
	"Nell":{"community":"harbour","site":"cellar","line":"I can clear the small table. I’d like one deal where I don’t have to call the score for anybody but us."},
	"Beatrice Pike":{"community":"harbour","site":"cellar","line":"The kitchen can spare me before supper. I’ll take the chair opposite you, if you fancy a deal without a gallery."},
	"Connie Reed":{"community":"railway","site":"billiards","line":"I’ve finished marking the billiards. Want to see what happens when I keep score for myself for once? One deal, now."},
	"Vera Lark":{"community":"harbour","site":"town_hotel","line":"The porter’s got the desk bell. I’ll clear the breakfast table for a deal. I want to see which card you hold back when there’s nobody to impress."},
}

var prizes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/private_prizes.json"))

func calls(game) -> Dictionary:
	return game.apartment().get("private_calls", {})

func actor_id(game, who: String) -> String:
	return game.backstories.ids.get(who, {"Alice Dyer":"alice_dyer","Ruth Dyer":"ruth_dyer","Palace clerk":"palace_clerk"}.get(who, ""))

func social(game, who: String) -> bool:
	if not game.Household.confidence_breach(game,who).is_empty(): return false
	return calls(game).get(who,"") != "abandoned" and not game.Household.distant(game,who) and prizes.has(who) and not game.state.get("visitor_duel", {}).has("challenge") and not game.is_classic() and not game.state.get("practice", false) and special_guest(game, who) == "" and (game.persona_id().is_empty() or who != game.persona_name())

func can_ask(game, who: String) -> bool:
	return who not in ["","You","Street","The night ledger"] and game.story_available() and not game.state.get("practice",false) and not game.playing_as(who)

func admitted(game, who: String) -> bool:
	if not social(game, who): return false
	return willing_at_table(game,who)

func willing_at_table(game, who: String) -> bool:
	if game.Household.distant(game,who) or not game.Household.confidence_breach(game,who).is_empty() or game.Social.refuses(game,who): return false
	var id := actor_id(game, who)
	var file: Dictionary = game.circuit_file()
	var person: Dictionary = file.people.get(who, {})
	if person.get("status", "alive") != "alive": return false
	if game.disliked(who,id):
		var wallet: Dictionary = game.progress(game.state.color)
		var affinity: int = wallet.get("rivals",{}).get(who,{}).get("affinity",0)
		var regard: int = wallet.visitors.bonds.get(id,{}).get("regard",0)
		# Losing a public title costs a sweeper one point of competitive affinity.
		# A close friend can still want a rematch after that ordinary loss.
		if game.relationship_value(who) < 7 or affinity != -1 or regard < 0: return false
	if id != "" and file.get("relief_shift", "") == id and game.inquiry().get("12") != "witness": return false
	if id == "mara" and (file.get("kitchen_promise") == "broken" or game.Ninth.mara_withholds_backing(game)): return false
	if person.get("suspicion", 0) > person.get("trust", 0) + 1: return false
	if game.statements.record(game, id).get("ending", "") == "exposed": return false
	var bond: String = game.Following.Supporters.record(game, who).get("bond", "")
	if bond in ["private", "hurt", "missed", "retired"]: return false
	return true

func friendly(game, who: String) -> bool:
	if not admitted(game, who): return false
	return familiar(game,who)

func familiar(game, who: String) -> bool:
	var id := actor_id(game, who)
	var wallet: Dictionary = game.progress(game.state.color)
	var person: Dictionary = game.circuit_file().people.get(who, {})
	var regard: int = wallet.visitors.get("bonds", {}).get(id, {}).get("regard", 0)
	var affinity: int = wallet.get("rivals", {}).get(who, {}).get("affinity", 0)
	if game.relationship_value(who) >= 6 or regard > 0 or affinity > 0 or person.get("trust", 0) > person.get("suspicion", 0): return true
	if game.Company.book(game).friends.has(id) or game.statements.record(game, id).get("ending") == "backed": return true
	var bond: String = game.Following.Supporters.record(game, who).get("bond", "")
	if bond in ["friendly","friend","romance","invited","awaiting","coming","watched","parcel","club","member","cordial"]: return true
	if game.apartment().get("service_friends", {}).has(who): return true
	var accounts: Dictionary = game.circuit_file().get("service_accounts", {})
	for site in accounts:
		var crew: Dictionary = game.staff.roster.get(site,{})
		if crew.get("bar") == who or (accounts[site] == "signed" and crew.get("server") == who): return true
	return calls(game).get(who, "") == "invited"

func special_guest(game, who: String) -> String:
	for id in game.guests.cast:
		if game.guests.cast[id].name == who: return id
	return ""

func address(game, who: String) -> String:
	return game.apartment().get("private_addresses",{}).get(who,"")

func directions(game, who: String) -> String:
	var site := address(game,who)
	if site == "@home": return "Ask again when %s visits your apartment." % who
	if site.begins_with("town_"):
		return "World Map → %s. Speak to %s there." % [game.Town.sites[site.trim_prefix("town_")].name,who]
	for chapter in game.content.chapters:
		for venue in chapter.venues:
			if venue.id == site:
				return "World Map → %s. Approach %s from the venue floor." % [venue.name,game.Evenings.ENTRANCE]
	return "Ask %s for the game the next time you speak in person." % who

func exhausted(game, who: String) -> bool:
	var home: Dictionary = game.apartment()
	var attempt: Dictionary = home.get("private_challenge_attempts",{}).get(who,{})
	if attempt.get("night",-1) != home.night: return false
	return not (attempt.get("waiting",false) and calls(game).get(who) == "invited")

func cooldown_note(game, who: String) -> String:
	if calls(game).get(who) == "waiting":
		return "%s asked for a winning public score. A win can earn the invitation tonight, or you can ask again another evening." % who
	return "%s has already declined tonight. You can ask again another evening." % who

func ask(game, who: String, site := "") -> String:
	if not social(game,who): return "I’d rather leave it there."
	if exhausted(game,who): return cooldown_note(game,who)
	var home: Dictionary = game.apartment()
	var entries: Dictionary = home.get_or_add("private_calls",{})
	var addresses: Dictionary = home.get_or_add("private_addresses",{})
	var attempts: Dictionary = home.get_or_add("private_challenge_attempts",{})
	var old: String = entries.get(who,"")
	var previous: String = addresses.get(who,"")
	var prior_attempt: Dictionary = attempts.get(who,{})
	var eligible := admitted(game,who)
	if eligible and old == "invited": return "Our table’s booked. I’ll see you there."
	var willing := eligible and friendly(game,who)
	if eligible:
		addresses[who] = game.venue().id if site.is_empty() else site
		entries[who] = "invited" if willing else "waiting"
	if not willing: attempts[who] = {"night":int(home.night),"waiting":eligible}
	if game.save() != OK:
		if old.is_empty(): entries.erase(who)
		else: entries[who] = old
		if previous.is_empty(): addresses.erase(who)
		else: addresses[who] = previous
		if prior_attempt.is_empty(): attempts.erase(who)
		else: attempts[who] = prior_attempt
		game.capture_snapshot()
		return "The appointment couldn’t be saved. Please try again."
	if not eligible: return "I’d rather leave it there."
	if not willing:
		var queue: Array = entries.keys().filter(func(actor): return entries[actor] == "waiting")
		if queue.front() != who: return "I collect signed scores. You’ve promised someone else your next winning slip. Put me down for one after theirs and we’ll play."
		return "Bring me your next winning public score for my book and I’ll make time for a game. I’ll write to your apartment."
	var won: bool = game.profile.get("private_prizes", {}).has(who)
	return "We can play for pleasure this time." if won else "One deal, just us. My stake? %s." % prizes[who]

func honour_scorecards(game) -> void:
	var home: Dictionary = game.apartment()
	if int(home.night) - int(home.get("last_private_invitation",-INVITATION_INTERVAL)) < INVITATION_INTERVAL: return
	var entries := calls(game)
	for who in entries:
		if entries[who] == "waiting" and admitted(game, who):
			entries[who] = "invited"
			home.last_private_invitation = int(home.night)
			game.family_letter("private_score_" + who, who + " · A seat for two", "I kept the score you brought me. I owe you that game. " + directions(game,who))
			return

func can_play(game, who: String, from_home: bool, town := "") -> bool:
	if game.fatigued(): return false
	if not game.story_available() or not friendly(game, who) or calls(game).get(who) != "invited": return false
	if game.state.has("victory_reward") or game.state.has("film_resume") or game.state.get("lantern_interrupted", false): return false
	var site := address(game,who)
	var destination := "town_"+town if not town.is_empty() else "apartment" if from_home else str(game.venue().id)
	if game.membership_due(destination) > 0: return false
	if not site.is_empty() and ("apartment" if site == "@home" else site) != destination: return false
	if not game.at_night_post(who,destination): return false
	if from_home: return true
	return (game.state.turn == 0 or game.state.get("awaiting_seat",false)) and game.state.result.is_empty()

func enter(game, who: String, from_home: bool, town := "") -> bool:
	if not can_play(game, who, from_home,town): return false
	var paused: Dictionary = game.state
	game.state = {"color":paused.color, "level":paused.level, "dealer":1, "sweep_scoring":true,
		"varied_route":paused.get("varied_route",false), "route_prefix":paused.get("route_prefix",0),
		"visitor_duel":{"challenge":who, "from_home":from_home, "stake":0, "paused":paused}}
	if not town.is_empty(): game.state.visitor_duel.local_town = town
	game.start_table()
	if game.save() == OK: return true
	game.state = paused
	game.capture_snapshot()
	return false

const CHALLENGE_LINES := {
	"Nell":"Put the cards down before the kettle goes. I can play and mind both.",
	"Beatrice Pike":"Set the cards square to the seam. Now show me whether you can keep a build.",
	"Milo Chen":"Push those glasses down this end. I’ve got time for a deal before I take the tray round.",
	"Ida Knuckles":"One round, no seconds. If I steal your build, keep your hands up.",
	"Osric Bell":"Let me put this case between my feet. Right. I’ll want both hands for this.",
	"Connie Reed":"Count the deck first. My predecessor used to leave a court behind in the drawer.",
	"Mara":"Leave the door ajar. We can sit where I can see who comes in.",
	"June":"Use the green chalk. The white is for tomorrow’s orders, and I don’t want our scores in the accounts.",
	"Lionel Ash":"The band has two numbers left in the set. I wager we finish before the drummer does.",
	"Vera Lark":"Put the glass on the other side. I’ve seen what you can do with four cards and dry sleeves.",
	"Otto Pines":"Keep your own count. I want to hear it when we turn the piles.",
	"Agnes Roe":"Hand me the short chair. I’ve been leaning over a boiler since five.",
	"Maris Venn":"I’ll draw like everyone else. If I could tell a king by its back I’d be charging twice as much.",
	"Gideon Slate":"One deal. Both piles counted in the open.",
	"Silas Wick":"We’ve time before the watch changes. Put the deck where the lamp catches it.",
	"Enid Rusk":"Hold that corner of the cloth while I fold the newspaper. I owe you a clean table.",
	"Ambrose Flint":"If I hear the pump stumble, we finish the deal before we go down.",
	"Hester Bloom":"I can give you one deal. If the lamp smokes, pinch the wick before you play.",
	"Alice Dyer":"I’m putting my own score down tonight. Leave me the pencil.",
	"Marcel Finch":"Set the tally where the gallery could read it. Good habits are easier to keep without a crowd.",
	"Dorian Quill":"We’ll count after the last card. I spend quite enough of my working day adding columns twice.",
	"Ida Sill":"Bring two coasters and put the pack between them. I can’t be wiping rings off every time you stop to count.",
	"Dot Pike":"Fancy hearing your score called without the whole room joining in? Deal me in and I’ll try to keep my voice down.",
	"Gus Vale":"Sit this side of me. The boiler made a mess of my right ear, and I mean to hear every build you announce.",
	"Alf Wick":"I’ll turn my delivery watch face down. Last time I tried to play against two clocks and lost to both.",
	"Vi Croft":"I’ve marked enough games for other people tonight. Slide me four cards and put your own score on the board.",
	"Ivy Ames":"I’ll take the wall seat, if you don’t mind. It’s easier to hear myself call a build over there.",
	"Martin Fuse":"The back latch will hold till morning. I’m leaving the tools where they are for one deal.",
	"Will Lark":"You’ll have to put your own coat up this time. I mean to have both hands free the instant you deal.",
	"Pearl Finch":"I counted every crate before supper. For once I’d like to count something whose sum might surprise me.",
	"Sylvie Day":"I’ve put the best pie aside for after. If anybody asks, we found it on the wrong shelf.",
	"Otto Reed":"Four to a bar, four to a hand. Don’t count on me keeping the same rhythm after the first packet.",
	"Bess Snow":"The cuff will hold for one deal. Mind the pin when I reach over to take your spades.",
	"Edna Spur":"I’ve called last orders on the cart. We can finish a deal before anyone wants the glasses back.",
	"Leo Birch":"I’ll put two tallies down side by side. You can check mine before I check yours.",
	"Flora Wren":"I’ve stripped the rose stems, so they won’t catch the cloth. There’s room for the pack now.",
	"Jean Clare":"I’ll finish this stitch after you deal. Give me a moment to tie it off so your chair doesn’t take the thread.",
	"Conrad Silk":"We can use the small table by the bottles. I’ll fetch the same clean pack the Palace pays me to reserve for subscribers.",
	"Roy Mott":"Let me set the tray down with my left hand. Then I’ll show you which hand I play with.",
	"Avis Gale":"I walked uphill in these shoes to spend an evening somewhere warm. I can spare one deal before the walk back.",
	"Elsie March":"I kept the blank page at the back of my old exercise book. We can use it to settle the tally.",
	"Silas Key":"Turn the lamp till I can see the pips from this side. I’ve done enough guessing at marks in poor light.",
	"Min Shaw":"Let me make two columns. If I’m short at the count I want to see exactly where.",
	"Alma Veil":"I’ll play one. If someone calls from the bar they can wait their turn like everyone else.",
	"Sid Moss":"I’ll fetch the water now, for both of us. Then you can leave me to concentrate till the count.",
	"Mercy Fenn":"I’ve wiped the lens cabinet dry. Slide the table a foot away from it and I’ll take a hand.",
	"Ned Sound":"Cup’s still warm. Set it here, away from my right elbow, and don’t be surprised when that elbow moves.",
	"Etta Pail":"I’ve hung the good cloth to dry. We can deal on the old one and put it back before anyone notices.",
	"Vic Pool":"Hear that? It’s the third stair, not the ceiling giving way. I can sit still now I know which it is.",
	"Lionel Frost":"We’ll have mineral water. I like to know whether it’s my hand or my head that let me down.",
	"Cora Keen":"I’ll keep the tally in plain figures. You’d only think I was cheating if I took it in shorthand.",
	"Della North":"Don’t lean on the chart. There’s a good corner left for the cards and the lamp reaches it.",
	"Ian Shoal":"A square table that doesn’t roll. I’ve been waiting all week for a wager with neither of those drawbacks.",
	"Stan Bellows":"Cards away from the catalogue, please. We play on this end where the varnish is already ruined.",
	"Lucy Wale":"I want both copies of the count legible. Then I want you to try to beat mine.",
	"Dora Slate":"The bar’s square this time. I put a wedge under it myself. Set the pack down and see.",
	"Reg Cash":"Leave room for someone carrying a crate. I know how far they have to turn before they can pass us.",
	"Ernie Nib":"I’ll lend you the pencil in my cuff. Put your own mark against the total when you’re done.",
	"Lena Bond":"We can do without a witness if we both read the tally before we leave.",
	"Violet Lake":"Take whichever chair suits you. I spent enough years deciding for other people where they ought to sit.",
	"Art Gale":"Let me dust these cuffs over the bin. The cards don’t need another coat of plaster.",
	"Effie Ash":"There’s bread in the oven, so I’ll know when we’ve taken too long. I like a deal with a deadline.",
	"Lou Bray":"The kitchen can look after itself for a change. I’ve put a lid on everything that might boil over.",
	"Percy Burr":"I’ll wash the last of the lock oil off my fingers. You can give me the clean end of the pack when I come back.",
	"Mae Tong":"Mind that shelf if you fetch another chair. I’ve only just got the brackets to hold.",
	"Rosa Wake":"Both feet on firm ground and nothing in our glasses to spill. We may as well take advantage.",
	"Tim Keel":"I’ve wedged the short leg. If the pile still slides towards you, that’ll be your doing.",
	"Nora Hem":"Let me roll these sleeves once more. A loose cuff catches half the table if you let it.",
	"Gil Cross":"I’ll sweep the pins into the tin. Four cards are plenty to be keeping track of.",
	"Hal Fold":"The best linen’s for customers. This cloth takes a hard shuffle and goes through the wash without a word.",
	"Ada Press":"I’ll move the iron off the table. One scorch mark is enough, and I’d rather keep the pack whole.",
	"Kit":"The bench vice can have a rest. Bring the pack over here and give me something to take apart without a spanner.",
	"Rook":"Leave room for a little theatre. I want an audience of one when I take back my build.",
	"Ellis":"Start us with a clean cut. I don’t like chasing down a fault after the mechanism’s already turning.",
	"Iona":"I’ve watched three deals from the rail. Now I’d like a chance to try what they missed.",
	"Vale":"I brought a pencil to take notes. Tonight it can stick to numbers.",
	"Sable":"I used to give every customer their change aloud. I’d like the same courtesy at the final count.",
	"Quinn":"Let’s put the tally on the right so neither of us reaches across the layout.",
	"Celeste":"I’ll move the saucer first. I’ve spent a morning repairing one just like it. If you break a build, though, it’s yours.",
	"The Host":"Very well. The smaller table will suit us. I shall ask for a clean pack.",
	"Cress Vale":"One straight deal. If I tell you there’s a fortune in it, you’re welcome to make me prove it on the cloth.",
	"Elspeth Vane":"The subscriptions are balanced and I’m done with committees till Wednesday. Fetch a chair and we’ll settle something quickly for once.",
	"Bea Finch":"Park the bicycle against the door where I can see it. I can get there fast enough after one deal.",
	"Hollis Park":"I won’t appraise the prize while you watch. We can agree what it’s worth after I find out whether I’ve kept it.",
	"Ren Navarro":"I’m leaving the notebook closed. If you want our scores in print, you can write the column yourself.",
	"Juno Maddox":"I’m off the ward. Leave the chair facing the door anyway. Habit takes longer than a tram ride to shake.",
	"Edwin Glass":"Set my watch here. Put yours alongside if you like. I want to see whether we reach the count before they disagree.",
	"Marnie Flint":"One deal before the yard closes. If your build looks sound I’ll still test every piece of it.",
	"Lev Solano":"Three for the cards, one for spades. I’ll let a column stay short tonight if that’s honestly what we earned.",
	"Odette March":"You can look in both my pockets before we start. I reserve the right to make your low spades disappear by lawful means.",
	"Moss Calder":"The kitchen won’t open for breakfast till I’ve had my own. One game now and a hot roll before we call it.",
	"Iris Dune":"I’ll leave the key on the peg. If anyone knocks, I want them to see we’re both at the table.",
	"Suri Bellweather":"Careful with the blue thumb. I’m putting it under the pack; you can inspect the edges after I cut.",
	"Elias Vane":"I’ll keep the public match out of it. If you win at this table, the score belongs to you alone.",
	"Nikola Tesla":"Wait for the relay to settle. There. My notebook can wait for one deal. I want to see how you decide which card to keep.",
	"H. P. Lovecraft":"Take the chair by the fire. If anyone asks, I misplaced the afternoon proof under the card table.",
	"Len":"Let me hold the pencil a minute. I’d like to remember what it feels like when nobody tells me what score they expect.",
	"Sylvia Crane":"I have twenty minutes before the next observation. Play if you like. I can see quite well by a single lamp.",
	"Hettie Pike":"Hand me the chalk and you can do the names. I’ll keep every point without having to write a letter.",
	"Dev Malik":"Put your tally where I can see it, like a fare board. I don’t fancy finding out I missed a point after we’ve both got off.",
	"Mabel Reed":"I’ll turn the fixture board over for the tally. If you take my build I may make your winning number a little smaller.",
	"Julian Bellis":"The next reel’s threaded. We can play till the bell without leaving anybody staring at a white screen.",
	"Ruth Dyer":"One deal while the wash cools. Afterwards I expect you to pick up your own cards.",
	"Palace clerk":"For once the figure doesn’t go in the Palace book. I’ll use the back of my own envelope."
}

const CHALLENGE_DECLINES := {
	"Nell":"Keep the chair for someone who’s sat opposite you. I’d like to see how you count your own pile first.",
	"Beatrice Pike":"I gave the kitchen my word I’d go back before the pies come out. Let me watch you play after supper.",
	"Milo Chen":"I’ve got one dry cuff left and a tray to get round the room. You can show me your play from the rail tonight.",
	"Ida Knuckles":"I’ve only seen you spar. Let me see what you do when somebody makes you use your guard.",
	"Osric Bell":"The case is buckled and the last tram’s not fond of waiting. Play a hand I can watch from the doorway.",
	"Connie Reed":"The chalk’s still on the cue board. I know your name better than I know your count. Give me a night to put the two together.",
	"Mara":"Supper first. A person who can wait till the staff have eaten can ask me again.",
	"June":"I’ve left a space in the music for somebody else tonight. Don’t make me count two things at once.",
	"Lionel Ash":"The drummer’s a bar short in the new ending. Ask me after I’ve found where he dropped it.",
	"Vera Lark":"I’ll have to hear what you call a fair hand before I ask the porter to keep the breakfast table free.",
	"Otto Pines":"I’ve asked three people to count the same till. I want to know which one knows the difference before I count anything else.",
	"Agnes Roe":"There’s oil on my fingers. I want to see you hold a build against somebody before I come back wearing the clean pair.",
	"Maris Venn":"There’s a show later. I’m keeping the cuffs where everybody can see them until then.",
	"Gideon Slate":"You haven’t shown me you’d stay for the count. I make rather a point of playing people who do.",
	"Silas Wick":"My relief’s due and his lamp hasn’t shown. I won’t promise you time I may have to lend him.",
	"Enid Rusk":"I can’t hold a train for a card table. Let me see you finish a fixture before you ask me to find the time.",
	"Ambrose Flint":"I’m watching how you call your builds. At this distance I have to see you play a whole one before I know what I’m agreeing to.",
	"Hester Bloom":"I’ve an order to tie before the last tram. Ask me when I’ve cut the string.",
	"Alice Dyer":"I’d like to see you keep one difficult build for yourself. Then I’ll risk giving you one of mine to pull apart.",
	"Marcel Finch":"My guests have paid for the exhibition. I’d sooner see you play where I can watch the whole deal first.",
	"Dorian Quill":"I’m expecting a book somebody said they’d bring back. If I set out cards, I’ll only watch the door.",
	"Ida Sill":"I’ve three glasses waiting on the near end. Ask me after I’ve found out who’s drinking from which.",
	"Dot Pike":"I’ve counted your change. I’ll hold off counting your captures till I’ve seen you take some.",
	"Gus Vale":"My tea’s just stopped boiling. You can play where I can see your hands. I mean to stay in this chair.",
	"Alf Wick":"I’ve still got somebody else’s bicycle outside. It isn’t mine to lean against the wall all evening.",
	"Vi Croft":"The billiard players have got to the part where nobody agrees how far the ball went. I’m keeping my chalk for them tonight.",
	"Ivy Ames":"I take one round at a time. I’ll watch yours tonight and tell you when I’ve got one to spare.",
	"Martin Fuse":"I’ve tied the latch shut while the glue sets. Come back when I can take my eye off it without somebody climbing in.",
	"Will Lark":"There’s bread waiting on the hatch. I’d have to give you my chair again before either of us had finished a deal.",
	"Pearl Finch":"There’s a girl’s tray I said I’d mind. I’ll stay where she can see me for the rest of her shift.",
	"Sylvie Day":"The pie crust wants me more than that pack does. I hope the people you play are as honest about it as I am.",
	"Otto Reed":"My hands know one piece tonight, and I mean to find out if they know the middle of it. I’ll leave the cards to you.",
	"Bess Snow":"I’ve got my half of a job to finish. The trouble with sitting down now is somebody’ll decide it was theirs to finish for me.",
	"Edna Spur":"I’ve not brought the cart round the last coach yet. I can’t have a good look at your hand from the passage.",
	"Leo Birch":"Both tallies from the earlier game are still on my pad. Somebody lost a spade between them. I want to know which game it belongs to.",
	"Flora Wren":"I’ve just told two people they’d like each other. I’d better be here when they decide whether I was right.",
	"Jean Clare":"Give me a night to get the hem to hang. If I stop here, I’ll spend the deal thinking about the pin.",
	"Conrad Silk":"I’ve set the regular measure out. You’ll have to give me a little time to learn how you keep the count before I share a table.",
	"Roy Mott":"The passage is full. I need to be able to get up without walking through the cloth.",
	"Avis Gale":"I promised myself a quiet half-hour. Ask me after I’ve found one.",
	"Elsie March":"Someone’s left my name off the service sheet. I’d like to see it put back before I put it down for another thing.",
	"Silas Key":"The lamp will show two approaches at once. I’ll stay here until both of them are clear.",
	"Min Shaw":"I’ve a count outstanding in my first book. Bring me yours after I’ve got the second copy to agree with it.",
	"Alma Veil":"The relief can mind the bar tomorrow. I’ll hear your offer on an evening I can put the key down.",
	"Sid Moss":"There’s water to fetch. I’d rather come to the table once and stay there when you ask me.",
	"Mercy Fenn":"The cabinet’s open and there’s rain coming off my sleeve. I’ll think about a deal when the lenses are safe.",
	"Ned Sound":"Let the next watch take over before you try me. Right now I’ve got one good eye on the lamp and one good ear on the kettle.",
	"Etta Pail":"I’ve an old novel waiting under the scuttle. You don’t want me at your table until I know who took the silver spoon.",
	"Vic Pool":"There’s a loose tread I haven’t warned everyone about. Wouldn’t do to be looking at a build when somebody finds it.",
	"Lionel Frost":"My glass has been clinking all evening. I’d rather know where my hands are before I offer to use them against yours.",
	"Cora Keen":"I can keep a tally after I’ve finished the forms. If I make three columns on your cloth, you’ll know I’m not ready.",
	"Della North":"There’s a wet edge to this chart. I’m staying with it till I know how much of the coast will be left.",
	"Ian Shoal":"I’ve been on my feet since the floor started moving. You won’t get much sport out of me tilting for a chair.",
	"Stan Bellows":"Let me close the catalogue in the proper place. I want a clear bench before either of us has to defend a build.",
	"Lucy Wale":"The last count isn’t signed yet. I make a rule of having only one set of numbers in question at a time.",
	"Dora Slate":"I’ve put a wedge in the stair. I need two people to walk over it while I’m paying attention, not while I’m counting spades.",
	"Reg Cash":"I can get one more crate through that doorway if nobody puts a chair in it. Leave it clear tonight, will you?",
	"Ernie Nib":"I’ll pencil your name down after I know whether I can make the time. I’ve rubbed out too many promises for one shift.",
	"Lena Bond":"I’m due to put a claim away before I leave. I can’t give you half a mind and then ask you to trust the tally.",
	"Violet Lake":"I’ve got the chair by the door turned round for somebody. I mean to see they get it before I take a seat of my own.",
	"Art Gale":"I’ve still got a cast wet through in the corner. Sit me down now and I’ll spend the whole deal waiting for it to crack.",
	"Effie Ash":"The crust’s beginning to sing. Let me get that out before you try me at anything that keeps both my hands busy.",
	"Lou Bray":"One of those lids is going to rattle as soon as I go. I’ll finish what I’ve put on first.",
	"Percy Burr":"I’ve oiled the lock. I’d like somebody to try it from the other side while I’ve got my tools out.",
	"Mae Tong":"The bracket’s holding without a screw. I’ll keep a look at it till I can say how long.",
	"Rosa Wake":"I’m taking supper while the table’s still level. I don’t care to ask it to hold the cards till everyone’s had enough.",
	"Tim Keel":"I’ve got a short leg to see to before anyone puts a glass through the cloth. Save the wager for a sounder table.",
	"Nora Hem":"I’m halfway through putting a sleeve back. You wouldn’t have me stand up and tell a customer they didn’t need it.",
	"Gil Cross":"Keep it to the public table this time. I’ve promised myself I won’t take the first thing that’s offered to me tonight.",
	"Hal Fold":"I’ve a cloth on the stairs that has to go to the press before anyone adds another crease.",
	"Ada Press":"Let me finish the dozen. It’s the thirteenth thing I agree to that generally costs me my evening.",
	"Kit":"I’ve a spring under my thumb I’m rather attached to. Give me a night to find where it goes before you ask me to put it down.",
	"Rook":"There’s no fun in making an entrance before I know who’s on the other end of the table. Let me see you play from here.",
	"Ellis":"I’ve got the fault as far as the third wheel. If I walk off now it’ll turn up back in the first one.",
	"Iona":"The last person who wanted a quick hand kept me counting till closing. I’ll see how you finish one first.",
	"Vale":"I brought the pencil for a particular piece of work. Ask again when it’s got no errand.",
	"Sable":"I’d rather hear how you count when you do it for somebody else. I’ve spent an evening being told the right answer before.",
	"Quinn":"The map’s open on the chair. I’m trying to make one route fit the page without losing the steps in the fold.",
	"Celeste":"I’ve got a cup setting. I don’t want to put my thumb through it when somebody calls a sweep.",
	"The Host":"The book is open for the seats already promised. I would prefer to know how you play before I add another line.",
	"Cress Vale":"I brought myself one good bargain tonight. You’ll have to show me there’s a game in this one before I take it.",
	"Elspeth Vane":"The smaller subscription’s been entered twice. I don’t leave the room until I can tell the member how that happened.",
	"Bea Finch":"The quarter’s striking and I’ve a door to reach before the next one. I can watch you play if I get back with dry feet.",
	"Hollis Park":"I don’t know what kind of dealer you are yet. Let me see you pass on one tempting thing before you ask me to put a price on another.",
	"Ren Navarro":"I owe a correction to somebody who’s still at home waiting for it. If you want an honest count, play where I can see it when I come back.",
	"Juno Maddox":"I promised I’d see the new hand through the next round of visits. No point lending you my chair until I can really leave it.",
	"Edwin Glass":"The watch is running without its back on. I’ll keep an ear on it while it’s still willing. Ask me another evening.",
	"Marnie Flint":"The smallest repair’s stopped the whole yard. I’m giving it the attention it’s been asking for since Tuesday.",
	"Lev Solano":"My working is still on the board. I want to tell the clerk why the short column ought to stay short before I borrow the chalk.",
	"Odette March":"I know what the back of your coat looks like. I’d like to know what you do when the audience walks away before I take the opposite chair.",
	"Moss Calder":"My bread’s due out. Anyone who asks me for another thing before I’ve eaten can find their own chair.",
	"Iris Dune":"I’m keeping my key where I can use it. Will you show me you know how to come away from a deal at the proper time first?",
	"Suri Bellweather":"I’ve a print to lift before the ink goes too far. The deck can stay wrapped till I’ve washed the blue off.",
	"Elias Vane":"They’ve put me down for a game I said I’d play myself. I’d rather find out how that goes before I make a second promise.",
	"Nikola Tesla":"I’m waiting to see whether the relay stops of its own accord. A good player would make me forget to listen.",
	"H. P. Lovecraft":"I am required to return these proofs in their present order. An evening with them is quite enough uncertainty for me.",
	"Len":"I want to watch one all the way to the count first. There’s no hurry so long as we both know where I stopped watching.",
	"Sylvia Crane":"I’ve the next exposure marked. A clear night won’t wait till I get out of a bad build.",
	"Hettie Pike":"The wash needs lifting before the peg marks set. You can play where I can see the tally from the door.",
	"Dev Malik":"I promised to make a note of the next tram. You can watch me miss it if I put a hand of cards in front of me.",
	"Mabel Reed":"The fixture board’s got a vacant place somebody asked me to keep. I want to hear whether they’re coming before I ask for a chair myself.",
	"Julian Bellis":"I’ve a reel to thread without tearing the splice. Play where I can see who you’re trying to catch before the lights go down.",
	"Ruth Dyer":"I put the towels in to soak before you came. I’d like to remember them for once before somebody reminds me.",
	"Palace clerk":"I’m carrying someone else’s entry slip until the Treasurer comes back. I won’t risk putting my figures on it."
}

func immediate_unavailable(game, who: String, source: String) -> String:
	if not game.story_available() or game.match_in_progress(): return "Finish your match before taking another seat."
	var membership: String = game.membership_seat_notice(source)
	if not membership.is_empty(): return membership
	if game.fatigued(): return "You need to rest before playing another deal."
	if game.state.has("victory_reward") or game.state.has("film_resume") or game.state.get("lantern_interrupted",false): return "There’s something to see to before we deal."
	if source == "asylum" and (not game.Asylum.discovered(game) or game.Asylum.barred(game) or game.Asylum.hostility_bar(game)):
		return "The porter can't spare a table for us."
	if not game.at_night_post(who,source) or not game.NightRoster.busy(game,who,source).is_empty(): return "I’m working just now. I can’t leave for a deal."
	return ""

func house_invitation(game, who: String, from_home: bool, town: String) -> Dictionary:
	if not HOUSE_INVITATIONS.has(who) or not game.Ninth.active(game): return {}
	var home: Dictionary = game.apartment()
	if int(home.night) <= INVITATION_INTERVAL or int(home.night) - int(home.get("last_private_invitation",0)) < INVITATION_INTERVAL: return {}
	if calls(game).has(who) or home.get("house_invitation_hosts",{}).has(who) or exhausted(game,who): return {}
	if game.relationship_value(who) < 7 or not friendly(game,who): return {}
	var site: String = "town_"+town if not town.is_empty() else "apartment" if from_home else game.venue().id
	var invitation: Dictionary = HOUSE_INVITATIONS[who]
	if site != invitation.site or not immediate_unavailable(game,who,site).is_empty(): return {}
	var plot: Dictionary = game.Ninth.record(game)
	if plot.get("public_titles",{}).is_empty(): return {}
	var record: Dictionary = game.progress(game.state.color).get("rivals",{}).get(who,{})
	if record.get("results",{}).is_empty() and game.Ninth.reputation(game,invitation.community) < 2: return {}
	var terms := immediate_offer(game,who,from_home,town)
	if not terms.has("actor"): return {}
	var offer_hosts: Dictionary = home.get_or_add("house_invitation_hosts",{})
	var previous_night: int = home.get("last_private_invitation",0)
	home.last_private_invitation = int(home.night)
	offer_hosts[who] = true
	if game.save() != OK:
		home.last_private_invitation = previous_night
		offer_hosts.erase(who)
		game.capture_snapshot()
		return {}
	terms.line = invitation.line
	return terms

func immediate_offer(game, who: String, from_home: bool, town := "", in_club := false) -> Dictionary:
	var site: String = "asylum" if in_club else "town_"+town if not town.is_empty() else "apartment" if from_home else game.venue().id
	if not can_ask(game,who): return {"line":"I can’t take another seat just now."}
	if exhausted(game,who):
		var line := "I’ve already given you my answer tonight. Ask me another evening."
		if calls(game).get(who) == "waiting": line = "Win a deal at the public table first. Then ask me again."
		return {"line":line}
	var blocked := immediate_unavailable(game,who,site)
	if not blocked.is_empty(): return {"line":blocked}
	var special := special_guest(game,who)
	if special in ["jeanette","therese"]:
		return {"line":"I play in the private gallery. Ask me about a gallery card when there’s a seat to spare."}
	if special != "": return {"line":"I promised the house I’d play on its fixture. Ask the scorer when my next seat is free."}
	var willing := willing_at_table(game,who)
	if not willing or not familiar(game,who):
		var home: Dictionary = game.apartment()
		var attempts: Dictionary = home.get_or_add("private_challenge_attempts",{})
		var previous: Dictionary = attempts.get(who,{}).duplicate()
		attempts[who] = {"night":int(home.night),"waiting":false}
		if game.save() != OK:
			if previous.is_empty(): attempts.erase(who)
			else: attempts[who] = previous
			game.capture_snapshot()
			return {"line":"Couldn’t save the reply. Try again."}
		var rival: Dictionary = game.progress(game.state.color).get("rivals",{}).get(who,{})
		var refusal: String = CHALLENGE_DECLINES.get(who,"Ask me another evening.")
		if game.Social.refuses(game,who): refusal = game.Social.refusal(game,who)
		elif not willing: refusal = "I’m keeping this chair. Find someone else for your game."
		elif rival.get("affinity",0) < 0: refusal += " I’m still thinking about our last count."
		return {"line":refusal}
	var npc: Dictionary = game.visitors.npc(actor_id(game,who))
	var line: String = CHALLENGE_LINES.get(who,"")
	if line.is_empty():
		var speech: Array = npc.get("dialogue",[])
		if speech.size() > 2: line = "I’ll play a deal. " + str(speech[2])
		else: line = "Pull up a chair. We can settle one deal now."
	var bond: String = game.Relationships.courtship(game.Following.Supporters.record(game,who))
	if game.Household.resident(game) == who or bond == "romance":
		line += " Stay a little after we count. I’d like an evening that isn’t all cards."
	elif game.relationship_value(who) >= 8:
		line += " We can take our time. I saved you the good chair."
	elif game.progress(game.state.color).get("rivals",{}).get(who,{}).get("affinity",0) < 0:
		line += " Leave the piles where I can count them myself."
	var variant := "Royal" if who in ["Beatrice Pike","Connie Reed","June","Marcel Finch","Dorian Quill"] else "Classic"
	return {"actor":who,"line":line,"rules":variant,"site":site,"home":in_club or from_home or not town.is_empty(),
		"town":town,"prize":"" if game.profile.get("private_prizes",{}).has(who) else prizes.get(who,"")}

func enter_immediately(game, offer: Dictionary) -> bool:
	var who: String = offer.actor
	if not can_ask(game,who) or special_guest(game,who) != "" or not immediate_unavailable(game,who,offer.site).is_empty() or exhausted(game,who) or not willing_at_table(game,who) or not familiar(game,who): return false
	var paused: Dictionary = game.state
	game.state = {"color":paused.color,"level":paused.level,"dealer":1,"sweep_scoring":true,
		"varied_route":paused.get("varied_route",false),"route_prefix":paused.get("route_prefix",0),
		"visitor_duel":{"challenge":who,"challenge_rules":offer.rules,"from_home":offer.home,"stake":0,"paused":paused}}
	if not str(offer.town).is_empty(): game.state.visitor_duel.local_town = offer.town
	if offer.site == "asylum": game.state.visitor_duel.club_challenge = true
	game.start_table()
	if game.save() == OK: return true
	game.state = paused
	game.capture_snapshot()
	return false

func opponent(game, who: String) -> Dictionary:
	var id := actor_id(game, who)
	var visitor: Dictionary = game.visitors.npc(id)
	if not visitor.is_empty(): return visitor
	for seat in game.state.visitor_duel.paused.players:
		if seat.name == who:
			return {"name":who, "trait":seat.get("style","collector"), "personality":seat.get("tell","Counts the captures."), "dialogue":["Your cut.", "Shall we cut?", "I'll take those."]}
	return {"name":who, "trait":"collector", "personality":"Keeps count of cards and spades.", "dialogue":["Your cut.", "One deal, then. Your cut.", "I'll take those."]}

func award(game, who: String, offer_to_player := true) -> String:
	if not prizes.has(who): return ""
	var owned: Dictionary = game.profile.get_or_add("private_prizes", {})
	if owned.has(who): return ""
	for home: Dictionary in game.profile.get("apartments",{}).values():
		if home.get("quest_reward_offers",{}).has("private/"+who): return ""
	if offer_to_player:
		game.QuestRewards.offer(game,"private",who,prizes[who],"Keepsake for winning a private match against "+who+".",who)
		return "Keepsake offered · " + str(prizes[who])
	owned[who] = prizes[who]
	return "Keepsake won · " + str(prizes[who])

func settle(game) -> void:
	var margin: int = game.state.players[0].points - game.state.players[1].points
	game.state.result = "guest_win" if margin > 0 else "guest_loss" if margin < 0 else "guest_draw"
	var who: String = game.state.visitor_duel.challenge
	var text := "An even deal. The prize stays with its owner." if margin == 0 else "%s takes the deal. You can ask for a rematch." % who
	if margin > 0:
		if not game.relationship_record(who).get("challenge_win",false):
			game.award_relationship_stage(who)
			game.relationship_record(who).challenge_win = true
		text = award(game, who)
		if text == "": text = "You win the rematch. The keepsake is already yours." if prizes.has(who) else "You win the deal."
	game.state.visitor_duel.outcome = text
