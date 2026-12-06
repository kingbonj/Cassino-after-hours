extends RefCounted

const CELLAR_CONVERSATIONS = {
	"Ida Sill": [
		["The disputed point", "Had a scorer give his brother a point he hadn’t earned. The brother brought it back himself. Would you have done the same?", [
			["I’d bring it back. The other player earned that point.", "Good. I’d rather have you on the tally than his brother.", 1],
			["I’d ask them both before touching the sheet.", "Fair enough. I only saw what happened from the till.", 0],
			["If the scorer signed it, I’d keep it.", "Then I’ll count yours twice before I sign.", -1]]],
		["After the shift", "My mother never sat down in this room. She thought the chairs were for paying customers. What do you do when your shift is over?", [
			["Find a chair and let somebody else make the tea.", "Then you know what that chair’s worth. I’ve kept the one by the stove for her.", 1],
			["I like to walk home alone.", "I can see the appeal. By closing I’ve usually had enough company myself.", 0]]],
	],
	"Dot Pike": [
		["At the rail", "I scored six in a hand after closing. Come opening, somebody shifts my chair so there’s room for a customer. Would you mind if I sat in your game?", [
			["I’d save you a chair.", "I’ll hold you to that. And I’ll play for the spades if you let me.", 1],
			["Ask me after you’ve seen me play.", "All right. I expect you’ll give me something to watch.", 0],
			["Someone has to keep the cups coming.", "They do. You can keep your chair, then.", -1]]],
		["Dot’s good cup", "That cup with the blue rim is mine. Aunt Bea brought it home the day my wages went on the books. Have you ever kept anything like that?", [
			["I have. Funny what a little thing can hold.", "Aye. I turn the handle this way so I can see the chip she put in it herself.", 1],
			["I try to travel light.", "I can understand that. I’m only taking one cup with me when I go.", 0]]],
	],
	"Nell": [
		["The last bus home", "The driver holds the last bus when there’s a final on. Last night we missed it by one hand. Would you have got up before the count?", [
			["I’d stay. I’d want to hear how it finished.", "So would I. We walked home arguing whether she should have trailed the eight.", 1],
			["Depends how far I had to walk.", "There’s sense in that. The walk up the hill’s worse in wet shoes.", 0],
			["I’d have left. A house can count its own cards.", "Of course it can. I like to see whether it counts them straight.", -1]]],
		["Len’s old seat", "I used to sit where I could see Len working. When I started playing properly he moved my chair so I couldn’t see his face. Did anyone teach you that way?", [
			["Someone let me lose until I could see why.", "That’s how he did it. He’d carry my bag home, but he never carried me through a hand.", 1],
			["I’d rather someone tell me where I went wrong.", "I can do that. Ask me about the hand afterwards and I’ll lay it out.", 0]]],
	],
	"Osric Bell": [
		["The case on the stool", "A customer brought back a case I’d mended. Said the mark I left on it was ugly. It was the only mark that told him how to fit the clasp. Would you have filed it off?", [
			["I’d have shown him how the clasp worked.", "I did in the end. He started bringing me his neighbours’ cases.", 1],
			["It’s his case. I’d ask what he wanted.", "And I’d tell him what he’d be giving up. We could have saved each other a walk.", 0],
			["I’d have taken it off and sent him home.", "Then he’d have been back when it jammed again. I’ve only the one evening to spare.", -1]]],
		["The stool by the stove", "When I was apprenticed they made me stand all day. My first week here Rose put a stool under me without saying a word. I still mend her till for nothing. Who did you get a start from?", [
			["Someone who knew when to help and when to leave me at it.", "That’s a good teacher. There’s a knack to knowing when to take your hands away.", 1],
			["I mostly had to learn for myself.", "Then you know how long it takes. I’ll put that stool back when I’m done.", 0]]],
	],
}

const CELLAR_ENQUIRIES = {
	"Ida Sill": [
		["Who runs the Cellar?", "Beatrice Pike. The rent comes out of the kitchen takings. See that saucer by the hatch? We count it when the last customer leaves."],
		["How do I get a game with Beatrice?", "Qualify at the public table first. Bea defends the title herself. She plays Royal Cassino, so a jack can take a seven and a four. Don’t leave her either if you can help it."],
	],
	"Dot Pike": [
		["What does Beatrice watch for at the table?", "What you leave. Last week she let a man build twice, then took both on one card. Said the first build told her what he’d saved in hand."],
		["Why does everyone wait for the score?", "Half of them can’t see the cloth from the stairs. I call the score over the cups, and somebody at the top calls it out in the street."],
	],
}

const ENTRY_TERMS = {
	"nell": {"actor":"Nell", "label":"Split the first purse with Nell", "fee":6, "receipt":"Nell puts up your entry for six credits from your first winning purse. Her half goes in the envelope marked BELLWETHER FARE."},
	"kit": {"actor":"Kit", "label":"Take Kit’s advance", "fee":6, "receipt":"Kit pays the cashier from the money he set aside for a joiner’s vice. You’ll owe him six credits when you win here. He leaves you your copy of the receipt."},
	"bell": {"actor":"Osric Bell", "label":"Borrow two credits from Bell", "fee":2, "receipt":"Bell pays the cashier two credits on your behalf. You owe him two when you first win here. Nell keeps her own stake and enters under her own name."}
}
const ENTRY_NOTES = {
	"nell": "Nell has written on the back of the receipt: ‘The fare bag never made it back from the last bus. I need to know who took it off, or they’ll stop running it for the kitchen shift.’",
	"bell": "Bell has written on the back of the receipt: ‘I built a false bottom in a case for a pay packet. Nobody came for it. Come find me after the deal if you’ll help me work out whose money it is.’"
}
const ENTRY_CARBONS = {
	"nell":"The cashier has ruled six credits to Nell beside your first win. You can still see the pressure of your name through both sheets. Below it, in another hand, somebody has ticked RELIEF. Nell has her fare. She leaves you the carbon.",
	"bell":"Bell has initialled the two credits you paid him. The loan is settled. Under your name on the carbon somebody has ticked RELIEF. You counted those two credits into Bell’s hand yourself. Who entered a second payment?"
}
const EARLY_INVITATION = "Mara passes you an envelope from the Bellwether committee. Your seat at the next championship is confirmed. The postmark is yesterday’s. You played the deciding hand tonight."
const FIRST_STAKE = "Alice Dyer comes straight from the docks. She scores the side table on the back of her shift card, then chalks her name opposite Elias Vane. Nell counts out two entry fees. “Halves on your first purse? I can beat that lot upstairs. It’s the fare to Bellwether I haven’t beaten.” The cashier sets your entry slip on the counter. There are two sheets with carbon between. The lower one reads RELIEF ACCOUNT. “You can have your copy after the count,” she says. Bell offers you the entry at cost. “Watch what they keep in hand when they build,” he says."

const PROLOGUE = [
	{"speaker": "Nell", "text": "If you’re waiting for the night bus, the stop moved. If you’re here for the cards, leave your wet coat by the stairs."},
	{"speaker": "Nell", "text": "My brother Len used to chalk the scores here. See the ledger under the till? That fish he drew beside a sweep meant you owed him chips."},
	{"speaker": "Nell", "text": "Someone sent me a fresh page this morning. Three little fish. Len’s been gone six years. Earn a seat upstairs and take it to Mara for me. What brought you down here, anyway?"},
]
# Spoken at the till, after the player gives their own reason for entering.
const ORIGIN_REPLY = {
	"returning": "You kept the dock tally? Turn Alice’s score slip over when she’s finished. That’s a shift card. Nobody at the relief office ever let me see one.",
	"traveller": "Whoever’s taking your delivery had better look sharp. At the last bell half this street goes upstairs to hear the result. Win a seat and you can go with them.",
	"searching": "Keep the envelope dry. After the count the scorer signs in front of everybody. You can compare the hand yourself.",
	"pianist": "Eight bars missing? June could play a tune back after hearing it through a wall. She’s on the circuit. I can get you as far as this first table.",
	"printer": "You know what a correction costs. Listen when Alice calls the hand, then buy the late edition. If they differ, you can say which one you heard.",
	"nurse": "We sent breakfast out to that ward. Mara kept the kitchen copy. Upstairs after the game is the one time she gets to sit down.",
	"diver": "Leave the ring in your pocket. Read out the initials and see who answers. Dock families still gather here when the scores come in.",
	"tailor": "A stub inside a sleeve? Somebody meant to have it when they needed it. The scorer keeps the other halves upstairs. Bring yours after the count.",
	"actuary": "I’ve seen that relief total. Never seen the additions. Alice scores on old dock slips. Perhaps you’ll know which figures belong on the back.",
	"bookie": "A winning slip ought to buy a woman more than another promise. Start with a purse you can count out in front of her.",
	"archivist": "My brother drew that street a hundred times on chip wrappers. Show Mara your photograph. She used to carry his supper down it.",
	"fitter": "The kitchen pipes still knock twice when the tap shuts. Mara knows who put them in. Win your way upstairs and ask while she’s washing up.",
}
const FIRST_WORDS = {
	"nell": "Nell. Mind the short leg on that chair. Everyone else knows about it and nobody thinks to tell a newcomer.",
	"kit": "Kit. Give me that chair a second. Hear the knock? Loose dowel. Right, try it now.",
	"rook": "Call me Rook. I used to dress kings for a living. These ones are cheaper to keep in shirts.",
	"mara": "Mara. Ring that bell if the kettle goes. My mother could hear it from the street. I can hardly hear it from this chair.",
	"ellis": "Ellis. I work the door. Once you’re seated I’ll call you by your name, same as everyone else.",
	"iona": "Iona. They moved the table closer to the band. At least we’ll hear something honest when we’re behind.",
	"vale": "Vale. I keep a seat by the rail so I can see who’s getting off. Today I think I’ll stay aboard.",
	"june": "June. Pick a seat, darling. The best one is whichever you can enjoy after you’ve lost in it.",
	"sable": "Sable, cashier. My father went deaf at this grille. If I turn my head when you speak, give me a moment.",
	"quinn": "Quinn. If the cashier asks, I’m waiting for a friend. At this table I can tell you I’m waiting for a good game.",
	"celeste": "Celeste. I come up here for the windows. They don’t open, but you can see who’s still got a light on.",
	"the_host": "They call me the Host. I used to write the room names in that book. These days I mostly sign my own.",
}
const RETURNING = {
	"nell": "I kept the better chair free this time.",
	"kit": "I’ve filed down the edge of the table since then. See if you can find where.",
	"rook": "Same deck of faces. I expect we’ll make a different play of it.",
	"mara": "I made sure the staff knew your name at the door.",
	"ellis": "I told the door you didn’t need showing in.",
	"iona": "I saved you a seat out of the trumpet’s way.",
	"vale": "I thought you might have caught an earlier train.",
	"june": "I’ve been looking forward to finding out what you do a second time.",
	"sable": "I checked the figures twice. Your name still came up.",
	"quinn": "I’ve been asking around. You’ve been keeping busy.",
	"celeste": "I wondered which room we’d end up in next.",
	"the_host": "I read your entry before I came in.",
}
const CHAPTER_ENDINGS = {
	4: {"speaker": "Mara", "text": "I posted that page. Len still chalks scores for the Palace. I agreed to keep quiet when they paid our kitchen staff through the flood. June can get a letter to him. What do I tell his sister?"},
	8: {"speaker": "June", "text": "Len sent his wage slip. Six years on night duty, dated the morning the water turned away from the Cellar. Here’s my signature buying those six years. You can read it out. Or give me ten minutes to get him off that train."},
	12: {"speaker": "The Host", "text": "Nine signatures kept the flood from Nell’s street. A tenth hand chalked the score. Len never agreed to pay. Now the Counterparty wants a new name. See the ink follow your hand? Even now you could walk away."},
}
const TABLE_THREADS = {
	"cellar": "The ledger smells of vinegar. Beside three pencilled fish, Nell has written the address of every chip shop Len ever took her to.",
	"boiler": "A blue tide mark runs round the boiler house at ankle height. In a photograph of the same night the water reaches the clock.",
	"billiards": "Inside the cue case is a shopping list in Len’s hand. Potatoes, bootlaces, a red scarf for Nell. The last line trails off where somebody tore the sheet.",
	"lock-in": "Mara puts six flood-night wage envelopes on the table. All six say PAID. The stamp is a little higher on each one, as if the clerk were climbing stairs.",
	"speakeasy": "A postage stamp serves as a shim under the doorman’s score pad. The postmark reads NIGHT MAIL. Under destination somebody has written a shift, midnight to eight.",
	"jazz": "Downstairs the band plays the flood benefit waltz. An old programme credits Len with checking coats. On the back he drew his little sister wearing all of them.",
	"carriage": "A punch clicks behind the staff door. The wage slip in the slot lists six years of night work. The pay went to a flood-relief account. The payee and the witness have signed in the same ink.",
	"salon": "June unpins the red scarf she wears at every final. Len asked her to deliver it. She has kept it folded for so long there is a pale square over her heart.",
	"casino": "A Palace clerk has two stamps. One says GRANTED. The other prints a stranger’s address. Both come down on the same handle.",
	"penthouse": "From the window you can trace the old riverbed to Nell’s street. Nine patrons sit dry behind glass. Rain runs down the inside of the tenth pane.",
	"vault": "The vault holds the flood agreement. Nine lines say purchaser. Someone scraped away the word beside Len’s name. Hold it to the lamp and the dents still spell witness.",
	"host": "Your seat is warm. Beneath the blotter are two carbon sheets. The top one copies signatures. The lower one has copied every hesitation as well.",
}

const RELIEF_ORDERS = {
	"nell":"The Palace takes the lease on Nell’s rooms for arrears on the relief account. She puts Len’s chalk in her coat and takes a bed on the station night shift. The hook where visitors used to hang their coats comes away in her hand.",
	"mara":"The Palace charges the flood suppers to Mara personally. The porter takes her room key for the arrears. There is a bed for her at the relief kitchen, provided she cooks the night shift too.",
	"june":"June comes home from the Salon to find a relief levy pinned to her door. She takes a berth with a touring band to cover it. Her dance shoes go in the case beside the chipped teacup from her flat.",
	"kit":"The Palace calls in the relief rent on Kit’s workshop. He turns the key over to the porter and takes a bunk on the night repair boat. His folding rule goes into his coat. The chair he was mending stays in the window.",
	"agnes":"The Palace claims the pump room against the relief debt. Agnes surrenders the key to her upstairs flat and joins the night crew on the dredger. She leaves her height marks on the kitchen door.",
	"ren":"The Palace charges its relief bill to the print shop. Ren gives up her room over the press and takes night work setting tide tables downriver. Her last fixture card still hangs in the Cellar."
}

const DECISIONS = {
	4: {
		"letter": ["Give Nell his address", "Nell writes on chip paper so Len will know the letter came from her. She gives you the carbon. Both of them now have a copy."],
		"quiet": ["Keep Mara’s confidence", "Mara folds the address into her apron. Nell puts a second plate down at supper and quietly takes it away again."],
	},
	8: {
		"testify": ["Read June’s signature aloud", "The clerk takes down every word. While the room listens, the mail train pulls out. Len dies on duty that night. His last wage slip comes back stamped in lieu of a body."],
		"station": ["Go with June to the station", "You wedge the carriage door with the score pad. June pulls Len through by his belt. On the platform he asks for a pencil and writes his own account."],
	},
	12: {
		"publish": ["Open the books · surrender the Palace guarantee", "By breakfast the flood contract is pasted to every pub window. The street votes to surrender its guarantee. When rain comes, the Palace kitchen sends sandbags. For once the cost has an address people can walk to."],
		"sign": ["Take the Ninth Seat · accept the 24-credit retainer", "You sign. The damp goes out of the Cellar walls. Across town a child wakes to find the river tapping at her upstairs window. At noon your first caller asks if you can arrange a fine Saturday."],
		"leave": ["Carry the ledger home · leave the claim outstanding", "You close the book. The clerk pencils vacancy into his diary. At the Cellar you teach the youngest scorer Len’s little fish. Upstairs another chair scrapes back."],
		"witness": ["Enter Len as witness", "Seven exhibits fit the torn counterfoil. The Palace entered a witness as a claimant. Vale stamps the claim void. Across the city the water stays where it is. Families bring their receipts to the Cellar, where Nell has set out a second table for names. Nobody can give them back the years. Nobody can sell the next one."],
	},
}

static func aftermath(record: Dictionary) -> String:
	var lines := PackedStringArray()
	if record.has("8"):
		lines.append("Len deals the Sunday game himself. Nell wears the red scarf June brought back from the station." if record["8"] == "station" else "On Sundays the Cellar leaves Len’s chalk on the sill. June took the red scarf to Nell herself after the hearing.")
	if record.has("4"):
		lines.append("Nell keeps the address you gave her with the family photographs." if record["4"] == "letter" else "Nell still asks Mara what the two of you said that night.")
	return " ".join(lines)

static func greeting(id: String, previous: Dictionary, room: String, player: String, fallback: String) -> String:
	if previous.is_empty():
		return FIRST_WORDS.get(id, fallback)
	var note: String = previous.get("venue", "")
	var line := "Good to see you again." if player in ["", "You"] else "Good to see you again, %s." % player
	if not note.is_empty() and note != room:
		line = "I remember you from %s." % note
	elif previous.get("place", "") == "first":
		line = "I still remember you taking first at this table."
	elif previous.get("place", "") == "missed":
		line = "I thought you might come back for another deal."
	if not String(previous.get("choice", "")).is_empty():
		var choice_room: String = previous.get("choice_venue", note)
		line += " At %s, you chose to %s." % [choice_room, previous.choice]
	elif not String(previous.get("conversation", "")).is_empty():
		var conversation_room: String = previous.get("conversation_venue", note)
		var memory := String(previous.conversation)
		line += " I remember how things ended at %s. %s" % [conversation_room, memory.left(1).to_upper() + memory.substr(1)]
	var signature: String = RETURNING.get(id, "")
	return line if signature.is_empty() else line + " " + signature

# A question asked before signing leaves the actual disposition to the player.
const EVIDENCE_QUESTIONS = {
	1:["chair","vane","Which name was signed from the scorer's stool?","Bell places the carbon across the rail. The second mark barely dents it. Elias was seated. Alice wrote standing up. Bell initials the difference."],
	4:["tally","nell","Before the letter goes, can we separate the meal from the debt?","A bead runs off the supper column into subscriptions. Nell circles the entry on her own copy. Len can follow the money even if the letter never reaches him."],
	5:["carbon","alice_dyer","Part the championship tickets. Which berth takes the damp?","Elias holds them apart by the corners. Only the ticket issued in Alice's name beads at the edge. The porter enters its original number on a luggage tag for her."],
	6:["chair","juno","Was the dispensary chit signed from the player's chair?","Ellis turns the chit sideways. No seated impression. The porter signed at the hatch while June was still at the table. Ellis copies the time without the boy’s address."],
	7:["carbon","vale","Separate the ferry manifest from the crew copy. Which one takes water?","Mara holds the two pages over the rail. The crew copy drips onto the deck. The purser signs for the wet page before turning back to the brazier."],
	8:["reflection","len","Can we locate the carriage in the glass before the train goes?","The guard puts his lamp against the pane. One carriage carries a reflection even with its blinds drawn. He notes the number on the station copy. The whistle goes."],
	9:["chair","vane","Did the guarantor sit down, or did he sign from behind the claimant?","Elias spreads the guarantee on the scales. The pen went through both copies. The chair left its mark on only one. The registrar numbers them separately."],
	10:["carbon","osric","Separate the repair receipt from the photograph. Which address stays dry?","Bell lifts the receipt with the tip of the ladle. A square of damp spreads over the laundry number. He copies the number on his sales pad while his hand is steady."],
	11:["tally","ruth_dyer","Blot the Palace credit. Which debit receives the water?","Vale lets one drop fall onto the blotter. Across the desk Ruth's rent column beads. He gives her the blotter in a clean pay envelope."],
	12:["chair","palace_clerk","Before the ruling, show the gallery which impression belongs to the scorer.","The scorer holds the carbon to the gallery lamp. Nine chairs have made nine marks. The scorer's name is in the margin. A reporter takes down the distinction before the ruling."]
}

const VANE_SCENES = {
	1: {"critical":true, "title":"The fourth name", "body":"Elias Vane still has chalk on his cuff. He and a dockhand called Alice worked the side table while you played. Now her stool is stacked and the posted result says Elias played alone. Bell remembers her. He takes a pencil from behind his ear and waits to see which of you will use it.",
		"choices":{"share":["Ask Elias to sign beside you","He hesitates until you write Alice. Then he supplies the surname, Dyer, in a small careful hand. Bell tears off the carbon and gives it to you."],
		"challenge":["Make him read the result aloud","The room laughs when he gets to the empty line. He finishes reading anyway. Bell writes Alice Dyer on the carbon. Elias makes you pick it up off the floor."]}},
	5: {"critical":true, "title":"Two tickets for one berth", "body":"Elias waits by the coat hooks with two championship tickets. Yours is postmarked the day before your first win. Beneath his name on the other you can feel the dents of five letters. ALICE. His father has already told the papers his son is going.",
		"choices":{"copy":["Copy the ticket and let him keep his seat","You rub a soft pencil over the paper. Elias gives you time to catch the last stroke of the Y. Then he boards under his own name."],
		"object":["Challenge the substitution at the desk","The clerk cancels the ticket. Elias sits on his case until a Palace driver collects him. Alice’s name goes in the register under objections received."]}},
	9: {"critical":true, "title":"The family guarantee", "body":"At the championship weigh-in for the silver cup, Elias empties his pockets. Out comes his father’s guarantee. If Elias withdraws, a substitute serves the balance. The substitute’s initials are A.D. There is just time to get something on the public record.",
		"choices":{"release":["Offer to witness his withdrawal","You sign the withdrawal sheet. The space for the player’s signature is still empty."],
		"file":["File the guarantee under Alice’s name","The registrar gives the document a number. For the first time Alice can be found in the public index."]}}
}

const CARBON_SUPPER = "Ruth Dyer has wrapped two slices of bread around a cold potato and sent them up to the flat. ‘Alice says you put her name back on the sheet. Our late shift eats at half past. If you’re passing the laundry, we can cut another slice.’"
const CARBON_CONFESSION = {
	"copy":"The registrar has sent the Dyers a bill for challenging the berth at the ticket desk. Neither of you filed that challenge. Elias comes to the flat with the office copy. ‘Those pencil marks are yours. I put the rubbing under Father’s door. He said he only wanted to know which ticket to cancel. I knew he’d use it if he could.’ Outside, Ruth sets a third cup on the stair. She’s waiting to hear what you want done.",
	"object":"Elias brings you the envelope the Palace driver paid him to deliver. Inside is your signed objection with WITHDRAWN stamped across it. ‘I told Father I saw you withdraw it. I wanted that lift home. This morning I stole the office copy back.’ Ruth Dyer sets her work bag on the step. ‘I can carry it if he can’t.’"
}
const CARBON_REPLY = {
	"elias":"Elias signs a receipt for the office copy in his own name. Ruth takes the receipt home. ‘If he turns up at the hearing, there’ll be a place for him beside us.’",
	"family":"Ruth slips the office copy inside her mending basket. ‘The morning shift can witness it. None of us has to carry it all the way alone.’ Elias holds the stair door for her. She takes her time going through."
}
const CARBON_PAYOFF = {
	"unanswered":"When neither answer came, I took the envelope to the registrar myself. He stamped it received and put it in the ordinary correspondence. I kept the stamp. There’ll still be a place for you on wash nights.",
	"family":"The laundry workers pass the copy hand to hand until it reaches the claims clerk. Ruth has left your usual chair by the kettle. A reference in the workers’ names admits you to the Vault of Claims once you reach it. The usual stake applies.",
	"kept":"Elias brings back the office copy with the false entry struck through and the registrar’s initials beside it. Ruth pours the third cup. He signs his Executive Lounge guest place over to you. The usual stake applies.",
	"broken":"The Palace messenger brings Ruth her receipt stamped SURRENDERED. Elias gave the copy back to his father. At supper Ruth still lays your place. ‘You trusted him. That doesn’t cost you your chair in this house.’ She keeps his receipt for the families’ book."
}

const VANE_FATES = {
	"witness":"Elias crosses out the substitution clause before he signs. The registrar has to stamp both alterations. He misses the final. In the gallery Ruth Dyer shifts over to give him a seat.",
	"claimant":"Elias asks for the pen, then signs the Palace copy instead. By supper his father has issued a photograph of them shaking hands. Alice’s initials have been cropped out.",
	"independent":"Elias puts his medal on the registrar’s scales. It covers the filing fee with a little silver to spare. He leaves the family box empty for the rest of the championship."
}

const NELL_RESULTS = {
	"independent": "Nell wins the morning qualifier by one spade. She lays the six credits from your purse on the ticket counter. When the Palace agent offers a sleeping berth for the right to choose her next opponent, she buys a seat in third class and asks for the change.",
	"conditional": "Nell wins the morning qualifier by one spade. The Palace agent offers her rail fare for the right to choose her next opponent. She borrows Bell’s pencil, strikes out that line and makes the agent initial the cut. She boards with her own copy.",
	"sponsored": "Nell wins the morning qualifier by one spade. Her purse buys the entry upstairs, but barely half the fare. She signs for a Palace berth. In the space for her next opponent, the agent has left a blank. She pockets the pen before he can fill it in."
}
const NELL_EPILOGUES = {
	"independent": "Nell nails her third-class ticket above the Cellar till. Next season she sets aside two fares.",
	"conditional": "Nell lends her amended contract to the players’ club. By spring every newcomer knows which line to cross out.",
	"sponsored": "The agent sends Nell a fixture list with six names on it. She posts her contract beside it so the crowd knows who picked them."
}

const DEPOSITIONS = {
	6: {"title":"The hand June left behind", "speaker":"Ellis", "body":"At the exhibition table June holds a seven. Two threes and an ace lie loose. She trails instead. Upstairs the dispensary porter hands a boy his medicine. His mother folds the chit that released it. Ellis shows you the result sheet: the ink announcing June’s loss was dry before the boy came in.",
		"choices":{"seal":["Keep the boy’s address sealed","Ellis lets you keep the signed original. In the public copy the address reads withheld at the dealer’s request."],"print":["Publish the time of the signature","The evening edition sells out. June sends the boy home by the staff stairs. The printer keeps a proof with the press time on it."]}},
	7: {"critical":true, "title":"The crossing", "speaker":"Mara", "body":"The Night Mail runs straight onto the Meridian ferry. Mara takes you below the carriage deck. Alice Dyer is listed as crew on every crossing since the flood. Above hers is a freshly gummed strip with your name on it. The register itself is thirty years older than you. At the purser’s window somebody is burning the cancelled tickets.",
		"choices":{"ashore":["Give Alice your shore pass","A woman in dock boots comes down the gangway in your coat. At the quay she writes her name and today’s date. Mara keeps the signed pass."],"record":["Stay at the window and copy the manifest","The ferry seals its doors. At the inquest a steward identifies Alice’s boots and her final shift card. Her mother signs for both. Mara deposits the duplicate manifest with the court."]}},
	10: {"critical":true, "title":"The ladle with the bent handle", "speaker":"Osric Bell", "body":"At the Winter championship Bell recognises the soup ladle in a photograph of the first final. He bent it lifting a jammed window. The photograph predates his birth. In the reflection a clerk is charging a dry dining room to the laundry across the road. Bell asks you to turn the photograph over.",
		"choices":{"attest":["Ask Bell to attest the photograph","He signs under witness. His hand shakes until the pen reaches the W. The laundry owner’s name is still legible beneath his."],"trace":["Authenticate the laundry receipt","Bell gives you the bent ladle. Its repair number matches the laundry’s insurance claim. The archive authenticates his account without publishing his name."]}},
	11: {"critical":true, "title":"The price of dry linen", "speaker":"Vale", "body":"At the Obsidian Exchange, Vale sets two invoices side by side. The Palace paid for dry linen on the flood night. Across the road Ruth Dyer lost her laundry, her home and six years of wages. Her daughter Alice took the dock shifts. The money on the Palace invoice is real. So is the water mark across Ruth’s ceiling.",
		"choices":{"ruth":["Send Ruth her claim number","Ruth writes back on laundry paper. She wants the settlement hearing held with the doors open. Vale enters her as a claimant."],"audit":["Make Vale enter the transfer publicly","Vale puts his initials beside the debit. Ruth can now claim against the Palace itself. The other clerks stop calling it weather damage."]}}
}
const BRIEFINGS = {
	5:"Bellwether regional championship. The patron’s box overlooks both the public draw and the clerks who issue the tickets.",
	7:"The Meridian crossing. The Night Mail carriage rides on the ferry deck. Players can change tables during the voyage, but nobody can go ashore.",
	9:"Winter Palace championship. The clerk pays a flood claim. Water spills from a photograph onto the velvet beneath it. Inside the frame a woman lifts her child onto the sill as the water rises. The clerk blots his counter and calls the next name.",
	11:"Obsidian Exchange. At the public counting table a claim is read aloud before either player touches the cards.",
	12:"Ninth House settlement. The public rail ends at the door. Inside there are nine chairs for purchasers and a stool for the witness."
}

const FINAL_HEARING = {
	"Elias Vane":["He straightens the family guarantee between you. “Every build of mine had somebody behind it. This one is mine.”","Elias signs the result himself. He leaves the space for his father's approval empty."],
	"June":["June places a hospital receipt beside her chips. “You saw me leave the seven. Today you’ll have to take it from me.”","June names the boy in a sealed statement and asks his mother to hold the key."],
	"Vale":["Vale gives each of you a pencil. “Count the spades yourself. Nobody should take the scorer’s word at this table.”","Vale reads back the count. For the first time in his career he gives the original to the other player."],
	"Sable":["Sable puts the Host’s seal in a drawer. “I’ll referee the claim when we’ve counted the cards. Until then, I’m here to win.”","Sable brings the scorers to the rail to witness the count and makes the claimant sign last."],
	"The Host":["The Host brings out a ninth chair. “You can still ask for the fare home. Once I deal, the answer goes in the book.”","The Host folds the baize back himself. Nine old signatures show through the wood. There is room for yours."]
}

const HEARING_REPLIES = {
	1:{"share":"Keep the carbon flat. My father always folds the bit with the date on it.","challenge":"Leave my card up there, then. I want them to see what I actually scored."},
	5:{"copy":"You missed a nick in the postmark. Here, use my pencil.","object":"That was my last ticket. If you're staying to see what happens next, help me carry the case."},
	6:{"seal":"I'll sign as dealer. A boy getting his breath back shouldn't have to sign for anything.","print":"Get the minute right. I can stand up in court and swear to the minute."},
	7:{"ashore":"Mum takes two sugars. If she asks where I've been, let me tell her after the tea.","record":"I've got the carbon. If the purser burns his book, there'll still be a name to take back to Ruth."},
	9:{"release":"Hold the paper still, would you? I keep making a mess of the first letter.","file":"Her name first. They've been putting mine over it since before I could hold a pen."},
	10:{"attest":"Give me a moment. I remember bending that ladle better than I remember the face in the glass.","trace":"Look on the handle, just below my thumb. A man who mends a thing has to put his number somewhere."},
	11:{"ruth":"Read me the number once more. I've waited six years and I'm writing it on the good paper.","audit":"Tell Vale I want the page as well as the apology. Next week's clerk won't know what he promised."}
}

# A witness may offer different terms for one of the ordinary settlements.
const GUARANTEES = {
	"print_run": {"ending":"publish", "actor":"ren", "chapter":"8", "decision":"station", "skill":"Persuasion",
		"line":"Publish Ren’s facsimiles with Len’s permission",
		"letter":"Ren sends the first copy to Len on the morning train. Len initials the page that calls him freight. At the inquiry the company cannot dismiss the story as a typesetter’s error."},
	"wage_clause": {"ending":"sign", "actor":"mara", "chapter":"4", "decision":"quiet", "skill":"Persuasion",
		"line":"Sign Mara’s wage clause · split the 24 credits with the kitchen",
		"letter":"Mara counts twelve credits onto the white enamel counter. The cooks sign for their pay one by one. Your new seat still owes the city a dry Saturday, but it cannot charge the kitchen for it."},
	"second_key": {"ending":"leave", "actor":"nell", "chapter":"4", "decision":"letter", "skill":"Charm",
		"line":"Leave with Nell · give her the ledger’s second key",
		"letter":"Nell slips the little brass key onto her bootlace. The first woman who comes looking for a missing wage slip finds two people able to open the book, even while you are away at a table."}
}
