extends RefCounted

const SEASON := [
	"Mercer challenges Finch to a return at the washhouse. Admission one clean towel; the benches are still damp. The Boiler Room has already booked the front six places for Finch.",
	"Return fixture, washhouse. Mercer trails a five and Finch takes it. Next turn Mercer takes Big Cassino with the other ten. The scorer gives Mercer two for the diamond ten and the return, 21–20.",
	"One fixture apiece. The decider goes to the Green Rail. A fitter has brought a spirit level; the laundry women have brought one of their own.",
	"Green Rail decider. Finch makes a build of nine with her last spare three. Mercer takes it with a nine of her own. Mercer wins the series two fixtures to one; Finch asks to sign the match slate first."
]
const EXCHANGE := [
	"Dev Malik, tram conductor: ‘Can somebody print the hands as well as the score? My upstairs passengers have reconstructed three different finals from the same ticket.’",
	"Agnes Fell, volunteer scorer: ‘I can give Mr Malik the cards on the cloth. The cards in a player's hand are that player's business.’ A Constant Reader asks whether the conductor charged for all three finals.",
	"A Constant Reader: ‘Mrs Fell rightly allowed an opponent to take a build of nine with a nine. Kindly print the rule upside down as well, for the gentlemen at the far end of my bar.’",
	"Dev Malik: ‘We tried Mrs Fell's ruling upstairs with two tickets and a coat button. We owe her an apology. The gentleman who demanded a replay now insists it was his idea.’",
	"Agnes Fell: ‘The washhouse wants to put the slate near the stove. Try writing a seven on it when the coppers are boiling and you will see why I asked for the window.’",
	"A Constant Reader objects to the words ‘cheap seats’. Dev replies that his upstairs passengers paid precisely the same fare as the ones downstairs and had a better view.",
	"Dev encloses the East Stair children's fixture list. Agnes has added a space for the losing captain's signature. ‘Children know when you've only taken one side of the story.’",
	"The milk round asks for smaller results they can paste on bottle crates. A Constant Reader proposes printing smaller bottles instead. The compositor has drawn a line under the correspondence.",
	"Agnes Fell: ‘Two people have asked to borrow the match pencil as a lucky charm. It isn't lucky. That's why there's a rubber on it.’",
	"Dev writes that the correct fare for a travelling scorer is one penny. ‘The chalk may ride free, provided it doesn't occupy a seat.’",
	"A Constant Reader asks if a cap held above the rail counts as reserving a seat. Our correspondent at the ground reports that it mostly counts as losing a cap.",
	"Agnes sends the editor a blank card signed by both captains. ‘My first fixture without a disputed figure. Thought you'd like to see what good news looks like.’"
]
const REPLIES := {
	"scorer":["Back the scorer","The scorekeeper can only mark the cards both players have seen.","Agnes Fell · A clean counterfoil","I had the nine on my sheet, clear as day. I was beginning to doubt my own pencil. Thank you for putting your name to it. I wanted Finch to win, too."],
	"diagram":["Ask for a diagram","Give us the cloth before and after the capture and we can follow the ruling ourselves.","Dev Malik · A window-seat diagram","I sent the editor my cleanest diagram. The little crescent by the nine is where the tram braked. Thanks for asking on behalf of the upstairs deck."]
}
const CUSTOMS := {
	"cellar":["Ida turns the score slate towards the steps. A boy outside reads it aloud before she rubs it clean.","Turn the slate towards the steps.","The boy calls the figures uphill. Ida leaves the chalk in your hand."],
	"boiler":["The fitter taps the score down the pipe; the answer comes back from the night shift.","Tap the count down the pipe.","Three answering knocks come up from below. The fitter listens, then nods."],
	"billiards":["Vi rolls a cue ball across the empty baize before the cards come out. It stops square.","Test the level with the cue ball.","The ball holds. Both ends of the rail make room for your chair."],
	"lock-in":["The kitchen keeps one spoon laid across a bowl until the last player has eaten.","Lay the spoon across the last bowl.","The cook moves it to the warm end of the range."],
	"speakeasy":["A carnation goes in the empty bottle when the downstairs table is ready.","Set the carnation in the bottle.","A pair of shoes moves from the upstairs window. The message has gone out."],
	"jazz":["The pianist holds his hands above the keys until the scorer has called the count.","Give the pianist his cue.","He waits for your nod and brings the whole band in on the beat."],
	"carriage":["Edna clips the corner off a used ticket before she tucks the result in the rack.","Clip the score ticket.","The porter slips your ticket into the rack facing the corridor."],
	"salon":["A seamstress smooths the baize towards the nap. Every bracelet comes off before the first card.","Smooth the cloth towards the nap.","A woman in the gallery lifts her thimble to you."],
	"casino":["The press bench caps its camera lenses before the deal. The floor steward counts the caps.","Count the lens caps.","The last photographer grins and covers his lens. The dealer cuts."],
	"penthouse":["A roof attendant shades the lamp while the downstairs scorer reads back the tally.","Shade the roof lamp.","The quay lamp blinks back. The attendant leaves you at the shutter."],
	"vault":["The clerk lays a blotter on the wet figures before anybody passes the sheet.","Blot the signed figures.","The clerk lifts the sheet. No violet ink on anybody's cuffs tonight."],
	"host":["The steward lays a pencil across the ledger gutter to hold the page for the next hand.","Set the pencil in the ledger.","The page stays open. The steward moves the lamp so the next scorer can see."]
}
# What the server saw, and what the defeated player trusted a friend to repeat.
const ACCOUNTS := {
	"cellar":["The kitchen girl kept a supper warm under the cloth. By the time the photographer came back the plate was clean.","The girl saved my supper. Leave her name out of the paper, will you?"],
	"boiler":["A fitter went down to knock the losing score to the night shift himself. That was a long ladder to climb back up.","My brother was down the shaft. I wanted him to hear it from me."],
	"billiards":["Somebody rolled a cue ball after the count. Dead straight. The losing side hushed the man who wanted to blame the slope.","I brought my own spirit level. Didn't need to take it out of my pocket."],
	"lock-in":["The kitchen held the last bowl back till both signatures were dry. Nobody had to eat standing up.","I went round by the hatch to thank them. Wasn't ducking the press."],
	"speakeasy":["The florist slipped the loser a carnation, same size as the winner's. She took the price off her own wages.","I wore that flower home. My mother had stayed up to see it."],
	"jazz":["The pianist held the silence after the count for another whole bar. Nobody at the press bench seemed to notice.","I needed that extra bar to get my gloves back on. He saw."],
	"carriage":["Edna held the score ticket back till the porter had telephoned the losing end of the line.","My dad was on the platform. I asked them to ring before the train came in."],
	"salon":["One of the seamstresses sewed a loose cuff while the photographer changed his plate. Took her four stitches.","The cuff would have trailed across the wet signatures. She saved me a terrible smudge."],
	"casino":["A photographer lowered his camera when the count went up and waited for both players to look his way.","I asked for a moment. He could have sold that first photograph; he waited."],
	"penthouse":["The roof man put the shutter back over the lamp till the loser had signed. Downstairs they thought it was fog.","My hands were cold. Nobody wanted the quay to see me miss my name."],
	"vault":["The clerk trusted the count enough to let the loser take the first carbon home.","It's on my mantel. I keep the bad nights too."],
	"host":["The steward moved the lamp back while the loser wrote. Only the people behind the chair could see the pencil shake.","I could see my name again when he moved that lamp. That's what I remember."]
}

const FIXTURE := ["Laundry books its first novice board","Elsie Moss from the steam laundry meets the East Stair reserve. Hettie Pike has swapped shifts to stand behind her. Spectators are asked to keep the doorway clear.","Admission to the novice board is free. Bring chalk if you can spare it.","Elsie learnt the count on the laundry slate. This is her first competitive fixture.","STARCHED COLLARS. Soft terms for scorers working overtime."]

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("harbour_life",{})

static func phase(game) -> int:
	var final: Dictionary = game.Evening.book(game).get("final",{})
	if final.is_empty(): return -1
	var elapsed := int(game.apartment().night)-int(final.night)
	if elapsed >= 10: return 3
	if elapsed >= 6: return 2
	if elapsed >= 3: return 1
	return 0

static func snapshot(game, issue: int) -> Dictionary:
	var stage := phase(game)
	var letter := mini(issue-1,EXCHANGE.size()-1)
	var w := book(game)
	var lines := ["Fixture desk · "+(SEASON[stage] if stage >= 0 else "Ada Finch defends the Harbour Plate against Rose Mercer of the East Stairs. Live count on the sports wavelength."),"Letters to the editor · "+EXCHANGE[letter]]
	if letter == 0: lines.append("Printer's correction · The foot of our figure seven has broken off. Until the new sort comes, the apprentice puts it back in with a violet pen.")
	if w.has("elsie_night"):
		var night := int(w.elsie_night)
		if game.apartment().night <= night: lines.append("Novice fixtures · Elsie Moss of the laundry plays East Stair on night %d. Hettie will be at her rail." % night)
		else: lines.append("Novice results · Elsie Moss of the laundry, 11. East Stair reserve, 10.")
	if letter >= 2 and not w.has("reply"): lines.append("The editor invites signed letters on Mrs Fell’s score sheets and what the public ought to see.")
	if w.has("reply") and issue > w.reply_issue and not w.has("in_print"): lines.append("From "+str(w.byline)+" · “"+str(REPLIES[w.reply][1])+"”")
	return {"lines":lines,"printer":letter == 0,"open":letter >= 2 and not w.has("reply")}

static func write(game,site: String,choice: String) -> bool:
	var w := book(game)
	var news: Dictionary = game.apartment().gazette
	if not REPLIES.has(choice) or w.has("reply") or not news.archive.get(site,{}).get("harbour",{}).get("open",false): return false
	w.reply = choice
	w.byline = "A player on the circuit" if game.persona_name() == "You" else game.persona_name()
	w.reply_issue = news.issued.size()
	w.reply_night = game.apartment().night
	return true

static func after_rest(game) -> void:
	if not game.Following.enabled(game): return
	var w := book(game)
	if w.has("reply") and game.apartment().night >= w.reply_night+2 and not game.apartment().mail.has("harbour_editor"):
		var r: Array = REPLIES[w.reply]
		var reply := [r[2],r[3]]
		if w.reply == "diagram" and not game.Following.phase(game,"Dev Malik") in ["friendly","coming","club","member","cordial","new"]:
			reply = ["From the composing room","Your diagram will fit in two columns if we turn it sideways. That's the first time the foreman has given cards more space than the shipping list. — The sports compositor"]
		game.apartment().mail.harbour_editor = reply

static func hettie_friendly(game) -> bool:
	return game.Following.phase(game,"Hettie Pike") in ["friendly","awaiting","coming","watched","parcel","club","member","cordial"]

static func away(game) -> bool:
	return hettie_friendly(game) and book(game).get("elsie_night",-1) == game.apartment().night

static func elsie_action(game) -> String:
	if not game.Following.available(game,"Hettie Pike") or not hettie_friendly(game) or away(game): return ""
	var w := book(game)
	if not w.has("elsie_night"): return "What's Elsie practising for?"
	if game.apartment().night <= w.elsie_night: return ""
	if not w.has("slip"): return "How did Elsie get on?"
	if not w.has("next_board"): return "I'd like to keep her next slate."
	if not w.has("scored") and not w.has("chalk") and game.apartment().night >= w.next_board: return "Take the chalk at Elsie's fixture."
	return ""

static func elsie(game) -> String:
	var action := elsie_action(game)
	if action == "": return ""
	var w := book(game)
	if not w.has("elsie_night"):
		w.elsie_night = int(game.apartment().night)+1
		return "‘Her first proper fixture. Tomorrow night. I've promised to stand where she can see me, even if there's a better game on.’ Hettie has already sharpened two pencils."
	if not w.has("slip"):
		w.slip = true
		return "Hettie unfolds a scoreslip worn soft at the corners. ‘Eleven to ten. She counted the last ace twice to be sure. Would you keep the slate at her next one? She'd like a steady hand.’"
	if not w.has("next_board"):
		w.next_board = int(game.apartment().night)+1
		return "‘Tomorrow night at this bar, then. I'll bring a clean slate. Elsie can read your chalk from the far end of the room.’"
	w.chalk = true
	return CHALK_HAND

const CHALK_HAND := "Elsie plays a four and takes an ace and a three. A king stays on the cloth. ‘We're only marking points already in the bag,’ Hettie whispers. Elsie waits with her hand on the slate."

static func holding_chalk(game) -> bool:
	var w := book(game)
	return game.Following.available(game,"Hettie Pike") and hettie_friendly(game) and w.has("chalk") and not w.has("scored")

static func mark_slate(game,points: int) -> String:
	if not holding_chalk(game): return ""
	if points != 1: return "Hettie touches the king still on the cloth. ‘No sweep. And we can't award the most cards till the deal's over.’ She turns the slate back to you."
	book(game).scored = true
	return "You chalk one for the ace. When the laundry women crowd round, Elsie reads your figure out herself. Hettie takes her thumb off the corner and leaves the slate between you."

static func custom_ready(game) -> bool:
	if not game.Following.enabled(game): return false
	var site: String = game.venue().id
	var w := book(game)
	return CUSTOMS.has(site) and w.get("seen",{}).has(site) and not w.get("kept",{}).has(site) and game.revisit_level > 0

static func keep_custom(game) -> String:
	if not custom_ready(game): return ""
	var site: String = game.venue().id
	book(game).get_or_add("kept",{})[site] = true
	return CUSTOMS[site][2]

static func local_title(game) -> Dictionary:
	return book(game).get("titles",{}).get(game.venue().id,{})

static func server_line(game) -> String:
	var t := local_title(game)
	return "I served %s the night you won %s. %s" % [t.rival,t.score,ACCOUNTS[game.venue().id][0]]

static func rival_line(game,speaker: String) -> String:
	if not game.Following.enabled(game): return ""
	var t := local_title(game)
	if t.get("rival","") != speaker: return ""
	var affinity: int = game.progress(game.state.color).rivals.get(speaker,{}).get("affinity",0)
	if affinity > 0: return "‘I stayed to sign for that %s. %s’" % [t.score,ACCOUNTS[game.venue().id][1]]
	return "‘%s. I signed it myself. Half the room went looking for a photographer before the ink was dry.’" % t.score

static func diary(game) -> String:
	if not hettie_friendly(game): return ""
	var w := book(game)
	if w.has("scored"): return "Elsie's slate · You marked the laundry player's first capture as her guest scorer."
	if w.has("next_board"): return "Elsie's next slate · Meet Hettie at the Copper Cellar bar from night %d to keep the count." % w.next_board
	if w.has("slip"): return "Elsie won eleven to ten. Hettie offered you the chalk for her next fixture at the Copper Cellar."
	if w.has("elsie_night"):
		if game.apartment().night <= w.elsie_night: return "Elsie's first fixture · Night %d. Hettie has promised her a familiar face at the rail." % w.elsie_night
		if not game.at_night_post("Hettie Pike","cellar"):
			return "Hettie kept the slip from Elsie’s first fixture. She is booked elsewhere tonight. Ask how Elsie did at the Copper Cellar bar on another opening night ("+game.Week.hours("cellar")+")."
		return "Hettie kept the slip from Elsie’s first fixture. Ask how Elsie did at the Copper Cellar bar ("+game.Week.hours("cellar")+")."
	return ""
