extends RefCounted

const WEEKLY_COURTSHIPS := ["Nell","Beatrice Pike","Dot Pike","Ida Sill","Hettie Pike","Agnes Roe","Kit","Milo Chen","Cellar cashier","Osric Bell","Connie Reed","Vi Croft","Mara","Martin Fuse","Mabel Reed"]
const VENUE_COURTSHIPS = preload("res://data/venue_courtships.json")

static func venue_courtship(who: String) -> Dictionary:
	return VENUE_COURTSHIPS.data.get(who,{})

static func weekly_courtship(who: String) -> bool:
	return who in WEEKLY_COURTSHIPS or VENUE_COURTSHIPS.data.has(who)

static func weekly_familiar(game,who: String) -> bool:
	var rapport: Dictionary = game.relationship_record(who)
	return rapport.get("weekly_answers",rapport.get("personal_replies",{})).size() >= 3

# The invitations belong to this playable character, across all their circuit decks.
# Each person's first line belongs to the player. The second belongs to the resident.
const LINES := {
	"Marcel Finch":["Would you leave your book of fixtures here and walk with me?","Come in. I found a grocer who still sells those bruised pears cheap at closing. Try one before I put them on the stove."],
	"Alice Dyer":["Walk to the quay with me? There’s a packet due on the tide. I’d like to see it come in.","Shut the window a minute. I want to hear how your hand went before the crane starts up again."],
	"Vi Croft":["When the last cue goes back, would you take a walk with me?","Put the chalk away. You get the next shot after you tell me how your evening went."],
	"Connie Reed":["If you get a night off the board, would you keep a little of it for me?","I put the shift slip on the mantel. If I start reading it at supper, turn it over for me."],
	"Edna Spur":["The timetable says I can spare a dance. Can you?","There's tea. The last train was late and for once I was glad of the company."],
	"Flora Wren":["Could I put my name on the back of your dance card?","Mind the little vase. I brought the one good stem home for you."],
	"Avis Gale":["Must the lift go straight down? I’ve rather enjoyed the company.","Let the wind have the roof tonight. Your slippers are warming by the grate."],
	"Silas Key":["Do you keep an evening off the books for somebody you like?","I'm off the clock. Tell me the best thing that happened before I guess it wrong."],
	"Alma Veil":["May I see you after they take the ropes down?","Come in. You've had enough people holding doors for you. Take my chair instead."],
	"Nell":["May I walk you home, even if you make me carry the chips?","I kept the crisp ones for you. Come and tell me the hand the wireless missed."],
	"Beatrice Pike":["Could we take our supper out by the bridge again?","The pot’s on the stove. I made supper, so you get the washing-up. I’ve saved you the corner of the pudding."],
	"Dot Pike":["Could I wait for you after the glasses are put away?","Mind the top step. I brought the old practice pack home. You can call the first hand."],
	"Hettie Pike":["Would you take the long way home with me?","I put the score slate by the door. It can stay blank till supper’s over."],
	"Milo Chen":["Could I wait for you when the last towels go up?","Set your things down anywhere. I’ve left us a dry patch on the table."],
	"Cellar cashier":["May I walk with you when you close the cash book?","The pencils can wait till tomorrow. Pick a cup. There’s a riddle under the one with the chipped handle."],
	"Osric Bell":["Would you take a walk with me and leave the case here?","I put the kettle on when I heard you at the foot of the stairs. If that sounds like a sales trick, you can have the first cup free."],
	"Kit":["Mind if I lean on you? That chair’s had enough for one night.","Listen. No squeak. I did the loose board by the bed while you were out."],
	"Mara":["Supper for two? I’m asking for your company, not your cooking.","I had a perfectly good supper ready. Then I heard your step and burnt the toast."],
	"Martin Fuse":["Could I catch you when you put the tools down? I’d like a little time just with you.","Come in. I know that squeak’s getting worse. Sit down first. It can go on squeaking while we eat."],
	"June":["Save me the dance after the one on your card.","Shoes off. I've got a new step and the people downstairs deserve a quiet night."],
	"Ren Navarro":["Would you print my name beside yours on a dance card?","Come and look at the first pull. I left a black thumbprint saving the best bit for you."],
	"Agnes Roe":["Walk me home? I like listening to you even when the pump works.","There's a warm brick at the foot of the bed. I know what that pier wind does to your feet."],
	"Mabel Reed":["If you painted our names together, would you let the ink dry?","Look at your sleeve. You’ve brushed the board again. Come here, I’ll get the blue off."],
	"Julian Bellis":["Save the stool beside you when the house lights go down?","I've hung a bedsheet for a screen. Tonight the whole audience can fit on our settee."],
	"Ida Sill":["May I buy you the first dance after the bar shuts?","I've hung the keys on the nail. For once if a bell rings, somebody else can answer it."],
	"Gus Vale":["Could I tempt you away from the bar for a late supper?","There's stew under the lid. I saved the heel of the loaf because you always go for it."],
	"Otto Reed":["What would it take to get a whole chorus alone with you?","Listen to this record. There’s a little run in the middle I wanted you to hear first."],
	"Bess Snow":["When the last glass is cleared, may I have the walk home?","There you are. Put your coat by mine. Tell me everything from the deal after I left."]
}
const MEMORIES := {
	"Marcel Finch":["Marcel peels a pear in one long strip. He learnt it waiting for the cashier to lock up; you get yours halfway round before it breaks.","On the walk home Marcel points out the tradesman’s entrance he used as a runner. He fits his thumb into the hollow his bell wore in the wood.","You take turns at the little stove. Marcel likes his toast nearly black and won’t let you scrape it."],
	"Alice Dyer":["Alice shows you the chalk marks on a sling of packing cases. The tally is short by one.","You sit on an upturned punt and watch a boat come home stern first. Alice knew the steersman when neither of them could swim.","Alice puts her scorecard beside yours. She wants to know which build you would have taken, and waits while you work it out."],
	"Vi Croft":["You turn the baize brush while Vi takes the chalk out of the bristles.","Vi shows you the cue her father weighted with a farthing.","You draw the old billiard curtain together. The room seems twice as quiet."],
	"Connie Reed":["Connie folds the shift list so the blank side faces up and asks what you’d do with a whole Sunday.","Connie teaches you the low line of the duet. She’s been waiting years for somebody who’ll sing it slowly.","Connie repairs the catch on her lunch tin. You hold it shut while she threads the pin back in."],
	"Edna Spur":["Edna gives you the blunt punch to try on a spoiled ticket.","She points out the nail where the last conductor leaves his cap.","You help her wrap a cup in newspaper for a driver with another run to make."],
	"Flora Wren":["Flora strips the thorns before handing you the stem.","You turn a cracked vase to its good side. Flora says every wedding photograph shows that vase.","She writes three names on a bouquet card. The stagehands bought it between them."],
	"Avis Gale":["You help Avis get the brass gate quiet enough to hear the piano downstairs.","She shows you how to tell fog from chimney smoke by a light on the quay.","Avis gives you the corner seat for the last lift ride. The whole town fits in the window."],
	"Silas Key":["You and Silas tally the unused coat checks. He keeps the torn ones for spills.","Silas folds a score slip into an envelope without wetting the gum.","He takes out his first pay packet. A whole week to earn the boots he wore through in a winter."],
	"Alma Veil":["Alma shows you how to knot the ropes without marking the velvet.","You help her put the last chairs away in the order the cleaners like.","She names the first three girls who worked the room. Their initials are still under the counter."],
	"Nell":["She folds a paper fish out of a tram ticket. You keep the crooked tail.","She saves the end of the vinegar bottle for the last portion. You do the same.","On the stairs she points out the window where Len used to wait up for her."],
	"Beatrice Pike":["Beatrice buys two buns on the way home and makes you guess which bakery she trusts.","You wash the mixing bowl while Beatrice shows you how much flour she puts aside for the next loaf.","You take the table by the bridge. Neither of you knows how they make the fish so crisp, and Beatrice is happy to leave it that way."],
	"Dot Pike":["Dot plays you a recording of her first score call. She laughs at the bit she used to skip.","Dot holds the door for you with her hip. Both her hands are busy carrying the cakes she bought with her own tip money.","You lay out a puzzle hand. Dot has to start the count twice because you keep making her laugh."],
	"Hettie Pike":["You hold the slate while Hettie rubs away a pigeon she drew waiting for the wash.","She adds up the shop signs as you walk and says the baker’s the only one whose prices make a good sum.","Hettie writes the return address on a letter. She asks you to hold the lamp, then tells you when to look."],
	"Milo Chen":["Milo shows you which spoon has a crack under the painted rose. It’s the one he gives himself.","You watch a bicycle go by without its lamp. Milo guesses where it’ll hit the next rut. He’s right.","You lay the dishcloth on the radiator in the folds Milo uses at work. He calls it good enough for royalty."],
	"Cellar cashier":["Rose writes a little sum on a scrap and waits until you notice the upside-down six.","She uses the old till pencil to cross a stale loaf off the grocer’s list and buys one fresh roll each.","You trade riddles while the kettle boils. Rose lets you have an extra guess when you come close."],
	"Osric Bell":["Osric bends a paper clip into a new catch for the sugar tin. He insists the lid was always worth keeping.","You take a letter across the station yard. Osric walks further than he needs to so the talk can run on.","He tells you which town sells the worst railway tea, then fills both your cups from the pot he brought himself."],
	"Kit":["You steady the chair while Kit feels for the loose wedge.","Kit shows you the mark left by the first tool he ever bought.","You walk slowly enough to hear the last furnace whistle. Kit counts it under his breath."],
	"Mara":["Mara measures supper by bowls, never plates. Tonight you help wash them.","She lets you copy the recipe with the burnt corner. The stain hides the salt.","You put the last bowl aside together for the porter on the morning shift."],
	"Martin Fuse":["You turn the lamp while Martin finds the screw that’s scratching the sill. Then you sit where the lamp was and ask him about his day.","Martin shakes a screw out of his good coat. He puts it in the saucer and hangs his coat up again without a word. You do both laugh over the tea.","Martin shows you the first catch he ever put in backwards. He’s kept the screws in a matchbox. You put the lid on before either of you can lose them."],
	"June":["June shows you where she darns her dance shoes. From the rail it looks like silver.","She lets you lead a turn. Neither of you counts aloud.","You hold the cloakroom door while she changes into the flat shoes she keeps for the walk home."],
	"Ren Navarro":["Ren shows you how a printer can read a name backwards.","You help spread the wet handbills so the red will dry before midnight.","Ren gives you the clean proof to hold. This time the composer has the right credit."],
	"Agnes Roe":["Agnes rolls two washers across the rail. You listen for the cracked one.","You keep the inspection lamp steady while Agnes reads a worn maker’s mark.","Agnes lets you wind the good rule back into its case. Her father made the catch."],
	"Mabel Reed":["Mabel lets you mix the blue for the fixture board.","You hold the ladder while Mabel paints the smallest name as carefully as the champion’s.","She slips the two of you into a sketch of the crowd. Only you know where to look."],
	"Julian Bellis":["Julian shows you a glass slide by the light under the bar.","You wind a strip of blank leader while Julian puts a nicked reel right.","Julian leaves the shutter open after the last title. For a minute you can hear the sea from his booth."],
	"Ida Sill":["Ida shows you the old licence pinned behind the new one.","You count the clean glasses with her. One is always left out for the night porter.","Ida turns the last chair down again. The two of you sit there after the others have gone."],
	"Gus Vale":["You help Gus wrestle a sack of coal off the cellar step.","Gus shows you the sixpence pressed into the plaster above the stove.","You share the first slice of the loaf the baker leaves at his back door."],
	"Otto Reed":["Otto taps out the break he used to play with the house band.","You sort his request slips by tune. Three names turn out to be the same waltz.","He plays the chorus he never wrote down and waits to hear if you remember the ending."],
	"Bess Snow":["Bess shows you how to balance a tray on two fingers.","You help her put a clean ribbon on a split tray handle.","Bess lets the other girls take the last tram. You walk with her as far as the bridge."]
}

# Rebukes follow the same standing thresholds, in the speaker’s own voice.
const REBUFFS := {
	"Marcel Finch":["You’ve had my answer. The doorman can see you out.","I’ll buy you a drink on the floor. My evenings are my own.","Ask me after a match when you haven’t got a favour to ask. I’d like to know if you still would."],
	"Alice Dyer":["Walk on. I can get home by myself.","I’ve a shift to catch. Goodnight.","Ask me when we’ve had a chance to know each other away from the table."],
	"Nell":["You’ve a nerve. Find another doorstep.","Thanks, but I’ll walk myself home.","Carry the chips first, silver tongue. Then we’ll see."],
	"Beatrice Pike":["My evening’s my own. Kindly leave me to it.","I’ll feed you with the rest. That’s the invitation.","I like a conversation that lasts past the first cup. Let’s see if we have one."],
	"Dot Pike":["You heard my answer over the whole room. Don’t ask me to say it twice.","I’m taking the walk home on my own, thanks.","I’d like to see how we get on when neither of us has to mind the score."],
	"Hettie Pike":["I’ve shut the book. Go and find yourself another seat.","I’ve a walk home already. Thank you, all the same.","Give me a little longer. I’d like to know what we talk about when the scores are put away."],
	"Milo Chen":["Leave that elbow off the counter. I mean it.","I’d sooner walk on my own when the shift’s over.","Stay for a cup first. I’ve only seen you when somebody’s wanted another deal."],
	"Cellar cashier":["Take your receipt. The rest of my evening is mine.","You can talk to me while I do the figures. I’m going home alone.","Let me get to the end of this page. I’d like to see you when neither of us has a sum to prove."],
	"Osric Bell":["You’ve bought enough trouble with me. Keep your evening.","We can have a cup at the bar. I’d like the walk home to myself.","Come by again when you haven’t anything to collect. It’d be good to start there."],
	"Kit":["Take your elbow off my bench. We're done.","Best keep both feet under your own chair.","It'll take more than a loose chair leg to get me on your arm."],
	"Mara":["After what you did? My kitchen door is over there.","I'll give you supper. That's all I’m offering.","Hold on to that invitation. I haven't tasted your cooking yet."],
	"Martin Fuse":["Last orders for you. I’ll decide when the door’s shut.","I’m glad you asked plainly. I’d rather leave it where it is.","I’m still getting to know you. There’s no harm in sitting a little longer first."],
	"June":["I'd sooner dance barefoot over broken glass.","My card’s full. I hope you enjoy the music.","Easy, darling. We haven't even managed the turn together yet."],
	"Ren Navarro":["If I printed what I think of you, they'd seize the edition.","I'll set the handbill. Leave my name off your dance card.","That's a handsome first proof. I wouldn't send it to press just yet."],
	"Agnes Roe":["Take that line somewhere else before I lose my temper.","I like the walk on my own, thanks.","You’re moving a bit fast. Give the mechanism a chance to catch."],
	"Mabel Reed":["I wouldn't paint your initials on a dustbin.","I’ll put your score on the board. Let’s leave it there.","Steady. Even my quickest paint needs a night to dry."],
	"Julian Bellis":["I wouldn’t let you into my booth with a paid ticket.","I work better with the booth to myself.","That sounds like the last reel. Take me to the first one first."],
	"Ida Sill":["Don't lean across my bar and try that on me.","I'd rather close up on my own.","You can ask. I can finish counting the till and keep you guessing."],
	"Gus Vale":["You’ve worn out your welcome. Don’t try for anything else.","I'll stick to pouring, thanks.","Another time. I have to know if you can peel an onion first."],
	"Otto Reed":["You had your chance to treat me decently. Keep your chorus.","I’ll take a request for the band. That’s as far as it goes.","You come in very pretty on the downbeat. Let's see if you can keep time."],
	"Bess Snow":["You've mistaken my waiting on you for an invitation. Stop.","Thank you, but I'm going straight home.","It's quite a long walk. Let me see how you do with half of it first."],
	"Vi Croft":["Keep off my rail. I've heard enough.","Just a game for me, thanks.","A fine opening shot. There’s a lot of cloth left between us."],
	"Connie Reed":["The board’s closed to you when I keep it.","Thank you for asking. I’d rather we kept to a game now and then.","I keep my free evenings fairly close. Ask me again when we know each other better."],
	"Edna Spur":["I wouldn't hold the tram one second for you.","No, thank you. I have a train to meet.","Perhaps on a night you aren't counting the minutes."],
	"Flora Wren":["There isn't a flower in the shop that would make that welcome.","I'll tie your buttonhole. The dance is yours to find.","One dance card at a time. I'm still writing this one."],
	"Avis Gale":["The lift's downstairs. Take it.","I’d prefer a quiet ride home.","You’ve gone straight for the top floor. Try the stairs with me first."],
	"Silas Key":["Close the book. You've no credit here.","I keep my evenings to myself.","A generous offer. Let me make a few more entries before we settle."],
	"Alma Veil":["You know exactly where the door is.","When the ropes come down I'm off duty. Good night.","Ask me after you’ve helped stack a few more chairs."]
}
const PROPOSALS := {
	"Marcel Finch":"I took Thursday off and spent half of it packing to see you and the other half packing to leave. Could I leave my things here? I’d like Thursday morning with you as well.",
	"Alice Dyer":"Mum asked where to leave my clean overalls. I nearly gave her your address. How would you feel about making that my address too? I’ll still be up for the first boat.",
	"Ida Sill":"I have a little case packed behind the bar. Give me a key if you'd like me to carry it up your stairs.",
	"Gus Vale":"There's a pot big enough for two at my place. Shall I bring it over, along with the rest of my things?",
	"Vi Croft":"I spend more time on your landing than in my room. Let me bring my case over and stay.",
	"Connie Reed":"The clerk asked where he could find me on my nights off. I nearly gave him your address. Would you like me to have a key of my own?",
	"Edna Spur":"I'd like to put one address on both our luggage labels. Would you give me a key?",
	"Flora Wren":"I brought a bulb for your windowsill. I'd like to be there when it flowers. Shall I move in?",
	"Avis Gale":"I'd trade the best view on the roof for a window we could open together. Is there room for me?",
	"Silas Key":"I know which key I want on my ring. Could we live together?",
	"Alma Veil":"I'd like to come in by the front door knowing I live there. With you. Shall I bring my things tonight?",
	"Nell":"I've brought supper to your landing often enough. I'd like to put my own key in the door. Would you like that too?",
	"Beatrice Pike":"My cook asks which door I’m going home to now. I’d like to give her one answer. Could I bring my things here? I’ll still have evenings of my own, and I hope you will too.",
	"Dot Pike":"There’s a shelf at your place that would just take my wireless. Would you like me to bring it over, with the rest of my things? I’ll still be walking home with the girls after closing.",
	"Hettie Pike":"I’ve got the address right without having to copy it. Would you like me to write it on my own letters, too? I’d bring my slate and the good saucepan.",
	"Milo Chen":"I know where you leave the cups and which step you miss in the dark. I’d like to put my own things somewhere I can find them there. How would you feel about that?",
	"Cellar cashier":"My accounts can stay at the Cellar. I’d like to bring my chair and my books to your place. Could we set two places that belong to us?",
	"Osric Bell":"I packed my samples to go on the road and left my clean shirts on your landing. Would you mind if I left them inside next time, with the rest of my things?",
	"Kit":"That chair has good years left. So have we, I hope. Shall I bring my tools over and stay?",
	"Mara":"I’d like a drawer in your kitchen, and I’d like to wake up next to you. Is there room for me?",
	"Martin Fuse":"I’ve been thinking I’d like one address to go back to. Will you let me come home with you when I leave work? I can find a place for the tools when I get there.",
	"June":"I keep dancing past the turn to my own door. Give me a key to yours and I’ll stop pretending it’s an accident.",
	"Ren Navarro":"I want our names on the same bell. I can set the little card myself. May I?",
	"Agnes Roe":"There's one shelf I’d want for my tools. The rest we can work out. Shall we make a home together?",
	"Mabel Reed":"The letters on your door could stand repainting. What if I put my name there too?",
	"Julian Bellis":"I used to want the best seat in the picture house. Now I’d rather have the chair beside yours. Will you have me?",
	"Bess Snow":"I know every crack between your door and mine. I'd like to make the walk once, carrying my bag. May I?",
	"Otto Reed":"I'm tired of playing the last chorus alone. What do you say I bring my records over and stay?"
}

const FAREWELLS := {
	"Marcel Finch":"I lay awake with my thumb on your wrist. I could feel my own pulse in it. Yours never came. I’ve gone back to the room above the Palace. I wish I’d had the nerve to tell you before I left.",
	"Alice Dyer":"I’ve taken my boots. Your key’s under the blue saucer. I counted the whole watch between one breath and the next. I can’t lie there counting again.",
	"Nell":"I wanted to leave you something hot to eat. I kept thinking how many times the food was still there in the morning. I was frightened enough to bolt, and I’m sorry. I left your key in the chip paper.",
	"Beatrice Pike":"The kettle boiled dry while I sat listening for your breath. This morning I couldn’t make myself lift the lid. I took my things back to the room over the kitchen. Your key is under the sugar bowl.",
	"Dot Pike":"I came in late and sat beside you. There was just the clock. I know how long a minute lasts, but I counted three before you drew breath. I’m sorry I crept out. You’ll find your key in the card box.",
	"Hettie Pike":"I wrote you three notes before I could bring myself to leave one. There was no breath against my hand all the time I counted. Your key is with the chalk. I wish I’d said goodnight before I left.",
	"Milo Chen":"I brought a warm towel to the bed. Your hand stayed cold after it had gone damp. I’m back above the brewery. I’m sorry I couldn’t ask you what happened.",
	"Cellar cashier":"I counted from the clock and started again. You hadn’t taken a breath. I left the key beneath a cup and went to Ida’s. Please give me a little time.",
	"Osric Bell":"I put my hand to your throat and felt nothing. I’d have given everything in my case for one movement. My shirts are gone. I left the key where you’d know to look.",
	"Kit":"The loose board by the bed will hold. I knelt there last night trying to hear you breathe. I couldn’t. I’m sorry I went before you woke.",
	"Mara":"I made broth because you were so cold. When I put the spoon to your lips I saw your teeth. I’ve gone back to my kitchen. I’m sorry I couldn’t stay to say this.",
	"Martin Fuse":"I heard the door open and lay still. Then I felt your hand and I wished there was anyone at all I could ask about it. I left the spare key in the saucer. I’m sorry.",
	"June":"I spent a whole record counting between your breaths. The needle came to the end first. I’m sorry. I’ve taken my shoes and gone home.",
	"Ren Navarro":"I set this down three times. It still sounds mad on paper. You had no pulse, and then you opened your eyes. I was afraid. Forgive me for leaving a note.",
	"Agnes Roe":"I know when something has stopped. I sat by the bed with two fingers on your wrist until I couldn’t bear it. I’m sorry. Keep the warm brick.",
	"Mabel Reed":"I painted our names on one card. I’ve taken it with me. I saw the blood on your cuff last night and remembered how cold your hand was. I’m sorry I didn’t wake you.",
	"Julian Bellis":"I could call it a trick of the light in a picture house. In our own bed I knew better. I’m sorry I ran. I folded the screen and left it in the drawer.",
	"Ida Sill":"I’ve shut a bar alone for twenty years. It takes a lot to frighten me. Last night I listened for your breathing and heard only the clock. I’m sorry. The key’s here.",
	"Gus Vale":"I lit the stove for your cold hands. A whole hod of coal went through it and your fingers stayed like ice. I packed before dawn. I’m sorry, love.",
	"Otto Reed":"For once I wish my ear were worse. With my head on your chest I could hear the band two streets away. From you, nothing. I was frightened. I’m sorry I left you to find a note.",
	"Bess Snow":"I’ve carried enough trays to know what a fresh cut looks like. Yours closed while I was still looking for a cloth. I’m afraid to ask you how. I’m sorry I left the way I did.",
	"Vi Croft":"I thought you were asleep. I laid my cheek against your mouth and there wasn’t even a breath. I’m sorry. I went out as quietly as I could.",
	"Connie Reed":"I waited for a breath and thought I’d missed it. Then I waited for another. I can’t keep coming home afraid I’ll find you dead. I’ve left the key beside the shift slip.",
	"Edna Spur":"I caught the first tram. I’d have missed it gladly if I could have felt one beat at your wrist. I’m sorry you had to come home to this.",
	"Flora Wren":"Please water the bulb. I was going to wait until it opened, but last night I saw you smile in the lamp light. I can’t get those teeth out of my head. I’m sorry.",
	"Avis Gale":"I’ve been stuck in a dark lift without a moment’s fear. Last night, when you put that cold hand on my throat, I was afraid in my own bed. I’m sorry. I had to go.",
	"Silas Key":"I’m leaving the key, the rent to Friday and the truth. I felt for your pulse. There was none. I’m sorry I was too frightened to ask what happened to you.",
	"Alma Veil":"You got up in the dark after I’d lain there sure you were dead. I held still till morning. I’m so sorry. I can’t spend another night pretending I’m not afraid."
}

static func book(game) -> Dictionary:
	return game.apartment().get("household",{})

static func resident(game) -> String:
	var link: Dictionary = game.Relationships.current(game)
	return game.Relationships.other_name(game,link) if link.get("kind","")=="home" else ""

static func home_link(game) -> Dictionary:
	var link: Dictionary = game.Relationships.current(game)
	return link if link.get("kind","")=="home" else {}

static func uneasy(game) -> bool:
	var link:=home_link(game)
	if link.is_empty(): return false
	return int(game.profile.apartments[link.owner].household.get("uneasy_nights",0))>0

static func custom_companion(game) -> bool:
	var link:=home_link(game)
	return not link.is_empty() and link.owner=="" and game.persona_id()!=""

static func home_tonight(game) -> bool:
	var who:=resident(game)
	if who=="" or not game.at_night_post(who,"apartment"): return false
	if custom_companion(game): return true
	var id: String=game.backstories.ids.get(who,"")
	var file: Dictionary=game.circuit_file()
	if file.people.get(who,{}).get("status","alive")!="alive": return false
	if id!="" and file.get("relief_shift","")==id and game.inquiry().get("12","")!="witness": return false
	return not (who == "Mara" and game.Ninth.mara_withholds_backing(game)) and not (id=="mara" and file.get("kitchen_promise","")=="broken")

# A lasting story outcome takes precedence over the domestic greeting.
static func reconcile_story(game) -> void:
	var undo := apply_separation(game)
	if undo.is_valid() and game.save() != OK: undo.call()

static func mara_staff_separation(game) -> String:
	var link: Dictionary = game.Relationships.current(game)
	if link.get("name","") == "Mara" and link.get("owner","") == game.persona_id(): return link.kind
	return book(game).get("mara_staff_separations",{}).get(game.state.color,"")

static func confidence_breach(game, actor: String) -> String:
	match actor:
		"Bess Snow":
			match game.BlueNote.bess_boundary(game):
				"iona": return "Bess ended the relationship after your boundary objection cost her the towel round."
				"maris": return "Bess ended the relationship after your public account cost her the deposit for her family portrait."
		"Mae Orr":
			if game.NightMail.mae_named(game): return "Mae ended the relationship after you accused her on the wireless and she lost her press seat."
	return ""

# Apply the split within the same save as the refusal, death or broken promise.
# The caller can restore both sides of the agreement if the write fails.
static func apply_separation(game) -> Callable:
	var link: Dictionary = game.Relationships.current(game)
	if link.is_empty() or link.kind == "family" or link.owner != game.persona_id(): return Callable()
	var who: String = link.name
	var file: Dictionary = game.circuit_file()
	var threatened: bool = who == "Mara" and game.Ninth.mara_withholds_backing(game)
	var reason: String
	if file.people.get(who,{}).get("status","alive") == "dead":
		if who == "Alice Dyer":
			reason = "Alice did not come off the Night Mail."
		else:
			reason = "%s died." % game.Social.NAMES.get(who,who)
		if link.kind == "home": reason += " The spare key still hangs by the door."
	elif threatened:
		reason = "Mara ended the relationship after you threatened to name her staff."
		if link.kind == "home": reason += " She returned your spare key."
	elif not confidence_breach(game,who).is_empty():
		reason = confidence_breach(game,who)
		if link.kind == "home": reason += " She returned your spare key."
	elif game.Social.refuses(game,who):
		reason = who + (" returned the key. " if link.kind == "home" else " ended the relationship. ") + game.Social.refusal(game,who)
	elif who == "Mara" and file.get("kitchen_promise","") == "broken":
		reason = "Mara ended the relationship after you broke your promise to the kitchen."
	else: return Callable()
	var home: Dictionary = game.apartment()
	var previous := book(game)
	var had_household := home.has("household")
	var next := previous.duplicate(true)
	if threatened: next.get_or_add("mara_staff_separations",{})[game.state.color] = link.kind
	next.erase("resident")
	next.erase("moved")
	var evening: Dictionary = next.get("shared_evenings",{}).get(who,{})
	if evening.get("status","") in ["planned","missed","postponed"]: evening.status = "closed"
	next.get_or_add("separations",{})[who] = reason
	if file.people.get(who,{}).get("status","alive") == "dead":
		next.get_or_add("bereavements",{})[who] = int(home.night)
	remember(next,who,"ended",int(game.apartment().night))
	var date: Dictionary = game.apartment().get("following",{}).get("people",{}).get(who,{})
	var was_dating: bool = game.Relationships.courtship(date) == "romance"
	if was_dating: game.Relationships.set_courtship(game,who,date,"professional")
	home.household = next
	return func():
		if had_household: home.household = previous
		else: home.erase("household")
		if was_dating: game.Relationships.set_courtship(game,who,date,"romance")

static func remember(record: Dictionary, who: String, event: String, night: int) -> void:
	record.get_or_add("history",{}).get_or_add(who,[]).append({"event":event,"night":night})

static func distant(game,who: String) -> bool:
	var key: String=game.Relationships.npc_key(game,who)
	var local:=book(game)
	if local.get("former_partners",{}).has(key) or (not local.has("former_partners") and local.get("departed",{}).has(who)): return true
	if not key.begins_with("player/"): return false
	var other: Dictionary=game.profile.get("apartments",{}).get(key.trim_prefix("player/"),{}).get("household",{})
	return other.get("former_partners",{}).has(game.Relationships.player_key(game.persona_id())) or (game.persona_id()!="" and other.get("departed",{}).has(game.persona_name()))

static func eligible(game,who: String) -> bool:
	if who in game.Relationships.SISTERS or not game.story_available() or game.state.get("practice",false): return false
	if who == "Mara" and game.Ninth.mara_withholds_backing(game): return false
	if not confidence_breach(game,who).is_empty(): return false
	if not game.Social.compatible(game,who) or game.Social.refuses(game,who): return false
	if not game.Relationships.may_court(game,who) or distant(game,who): return false
	var id: String = game.backstories.ids.get(who,"")
	var file: Dictionary = game.circuit_file()
	if file.people.get(who,{}).get("status","alive")!="alive": return false
	return id=="" or file.get("relief_shift","")!=id or game.inquiry().get("12","")=="witness"

static func tier(game,who: String) -> int:
	if distant(game,who): return 0
	if game.relationship_value(who) <= 2: return -1
	var wallet: Dictionary=game.progress(game.state.color)
	var id: String=game.backstories.ids.get(who,"")
	var file: Dictionary=game.circuit_file()
	var person: Dictionary=file.people.get(who,{})
	var trust: int=int(person.get("trust",0))-int(person.get("suspicion",0))
	var affinity: int=wallet.rivals.get(who,{}).get("affinity",0)
	var regard: int=wallet.visitors.bonds.get(id,{}).get("regard",0)
	var bond: String=game.Relationships.courtship(game.apartment().get("following",{}).get("people",{}).get(who,{}))
	if mini(trust,mini(affinity,regard))<0 or bond=="private" or (id=="mara" and file.get("kitchen_promise","")=="broken") or game.statements.record(game,id).get("ending","")=="exposed": return -1
	var evenings: int=book(game).get("evenings",{}).get(who,{}).get("count",0)
	if bond=="romance": return 4
	var earned:=maxi(trust,maxi(affinity,regard))
	if game.private_games.friendly(game,who): earned=maxi(1,earned)
	return mini(4,earned+evenings)

# The same person can be reached through the bar, table and apartment. Rest
# starts a new encounter; changing screens or reloading does not.
static func social_attempt(game,who: String) -> Dictionary:
	return book(game).get("social_attempts",{}).get(who,{})

static func can_flirt(game,who: String,on_appointment := false) -> bool:
	if game.relationship_value(who) < 6: return false
	if game.Ninth.active(game):
		var dating: bool = game.Relationships.other_name(game,game.Relationships.current(game)) == who
		if dating and not courtship_ready(game,who): return false
		if not dating and who in ["Nell","Beatrice Pike"]: return false
		if who == "Mabel Reed" and not dating:
			if not on_appointment or not ready_for_romance(game,who): return false
	var appointment := social_attempt(game,who)
	if appointment.get("friends",false) or (appointment.has("date_invited") and not appointment.has("date_kept")): return false
	var night: int = game.apartment().night
	var visit: Dictionary = book(game).get("evenings",{}).get(who,{})
	var date: Dictionary = game.apartment().get("following",{}).get("people",{}).get(who,{})
	return eligible(game,who) and visit.get("night",-1) != night and date.get("met",-1) != night and social_attempt(game,who).get("night",-1) != night and not proposal_pending(game,who)

static func proposal_pending(game,who: String) -> bool:
	var answer := social_attempt(game,who)
	return answer.get("pending",false) and eligible(game,who)

static func ready_for_romance(game,who: String) -> bool:
	if not eligible(game,who) or game.relationship_value(who) < 10: return false
	if game.Ninth.active(game) and weekly_courtship(who):
		# Existing couples have already had their first date in an earlier save.
		if game.Relationships.other_name(game,game.Relationships.current(game)) == who: return true
		if who in ["Gus Vale","Dorian Quill"]: return int(game.relationship_record(who).get("personal_topics",0)) >= 3
		return weekly_familiar(game,who)
	var contact: Dictionary = game.apartment().get("relationships",{}).get(who,{})
	var evenings: int = book(game).get("evenings",{}).get(who,{}).get("count",0)
	var familiar: int = evenings + int(contact.get("personal_topics",0)) + int(contact.get("between_hands",0))
	var manner: String = game.Social.details(who).get("manner","open")
	var visits_needed: int = {"open":1,"direct":1,"measured":2,"guarded":3}[manner]
	var standing := tier(game,who)
	return standing >= 4 or standing >= 0 and familiar >= visits_needed

static func courtship_ready(game,who: String) -> bool:
	if not ready_for_romance(game,who): return false
	if not game.Ninth.active(game): return true
	var relation: Dictionary = game.Following.book(game).people.get(who,{})
	if game.Relationships.courtship(relation) == "romance":
		return int(game.apartment().night) >= int(relation.get("met",-1)) + game.QUESTION_INTERVAL
	return false

static func date_line(who: String) -> String:
	var courtship := venue_courtship(who)
	if courtship.has("invitation"): return courtship.invitation
	match who:
		"Alice Dyer": return "There’s a coaster coming in on my next evening off. Find me after work. We can walk down and see her berthed."
		"Ida Sill": return "I’ve got two seats for the operetta next time I’m off. Ask at the bar another evening and I’ll tell you what time to meet me. I’d like to see you somewhere I don’t have to count the change."
		"Dot Pike": return "Come when I’m next on. I’ll get the glasses stacked and we can buy something hot from the chip shop on the way home."
		"Hettie Pike": return "Find me here on another evening. We’ll take the long way past the washhouse. I can point out the window where Elsie made me put the slate."
		"Agnes Roe": return "Come back when I’ve put the tools away. Bring me down to the water and show me how to skip a stone. I’ve tried it twice and I’m still getting my shoes wet."
		"Kit": return "Come when I’m next here. I’ll finish the last repair and we can walk to the quay. I made something I can carry there with one hand."
		"Milo Chen": return "Find me when the towels are hung up. We can walk along the goods road and look at the bicycles in the window. I’d like you there when I’m off the clock."
		"Cellar cashier": return "Another evening, when the drawer’s locked. I’ve a riddle to bring and I’d rather give it to you away from the till."
		"Osric Bell": return "Come by another evening and we’ll take the station road. There’s tea at the far end. The sample case can have the night off."
		"Connie Reed": return "Find me here on another shift. The music shop puts a different record on near closing. I’ve been meaning to hear how the duet ends. We can walk over together."
		"Vi Croft": return "Find me at the Green Rail bar another evening. I’ll leave the cue case here and we can walk to the baker’s window. I’d like your company somewhere I can hear what you say."
		"Mara": return "Come and find me at the Blind Door another evening. The staff have their supper first. After that there’s a little table at the end of the counter. I’d like to eat with you there."
		"Martin Fuse": return "Find me at the Blind Door bar another night. I’ll put the lamp away and we can take the long way down the service lane. I’d like to get to the far end without anyone calling me back."
		"Gus Vale": return "I open the shutters early on my next shift. Come by for a cup before the first kettle goes on for the bar. Alf can keep the key for ten minutes."
		"Dorian Quill": return "Come back next time I’m here. Bring something of yours to read. I have a chair and, with a little shifting, a second chair."
	return "I’d like that. Come and find me on another evening. We’ll have a little time to ourselves."

static func contact_free(game,who: String,site: String) -> bool:
	return not site.is_empty() and game.story_available() and game.patron_available(who) and game.at_night_post(who,site) and game.NightRoster.busy(game,who,site).is_empty()

static func friendship_available(game,who: String,site: String) -> bool:
	if not game.Ninth.active(game) or not venue_courtship(who).has("friend") or not contact_free(game,who,site): return false
	if game.NightRoster.next_chat_day(game,who,site).is_empty(): return false
	if game.Social.refuses(game,who) or distant(game,who) or not confidence_breach(game,who).is_empty(): return false
	if game.relationship_value(who) < 7 or not weekly_familiar(game,who): return false
	var record := social_attempt(game,who)
	return game.Relationships.other_name(game,game.Relationships.current(game)) != who and not record.has("date_invited") and not record.get("friends",false)

static func invite_friend(game,who: String,site: String) -> String:
	if not friendship_available(game,who,site): return ""
	var next := book(game).duplicate(true)
	var record: Dictionary = next.get_or_add("social_attempts",{}).get_or_add(who,{})
	record.date_invited = game.apartment().night
	record.date_site = site
	record.friend_appointment = true
	return appointment_line(game,who,site,true) if store(game,next) else ""

static func appointment_place(game,site: String,who := "") -> String:
	if site.begins_with("town_"): return game.Town.site(game,site.trim_prefix("town_")).name
	match site:
		"asylum": return "the Asylum"
		"service_stair": return "the Service Stair"
		"observatory": return "the Tide Observatory"
	var venue: String = game.LocalInvestigations.site_name(game,site)
	var room: String = game.staff.private_contact_room(game,site,who)
	return "%s rail at %s" % [room,venue] if not room.is_empty() else venue

static func appointment_line(game,who: String,site: String,as_friends: bool) -> String:
	var place := appointment_place(game,site,who)
	var day: String = game.NightRoster.next_chat_day(game,who,site)
	var invitation := "We can meet as friends." if as_friends else "Yes, I’d like to see you."
	if day.is_empty(): return invitation + " Come back to %s on another evening when I’m free." % place
	return invitation + " Look for me at %s on %s." % [place,day]

static func has_appointment(game,who: String) -> bool:
	var record := social_attempt(game,who)
	return record.has("date_invited") and not record.has("date_kept") and not record.get("friends",false)

static func next_appointment(game,who: String) -> Dictionary:
	var record := social_attempt(game,who)
	var site: String = record.get("date_site","")
	if site.is_empty() or not has_appointment(game,who): return {}
	if not game.patron_available(who) or game.Social.refuses(game,who) or distant(game,who) or not confidence_breach(game,who).is_empty(): return {}
	if not record.get("friend_appointment",false) and not eligible(game,who): return {}
	var night: int = game.apartment().night if date_due(game,who) and contact_free(game,who,site) else game.NightRoster.next_chat_night(game,who,site)
	return {"site":site,"night":night} if night > 0 else {}

static func date_due(game,who: String) -> bool:
	var record := social_attempt(game,who)
	if not has_appointment(game,who) or record.date_invited >= game.apartment().night: return false
	if record.get("friend_appointment",false):
		return game.patron_available(who) and not game.Social.refuses(game,who) and not distant(game,who) and confidence_breach(game,who).is_empty()
	return eligible(game,who)

static func date_at_venue(game,who: String,at_home: bool,site := "") -> bool:
	if not game.Ninth.active(game): return true
	var required: String = social_attempt(game,who).get("date_site",venue_courtship(who).get("site",""))
	if required.is_empty(): return not (who == "Mara" and at_home)
	var current: String = site if not site.is_empty() else ("" if at_home else str(game.venue().id))
	return current == required and contact_free(game,who,current)

static func meet_date(game,who: String,together: bool,site := "") -> String:
	if not date_due(game,who) or not date_at_venue(game,who,false,site): return ""
	if together and social_attempt(game,who).get("friend_appointment",false): return ""
	var next := book(game).duplicate(true)
	var record: Dictionary = next.social_attempts[who]
	record.night = game.apartment().night
	if together: record.date_kept = record.night
	else: record.friends = true
	remember(next,who,"dating" if together else "friends",record.night)
	var people: Dictionary = game.Following.book(game).people
	var previous: Dictionary = people.get(who,{}).duplicate(true)
	var partnership: Dictionary = people.get_or_add(who,{})
	game.Relationships.set_courtship(game,who,partnership,"romance" if together else "friend")
	partnership.met = record.night
	if not store(game,next):
		if previous.is_empty(): people.erase(who)
		else: people[who] = previous
		game.capture_snapshot()
		return ""
	var courtship := venue_courtship(who)
	if not courtship.is_empty(): return courtship.date if together else courtship.friend
	match who:
		"Ida Sill": return "Ida meets you outside the theatre with the two tickets already torn from the strip. On the way back she hums a tune they cut from the second act. She admits she’d gone twice that week." if together else "Ida gives you her spare programme. ‘I can find somebody to go with and still walk back with you after. Friends do manage that.’"
		"Dot Pike": return "At the chip shop Dot spends her own penny on the vinegar. She tells you what she’d say if a wireless producer ever asked her to read the last score. You walk her to her corner and agree to do it again." if together else "You split the chips and walk as far as the corner. ‘Good,’ Dot says. ‘There’s a hand I can’t add up, and I’d like to ask you without you thinking it means something else.’"
		"Hettie Pike": return "At the washhouse window Hettie shows you how she fits a whole evening’s scores onto the slate. On the way back she asks for your address. You spell it once. She writes it herself and asks if she can come round on her day off." if together else "At the washhouse door Hettie hands you the chalk. ‘You can still do the count with me. You’ve a good eye for a sweep and a dreadful seven.’"
		"Agnes Roe": return "The stone skips once. Agnes flicks the next one too hard and laughs when it takes water up her sleeve. ‘I’d like you to see me get the hang of it. Come down with me again?’" if together else "Agnes puts two flat stones in your hand. ‘Friends, then. And when I’m getting my fingers wrong you can tell me, same as you’d tell a fitter.’"
		"Kit": return "Kit puts a wooden tern on the quay wall. Its tail is chipped. ‘That’s the one I kept,’ he says. He leaves space for your hand beside it. After a while he asks when he can see you again." if together else "Kit turns the tern so its good side faces the water. ‘I was hoping I could still show you the next one. I like having somebody who’ll tell me when the wings look wrong.’"
		"Milo Chen": return "Milo points out the bicycle with a crooked mudguard. He’d fix it himself if they’d take a little off the price. When the shop lamp goes out he says he’d like to keep walking with you anyway." if together else "Milo says he’ll still take you down to the shop one evening when it’s open. He’d like a friend who can talk him out of the first bicycle he sees."
		"Cellar cashier": return "Rose sets the riddle on the table upside down. When you get it, she turns the paper over. On the back she’s written a time for next week and asks if you’d like to come again." if together else "Rose hands you the riddle for Ida. ‘Tell her where it came from, if she asks. I’ve plenty more for a friend who likes working them out.’"
		"Osric Bell": return "Osric pays for both cups and forgets to keep the receipt. He puts an empty hand down where the case usually stands. You take it. He asks if you’d take the same road with him next week." if together else "Osric folds the receipt into a little boat. ‘A friend I can buy a cup without selling something to. I could get used to that.’"
		"Connie Reed": return "The shopkeeper turns the record up while he bolts the door. Connie sings the second part under her breath. When the music stops she asks whether you’ll come next week, even if there’s no record on." if together else "Connie sings you the second part while the shopkeeper bolts the door. ‘I don’t need to court you to ask if you know how that tune ends. Do you?’"
		"Vi Croft": return "Vi gets two buns from the baker. She’s barely had time to try one before she asks about something you said last week. You talk until the baker comes out to bring the bench in. She takes your hand when you stand up." if together else "Vi breaks one bun in half and gives you the bigger piece. ‘Then it’s a bun between friends. I’d still like to hear the end of that story you started last week.’"
		"Mara": return "Mara rolls her sleeves up to wash the bowls. You take the cloth and ask whether she ever gets to eat a meal somebody else has cooked. ‘I might,’ she says, holding her sleeves where they are. ‘If they asked me.’" if together else "Mara moves your bowl down the counter. ‘That makes it staff supper, then. Sit beside Martin. If he says he’s eaten, put a spoon in his hand and see what happens.’"
		"Martin Fuse": return "Martin stops beneath the street lamp and pulls a screw out of his pocket. He put it there in case Will needed him. ‘I expect Will’s got his own by now.’ He puts it back and walks to the end of the lane beside you." if together else "Martin stops beneath the street lamp. ‘A walk with a friend will do me good. When I stop to listen for the bell, you can tell me nobody’s rung it.’"
		"Gus Vale": return "Two cups, handles chipped on opposite sides. Gus swaps yours for his when he sees which hand you use. When Alf rattles the key in the lock, Gus asks him for five minutes more." if together else "Gus gives you a biscuit for the road. “Friends get the good tin too, you know.”"
		"Dorian Quill": return "Dorian moves his annotated atlas off the shelf. Your book fits beside the detective novels. He leaves your chair there when the clock strikes." if together else "Dorian slips a lending card into your book. “Friends are allowed three weeks. Four if the murderer is hard to guess.”"
	return memories(game,who)[1] if together else "You agree to stay friends."

static func advance_line(game,who: String) -> String:
	var courtship := venue_courtship(who)
	if not courtship.is_empty(): return courtship.approach
	if LINES.has(who): return LINES[who][0]
	match game.Social.details(who).get("manner"):
		"measured": return "May I come by after your work is done? Just the two of us."
		"guarded": return "When you finish here, would you meet me somewhere quiet?"
		"direct": return "I’d like your company after closing. How about it?"
	return "Would you walk home with me tonight? I’d like more time with you."

static func proposal_line(game,who: String) -> String:
	var courtship := venue_courtship(who)
	if not courtship.is_empty(): return courtship.proposal
	if who == "Dorian Quill": return "I cleared a shelf for your books, then caught myself measuring the wall for another. Would you have me bring mine to your place?"
	if PROPOSALS.has(who): return PROPOSALS[who]
	match game.Social.details(who).get("manner"):
		"measured": return "I’ve been thinking about the days we spend apart. Shall we try keeping one home between us?"
		"guarded": return "I don’t often ask for anything this personal. Would you give me a key to your place?"
		"direct": return "I’m tired of saying good night on the landing. Let me bring my things in and stay?"
	return "I’d like to be there when you come home. Would you make a little room for me?"

static func memories(game,who: String) -> Array:
	var courtship := venue_courtship(who)
	if courtship.has("visits"): return courtship.visits
	if MEMORIES.has(who): return MEMORIES[who]
	if courtship.has("evening"): return [courtship.evening]
	match game.Social.details(who).get("values"):
		"craft": return ["You sit until the noise from the workshop dies down.","You both try to remember the first thing you learnt to do well.","You deal one hand with the old pack you’d both forgotten."]
		"discretion": return ["You take the long way round the harbour. There’s nobody to hear you.","You turn a letter over together and laugh at the address.","You let the wireless fill the room. Neither of you feels obliged to talk."]
		"ambition": return ["You play a hand for the pleasure of it and agree to leave the scores off the board.","You talk over the fixture you’d both like to see.","You stand by the window, guessing who will top the bill next season."]
	return ["You put the chairs back together and stay for one more cup.","You share the last two pieces of bread before the evening shift.","You set an extra place in case somebody you know comes in late."]

static func approach(game,who: String,date := false,site := "") -> String:
	if not can_flirt(game,who,date) or (date and game.Following.phase(game,who) != "meeting"): return ""
	var standing := tier(game,who)
	var welcomed := ready_for_romance(game,who)
	var personal: Dictionary = game.apartment().get("relationships",{}).get(who,{}).get("personal_replies",{})
	var friends_only: bool = (who == "Gus Vale" and personal.get("Alf’s torn cuff",0) < 0) or (who == "Dorian Quill" and personal.get("A name in the margin",0) < 0)
	if welcomed and friends_only and game.Ninth.active(game):
		var household := book(game).duplicate(true)
		var answer: Dictionary = household.get_or_add("social_attempts",{}).get_or_add(who,{})
		answer.friends = true
		answer.night = game.apartment().night
		if not store(game,household): return ""
		return "There’s always a stool for you. But when you put that torn cuff down to Alf being careless, I knew we’d fall out sharing a kitchen. Let’s have a cup as friends." if who == "Gus Vale" else "I like your company. But I still think about the day you told me to leave his name out of the index. I’d rather keep my own study and lend you books as a friend."
	if welcomed and not date and game.Ninth.active(game) and not courtship_ready(game,who):
		if who == "Nell" or (who in ["Gus Vale","Dorian Quill"] and game.apartment().get("relationships",{}).get(who,{}).get("personal_topics",0) < 3):
			welcomed = false
		else:
			var required: String = venue_courtship(who).get("site", "")
			var contact := site
			if required == "contact":
				if contact.is_empty(): contact = str(game.venue().id)
				if not contact_free(game,who,contact) or game.NightRoster.next_chat_day(game,who,contact).is_empty(): return ""
			var household := book(game).duplicate(true)
			var invitation: Dictionary = household.get_or_add("social_attempts",{}).get_or_add(who,{})
			invitation.date_invited = game.apartment().night
			invitation.night = game.apartment().night
			invitation.erase("date_kept")
			if required == "contact": invitation.date_site = contact
			if not store(game,household): return ""
			return appointment_line(game,who,contact,false) if required == "contact" else date_line(who)
	var next := book(game).duplicate(true)
	var answer: Dictionary = next.get_or_add("social_attempts",{}).get_or_add(who,{})
	answer.night = game.apartment().night
	answer.pending = welcomed and not date
	var person: Dictionary = game.circuit_person(who)
	var previous_trust: int = person.trust
	# Hearing the same proposal on later nights cannot farm trust.
	var milestone := "date_welcomed" if date else "proposal_welcomed"
	var first_welcome: bool = welcomed and not answer.get(milestone,false)
	var relationships: Dictionary = game.apartment().get_or_add("relationships",{})
	var previous_relationship: Dictionary = relationships.get(who,{}).duplicate(true)
	if first_welcome:
		person.trust = mini(10,person.trust+1)
		answer[milestone] = true
		game.record_daily_relationship(who,1)
	var meeting: Dictionary = {}
	var previous_meeting: Dictionary = {}
	if date:
		meeting = game.Following.book(game).people[who]
		previous_meeting = meeting.duplicate(true)
		if welcomed:
			remember(next,who,"dating",int(game.apartment().night))
			game.Relationships.set_courtship(game,who,meeting,"romance")
			meeting.met = game.apartment().night
		else:
			meeting.date_declined = true
	if store(game,next): return "welcomed" if welcomed else rejection(who,standing)
	if date:
		meeting.clear()
		meeting.merge(previous_meeting)
	person.trust = previous_trust
	if first_welcome:
		if previous_relationship.is_empty(): relationships.erase(who)
		else: relationships[who] = previous_relationship
	game.capture_snapshot()
	return ""

static func proposal_available(game, who: String) -> bool:
	var history := social_attempt(game,who)
	if not can_flirt(game,who) or history.get("npc_proposed",false) or history.get("declined_proposal",false):
		return false
	return courtship_ready(game,who)

static func initiate_proposal(game, who: String) -> bool:
	if not proposal_available(game,who): return false
	var next := book(game).duplicate(true)
	var offer: Dictionary = next.get_or_add("social_attempts",{}).get_or_add(who,{})
	offer.npc_proposed = true
	offer.pending = true
	offer.night = game.apartment().night
	return store(game,next)

static func answer_proposal(game,who: String,accept: bool) -> bool:
	if not proposal_pending(game,who): return false
	var next := book(game).duplicate(true)
	next.social_attempts[who].pending = false
	remember(next,who,"moved_in" if accept else "declined",int(game.apartment().night))
	if not accept: next.social_attempts[who].declined_proposal = true
	if accept:
		next.resident = who
		next.moved = int(game.apartment().night)
		next.erase("uneasy_nights")
	return store(game,next)

static func proposal_refusal(who: String) -> String:
	var courtship := venue_courtship(who)
	if courtship.has("decline"): return courtship.decline
	match who:
		"Nell": return "All right. I’ll keep my key. You can still come by for tea, if you like."
		"Mara": return "I wanted to hear you say what you meant. I can live with that."
		"Martin Fuse": return "We can have our own places. I’ll still wait for you at the end of the lane when I finish early."
		"June": return "Very well. My sheet music stays where it is. We can still meet after the set."
		"Connie Reed": return "I’ll keep my own address on the board. I’d still rather spend my Sundays with you when we can."
		"Vi Croft": return "I’ll keep my room. Will you still come for a bun when I’m off? I like hearing your stories without the cues knocking."
	return "I’ll keep my own place, then. I’m glad you told me plainly."

static func rejection(who: String, level: int) -> String:
	var lines: Array = venue_courtship(who).get("rebuffs",REBUFFS.get(who,["We’ve finished talking. Leave me be.","Thank you. I’d rather leave things as they are.","Ask again when we’ve spent a little more time together."]))
	return lines[0 if level<0 else 1 if level==0 else 2]

static func store(game,next: Dictionary) -> bool:
	var h: Dictionary=game.apartment()
	var old: Dictionary=book(game)
	var existed:=h.has("household")
	h.household=next
	if game.save()==OK: return true
	if existed: h.household=old
	else: h.erase("household")
	return false

static func spend_evening(game,who: String) -> String:
	if not eligible(game,who) or tier(game,who)<0: return ""
	var next:=book(game).duplicate(true)
	var visits: Dictionary=next.get_or_add("evenings",{}).get_or_add(who,{"count":0,"night":-1})
	var night:=int(game.apartment().night)
	var count:=int(visits.count)
	if visits.night==night: return "You’ve already had some time together tonight."
	if not can_flirt(game,who): return ""
	var moments := memories(game,who)
	if count>=moments.size(): return "The two of you have got to know each other. Actions at the tables still count for something."
	visits.count=count+1
	visits.night=night
	var relationships: Dictionary = game.apartment().get_or_add("relationships",{})
	var previous: Dictionary = relationships.get(who,{}).duplicate(true)
	if not game.Ninth.active(game):
		game.record_daily_relationship(who,1)
	if store(game,next): return moments[count]
	if previous.is_empty(): relationships.erase(who)
	else: relationships[who] = previous
	game.capture_snapshot()
	return "Couldn’t save this evening. Please try again."

static func invite(game,who: String) -> bool:
	if not proposal_pending(game,who):
		if approach(game,who)!="welcomed": return false
	return answer_proposal(game,who,true)

static func part(game) -> bool:
	var link: Dictionary = game.Relationships.current(game)
	if link.is_empty() or link.kind=="family" or (link.kind=="home" and not vampire_in(game,link).is_empty()): return false
	var h: Dictionary=game.profile.apartments[link.owner]
	var previous: Dictionary=h.duplicate(true)
	var record: Dictionary = h.get_or_add("household",{})
	remember(record,link.name,"parted",int(h.night))
	if link.name == "Lionel Ash" and game.Ninth.ash_meeting_booked(game):
		record.get_or_add("ash_sponsorship_withdrawn",{})[game.state.color] = true
	if game.Ninth.active(game) and weekly_courtship(link.name):
		var decision: Dictionary = record.get_or_add("social_attempts",{}).get_or_add(link.name,{})
		decision.friends = true
		decision.pending = false
		var name: String = game.Social.NAMES.get(link.name,link.name)
		record.get_or_add("separations",{})[link.name] = (
			"You and %s agreed to keep separate homes." % name if link.kind == "home"
			else "You and %s stopped seeing each other." % name)
	if link.kind=="home":
		record.erase("resident")
		record.erase("moved")
		record.erase("uneasy_nights")
		var evening: Dictionary = record.get("shared_evenings",{}).get(link.name,{})
		if evening.get("status","") in ["planned","missed","postponed"]: evening.status = "closed"
	var date: Dictionary=h.get("following",{}).get("people",{}).get(link.name,{})
	if game.Relationships.courtship(date)=="romance": game.Relationships.set_courtship(game,link.name,date,"friend")
	if game.save()==OK: return true
	game.profile.apartments[link.owner]=previous
	return false

static func greeting(game) -> String:
	var who:=resident(game)
	if who=="": return ""
	if uneasy(game):
		if not game.Asylum.turned(game): return "You were awake when I came in. You can ask me what you heard."
		return "I woke before the tram started. You were lying so still I tried to feel your pulse. I wish you’d tell me what happened to you."
	if who == "Marcel Finch" and game.Ninth.active(game):
		var edition: String = game.Ninth.public_palace_edition(game)
		if not edition.is_empty():
			if game.Ninth.record(game).has("marcel_home_disclosure"):
				return "Move the milk over, would you? I want breakfast with you. The directors can wait till I get to work."
			if game.Ninth.palace_source_named(game):
				return "I saw your name in the Gazette. I set a place for you all the same. Would you sit down a minute before I have to go in?"
			if edition == "research":
				return "Someone drew one of those Gazette diagrams in chalk outside our stage door. A runner had to scrub it off before the matinee. I bought him breakfast. Have you seen the paper?"
			return "A woman waited at the pay window today with the Gazette open to the directors’ names. She wanted to know which one employed her son. I used to stand at that window for my wages. I hadn’t a thing to tell her."
	if game.relationship_value(who) <= 3:
		return "I’ve kept your supper warm. I’d rather we talked about what happened when we’ve both had a chance to eat."
	if game.state.get("result","") == "lost" and int(game.state.get("result_night",-1)) == int(game.apartment().night):
		return "They read the scores on the wireless. Come in. You can tell me about the hand whenever you feel like it."
	return home_greeting("" if custom_companion(game) else who)

static func home_greeting(who: String) -> String:
	if who == "Dorian Quill": return "I finished your detective novel on the tram. Put the kettle on before I tell you what I think of the ending."
	var courtship := venue_courtship(who)
	if courtship.has("greeting"): return courtship.greeting
	return LINES[who][1] if LINES.has(who) else "There you are. I kept supper warm. Tell me how you got on tonight."

static func venue_date_recollection(game,who: String,site := "") -> Dictionary:
	var courtship := venue_courtship(who)
	var current: String = site if not site.is_empty() else str(game.venue().id)
	var required: String = social_attempt(game,who).get("date_site",courtship.get("site",""))
	if courtship.is_empty() or not game.Ninth.active(game) or current != required or distant(game,who):
		return {}
	if not confidence_breach(game,who).is_empty(): return {}
	var date: Dictionary = game.Following.book(game).people.get(who,{})
	if int(date.get("met",-1)) >= int(game.apartment().night): return {}
	var record := social_attempt(game,who)
	var branch := ""
	if resident(game) == who: branch = "home"
	elif game.Relationships.other_name(game,game.Relationships.current(game)) == who: branch = "dating"
	elif record.has("date_kept"): branch = "separated"
	elif record.get("friends",false): branch = "friend"
	if branch.is_empty(): return {}
	if courtship.recollection is String:
		return {"topic":"Talk about the evening you shared.","line":courtship.separated if branch == "separated" else courtship.recollection}
	return {"topic":courtship.recollection.topic,"line":courtship.recollection[branch]}

static func away_greeting(game, who: String) -> String:
	if who != "Marcel Finch" or resident(game) != who or not game.Ninth.active(game) or game.Ninth.public_palace_edition(game).is_empty(): return ""
	if game.Ninth.palace_source_named(game):
		return "I’ve had three men ask me to carry a message to you. I’ve told them you can speak for yourself. I finish at ten. Walk back with me?"
	if game.Ninth.record(game).has("marcel_home_disclosure"):
		return "What you told me at breakfast stays there. Will you meet me when I shut the office? I’d like to walk home with you."
	return "Every caller today wants to see a director. There’s a good seat by the window if you fancy keeping me company till closing."

static func boiler_date_memory(game,who: String) -> String:
	if who not in ["Agnes Roe","Kit"] or not game.Ninth.active(game) or distant(game,who): return ""
	var person: Dictionary = game.Following.book(game).people.get(who,{})
	if int(person.get("met",-1)) >= int(game.apartment().night): return ""
	var date := social_attempt(game,who)
	var agnes := who == "Agnes Roe"
	if resident(game) == who:
		if evening_request(game,who).get("status","") == "kept":
			return "I took the boat out of our basin before I left. It’s on the rack to dry. You can have a wash without finding a sail in the soap." if agnes else "I turned our tern away from the rain before I left. The ash’ll take it, but I spent too long on that wing to let it swell."
		return "I left room on our shelf for the boat. Mind how you put my tools down beside it." if agnes else "I’ll bring the small plane home after work. Our windowsill wants smoothing before it catches another sleeve."
	if game.Relationships.other_name(game,game.Relationships.current(game)) == who:
		return "I found another flat stone under the bridge. I’ve left it there. I’d rather throw it while you’re watching." if agnes else "I brought the tern back from the window. It looks lonesome without anybody on the other end of the wall."
	if date.has("date_kept"):
		return "I still go down to the water sometimes. I’d like that bit of quiet to myself for a while." if agnes else "I’m keeping the little tern on my own sill. It suits the room and it hasn’t done us any harm."
	if date.get("friends",false):
		return "I got a stone to skip twice yesterday. I’ll show you, then you can tell me if the second one really counts." if agnes else "I’m trying a longer wing on the next bird. I could use a friend with a good eye to tell me if it looks right."
	return ""

static func rail_date_memory(game,who: String) -> String:
	if who not in ["Connie Reed","Vi Croft"] or not game.Ninth.active(game) or distant(game,who) or game.Social.refuses(game,who): return ""
	var person: Dictionary = game.Following.book(game).people.get(who,{})
	if int(person.get("met",-1)) >= int(game.apartment().night): return ""
	var connie := who == "Connie Reed"
	if resident(game) == who:
		return "I took our record to work to show the booking clerk. He knew the high part all along. You and I have been making a right hash of it." if connie else "I put our two mugs on the shelf by the sink this morning. My hand went straight to yours. I like having a thing I can find without looking."
	if game.Relationships.other_name(game,game.Relationships.current(game)) == who:
		return "I asked him to put the duet aside for us. We can borrow a machine if the next shift eats up another evening." if connie else "The baker asked if we were having an argument. He saw us talking with our hands. I told him you’d only got halfway through the story."
	var date := social_attempt(game,who)
	if date.has("date_kept"):
		return "I still know the second part. I'd rather sing it on my own for a time." if connie else "We can play when we’re both here. I’d rather leave the baker’s bench alone for a little while."
	if date.get("friends",false):
		return "I learnt the ending. I’ll sing you the second part if you promise to come in on the right beat this time." if connie else "The baker saved me a currant bun. I told him I had a friend who’d notice if I ate both. He charged me for both all the same."
	return ""

static func mara_supper_memory(game) -> String:
	if not game.Ninth.active(game) or game.Ninth.mara_withholds_backing(game) or not game.patron_available("Mara") or game.Social.refuses(game,"Mara"): return ""
	var person: Dictionary = game.Following.book(game).people.get("Mara",{})
	if int(person.get("met",-1)) >= int(game.apartment().night): return ""
	if resident(game) == "Mara":
		return "I left the good dishcloth at home. Martin says I’ve taken to bringing the worst ones in here. You can tell him that’s exactly what I mean to do."
	if game.Relationships.other_name(game,game.Relationships.current(game)) == "Mara":
		return "I nearly went home and cooked again after we ate. Then I remembered what you asked me. Next time you can choose what we have."
	var supper := social_attempt(game,"Mara")
	if supper.has("date_kept"):
		return "I’ll set a bowl out with the others if you’re hungry. I’d rather leave the little table for a while."
	if supper.get("friends",false):
		return "Martin ate the whole bowl. He told me afterwards he’d only been going to try it. You can sit by him again when you’re hungry."
	if game.Company.book(game).get("evenings",{}).has("mara"):
		return "I peeled those onions myself this time. Bring your bowl down the counter when Will serves the others. There’s room by him."
	return ""

static func martin_walk_memory(game) -> String:
	if not game.Ninth.active(game) or distant(game,"Martin Fuse") or game.Social.refuses(game,"Martin Fuse"): return ""
	var person: Dictionary = game.Following.book(game).people.get("Martin Fuse",{})
	if int(person.get("met",-1)) >= int(game.apartment().night): return ""
	if resident(game) == "Martin Fuse":
		return "Will fixed the handle himself. I’ve stopped carrying a screw about in case he asks. I’ll leave the tools here and see you at home."
	if game.Relationships.other_name(game,game.Relationships.current(game)) == "Martin Fuse":
		return "We made it nearly all the way round before I thought of the door. I’d like to see how far we get next time."
	var walk := social_attempt(game,"Martin Fuse")
	if walk.has("date_kept"):
		return "I can keep you a chair here. Give me a little time before we take that walk again."
	if walk.get("friends",false):
		return "Nobody rang the bell after we left. Will says the place stood on its own feet for a full twenty minutes. You and I could go round the block again."
	return ""

static func can_tell_marcel(game) -> bool:
	return game.Ninth.active(game) and resident(game) == "Marcel Finch" and home_tonight(game) and not game.Social.refuses(game,"Marcel Finch") and not game.Ninth.public_palace_edition(game).is_empty() and not game.Ninth.record(game).has("marcel_home_disclosure")

static func tell_marcel(game) -> String:
	if not can_tell_marcel(game): return ""
	var plot: Dictionary = game.Ninth.record(game)
	plot.marcel_home_disclosure = int(game.apartment().night)
	if game.save() != OK:
		plot.erase("marcel_home_disclosure")
		return ""
	if game.Ninth.palace_source_named(game):
		if plot.publication == "research":
			return "Two men at the stage door this morning with the diagrams folded under their arms. They’d come to try it for themselves. I wish you’d left those pages out. If they come here, send them to my office. This is our home."
		return "The bell went as soon as I opened the office. The first director wanted your name off the gallery list. The second wanted me to bring you round to apologise. I told them to speak to you themselves. I wish you’d kept it out of the paper. That’s between us."
	if plot.publication == "research":
		return "The drawings too? There were two men at the press office asking after the plates. I’ve got family who have to pass that door on their way to work. I love you. Give me the evening to be cross."
	return "I wanted those names kept out. My family still has to live here. But I’ve known that woman’s boy since he was a runner, and she had a right to ask me. I’m glad you told me yourself."

static func leave_marcel_note(game) -> void:
	if not game.Ninth.active(game) or resident(game) != "Marcel Finch" or game.Social.refuses(game,"Marcel Finch"): return
	var plot: Dictionary = game.Ninth.record(game)
	var key: String = game.Ninth.edition_key(game,"marcel_home_" + str(game.state.color))
	var home: Dictionary = game.apartment()
	if not plot.has("marcel_home_disclosure") or int(home.night) <= int(plot.marcel_home_disclosure) or home.mail.has(key): return
	home.mail[key] = ["Marcel Finch · A note under the sugar bowl","I went in early. For today, if anyone at the gallery asks you for a word from me, send them to my office. We can have supper at home without taking bookings between courses. I’ve got the pears. — Marcel"]

static func alice_after_title(game) -> String:
	var career: Dictionary = game.progress(game.state.color)
	if not game.Ninth.staying(career) or resident(game) != "Alice Dyer" or not home_tonight(game) or game.Social.refuses(game,"Alice Dyer"): return ""
	var plot: Dictionary = career.ninth_seat
	if plot.has("alice_after_shift"): return ""
	var issued: Array = game.apartment().get("gazette",{}).get("issued",[])
	match plot.get("publication","none"):
		"research":
			if game.Ninth.edition_key(game,"ninth_research") in issued:
				return "The bookseller stuck the Gazette drawings up in his window. Three men with clean cuffs came looking for the Meridian berth. I put a coil of wet rope in one fellow’s hands. Funny how soon he remembered another appointment."
		"human":
			if game.Ninth.edition_key(game,"ninth_exposure") in issued:
				return "Someone pinned the Gazette beside our tally. First time I’ve seen the directors’ names where we put ours. Jack asked if that meant my score was wrong too. I gave him a pack and made him count it himself."
		"none": return "Our boat came in stern first tonight. The new lad thought she’d run aground. I let him take the rope when she came alongside. You should’ve seen his face when they called down to him by name."
	return ""

static func hear_alice_after_title(game) -> String:
	var line := alice_after_title(game)
	if line.is_empty(): return ""
	var plot: Dictionary = game.Ninth.record(game)
	plot.alice_after_shift = int(game.apartment().night)
	if game.save() == OK: return line
	plot.erase("alice_after_shift")
	return ""

static func evening_request(game, who: String) -> Dictionary:
	return book(game).get("shared_evenings",{}).get(who,{})

static func evening_status(game, who: String) -> String:
	var plan := evening_request(game,who)
	var status: String = plan.get("status","")
	return "missed" if status == "planned" and int(game.apartment().night) > int(plan.night) else status

static func mark_missed_evening(plan: Dictionary, tonight: int) -> void:
	if plan.get("status","") != "planned" or tonight <= int(plan.night): return
	plan.status = "missed"
	plan.get_or_add("missed_nights",[]).append(plan.night)

static func evening_rest_warning(game) -> String:
	var who := resident(game)
	var plan := evening_request(game,who)
	if home_tonight(game) and plan.get("status","") == "planned" and plan.night == game.apartment().night:
		return "%s set aside this evening for you. At home, speak to them before resting." % game.Social.NAMES.get(who,who)
	return ""

static func next_home_night(game, who: String, first: int) -> int:
	for night in range(first,first+7):
		if game.NightRoster.Weekly.resident_home(game,who,night): return night
	return -1

static func evening_day(game, night: int) -> String:
	return game.Week.DAYS[game.Week.weekday(night)]

static func reserve_evening(game, who: String) -> bool:
	if resident(game) != who or not home_tonight(game) or evening_status(game,who) not in ["","missed","postponed"]: return false
	var next := book(game).duplicate(true)
	var due := next_home_night(game,who,int(game.apartment().night)+1)
	if due < 0: return false
	var plan: Dictionary = next.get_or_add("shared_evenings",{}).get_or_add(who,{})
	mark_missed_evening(plan,int(game.apartment().night))
	plan.merge({"night":due,"status":"planned"},true)
	return store(game,next)

static func keep_evening(game, who: String) -> bool:
	var plan := evening_request(game,who)
	if resident(game) != who or not home_tonight(game) or plan.get("status","") != "planned" or int(game.apartment().night) != plan.night:
		return false
	var next := book(game).duplicate(true)
	next.shared_evenings[who].status = "kept"
	next.shared_evenings[who].memory = shared_evening_text(game,who)
	var relations: Dictionary = game.apartment().get_or_add("relationships",{})
	var previous: Dictionary = relations.get(who,{}).duplicate(true)
	game.award_relationship_stage(who)
	if store(game,next): return true
	if previous.is_empty(): relations.erase(who)
	else: relations[who] = previous
	game.capture_snapshot()
	return false

static func shared_evening_text(game, who: String) -> String:
	var kept := evening_request(game,who)
	if kept.has("memory"): return kept.memory
	var courtship := venue_courtship(who)
	if courtship.has("evening") and courtship.get("site","") != "contact": return courtship.evening
	if who == "Marcel Finch" and game.Ninth.active(game) and game.Ninth.record(game).has("marcel_home_disclosure"):
		return "Marcel has wrapped two pears in a gallery seating plan. You eat them over the sink. When the telephone rings he goes on cutting the bruises out of yours."
	if who == "Alice Dyer": return "Alice pulls your chair across to the window. A coaster is making the turn with her lamps lit. You stay there together until the last rope goes over."
	if who == "Mabel Reed": return "Mabel has drawn the table in blue pencil, with the tea ring put in first. She hands you the other pencil. You draw the window open. Mabel stops drawing long enough to open the real one."
	if who == "Nell": return "Nell takes the old atlas down. She folds a paper fish while you find Sunset Pier on the map. Its tail won’t lie flat. You put it between two harbour charts to press overnight."
	if who == "Beatrice Pike": return "You bring back supper from the place by the bridge. Beatrice puts it on two plates and brings a third one for the bones. Neither of you even thinks to turn on the wireless for the scores."
	if who == "Dot Pike":
		var stool: Dictionary = game.CellarLife.record(game,"stool")
		if stool.get("choice","") == "quiet": return "Dot sets her practice hand between the cups. ‘Beatrice sits with her back to me,’ she says. You turn your chair round too. Halfway through the count she asks you to face her. She finishes without looking down."
		if stool.get("choice","") == "public": return "Dot tries her caller’s voice on the hand between the cups. You tell her you heard the first count all the way from the stairs. She finishes this one so quietly you have to lean over the table."
		return "Dot counts the chips onto two plates and calls the tally like a match result. You find an extra one in the paper. She awards it to the scorer and lets you have half."
	if who == "Ida Sill": return "Ida hums the second act while you mend the strap on her bag. When the kettle whistles she stops in the middle of a note. You get up for the cups before she can reach them. She starts again where she left off."
	if who == "Agnes Roe": return "You hold the lamp while Agnes fits a new sail to a toy boat. She reads the pencilled measurements aloud. You try it in the washbasin. When it turns neatly by itself, she asks you to leave it there till morning."
	if who == "Kit": return "Kit sands the rough edge off his wooden tern. You turn it on the windowsill until its beak points into the harbour wind. He puts tomorrow’s repair list down and stays to watch the rain come in."
	if who == "Hettie Pike": return "Hettie props the slate against the bread bin. You both try drawing the same sweep from memory. Her seven looks better than yours. You give her the chalk and she writes tomorrow’s shopping list underneath."
	if who == "Milo Chen": return "Milo lines up his odd spoons beside the cups. You choose the one with the rose. He tells you which shop it came from, then leaves the washing-up in the bowl and sits back down."
	if who == "Cellar cashier": return "Rose slips a riddle under your cup. ‘What’s got two hands and never washes up?’ You point at the clock. She points at you. You do the cups while she thinks of another one."
	if who == "Osric Bell": return "Osric sets his case by the door and hangs up the key. He tells you about a shopkeeper who tried to sell him back his own buttons. The tea goes cold before either of you thinks to fetch the milk."
	if who == "Connie Reed": return "Connie borrows a record player and brings home the duet from the music shop. You miss your entry twice. She winds it once more, then sets the needle down and takes your hand before either of you has to sing."
	if who == "Vi Croft": return "Vi brings the good buns from the baker. You sit by the sink and finish the story you started on the bench. Vi has forgotten half the names. By the time she has the right ones, the kettle’s gone cold."
	if who == "Mara": return "You put the bread in too early and it catches. Mara scrapes the black off one side, spreads the good side with dripping and asks you to sit down before it gets cold. You leave the dishes for when you’ve both finished."
	if who == "Martin Fuse": return "Someone shuts a door downstairs. Martin looks up from his plate, then carries on telling you about the first catch he fitted. He finishes supper without getting up to see who went out."
	if courtship.has("evening"): return courtship.evening
	var values: String = game.Social.details(who).get("values","care")
	match values:
		"craft": return "You lay out the old pack together. The score is close, but the thing you keep is the look you exchanged when the last card turned."
		"discretion": return "You leave the wireless off. They tell you what they missed while they were away, and you keep the conversation between you."
		"ambition": return "You clear the supper plates and play the match they’ve been talking about all week. By the last hand they’re already asking for a rematch."
	return "You keep the water hot for a second pot. By the time either of you looks towards the clock, the last tram has gone."

static func vampire_in(game,link: Dictionary) -> String:
	var homes: Dictionary=game.profile.get("apartments",{})
	var owner_turned: bool=game.Asylum.household_turned(homes.get(link.owner,{}))
	var guest_turned: bool=link.other.begins_with("player/") and game.Asylum.household_turned(homes.get(link.other.trim_prefix("player/"),{}))
	if owner_turned==guest_turned: return ""
	return game.Relationships.player_key(link.owner) if owner_turned else link.other

static func reset_personal_scores(game,who: String) -> void:
	var rapport: Dictionary = game.apartment().get("relationships",{}).get(who,{})
	if not rapport.is_empty(): rapport.value = 5
	var id: String=game.backstories.ids.get(who,"")
	for wallet: Dictionary in game.profile.colors.values():
		var person: Dictionary=wallet.get("circuit_file",{}).get("people",{}).get(who,{})
		for k in ["trust","suspicion","respect"]:
			if person.has(k): person[k]=0
		var rival: Dictionary=wallet.get("rivals",{}).get(who,{})
		if rival.has("affinity"): rival.affinity=0
		var bond: Dictionary=wallet.get("visitors",{}).get("bonds",{}).get(id,{})
		if bond.has("regard"): bond.regard=0

static func apply_pending_scores(game) -> void:
	var record:=book(game)
	for who in record.get("reset_on_return",[]): reset_personal_scores(game,who)
	record.erase("reset_on_return")

# A night spent in the shared flat counts whichever resident is being played.
static func after_rest(game, spent_night_together: bool) -> void:
	var link:=home_link(game)
	if link.is_empty(): return
	var who := resident(game)
	var plan := evening_request(game,who)
	var night: int = game.apartment().night
	if plan.get("status","") == "planned" and plan.night == night-1 and not spent_night_together:
		plan.get_or_add("postponed_nights",[]).append(plan.night)
		var next := next_home_night(game,who,night)
		if next >= 0: plan.night = next
		else: plan.status = "postponed"
	else: mark_missed_evening(plan,night)
	var vampire:=vampire_in(game,link)
	if vampire.is_empty() or not spent_night_together:
		leave_marcel_note(game)
		return
	var source: Dictionary=game.profile.apartments[link.owner].household
	source.uneasy_nights=int(source.get("uneasy_nights",0))+1
	if source.uneasy_nights<2: return
	if plan.get("status","") in ["planned","missed","postponed"]: plan.status = "closed"
	source.erase("resident")
	source.erase("moved")
	source.erase("uneasy_nights")
	var mortal: String=link.name if vampire!=link.other else game.Relationships.player_name(game,link.owner)
	var target: Dictionary=game.profile.apartments[vampire.trim_prefix("player/")]
	var record: Dictionary=target.get_or_add("household",{})
	record.get_or_add("departed",{})[mortal]=target.night
	var mortal_key: String=link.other if vampire!=link.other else game.Relationships.player_key(link.owner)
	record.get_or_add("former_partners",{})[mortal_key]=true
	if mortal_key.begins_with("player/") and game.profile.apartments.has(mortal_key.trim_prefix("player/")):
		var their_home: Dictionary=game.profile.apartments[mortal_key.trim_prefix("player/")]
		var vampire_name: String=game.Relationships.player_name(game,vampire.trim_prefix("player/"))
		their_home.get_or_add("household",{}).get_or_add("separations",{})[vampire_name]="You left "+vampire_name+" a note and went home before dawn."
		their_home.household.get_or_add("former_partners",{})[vampire]=true
		if mortal_key==game.Relationships.player_key(game.persona_id()): reset_personal_scores(game,vampire_name)
		else: their_home.household.get_or_add("reset_on_return",[]).append(vampire_name)
	var courtship := venue_courtship(mortal)
	var note: String = courtship.get("farewell",FAREWELLS.get(mortal,"I lay awake listening for your heartbeat. I was frightened. I’ve gone home, and I’m sorry I couldn’t tell you in person."))
	if courtship.get("site","") == "contact" and not FAREWELLS.has(mortal):
		note += "\n\n" + courtship.separated
	target.mail["farewell_"+mortal]=[mortal+" · The key is under this note",note+" — "+mortal]
	var id: String=game.backstories.ids.get(mortal,"")
	record.get("evenings",{}).erase(mortal)
	var company: Dictionary=target.get("company",{})
	company.get("friends",{}).erase(id)
	if company.get("guest","")==id: company.guest=""
	target.get("private_calls",{}).erase(mortal)
	target.get("service_friends",{}).erase(mortal)
	var date: Dictionary=game.profile.apartments[link.owner].get("following",{}).get("people",{}).get(link.name,{})
	if game.Relationships.courtship(date)=="romance": game.Relationships.set_courtship(game,link.name,date,"professional")
	if vampire==game.Relationships.player_key(game.persona_id()): reset_personal_scores(game,mortal)
	else: record.get_or_add("reset_on_return",[]).append(mortal)

static func professional_line() -> String:
	return "I’d like to keep this to the work. What do you need from me?"
