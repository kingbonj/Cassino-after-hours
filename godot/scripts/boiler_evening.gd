extends RefCounted

const PREVIEW := "Harbour Plate final. Defending champion Ada Finch has twenty; Rose Mercer of the East Stairs has nineteen. The telephone man at ringside is standing on his chair."
const RESULT := "Finch retains the Harbour Plate, 21–19. Mercer left the two of spades on the cloth. Finch had the other two ready. Little Cassino settled it."
const PUNCH := "Passengers get a round punch. Luggage gets a square one. The conductor lets a little girl try both on his timetable."
const ENDINGS := {
	"warn":["A note folded round a railway stub","Inside the fold Marnie has written ‘Lenox Pike, parcels clerk, Hatch Four.’ ‘You could have made a fool of me in front of the bar. Come to me first next time, too.’"],
	"report":["A carbon from the Boiler Room porter","The porter impounded the passes before the late shift paid for them. Marnie has left the witness line blank. She asked who gave her name."],
	"follow":["A page from your pocket notebook","Under the last arch the seller took a bundle from the left-luggage hatch. You copied its number: Hatch Four. Marnie still has the pass, and somebody else may buy one tomorrow."]
}

# Public copy comes from the railway desk. The return lines belong to Marnie alone.
const RAIL_DESK = {
	"warn":["Pass seller leaves the arches", "Two fitters saw the pasteboard seller pack up before the late shift. Nobody has lodged a complaint. The booking clerk asks passengers to bring a doubtful ticket to her window before parting with a penny."],
	"report":["Porter impounds a bundle of false passes", "The railway confirms that its duty porter seized a packet of tickets punched for luggage. Late-shift passengers may present their stubs for inspection. The porter declined to name the person who called him."],
	"follow":["Second buyer turned back at the private rail", "A night porter turned away another holder of a square-punched pass. He recognised the price pencilled on the back. The seller had already left the arches when our reporter arrived."]
}
const RETURN_LINES = {
	"warn":"Marnie makes room for you on the bench. “Pike asked who tipped me off. I said I’d finally learnt to read a ticket. Did my note get under your door all right?”",
	"report":"Marnie keeps the empty chair between you. “The porter read my name aloud in the queue. My little brother heard it walking home. Next time you do me a kindness, give me a minute to fetch him first.”",
	"follow":"Marnie sets the pass beside your glass. “You watched him leave. I watched a lad count out his dinner money for the next one. What did you see that was worth letting him go?”"
}

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("boiler_evening",{})

static func raining(game) -> bool:
	return wet_night(game.apartment().night)

static func wet_night(night: int) -> bool:
	return night % 4 in [1,2]

static func start_fixture(game) -> void:
	var ledger := book(game)
	if not ledger.has("fixture_night") and game.story_available():
		for level in range(1,game.LEVELS+1):
			if game.venue_at(level).id == "boiler" and not game.ticket(level).is_empty():
				ledger.fixture_night = game.apartment().night
				break

static func finish_fixture(game) -> void:
	var ledger := book(game)
	if ledger.has("fixture_night") and not ledger.has("final"):
		ledger.final = {"champion":"Ada Finch","challenger":"Rose Mercer","score":[21,19],"night":game.apartment().night}

static func travelling_with_nell(game) -> bool:
	return book(game).get("escort_night",0) == game.apartment().night and game.Company.book(game).friends.has("nell") and game.Company.present(game,"nell")

static func check_pass(game, source: String) -> bool:
	var ledger := book(game)
	if game.venue().id != "boiler" or ledger.has("choice") or ledger.has("request_closed"): return false
	if ledger.get("offer_reply","") != "accepted" and not ledger.get("request_started",false): return false
	if source == "nell":
		if not travelling_with_nell(game): return false
	elif source != "bar": return false
	if ledger.has("pass_checked"): return true
	ledger.pass_checked = source
	if game.save() == OK: return true
	ledger.erase("pass_checked")
	game.capture_snapshot()
	return false

static func choose(game, decision: String) -> bool:
	var ledger := book(game)
	if not ledger.has("pass_checked") or not game.story_available() or game.venue().id != "boiler" or not ENDINGS.has(decision) or ledger.has("choice") or ledger.has("request_closed"): return false
	ledger.choice = decision
	var who: String = game.visitors.npc("marnie").name
	if decision == "warn":
		game.circuit_person(who).trust += 1
		game.award_relationship_stage(who)
	if decision == "report":
		game.circuit_person(who).suspicion += 1
		game.change_relationship(who,-1)
	return true

static func homecoming(game) -> void:
	var ledger := book(game)
	var decision: String = ledger.get("choice","")
	if ENDINGS.has(decision) and not game.apartment().mail.has("arches_pass"):
		game.Tide.note(game,"arches_pass",ENDINGS[decision][0],ENDINGS[decision][1])
	ledger.erase("escort_night")

static func travel_line(game, outbound: bool, trips: int) -> String:
	var ledger := book(game)
	var line := "A girl and her grandfather lay out the last hand on a tram seat with brass buttons. She makes him give back the two of spades." if ledger.has("final") else "At the newsstand the conductor has his ear to the wireless. Six passengers lean out to hear the score."
	if travelling_with_nell(game):
		line = "Nell waits under the arch. “Listen. Every set on this street is tuned to the Plate. You can walk ten doors without missing a card.”" if outbound else "Nell counts the lit windows. “My father used to say you could tell who won from the sound of people washing up.”"
	if trips > 0:
		var passing := ["The paper boy has tied the sports edition to a brick. Every time the wind lifts it he sells another copy.","A tram bell rings twice. Two women carrying shopping baskets finish counting their hand before they climb aboard.","Beneath the arches a boy has chalked four suits on the pavement. A man in a good hat steps carefully round the spades."]
		line = passing[(trips-1) % passing.size()]
	if not outbound and ledger.get("choice","") == "follow" and not game.apartment().mail.has("arches_pass"):
		line = "The seller turns at the last arch. Through the open luggage hatch you see his bundle and copy its number."
	return line
