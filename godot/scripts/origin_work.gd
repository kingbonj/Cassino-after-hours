extends RefCounted

# One working evening away from the circuit. The contact tells the player the
# result on a later visit. Their identity and the offer belong to this origin.
const WORK := {
	"returning":["May Salter","The missing half shift","I have six men down for a full tide and seven dinner tins. You used to mark shifts. Can you find out who relieved whom before I pay them?","Ask the crews to sign for the hours they worked.","I'll bring out the old board. They can see each other's marks.","Two men had shared the last berth so one could visit his wife. They took half a tide each. Nobody had to bring his dinner tin in as proof.","Leave the money with May until both crews arrive.","I'll wait here for the second boat.","Both crews came in together. They settled the split over a plate of onions. I managed it, though I missed my tram."],
	"traveller":["Edna Spur","A parcel with two labels","This case has been as far as Leeds and back. There’s a new label over the old one. The porter wants it gone before the last train. Would you send it on?","Read the collection stub before you send it.","There. Her married name. We can wire the old station.","The owner came before the parcels cart. That case held all the patterns for her new shop. She knew the loose catch by touch.","Hold it for a claimant. I won’t guess the address.","I'll put it behind the cage.","The owner waited two days for the inquiry. I paid for her tea when she came to collect it."],
	"searching":["Vera Lark","A letter without a forwarding address","Can I see the postmark on your letter? Our chambermaid used to sort that run. She pulled the old guest cards out to check it. If you want to speak to her, leave something with me. The desk gets touchy when the cards go missing.","Leave my address for her in a sealed envelope.","Slide it under the blue saucer. She sets the breakfast trays.","She remembered the summer bags going to a sorting shed inland. She copied its address for you. She couldn’t remember your relative’s face.","Tell her I appreciate it. She needn’t risk her job.","I'll give her your thanks.","She put the old cards away. She sends her good wishes. I haven’t asked her for anything else."],
	"pianist":["Ren Navarro","Four bars before the encore","I need somebody to take the left hand for four bars while I shift to the other stool. Just four. You can stay behind the piano lid if you like.","Sit at the bass end. Let Ren give the cue.","When my foot comes off the pedal, it’s yours.","Ren leaves your four bars in the next arrangement. The pencilled cue above them is the little mark your sister used to draw.","Mark the bass notes for the apprentice instead.","She’ll have those down before the second set.","The apprentice struck an octave too early. Ren came in with her and the audience thought they’d rehearsed it. She kept your pencilled part."],
	"nurse":["Juno Maddox","The chair on the ward landing","Mrs Bell wants to hear the match on the landing. Her son keeps speaking for her. Would you help me ask her where she wants the chair?","Ask Mrs Bell herself and wait for her answer.","Take her coat for a minute. She needs both hands to point.","Mrs Bell chose the landing. Her son sat on the step below and held the wireless wire. She stayed until the last score.","Let Juno take the bedside. Offer the son a cup of tea.","Milk first for him. I’ll speak to his mother.","With her son downstairs she asked for the landing chair herself. He’s learnt to wait until she finishes a sentence."],
	"diver":["May Salter","The tender’s sounding line","The tender snagged a chain on her last trip. Some lads want to dive for it. Can you read their sounding book? I’d like somebody who’s been below to tell them what they’re taking on.","Mark the shallow approach and tell them to wait for slack water.","Give me the pencil. I’ll go over it with the tender’s master.","They hauled the chain clear from the deck at slack water. The boy who’d volunteered to dive bought you a bag of peppermints.","Tell May you can’t take charge of another dive.","Sit here a minute. I can send for the harbour diver.","The harbour diver found a loop caught on a dead anchor. He brought a photograph back. May leaves it face down beside your cup."],
	"tailor":["Flora Wren","The coat with two ticket pockets","The scorekeeper wants her coat to hold paid tickets on one side and unpaid tickets on the other. Every tailor in town offered her a handbag. Would you look at the lining?","Baste a second pocket into the coat.","I’ll hold it up while she tries both hands.","She sorted a whole queue without taking her gloves off. There’s a second coat here, with your name pinned inside as the maker.","Give her a paper pattern to take to her own dressmaker.","I’ve brown wrapping paper in the drawer.","Her dressmaker sent the pattern back with the thumb opening half an inch wider. She wrote your name beside hers."],
	"actuary":["Marcel Finch","Cover for the unpaid gate","If the late boat fails, half the gallery may want refunds. The clerk would like to buy insurance from the man who owns the boat. You used to price risks. What would you put aside?","Reserve the boat passengers’ fares before settling the gate.","I’ll have the clerk rule a separate column.","The late boat came in after the bell. The clerk paid every passenger back. She’s kept your column for the next exhibition.","Decline the figures until the clerk counts the return tickets.","Very well. I’ll put him on the door with a pencil.","The clerk counted thirteen returns against thirty outward tickets. He changed the reserve and paid the usher who did the counting."],
	"bookie":["Mae Orr","Odds on the last deal","A sponsor wants us to read his odds before we read the scores. He says it’s practically the same information. You used to stand a book. What would you say on the wire?","Read the scores and explain whose money the odds follow.","I can fit that between the station call and the weather.","A listener wrote that she’d finally understood why the favourite shortened while the players were still at supper. Mae saved the card for you.","Leave prices off the programme altogether.","I’ll give the spare half minute to the away scorer.","The away scorer named the woman who took both aces. Her mother heard it in the next county and sent a telegram."],
	"archivist":["Julian Bellis","The blank margin","You kept the photograph that brought you back. I can give you one contact print without touching the original. Shall we keep the whole edge?","Print the margin, including the mark over the lens.","Put your finger on the tray edge. I’ll time this one.","The pale mark is on the print as well. Julian shows you a matching mark from another spool. He can account for the lens blemish. The street in your picture is still wrong.","Keep the negative in its sleeve. Sketch what we can see.","Here’s the tracing frame. Your negative stays with you.","Julian pinned the sketch beside a still of the street. The shop on the corner has a different door. Nobody has handled your negative."],
	"fitter":["Gus Vale","The apprentice’s inspection","The new lad’s been told to sign for a guard he hasn’t checked. Would you watch him inspect it, or would you sooner I took him?","Give him the lamp and let him make his own inspection.","I'll keep the counter. Call me when he’s ready to sign.","He found a loose pin on his own. Kept the bent one in his tobacco tin. He says he wants to be able to show the next lad what to look for.","Ask Gus to take him. Tell the lad why you can’t.","I’ll go with him. You can wait here until we’ve finished.","Gus took the lamp. Afterwards the lad asked whether checking a thing twice was silly. Gus told him what you’d said. He went back to check."]
}

const DECLINES := {
	"returning":["I’ve come off the rota for good, May.","Fair enough. The wharf clerk can take it.","The wharf clerk waited for both boats. He brought home as many dinner tins as he took out."],
	"traveller":["I’d rather leave the case with the parcel office.","All right. I’ll put it on the inquiry shelf.","The parcel office sent their own runner. He recognised the owner’s handwriting from the weekly parcels."],
	"pianist":["I can’t sit in with the band yet.","Of course. You can stay and listen. No one’s going to point to you.","Ren closed the gap with a bar on the high keys. She still tips the piano lid towards your usual seat."],
	"tailor":["Tell her I’m not taking commissions just now.","I’ll see if the dressmaker will call here.","The dressmaker fitted both pockets between deals. She left her address inside the hem."],
	"actuary":["I won’t put my name to the gate.","Understood. I’ll speak to the treasurer.","The treasurer kept back the whole gate overnight. The ushers collected their wages on Sunday."],
	"bookie":["Keep me off the programme, please.","I won’t put your name to a word of it.","The sponsor read his own prices in the advert break. Mae rang the station bell before and afterwards."],
	"archivist":["I’d like to keep my photograph to myself.","Put it back in your coat. We’ll leave the lamp off.","Julian has another film on the rewinder. He never asked you for a copy."],
}

# A recollection of the job the player actually finished. Even on altered
# histories it describes the protagonist’s memory, without settling what survived.
const ENDING_MEMORIES := {
	"returning":["You remember the two men signing the same berth for half a tide each. The next time you put your name on a board, you want somebody there who can ask whether the hours are right.","You remember May missing her tram over a plate of onions and a split wage. Somebody ought to put her hours on the board too.","You remember May telling you the wharf clerk counted the tins. You had thought leaving the rota would mean the berth went empty. It didn’t."],
	"traveller":["You remember the woman opening the case with one thumb on the loose catch. You were about to send it to the wrong station again. This time you had stopped to read the stub.","You remember Edna saying the owner waited two days for the case. The desk made her pay with her time. Edna found her a cup of tea at least.","You remember leaving the second label for the parcels office. Their runner knew the woman by her handwriting. Once you would have sent the case on just to get it out of sight."],
	"searching":["You remember the chambermaid’s address for the sorting shed. She could give you the route the bags took. You still have the earlier letter to read for yourself.","You remember telling Vera to leave the chambermaid alone. You can still go on looking without making somebody hand over her job in exchange for an answer."],
	"pianist":["You remember Ren lifting her foot off the pedal. Your left hand came in on time. The little cue above the bass line was the mark your sister used, but the four bars were yours.","You remember the apprentice coming in an octave high and Ren going up to meet her. Your sister would have liked hearing somebody make a new part out of that mistake.","You remember staying in your seat while Ren covered the gap. It was the first time in months you had listened to a piano all the way to the end of a tune."],
	"printer":["You remember the winner’s father buying the last six copies. The sponsor’s name was there in small type. He could have bought all six too, had he thought to come early.","You remember the woman who came for fourth place. The photograph was the largest thing on the page. Her daughter’s score was the thing she took home.","You remember how the apprentice turned those two sevens the right way up before the run. You knew what a correction like that could cost when it came a day later."],
	"nurse":["You remember Mrs Bell pointing with both hands free. Her son held the wireless wire all evening. Next time you sit at a bedside, you’ll put the question to the person in it.","You remember bringing the son his tea. Juno gave his mother enough time to ask for the chair herself. You could hear her clear across the landing."],
	"diver":["You remember the boy offering you peppermints for keeping him on deck. The chain came up at slack water. You didn’t have to set foot below the surface to get it clear.","You remember May leaving the diver’s photograph face down. Nobody at that table reached over to turn it for you."],
	"tailor":["You remember your name pinned inside the second coat. It was where a scorekeeper would see it when she reached for a paid ticket. You had once imagined that recognition needed a sign above a shop.","You remember the dressmaker’s pencilled half inch at the thumb. You had never met her, but you knew exactly why she’d made the opening wider.","You remember the address the dressmaker left in the hem. You weren’t ready to take a commission. You still knew a good pair of pockets when you saw one."],
	"actuary":["You remember the clerk putting the refunded fares in their own column. The gallery could keep its gate only after she knew who had been paid back.","You remember thirteen return tickets against thirty outward. The usher counted them before the clerk altered the reserve. This time the person who did the counting was paid for it.","You remember refusing to sign the gate figures. The treasurer waited until Sunday to pay the ushers. A blank line in somebody’s book needn’t be your obligation to fill."],
	"bookie":["You remember Mae holding up the listener’s card. The woman understood why the odds moved while the players were still at supper. It was the best thing you’d ever put on a betting slip, and you hadn’t taken a penny for it.","You remember the away scorer reading out the woman’s name. Her mother heard it a county away. There was no price attached to a hand that had already been played.","You remember Mae ringing the bell either side of the sponsor reading his prices. Anybody listening could tell when the advert ended and the results began."],
	"archivist":["You remember matching the pale mark on two pieces of film. That explained the lens. You can still look at the street in your own photograph without claiming it explains the rest.","You remember Julian pinning your tracing beside the still. The door didn’t match. You hadn’t had to give up the negative to let somebody else look.","You remember Julian putting the lamp out and taking another spool. It felt good to put the photograph back in your pocket before anyone asked to see it."],
	"fitter":["You remember the apprentice putting the bent pin in his tobacco tin. He wanted something he could show the next lad. You know which way you would hold the lamp for him now.","You remember the lad going back to check the guard a second time. Gus had told him what you said. You think of all the times an extra minute would have been worth taking."],
}

static func topic(game, actor: String, record: Dictionary) -> Array:
	if not game.persona_id().is_empty(): return []
	var origin: String = game.backstories.journal(game.profile).origin
	var spec: Array = WORK.get(origin,[])
	if spec.is_empty() or actor != spec[0]: return []
	var past: Dictionary = record.get("side_talks",{})
	var title: String = spec[1]
	if record.has("work_withdrawn"): return []
	if not past.has(title):
		if game.progress(game.state.color).cleared < 4: return []
		var options := [[spec[3],spec[4],1],[spec[6],spec[7],0]]
		if DECLINES.has(origin): options.append([DECLINES[origin][0],DECLINES[origin][1],0])
		return [title,spec[2],options,"side_talk"]
	var again := "How did it turn out? · "+title
	if past.has(again): return []
	var report: String = DECLINES[origin][2] if past[title] == 2 else spec[5] if past[title] == 0 else spec[8]
	return [again,"Did you want to hear how things turned out?",[["Yes, please.",report,0]],"side_talk"]

static func assignment(game) -> Array:
	var origin: String = game.backstories.journal(game.profile).origin
	return ["Ren Navarro","A shift on the sports page"] if origin == "printer" else WORK.get(origin,[])

static func ending_memory(game) -> String:
	if not game.persona_id().is_empty(): return ""
	var origin: String = game.backstories.journal(game.profile).origin
	var spec := assignment(game)
	if spec.is_empty(): return ""
	var contact: Dictionary = game.apartment().get("relationships",{}).get(spec[0],{})
	var follow := "Saturday’s sports page" if origin == "printer" else "How did it turn out? · "+str(spec[1])
	if not contact.get("work_notes",{}).has(follow): return ""
	var decision: int = contact.get("side_talks",{}).get(spec[1],-1)
	var memories: Array = ENDING_MEMORIES.get(origin,[])
	return memories[decision] if decision in range(memories.size()) else ""

static func journal(game) -> Dictionary:
	if not game.Ninth.active(game) or not game.persona_id().is_empty(): return {}
	var origin: String = game.backstories.journal(game.profile).origin
	var spec := assignment(game)
	if spec.is_empty(): return {}
	var actor: String = spec[0]
	var title: String = spec[1]
	var contact: Dictionary = game.apartment().get("relationships",{}).get(actor,{})
	var notes: Dictionary = contact.get("work_notes",{})
	if not notes.has(title): return {}
	var first: Array = notes[title]
	var entry := {"title":title,"requests":[],"parts":[["Night %d · %s" % [int(first[3]),actor],first[0]+"\n"+first[1]+" "+first[2]]]}
	var follow := "Saturday’s sports page" if origin == "printer" else "How did it turn out? · "+title
	if notes.has(follow):
		entry.parts.append(["Night %d · %s" % [int(notes[follow][3]),actor],notes[follow][2] if origin != "printer" else notes[follow][0]])
		entry.archived_status = "Completed"
		return entry
	if contact.has("work_withdrawn"):
		entry.parts.append(["Night %d · Your decision" % int(contact.work_withdrawn),"You left the matter with %s and chose not to ask for a report." % actor])
		entry.archived_status = "Abandoned"
		return entry
	if game.Social.refuses(game,actor) or not game.patron_available(actor) or game.Household.distant(game,actor):
		entry.objective = "%s is unavailable for a follow-up." % actor
		return entry
	var start := maxi(first[3]+1,game.apartment().night)
	if origin == "printer": start = maxi(start,contact.get("printer_issue_night",0))
	for night in range(start,start+7):
		var tonight: bool = night == game.apartment().night
		var site: String = game.NightRoster.location(game.NightRoster.bookings(game),actor) if tonight else game.NightRoster.Weekly.post(game,actor,night)
		if site.is_empty() or not game.NightRoster.Weekly.busy_reason(game,actor,night,site).is_empty(): continue
		var place := ""
		if site.begins_with("town_"):
			var address := site.trim_prefix("town_")
			if game.Town.sites.has(address) and game.Town.discovered(game,address) and game.Week.weekday(night) in game.Town.sites[address].days: place = game.Town.site(game,address).name
		else:
			for level in range(1,game.frontier()+1):
				var venue: Dictionary = game.venue_at(level)
				if venue.id == site and game.Week.open(site,night): place = venue.name
		if not place.is_empty():
			entry.objective = "Ask %s how it turned out. Their usual shift is at %s on %s." % [actor,place,game.Week.DAYS[game.Week.weekday(night)]]
			return entry
	entry.objective = "Ask %s what happened the next time you meet." % actor
	return entry
