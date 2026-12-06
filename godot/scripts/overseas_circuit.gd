extends RefCounted

const POSTAL_ID := "antwerp_under_seal"
const UPSET := "LANDRY OUT OF THE PORTS CUP"
const UPSET_COPY := "HULL, by cable. Lena Verbeeck, the Antwerp dockers’ reserve, took the semi-final from Bea Landry, 21–19. Twice Landry invited her to clear a small table. Twice Verbeeck held her ten. Landry lent her the jacket in which she met the reporters."
const INTERNATIONAL := {
	1: [
		"Ports Cup draw · HULL, by cable. Eight to contest the Cup at twenty-one up. Lena Verbeeck (Antwerp) meets Henri Blanc (Le Havre), and Bea Landry (New Orleans) meets Jules Legrand (Rouen) in the opening ties. Inês Moura (Lisbon) plays Emil Graf (Hamburg), and Rosa Costa (Genoa) plays Anne Ward (Hull) in the second sitting.",
		"Moura’s last Cup · Landry, the holder, is the bookmakers’ favourite. Her habit of sweeping a small table has cost more than one opponent a comfortable lead. Moura, twice a finalist, says this is her last Cup. The four winners meet at Hull. Lisbon has the final.",
		"Three boards by post · ANTWERP, by post. The dockers and Cloverleaf have exchanged identical deal sheets. Each captain will mark two plays against the printed cloth. There is no intervening reply. The scorer will open the packets together and compare the cards and points taken."],
	3: [
		"Verbeeck through to meet the holder · HULL, by cable. Verbeeck beat Blanc, 21–17, and Landry beat Legrand, 21–12. Blanc spent his high cards early and was left to trail into Verbeeck’s last capture. Landry had three sweeps. The Antwerp woman meets her next.",
		"Arnaud offered a purse at Lisbon · MARSEILLE, by post. The flower market beat the fruit exchange by two points in the deciding deal. Lucie Arnaud, who took both Cassinos for the flowers, has been offered a paid exhibition at the Ports Cup final. The stallholders have offered to look after her Saturday trade."],
	4: [
		"Cloverleaf leads in the postal match · ANTWERP, by post. First board to the harbour. On the second sheet our captain took Big Cassino at once. Verbeeck left the diamond ten on the cloth. A correspondent who has seen her opening notation calls it a blunder. The signed return is still on the ferry.",
		"Lisbon exhibition purse refused · MARSEILLE, by cable. Arnaud will stay at her stall. The Lisbon committee says the reserve has been sent for. It is a good purse to leave lying on the table, even for a florist in a busy week."],
	5: [
		"Moura and Costa win · HULL, by cable. Moura took the spades in the last deal to beat Graf, 21–18. Costa beat Ward, 21–16. The Genoese waited out two builds before taking the first sweep. They meet in the second semi-final.",
		"Why Arnaud stayed · MARSEILLE, by post. Our correspondent writes that the owners intend to sell the flower hall. The traders vote on a common lease the morning the Lisbon boat leaves. Arnaud holds her mother’s licence. ‘There are any number of women who can take my hand in Lisbon. There’s only one who can cast that vote.’"],
	6: [
		"Antwerp draws level under seal · CLOVERLEAF. Verbeeck’s signed return has reached the Copper Cellar. The board went to Antwerp on cards and a sweep. One board each. Ida has the original sheet behind the bar for any reader who wants to try the position before asking how it was played."],
	7: [
		UPSET + " · " + UPSET_COPY,
		"Moura by a point · HULL, by cable. Moura beat Costa, 21–20. Costa took the last of the cloth, but Lisbon already had the odd spade for majority. There will be a boat collection at the Antwerp docks for the final. Verbeeck’s supporters intend to see it in person."],
	9: [
		"Honours even by post · ANTWERP, by post. Both captains swept the third board. The postal match ends level. Verbeeck returned the harbour sheet with a book of Belgian stamps and a request for another match on the same terms.",
		"Flower hall stays open · MARSEILLE, by cable. The stallholders voted 34–29 to take a common lease. Arnaud was among the signatories. The Lisbon committee has paid a local reserve to take her exhibition. Arnaud sends word that she will play anyone who can get to her stall after closing."],
	10: [
		"Moura takes the Cup on her last crossing · LISBON, by cable. Inês Moura defeats Lena Verbeeck, 21–20. Moura was a point ahead at the last deal. Verbeeck took both majorities. Moura held a ten for Big Cassino and swept with an ace before the end. She asked Verbeeck to post the signed sheet. ‘I haven’t a hand free for the box.’"],
	14: [
		"Saturday trade at the flower hall · MARSEILLE, by post. The first Saturday under the common lease was also the market club’s first open Cassino evening. Lucie Arnaud won the sweep purse. Her daughter Camille opened the family stall that morning and kept the scores that night. A photograph goes with the harbour packet."],
}
# These dispatches follow the first Cup as the local public circuit advances.
# Keys are earned public titles, not venue names, so reordered circuits read the same story.
const SHIELD := {
	2: [
		"Dockers nominate Verbeeck for the Channel Shield · ANTWERP, by post. The dock clubs will meet over three boards, each worth one match point. The Antwerp committee had intended to invite only men with a paid club subscription. It has taken the dockers’ entry and their money, counting the two in that order.",
		"Moura to keep the book at Lisbon · LISBON, by cable. The Ports Cup winner will conduct the final count. Each scorer is to mark the deal throughout and retain a signed duplicate. Moura wants one copy made available to the crowd left at the door."],
	4: [
		"Marseille earns a place in the Shield · MARSEILLE, by cable. Arnaud beat Costa two boards to one in the visitors’ trial. Costa took both Cassinos on the last board. Arnaud had card majority and two sweeps. A collection at the flower hall will pay Arnaud’s passage and three days of relief at the stall.",
		"Antwerp to play Le Havre · The first tie is arranged for the customs hall. Blanc has asked whether the public can follow the last capture on the score sheet. The secretary promises the totals. Blanc says he was asking about the cards."],
	6: [
		"Le Havre objects to the last sweep · LE HAVRE, by cable. The third board was entered for Verbeeck by one point. Blanc says a king lay under the edge of the scorer’s slate when she called her sweep. The floor steward certified the count. Le Havre has lodged its objection and Antwerp has asked that the signed second sheet be produced.",
		"The Marseille tie stands · MARSEILLE, by cable. Arnaud beat Ward two boards to one in the other half of the draw. The final is held over until the committee disposes of the protest. Arnaud’s substitute at the flower stall has asked what wages are payable for the extra day."],
	8: [
		"Committee orders a fresh deciding board · HULL, by cable. The primary sheet called a sweep. The duplicate listed a king left on the cloth. The committee could establish neither the king’s position when played nor a common count. The first two boards stand. The third will be played again. Both sheets have been posted at the door.",
		"Verbeeck will play again · ANTWERP, by post. The dockers voted to seek the purse as entered. Verbeeck wired her acceptance of the replay before the vote reached the secretary. ‘I mean to win the board Blanc sat down to play.’"],
	10: [
		"Verbeeck wins the replay on cards · LE HAVRE, by cable. In the third board Verbeeck took card majority and Little Cassino, and allowed no sweep. Blanc signed both sheets. He was still at the rail when the duplicate went up. Verbeeck goes to Lisbon to meet Arnaud.",
		"The score outside the ground · LISBON, by post. Moura has fixed a board at the side entrance. The final’s running totals will be chalked on it after each deal. She has paid for the board out of the fee normally allowed for her own seat."],
	11: [
		"Arnaud carries off the Channel Shield · LISBON, by cable. Arnaud beat Verbeeck two boards to one. Verbeeck took the first on spades. On the third Arnaud let the diamond ten lie, made a build of ten and took both with her club ten. The Antwerp gallery had seen the play before. The score inside and the board at the door agreed.",
		"A place for the duplicate · LISBON, by post. Arnaud will pay her relief at the hall from the purse and keep the stall through the winter. The dockers’ committee has sent for a photograph of the final score to hang beside the disputed sheet. The harbour desk will continue to print the signed counts it receives."],
	12: [
		"Moura’s last count goes to the printers · LISBON, by post. The Shield clubs will print their two signed sheets side by side where the scores differ. Moura declined the chair for the next season. She took a dozen subscription forms to the quay, where the readers who watched the final from the street have started a club."],
}

const DEDICATION := "From the dance hall in New Orleans, for the drummer at the Blue Note, who knows where to come in this time."

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("overseas",{})

static func night(game) -> int:
	# Resting and completing public deals are independent ways to reach a fixture date.
	@warning_ignore("integer_division")
	var match_day: int = 1 + int(book(game).get("deals",0)) / 2
	return maxi(match_day,int(game.apartment().night))

static func count_deal(game) -> void:
	if game.Following.enabled(game):
		var w := book(game)
		w.deals = int(w.get("deals",0))+1

static func last_dispatch(series: Dictionary, through: int) -> int:
	var latest := 0
	for date: int in series:
		if date <= through: latest = maxi(latest,date)
	return latest

static func shield_progress(game) -> int:
	return last_dispatch(SHIELD,game.tailor_progress()) if night(game) >= 10 else 0

static func latest_cables(game) -> Array:
	var shield := shield_progress(game)
	if shield > 0: return SHIELD[shield]
	return INTERNATIONAL[last_dispatch(INTERNATIONAL,night(game))]

static func reports(series: Dictionary, through: int) -> Array:
	var lines := []
	var dates := series.keys()
	dates.sort()
	dates.reverse()
	for date: int in dates:
		if date <= through: lines.append_array(series[date])
	return lines

static func sync(game) -> bool:
	if not game.Following.enabled(game): return false
	var h: Dictionary = game.apartment()
	var w := book(game)
	var changed := false
	if night(game) >= 6 and not h.mail.has("antwerp_sheet"):
		h.mail.antwerp_sheet = ["Postal Cassino · The second packet","Dear harbour player, Ida has my signed sheet at the Copper Cellar bar. Play our two-card position before you read the count. The diamond ten was there for both of us. — Lena Verbeeck"]
		changed = true
	if night(game) >= 14 and not h.mail.has("marseille_shutters"):
		h.mail.marseille_shutters = ["Marseille · First morning of the lease","Camille reached the shutter catch herself this time. I've put the photograph in with this letter. Please give my regards to the people who reported the vote. — Lucie Arnaud"]
		changed = true
	if dedication_due(game) and not h.mail.has("orleans_request"):
		h.mail.orleans_request = ["A postcard for the bandstand","Otto says you were there the night we disagreed over the break. Tune the apartment wireless to WQAY, Quayside Rag. Our dance hall has sent them a record, with a few words for the house drummer. — Odette Bell"]
		changed = true
	if w.has("cutting") and night(game) > w.cutting.night and not h.mail.has("foreign_front"):
		h.mail.foreign_front = ["From Antwerp · The morning front page","Ida encloses a folded copy of the Antwerp sporting daily. The compositor has set your result across the top in his largest type."]
		changed = true
	return changed

static func title(game,report: Dictionary) -> void:
	var w := book(game)
	if game.state.level >= 9 and not w.has("cutting"):
		w.cutting = {"night":night(game),"headline":report.headline,"copy":report.report}

static func priority(game) -> bool:
	return night(game) >= 7 and night(game) < 10 and not book(game).has("upset_printed")

static func bandstand(game) -> bool:
	return game.Following.enabled(game) and not game.match_in_progress() and game.venue().id == "jazz" and game.patron_available("Odette Bell") and game.at_night_post("Odette Bell","jazz") and not game.NightRoster.Weekly.busy_reason(game,"Odette Bell",game.apartment().night,"jazz").is_empty()

static func hear_set(game) -> bool:
	if not bandstand(game): return false
	var w := book(game)
	if w.has("heard_set"): return true
	w.heard_set = night(game)
	if game.save() == OK: return true
	w.erase("heard_set")
	game.capture_snapshot()
	return false

static func dedication_due(game) -> bool:
	if not game.Following.enabled(game): return false
	var w := book(game)
	return w.has("heard_set") and night(game) >= w.heard_set + 2 and not w.has("broadcast")

static func edition(series: Dictionary, through: int) -> Array:
	var date := last_dispatch(series,through)
	if date == 0: return []
	var dispatches: Array = series[date]
	var lead: PackedStringArray = dispatches.front().split(" · ",true,1)
	var other: String = dispatches[1] if dispatches.size() > 1 else series[last_dispatch(series,date-1)].back()
	var sidebar := other.split(" · ",true,1)
	return [lead[0],lead[1],sidebar[0],sidebar[1],"SEA POST. Match sheets travel flat. Please keep flower stems out of the sporting mailbag."]
