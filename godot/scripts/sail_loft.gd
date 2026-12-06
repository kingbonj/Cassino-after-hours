extends RefCounted

const INVITE := "salters_last_evening"
const GIFT := "May Salter’s brass No. 12"
const GIFT_TOOLTIP := GIFT + "\nMay’s keepsake from the Sail Loft. Show the brass check to Gus at the Boiler Room."
const ROUTE := {
	"key":"salters_loft","site":"sail_loft","name":"Salter’s Draw Poker Rooms",
	"transport":"foot","approach":"res://assets/art/journeys/town_sail_loft.webp","interior":"res://assets/art/sail_loft.png","camera":Vector2(.08,-.19),"scenery_visit":true,"music":"carriage",
	"passage":["You let the crowd for the Cassino fixture go by, then cross the wet street alone. Above the sailmaker’s, one stair still shows a light.","May locks the upstairs door. A boy runs past calling the Cassino count; she asks him who took the last spade. You walk home with the brass check in your pocket."]
}
const OPENING := "May Salter polishes a brass number beneath the only lit lamp. Across the street the crowd goes up like a kettle. May waits for the noise to die. ‘Three spades short, by the sound of them. You'd think they'd won the league. I kept a poker table lit for six Fridays and sold one cup of tea. It was mine.’"
const DRAW := "‘Five-card draw. Penny ante. Used to be you had to fetch a chair from downstairs.’ She brings out a pack, then puts it back in its sleeve. ‘I'd deal if you wanted. But you'd be betting against your own penny. Haven't had two customers on the same evening since Easter. Poker's a lost cause in this town.’"
const HISTORY := "‘My husband fitted that rail. You could tell who'd come in by the creak. Number twelve rocked on the long leg. One old boy sat there thirty years and called it his tell.’ She steadies the chair with her toe. ‘Funny what you miss hearing.’"
const JOB := "Downstairs the sailmaker needs his loft back. May has until closing to label the furniture. Across the road the Cassino listeners stand in the rain; at the back of the room is a hatch just big enough to serve a pot of tea. ‘Where would you put the chairs?’"
const OUTCOMES := {
	"rail":["Carry the chairs across to the Cassino rail.","You carry the chairs over in pairs. A woman who has listened standing up all winter sits down halfway through the count. May waits until the woman is comfortable before she lets go of the chair back.","Five old poker chairs stand at the Boiler Room rail. On the underside of each, somebody has left Salter’s stamp."],
	"tea":["Set them downstairs for May’s tea hatch.","You carry the chairs down to the sailmaker’s spare bay and turn them towards the hatch. May boils the first pot. A messenger asks if he can sit here until the scores come in. ‘For the price of a tea,’ she says.","The Boiler Room sends its empty tea urn down to May’s hatch. Her five chairs fill up before the evening count."],
	"stack":["Stack them for collection and stay for a cup.","You tie the chairs in pairs and leave the old rocking one on top. May pours two cups and tells you which of her regulars cheated at cutting for the milk. Outside, somebody starts the Cassino score again from the beginning.","May’s old poker chairs went home with their regulars. One sits outside the Boiler Room on dry nights; the old boy still rocks it on the long leg."]
}

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("salters_loft",{})

static func sync(game) -> bool:
	if not game.Following.enabled(game) or game.tailor_progress() < 3: return false
	var mail: Dictionary = game.apartment().mail
	if mail.has(INVITE): return false
	mail[INVITE] = ["May Salter · One last evening","Above Pike’s sail loft, opposite the Boiler Room. I'm giving the upstairs keys back. Could use one pair of hands with the chairs before I go. Come of an evening when you're free. — May"]
	return true

static func active(game) -> bool:
	return game.Following.enabled(game) and book(game).get("stage","") in ["door","chairs","farewell"]

static func can_visit(game) -> bool:
	return game.Following.enabled(game) and game.apartment().read.has(INVITE) and not book(game).has("stage")

static func enter(game) -> bool:
	if not can_visit(game): return false
	book(game).stage = "door"
	return true

static func decide(game,choice: String) -> bool:
	if not active(game) or book(game).stage != "chairs" or not OUTCOMES.has(choice): return false
	book(game).choice = choice
	book(game).stage = "farewell"
	return true

static func close(game) -> bool:
	if not active(game): return false
	var record := book(game)
	if not record.has("choice"): record.choice = "stack"
	record.stage = "closed"
	game.QuestRewards.offer(game,"sail_loft","brass_check",GIFT,GIFT_TOOLTIP,"May Salter")
	record.fee = game.credit_reward(6)
	game.progress(game.state.color).credits += record.fee
	return true

static func gift_tip(game) -> String:
	if book(game).get("shown",false): return GIFT + "\nGus recognised May’s check at the Boiler Room and gave it back to you."
	if game.QuestRewards.pending(game).has("sail_loft/brass_check"):
		return GIFT + "\nAccept May’s brass check, then show it to Gus at the Boiler Room."
	return GIFT_TOOLTIP

static func show_check(game) -> String:
	if not game.Following.enabled(game) or game.venue().id != "boiler": return ""
	var record := book(game)
	if not record.has("gift"): return ""
	record.shown = true
	return OUTCOMES[record.choice][2]+" Gus turns the brass twelve over. ‘She used to palm that when a lad couldn't make the ante. Gave him a seat all the same.’ He hands it back."
