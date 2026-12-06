extends RefCounted

const HOUSE = {
	"jeanette":{
		"hello":"See that patch of bare floor? Everyone thinks somebody important’s about to arrive. I spilled a gin there. Come on, help me spoil the illusion.",
		"known":"The boy who chalks our scores did your last hand on the back of my programme. Now I’ve no idea who’s playing second. Sit here and tell me if he got the hand right.",
		"warm":"I saved you the chair with the bad leg. Anyone who sits too close slides your way. Aren’t I thoughtful? The gallery is open to you, by the way. I told them myself.",
		"other":"Therese put you on the list in ink. She does her oldest friends in pencil. I’m trying very hard not to be curious.",
		"cold":"Darling, I lend out the floor readily enough. My chair’s rather more particular. You can stand there till the tune changes.",
		"declined":"Still got a pulse? Good. Give the drummer something to aim for. Your chair’s right where you left it.",
		"kin":["Come here, love. I’ve had half the harbour leaning on my arm and all evening I wanted your hand in mine. Tell me who you beat.","I’ve been scandalously faithful to the accounts. Do kiss me before I take up bookkeeping for good.","I told the porter to knock before he comes upstairs. We have a perfectly good bell, and I have plans for your collar."],
		"family":["There’s my third signature. Take your shoes off, sweetheart. Nobody upstairs has to look respectable.","I saved you the quiet end of the settee. Family gets the best seat, even when they’ve beaten me at cards."],
		"win":"Jeanette tips her last spade into your pile. ‘Oh, I counted it. I just wanted to see you reach across for it.’",
		"gift":"She puts the bandleader’s ivory baton in your hand. You can call the late set at the bandstand.",
		"loss":"‘Same chair next time? I’d hate to think you only liked me when I was losing.’ She leaves the place set for you."
	},
	"therese":{
		"hello":"If you’re seeking work, the band has been paid and the floor is staffed. If you came to dance, you may put your coat on my chair. The attendant has been on her feet since six.",
		"known":"I had your last result before the morning edition. The cloakroom boy won a week’s tips on it. I’ve asked him to buy decent shoes.",
		"warm":"The porter has your name. You may use the gallery even when I’m away. If he asks you for a sponsor, send him to me with his wages envelope.",
		"other":"My sister invited you. I honour her invitations. I should still like to know whom I am admitting.",
		"cold":"You may enjoy the public rooms. I should prefer to conduct our business with the office door open.",
		"declined":"Your answer stays between us. The porter still has instructions to let you up. A chair is a straightforward thing to offer a friend.",
		"kin":["I moved my papers off your side of the bed. It took me half an hour. Come upstairs and make it worth the trouble, my dear.","Three signatures and still nobody remembers to order coal. I’ve done it. Now give me your cold hands.","Leave the accounts. I know precisely how late it is. For once I should like to be the reason you miss the last tram."],
		"family":["Your key fits every lock mine does, dear. Sit beside me. I’ve kept the good tea for the smell of it.","I declined a perfectly solvent tenant for those rooms. I rather like the one we have."],
		"win":"Therese recounts, signs and offers you the pencil. ‘Your arithmetic is sound. Your habit of smiling before you take the ten is less so.’",
		"gift":"She gives you her silver guest seal. The porter will show you the house book and the private notes in its margin.",
		"loss":"‘I’ll keep the chair for you. You lost a deal. The invitation contains no clause about that.’"
	}
}

# Each answer has its own reply and a one-time change in personal regard.
const TOPICS = {
	"jeanette":[
		["Why is the cornet player still here after closing?","Let her finish that chorus.","She wrote it in the cloakroom during her break. Tomorrow she gets her name on the bill. You heard it when I did. Remember that.",2,"Ask whether she paid for the extra hour.","Oh, fetch Therese a second pencil. The first one’s started speaking.",-1],
		["Who keeps the key when you dance?","I’ll keep the door in sight for you.","Would you? There was a time I could dance facing anywhere but a door. Funny what a body remembers. Stay for this one.",2,"I’d charge a kiss to give it back.","‘Then it isn’t yours to hold, is it?’ She loops the ribbon round her wrist.",-1],
		["Why does the photographer stay downstairs?","Let the guests choose who sees them.","Oh, I do like you. He sold one girl’s picture to her husband for the price of a steak. Now he photographs my shoes.",1,"A picture of the owners would sell.","Start with the shoes, duckling. See how far that gets you.",-1]
	],
	"therese":[
		["Why put a lamp by the staff entrance?","So the girls can see who’s waiting.","Precisely. A man complained that it spoiled the frontage. I put the lamp on his account. You may sit down.",2,"A cheaper bulb would do.","The pavement is cheap enough. I’d like them to see all the way to the tram.",-1],
		["What did you buy with your first full house?","Was it the building?","The freehold of the stairs. The first property I owned was a way out. Jeanette bought the rest of the building flowers.",2,"I suppose you pocketed the lot.","I have never confused receipts with profit. Neither has anybody who’s had to meet a payroll.",-1],
		["Why keep two signatures in the bank book?","Each of you should have a say.","Yes. I once mistook doing all the work for the right to make all the decisions. My sister has an excellent memory for that sort of error.",1,"One signature would be tidier.","So would an empty house. I’m very fond of certain inconveniences.",-1]
	]
}

const MUSIC = ["The cornet player’s late set","The house waltz","The dancers’ request"]
const TRACKS = ["jazz","midnight_waltz","quayside_band"]
const GOSSIP = [
	["A dressmaker has chalked the Cellar score inside her cuff. Her escort thinks she keeps looking at the time.","A porter passes a bowl of pennies down the bar. Everyone has a different opinion about who held the ten. The cornet player has taken both sides’ money."],
	["At the rail, two railwaymen lay out the night’s Cassino draw with sugar cubes. A third keeps eating the favourites.","Nobody dances during the wireless results. The band has learned to finish on the last pip, then start again when the room has finished arguing."],
	["A Palace steward comes in by the public door and hangs his cap up himself. For one tune at least nobody asks him to take their coat.","The girls in the balcony have ordered a whole pot of tea for the scorer. They send it up with six different versions of the deciding build."]
]
const FILM = {
	"jeanette":[
		"The last dancers leave. Jeanette pulls the lift gate shut. Her finger hovers over the button for her floor. ‘One last chance to go downstairs, darling.’ You put your hand over hers and press.",
		"Jeanette climbs onto the quilt. One hand lands beside your pillow. ‘Still want that kiss?’ You tilt your head. Her smile widens. You feel her fangs close, and the last note from the piano slips away.",
		"In the dark she offers her wrist. ‘Drink, love.’ You wake to rain on the glass. You lift the heavy sash with two fingers. Three floors below, the porter hums a tune. You can hear every note. You laugh. You feel wonderful.",
		"Jeanette puts the third key in your palm. ‘Listen to that. I give you another life and the first thing you do is wake the neighbours.’ She kisses your knuckles. ‘Come on, partner. Let’s sign.’"
	],
	"therese":[
		"Therese closes the office book. ‘I’ve explained the terms. I seem to have left one thing out.’ She kisses you. In the lift she keeps hold of your hand all the way up.",
		"Therese lays her jacket over the bedpost and loosens her collar. The mattress dips as she comes closer. ‘Tell me when.’ You whisper, ‘Now.’ Her glasses brush your temple. Then her fangs close.",
		"Therese holds her wrist to your lips. ‘Stay with me.’ You drink. When you wake, the stiff brass latch turns easily in your hand. You hear rain strike each leaf in the courtyard. You had forgotten it could feel this good to get out of bed.",
		"Therese fastens the third key to your watch chain. Her fingers linger. ‘I had a speech prepared.’ You ask if she’d like to give it. She laughs. ‘Tomorrow night, my love. We have quite a few of those now.’"
	]
}
