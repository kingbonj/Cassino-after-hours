extends RefCounted

# Spoken between the original decision and the next statement, even if the file is already closed.
const SCENES = {
	"ellis/seal":["Ellis sets a little bottle on the counter. ‘He finished the medicine. His mum brought the bottle back because she thought there might be a deposit. No address on it, see? I can show you the page the permit came from.’","Take a rubbing with the address covered.","Leave the permit with his mother.","Ellis holds his thumb over the address while you rub. The serial matches the signature in his door book. He puts his initials beside yours.","‘I'll tell her you asked after him.’ He puts the bottle away."],
	"ellis/print":["‘They had our press time down to the minute. So did the dispensary inspector. He kept the porter after shift to explain how the boy got past him.’ Ellis lays the porter's unpaid overtime chit beside your glass.","Sign as the source of the press time.","Stand by the story and leave the source unnamed.","Ellis tears the porter’s name off the chit. ‘That'll do. If they ask again, it's us two who answer.’ He gives you the numbered stub.","‘That's what your editor said.’ Ellis puts the chit back in his pocket. The porter will have to speak for himself."],
	"mara/kept":["‘The woman with the chipped bowl came back last night. First time since the hearing. Didn't ask me whether anybody was writing names.’ Mara puts the supper book in front of you. ‘I'll sign for the whole kitchen if you'll carry it.’","Carry Mara’s signed kitchen count.","Let Mara keep the only copy.","Mara signs the count on the counter with the hatch open. Nobody has to give up their place in the queue to be counted.","She slips the book under the flour tin. ‘That's one thing I know where to find tomorrow.’"],
	"mara/broken":["Mara keeps the hatch between you. ‘They read out the kitchen names. Mrs Pike's boy walks round the block now rather than pass this window. What did you think was going to happen?’","Put your own name on a correction for the kitchen.","Tell her the hearing needed the names.","‘Pin it where he can reach it.’ She gives you the carbon of the correction. The hatch stays between you.","‘They've got the names, then. I've got a pot going cold.’ She closes the hatch."],
	"vane/kept":["Elias has got blue ink all down the side of his hand. ‘Father offered to send a clerk in my place. When Ruth passed me the pen I nearly let him.’ He rolls up his cuff. ‘Want the registrar's number? I'll give it under my name.’","Ask him to countersign the receipt.","Give him a clean handkerchief and leave it there.","He writes slowly with his sleeve rolled back. There is now a Vane signature on the family's copy as well as the Palace's.","He wipes the nib as well as his fingers. ‘Ruth'll want that pen back.’"],
	"vane/broken":["‘You trusted me with the office copy. I gave it back to Father.’ Elias puts Ruth’s empty envelope on the table. ‘If I give you his messenger’s number now, what will you do with it?’","Take the number to Ruth under your own signature.","Leave the envelope for him to deliver himself.","He writes the number inside the flap. You sign across it for Ruth. The copy is still gone, but the surrender can now be traced.","He folds the envelope again. ‘She'll ask me the same thing. I suppose I owe her the walk.’"],
	"vane/family":["‘Ruth carried it down herself. I stood holding the door like the hotel boy.’ Elias taps the laundry stamp on the claims receipt. ‘At least I can tell you who took it in.’","Ask him to identify the receiving clerk on the copy.","Let the laundry workers speak for themselves.","Elias countersigns the laundry receipt as a witness to delivery. The claim stays in the workers’ names.","He takes his hand off the stamp. ‘Yes. I think they've earned that.’"],
	"vane/unanswered":["‘Ruth waited on the landing till the kettle went out. I heard her take the envelope down the stairs.’ Elias turns out his pockets. ‘I've still got the money for her fare.’","Walk the route with him and witness the delivery stamp.","Ask him to take the fare to Ruth himself.","At the counter he recognises the clerk. You sign a tracing of Ruth's stamp. The original stays in ordinary correspondence.","‘It'll pay for her way back from the next hearing.’ He counts it twice before he leaves."]
}

const AFTER_HEARING = {
	"ellis/seal":["The porter gets his shift back when Ellis produces the permit stub. The boy's address stays off the board.","The permit stays with the boy's mother. She returns the empty medicine bottle to the hatch."],
	"ellis/print":["The inspector brings his next question to your door. The porter clocks out on time.","At closing the porter is still in the dispensary office explaining the printed time."],
	"mara/kept":["Mara serves supper during the reading of the kitchen count. Her signature does for all six diners.","Mara keeps the kitchen count in her own book. The diners go back to using their first names at the hatch."],
	"mara/broken":["Mrs Pike's boy takes the correction home. The auditor now has your name for any further questions.","Mrs Pike sends someone else to collect the bowl. Mara leaves it ready at ten."],
	"vane/kept":["Ruth receives a second receipt bearing Elias's own signature. She keeps it beside the first.","The clean pen is back in Ruth's kitchen drawer by supper."],
	"vane/broken":["Ruth enters the messenger's number against the surrendered receipt. This time the ledger names the man who collected it.","Elias takes the stairs to the laundry with the empty envelope in his hand."],
	"vane/family":["The receiving clerk can identify the laundry claim from Elias's countersignature.","At the claims desk the laundry workers give their own account of the delivery."],
	"vane/unanswered":["The traced stamp goes into Ruth's family book beside the ordinary correspondence number.","Ruth finds the return fare in an envelope addressed in Elias's hand."]
}

static func scene(game,id: String) -> String:
	if not game.statements.available(game,id) or game.persona_id() == id: return ""
	if game.circuit_file().get("reckonings",{}).has(id): return ""
	var key := ""
	match id:
		"ellis": key = game.depositions().get("6","")
		"mara": key = game.circuit_file().get("kitchen_promise","")
		"vane": key = game.vane_record().get("carbon_outcome","")
		_: return ""
	var ref := id+"/"+key
	return ref if SCENES.has(ref) and game.circuit_person(game.statements.witness_name(game,id)).status == "alive" else ""

static func answer(game,id: String,ref: String,pick: int) -> bool:
	if ref == "" or scene(game,id) != ref or pick not in [0,1]: return false
	var history: Dictionary = game.circuit_file().get_or_add("reckonings",{})
	var person: Dictionary = game.circuit_person(game.statements.witness_name(game,id))
	var trust: int = person.trust
	var cost := ref in ["ellis/print","mara/broken"]
	person.trust = clampi(trust + (1 if pick == 0 else -1 if cost else 0),-10,10)
	history[id] = {"scene":ref,"pick":pick}
	if game.save() == OK: return true
	person.trust = trust
	history.erase(id)
	return false
