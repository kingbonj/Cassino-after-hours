extends RefCounted

# Headline, city desk, sports wire, player profile, advertisement.
const EDITIONS = {
	"cellar": [
		"Six streets share one score slate",
		"The Copper Cellar has turned its chalkboard towards the steps. Bell reads each result twice so the baker’s boy can carry it uphill. Yesterday the boy got a sweep wrong and six streets sent him back.",
		"Antwerp and Cloverleaf will play three boards of Cassino by post. Both captains are to play from the same printed cloth. The scorer has asked the docks to leave the seals alone.",
		"Ada Finch learnt to count spades while sorting buttons for a shirtmaker. Asked what she bought with her first purse, the Harbour Plate holder said, ‘My sister’s Saturday off.’",
		"DAMP BOOTS? Kersey will sole them while you play. Extra charge if you come back early to tell him about your hand."],
	"boiler": [
		"Stokers clock off with a shift still owing",
		"A whole watch at the Boiler Room has found Sunday ruled out of its paybook. The men have pinned their dinner tickets to the coal scales. Each bears Sunday’s date and a stain of the same very poor gravy.",
		"The railway has lent the Plate desk a telephone line. Porters will chalk the Finch–Mercer score beneath the departures. Passengers are asked to leave a little room for the trains.",
		"Rose Mercer, the East Stairs challenger, used to deal on an upturned wash tub. Her mother still brings the tub to finals. It saves paying for a second seat.",
		"FITZ’S FIREPROOF CUFFS. Tested by three stokers and one gentleman who irons his shirts while wearing them."],
	"billiards": [
		"Cue chalk settles a question of inches",
		"The Green Rail’s corner table slopes towards the street. A billiard ball crossed it in forty seconds before the rent inspector. The landlord blames the ball. Tonight’s card fixtures will proceed on the level end.",
		"Lyon took the printers’ cup by a single sweep. Our wire operator received the last capture four times and the final score once, collect.",
		"Printers’ champion Elsie Pike reads the score upside down. Years of setting the late results in lead left her quicker on the far side of a table.",
		"GREEN BAIZE OFFCUTS. Fine for lining drawers. Unsuited to waistcoats unless you enjoy strangers chalking your lapels."],
	"lock-in": [
		"Relief kitchen buys back its own spoons",
		"Spoons pawned to keep the Blind Door kitchen open have gone on sale as sporting souvenirs. A woman at the hatch recognised her wedding initials. She paid a penny for the spoon and served sixty suppers with it.",
		"The kitchens’ league will keep a supper hot for both finalists. Last year the winner ate at nine and the runner-up had to scrape the saucepan.",
		"East Stairs winner Mercer’s first trophy was a tin spoon. ‘Still the only cup I’ve won you can eat a boiled egg with,’ she told our man.",
		"WANTED: QUIET HINGE. Samples may be demonstrated after closing. Kindly refrain from knocking."],
	"speakeasy": [
		"Florist sells out of sympathy lilies",
		"Customers bound for the Paper Lantern have bought so many single lilies that the florist owes a wreath to a perfectly respectable funeral. The family will accept carnations. They have declined six complimentary seats.",
		"Marseille’s flower market beat the fruit exchange at Cassino. The losing captain sent oranges. The winners sent their regards and kept the flowers for paying customers.",
		"Lucie Arnaud, market champion, wraps each prize in yesterday’s prices before she carries it home. Her father once sold a silver cup as a vase.",
		"SAY IT WITH FLOWERS. Please tell us what you mean first. Last week’s misunderstanding required a magistrate."],
	"jazz": [
		"Blue Note band grants the harbour one silent bar",
		"The bandleader will leave a bar of silence for the wireless score. At rehearsal the drummer came in early. From the street, three voices corrected him in excellent time.",
		"New Orleans cables that the river pilots won the night crews’ rubber. The waterfront heard the whistles before the score reached the sports desk.",
		"Pilot champion Bea Landry learnt Cassino on a ferry landing. She still shuffles with her elbows tucked in. ‘There was room for me or my elbows on that bench.’",
		"TRUMPET LESSONS by correspondence. First lesson, how to open the case. Neighbours may subscribe to have the remaining lessons withheld."],
	"carriage": [
		"One more dinner than passengers aboard",
		"The Night Mail steward served broth to every occupied berth and fetched an empty plate from a locked compartment. The company wants him charged for the portion. His union would like to know who washed the spoon.",
		"The cross-Channel railway final finished on the ferry deck. Both captains signed the score before landfall, saving the league a long argument over whose county had won.",
		"Railway champion Alf Reed carries two watches. One keeps harbour time. The other stopped at his first final and, he says, has shown the right moment ever since.",
		"SEA LEGS SUPPLIED. Folding stools, fourpence a crossing. Customers supply their own dignity on rising."],
	"salon": [
		"Gallery seats bought for women who stitched them",
		"A subscription has reserved the front row at the Velvet Salon for its upholsterers. One seamstress tried her seat, took a needle from her hat and asked everyone to stand up again.",
		"Vienna’s ladies’ club requests a return fixture on plain cloth. A visiting scorer counted four embroidered spades before anyone noticed.",
		"Viennese champion Lotte Weiss keeps her first losing score in her evening bag. Her winning slips went to the dressmaker against the price of the bag.",
		"WHITE GLOVES CLEANED overnight. We cannot remove an acquaintance acquired while wearing them."],
	"casino": [
		"Palace lamps burn through the harbour blackout",
		"The Glass Palace Floor finished its evening deal in full light while families downhill ate by candle. The works committee has requested the meter book. The Palace sent a handsome photograph of the lamps.",
		"The international press bench is full. Lisbon’s correspondent has rented a cab outside and engaged the driver’s daughter to run the scores. She negotiated a penny per sweep.",
		"Finch scarcely looks up when the flashbulbs go. Her first paying exhibition was held in a photographer’s window and the same family sat for six portraits before the last trickle of spectators went home.",
		"PALACE FIELD GLASSES. See the champion’s cufflinks from the cheap seats. For the cards, please buy a better ticket."],
	"penthouse": [
		"City asks who ordered the extra midnight",
		"Three roof clocks below the Observatory struck again at twelve past. The winder found a strip of black ribbon tied round each hammer. All three lengths had been cut with pinking shears.",
		"The rooftop clubs played their signal-lamp fixture in thick fog. The result arrived downstairs by lift, written on the reverse of a bill for electric current.",
		"Signals champion Inez Ward learnt her lamp alphabet from her father. She flashes him the score from the roof; he answers from the quay when he can find his spectacles.",
		"TELESCOPES RE-SILVERED. A clear view of Saturn guaranteed on clear nights. Cloud complaints go upstairs."],
	"vault": [
		"Flood fund pays rent on a drowned address",
		"Counting Room vouchers show weekly rent for a street lost under the quay. The collector brings the money in a dry envelope. Asked for his tenant’s name, he requested that we print our question in the small ads.",
		"The bookkeepers’ league orders a replay after both scorers rounded their totals to the nearest ten. Admission slips from the first match will buy a seat at the second.",
		"Mutual Society champion Mina Lowe signs her scores in violet. Her old cash office issued violet ink for money paid and black for money owed. ‘I like to come home in violet.’",
		"LOST: brass cashbox, empty. Finder may keep contents. Owner would appreciate the box."],
	"host": [
		"A place laid for the absent scorekeeper",
		"A supper tray went up to the Host’s Room with an extra napkin folded into a little fish. A washerwoman in the yard asked for it by name. The steward shut the window before she could finish.",
		"Listeners as far inland as the salt works have sent stamped envelopes for the last table’s score. The postmistress is saving the largest stamp for her grandson.",
		"Mercer once stayed after an exhibition to teach the hall cleaner a build. The cleaner wrote to say he had beaten his daughter. The daughter has written separately to demand a rematch.",
		"PORTRAITS WHILE YOU WAIT. Families wishing to look distinguished are advised to settle who pays before sitting."],
	"lantern_extra": [
		"Play suspended at the Paper Lantern",
		"Three intruders searched the florist’s downstairs room during the evening Cassino fixture. The till was untouched. A guest heard someone ask for a blue slip. Police have taken the guest book for examination.",
		"The sports desk has struck the Lantern score from tonight’s results. The scorer signed across the folded hands. Bets already laid will stand when play resumes.",
		"Ada Finch once spent an entire rain delay minding two sealed hands. Asked whether she peeked, she said the difficulty was finding someone to hold her tea.",
		"BOOKS REBOUND. Loose leaves sewn in while you wait. Customers must supply their own explanation for missing pages."],
	"lantern_ninth": [
		"Play suspended at the Paper Lantern",
		"Masked intruders searched the florist’s downstairs room during the evening Cassino fixture. Hester Bloom says they asked for material from a whaling expedition. The till was untouched.",
		"The scorer sealed the unfinished hand across the fold. No result will be published until the match resumes.",
		"Ada Finch once spent an entire rain delay minding two sealed hands. Asked whether she peeked, she said the difficulty was finding someone to hold her tea.",
		"BOOKS REBOUND. Loose leaves sewn in while you wait."],
	"ninth_exposure": [
		"Ren names the organisers of the Palace experiment",
		"The patrons commissioned private experiments using material brought back by the whaling ship Meridian. The Gazette has heard from people whose families suffered after the original tournament.",
		"Asked for a reply before the late edition, the Palace directors declined to comment.",
		"The sporting results still stand as recorded by the table scorers.",
		"Copies of the report are available at the press office."],
	"ninth_research": [
		"Palace records and diagrams published",
		"Ren’s report identifies the original patrons and publishes the surviving diagrams.",
		"Wires from collectors and scholars have asked to borrow the Meridian plates.",
		"A bookseller has announced a meeting to discuss a reconstruction of the tournament.",
		"The press office has ordered another run."],
	"service_stair": [
		"Keeper calls for witnesses to a missing hour",
		"At the foot of the quay stair the brass clock has worn a second notch between twelve and one. Last night six people in identical oilskins queued to set their watches by it. None took the ferry.",
		"The tide pilots have postponed their pairs final. The two legs must be played on different tides, and the pilots cannot agree that the first tide has gone out.",
		"Pilot Landry can cut a pack on a rolling deck. She once refused to repeat the feat for a photographer until he secured the boy holding his tripod.",
		"OILSKINS MENDED. Please empty pockets of winkles before leaving garments on the counter."],
	"tide_observatory": [
		"Lights answer from beyond the causeway",
		"From the Tide Observatory came six lights, one after another. Six answers showed beneath still water. Our photographer brought back a plate of the waiting crowd. Every face is turned towards the camera except his own.",
		"Tonight the harbour wireless will keep the sports wavelength clear. At the fish market even the ice man has put his tally down to listen.",
		"We asked Finch what she would tell a player going alone to an unfamiliar table. ‘Find out who’s keeping score. Then find out who taught them.’ She folded our notebook shut.",
		"SMALL HOURS BREAKFAST. The kettle stays on until the boats come home. On this occasion the house will stand the bill."]
}

# Private letters from spectators, written after the first public title at their venue.
const LETTERS := {
	"cellar":["From the boy on the steps","I got to carry your result up the hill. Mr Kersey wanted to know who won before he'd let me past with his supper. This is the first letter I've ever sent with my own stamp. — Arthur"],
	"boiler":["A note on a dinner ticket","We knocked your score down the steam pipe to the night shift. Took us three goes. Somebody downstairs kept knocking back for an encore. — Len and the pump crew"],
	"billiards":["Chalk on the envelope","My sister and I played your fixture again on the kitchen table. She insisted on being you. I'm the eldest and I still lost the argument. — Winnie"],
	"lock-in":["The kitchen's other slate","We put your name on the pudding slate when the result came in. For half an hour people kept coming up and ordering one. Cook says you're welcome any Thursday. — Mrs Bale"],
	"speakeasy":["A flower pressed flat","I sell buttonholes upstairs. When word of your win came up, a gentleman bought my last carnation and asked me to send it on. He paid the postage too. — Cora"],
	"jazz":["A request from the piano stool","I tried to work your name into the last chorus. It's a mercy you couldn't hear what I rhymed it with. Lovely game. — Sid, relief pianist"],
	"carriage":["Postmarked on the train","I usually sleep through the last stop. Tonight two complete strangers sat with me reconstructing your deal and we all three missed it. Worth the walk. — May on the milk run"],
	"salon":["On the back of a seating plan","I stitched seat fourteen and never sat in it till tonight. I picked a good night to see my first match. I've pencilled the date beneath the cushion. — Frances"],
	"casino":["A penny stamp from uphill","The papers came off the press too late for Father's round, so I took your result up myself. He'd left a lamp burning for me. We've followed you since the small rooms. — Alfie"],
	"penthouse":["From a window below the roof","My wife heard the result on our neighbour's wireless before I could read it off the lamps. She let me finish spelling your name anyway. Congratulations from both of us. — The Wards"],
	"vault":["Balanced, in violet ink","I have spent forty years checking other people's arithmetic. Tonight I brought a pencil to the Counting Room and forgot to take it out of my pocket. Thank you for the evening. — E. Lowe"],
	"host":["A whole street signs","We put a wireless on the sill and opened the window. By the final count even the baby had stopped crying. There's no room to sign us all, so please accept the street. — East Stair, numbers 2 through 31"]
}

const RETURN_POST := {
	"orange":"Arthur here. I still carry the results uphill, only now I have a bicycle. I rang the bell all the way home.",
	"yellow":"We took a vote at the pumps. Whoever guessed the winning margin got to knock it down the pipe. Nobody guessed right, so we all knocked. — Len",
	"green":"My sister let me play as you this time. She still beat me. I should like the papers to look into this. — Winnie",
	"blue":"I saved you a carnation. My young man says you must have a greenhouse full by now. I told him to buy me my own flowers and leave yours alone. — Cora",
	"indigo":"You remember the pianist with the terrible rhymes? I played an instrumental for you tonight. The band sends its thanks. — Sid",
	"violet":"We got off at the right stop tonight, then stood on the platform for another hour talking about the final. — May",
	"black":"Seat fourteen's gone soft again. I ought to know. I haven't missed one of your finals since the first. — Frances",
	"white":"Father's given me the whole uphill paper round. I put your scores on the outside of the fold for him, same as always. — Alfie",
	"secret":"The baby whose name wouldn't fit on our first letter has put a thumbprint on this one. Still the same wireless, still the same sill. — East Stair"
}

const WITNESS_WIRE := {
	"milo": {"backed":"The brewery says the broken crate will come off its own account.", "exposed":"At the loading door, Milo’s name is off the unloading rota."},
	"agnes": {"backed":"Works notice. An independent pump trial will be held in the lower yard.", "exposed":"The lower yard gates are closed. A condemnation notice is posted on the pump."},
	"elspeth": {"backed":"A notice on the kitchen door invites anyone to Wednesday supper. You can come straight from your shift."},
	"otto": {"exposed":"The committee’s revised pension roll excludes the Sunday dealers."},
	"ida": {"backed":"Ring news. The novice is on the licensed card again.", "exposed":"The novice is off the licensed card. A different boy is down for the next bout."},
	"bea": {"backed":"The post office confirms that the night round will continue.", "exposed":"The night postal round is going out to tender at the Palace."},
	"ren": {"backed":"Our reporter at the benefit heard Ren sing the disputed verse, right through to the last line."},
	"edwin": {"backed":"A second clock is up at the station. Night workers can take a disputed quarter-hour to the time office.", "exposed":"The regulator at the station is now under lock. Our man on the platform saw the fitter turn the key."},
	"silas": {"backed":"Notice to shipping. Two keepers are on the bar for the next safe tide.", "exposed":"Notice to shipping. The old bar light is now on the pleasure pier."},
	"hollis": {"exposed":"The auctioneer’s bill lists a consignment of relief blankets."},
	"juno": {"backed":"The ward superintendent says bed seven is back in service."},
	"vera": {"exposed":"The hotel confirms it handed over its register. The desk declined to give out any guest names."},
	"moss": {"backed":"Breakfast tickets are being honoured at the early kitchen.", "exposed":"Our man on the quay found the kitchen shutters down at dawn."},
	"cress": {"backed":"At the courthouse, Cress demonstrated the trick before the bench. The widows are to get their deposits back."},
	"iris": {"backed":"The amended land register now lists two households.", "exposed":"Bricklayers have closed the second doorway. The fresh mortar is still visible from the street."},
	"odette": {"backed":"The cabinet stood open at the hearing. The assistant gave evidence in her own name."},
	"marnie": {"backed":"The salvage court awarded the lighter to the families and ordered payment to the crew.", "exposed":"The lighter is in the breaker’s yard. The fees are to come out of the scrap."},
	"gideon": {"backed":"At the club tonight Gideon demonstrated the cuff switch to the members.", "exposed":"The club has posted a notice barring an apprentice. The accusation is the club’s."},
	"nell": {"backed":"The late bus is on the timetable again. The last departure covers the kitchen shift."},
	"mara": {"backed":"On the kitchen noticeboard tonight, hot supper from the hatch after midnight.", "exposed":"The hatch has posted new hours. The shutters come down at ten."},
	"iona": {"backed":"The washhouse remains on the new street plan.", "exposed":"A foreclosure notice has gone up outside the washhouse."},
	"june": {"backed":"June’s partner remains on the licensed bill.", "exposed":"June’s partner has withdrawn from the bill. The porter gave no comment."},
	"quinn": {"backed":"The new public plan is up. It shows both exits. Tenants can inspect it at the town office."},
	"alice_dyer": {"exposed":"The shipping company has printed a passenger’s name. This desk has been unable to confirm the entry."},
	"ruth_dyer": {"backed":"The laundry licence is on display again. Orders can be taken from Monday’s round."},
	"suri": {"backed":"Our copy of the new edition carries the dated rent correction.", "exposed":"A padlock is on the print shop door. There was no edition from that press tonight."}
}

static func witness_bulletin(id: String, ending: String) -> String:
	return WITNESS_WIRE.get(id, {}).get(ending, "")

static func record_title(game, room: Dictionary, winner: Dictionary) -> void:
	var home: Dictionary = game.apartment()
	var name: String = game.persona_name()
	var desk_name := "The local challenger" if name == "You" else name
	var key := "terrace_"+str(room.id)
	if game.Ninth.active(game) and game.tailor_progress() <= 1 and not home.mail.has("first") and not home.has("first_title_post_night"):
		home.first_title_post_night = home.night
	if not home.mail.has(key) and not home.get("waiting_post",{}).has(key):
		var note: Array = LETTERS[room.id]
		if game.Ninth.active(game) and room.id == "boiler" and game.circuit_person("Len").status != "alive":
			note = ["A note on a dinner ticket","We knocked your score down the steam pipe to the night shift. Took us three goes. — The pump crew"]
		game.EveningPost.send(game,key,["Fan mail · "+note[0],("To the winner at "+str(room.name) if name == "You" else "Dear "+name)+",\n\n"+note[1]])
	elif game.state.level == game.LEVELS and RETURN_POST.has(game.state.color) and not home.mail.has("terrace_final_"+str(game.state.color)):
		var circuit: String = game.color(game.state.color).name
		var note: String = RETURN_POST[game.state.color]
		if game.Ninth.active(game) and game.state.color == "yellow" and game.circuit_person("Len").status != "alive":
			note = "We chalked our guesses up by the pump. The nearest was three out. We gave the lad on his first shift the hammer and let him knock the score through. — The pump crew"
		home.mail["terrace_final_"+str(game.state.color)] = ["Fan mail · After the "+circuit+" final","Congratulations on the "+circuit+" circuit.\n\n"+note]
	var runner: Dictionary = game.state.standings[1]
	var parts: Dictionary = winner.parts
	var count := "%d–%d" % [winner.points,runner.points]
	var deck: String = game.color(game.state.color).name
	game.Harbour.book(game).get_or_add("titles",{})[room.id] = {"winner":desk_name,"rival":runner.name,"score":count}
	home.sports_copy = {
		"id":"result_%s_%s" % [game.state.color,room.id],
		"headline":"%s wins at %s" % [desk_name,room.name],
		"report":"%s finished ahead of %s, %s, in the %s circuit title deal at %s." % [desk_name,runner.name,count,deck,room.name],
		"scorecard":"%s   %d     ·     %s   %d" % [desk_name,winner.points,runner.name,runner.points],
		"count":"Scoring cards and bonuses: %d. Card majority: %d. Spades: %d. Sweeps: %d." % [parts.specials,parts.cards,parts.spades,parts.sweeps]
	}

	game.Overseas.title(game,home.sports_copy)

static func articles(site: String) -> Array:
	if site.begins_with("festival/"): return preload("res://scripts/festivals.gd").paper(site)
	if site.contains("/"): site = site.get_slice("/",0)
	var overseas := preload("res://scripts/overseas_circuit.gd")
	if site.begins_with("overseas_shield_"): return overseas.edition(overseas.SHIELD,int(site.trim_prefix("overseas_shield_")))
	if site.begins_with("overseas_"): return overseas.edition(overseas.INTERNATIONAL,int(site.trim_prefix("overseas_")))
	if site == "laundry_fixture": return preload("res://scripts/harbour_life.gd").FIXTURE
	if site == "letters_extra":
		return ["Readers claim a column of their own","The compositor turned the shipping list sideways and found room for the harbour's arguments about Cassino. Signed correspondence is printed on the Harbour Page.","Agnes Fell has lent the desk a clean slate for illustrating disputed captures. It must be back at the ground before the next fixture.","The scorekeeper buys her own chalk. She says the schoolroom kind travels best in a coat pocket.","PENCILS CUT TO LENGTH. Bring your pocket for a fitting."]
	return EDITIONS.get(site,[])

static func ladder_editions(game) -> Array:
	var run: Dictionary = game.Ladder.book(game)
	var titles_by_night := {}
	for site: String in run.titles:
		var title: Dictionary = run.titles[site]
		titles_by_night[int(title.night)] = site
	var issues := [{"night":1,"site":"cellar","result":{},"notices":[],"titles":0,"asylum":false}]
	for bulletin: Dictionary in run.bulletins:
		var night := int(bulletin.night)
		var issue: Dictionary = issues.back()
		if issues.size() == 1 or issue.night != night:
			issue = {"night":night,"site":issue.site,"result":{},"notices":[],"titles":issue.titles,"asylum":issue.asylum}
			issues.append(issue)
		var report: Dictionary = bulletin.get("match_report",{})
		var festival := ladder_notice_id(game,bulletin)
		if not report.is_empty() or (festival.is_empty() and titles_by_night.has(night) and issue.result.is_empty()):
			issue.site = report.get("site",titles_by_night.get(night,issue.site))
			issue.result = bulletin
			if issue.site == "asylum": issue.asylum = true
			else: issue.titles += 1
		else:
			if festival.is_empty():
				issue.notices.append(bulletin)
			else:
				var event: Dictionary = game.Festivals.catalogue()[festival]
				var programme: String = event.get("ladder_programme",event.programme)
				var puzzle := " Solve the Cassino puzzle at the festival to win the "+str(event.souvenir[0]).to_lower()+"."
				issue.notices.append(bulletin.merged({"festival":festival,"text":programme+puzzle},true))
	return issues

static func ladder_notice_id(game, bulletin: Dictionary) -> String:
	var events: Dictionary = game.Festivals.catalogue()
	var festival: String = bulletin.get("festival","")
	if events.has(festival): return festival
	# Older careers identify the notice by its printed headline.
	if not bulletin.has("match_report") and not bulletin.has("scorecard"):
		for id: String in events:
			if bulletin.headline == events[id].headline: return id
	return ""

static func ladder_cables(game, issue: Dictionary) -> Array:
	const CUP_DATES := [1,3,4,5,7,9,10]
	const SHIELD_ROUNDS := {
		"carriage":2,"salon":4,"casino":6,"penthouse":8,"vault":10,"scarlet_ring":11,"host":12,
	}
	const POSTAL_HEADLINES := ["Three boards by post","Cloverleaf leads in the postal match",
		"Antwerp draws level under seal","Honours even by post"]
	var titles: int = issue.titles
	var cup_day: int = 14 if issue.asylum else CUP_DATES[mini(titles,6)]
	var cup: Array = game.Overseas.reports(game.Overseas.INTERNATIONAL,cup_day)
	var shield: int = SHIELD_ROUNDS.get(issue.site,0)
	var cables: Array = game.Overseas.reports(game.Overseas.SHIELD,shield) if shield > 0 else []
	cables.append_array(cup.filter(func(dispatch: String): return dispatch.get_slice(" · ",0) not in POSTAL_HEADLINES))
	return cables

static func sync(game) -> bool:
	if not game.story_available() or game.revisit_level > 0 or game.state.get("practice", false):
		return false
	var home: Dictionary = game.apartment()
	var news: Dictionary = home.get_or_add("gazette", {"issued":[], "archive":{}, "pending":""})
	var addresses: Array = []
	for level in range(1, game.LEVELS + 1):
		if not game.ticket(level).is_empty():
			addresses.append(game.venue_at(level).id)
	var tide: Dictionary = game.Tide.book(game)
	if tide.steps[2] >= 4: addresses.append("service_stair")
	if tide.egg: addresses.append("tide_observatory")
	if game.Ninth.active(game):
		if game.Ninth.raid_known(game): addresses.append(game.Ninth.edition_key(game,"lantern_ninth"))
	elif home.has("lantern_raid_night"): addresses.append("lantern_extra")
	if game.Ninth.active(game) and game.Ninth.record(game).has("ending"):
		var publication: String = game.Ninth.record(game).get("publication","none")
		if publication != "none":
			var edition := "ninth_research" if publication == "research" else "ninth_exposure"
			addresses.append(game.Ninth.edition_key(game,edition))
	var changed := false
	for site in addresses:
		if site in news.issued: continue
		news.issued.append(site)
		news.pending = site
		changed = true
	var life: Dictionary = game.Harbour.book(game)
	var fixture_due := life.has("elsie_night") and not life.has("notice_printed")
	var report: Dictionary = home.get("sports_copy",{})
	if not report.is_empty():
		if not changed:
			news.issued.append(report.id)
			news.pending = report.id
		home.erase("sports_copy")
		changed = true
	var response_due: bool = life.has("reply") and not life.has("in_print") and home.night > life.reply_night
	if not changed and (fixture_due or response_due) and news.pending == "":
		news.pending = "laundry_fixture" if fixture_due else "letters_extra"
		news.issued.append(news.pending)
		changed = true
	var day: int = game.Overseas.night(game)
	var world: Dictionary = game.Overseas.book(game)
	var last_extra: int = game.Overseas.last_dispatch(game.Overseas.INTERNATIONAL,day)
	var shield: int = game.Overseas.shield_progress(game)
	if not changed and news.pending == "":
		for address in game.Festivals.due(game):
			if address in news.issued: continue
			news.pending = address
			news.issued.append(address)
			changed = true
			break
	if not changed:
		var extra := ""
		if shield > int(world.get("shield_edition",0)):
			extra = "overseas_shield_"+str(shield)
		elif last_extra > maxi(1,int(world.get("edition",0))):
			extra = "overseas_"+str(last_extra)
		if extra != "":
			news.pending = extra
			if extra not in news.issued: news.issued.append(extra)
			changed = true
	if changed:
		world.edition = maxi(last_extra,int(world.get("edition",0)))
		world.shield_edition = maxi(shield,int(world.get("shield_edition",0)))
		news.overseas_day = day
		news.overseas_shield = shield
		news.overseas_cutting = home.mail.has("foreign_front")
		news.column_week = preload("res://scripts/gazette_deal.gd").week(home.night)
		news.overseas_lead = game.Overseas.priority(game) and not str(news.pending).get_slice("/",0) in ["festival","lantern_extra","lantern_ninth","tide_observatory","service_stair","ninth_exposure","ninth_research"]
		if news.overseas_lead: world.upset_printed = true
		if fixture_due: life.notice_printed = true
		news.harbour = game.Harbour.snapshot(game,news.issued.size())
		if str(news.pending).get_slice("/",0) in ["ninth_exposure","ninth_research"] and game.Ninth.palace_source_named(game):
			news.harbour.lines.push_front("On the record · I gave the Gazette my account of the Palace experiment. I stand by it. — "+str(game.Ninth.record(game).palace_signature))
		var railway: String = game.NightMail.press_copy(game)
		if railway!="" and not news.get("printed_railway_cup",false):
			news.harbour.lines.append("Sports desk · "+railway)
			news.printed_railway_cup=true
		var loft: Dictionary = home.get("salters_loft",{})
		if loft.has("gift") and not loft.has("printed"):
			news.harbour.lines.append("Local notices · Salter’s Draw Poker Rooms have closed. "+str(game.SailLoft.OUTCOMES[loft.choice][2]))
			loft.printed = true
		if life.has("reply") and news.issued.size() > life.reply_issue and not life.has("in_print"): life.in_print = news.pending
		news.local_result = report
		news.rail = []
		news.wire = ""
		if news.pending == report.get("id",""): return true
		if home.mail.has("arches_pass") and not news.get("printed_rail", false):
			var choice: String = game.Evening.book(game).get("choice","")
			if game.Evening.RAIL_DESK.has(choice):
				news.rail = game.Evening.RAIL_DESK[choice].duplicate()
				news.printed_rail = true
		var latest: String = home.get("upset_wire", {}).get("line", "")
		if not latest.is_empty() and latest != news.get("printed_upset", ""):
			news.wire = latest
			news.printed_upset = latest
		elif game.Evening.book(game).has("final") and not news.get("printed_plate", false):
			news.wire = game.Evening.RESULT
			news.printed_plate = true
	return changed

static func collect(news: Dictionary, address := "") -> void:
	var site: String = news.get("pending","") if address.is_empty() else address
	if site.is_empty(): return
	if news.archive.has(site):
		if site == news.pending: news.pending = ""
		return
	news.archive[site] = {"wire":news.get("wire",""), "rail":news.get("rail",[]).duplicate(), "local_result":news.get("local_result",{}).duplicate(),"harbour":news.get("harbour",{}).duplicate(true),"overseas_day":news.get("overseas_day",0),"overseas_lead":news.get("overseas_lead",false)}
	news.archive[site].overseas_shield = news.get("overseas_shield",0)
	news.archive[site].overseas_cutting = news.get("overseas_cutting",false)
	if news.has("column_week"): news.archive[site].column_week = news.column_week
	if not site in news.issued: news.issued.append(site)
	if site == news.pending: news.pending = ""
