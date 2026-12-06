extends RefCounted

const Knowledge = preload("res://scripts/story_knowledge.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const LastCarriage = preload("res://scripts/last_carriage.gd")
const WardCase = preload("res://scripts/ward_investigation.gd")

const REVISION := 1
const TITLE := "The Ninth Seat"
const TOWN := "Cloverleaf"

const SOCIETIES := [
	["Harbour Fellowship","Workers pool fares, pass on jobs and help families affected by the flood.","The Fellowship will put up a worker for a night without asking for a Palace reference."],
	["Gilded Circle","Marcel Finch introduces successful players to sponsors and assesses candidates for the Palace.","Marcel offers a seat near the sponsors. He asks whether you would compete even if you could no longer trust your own recollection of a result."],
	["Meridian Fellowship","Mariners and rail staff preserve accounts of the whaling expedition and the train that should not exist.","The Meridian crew brought back black engraved plates. One of our porters has seen the Night Mail on a closed line."],
	["Palimpsest Society","Dorian helps scholars preserve photographs and documents from incompatible histories.","Two copies of the same harbour atlas describe different streets. We kept both. Dorian wants to see them before anyone attempts another experiment."],
	["Lantern Vigil","Silas Key and former Palace staff want to prevent the experiment. The members disagree about using force.","We can reach the Palace equipment from the service corridor. Silas will help if you agree the priority is getting people out."],
	["Society of the Bereaved","Residents meet to talk about relatives whose deaths or existence nobody can agree on.","June told us about a boy who recovered during a Palace trial. Two women remembered raising him. Both knew every birthday. Both mothers have agreed to tell us what they remember. If we could bring the boy back, which home would he remember? Neither of them can answer that."],
	["Inner Circle","Surviving patrons and prospective candidates meet in private. Admission carries no promise to take a side.","The next match will use the same plates as the first one. An invitation gets you into the room. It cannot make you sit in the ninth chair."]
]
const SOCIETY_WORK := [
	["Arrange rooms for workers who lost their lodgings.","Help the crew write an open rota for the new jobs.","Nell and the committee match spare beds to names. A porter keeps the list at the Cellar so the Palace cannot buy it.","The crew pins up the rota. The people who cover the morning watch will have first choice of the next jobs."],
	["Accept an introduction to the Palace directors.","Ask Marcel to record which players entered without sponsorship.","Marcel puts your name on the gallery list. His invitation does not bind you to the original tournament.","Marcel’s clerk adds a column for independent entries. You bring the list to Elias so he can see who still has a choice."],
	["Compare the Meridian logs with Enid’s routes.","Help a porter keep the railway copies outside his employer’s office.","Enid marks a return signal that works even if the carriages are travelling in different directions.","The porter leaves copies with a retired navigator. He promises to help hold the door if the Night Mail returns."],
	["Compare the records and keep the diagrams sealed.","Make a working copy for Dorian and Ren.","The group preserves both versions of the same street. The plates stay sealed so nobody can repeat the configuration from your notes.","Dorian copies the changes in order and gives Ren a list of the people who preserved each source."],
	["Ask Silas to secure the service passage for an evacuation.","Help Vale test where the configuration can be interrupted.","Workers mark the doors that still go upstairs. Silas knows which passage to clear before the interruption.","Vale rehearses the interruption on a plain table. Silas agrees to keep the service passage open while he does it."],
	["Help June compare memories before trying a reversal.","Help the families make room for accounts they cannot agree on.","June takes the separate accounts to Dorian. They can attempt a reversal, but the records give no assurance who will return.","The group keeps two copies of each account. Some families refuse to attempt a reversal. Their names stay in the room."],
	["Ask Elias to leave the reserve seat to another candidate.","Hear what the patrons would offer if you refused the chair.","Elias agrees to meet you at the public rail. He will stay outside the experiment if he can compete under his own name.","The patrons offer you continued access if you leave the empty chair to someone else."]
]

# Objects left in the meeting room can be examined even if their author is off shift.
const SOCIETY_RETURNS := [
	[["Read the porter’s breakfast chit.","A railway porter has paid for two breakfasts. On the back he thanks the woman who lent his daughter a bed. He’s left the name off, as Nell promised."],["Look at the amended job rota.","A mender has crossed out his own name for Saturday and given the turn to the boy who covered his watch. Both have signed. Beside them the foreman has written the same rate for both hands."]],
	[["Collect the directors’ guest card.","Your guest card admits one. Someone has tried to add a second name in pencil. The gallery porter has rubbed it out and returned the card with a note asking your guest to enter through the public draw."],["Read the independent entry sheet.","A woman from the laundry has put her name in the new column. Under sponsor she has drawn a short dash. The clerk has given her an opponent and a time, just like the other entrants."]],
	[["Try the porter’s signal bell.","Two bell pulls hang side by side. On the first pull only the near bell sounds. Follow Enid’s pencilled arrows and the return pull rings both. Underneath, a porter has written: ‘Tried from the rear carriage too.’"],["Open the navigator’s chart case.","The railway has recalled its file copies. The retired navigator still has the early set. His wife has made a canvas sleeve for them and written the porter’s name inside in case somebody comes for the wrong charts."]],
	[["Inspect the atlas drawer.","A library slip records three readers for the western sheet and two for the eastern one. Both versions are back in their sleeves. The small packet with the diagrams still carries your unbroken seal."],["Read the copyist’s corrections.","Ren queried the order of the sheets. Dorian has answered in the margin with two exposure dates and crossed out his first numbering. There is a space for the printer’s order underneath. Nobody has signed it."]],
	[["Look behind the service door.","The staff have moved the bottle crates. A laundry trolley now fits round the turn with room for the person pushing it. Someone has tied a spare apron to the latch so a wet hand can pull it."],["Inspect Vale’s practice table.","There’s a scorch in the baize where Vale tried the first contact. The brass clip now has a wooden handle. A kitchen worker has added a chalk mark where the person at the door can see the operator’s hand."]],
	[["Read the mothers’ corrections.","One mother has corrected the year of the measles. The other agrees about the winter, but has drawn a different house beside the date. Both corrections are still on the page. Neither woman signed the other’s name."],["Look in the family photograph box.","Two envelopes stand upright in the box. Each woman has chosen her own photograph for the front. A child has put the same birthday sticker on both. The women have left it there."]],
	[["Check the reserve chair list.","The Palace has left the ninth line blank. On the public rail there’s an ordinary entry slip for Elias Vane, with a start time and an opponent. The clerk has filed it with the other competitors."],["Read the gallery admission terms.","The guest keeps the gallery place for the season. The replacement player gets a single night’s admission. Both cards have the same entry time. Only the guest’s has a return tram ticket clipped to it."]]
]

static func society_return(game,district: int) -> Array:
	if district < 0 or district >= SOCIETIES.size() or not can_meet_society(game,district): return []
	var plot := record(game)
	var key := str(district)
	if district == 1 and plot.has("ending"): return []
	if not plot.get("society_work",{}).has(key): return []
	var worked_on: int = plot.get("society_work_nights",{}).get(key,int(plot.societies[key])+1)
	if game.apartment().night <= worked_on: return []
	return SOCIETY_RETURNS[district][int(plot.society_work[key])]

const LOCAL_EXHIBITS := {
	"boiler":["The stoker found the furnace token on the damper. It bears a number from the shift rota that has yet to be posted.", "Leave the token on the shift board", "The stoker pins the token beside the rota. His own entry shows when he found it."],
	"lock-in":["The invoice records two copies of the cabinet key. The locksmith kept one blank with the job number on it.", "Ask the locksmith to check the key", "The locksmith confirms which duplicate he cut. He keeps the job number with the key, without naming the workers in the cabinet’s books."],
	"carriage":["Two punches on the cancelled ticket correspond to the same name in the crew’s copy.", "Send the ticket to the railway office", "The clerk marks the two entries for comparison. The ticket gives no assurance that the original passenger returned."],
	"salon":["A shop address is stitched inside the cuff. The tailor’s order gives an earlier date than the receipt June kept.", "Ask the tailor to check the order", "The tailor puts the two dates in writing. June keeps a copy without changing either original."],
	"penthouse":["The laundry ticket records who collected Palace linen on the morning the lower harbour flooded.", "Deliver the blue ticket to Ruth", "Ruth recognises the van number. She keeps the ticket with her laundry records."],
}

const ENDINGS := {
	"ascension":["Ascension","Take the Ninth Seat","By morning the factories have orders again. The Gazette calls you the champion who brought Cloverleaf back. In a photograph at home you are standing somewhere you have never been. At the Palace the Host brings in another group of players. Your old chair is empty."],
	"complicity":["Complicity","Refuse the chair and protect the Palace","The Palace gives you a permanent guest place. Somebody else sits in the ninth chair. Months later a newcomer finds you at a championship and asks for help finding a missing relative. Reports of disappearances are coming from the wealthy streets now, too."],
	"severance":["Severance","Stop the experiment with the prepared interruption","The team clears the service passage before breaking the configuration. The rooms shift and then hold. The plates and equipment can no longer be used together. Over the next week the disturbances subside. The businesses stay closed and the people lost in the flood do not return."],
	"restoration":["Restoration","Attempt to reverse the original experiment","You wake in a Cloverleaf that never flooded. The laundry is still open and Len’s regular shift is on the score board. You remember the tournament and the people you came to know. Nobody here remembers those weeks with you."],
	"escape":["Escape","Leave Cloverleaf","On the train you read a report saying the Palace burned down six years ago. Its lights are still visible when you look back across the harbour. In the next town a Cassino tournament poster bears the same empty chair as your Bellwether invitation."],
	"revelation":["Revelation","Refuse the configuration and observe what happens","For an instant you remember taking the chair, leaving town and never arriving. You wake in your own apartment. Your belongings are where you left them. On the table is a score sheet without names or numbers, with nine fish around an empty space."]
}

const TEMPTATIONS := {
	"returning":"your old home and the family you remember",
	"traveller":"a life in which the mistake you fled never happened",
	"searching":"a reunion with the person you came here to find",
	"pianist":"a chance to play beside your sister again",
	"printer":"your reputation and your place in the press room",
	"nurse":"a chance to save the patient you lost",
	"diver":"a night’s sleep without reliving the dive",
	"tailor":"money, a workshop and the recognition you came for",
	"actuary":"enough money to live without fearing another ruin",
	"bookie":"a run of good fortune you need never get up from",
	"archivist":"an explanation of what your photograph shows",
	"fitter":"the people you lost in the accident"
}

const ASCENSION_AFTERMATH := {
	"returning":"Your old house key fits again. Inside, someone has laid out the same dinner you remember from the night you left.",
	"traveller":"You unfold the letter that made you leave. The date is the same. The writer is asking you to come back and visit.",
	"searching":"The relative you came to find is sitting at the foot of your bed. They ask why you didn't turn up for dinner last Sunday.",
	"pianist":"Your sister is at the piano. She asks whether you want to start where you stopped last night.",
	"printer":"Your name is back above the Gazette’s front page. At the press, there’s a galley proof in your handwriting defending the Palace. You can’t remember writing it.",
	"nurse":"The patient you remember losing brings flowers to the ward. The nurse beside you remembers both of you signing the discharge.",
	"diver":"You sleep until dawn. On the quay a diver hands back a pair of boots and thanks you for taking the last turn underwater.",
	"tailor":"The key in your pocket opens a shop with your name in the window. Inside hangs a wedding suit the customer swears you measured in spring.",
	"actuary":"The bank clerk shows you a balance large enough to live on. Your old loss appears in the same ledger, under somebody else’s name.",
	"bookie":"By closing you’ve won at every table you tried. You turn a card face down and ask the dealer what it is. You can hear yourself answering before he turns it over.",
	"archivist":"The photograph now has a caption in your hand and the date of the first Palace tournament. The person holding the camera is listed as you.",
	"fitter":"The men you lost at the works are waiting by the gate. One hands you the shift book. It shows who came in to take your place the day the boiler went.",
}

const PATRON_BIOGRAPHY := {
	"sylvia_crane":[
		"I take two plates each clear night. If one’s ruined in the bath, I still have a record I can measure.",
		"I used the same telescope and opened the shutters together. One plate has stars the other has never shown.",
		"Dorian keeps a print for me. If my glass breaks, I want somebody to be able to repeat the measurements.",
		"I used to think I could wait for another clear night. This particular arrangement only lasts until the tide turns."
	],
	"marcel_finch":[
		"I make my living getting a roomful of people to agree that something is worth seeing. On a good night they pay me twice for it.",
		"I found a photograph of a vessel nobody remembered launching. My niece is in the crew behind her father.",
		"My niece remembers him coming home from that voyage. I remember paying for her mourning clothes.",
		"I know what happened to the Dyers. If the next player calls the whole thing off, I need to know who gets to go home afterwards."
	],
}

const PATRON_GREETINGS := {
	"Sylvia Crane":{
		"first":"Sylvia Crane. I’m finishing an exposure, so leave the lamp off for a minute. Come to the window. Have you ever seen the whole harbour go still?",
		"return":["Take the chair by the window. The floorboard by the telescope shifts when somebody walks across it."],
		"welcome":["I’ve left the other eyepiece on your chair. You spotted more with it than my assistant did."],
		"wary":["Keep to this side of the room, please. The plates on the sill haven’t been fixed yet."],
	},
	"Marcel Finch":{
		"first":"Marcel Finch. I pay for the flowers and hire the dealer. If somebody charges you again at the door, send them to me.",
		"return":["Did you see the draw outside? I’ve put the good players by the windows so the queue has something to watch."],
		"welcome":["I kept the window table for you. Come early next time and I’ll let you see the room before the guests fill it."],
		"wary":["The dealer has your name. I’d rather you took your questions to him while we have a roomful of guests."],
	},
}

const MOTIVES := {
	"returning":"Rebuild a life in the town I grew up in.",
	"traveller":"Start over somewhere people don’t know what I left behind.",
	"searching":"Find a missing relative whose last letter came from here.",
	"pianist":"Earn a living playing again after losing my sister.",
	"printer":"Get back to work after a story cost me my reputation.",
	"nurse":"Start over after a patient died in my care.",
	"diver":"Find out what I saw below the water.",
	"tailor":"Earn enough to open my own shop.",
	"actuary":"Rebuild my savings after I lost everything.",
	"bookie":"Make a living at the tables again.",
	"archivist":"Find out what is in a photograph I took here.",
	"fitter":"Start again after the accident that killed the people I worked with."
}

const MEMBERS := ["Nell","Marcel Finch","Enid Rusk","Dorian Quill","Silas Key","June","The Host"]
const COMMUNITIES := ["harbour","patrons","railway","scholars","harbour","performers","patrons"]
const PREPARATIONS := {
	"plan_severance":"After the raid, ask Pearl at the Paper Lantern how she would get the workers out. Alternatively, return to the Lantern Vigil to help rehearse the evacuation.",
	"plan_restoration":"Ask Ruth at the Glass Palace to keep the mothers’ accounts apart after June has confided in you, or hear the Society of the Bereaved at the Counting Room and return another evening to help the families.",
	"plan_revelation":"Return to Sylvia at the Observatory to arrange an independent timing, compare both atlases with the Palimpsest Society, or check Tesla’s prediction against the broadcast and the recovered plates."
}

const TOWN_SCENES := {
	"whaling":["The younger crew want to put their nets in the old cutting shed. May has the Meridian’s list of missing sailors pinned to the wall. The new crew offers to keep the list up if they can use the shed.","Ask both crews to share the shed.","Keep the shed for the old crew’s meetings.","May sets aside a wall for the old crew’s records. The new crew starts mending nets at the other end.","May holds the next crew meeting in the shed. The younger fishers set up beside the quay."],
	"light":["Silas Wick counted an extra light offshore. A young crew took a boat to look for it and never made the morning watch. Last night the light moved against the tide without turning.","Help the keeper organise a search along the shore.","Give the harbour office the last known bearing.","The search finds the boat with both oars stowed. The crew are still missing. Silas is taking the log back to the lighthouse. He asks you to speak to him on his next watch.","The office posts a warning for boats leaving harbour. Silas wants to compare the bearing with an old entry. Ask him about it on his next watch."],
	"ward":["Mrs Harrow collects the trays. Juno shows you her death notice, signed before the Palace tournament. A patient draws you close. They remember an operation nobody here can identify. They want Harrow to stop bringing strangers to hear about it. Juno pulls up a chair. “They’ve asked me to take this to the board or find them another bed. Will you help?”","Give Juno a copy for the board.","Help Juno move the patient to a safe bed.","Juno reads the complaint back to the patient before they sign. The board clerk gives them a receipt and tells Harrow to suspend his examinations while the board hears the case.","You carry the patient’s slippers while Juno takes their arm. The receiving nurse enters their own name in the ward book. Harrow has no rounds here."],
	"tesla":["Tesla pulls the lead from the receiver. It prints “WCCR. Ferry eight, Rail three.” The Ferry and Rail teams play tomorrow. He looks at the disconnected wire twice before handing you the roll.","Keep the roll and compare it with tomorrow’s broadcast.","Ask Tesla to stop running the receiver after closing.","Tesla dates the roll and gives it to you. “Listen to Circuit Wire tomorrow evening. Write down what they actually say, even if I’m wrong.”","Tesla disconnects the receiver at the wall. He keeps the roll in his drawer and asks Sylvia to check its figures."],
	"cinema":["Julian shows the same reel a second time. A shop window that was broken is now intact. Behind the window there is an extra person. Julian can account for the reel from the moment it came off the projector.","Keep both projection records for the archive.","Return the reel to Julian and keep the screening private.","Julian records the changed frames and sends both accounts to the Reading Room.","Julian locks the reel up and uses the next bill to book a live act instead."],
	"reading":["Three logbooks describe ships returning years after they were lost. One copied its arrival date from a newspaper. A second has the crew’s own signatures. The same surname appears on a Meridian expedition list.","Keep the signed account with its source.","Ask the retired crew to tell the story in their own words.","The librarian files the crew’s account apart from the copied report. The Meridian Fellowship can read it.","A retired sailor gives the Reading Room his family’s account of the plates the Meridian brought home."],
	"press":["Lovecraft puts three dated pages side by side. The handwriting differs. Each writer drew the same round opening under a sky with no familiar stars. Ren has pencilled ‘Please leave their names off any copies’ on the cover. The writers are taking tea downstairs. They gave him leave to show you the drawings.","Compare the unsigned drawings for the archive.","Ask the three writers to compare their own accounts.","You trace the three drawings for the Counting Room. Lovecraft dates your unsigned copies and locks the signed originals in his desk.","Over tea each writer lays a page on the table. They agree to keep the drawings together for the Palimpsest Society. Their names stay off the copies."],
	"hotel":["The same traveller comes back with a different room key each week. He asks for a room as though he has never been here. Vera has saved his signatures from the previous visits.","Reserve the same room and leave him the signed entries.","Find him a room away from the circuit.","He reads his own signature before going upstairs. Vera pins a dated card by his door so he can find it again.","Vera arranges a room at a quieter address. She gives him the old receipts and leaves the forwarding address off the public register."]
}

const PATRONS := [
	["Edmund Vane","Organised the experiment when his business was failing. Wants Elias in the ninth chair if no other candidate accepts."],
	["Sylvia Crane","Matched the plates to the coming astronomical recurrence. Puts completing the observation ahead of protecting Cloverleaf."],
	["Dorian Quill","Collects incompatible records of the town and secretly helps Vale. Opposes extending the experiments."],
	["Marcel Finch","Recruits through the public circuit. Wants the experiment preserved because some of his relatives are alive in its aftermath."],
	["Dr Alistair Harrow","His wife recovered after the first tournament and remembers a different life. He wants to recover the person he knew."],
	["Lady Agatha Wren","Lost a child in the flood and funds local relief. Wants the experiment reversed even if it costs her position."],
	["Gideon Ash","Founded a following around the idea that the phenomenon can transform humanity. Accepts risks the other patrons refuse."],
	["Captain Silas Key","Tried to stop a second experiment by organising the Lantern raid. His family kept accounts of the Meridian expedition."],
	["Missing participant","One of the original nine disappeared from public history. The surviving patrons remember different names. The Host organised the event and did not play."]
]

const SCENES := {
	"cellar":{
		"title":"Len’s score sheet","speaker":"Nell",
		"body":"Alice says she spent the earlier exhibition at the docks. Elias remembers facing a different player. The scorer backs Elias, though I saw Alice pull out her chair. Look at the sheet somebody sent me. Len drew a fish beside the same part of the old exhibition score. There’s another fish by Ambrose Flint’s name. He kept the Palace boilers going the night Len disappeared.",
		"lead":"Nell recognised Len’s scoring marks and pointed to Ambrose Flint at the Boiler Room.",
		"choices":[["support_alice","Ask Alice to tell you what she remembers."],["hear_elias","Ask Elias why he trusts the posted result."],["stay_out","Keep the disagreement between the players."]]},
	"boiler":{
		"title":"Behind the brickwork","speaker":"Ambrose Flint",
		"introduction":"Ambrose Flint. I was on the boilers the night Len went missing. Bring the lamp round this side so I can see your face.",
		"body":"The pipe beneath this room has been disconnected since the flood. The gauge is moving anyway. Put your palm on the end. It’s warm. Last time I heard that voice, it called for Nell. I saw Len leave by the Palace service entrance that night. Connie Reed helped search the railway line. Ask her what she saw.",
		"lead":"Flint showed you a warm, disconnected pipe and heard someone call for Nell. Ask Connie Reed at the Green Rail about the search.",
		"choices":[["listen","Stay and listen behind the wall."],["tell_flint","Help Flint shut the room before the workers come down."]]},
	"billiards":{
		"title":"The closed platform","speaker":"Connie Reed",
		"introduction":"Connie Reed. I was the porter on that platform the morning we went looking for Len.",
		"body":"The line ends behind that demolished shed. I watched a train carry on past it the morning of the flood. Len was in the carriage, and I’ve seen the train since. Tonight an envelope came through the window and landed by my boot. Look at the front. Nell’s name, care of the Copper Cellar. The flap’s still stuck down.",
		"lead":"Connie saw Len on a train beyond the end of the track. His letter names Mara at the Blind Door.",
		"choices":[["share_letter","Read Len’s letter and post it to Nell."],["keep_letter","Read Len’s letter and keep it with you."]]},
	"lock-in":{
		"title":"The night at the Palace","speaker":"Mara",
		"introduction":"Mara. I run the kitchen here. Come through to the end of the counter where we can hear each other.",
		"body":"I worked in the Palace kitchen that night. I washed the serving dishes myself when the guests went upstairs. Some of the girls who carried them still work for me. Before I say another word, who else are you going to ask?",
		"lead":"Mara saw Len enter the Palace service passage. Find June on the Bellwether circuit.",
		"choices":[["protect_staff","Promise to keep the kitchen staff out of it."],["press_mara","Threaten to name the people who hid the tournament."],["use_letter","Ask whether Connie could pass a private copy to someone who helped."]]},
	"speakeasy":{
		"title":"What the intruders wanted","speaker":"Hester Bloom",
		"body":"A former Palace employee came to tell you where the old expedition material was hidden. The intruders went straight for it. They left the till alone. One of them saw a man everyone here thought died in the flood and dropped what he was carrying. That bag has a harbour launch tag. Captain Silas Key signs out that launch.",
		"lead":"Hester recovered a launch tag signed out to Silas Key. It connects his boat to the raid. She does not know who gave the orders.",
		"choices":[["protect_informant","Hide the informant with Hester’s staff."],["help_staff","Help Pearl get the staff and players out."],["follow_raiders","Follow the intruders as far as the harbour."],["retreat","Get out through the front door."]]},
	"jazz":{
		"title":"The song after the band stopped","speaker":"June",
		"introduction":"I’m June. I play piano here. Come round this side and you can hear me over the chairs.",
		"body":"Three players in the band say that tune is theirs. They stopped and I could still hear it. I heard it at the Palace when I played in one of their experiments. A boy I knew was supposed to die. He got better. Then a woman I’d never met showed me photographs of him and told me she was his mother. She knew every birthday. I went looking for Len on the Night Mail after that.",
		"lead":"June says a boy recovered after a Palace trial. Two women then gave convincing accounts of raising him. She has been looking for Len on the Night Mail.",
		"choices":[["ask_june","Ask June to help find Len on the Night Mail."],["hear_ash","Ask Lionel why Gideon Ash wants to hear about the tune."],["leave_june","Leave June to decide what she wants to do."]]},
	"carriage":{
		"title":"The last accessible carriage","speaker":"Enid Rusk",
		"introduction":"Enid Rusk. Railway inspector. Come through, please. I need a hand with this door.",
		"body":"Look at the date on that paper. It says the harbour floods tomorrow. I walked the length of this train and passed the same boy twice. Alice came tonight to speak to the scorer about her next fixture. She’s just beyond the door now. A passenger showed her a photograph of herself with a child she doesn’t remember. Len is in the far carriage.",
		"lead":"The Night Mail carried people and records from different years. The rescue determines who can return to Cloverleaf.",
		"choices":[["save_alice","Bring Alice back."],["save_len","Bring Len back."],["save_both","Use your prepared help to bring Alice and Len back."],["leave_train","Get off while the accessible carriage is open."]]},
	"salon":{
		"title":"June’s red scarf","speaker":"June",
		"body":"Len bought it for Nell. I remember him giving it to me on holiday. I can tell you the train we took and what we ate. Nell says Len never went with me. I joined the Palace experiments because I wanted to know which of us was right. Look outside. The street was dry when you came in.",
		"lead":"June and Nell have conflicting accounts of the same scarf. The Salon street appeared underwater, then returned dry. Several residents were gone.",
		"choices":[["stand_with_june","Help June look for the missing residents."],["stand_with_nell","Tell Nell what June remembers and help her look for Len."],["keep_distance","Get the people in this room away from the windows."]]},
	"casino":{
		"title":"Finch’s exhibition","speaker":"Marcel Finch",
		"introduction":"Marcel Finch. My family lent me this print for the exhibition. Will you look at it with me before we close?",
		"body":"My niece is the one leaning over the rail. She remembers sailing home with her father. I remember paying for his funeral. Look in the yard book beside the photograph. They cancelled the order before they laid the keel. I’d like to put your name down for the Palace tables. You’ve earned your place, and I want somebody who’s seen that picture to have a say in what happens next.",
		"lead":"Marcel offered Palace sponsorship. Elias learnt Edmund kept experimenting after he knew about the damage to the Dyers.",
		"choices":[["palace_support","Accept Marcel’s offer without promising to take the chair."],["defend_dyers","Back the Dyers and ask Elias to speak against his father."],["support_elias","Help Elias compete without his father’s backing."]]},
	"penthouse":{
		"title":"The two skies","speaker":"Sylvia Crane",
		"body":"Put your finger on the bright star over the roof. Now find the same roof on the other print. There are three stars above it there. I opened both shutters together. These pencil marks are mine. I’ve plotted where the stars will be each night this week. Slide the drawing of the engraved plate along them. See where it fits? Championship night. That’s the date I gave Edmund.",
		"lead":"Sylvia linked the approaching astronomical recurrence to the engraved plates and the timing of the new tournament.",
		"choices":[["study_sky","Compare Sylvia’s photographs with the engraved plates."],["share_sky","Ask Sylvia to let Dorian make an independent record."],["refuse_sky","Tell Sylvia you will not help repeat the experiment."]]},
	"vault":{
		"title":"Three histories of Cloverleaf","speaker":"Dorian Quill",
		"body":"The Meridian went whaling and brought back pieces of a building the sea had uncovered. The captain drew the engravings before he died. Edmund assembled nine people to test whether the patterns could make a possible event happen. They used a Cassino tournament. By dawn the harbour was underwater, Len was gone and no public record named the ninth player. Now these three books say Cloverleaf flooded, prospered and was abandoned. Each gives the same date. Vale and Silas want the new tournament stopped. Sylvia thinks an interruption could be worse. The plates show another configuration we can prepare.",
		"lead":"Dorian showed three incompatible records of Cloverleaf. The Counting Room is where the player prepares for the final tournament.",
		"choices":[["plan_severance","Ask Vale and Silas to prepare an interruption."],["plan_restoration","Prepare to reverse the original experiment."],["plan_revelation","Ask Dorian to compare the records without repeating the experiment."],["plan_escape","Arrange to leave after the championship."],["plan_palace","Go to the Host and hear the Palace’s terms."]]}
}

static func active(game) -> bool:
	return game.story_available() and game.state.get("story_revision",0) == REVISION

static func completed_ending(career: Dictionary, route: Dictionary) -> String:
	if route.get("story_revision",0) != REVISION or not route.get("filed_final",false): return ""
	var ending: String = career.get("ninth_seat",{}).get("ending","")
	return ending if ENDINGS.has(ending) else ""

# These endings bring the protagonist home to the town and people they remember.
static func can_stay(ending: String) -> bool:
	return ending in ["severance","complicity","revelation"]

# A return table has its own temporary match state. The decision to stay
# belongs to the filed career, like the ending and publication agreement.
static func staying(career: Dictionary) -> bool:
	var plot: Dictionary = career.get("ninth_seat",{})
	return plot.get("stayed_in_cloverleaf",false) and can_stay(plot.get("ending",""))

static func display(_game, copy: String) -> String:
	# Earlier builds could store the proposed names in acquired knowledge.
	return preload("res://scripts/spoken_text.gd").display_label(copy.replace("Vivienne","Jeanette").replace("Adeline","Therese").replace("VIVIENNE","JEANETTE").replace("ADELINE","THERESE"))

static func record(game) -> Dictionary:
	return game.progress(game.state.color).get_or_add("ninth_seat",{"choices":{},"societies":{},"awareness":0,"stability":6})

static func edition_key(game, edition: String) -> String:
	var career: Dictionary = game.progress(game.state.color)
	var run: int = career.get("ninth_run",0)
	return edition if run == 0 else "%s/%s/%d" % [edition,game.state.color,run]

# A private agreement with Ren becomes public knowledge when this circuit’s
# edition goes to press, even if the player leaves their own copy unopened.
static func public_palace_edition(game) -> String:
	if not active(game): return ""
	var plot := record(game)
	if not plot.has("ending"): return ""
	var publication: String = plot.get("publication","")
	var edition: String = {"human":"ninth_exposure","research":"ninth_research"}.get(publication,"")
	if edition.is_empty(): return ""
	var issued: Array = game.apartment().get("gazette",{}).get("issued",[])
	return publication if edition_key(game,edition) in issued else ""

static func can_sign_palace_account(game) -> bool:
	if not pending(game) or game.state.level != game.LEVELS: return false
	var plot := record(game)
	return plot.get("publication","") in ["human","research"] and not plot.has("palace_signature") and not plot.has("ending")

static func sign_palace_account(game) -> bool:
	if not can_sign_palace_account(game): return false
	var byline: String = game.persona_name()
	record(game).palace_signature = "The new champion" if byline in ["","You"] else byline
	return true

static func palace_source_named(game) -> bool:
	return not public_palace_edition(game).is_empty() and record(game).has("palace_signature")

static func reputation(game, community: String) -> int:
	return record(game).get("reputation",{}).get(community,0)

static func change_reputation(game, community: String, amount: int) -> void:
	var ledger: Dictionary = record(game).get_or_add("reputation",{})
	ledger[community] = clampi(reputation(game,community)+amount,-3,3)

static func record_title(game) -> bool:
	var plot := record(game)
	var results: Dictionary = plot.get_or_add("public_titles",{})
	var site: String = game.venue().id
	if results.has(site): return false
	results[site] = true
	if results.size() >= 5 and not plot.get("recognised",false) and game.patron_available("Ren Navarro"):
		plot.recognised = true
		game.apartment().mail["ninth_press_"+game.state.color] = ["Ren Navarro · Five public titles","The sports desk knows your name by now. I’m working on a story about who pays for the Palace championship. If a sponsor brings you something in writing, keep your copy. — Ren"]
	return true

# Competitive scores and side-quest records never satisfy a chapter decision.
static func step_resolved(game, route: Dictionary) -> bool:
	var plot: Dictionary = game.progress(route.color).get("ninth_seat",{})
	return ENDINGS.has(plot.get("ending","")) if route.level == game.LEVELS else plot.get("choices",{}).has(game.venue_on_route(route.level,route).id)

static func pending(game) -> bool:
	if not active(game) or game.revisit_level != 0 or game.state.get("practice",false) or game.state.result not in ["cleared","won"]:
		return false
	return not step_resolved(game,game.state)

# Booked chapter meetings may override the weekly routine. They cannot
# move someone the player has already met elsewhere that evening.
static func chapter_actor_willing(game, actor: String) -> bool:
	return game.patron_available(actor) and not game.Social.refuses(game,actor)

static func chapter_contact_available(game, actor: String, site: String, after_set := false) -> bool:
	if not game.patron_available(actor) or not game.NightRoster.conflict(game,actor,site).is_empty(): return false
	return after_set or (not game.Social.refuses(game,actor) and game.NightRoster.busy(game,actor,site).is_empty())

static func chapter_actor(game, site: String) -> String:
	if site == "cellar": return game.opening_contact()
	return SCENES.get(site,{}).get("speaker","")

static func lionel_at_blue_note(game) -> bool:
	return game.at_night_post("Lionel Ash","jazz") and ash_contact_available(game,"Lionel Ash") and game.NightRoster.busy(game,"Lionel Ash","jazz").is_empty()

static func chapter_actor_available(game, site: String) -> bool:
	if not SCENES.has(site): return false
	var actor := chapter_actor(game,site)
	# June's public scene takes place after the set and includes her own
	# refusal when she's there but won't discuss Len.
	return chapter_contact_available(game,actor,site,site == "jazz")

static func chapter_floor_speaker(game, site: String) -> String:
	if not SCENES.has(site): return ""
	var speaker: String = scene_copy(game,site).speaker
	if speaker in ["","You"] or not game.at_night_post(speaker,site) or game.Social.refuses(game,speaker) or not game.NightRoster.busy(game,speaker,site).is_empty(): return ""
	return speaker

static func june_willing(game) -> bool:
	return LastCarriage.contact(game,"June") and not game.Household.distant(game,"June")

static func june_at_piano(game) -> bool:
	return chapter_actor_available(game,"jazz")

static func june_at_train(game) -> bool:
	return record(game).choices.get("jazz","") == "ask_june" and june_willing(game) and game.NightRoster.conflict(game,"June","carriage").is_empty()

static func return_signal_known(game) -> bool:
	return Knowledge.learned(game,"rail/return_signal") or (Knowledge.learned(game,"palace/plates") and record(game).societies.has("2"))

static func rescue_support(game) -> String:
	var plot := record(game)
	if june_at_train(game):
		return "june"
	if return_signal_known(game):
		return "railway"
	if game.playing_as("Enid Rusk"):
		return "inspector"
	if chapter_actor_available(game,"carriage") and LastCarriage.contact(game,"Enid Rusk") and game.relationship_value("Enid Rusk") >= 8:
		return "enid"
	if plot.awareness >= 4 and Knowledge.learned(game,"len/train") and Knowledge.learned(game,"len/pipe"):
		return "timing"
	return ""

static func prepared_for_rescue(game) -> bool:
	return not rescue_support(game).is_empty()

static func passenger_returned(game, actor: String) -> bool:
	if not active(game) or game.circuit_person(actor).status != "alive": return false
	var choice: String = record(game).choices.get("carriage","")
	if actor == "Alice Dyer": return choice in ["save_alice","save_both"]
	if actor == "Len": return choice in ["save_len","save_both"] or LastCarriage.book(game).get("stage","") == "resolved" or record(game).get("second_rescue",false)
	return false

static func recovered_witness(game, actor: String) -> bool:
	return actor in ["Len","Alice Dyer"] and game.patron_available(actor) and passenger_returned(game,actor)

static func passenger_account(game) -> String:
	var len_status: String = game.circuit_person("Len").status
	var alice_status: String = game.circuit_person("Alice Dyer").status
	var len_line: String = {"alive":"Len is back.","missing":"Len is still missing."}.get(len_status,"Len is no longer here.")
	var alice_line: String = {"alive":"Alice made it back.","dead":"Alice died on the Night Mail.","missing":"Alice is still missing."}.get(alice_status,"Alice is no longer here.")
	return len_line+" "+alice_line

static func salon_scene(game) -> Dictionary:
	var plot := record(game)
	var june_player: bool = game.playing_as("June")
	var june_here: bool = june_player or (chapter_actor_available(game,"salon") and june_willing(game))
	var lines := []
	var approach := "After the last hand, June takes a red scarf from the pocket of her coat."
	if june_player: approach = "As the scorer gathers the cards, you take the red scarf from your coat."
	elif not june_here: approach = "The scorer finds a red scarf and two luggage labels in the attendants’ cupboard. One label bears Nell’s address. The other lists June and Len in the same hotel room. A note beside the scarf asks that both labels stay with it."
	if plot.choices.has("carriage"):
		if june_here and not june_player:
			var june_accounts := Knowledge.sources(game,"len/rescue","June")
			if june_accounts.any(func(row): return row.confidence == "firsthand"):
				approach += " June puts the scarf down while you compare what each of you remembers of the crossing. "
			elif not june_accounts.is_empty(): approach += " June has heard who came home. She asks what you saw from the carriage. "
			else: approach += " You tell June what happened to the two passengers. "
			approach += passenger_account(game)
		else: approach += " "+passenger_account(game)
	if june_here:
		lines.append(["You" if june_player else "June","Len tied this for me at the hotel. I had a burn on my thumb and couldn’t manage the knot. Nell remembers him buying it for her. I went back to the Palace because I wanted to know if he remembered that holiday too."])
	if plot.choices.has("carriage") and game.circuit_person("Len").status == "alive" and game.patron_available("Len"):
		if not game.at_night_post("Len","salon"):
			lines.append(["","Len left a note with the scarf before the fixture. He remembers the peg in the hall at home. He doesn’t remember the hotel."])
		else: lines.append(["Len","I remember the scarf. Nell hung it on the peg by our door. June, I remember playing cards with you. I wish I could remember that hotel." if june_here else "I remember the scarf. Nell hung it on the peg by our door. That’s my name on the hotel label, but I couldn’t tell you where the place is."])
	elif june_here and plot.choices.has("carriage") and game.circuit_person("Len").status == "missing":
		lines.append(["You" if june_player else "June","I’ve kept his room number all these years. I’d give anything to hear him tell me I’ve got it wrong."])
	lines.append(["","Water rises outside until it covers the brass handle of the street door. Someone swims past the upstairs window. When the cobbles show again, the florist runs across in her slippers. She calls for the two boys who were bringing her shutters in. Neither answers."])
	if plot.awareness >= 4 and Knowledge.learned(game,"rail/future_paper"):
		lines.append(["","You remember the date on the Night Mail’s newspaper and check your watch. You want the exact minute before anybody tells you when it happened."])
	if plot.stability < 4:
		lines.append(["","You touch the window catch. For a moment you could swear the water is still rising on your side of the glass. Your sleeve is dry."])
	return {"speaker":"You" if june_player else "June" if june_here else "","lead_in":approach,"text":"","exchange":lines}

static func scene_copy(game, site: String) -> Dictionary:
	if site == "salon": return salon_scene(game)
	var scene: Dictionary = SCENES[site]
	var speaker := chapter_actor(game,site)
	var copy := persona_account(game,site,scene.body)
	var plot := record(game)
	if site == "cellar" and speaker == "Kit":
		var alice := "I saw Alice pull out her chair. She says she was at the docks." if not game.playing_as("Alice Dyer") else "I saw you pull out your chair."
		copy = "I was tightening a loose chair while they set up the exhibition. " + alice + " Elias and the scorer give another name. I asked this scorer to dig out the old Palace sheets. See the fish by the tally? It matches the slip Len gave me. There’s another by Ambrose Flint. He was on the Palace boilers the night Len went missing. Find him at the Boiler Room."
	if game.playing_as(speaker):
		if site == "carriage":
			copy += " " + str({
				"june":"June waits on the step. You show her where to brace the outside door.",
				"railway":"The porter answers your return signal. You know how long he can hold the connection.",
				"inspector":"You can reach the brake lever through the inspection hatch. Wedging the latch there will give you a second crossing."
			}.get(rescue_support(game),""))
		return {"speaker":"You","text":copy}
	if not chapter_actor_available(game,site):
		if site == "cellar" and speaker == "Kit":
			return {"speaker":"","text":"The Cellar scorer brings out an old Palace score sheet. A copy of Kit’s repair ticket, signed by Len, is tucked inside. A fish is pencilled beside Ambrose Flint’s name. The Palace shift list puts Flint on the boilers the night Len went missing. The Boiler Room has his maintenance book."}
		var archive := {
			"cellar":"Nell’s notes identify Len’s fish marks. One is beside Ambrose Flint’s name.",
			"boiler":"The maintenance book lists the pipe as disconnected after the flood. The gauge is still moving. A search rota folded into the back cover puts Connie Reed on the closed railway line that morning.",
			"billiards":"The closed-line report bears Connie Reed’s signature. A sealed envelope is clipped to it. The front reads “Nell, care of the Copper Cellar”. There’s a separate address in the station book for the kitchen that fed the search party.",
			"lock-in":"The staff rota puts Mara in the Palace kitchen that night. The invitation enclosed with it lists June at Bellwether.",
			"speakeasy":"Pearl’s incident report says they sealed the hand after the raid. The recovered bag’s launch tag is attached.",
			"jazz":"One score on the stand has three different composers’ names pencilled across the top. None is crossed out.",
			"carriage":"The door pulls against its latch. Through the window you see Alice, Len and a paper that dates the flood to tomorrow.",
			"salon":"A note left beside the red scarf gives two places where Len handed it over. Below the window, water covers the pavement, then disappears.",
			"casino":"Finch’s exhibit pairs a photograph of a launch with a yard inventory that says the ship was never built.",
			"penthouse":"Sylvia’s print sleeves show the same date, time and camera position. The photographs show different numbers of stars.",
			"vault":"The archive holds the Meridian’s expedition log, the Palace score record, and three books with incompatible accounts of Cloverleaf on the same day.",
		}
		if site == "carriage":
			var approach: String = {
				"june":"June braces herself against the outside door. She can keep it open while you make another crossing.",
				"railway":"You give the return signal. A porter at the connection raises a hand. He can hold the steps together while you go back.",
				"timing":"At the second knock the connecting step swings level again. You count the interval before the next crossing."
			}.get(rescue_support(game),"There’s time to reach one passenger before the doors close.")
			return {"speaker":"","text":archive[site]+" "+approach}
		return {"speaker":"", "text":archive[site]}
	if site == "boiler":
		if Knowledge.learned(game,"len/train"):
			copy = copy.replace("Connie Reed helped search the railway line. Ask her what she saw.","Connie Reed helped search the railway line. I stayed here with the engineers.")
		elif not chapter_actor_willing(game,"Connie Reed"):
			copy = copy.replace("Ask her what she saw.","Her platform report went to the Green Rail. Ask for the closed-line file there.")
	elif site == "billiards":
		var action: String = plot.choices.get("boiler","")
		if Knowledge.learned(game,"len/pipe"):
			var exchange: Array = {
				"listen":["You tell Connie how Flint put out the lamp and wrote down the time of the two knocks.","Two knocks is what a guard gives the side of a van when he’s ready to go. I’d have looked for a guard too. Come out to the platform. I’ll show you where I stood."],
				"tell_flint":["You tell Connie why you helped Flint close the room before the shift came down.","I’m glad somebody thought of the men. I kept my porters off this platform after the flood. They thought I was worried about the track. Here’s what I saw."],
				"steady_gauge":["You describe the spare gauge dropping to zero and Flint’s needle returning to the same mark.","Look at my watch. That hand ran round twice and came back to the same minute. I put it down to a bad spring until I saw the station clock do it too."]
			}.get(action,[])
			if not exchange.is_empty():
				return {"speaker":speaker,"lead_in":exchange[0],"text":exchange[1]+" "+copy}
		elif action == "read_maintenance":
			return {"speaker":speaker,"lead_in":"You show Connie her name on the search rota.","text":"Aye, that was my shift. I’ll show you the platform. "+copy}
		elif chapter_actor_willing(game,"Ambrose Flint"):
			copy += " Flint searched too. Ask him at the Boiler Room if your fixtures take you there."
	elif site == "lock-in":
		var approach: String
		if Knowledge.learned(game,"len/letter","Mara"):
			approach = "Mara takes the kettle off the gas. This time she shuts the kitchen door before she speaks."
			copy = "You’ve told me what Len wrote. I’ll answer for what I saw, but the cooks only put the supper out. Can you leave them out of this?"
		elif Knowledge.learned(game,"len/letter"):
			approach = "You leave Len’s letter in your pocket and ask Mara if she worked at the Palace the night he vanished." if plot.choices.get("billiards") == "keep_letter" else "You ask whether Mara was working at the Palace the night Len vanished."
		elif plot.choices.get("billiards") == "station_referral":
			approach = "You give Mara the kitchen address from the Green Rail. The porters came here for supper after the search. You ask what she remembers of that shift."
		elif Knowledge.learned(game,"len/pipe"):
			approach = "You ask Mara about the Palace service entrance where Flint last saw Len."
		else:
			approach = "After the count, you ask Mara where she was on the night of the flood."
		return {"speaker":speaker,"lead_in":approach,"text":copy}
	elif site == "jazz":
		if not june_willing(game):
			return {"speaker":"June","lead_in":"June closes the piano lid. The band’s parts are still spread out on the stand.","text":"You can copy the score. My business with Len is mine. If you want somebody on that train with you, ask somebody else." if not plot.choices.has("carriage") else "You can copy the score. Whatever happened on that train, I’d sooner hear it from the railway."}
		var route: String = plot.choices.get("lock-in","")
		var approach := "You stay by the piano after the set. June keeps one hand on the keys while the other musicians pack up."
		var answer := ""
		if Knowledge.june_received_copy(game):
			approach = "June takes a folded sheet from her music case."
			answer = "Connie sent me a copy. Len asks whether Mara went after him. I wish I could write back and tell him where I looked. Here, listen."
		elif route == "read_kitchen_record":
			approach = "You tell June, “I found your name on an invitation with the Palace kitchen rota. Were you playing that night?”"
			answer = "Yes. Here, listen to the last four bars. I want to know if you still hear them when I stop."
		elif game.playing_as("Mara") and plot.choices.has("lock-in"):
			approach = "You tell June where you lost sight of Len below the Palace kitchen. “Did you find anything when you went looking?”"
			answer = "Sit here with me, Mara. It’s easier to play you the tune than to describe it."
		elif route == "use_letter":
			approach = "You give June Mara’s name and ask whether anything came for her from Connie at the Green Rail."
			answer = "I checked my pigeonhole before the set. There was only a band call. If Mara sent you about Len, listen to this."
		elif route in ["protect_staff","press_mara"]:
			approach = "You tell June, “Mara gave me your name. I’m trying to find out what happened to Len.”"
			answer = "I used to wait up for him after a late set. I can tell you why I went looking. Do you know this tune?"
		if plot.choices.has("carriage"):
			copy += " You’ve played the Night Mail fixture. If you saw him, I’d like to hear what happened."
		return {"speaker":speaker,"lead_in":approach,"text":(answer+" " if answer != "" else "")+copy}
	elif site == "carriage":
		var message: String = plot.get("enid_message","")
		var approach := "The scorer has hardly finished calling the points when Enid catches the carriage door with her heel."
		var answer := ""
		if message == "promise":
			answer = "Remember where I asked June to stand? " + ("She’s there now. " if june_at_train(game) else "There’s nobody on the outside step. ")
		elif message == "score":
			answer = "Leave the music on my seat. You’ll need both hands. "
		elif june_at_train(game):
			approach = "You tell Enid what June offered to do. June is waiting on the step behind you."
			answer = "June, hold that outside door, please. I’ll take this latch. "
		var plan := rescue_support(game)
		if plan == "timing": approach += " The step between the carriages swings back into place at the second knock. You tell Enid you can time the crossing."
		if plan == "railway": approach += " You signal to the crew. The porter raises his hand in answer."
		var instruction: String = {
			"june":"June can keep the outside door open while I hold this one. Do you want to go back for the other passenger?",
			"railway":"He’s seen you. He can hold the steps together from his end. Who are you bringing off?",
			"enid":"You take this latch. I trust you to hold it while I fetch the other passenger. Shall we try for both?",
			"timing":"Give me a shout when the step comes level. I’ll hold the door. Who are you going for?"
		}.get(plan,"If I hold this latch by myself, there’s time to get one person out. Who are you going for?")
		return {"speaker":speaker,"lead_in":approach,"text":answer+copy+" "+instruction}

	elif site == "casino":
		var approach := "Finch waits for the last guest to move on before he takes you over to his family’s launch photograph."
		if plot.get("palace_conversations",{}).has("Elias Vane"):
			approach = "Finch stops beside the launch photograph you discussed with Elias. When the guests have moved on, he points out a girl at the rail."
		var lines := []
		if exhibition_contact(game,"Elias Vane"):
			lines.append(["","At the next mount Elias bends to read the Dyers’ letter."])
			lines.append(["Elias Vane","See Father’s initials at the bottom? I was in his office when he opened that letter. He rang for the steward and told him to set the table again. I took the booking down myself. I didn’t know the Dyers had just asked him to stop."])
		else:
			lines.append(["","Under the mount is the Dyers’ letter asking Edmund to suspend play. He initialled it. The booking beside it carries his signature and a later date."])
		return {"speaker":speaker,"lead_in":approach,"text":copy,"exchange":lines}
	elif site == "penthouse":
		var floor: Dictionary = plot.get("sky_floor",{})
		var approach := "After the last deal, Sylvia clears the scorecards from the window table and lays two photographs side by side."
		match sylvia_comparison(game):
			"reported":
				approach += " She has written your name beside the time you remembered from Tesla’s workshop."
				if floor.has("arrival"): approach += " Tesla’s copy is tucked beside your account, each time marked in its own column."
				elif sylvia_has_copy(game): approach += " A copy has since arrived from Tesla. His figures are still on their own sheet."
			"carried":
				approach += " Between the exposures in her book you recognise the call sign and time she copied from your receiver roll."
			"posted":
				approach += " She lays the copy Tesla sent beside her exposure book, folded back to show the time."
			_:
				if sylvia_has_copy(game): approach += " A dated copy of Tesla’s bulletin is folded inside her observing book."
		return {"speaker":speaker,"lead_in":approach,"text":copy,"exchange":[["","Below the window the wind drops. The harbour goes smooth from the quay to the breakwater. For a few seconds the mast lamps hang over the water without a single reflection."]]}
	elif site == "vault" and dorian_has_prints(game):
		return {"speaker":speaker,"lead_in":"Dorian sets Sylvia’s two prints beside the expedition log. Each sleeve still carries her exposure time.","text":"I counted the stars myself. Both roofs line up. The stars don’t. Here’s what the crew brought home before the first Palace game. "+copy}
	return {"speaker":speaker,"text":copy}

static func exhibition_contact(game, actor: String) -> bool:
	return game.patron_available(actor) and game.at_night_post(actor,"casino") and not game.Social.refuses(game,actor)

static func dyer_exhibition_account(game) -> String:
	var ruth := exhibition_contact(game,"Ruth Dyer")
	var alice := exhibition_contact(game,"Alice Dyer")
	var has_train: bool = Knowledge.learned(game,"dyer/train_photograph")
	var opening := ""
	if alice and Knowledge.learned(game,"dyer/train_photograph","Alice Dyer"):
		if record(game).choices.get("carriage") == "save_both":
			opening = "Away from the exhibition crowd, Alice takes the print from her pocket. ‘That’s me. I don’t remember the boy.’ She turns it over before anyone can write a name on it."
			if ruth: opening += " Ruth asks for another look. Alice holds the print while her mother studies the boy’s face."
		else:
			if ruth:
				opening = "Alice draws her mother aside. ‘I came away without the picture, Mum. I knew my own coat. But that little boy who had hold of my hand? I couldn’t give you his name.’"
			else:
				opening = "Alice takes you aside. ‘I came away without the picture. I knew my own coat. I couldn’t tell you who the little boy was.’"
	elif ruth and has_train:
		match game.circuit_person("Alice Dyer").status:
			"dead": opening = "You take Ruth aside and tell her about the passenger’s photograph. ‘They gave me Alice’s coat after the inquest. There wasn’t a photograph in it.’"
			"missing": opening = "You take Ruth aside and describe the passenger’s photograph to her. ‘If Alice gets home, let her tell us who she saw. I haven’t seen the picture.’"
			_: opening = "You tell Ruth privately what you learnt about the photograph on the train. She listens and leaves the boy’s name open."
	if ruth:
		opening += " Ruth unfolds Thomas’s blue coat and lays one cuff flat. ‘See those two rows? He grew over the winter. I let them down myself.’ She keeps the coat when the exhibition secretary comes round."
		var wash := WashTicket.record(game)
		if wash.get("disposition","") == "open" and wash.get("finding","") == "before" and Knowledge.learned(game,WashTicket.KNOWLEDGE):
			opening += " Ruth gives the secretary the correction that brought her laundry licence back. ‘Put that under my name. It shows what the Palace signed for bag forty-one. Leave my son's coat with me.’"
	if exhibition_contact(game,"Elias Vane"):
		opening += " At the secretary’s desk, Elias offers to put his name to what he heard in his father’s office. He remembers earning day wages after his father died, too. He asks you to keep that part between you."
	if opening.strip_edges().is_empty(): return "You file the Dyers’ objection with the exhibition secretary. The secretary dates your copy and returns it to you."
	return opening.strip_edges()

static func enid_topic(game) -> String:
	if not active(game) or game.venue().id != "carriage" or not game.off_duty_contact("Enid Rusk","carriage") or not LastCarriage.contact(game,"Enid Rusk"): return ""
	var plot := record(game)
	if plot.choices.has("carriage") or plot.has("enid_message"): return ""
	match plot.choices.get("jazz",""):
		"ask_june": return "promise" if june_willing(game) else ""
		"read_score","june_refused": return "score"
	return ""

static func tell_enid(game, topic: String) -> bool:
	if topic.is_empty() or topic != enid_topic(game): return false
	record(game).enid_message = topic
	if topic == "promise":
		Knowledge.receive(game,"rail/rescue_plan","the player","message from June","Enid Rusk")
	else:
		Knowledge.receive(game,"june/disputed_score","the player","shown the band’s disputed score","Enid Rusk")
	return true

static func critical_reply(game, choice: String) -> bool:
	return game.state.level == game.LEVELS or game.venue().id in ["carriage","vault"] or reply_action(game.venue().id,choice) == "press_mara"

static func reply_override(site: String, choice: String) -> Dictionary:
	for option: Dictionary in SCENES.get(site,{}).get("reply_branches",[]):
		if option.id == choice and (option.id == option.action or option.id.begins_with("authored_")): return option
	return {}

static func reply_action(site: String, choice: String) -> String:
	return reply_override(site,choice).get("action",choice)

static func replies(game) -> Array:
	var defaults := native_replies(game)
	var scene: Dictionary = SCENES[game.venue().id]
	if not scene.has("reply_branches"): return defaults
	var base: Array = scene.choices.map(func(option): return option[0])
	var available := {}
	for option: Array in defaults:
		available[option[0]] = option[1]
	var result := []
	for branch: Dictionary in scene.reply_branches:
		if branch.id != branch.action and not str(branch.id).begins_with("authored_"): continue
		if not available.has(branch.action): continue
		result.append([branch.id,branch.caption if not branch.caption.is_empty() else available[branch.action]])
	for option: Array in defaults:
		if option[0] not in base and not result.any(func(row): return reply_action(game.venue().id,row[0]) == option[0]):
			result.append(option)
	# A conditional scene can leave only one of the native routes available.
	return defaults if result.is_empty() else result

static func native_replies(game) -> Array:
	var options: Array = SCENES[game.venue().id].choices.duplicate()
	if game.venue().id == "speakeasy" and record(game).has("raid_response"):
		var caption := "Ask Hester what she found after the raid." if chapter_actor_available(game,"speakeasy") else "Read the report by the bar."
		if game.playing_as("Hester Bloom"): caption = "Examine the launch tag recovered after the raid."
		return [[record(game).raid_response,caption]]
	if game.venue().id == "carriage":
		var support := rescue_support(game)
		if support.is_empty():
			options = options.filter(func(option): return option[0] != "save_both")
		else:
			var captions := {
				"june":"Have June hold the outer door. Go back for both passengers.",
				"railway":"Use the railway return signal to bring both passengers off.",
				"inspector":"Wedge the latch from the inspection hatch. Bring both passengers off.",
				"enid":"Ask Enid to take the second door. Bring both passengers off.",
				"timing":"Use the repeated signal to time your return with both passengers."
			}
			for i in options.size():
				if options[i][0] == "save_both": options[i] = ["save_both",captions[support]]
	var site: String = game.venue().id
	var speaker: String = SCENES[site].speaker
	var knows_fittings: bool = game.persona_id() in ["kit","agnes"] or (game.persona_id().is_empty() and game.backstories.journal(game.profile).origin == "fitter")
	if site == "boiler" and game.playing_as(speaker):
		return [["listen","Put out the lamp and listen for the knocks."],["tell_flint","Close the room until the next shift."],["steady_gauge","Check the disconnected gauge against your spare."]]
	if site == "boiler" and not chapter_actor_available(game,site):
		return [["read_maintenance","Copy the search rota from the maintenance book."]]
	if site == "boiler" and knows_fittings:
		options.append(["steady_gauge","Fitter · Check the disconnected gauge against a sound one."])
	if site == "lock-in" and not chapter_actor_available(game,site) and not game.playing_as(speaker):
		return [["read_kitchen_record","Keep the rota and follow June’s address."]]
	if site == "jazz":
		options = options.filter(func(option): return option[0] != "hear_ash" or lionel_at_blue_note(game))
		if game.playing_as(speaker):
			var own_choices := [["mark_score","Mark the bars you remember playing at the Palace."]]
			if lionel_at_blue_note(game): own_choices.append(["hear_ash","Ask Lionel why Gideon Ash is interested in your tune."])
			return own_choices
		if not june_at_piano(game): return [["read_score","Keep the disputed score."]]
		if not june_willing(game): return [["june_refused","Copy the three names on the score and leave June to her work."]]
	if site == "casino":
		options.append(["keep_entry","Keep your place in the public draw without accepting a sponsor."])
		if not exhibition_contact(game,"Elias Vane"):
			options = options.filter(func(option): return option[0] != "support_elias")
			for i in options.size():
				if options[i][0] == "defend_dyers": options[i] = ["defend_dyers","Put your objection on record for the Dyers."]
		if not chapter_actor_available(game,site):
			options = options.filter(func(option): return option[0] != "palace_support")
	if site == "penthouse":
		if game.playing_as(speaker):
			var own_choices := [["study_sky","Plot the star positions against the engraved plate."]]
			if game.patron_available("Dorian Quill"): own_choices.append(["share_sky","Send Dorian both prints for an independent count."])
			own_choices.append(["refuse_sky","Seal the negatives and withdraw your figures from the experiment."])
			return own_choices
		if not chapter_actor_available(game,site):
			return [["file_sky","Copy the exposure times and star positions from the sleeves."]]
		if game.playing_as("Dorian Quill"):
			for i in options.size():
				if options[i][0] == "share_sky": options[i] = ["share_sky","Ask Sylvia to send you the prints for an independent count."]
		elif not game.patron_available("Dorian Quill"):
			options = options.filter(func(option): return option[0] != "share_sky")
	if site == "salon":
		var fate: String = game.circuit_person("Len").status
		var june_here: bool = game.playing_as("June") or (chapter_actor_available(game,site) and june_willing(game))
		if not june_here:
			options = options.filter(func(option): return option[0] != "stand_with_june")
		if not chapter_contact_available(game,"Nell","salon") or fate in ["dead","erased","departed"]:
			options = options.filter(func(option): return option[0] != "stand_with_nell")
		elif not june_here:
			for i in options.size():
				if options[i][0] == "stand_with_nell": options[i] = ["stand_with_nell","Give Nell your account of the crossing."]
		elif fate == "alive":
			for i in options.size():
				if options[i][0] == "stand_with_nell":
					options[i] = ["stand_with_nell","Take the scarf to Nell. Tell her what Len remembers."]
		if game.playing_as("June"):
			for i in options.size():
				if options[i][0] == "stand_with_june": options[i] = ["stand_with_june","Keep the scarf. Help the neighbours look for the missing residents."]
				if options[i][0] == "stand_with_nell" and fate != "alive": options[i] = ["stand_with_nell","Show Nell the scarf and ask what she remembers."]
	if site == "billiards":
		options.append(["station_referral","Leave Nell’s envelope sealed. Take the porters’ supper address."])
		if not game.patron_available("Nell"):
			options = options.filter(func(option): return option[0] != "share_letter")
	if site == "lock-in" and (record(game).choices.get("billiards") != "keep_letter" or not Knowledge.learned(game,"len/letter","Connie Reed") or (not game.patron_available("Connie Reed") and not game.playing_as("Connie Reed")) or not game.patron_available("June")):
		options = options.filter(func(option): return option[0] != "use_letter")
	if site == "lock-in" and game.playing_as("Connie Reed"):
		for i in options.size():
			if options[i][0] == "use_letter": options[i] = ["use_letter","Ask for June’s address so you can send her a private copy."]
	if site == "lock-in" and game.playing_as("Mara"):
		var own_choices := [["protect_staff","Write what I saw. Keep my staff’s names off the account."]]
		if options.any(func(option): return option[0] == "use_letter"):
			own_choices.append(["use_letter","Ask Connie to send June a private copy of Len’s letter."])
		return own_choices
	if site == "lock-in" and record(game).get("knowledge_questions",{}).has(site):
		options = options.filter(func(option): return option[0] != "press_mara")
	if site == "jazz" and record(game).choices.has("carriage"):
		for index in options.size():
			if options[index][0] == "ask_june":
				options[index] = ["compare_train","Tell June what happened on the Night Mail."]
	if game.venue().id == "vault":
		options = options.filter(func(option): return available_plan(game,option[0]))
		if not chapter_actor_available(game,"vault"):
			for i in options.size():
				if options[i][0] == "plan_revelation": options[i] = ["plan_revelation","Use the archive to prepare an independent observation."]
	return options

# These conversations follow the information actually passed on this circuit.
# Learning that Len wrote to Nell doesn't give anyone his original or its contents.
static func rail_letter_talk(game, actor: String) -> Array:
	if actor not in ["Nell","Mara"] or not active(game): return []
	var plot := record(game)
	if plot.get("letter_conversations",{}).has(actor) or plot.choices.has("carriage"): return []
	if actor == "Nell" and Knowledge.learned(game,"len/letter","Nell"):
		var caption := "Did Len’s letter reach you?"
		var opening := "It came. He still puts my name across the fold so the postman can read it either way. He asks if Mara went after him. He thinks it’s only been days. I’ve had six birthdays since he went."
		if game.apartment().read.has("ninth_len_"+game.state.color):
			caption = "How have you been since you wrote back?"
			opening = "I took his letter to work. Kept feeling for it in my apron. By lunchtime the fold was wearing through, so I’ve put it away with his school things."
		if game.relationship_value(actor) >= 8:
			opening += " Sit by me a minute. I’ve had plenty of time alone with it."
		elif game.relationship_value(actor) <= 3:
			opening += " Thank you for sending it. I’d like to keep the rest of it to myself."
		return [caption,opening,[
			["Do you recognise the writing?","He always lifts his pen halfway through the N in Nell. Same little space. I’d know it on a shopping list.",0],
			["Would you like some time?","A minute, yes. I’ve been trying to work out what I’d put in the first line if I could write back.",0]
		],"rail_letter"]
	if actor == "Mara":
		var choice: String = plot.choices.get("lock-in","")
		var opening: String
		match choice:
			"protect_staff": opening = "My youngest cook brought her sister in for supper last night. They sat right by the window. I’m glad I could tell her you’d keep their names out of it."
			"press_mara": opening = "You told me you’d name people. The cook who carried the soup was sixteen. If you want supper, sit down. If you want her name, we’re finished."
			"use_letter": opening = "Len wanted to know if I went after him. I did. I’d give a week’s takings for a way to get that answer back to him."
			_: return []
		return ["Can we talk about what you told me?",opening,[
			["I’ll leave you to your work.","Take that end stool if you’re staying. The one by the hatch has a loose leg.",0]
		],"rail_letter"]
	return []

static func dorian_has_prints(game) -> bool:
	return Knowledge.sources(game,"palace/sky_pair","Dorian Quill").any(func(row): return row.channel == "authorised copies")

static func sylvia_has_copy(game) -> bool:
	return Knowledge.sources(game,"town/future_signal","Sylvia Crane").any(func(row): return row.channel == "private copy")

static func sylvia_comparison(game) -> String:
	var plot := record(game)
	var compared: String = plot.get("sky_floor",{}).get("receiver","")
	if not compared.is_empty(): return compared
	# Older careers filed the title reply without recording the comparison on the floor.
	var answer: String = plot.get("knowledge_questions",{}).get("penthouse","")
	if answer.begins_with("I’ll enter that as your account."): return "reported"
	if answer.begins_with("I can read the call sign"): return "carried"
	if answer.begins_with("Here’s the time he wrote beside the score."): return "posted"
	return ""

static func knowledge_question(game, site: String, keep_roll := false) -> Dictionary:
	if not pending(game) or game.venue().id != site or not SCENES.has(site): return {}
	var speaker: String = SCENES[site].speaker
	if not chapter_actor_available(game,site): return {}
	if site != "penthouse" and record(game).get("knowledge_questions",{}).has(site): return {}
	if site == "lock-in" and Knowledge.learned(game,"len/pipe") and Knowledge.learned(game,"len/letter"):
		return {"caption":"Forbidden knowledge · Tell Mara about Flint’s pipe and what Len asked in his letter.",
			"body":"He asked if I followed him? I did. I knew those stairs by touch. I came out in somebody else’s building. I wasn’t going to send my cooks after him. I can give you June’s address without their names.",
			"id":"palace/mara_passage","shared":["len/pipe","len/letter"]}
	if site == "penthouse" and Knowledge.learned(game,"town/future_signal"):
		var earlier := sylvia_comparison(game)
		if not earlier.is_empty():
			if not keep_roll and earlier == "reported" and sylvia_has_copy(game) and not record(game).get("sky_floor",{}).has("arrival"):
				return {"caption":VenueStories.SKY_FLOOR.arrival[0],"body":VenueStories.SKY_FLOOR.arrival[1],"comparison":"arrival"}
			return {}
		var caption := "Tell Sylvia what Tesla’s receiver printed."
		var answer := "I’ll enter that as your account. Without the paper I can’t check the time against the clock I used for my exposures."
		var comparison := "reported"
		if keep_roll and (sylvia_has_copy(game) or record(game).get("town",{}).get("tesla",-1) != 0): return {}
		if sylvia_has_copy(game):
			caption = "How does the time on Tesla’s copy compare?"
			answer = "Here’s the time he wrote beside the score. Here’s mine, beside the shutter number. I’ll ask him how he set his clock before I try putting those entries in order."
			comparison = "posted"
		elif keep_roll:
			caption = VenueStories.SKY_FLOOR.verbal[0]
		elif record(game).get("town",{}).get("tesla",-1) == 0:
			comparison = "carried"
			caption = "Show Sylvia the receiver roll you kept."
			answer = "I can read the call sign and the time quite clearly. Leave me a minute to copy those figures. You can take the roll home."
		return {"caption":caption,"body":answer,"comparison":comparison}
	return {}

static func ask_knowledge_question(game, site: String, keep_roll := false) -> Dictionary:
	var question := knowledge_question(game,site,keep_roll)
	if question.is_empty(): return {}
	var speaker: String = SCENES[site].speaker
	if site == "penthouse":
		VenueStories.record_sky_comparison(game,question.comparison)
		Knowledge.receive(game,"palace/sky_pair","Sylvia Crane and the labelled prints","conversation","player","firsthand")
	else:
		for id: String in question.shared:
			var accounts := Knowledge.sources(game,id)
			Knowledge.receive(game,id,accounts[0].source,"private conversation",speaker,"reported","player")
		Knowledge.receive(game,question.id,speaker,"private conversation")
	record(game).get_or_add("knowledge_questions",{})[site] = question.body
	return question

# Deliberate second visits, offered by the person who can actually help.
const PREPARATION_VISITS := {
	"Pearl Finch":["speakeasy","speakeasy","plan_severance","How would you get the night staff out of the Palace?","Take a cup off that shelf. There’s the switch the bar staff use when the police come in. Three rings and my girls leave by the kitchen. I’ll give the Palace servers the same signal. Tell Vale to wait till I’ve counted them out."],
	"Ruth Dyer":["casino","salon","plan_restoration","June knew two mothers who remembered the same child. Would you keep both accounts?","Give me two envelopes. If I put the names side by side, some clerk will cross one out to make it tidy. I’ll keep them apart and bring them both to Dorian. Tell June I’ll read every word, even if one of them says my own shop never opened."],
	"Sylvia Crane":["penthouse","penthouse","plan_revelation","Could we time the exposure without anyone in the ninth chair?","We can try it now. Turn that spare chair to the wall. Call the second hand while I work the shutter. There. Write down the time before you show me yours. Bring your slip to the final. I’ll keep mine in the camera case."]
}

static func preparation_visit(game, actor: String) -> Array:
	if not PREPARATION_VISITS.has(actor) or not active(game): return []
	var row: Array = PREPARATION_VISITS[actor]
	var plot := record(game)
	if plot.has("ending") or game.venue().id != row[0] or not plot.choices.has(row[1]): return []
	if plot.get("prepared_visits",{}).has(actor) or not game.patron_available(actor) or game.Social.refuses(game,actor) or game.Household.distant(game,actor): return []
	if not game.at_night_post(actor,row[0]) or not game.NightRoster.busy(game,actor,row[0]).is_empty(): return []
	if game.apartment().night <= plot.get("chapter_nights",{}).get(row[1],0): return []
	if actor == "Ruth Dyer" and (not Knowledge.learned(game,"june/child") or not june_willing(game) or june_reserves_her_word(game)): return []
	if actor == "Sylvia Crane" and not Knowledge.learned(game,"palace/sky_pair"): return []
	return row

static func agree_preparation_visit(game,actor: String) -> bool:
	if preparation_visit(game,actor).is_empty(): return false
	var plot := record(game)
	var previous := plot.duplicate(true)
	plot.get_or_add("prepared_visits",{})[actor] = game.apartment().night
	if actor == "Ruth Dyer":
		var source: Dictionary = Knowledge.sources(game,"june/child")[0]
		Knowledge.receive(game,"june/child",source.source,"two family accounts carried to the Glass Palace",actor,"reported","player")
	if game.persist_profile() == OK: return true
	game.progress(game.state.color).ninth_seat = previous
	game.capture_snapshot()
	return false

const COUNTING_ROOM_PLANS := {
	"plan_escape":{
		"spoken":"Dorian checks the last departure against the championship programme. ‘The night train stops outside the Palace gate. I’ll tell the porter to hold your bag at the station. You can leave straight after the result.’",
		"archive":"You check the last train against the championship programme and make a note to leave your bag with the porter.",
		"intent":"leave by the night train",
	},
	"plan_palace":{
		"spoken":"Dorian slides the Palace invitation back across the table. ‘The public winnings are yours either way. Anything the Host offers after the count is between you and him.’",
		"archive":"You keep the invitation with the published prize list. The private offer will have to wait until the last count.",
		"intent":"hear the Host’s offer",
	},
	"plan_severance":{
		"spoken":"Dorian marks the service doors on a floor plan. ‘We get the workers out first. Vale can break the alignment once the passage is clear. The first flood still happened. We can clear the room, but I can’t promise what happens to somebody whose life changed the first time.’",
		"archive":"You leave a copy of the service doors with the preparations for clearing the staff. Vale can use it to judge when to interrupt the table.",
		"intent":"interrupt the table once the room is clear",
	},
	"plan_restoration":{
		"spoken":"Dorian copies June’s two accounts onto separate pages. ‘If you set back the original experiment, you could wake up in a town that remembers neither of these evenings. It might not remember you.’",
		"archive":"You keep June’s accounts on separate pages for the reversal. Both are dated, even where her memories disagree.",
		"intent":"try to restore the earlier history",
	},
	"plan_revelation":{
		"spoken":"Dorian turns a blank page towards you. ‘We can time the observation without seating a ninth player. Write down what you hear before you ask anyone else what they heard.’",
		"archive":"You prepare an observation sheet with a space for each person’s time and account. Everyone can write before comparing notes.",
		"intent":"leave the ninth chair empty and make an independent observation",
	},
}

const SEVERANCE_AGREEMENTS := {
	"pearl":"You mark the kitchen bell on the plan. At the third ring the servers leave. Vale must wait for their count.",
	"passage":"You trace the route the Lantern Vigil cleared for the laundry trolley. The workers will call back when the last one reaches the stairs.",
	"practice_table":"You mark where the kitchen worker stood during Vale’s rehearsal. She can see his hand on the clip from the service door.",
}
const SEVERANCE_AFTERMATH := {
	"pearl":"The Palace servers left at the third ring. The tally by the kitchen door has a tick for every coat on the hooks.",
	"passage":"At the Palace delivery door the porter unties the apron from the latch. He folds it on the laundry trolley for whoever lent it that night.",
	"practice_table":"Vale brings the wooden clip back to the kitchen. The woman who gave him the all-clear asks if she may keep it. He lays it beside her till.",
}

static func severance_source(game, by_night := -1) -> String:
	var plot := record(game)
	var pearl := int(plot.get("prepared_visits",{}).get("Pearl Finch",-1))
	var vigil := int(plot.get("society_work_nights",{}).get("4",0)) if plot.get("society_work",{}).has("4") else -1
	var disclosure := int(plot.get("vigil_disclosure_night",-1))
	if disclosure >= 0 and (by_night < 0 or disclosure <= by_night): vigil = -1
	if by_night >= 0:
		if pearl > by_night: pearl = -1
		if vigil > by_night: vigil = -1
	if pearl >= 0 and pearl >= vigil: return "pearl"
	if vigil >= 0: return "passage" if int(plot.society_work["4"]) == 0 else "practice_table"
	return ""

static func prepared_interruption(game) -> String:
	var plot := record(game)
	if plot.has("severance_basis"): return plot.severance_basis
	if plot.get("ending") == "severance":
		var report: Array = game.apartment().mail.get("ninth_ending_"+game.state.color,[])
		if report.size() > 1:
			for source: String in SEVERANCE_AFTERMATH:
				if SEVERANCE_AFTERMATH[source] in report[1]: return source
	var night := int(plot.get("chapter_nights",{}).get("vault",-1))
	var revised := false
	for change: Dictionary in plot.get("final_plan_changes",[]):
		if change.get("to","") == "plan_severance":
			night = int(change.get("night",night))
			revised = true
	if not revised and plot.choices.get("vault") == "plan_severance":
		# A dated scene preserves the agreed source even if another was offered later that night.
		var agreement: String = plot.get("scene_notes",{}).get("vault","")
		for source: String in SEVERANCE_AGREEMENTS:
			if SEVERANCE_AGREEMENTS[source] in agreement: return source
	return severance_source(game,night)

static func interruption_compromised(game) -> bool:
	return record(game).has("vigil_disclosure_night") and prepared_interruption(game) in ["passage","practice_table"]

static func revelation_source(game) -> String:
	var plot := record(game)
	if Knowledge.learned(game,"palace/sky_pair"):
		if plot.get("prepared_visits",{}).has("Sylvia Crane"): return "shutter"
		if plot.get("society_work",{}).has("3"): return "atlas"
	if not Knowledge.learned(game,"town/future_signal") or not Knowledge.learned(game,"palace/plates"): return ""
	if plot.get("town",{}).get("tesla",-1) == 1: return ""
	if plot.has("receiver_due") and not plot.get("receiver_returned",false): return ""
	return "receiver" if plot.get("receiver_returned",false) else "legacy"

static func prepared_observation(game) -> String:
	var plot := record(game)
	return plot.revelation_basis if plot.has("revelation_basis") else revelation_source(game)

static func restoration_source(game, as_of := 0) -> String:
	var plot := record(game)
	if not Knowledge.learned(game,"june/child"): return ""
	var ruth := int(plot.get("prepared_visits",{}).get("Ruth Dyer",-1))
	if as_of > 0 and ruth > as_of: ruth = -1
	var meeting := int(plot.get("society_work_nights",{}).get("5",0))
	if plot.get("society_work",{}).has("5") and (as_of <= 0 or meeting <= as_of) and meeting >= ruth:
		return "society_records" if int(plot.society_work["5"]) == 0 else "society_private"
	return "ruth" if ruth >= 0 else ""

static func prepared_restoration(game) -> String:
	var plot := record(game)
	if plot.has("restoration_basis"): return str(plot.restoration_basis)
	if plot.choices.get("vault") != "plan_restoration": return restoration_source(game)
	var agreed := int(plot.get("chapter_nights",{}).get("vault",0))
	for change: Dictionary in plot.get("final_plan_changes",[]):
		if change.to == "plan_restoration": agreed = int(change.night)
	return restoration_source(game,agreed)

static func restoration_agreement(game, spoken: bool, original_basis := "") -> String:
	var account := ""
	var basis := prepared_restoration(game) if original_basis.is_empty() else original_basis
	match basis:
		"ruth": account = "You tell Dorian about the two envelopes Ruth offered to bring him." if spoken else "You write down Ruth’s promise to keep a separate envelope for each mother."
		"society_records":
			if bereaved_files_copies(game): account = "You lay out the copies the two mothers let you file at the Counting Room."
			else: account = "Dorian lays out the two family accounts June brought from the Bereaved." if spoken else "The two family accounts June brought from the Bereaved are filed under separate names."
		"society_private": account = "You explain why the Bereaved kept their copies. Dorian leaves the space for the families’ names blank." if spoken else "You leave the families’ names off the sheet. The Bereaved kept their copies."
		_: account = "You leave space for both families’ accounts."
	if spoken: return account+" ‘Say we could give him his old home back,’ Dorian asks. ‘Which front door would he go to? If we do this, people you love might walk past you in the street.’"
	return account+" You prepare the reversal knowing that people you love might grow up in a town where they never met you."

static func preparation_hint(game, plan: String) -> String:
	if plan == "plan_severance" and record(game).has("vigil_disclosure_night"):
		return "The Vigil has called off its rehearsal. If you still want to help clear the hall, arrange a separate signal with Pearl at the Paper Lantern."
	if plan != "plan_restoration" or (june_willing(game) and not june_reserves_her_word(game)): return PREPARATIONS[plan]
	if not record(game).has("bereaved_introduction"):
		return "The families at the Counting Room keep their own accounts. You’ll need a way into their meeting before you can ask for their help."
	if society_credential(game,5).is_empty() or not game.private_hostility(5).is_empty():
		return "June’s introduction no longer gets you into the family drawers. You’ll need another way in before you can ask the families for help."
	return "Visit the family drawers in the Vault of Claims at the Counting Room. Ask the families how they want their accounts kept."

static func available_plan(game, plan: String) -> bool:
	match plan:
		"plan_severance":
			return not severance_source(game).is_empty()
		"plan_restoration":
			return not restoration_source(game).is_empty()
		"plan_revelation": return not revelation_source(game).is_empty()
		_:
			return true

static func prepare(game, plan: String) -> bool:
	var plot := record(game)
	if not active(game) or not plot.choices.has("vault") or plot.has("ending"): return false
	if not SCENES.vault.choices.any(func(option): return option[0]==plan) or not available_plan(game,plan): return false
	if plot.choices.vault != plan or (plan == "plan_severance" and interruption_compromised(game)):
		plot.get_or_add("final_plan_changes",[]).append({"from":plot.choices.vault,"to":plan,"night":int(game.apartment().night)})
		plot.choices.vault = plan
		if plan == "plan_restoration": plot.restoration_basis = restoration_source(game)
		if plan == "plan_severance": plot.severance_basis = severance_source(game)
		if plan == "plan_revelation": plot.revelation_basis = revelation_source(game)
	return true

static func final_plan_note(game) -> String:
	var plot := record(game)
	var latest: String = plot.choices.get("vault","")
	if not COUNTING_ROOM_PLANS.has(latest): return ""
	var revised: bool = not plot.get("final_plan_changes",[]).is_empty() or plot.get("original_vault_plan",latest) != latest
	if not revised:
		# A few older careers kept the first account and the final choice,
		# without dating the change. Only reconstruct a revision we can identify.
		var original: String = plot.get("scene_notes",{}).get("vault","")
		for plan: String in COUNTING_ROOM_PLANS:
			if plan != latest and (original.begins_with(COUNTING_ROOM_PLANS[plan].spoken) or original.begins_with(COUNTING_ROOM_PLANS[plan].archive)):
				revised = true
				break
	if not revised: return ""
	return "Before answering the Host, you revised your plan. You decided to "+str(COUNTING_ROOM_PLANS[latest].intent)+"."

static func choose(game, choice: String) -> bool:
	if not pending(game) or game.state.level == game.LEVELS or game.state.has("victory_reward") or not replies(game).any(func(option): return option[0] == choice):
		return false
	var site: String = game.venue().id
	var branch := reply_override(site,choice)
	choice = branch.get("action",choice)
	var plot := record(game)
	if not branch.is_empty(): plot.get_or_add("authored_reply",{})[site] = branch.id
	Knowledge.ensure_earlier_save(game)
	var speaker := chapter_actor(game,site)
	var channel := "conversation"
	if game.playing_as(speaker):
		channel = "firsthand observation" if site in ["boiler","carriage","penthouse"] else "personal recollection"
	elif not chapter_actor_available(game,site) or choice in ["june_refused","read_score"] or (site == "salon" and not june_willing(game)):
		channel = "tournament archive"
	if site == "carriage" and channel == "conversation" and not plot.has("enid_message") and june_at_train(game):
		Knowledge.receive(game,"rail/rescue_plan","the player","message at the carriage door","Enid Rusk")
	if site == "salon" and plot.choices.has("carriage") and channel == "conversation":
		Knowledge.receive(game,"len/rescue","the player","conversation after the Salon fixture","June","reported","player")
	if choice == "hear_ash": game.NightRoster.see(game,"Lionel Ash",site)
	Knowledge.scene(game,site,choice,channel)
	plot.choices[site] = choice
	if choice == "plan_restoration":
		plot.restoration_basis = restoration_source(game)
		if channel == "conversation" and plot.restoration_basis in ["ruth","society_private"]:
			Knowledge.receive(game,"june/child","the player","reversal planning at the Counting Room","Dorian Quill","reported","player")
	if choice == "plan_severance": plot.severance_basis = severance_source(game)
	if choice == "plan_revelation": plot.revelation_basis = revelation_source(game)
	plot.get_or_add("chapter_nights",{})[site] = game.apartment().night
	match choice:
		"support_alice":
			game.change_relationship("Alice Dyer",1)
			change_reputation(game,"harbour",1)
		"hear_elias":
			game.change_relationship("Elias Vane",1)
			change_reputation(game,"patrons",1)
		"share_letter":
			Knowledge.queue(game,"len/letter","player","Nell","letter from the player")
		"use_letter":
			if not game.playing_as("Mara"):
				var letter: Array = Knowledge.sources(game,"len/letter")
				if not letter.is_empty(): Knowledge.receive(game,"len/letter",letter[0].source,"private conversation","Mara","reported","player")
			Knowledge.queue(game,"len/letter","Connie Reed","June","Connie’s private letter")
		"protect_staff":
			if not game.playing_as("Mara"): game.change_relationship("Mara",1)
		"press_mara": game.change_relationship("Mara",-1)
		"protect_informant":
			if channel == "conversation": game.change_relationship("Hester Bloom",1)
		"help_staff":
			game.change_relationship("Pearl Finch",1)
			change_reputation(game,"performers",1)
		"ask_june","stand_with_june":
			if not game.playing_as("June"): game.change_relationship("June",1)
		"compare_train":
			if game.patron_available("June"):
				Knowledge.receive(game,"len/rescue","Your actions aboard the Night Mail","private conversation","June","reported","player")
				game.change_relationship("June",1)
		"study_sky":
			Knowledge.receive(game,"cosmic/sylvia","Sylvia Crane","your own calculations" if game.playing_as("Sylvia Crane") else "conversation","player","interpretation")
		"share_sky":
			Knowledge.receive(game,"palace/sky_pair","Sylvia Crane","photographs","Sylvia Crane","firsthand")
			Knowledge.queue(game,"palace/sky_pair","Sylvia Crane","Dorian Quill","authorised copies")
		"stand_with_nell": game.change_relationship("Nell",1)
		"defend_dyers":
			if exhibition_contact(game,"Ruth Dyer"): game.change_relationship("Ruth Dyer",1)
			change_reputation(game,"harbour",1)
			change_reputation(game,"patrons",-1)
			if exhibition_contact(game,"Alice Dyer"): game.change_relationship("Alice Dyer",1)
		"palace_support": Knowledge.receive(game,"palace/player_sponsorship","Marcel Finch","sponsorship offer")
		"support_elias": game.change_relationship("Elias Vane",1)
		"save_alice","save_len","save_both","leave_train":
			if choice == "save_both": plot.train_support = rescue_support(game)
			if channel == "conversation":
				Knowledge.receive(game,"len/rescue","The crossing from the carriage","at the carriage door","Enid Rusk","firsthand")
			if june_at_train(game):
				Knowledge.receive(game,"len/rescue","The crossing from the carriage","at the outside door","June","firsthand")
			if choice in ["save_alice","save_both"]:
				Knowledge.receive(game,"dyer/train_photograph","The passenger’s photograph","on the Night Mail","Alice Dyer","firsthand")
			if choice == "save_both" and not Knowledge.learned(game,"dyer/train_photograph"):
				Knowledge.receive(game,"dyer/train_photograph","Alice Dyer","shown on the Night Mail platform","player","firsthand")
			game.circuit_person("Alice Dyer").status = "alive" if choice in ["save_alice","save_both"] else "dead" if choice == "save_len" else "missing"
			game.circuit_person("Len").status = "alive" if choice in ["save_len","save_both"] else "missing"
			plot.stability = maxi(0,plot.stability - (1 if choice == "save_both" else 2))
			if choice != "leave_train": change_reputation(game,"railway",2)
	if site == "salon" and choice == "stand_with_nell":
		if plot.choices.has("carriage"):
			Knowledge.receive(game,"len/rescue","the player","private conversation after the Salon fixture","Nell","reported","player")
		Knowledge.receive(game,"june/scarf","the player","private conversation after the Salon fixture","Nell","reported","player")
		if june_willing(game): LastCarriage.offer(game)
	if choice in ["listen","steady_gauge","hear_ash","study_sky","share_sky"]:
		plot.awareness += 2
	elif site in ["boiler","billiards","jazz","carriage","penthouse"]:
		plot.awareness += 1
	var report: String = branch.get("outcome","")
	plot.get_or_add("scene_notes",{})[site] = outcome(game,site,choice) if report.is_empty() else report
	return true

static func society_after_title(game, district: int) -> String:
	if not staying(game.progress(game.state.color)): return ""
	match district:
		1: return "A clerk is taking down the fixture cards. The members have drawn two tables together for supper. Someone from the laundry is teaching a director how to fold his napkin into a boat."
		4: return "A laundry trolley goes through the passage. One of the women gives its loose wheel a kick and rides beside it with her hand on the rail. The passage is still theirs to use."
		5:
			var drawers := bereaved_after_title(game)
			return drawers if not drawers.is_empty() else "There are two name cards on the family drawers. A woman is helping a new arrival write his own. She leaves him to decide what goes inside."
		6:
			if record(game).ending == "complicity": return "Your permanent guest card is on the gallery rail. A newcomer has left an envelope beneath it, addressed to whoever sits here next."
			return "The old seating register lies closed behind the rail. A porter sets a tram timetable beside it. Guests are already arguing about the last train home."
	return ""

static func championship_society_note(game, district: int) -> String:
	var decision: int = record(game).get("society_work",{}).get(str(district),-1)
	if decision < 0: return ""
	match district:
		1: return "Marcel put your name on the directors’ gallery list." if decision == 0 else "Marcel’s clerk recorded the independent entries alongside the sponsored players."
		4: return "Silas and the workers walked the service passage with you before the final." if decision == 0 else "Vale tested the wooden clip while the staff practised clearing the passage."
		5:
			if decision == 1: return "The families kept the two accounts in their own drawers. They chose which photographs went with them."
			return "The two mothers signed separate copies for you to file at the Counting Room." if bereaved_files_copies(game) else "June took the two mothers’ separate accounts to Dorian before the championship."
		6: return "Elias put his name down on the public rail and withdrew from the reserve seat." if decision == 0 else "You heard the patrons offer a permanent gallery place to the guest who left the chair to someone else."
	return ""

static func society_story_barrier(game, district: int) -> String:
	var plot := record(game)
	if district == 4 and plot.has("vigil_disclosure_night"):
		return "The porter leaves you on the public side of the door. ‘The steward knew which passage to watch. The workers aren’t holding their rehearsal here again. The public score goes on as usual.’"
	if district == 1 and not public_palace_edition(game).is_empty():
		var clerk := "The clerk lays the Gazette across the guest list. ‘The directors have shut their supper table to guests since this came out. Even their own nominees have to wait outside.’"
		if palace_source_named(game):
			clerk = "The clerk taps your signature on the Harbour Page. ‘They left word about you in particular. If you’ve anything further to say to the directors, it goes through their secretary. My orders are to keep that seat empty.’"
			if plot.get("society_work",{}).get("1",-1) == 0:
				clerk += " There’s a line through your name on Marcel’s guest card."
		elif plot.get("society_work",{}).get("1",-1) == 0:
			clerk += " Marcel’s guest card hangs beside a dozen others on a hook behind the desk."
		return clerk + " The match steward is still taking entries at the card table."
	if plot.societies.has(str(district)): return ""
	if district == 5 and not plot.choices.has("jazz"):
		return "Finish the Blue Note chapter before asking the Bereaved about June’s account."
	if district == 6 and not ["casino","penthouse","vault"].all(func(site): return plot.choices.has(site)):
		return "Finish the Palace, Observatory and Counting Room chapters before seeking a private audience."
	return ""

static func can_meet_society(game, district: int) -> bool:
	if not active(game) or not game.at_private_room(district) or game.match_in_progress(): return false
	if not society_story_barrier(game,district).is_empty(): return false
	var credential := society_credential(game,district)
	return credential == "gallery" or (not credential.is_empty() and game.private_hostility(district).is_empty())

# The same credentials can be checked from the Journal away from the door.
# Location, ongoing matches and a proprietor's refusal are separate checks.
static func society_credential(game, district: int) -> String:
	if district == 6 and active(game) and record(game).get("ending","") == "complicity": return "gallery"
	if game.circuit_room(district).invited: return "invitation"
	if reputation(game,COMMUNITIES[district]) >= 2: return "standing"
	if not society_sponsor_available(game,district): return ""
	if district == 5:
		var plot := record(game)
		if plot.has("bereaved_introduction"): return "sponsor"
		# Older members could join on June’s word before introductions were dated.
		if not plot.societies.has("5"): return ""
	return "sponsor" if game.relationship_value(MEMBERS[district]) >= 8 else ""

static func june_apology(game) -> String:
	return game.apartment().get("relationships",{}).get("June",{}).get("apology","")

static func june_reserves_her_word(game) -> bool:
	if not active(game) or june_apology(game) != "accepted" or not record(game).has("bereaved_introduction"): return false
	var answer_to: int = game.apartment().relationships["June"].get("amends_night",0)
	return maxi(int(record(game).bereaved_introduction), int(record(game).get("bereaved_renewed",-1))) < answer_to

static func bereaved_door_reply(game) -> String:
	var plot := record(game)
	if not plot.has("bereaved_introduction") or society_sponsor_available(game,5): return ""
	match society_credential(game,5):
		"standing": return "The woman at the drawers pulls out a chair. ‘The musicians put your name down on their own list. Sit by me tonight.’"
		"invitation": return "The woman at the drawers checks your invitation. ‘That’s your own name there. Come through.’"
	if not game.patron_available("June"):
		return "The woman keeps a hand on the door. ‘June can’t bring a guest tonight. We do take people on the musicians’ list, or with an invitation of their own.’"
	return "The woman puts the spare chair away. ‘June isn’t bringing you as her guest any more. If the musicians put your name forward, or you bring an invitation of your own, we can let you in.’"

const BEREAVED_ASK := "Would you introduce me to the families?"
const BEREAVED_REPLY := "Tell the woman at the family drawers that June sent you. It’s the Vault of Claims at the Counting Room. Once you can get into the Counting Room, she’ll find you a chair. If anyone shuts a drawer, leave it shut."

static func offers_bereaved_introduction(game, actor: String) -> bool:
	if actor != "June" or not active(game) or game.match_in_progress() or not june_willing(game): return false
	var plot := record(game)
	if not plot.choices.has("jazz") or plot.has("bereaved_introduction") or plot.societies.has("5"): return false
	var site: String = game.venue().id
	return game.relationship_value("June") >= 8 and game.at_night_post("June",site) and game.NightRoster.busy(game,"June",site).is_empty()

static func receive_bereaved_introduction(game) -> bool:
	if not offers_bereaved_introduction(game,"June"): return false
	record(game).bereaved_introduction = game.apartment().night
	return true

static func society_sponsor_available(game, district: int) -> bool:
	var sponsor: String = MEMBERS[district]
	return LastCarriage.contact(game,sponsor) and not game.Household.distant(game,sponsor) and (district != 5 or not june_reserves_her_word(game))

static func bereaved_after_title(game) -> String:
	var plot := record(game)
	if not staying(game.progress(game.state.color)) or not plot.get("society_work",{}).has("5"): return ""
	var lines := PackedStringArray()
	match public_palace_edition(game):
		"research": lines.append("One of the mothers has folded the Gazette at the drawing of the plates. She puts it beside her family photographs. ‘I’ll show my sister the machine. She always did think I meant a card table.’")
		"human": lines.append("There’s a Gazette cutting on the noticeboard. Someone has circled a patron’s name and written the date of the boy’s operation beside it.")
		_: pass
	if int(plot.society_work["5"]) == 1:
		if lines.is_empty():
			lines.append("A mother is pasting a new birthday photograph to the front of her envelope.")
		lines.append("Both family envelopes are still sealed. One woman brought a picture of the boy in a knitted cap. The other remembers making it for him.")
	else:
		lines.append("The mothers have put out a clean sheet for corrections. One has drawn the hospital wristband from memory. The other has written down what he called the nurse. They leave room between the two entries.")
	return " ".join(lines)

static func vigil_wants_declaration(game) -> bool:
	var plot := record(game)
	return not plot.societies.has("4") and not plot.get("vigil_sponsor_declared",false) and (plot.choices.get("casino") == "palace_support" or plot.get("society_work",{}).get("1",-1) == 0)

static func tell_vigil_about_sponsor(game) -> bool:
	if not can_meet_society(game,4) or not vigil_wants_declaration(game) or not game.patron_available("Silas Key") or game.Social.refuses(game,"Silas Key"): return false
	record(game).vigil_sponsor_declared = true
	Knowledge.receive(game,"palace/player_sponsorship","Palace gallery register","declared by the player","Silas Key","reported","player")
	return true

static func can_disclose_vigil_plan(game) -> bool:
	if not active(game) or game.match_in_progress() or game.venue().id != "casino": return false
	var plot := record(game)
	return not plot.has("ending") and not plot.has("vigil_disclosure_night") and plot.get("society_work",{}).has("4") and game.LocalInvestigations.can_speak(game,"Marcel Finch","casino")

static func disclose_vigil_plan(game) -> bool:
	if not can_disclose_vigil_plan(game): return false
	if not Knowledge.receive(game,"vigil/interrupt","The Lantern Vigil’s preparations","private disclosure at the Glass Palace","Marcel Finch","reported","player"): return false
	record(game).vigil_disclosure_night = game.apartment().night
	return true

static func meet_society(game, district: int) -> bool:
	if (district == 1 or district >= 4) and record(game).has("ending"): return false
	if not can_meet_society(game,district) or (district == 4 and vigil_wants_declaration(game)): return false
	var plot := record(game)
	var key := str(district)
	if plot.societies.has(key): return false
	plot.societies[key] = game.apartment().night
	Knowledge.society(game,district)
	if district in [2,3,5,6]: plot.awareness += 1
	return true

static func society_work_available(game, district: int) -> bool:
	if (district == 1 or district >= 4) and record(game).has("ending"): return false
	var key := str(district)
	var plot := record(game)
	return can_meet_society(game,district) and plot.societies.has(key) and not plot.get("society_work",{}).has(key) and game.apartment().night > int(plot.societies[key])

static func bereaved_files_copies(game) -> bool:
	var plot := record(game)
	if plot.get("society_work",{}).has("5"): return plot.get("bereaved_filed_copies",false)
	return not june_willing(game) or june_reserves_her_word(game) or not LastCarriage.contact(game,"Dorian Quill") or game.Household.distant(game,"Dorian Quill")

static func society_work_text(game, district: int) -> Array:
	if district != 5 or not bereaved_files_copies(game): return SOCIETY_WORK[district]
	var work: Array = SOCIETY_WORK[5].duplicate()
	work[0] = "Compare the accounts with the families and file the copies they release."
	work[2] = "Each mother signs for her own account. You file the two copies at the Counting Room under separate names. Neither woman will sign a promise that the boy will come home."
	return work

static func complete_society_work(game, district: int, choice: int) -> bool:
	if choice not in [0,1] or not society_work_available(game,district): return false
	var plot := record(game)
	if district == 5 and choice == 0 and bereaved_files_copies(game): plot.bereaved_filed_copies = true
	plot.get_or_add("society_work",{})[str(district)] = choice
	plot.get_or_add("society_work_nights",{})[str(district)] = int(game.apartment().night)
	change_reputation(game,COMMUNITIES[district],1)
	if district == 1 and choice == 0:
		Knowledge.receive(game,"palace/player_sponsorship","Marcel Finch","directors’ introduction")
	if district == 2:
		Knowledge.receive(game,"rail/return_signal","Enid Rusk" if choice == 0 else "The Meridian Fellowship’s porter","private planning")
	if district == 5 and choice == 0 and not bereaved_files_copies(game):
		Knowledge.receive(game,"june/child","June","family accounts delivered by June","Dorian Quill","reported","June")
	if district in [2,3,5]: plot.awareness += 1
	if district == 6 and choice == 0: plot.elias_refused = true
	return true

static func shed_offer(game) -> Dictionary:
	return record(game).get("cutting_shed",{})

static func start_shed_window(game) -> bool:
	if not active(game) or not shed_offer(game).is_empty() or record(game).get("town",{}).has("whaling"): return false
	if game.Town.record(game,"whaling").get("stage",0) < 2: return false
	var night: int = game.apartment().night
	record(game).cutting_shed = {"stage":"available","deadline":night+5}
	return true

static func hear_shed_offer(game) -> bool:
	if not town_event_available(game,"whaling"): return false
	start_shed_window(game)
	var quest := shed_offer(game)
	if quest.get("stage","") != "available": return false
	quest.stage = "heard"
	quest.discovered = true
	Knowledge.receive(game,"town/whaling_shed","May Salter","workshop conversation")
	return true

static func next_shed_visit(game, after: int) -> int:
	var quest := shed_offer(game)
	for night in range(after+1,quest.get("deadline",after+1)):
		if game.Week.weekday(night) in game.Town.sites.whaling.days: return night
	return 0

static func quest_rest_warnings(game) -> Array[String]:
	var lines: Array[String] = []
	if not active(game): return lines
	var night: int = game.apartment().night
	var rescue := LastCarriage.book(game)
	if rescue.get("stage","") in ["offered","accepted"] and night == rescue.nights.back() and LastCarriage.contact(game,"Nell") and game.at_night_post("Nell","carriage"):
		lines.append("The Last Carriage · Tonight is Nell’s last chance to meet you at the Night Mail.")
	var shed := shed_offer(game)
	if shed.get("stage","") == "accepted" and game.Town.host_present(game,"whaling") and not game.Social.refuses(game,game.Town.host(game,"whaling")) and night < shed.deadline and next_shed_visit(game,night) == 0:
		lines.append("Room for the nets · This is the last visit before May makes her decision.")
	elif shed.get("stage","") in ["heard","declined"] and next_shed_visit(game,night) != 0 and next_shed_visit(game,next_shed_visit(game,night)) == 0:
		lines.append("Room for the nets · This is your last chance to agree to help May before her deadline.")
	return lines

static func resume_quests(game) -> void:
	if not active(game): return
	Knowledge.deliver(game)
	LastCarriage.rested(game)
	close_shed_offer(game)

static func answer_shed(game, accepted: bool) -> bool:
	if not town_event_available(game,"whaling") or shed_offer(game).get("stage","") not in ["heard","declined"]: return false
	var quest := shed_offer(game)
	var next_night := next_shed_visit(game,game.apartment().night)
	if accepted and next_night == 0: return false
	quest.stage = "accepted" if accepted else "declined"
	if accepted: quest.due = next_night
	return true

static func shed_lead(game) -> String:
	var quest := shed_offer(game)
	if not quest.get("discovered",false): return ""
	match quest.get("stage",""):
		"heard","declined":
			return "May Salter asked about sharing the cutting shed. Talk to her at the Old Whaling Station on a visiting night before night %d if you want to help." % quest.deadline
		"accepted":
			return "Return to May at the Old Whaling Station after the crews have marked out their space (from night %d, before night %d). She has asked both crews to wait for your answer." % [quest.due,quest.deadline]
		"withdrawn": return "You left the crews to sort out the cutting shed with May."
		"resolved","independent": return quest.report
	return ""

static func close_shed_offer(game) -> void:
	start_shed_window(game)
	var quest := shed_offer(game)
	if quest.is_empty() or quest.stage in ["resolved","independent"] or game.apartment().night < quest.deadline: return
	quest.stage = "independent"
	quest.outcome = "separate_sheds"
	quest.report = "May agreed to keep the cutting shed for the old crew. The net crew moved their work to the quay without waiting any longer for a shared rota."
	if quest.get("discovered",false):
		game.apartment().mail["ninth_shed_"+game.state.color] = ["Old Whaling Station · The new rota",quest.report]

static func town_scene(game, address: String) -> Array:
	var actor: String = game.Town.host(game,address)
	if address == "tesla" and not game.patron_available("Sylvia Crane"):
		var scene: Array = TOWN_SCENES.tesla.duplicate()
		scene[4] = "Tesla disconnects the receiver at the wall. He dates the roll and locks it in his drawer."
		return scene
	match actor:
		"Min Shaw":
			return ["Min lays the night watch log on the sill. A young crew went out after an extra light offshore and missed the morning watch. She shows you the latest bearing. The light moved against the tide.","Help organise a search along the shore.","Give the harbour office the last known bearing.","The search finds the boat with both oars stowed. The crew are still missing. Min asks you to bring the figures back on her next watch. She wants to check the old logs.","The office posts a warning for boats leaving harbour. Min puts a slip in the watch log. Come back on her next watch to compare the bearings."]
		"Bess Snow":
			return ["Mrs Harrow takes the trays. Bess folds away a death notice made out to that very woman before the Palace tournament. A patient tells you Harrow keeps asking about an operation none of the nurses remembers. They want him to stop. Bess unhooks the curtain. “We can take your complaint to the board, or I can find you another bed.” The patient asks you to go with them.","Give Bess the notes to take to the board.","Ask Bess to find the patient a safe bed.","Bess waits while the patient signs their account. She delivers it in a sealed envelope. The board clerk sends word to suspend Harrow’s examinations and the patient keeps the receipt.","Bess finds a nurse the patient knows. You take the locker key and follow them to the new ward. The patient asks you to leave the door open so they can hear the game."]
		"Jean Clare":
			return ["Jean sets three room keys on the hotel counter. The same man handed her all three on different visits. Each time he asked her how long the hotel had been open. She shows you his signatures in the register while he waits upstairs.","Keep his room and leave him the signed entries.","Find him a room away from the circuit.","Jean leaves the signed entries on his pillow. When he comes down he recognises his writing and asks her to keep the room for another week.","Jean finds a landlady willing to take him. She gives him his receipts and keeps the new address out of the hotel register."]
	return TOWN_SCENES[address]

static func town_event_available(game, address: String) -> bool:
	if not active(game) or not TOWN_SCENES.has(address) or not game.Town.host_present(game,address):
		return false
	var host: String = game.Town.host(game,address)
	if game.Social.refuses(game,host) or game.Household.distant(game,host): return false
	var plot := record(game)
	if plot.get("town",{}).has(address): return false
	if game.Town.record(game,address).get("stage",0) < 2 and not (address == "ward" and plot.has("ward_visit")): return false
	if address == "ward" and (game.relationship_value(host) < 6 or plot.get("ward_withdrawn",false)): return false
	if address == "whaling":
		var quest := shed_offer(game)
		return quest.get("stage","") not in ["independent","resolved","withdrawn"] and quest.get("deadline",int(game.apartment().night)+1) > game.apartment().night
	return plot.choices.has("lock-in")

static func ward_patient_objective(game) -> String:
	if not WardCase.record(game).is_empty(): return WardCase.objective(game)
	var nurse: String = game.Town.host(game,"ward")
	if not game.patron_available(nurse):
		return "The ward has no visiting date for %s. The patient’s request is on hold." % nurse
	if game.relationship_value(nurse) < 6 or game.Household.distant(game,nurse):
		return "%s has asked you to leave the patient’s care to the ward." % nurse
	if record(game).get("ward_visit",-1) == game.apartment().night:
		return "The patient wants a night to think. Return to Ward Seven on %s’s next shift to decide what to do about the complaint." % nurse
	if not game.Town.host_present(game,"ward"):
		return game.Town.host_absence(game,"ward") + " Ask about the patient at Ward Seven when the nurse is back."
	return "Speak to %s at Ward Seven about taking the complaint to the board or helping the patient change wards." % nurse

static func settle_town_event(game, address: String, choice: int) -> bool:
	if choice not in [0,1] or not town_event_available(game,address): return false
	if address == "ward":
		var visit: int = record(game).get("ward_visit",-1)
		if visit < 0 or game.apartment().night <= visit: return false
		var case := WardCase.record(game)
		if not case.is_empty() and (WardCase.action(game) != WardCase.REPORT or not case.has("findings")): return false
	if address == "whaling":
		var quest := shed_offer(game)
		if quest.get("stage","") != "accepted" or game.apartment().night < quest.due: return false
		quest.stage = "resolved"
		quest.outcome = "shared_shed" if choice == 0 else "reserve_memorial"
		quest.report = TOWN_SCENES.whaling[choice+3]
	var plot := record(game)
	Knowledge.ensure_earlier_save(game)
	plot.get_or_add("town",{})[address] = choice
	if address == "tesla" and choice == 0:
		plot.receiver_due = int(game.apartment().night) + 1
	if address == "light": plot.widows_light_night = game.apartment().night
	if address == "ward": plot.ward_decision_night = game.apartment().night
	var id: String = Knowledge.TOWN[address]
	var actor: String = game.Town.host(game,address)
	var source := actor if address != "press" else "The three dated drafts at the Press Lodgings"
	Knowledge.receive(game,id,source,"local visit")
	if Knowledge.TOWN_CONTACTS.has(address) and (choice == 0 or address == "tesla"):
		Knowledge.receive(game,id,source,"local record",actor,"firsthand")
		if address != "tesla" or choice == 1:
			Knowledge.queue(game,id,actor,Knowledge.TOWN_CONTACTS[address],"private copy")
	if address in ["whaling","light"]: change_reputation(game,"harbour",1)
	if address in ["wire","tesla","reading","press"]: change_reputation(game,"scholars",1)
	if address not in ["hotel","whaling"]: plot.awareness += 1
	game.change_relationship(game.Town.host(game,address),1)
	return true

static func rested(game) -> void:
	if active(game):
		var plot := record(game)
		Knowledge.ensure_earlier_save(game)
		Knowledge.deliver(game)
		deliver_ash_followup(game)
		plot.stability = mini(6,plot.stability+1)
		LastCarriage.rested(game)
		close_shed_offer(game)
		var home: Dictionary = game.apartment()
		var color: String = game.state.color
		if mara_withholds_backing(game) and game.patron_available("Mara") and not home.mail.has("ninth_mara_boundary_"+color):
			var note := "You can still eat at my place. I won’t put your name on another Palace delivery sheet after what you said about my staff."
			note += " The porter has already entered your membership in his book. That entry stands." if game.admission_book().has("casino") else " If you want to play there, the clerk will take your membership fee when you sit."
			match game.Household.mara_staff_separation(game):
				"home": note = "I put your spare key beside the invitation. "+note
				"dating": note = "I won’t be coming round again. "+note
			home.mail["ninth_mara_boundary_"+color] = ["Mara · The kitchen door",note+" — Mara"]
		if plot.choices.has("carriage") and not home.mail.has("ninth_alice_"+color):
			var alice: String = game.circuit_person("Alice Dyer").status
			if alice == "alive" and not game.playing_as("Alice Dyer"):
				var note := "I’m back on the morning shift. Mum put my work boots by the range to dry. I’d forgotten how stiff they get."
				if Knowledge.learned(game,"dyer/train_photograph","Alice Dyer"):
					note += " "+Knowledge.ALICE_PHOTO_POSTSCRIPT
				home.mail["ninth_alice_"+color] = ["Alice Dyer · Back at the docks",note]
			elif alice == "dead" and game.patron_available("Ruth Dyer"):
				home.mail["ninth_alice_"+color] = ["Ruth Dyer · From the inquest","They brought her shift card back. I can remember two children sitting at my kitchen table. This time I have something they can’t tell me I imagined."]
		if game.patron_available("Len") and game.circuit_person("Len").status == "alive" and not home.mail.has("ninth_len_return_"+color):
			if not game.patron_available("Nell") and not game.playing_as("Nell"):
				home.mail["ninth_len_return_"+color] = ["Len · Off the train","I’m sleeping above the station for now. I drew the house from memory this morning. Took me three goes to get the front door where I wanted it. I’ve kept all three."]
			elif game.playing_as("Nell"):
				home.mail["ninth_len_return_"+color] = ["Len · For Nell","Keep the page I left by your photograph, will you? I know that day was different for you. I want us to keep both versions."]
			else: home.mail["ninth_len_return_"+color] = ["Len · I’m at Nell’s","She showed me a photograph from last year. I remember the day, but I also remember a year when she was gone. We’re writing down what each of us remembers. Please leave both pages in the book."]
		if plot.choices.has("salon") and plot.stability < 5 and not plot.has("dream"):
			plot.dream = true
			var detail := "Every time I tried to read a name the ink ran down the glass."
			if plot.awareness >= 4 and Knowledge.learned(game,"rail/future_paper"):
				detail = "The lettering looked like the dateline on the Night Mail’s newspaper. In the dream I could see the dents each letter had left in the glass."
			if plot.stability < 3:
				detail += " After I woke I held the window catch shut until the kettle boiled."
			home.mail["ninth_dream_"+color] = ["Your notebook · A dream after the Salon","I dreamt that water covered the street outside the Salon again. Our names were written on the inside of the window. "+detail+" The names were only in the dream."]

static func mara_withholds_backing(game) -> bool:
	return active(game) and record(game).choices.get("lock-in","") == "press_mara"

static func choose_ash(game, choice: String) -> bool:
	if not active(game) or not game.apartment().mail.has("ash_candidate") or not game.apartment().read.has("ash_candidate") or record(game).has("ash"): return false
	if choice not in ["initiate","infiltrate","expose","withdraw"]: return false
	var plot := record(game)
	if plot.has("ash_intent") and choice != "withdraw": return false
	if Knowledge.ash_tip(game).get("state","") == "pending": return false
	if choice == "expose" and not Knowledge.ren_accepts_tip(game): return false
	Knowledge.receive(game,"ash/recruitment","Ash correspondence","personal invitation")
	if choice == "expose":
		return Knowledge.queue(game,"ash/recruitment","player","Ren Navarro","confidential tip")
	if choice in ["initiate","infiltrate"]:
		plot.ash_intent = choice
		plot.ash_meeting_from = game.apartment().night+1
	else:
		plot.erase("ash_intent")
		plot.erase("ash_meeting_from")
		plot.ash = "withdraw"
	return true

const ASH_SITE := "jazz"
const ASH_DOOR := "Band’s service door"

static func ash_meeting_booked(game) -> bool:
	return active(game) and record(game).has("ash_intent") and not record(game).has("ash")

static func ash_sponsorship_withdrawn(game) -> bool:
	return bool(game.Household.book(game).get("ash_sponsorship_withdrawn",{}).get(game.state.color,false))

static func ash_meeting_open(game) -> bool:
	return ash_meeting_booked(game) and not ash_sponsorship_withdrawn(game) and game.apartment().night >= record(game).ash_meeting_from and game.public_closure(ASH_SITE).is_empty() and lionel_at_blue_note(game)

static func ash_entrance_known(game) -> bool:
	return ash_meeting_booked(game) and game.venue().id == ASH_SITE and not game.match_in_progress() and not game.state.get("practice",false)

static func ash_at_door(game) -> bool:
	return ash_entrance_known(game) and ash_meeting_open(game)

static func ash_meeting_lead(game) -> String:
	if not ash_meeting_booked(game): return ""
	if ash_sponsorship_withdrawn(game) or not ash_contact_available(game,"Lionel Ash"):
		return "Lionel can’t take you in at present. You can return the unsigned invitation from apartment Post."
	if game.apartment().night < record(game).ash_meeting_from:
		return "Rest at the apartment. From night %d, ask for Lionel at the band’s service door inside the Blue Note on an evening he’s there." % record(game).ash_meeting_from
	if not ash_meeting_open(game):
		return "Return to the Blue Note on an evening when Lionel is available. Meet him at the band’s service door."
	return "Travel to the Blue Note and choose Band’s service door before taking a seat. Lionel will show you in."

static func attend_ash_meeting(game) -> bool:
	if not ash_at_door(game): return false
	var plot := record(game)
	plot.ash = plot.ash_intent
	plot.erase("ash_intent")
	plot.erase("ash_meeting_from")
	plot.ash_attended = game.apartment().night
	Knowledge.receive(game,"ash/gaps","Ash initiates","closed meeting")
	if plot.ash == "infiltrate": Knowledge.receive(game,"ash/applicant_cover","Your place at the closed meeting","copied diagram","player","firsthand")
	plot.awareness += 2
	plot.stability = maxi(0,plot.stability-1)
	return true

const ASH_FOLLOWUPS := {
	"initiate": ["Gideon Ash", "The place at breakfast", "An applicant has failed to come down to breakfast. His sister asks where we sent him. I am enclosing the address of last night's meeting. Will you give it to her? I should rather she heard what he believed from somebody who sat with him. — Gideon",
		["Send her the address", "You marked the kitchen entrance on the plan and sent it to his sister. She knows where his last meeting took place. You kept the other applicants’ names private."],
		["Keep his confidence", "You sent back the address and told Gideon to ask the family what help they wanted. His sister still has no address from you."]],
	"infiltrate": ["Dorian Quill", "A fold through the diagram", "The counting desk keeps last winter’s seating plan. I can compare it with a drawing from this year, if anyone has one. Fold the names underneath. I have no use for them. — Notice signed by Dorian Quill, enclosed with your evening post.",
		["Send the diagram without names", "You covered the names before sending your copy. Dorian returned a tracing of last winter’s seating plan. The same place was left blank in both drawings."],
		["Destroy your copy", "You tore the drawing through every name and soaked the paper. Dorian never saw the seating plan you copied."]],
	"expose": ["Ren Navarro", "A second envelope", "Another applicant came in with his own invitation. Both sheets have the same nick in the capital R. My editor can print the two headings if you let me use yours. Addresses and names stay here. Do you want it in tomorrow's edition? — Ren",
		["Authorise the two headings", "The Gazette printed the two matching headings. Both addresses were cropped out. The story establishes how Ash recruited applicants. Neither letter says what happened to them."],
		["Keep the letters confidential", "You asked Ren to hold the story. The editor has two letters on file and neither applicant’s name appears in print."]],
	"withdraw": ["Gideon Ash", "The unused supper ticket", "We ordered one supper too many before your unsigned note arrived. I enclose the ticket. The kitchen will honour it for anybody. You owe us neither an explanation nor another evening. — Gideon",
		["Send it to the night kitchen", "You put the ticket through the night kitchen hatch. In the morning its numbered stub came back with a grease spot on it. Somebody had supper on Ash’s account."],
		["Return it unused", "You returned the supper ticket whole. Your name has come off the movement’s supper list. No further invitation is due."]]
}

static func ash_followup_key(game) -> String:
	return "ninth_ash_reply_" + str(game.state.color)

static func ash_contact_available(game, contact: String) -> bool:
	return game.patron_available(contact) and game.relationship_value(contact) > 1 and not game.Social.refuses(game,contact) and not game.Household.distant(game,contact)

static func ash_answer_can_reach(game, route: String, index: int) -> bool:
	# Sending the sister a letter, handling the kitchen ticket and destroying a
	# private copy do not require a reply to the original correspondent.
	if route == "withdraw" or (route == "initiate" and index == 0) or (route == "infiltrate" and index == 1): return true
	return ash_contact_available(game,ASH_FOLLOWUPS[route][0])

static func deliver_ash_followup(game) -> void:
	var plot := record(game)
	var route: String = plot.get("ash","")
	var key := ash_followup_key(game)
	if not ASH_FOLLOWUPS.has(route): return
	if plot.has("ash_answer") and not plot.has("ash_answer_delivered"):
		var answer := int(plot.ash_answer)
		if not ash_answer_can_reach(game,route,answer): return
		plot.ash_answer_delivered = true
		game.apartment().read.erase(key)
		if route == "infiltrate" and answer == 0:
			Knowledge.receive(game,"ash/gaps","The diagram copied at Ash’s meeting","redacted copy by post","Dorian Quill","reported","player")
		if route == "expose" and answer == 0:
			game.apartment().mail["ninth_ash_cutting_"+str(game.state.color)] = ["Harbour Gazette · Applicants come forward","Two applicants have supplied invitations printed on the same damaged machine. The Gazette has withheld their addresses. Neither sheet states where the applicants went after supper."]
	if game.apartment().mail.has(key): return
	if route == "expose":
		var dispatch := Knowledge.ash_tip(game)
		if dispatch.get("state","") != "delivered" or game.apartment().night <= dispatch.get("night",0): return
		if not game.apartment().read.has("ninth_tip_"+str(game.state.color)): return
	var scene: Array = ASH_FOLLOWUPS[route]
	if not ash_contact_available(game,scene[0]): return
	game.apartment().mail[key] = [str(scene[0])+" · "+str(scene[1]),scene[2]]

static func answer_ash_followup(game, index: int) -> bool:
	var plot := record(game)
	var route: String = plot.get("ash","")
	if not active(game) or not ASH_FOLLOWUPS.has(route) or not game.apartment().read.has(ash_followup_key(game)) or plot.has("ash_answer") or index not in [0,1]: return false
	if not ash_answer_can_reach(game,route,index): return false
	plot.ash_answer = index
	
	return true

static func ash_result(game) -> String:
	if ash_meeting_booked(game):
		if ash_sponsorship_withdrawn(game): return "Lionel withdrew his offer to take you in when you decided to live separately. You still have the unsigned invitation."
		return "You agreed to meet Lionel by the band’s service door at the Blue Note. The invitation stays unsigned until you go."
	var choice: String = record(game).get("ash","")
	if choice in ["","expose"]:
		var receipt := "ninth_tip_"+str(game.state.color)
		var tip := Knowledge.ash_tip(game)
		match tip.get("state",""):
			"pending": return "You posted Ren a copy of the invitation in a sealed envelope. The next collection is in the morning."
			"undelivered": return "The Gazette returned your envelope unopened."
			"delivered":
				if game.apartment().mail.has(receipt) and not game.apartment().read.has(receipt):
					return "A reply from Ren is waiting in your post."
				return "Ren received your copy. Your name stays out of print. Ren wants a second source before printing a story about the recruitment letters."
		if choice == "expose": return "You meant to pass the invitation to Ren. You have no record that it reached the Gazette."
	return {
		"initiate":"The secretary asks everyone to count the gaps between the names. He puts one name card in his pocket. ‘That one learnt to leave,’ he says. Nobody asks whether the man came home. Lionel gives you their notes as the band finishes its set.",
		"infiltrate":"The secretary covers one name with his hand and asks the applicants to count the gaps left by people they can’t find. He calls each empty place a success. You copy the diagram while the others close their eyes. The register stays unsigned. Dorian can compare your copy with his records.",
		"withdraw":"You return the note without a signature. The secretary leaves the sponsor’s line empty."
	}.get(choice,"")

static func elias_can_take_the_chair(game) -> bool:
	var plot := record(game)
	return chapter_contact_available(game,"Elias Vane","host") and not plot.get("elias_refused",false) and plot.choices.get("casino") != "support_elias"

static func finale_introductions(game) -> Array:
	var plot := record(game)
	var lines := [["The Host","The championship is over. This is the table the patrons used six years ago. You can look at it without sitting down."]]
	if not game.patron_available("The Host"):
		lines = [["","The championship is over. The original table stands beyond the rope with the Host’s invitation beside the empty chair."]]
	# The player can recognise an old signal without knowing who, if anyone, sent it.
	var strained: bool = plot.get("stability",6) < 4
	if plot.get("awareness",0) >= 4 and Knowledge.learned(game,"rail/return_signal"):
		var glimpse := "In the polished edge of the table a green light moves through the railway return signal. You watch the brass until it goes dark. Across the room a steward is trimming a lamp."
		if strained:
			glimpse = "A green reflection moves along the table edge. Your hand gives the railway return signal before you can stop it. You put your hand in your pocket. For a second you can still see it moving on the brass."
		lines.append(["Street",glimpse])
	elif strained:
		lines.append(["Street","You count eight chairs beyond the rope. When you count again you get seven. You keep a finger on the nearest chair back until the grain of the wood comes clear."])
	if elias_can_take_the_chair(game):
		lines.append(["Elias Vane","Father kept a place for me in case you said no. He called that an opportunity. He didn’t say whose life I might wake up in."])
	if plot.choices.get("vault") == "plan_severance" and not interruption_compromised(game):
		match prepared_interruption(game):
			"pearl": lines.append(["Street","Pearl catches your eye from the kitchen door. Three rings will tell the servers to take the spectators out. She keeps her hand off the bell until you give the word."])
			"passage": lines.append(["Street","The kitchen porter has left his trolley beside the service door. When you give the word, he can hold the turn clear while the servers take the stairs."])
			"practice_table": lines.append(["Street","A kitchen worker waits on the chalk mark from Vale’s rehearsal. From there she can see his hand on the wooden clip. She’ll raise hers when the passage is clear."])
			_: lines.append(["Street","Vale checks the staff route marked on your plan. If you decide to go ahead, he’ll wait for word that the stairs are clear."])
	if plot.choices.get("vault") == "plan_revelation":
		match prepared_observation(game):
			"shutter": lines.append(["Street","You leave your folded timing slip in your pocket. The dealer squares the pack and waits. There’s room beside the chair for a clean sheet."])
			"receiver": lines.append(["Street","You rule a line down a clean score sheet, as you did to check the bulletin. This time you can hear the call directly from the table."])
			"atlas": lines.append(["Street","There’s room for two accounts on the sheet you bring to the table. You leave both headings blank until you see what happens."])
	if plot.choices.get("vault") == "plan_restoration":
		match prepared_restoration(game):
			"ruth": lines.append(["Street","As the dealer sets out the last hand, you remember Ruth asking for a second envelope. Which address would you put on it now?"])
			"society_records":
				var remembered := "the two mothers who signed the copies you filed" if bereaved_files_copies(game) else "the two mothers who let June take their accounts to Dorian"
				lines.append(["Street","The dealer straightens the pack. You think of "+remembered+". Both women knew the boy’s birthday."])
			"society_private": lines.append(["Street","The dealer calls for quiet. Some families at the Bereaved refused a reversal. They kept their copies. You can still leave the table as it stands."])
	if plot.get("ash") in ["initiate","infiltrate"]:
		lines.append(["Street","Gideon’s followers wait at the gallery rail. One of them has copied the gaps in the pattern onto a score slip."])
	return lines

static func raid_known(game) -> bool:
	var plot := record(game)
	return plot.has("raid_night") or plot.has("raid_response") or plot.choices.has("speakeasy") or game.state.get("lantern_interrupted",false)

static func choose_raid(game, choice: String) -> bool:
	if not active(game) or not game.lantern_closed() or not game.state.get("lantern_interrupted",false): return false
	var plot := record(game)
	if plot.has("raid_response") or not SCENES.speakeasy.choices.any(func(option): return option[0]==choice): return false
	plot.raid_response = choice
	Knowledge.receive(game,"lantern/raid","Your interrupted match","direct observation","player","firsthand")
	if choice == "follow_raiders":
		Knowledge.receive(game,"lantern/tags","Launch registration checked at the harbour","followed the raiders","player","firsthand")
	plot.stability = maxi(0,plot.stability-1)
	return true

static func raid_report(game) -> String:
	match record(game).get("raid_response",""):
		"protect_informant": return "Hester hides the former employee in the band’s dressing room. The intruders leave without finding him."
		"help_staff": return "You get the staff out through the side door. Pearl keeps hold of the sealed hand until the room can reopen."
		"follow_raiders": return "You stay far enough back to see which launch they take. The harbour register names Captain Silas Key."
		"retreat": return "You get out through the front door. From the street you lose sight of Hester’s contact."
	return ""

static func lantern_staff_account(game,actor: String,public := false) -> String:
	if actor not in ["Pearl Finch","Sylvie Day"]: return ""
	var plot := record(game)
	if not plot.choices.has("speakeasy") and not game.sealed_lantern_deck().is_empty():
		if actor == "Pearl Finch": return "I counted the till myself. If you were dealt in, your cards are in the signed packet till the room reopens."
		return "I was getting people upstairs when they went straight for the cabinet. I saw Pearl seal the hand."
	if actor == "Pearl Finch":
		if not public and plot.get("raid_response","") == "help_staff":
			return "You kept the passage clear to the side door. I checked every name on the rota afterwards. They all answered. I wanted you to hear that from me."
		return "I counted the money twice. It was there to the penny. What I saw of the search is in my report with the scorer."
	if not public and plot.get("raid_response","") == "help_staff":
		return "When you held the side door I put my tray down on the step. It was still there when we opened again. I wish I could say the same for the glasses."
	return "I set the chairs out when we reopened. They’d left the cabinet drawer on the floor. It took two of us to get it back in."

static func outcome(game, site: String, choice: String) -> String:
	if site == "cellar" and game.opening_contact() == "Kit":
		return "Kit compared Len’s fish marks on the old score sheet and pointed you to Ambrose Flint at the Boiler Room." if chapter_actor_available(game,site) else "The Cellar scorer found an old Palace score sheet that marked Ambrose Flint. He was on the Palace boilers when Len went missing."
	if site == "speakeasy" and not chapter_actor_available(game,site):
		return "Pearl’s report describes the search and lists the launch tag found on the floor. You keep the launch number with your own account of the raid."
	if site == "vault" and COUNTING_ROOM_PLANS.has(choice):
		if choice == "plan_restoration": return restoration_agreement(game,chapter_actor_available(game,site))
		var line: String = COUNTING_ROOM_PLANS[choice]["spoken" if chapter_actor_available(game,site) else "archive"]
		if choice == "plan_severance":
			var agreement: String = SEVERANCE_AGREEMENTS.get(prepared_interruption(game),"")
			if not agreement.is_empty(): line += " " + agreement
		if choice == "plan_revelation":
			match prepared_observation(game):
				"shutter": line += " You keep your own slip folded. Sylvia has her reading in the camera case. You can compare them after the hand."
				"receiver": line += " You mark the call sign beside your own record of the broadcast, just as you and Tesla did at his bench. You’ll make the next entry before anyone calls the result."
				"atlas": line += " You mark out two columns as you did for the Society’s conflicting maps. If two people see different things at the last hand, each entry can stand."
		return line
	match choice:
		"keep_entry": return "You copy the inventory entry beside the photograph and keep your place in the public draw. The scorer leaves the sponsor column empty."
		"station_referral": return "You leave the envelope sealed at the Green Rail. The porters’ supper book lists Mara at the Blind Door. She fed the search party after Len disappeared."
		"keep_letter","share_letter":
			var source := "Connie reads it with you. ‘Mara fed us after the search. She’s at the Blind Door.’" if Knowledge.learned(game,"len/letter","Connie Reed") else "The porters’ supper book gives Mara’s address at the Blind Door."
			if game.playing_as("Connie Reed"): source = "You remember Mara keeping a pan of soup on for the men who came back after dawn. She’s still at the Blind Door."
			var custody := "You fold the letter back into its envelope and put it in your pocket." if choice == "keep_letter" else "You post the letter to Nell at the Copper Cellar."
			return "Len writes that he has been away for days. He asks Nell whether Mara came after him. "+source+" "+custody
		"read_maintenance": return "You copy the rota and put the book back on its hook. Connie Reed signed for the platform search. The Green Rail keeps the railway crew’s fixture list."
		"read_score": return "You make a copy for the band. The score gives no account of who first wrote the tune."
		"listen":
			if game.playing_as("Ambrose Flint"): return "You put out the lamp. Two knocks reach you through your hand on the pipe. You wait for the voice you heard last time, then mark the minute on the inspection sheet."
			return "Flint turns out the lamp. For a moment you hear two knocks from a pipe that has no connection to the next room. The voice doesn’t come back. Flint writes down the time both of you heard it."
		"tell_flint":
			if game.playing_as("Ambrose Flint"): return "You shut the valve for the hands upstairs. The gauge on the disconnected line still moves. You put the key in your own pocket and tell the foreman the room stays shut until morning."
			return "Flint shuts the valve for the workers upstairs. The disconnected gauge keeps moving when you put the lamp back. He asks the foreman to keep the boiler hands out until morning."
		"steady_gauge":
			if game.playing_as("Ambrose Flint"): return "You tap the two faces. Your spare drops to zero. The other needle runs past the top of the scale and settles exactly where it was. You lock it away with the inspection sheet. You don’t want the night shift fitting it on a live line."
			return "Flint brings a spare gauge from the rack. You lay both on the same bench and tap each face to free a stuck needle. The spare drops to zero. The needle from the disconnected pipe runs past the top of its scale, stops, then returns to exactly the same mark. Flint puts it in the lock-up. ‘That ought to have broken the spring.’"
		"protect_informant":
			if game.playing_as("Hester Bloom"): return "You see the kitchen worker through the dressing room door. Pearl brings you the dropped bag. You put its launch tag between two pages of your order book and leave the man’s name out."
			return "Hester tells you the kitchen worker made it out through the band’s dressing room. She keeps the launch tag behind the counter and asks you to leave his name out of it."
		"help_staff":
			if game.playing_as("Hester Bloom"): return "Pearl checks the last name on the rota. You have everybody. The tag you took off the dropped bag gives Captain Silas Key’s launch number."
			return "Pearl reads the staff rota by the side door. Everybody you led out answers to their name. Hester has the bag and can tell you whose launch tag is tied to it."
		"follow_raiders":
			if game.playing_as("Hester Bloom"): return "At the quay you write down the launch number on the back of an order slip. Back at the bar you compare it with the tag from the bag. The number is Silas Key’s. You didn’t see who was giving orders."
			return "You give Hester the launch number you saw at the quay. It matches her tag. There’s still nothing to say who gave the order to raid the room."
		"retreat":
			if game.playing_as("Hester Bloom"): return "You go back once the lane is empty. The kitchen worker’s coat is still hanging in the dressing room. Pearl has the bag the raiders dropped. You record the launch number and leave the line for the worker’s name blank."
			return "Hester checked the dressing room after you left. The kitchen worker’s coat was on the hook. No one can tell her whether he got out."
		"june_refused": return "June let you copy the band’s score. She kept her own account of Len to herself."
		"mark_score": return "You marked the four bars you played at the Palace. The part on the stand credits three different composers."
		"ask_june": return "June folds the last tune into her coat. ‘Tell Enid I’m coming. She can mind the first door if I take the other.’"
		"hear_ash": return "Lionel asks you to hum the last four bars. ‘Gideon’s been asking which of us still hears it after we put the instruments away. I’ll tell him what I heard. What you heard is yours to tell.’" if lionel_at_blue_note(game) else SCENES.jazz.lead
		"leave_june": return "June writes Len’s name on the back of a band card. ‘If I go back, I’ll ask the porter myself. I haven’t decided yet.’"
		"keep_distance": return "You move the nearest tables away from the windows. When the glass is clear again, one of the neighbours asks for a list of the people they still can’t find."
		"palace_support": return "Marcel writes your name on the gallery list. ‘This pays for a place to watch. What you do when they ask you downstairs is still your business.’"
		"share_sky":
			if game.playing_as("Sylvia Crane"): return "You write the clock on both sleeves and send Dorian copies without your star counts. He can send you his tally before he sees yours. You keep the negatives flat in their original box."
			if game.playing_as("Dorian Quill"): return "Sylvia writes the clock on both sleeves. She’ll send you a pair of prints without her star counts. You ask for the exposure notes on a separate sheet so you can open the sleeves first."
			return "Sylvia writes the clock she used on both sleeves. She gives the copies to the courier and keeps the negatives. ‘Let Dorian count them before you tell him what I got.’"
		"file_sky": return "You copy the exposure times from the labelled sleeves. Both give the same minute and the same position. The stars differ. There’s no calculation attached to explain why."
		"refuse_sky":
			if game.playing_as("Sylvia Crane"): return "You seal the negatives and strike the championship off the sheet you gave Edmund. You keep the time in your own book. With or without the Palace, you still intend to see what the sky does."
			return "Sylvia puts the original prints back in their sleeves. ‘I can take another reading myself. I wanted somebody else to write down the time in case mine comes back wrong.’"
		"study_sky":
			if game.playing_as("Sylvia Crane"): return "You mark where the plate’s pattern lines up with your star positions. It gives the same date you gave Edmund. It still doesn’t tell you why the two shutters opened on different skies."
			return "Sylvia points to the two star patterns. ‘I think we’re seeing two skies from the same site. We can follow the coming pattern on the plates. That won’t tell us which sky we started under.’"
		"read_kitchen_record": return "The invitation gives June’s address at the Blue Note in Bellwether. You leave the staff rota with the scorer so nobody has to answer for giving it to you."
		"compare_train":
			if not game.patron_available("June"): return "You keep your account of the Night Mail with June’s score."
			if game.circuit_person("Len").status == "alive": return "June asks you to let Len come to her when he’s ready. She puts the spare sheet music away."
			return "June marks the carriage you reached. She leaves room for a second account if Len comes back."
		"save_alice": return "Alice reaches the open door. The train takes Len beyond the platform. He is still missing. After she catches her breath, Alice asks if you remember the relief boats. She’ll be at the Night Mail rail if you want to hear what happened on hers."
		"save_len": return "Len steps onto the platform. The crew finds Alice’s coat and her body when the carriage becomes accessible again. Len still has the sheet with the fish on it. He says he’ll bring it the next time he stops at the Blind Door."
		"save_both":
			var means := {
				"june":"June gets her boot against the outer door. Len follows her voice while you bring Alice out.",
				"railway":"You give the return signal. The crew holds the connection until both passengers reach the platform.",
				"inspector":"You wedge the latch through the inspection hatch. Alice steps out first. She keeps her boot against the wedge until you come back with Len.",
				"enid":"Enid takes the second latch herself. Alice holds it for Len after getting through.",
				"timing":"You wait for the signal to sound again. Alice gets through as the step returns to the platform. Len follows her."
			}
			return str(means.get(record(game).get("train_support",""),"You get Alice and Len onto the platform together.")) + " Alice smooths the photograph against her sleeve. ‘I’ll ask Mum if she knows the boy.’ Len asks why the harbour looks older. He says he’ll bring his score sheet the next time he stops at the Blind Door."
		"leave_train": return "You step off. The carriage disappears with Alice and Len aboard. Both are missing."
		"support_alice": return "Alice gives you the time on her dock slip. It puts her at work during the exhibition you saw her play. She asks you to keep both accounts."
		"hear_elias": return "Elias asks the scorer for the earlier card. His own signature is there, but the opponent’s name is different from the one he just told you."
		"protect_staff":
			if game.playing_as("Mara"):
				return "You write that you followed Len down the Palace service passage and found stairs you had never climbed. You leave the cooks’ names off the account. June kept looking long after you came back to work. You put her Bellwether address inside the invitation."
			return "Mara tells you nine guests played at the Palace. She followed Len down a passage that should have led to her kitchen and found a staircase inside another building. Somebody behind the wall was calling the guests by names she didn’t recognise. She ran. June kept looking after the flood. Mara puts June’s Bellwether address inside the empty-chair invitation."
		"press_mara":
			var reply := "Mara says she saw Len go through the service passage while nine guests played at the Palace. She gives you June’s Bellwether address. Her staff won’t discuss the tournament with you again."
			match game.Household.mara_staff_separation(game):
				"home": reply += " Mara takes your spare key off her ring and sets it beside the invitation. ‘I’ll send for my things.’"
				"dating": reply += " ‘There’ll be no more suppers at the little table. I won’t be coming round again.’"
			return reply
		"use_letter":
			if game.playing_as("Connie Reed"): return "Mara gives you June’s address. You copy what Len wrote and seal it in an envelope for Bellwether. You know the clerk on the late post and take it to her yourself. The original stays in your pocket."
			if game.playing_as("Mara"):
				return "You copy Len’s letter, seal it for June and write the Bellwether address on the envelope. A supper porter takes it back to Connie to send on. Len’s original goes back in your pocket."
			var account := "You tell Mara what Len asked. ‘Yes, I followed him. Got halfway down the stairs before I realised I couldn’t hear the kitchen any more.’ "
			if record(game).get("knowledge_questions",{}).has(site):
				account = "Mara wipes her hands. ‘If you want someone who went looking after I turned back, try June.’ "
			return account+"Mara writes June’s Bellwether address on your invitation. You copy the letter and seal the copy for June. A supper porter takes it back to Connie to send on. You keep Len’s original."
		"defend_dyers": return dyer_exhibition_account(game)
		"support_elias": return "Elias turns down the family berth. He tells you privately that he remembers working a shift alongside men whose wages his father used to sign."
		"stand_with_june":
			if game.playing_as("June"):
				return "You write the room number on the hotel label again. You keep a space for what Len remembers and go out to help the florist count who’s missing."
			if game.circuit_person("Len").status == "alive":
				return "You write the two places on the back of the hotel label. Len remembers the peg at home. June remembers the hotel. She puts the label away and you go outside together to look for the florist’s boys."
			return "June keeps the scarf to show Len if he returns. She helps the neighbours check who is missing after the street clears."
		"stand_with_nell":
			if LastCarriage.book(game).get("stage","") == "resolved": return LastCarriage.book(game).report
			if record(game).get("second_rescue",false): return "June and Nell went with you to the station and brought Len home."
			if not LastCarriage.book(game).is_empty():
				var answer := "‘I’ll ask the station myself. I want the guard’s time, not the one in the timetable.’"
				if Knowledge.learned(game,"len/letter","Nell"):
					answer = "‘In that letter you sent, Len thought he’d only been gone days. If we get back there, let me speak to him first.’"
				elif game.relationship_value("Nell") < 4:
					answer = "‘I’ll take the times down myself, thanks. I want to hear them from the guard.’"
				var lead := "June shows Nell the old band call with the Night Mail’s late stop on the back." if chapter_actor_available(game,"salon") and june_willing(game) else "Nell remembers June’s band playing late trains. She’ll ask her to look for the old band call."
				return "Nell runs a finger over the snag in the scarf. ‘That was the nail by our back door. I wore it to work.’ "+lead+" "+answer+" Nell promises to write when she knows which night the train is due."
			if not game.patron_available("Len"):
				return "You write down the carriage and the platform you reached. The note stays with the people still looking for Len."
			if game.circuit_person("Alice Dyer").status == "dead":
				var reply := "‘That nail by our back door caught the wool every time I hung it up.’ Nell turns the snag towards you."
				if Knowledge.learned(game,"len/letter","Nell"):
					reply += " ‘I put the letter you sent on the mantel. His letters always went under the clock. I wanted him to know I’d kept this one.’"
				return reply+" You tell her what the crew found when they went back for Alice. Nell puts the kettle on. ‘Ruth’s got people in the house tonight. I’ll take a pot round. The hotel can wait.’"
			if not game.at_night_post("Len","salon"):
				return "You pass Len’s note across the table. Nell reads it twice. ‘That peg was loose before he ever bought the scarf. Funny he should remember the peg.’"+(" She folds his note inside the letter you sent." if Knowledge.learned(game,"len/letter","Nell") else " She folds his note back inside the scarf.")
			if Knowledge.learned(game,"len/letter","Nell"):
				return "Nell brings out the letter you sent. ‘You remembered to ask after Mara,’ she tells Len. ‘That peg still works loose.’ ‘Give it a tap with the heel of your shoe,’ Len says. Nell laughs. ‘Where do you think you learnt that trick?’ She puts the letter away."
			return "Nell asks Len to draw the hall as he remembers it. He marks the peg and the door that stuck in wet weather. When she puts the hotel label beside his drawing, he leaves the pencil on the table."
	return SCENES[site].lead

static func final_options(game) -> Array[String]:
	var choices: Array[String] = ["ascension","escape"]
	var plot := record(game)
	if plot.choices.get("casino") in ["palace_support","support_elias"] or plot.societies.has("1") or plot.choices.get("vault") == "plan_palace":
		choices.append("complicity")
	for ending in ["severance","restoration","revelation"]:
		if ending == "severance" and interruption_compromised(game): continue
		if plot.choices.get("vault") == "plan_"+ending:
			choices.append(ending)
	return choices

static func publication_contact(game) -> bool:
	return chapter_contact_available(game,"Ren Navarro","host") and not game.Household.distant(game,"Ren Navarro")

static func publication_declined(game) -> bool:
	return chapter_contact_available(game,"Ren Navarro","host",true) and (game.Social.refuses(game,"Ren Navarro") or game.Household.distant(game,"Ren Navarro"))

static func publish_available(game) -> bool:
	var plot := record(game)
	var ren_player: bool = game.playing_as("Ren Navarro")
	return (ren_player or publication_contact(game)) and Knowledge.learned(game,"palace/experiment") and (plot.choices.get("casino") == "defend_dyers" or plot.societies.has("3") or (not ren_player and game.relationship_value("Ren Navarro") >= 7))

static func research_available(game) -> bool:
	return publish_available(game) and Knowledge.learned(game,"palace/plates") and (Knowledge.learned(game,"palace/histories") or Knowledge.learned(game,"palace/sky_pair"))

static func publish(game, choice: String) -> bool:
	if not pending(game) or game.state.level != game.LEVELS or game.state.has("victory_reward") or record(game).has("publication"): return false
	if choice not in ["none","human","research"] or (choice != "none" and not publish_available(game)): return false
	if choice == "research" and not research_available(game): return false
	record(game).publication = choice
	if choice != "none":
		if not game.playing_as("Ren Navarro"):
			var evidence := Knowledge.sources(game,"palace/experiment")
			Knowledge.receive(game,"palace/experiment",evidence[0].source,"authorised interview","Ren Navarro","reported","player")
		Knowledge.receive(game,"publication/"+choice,"Ren Navarro","signed editorial instruction" if game.playing_as("Ren Navarro") else "publication agreement")
	if choice == "research": Knowledge.share_published_research(game,game.apartment().night)
	return true

static func finish(game, ending: String) -> bool:
	if not pending(game) or game.state.level != game.LEVELS or game.state.has("victory_reward") or ending not in final_options(game): return false
	var plot := record(game)
	if not plot.has("publication"): return false
	plot.ending = ending
	var memory := preload("res://scripts/origin_work.gd").ending_memory(game)
	if not memory.is_empty(): plot.origin_memory = memory
	if ending == "complicity":
		plot.replacement = "Elias Vane" if elias_can_take_the_chair(game) else "the Palace reserve"
	if ending == "escape":
		var resident: String = game.Household.resident(game)
		if resident in ["Alice Dyer","Nell"] and game.circuit_person(resident).status == "alive":
			plot.departed_with = resident
	if ending == "severance" and plot.get("town",{}).has("ward"):
		game.circuit_person("Harrow’s wife").status = "erased"
	game.progress(game.state.color).get_or_add("ninth_endings",{})[ending] = true
	var home: Dictionary = game.apartment()
	var report: String = ENDINGS[ending][2]
	var personal := recorded_aftermath(game,ending)
	if not personal.is_empty(): report += "\n\n"+personal
	if not memory.is_empty(): report += "\n\n"+memory
	home.mail["ninth_ending_"+game.state.color] = [TITLE+" · "+ENDINGS[ending][0],report]
	home.last_ninth_ending = ending
	return true

static func origin_profile(id: String, entry: Dictionary) -> String:
	var beginnings := {
		"returning":"You used to mark the dock shifts. You’ve returned to Cloverleaf with enough for a few nights and want work you can keep.",
		"traveller":"You worked the railway parcel run until a mistake cost you your place. You hope to start again in a town where nobody knows the old story.",
		"searching":"A relative’s last letter was posted in Cloverleaf. You can pay for a room with your winnings while you find out who saw them.",
		"pianist":"You used to play with your sister. Since her death, a paid job at a piano has been harder to face than a card table.",
		"printer":"A story you worked on cost you your place in the press room. The league may give you a way to earn a living while you try to get back to print.",
		"nurse":"You lost a patient on your shift. You have come to Cloverleaf to make a living while you decide whether to go back to nursing.",
		"diver":"You saw something on a salvage dive that has kept you on shore since. You want steady work and an explanation you can believe.",
		"tailor":"You have spent years altering other people’s clothes. You came to earn enough to put your own name above a shop door.",
		"actuary":"You spent a career calculating what someone could afford to lose, then lost your own savings. You came to Cloverleaf to start over.",
		"bookie":"You used to live on what you made at the racecourse. The circuit offers a chance to earn from a game you can still trust yourself to play.",
		"archivist":"You took a photograph in Cloverleaf that shows something you don’t remember seeing. You have come back with a copy and need a way to pay your keep.",
		"fitter":"An accident killed the men you worked beside. You have left that job and come to Cloverleaf to find something you can do under your own name.",
	}
	return str(entry.job) + ".

" + beginnings.get(id,MOTIVES.get(id,"Make a living playing Cassino."))

static func temptation(game) -> String:
	if not game.persona_id().is_empty():
		match game.persona_id():
			"nell": return "your brother back with the years he lost"
			"mara": return "a safe kitchen and every person you fed there"
			"june": return "one life with Len that you can both remember"
			"the_host": return "an answer about the first empty chair"
		return "a life in which you never had to leave the people you love"
	return TEMPTATIONS.get(game.backstories.journal(game.profile).origin,"the security to play anywhere, without a sponsor")

static func summary(game, fixture_named := false) -> String:
	var plot := record(game)
	if plot.has("ending"): return ENDINGS[plot.ending][0]+". "+ENDINGS[plot.ending][2]
	var choices: Dictionary = plot.choices
	var route: Dictionary = game.itinerary()
	var next_level: int = mini(game.LEVELS,int(route.level)+int(step_resolved(game,route)))
	var next_site: String = game.venue_on_route(next_level,route).id
	if SCENES.has(next_site) and not choices.has(next_site) and game.playing_as(chapter_actor(game,next_site)):
		match next_site:
			"cellar": return "Play the Copper Cellar fixture. After the count, check Len’s marks against the exhibition score."
			"boiler": return "Play the Boiler Room fixture, then take a lamp to the disconnected pipe you inspected after the flood."
			"billiards": return "Play the Green Rail fixture. After the count, go back to the platform where the closed line ends."
			"lock-in": return "Play the Blind Door fixture. After the count, decide what you can put on record about your shift at the Palace."
			"speakeasy":
				if plot.has("raid_response"): return "After the Paper Lantern fixture, examine the launch tag in the bag the raiders dropped."
				return "Play the Paper Lantern fixture. The old expedition papers are in the room behind your florist’s door."
			"jazz": return "Play the Blue Note fixture. Compare the band’s score with the bars you played at the Palace."
			"carriage": return "Play the Night Mail fixture. After the count, check the doors from the inspection hatch." + (" June offered to hold the outside door." if choices.get("jazz") == "ask_june" else "")
			"salon": return passenger_account(game)+" Play the Velvet Salon fixture. Take Len’s red scarf with you."
			"casino": return "Play the Glass Palace fixture, then compare your niece’s photograph with the shipyard inventory at your exhibition."
			"penthouse": return observatory_lead(game)
			"vault":
				if dorian_has_prints(game): return "Sylvia’s prints reached you. Play the Counting Room fixture, then count the stars before opening her note."
				return "Play the Counting Room fixture. Compare the Meridian log with the three histories you keep there."
	# The shuffled fixtures still form one itinerary. A lead from an earlier
	# observation must not send the player past the next fixture.
	match next_site:
		"cellar":
			if choices.has("boiler") or choices.has("billiards"):
				var contact: String = game.opening_contact()
				return "Play the Copper Cellar fixture. Take what you learned about the search to %s." % contact if chapter_actor_willing(game,contact) else "Play the Copper Cellar fixture. After the count, read the notes on Len’s score sheet."
		"billiards":
			if not choices.has("boiler"):
				return "Play at the Green Rail. Connie Reed worked the line when the search for Len began."
		"boiler":
			if choices.has("billiards"):
				return "Continue to the Boiler Room. Ask Flint about his shift on the night Len vanished." if chapter_actor_willing(game,"Ambrose Flint") else "Continue to the Boiler Room. Stay after the count to check the maintenance book."
			if not choices.has("cellar"):
				return "Play the Boiler Room fixture. Speak to Flint after the count and ask what the engineers remember of the flood." if chapter_actor_willing(game,"Ambrose Flint") else "Play the Boiler Room fixture and check the engineers’ maintenance book after the count."
		"speakeasy":
			if choices.has("lock-in") and not choices.has("speakeasy"):
				var following_site: String = game.venue_on_route(next_level+1,route).id
				var lead := "Stay for the count and speak to Hester Bloom." if chapter_actor_willing(game,"Hester Bloom") else "Stay for the count and check the report on the venue floor."
				if following_site == "jazz" and june_willing(game): lead += " Keep June’s address for the Blue Note fixture."
				return lead if fixture_named else "Take your next public seat at the Paper Lantern. " + lead
		"carriage":
			if not choices.has("jazz") and choices.has("lock-in"):
				return "Take the Night Mail fixture. After the last deal, ask Enid Rusk which carriages are still open." if chapter_actor_willing(game,"Enid Rusk") else "Take the Night Mail fixture. After the last deal, look for the last accessible carriage."
		"jazz":
			if choices.has("carriage"):
				var lead := "Take the Blue Note fixture and speak to June about the crossing." if june_willing(game) else "Take the Blue Note fixture. After the count, read the disputed score at the bandstand."
				return passenger_account(game) + " " + lead
		"casino":
			if not choices.has("casino") and (choices.has("penthouse") or choices.has("vault")):
				return "Take the next fixture at the Glass Palace. Stay after the count to see Finch’s exhibition."
		"penthouse":
			if not choices.has("penthouse") and not choices.has("casino") and choices.has("salon"):
				return observatory_lead(game)
		"vault":
			if not choices.has("vault") and (choices.has("casino") or choices.has("salon")) and not choices.has("penthouse"):
				return "Play the Counting Room fixture. After the count, ask Dorian what the archive records about the first Palace tournament." if chapter_actor_willing(game,"Dorian Quill") else "Play the Counting Room fixture, then compare the expedition log with the three histories."
	if choices.has("vault"):
		if not choices.has("penthouse"):
			return "Three histories in the Counting Room give the same date. " + observatory_lead(game)
		return "The offer of the ninth seat comes after the championship match in the Host’s Room. You can still revisit your preparations before you answer."
	if choices.has("penthouse"):
		if choices.penthouse == "file_sky" or Knowledge.sources(game,"palace/sky_pair").any(func(row): return row.channel == "tournament archive"):
			return "You copied the labels from the two Observatory prints. Play the Counting Room fixture and compare the records kept there."
		if dorian_has_prints(game) and chapter_actor_willing(game,"Dorian Quill"):
			return "Dorian has received Sylvia’s prints. Speak to Dorian in the Counting Room after the fixture to compare his count with hers."
		if chapter_actor_willing(game,"Dorian Quill"):
			return "The sky is about to repeat the pattern on the plates. Speak to Dorian in the Counting Room about what happened the first time, and what you can do at the final table."
		return "The sky is about to repeat the pattern on the plates. In the Counting Room, compare the expedition log with the three histories to see what happened the first time."
	if choices.has("casino"):
		return "The Palace exhibition paired a launch photograph with a yard book that says the vessel was never built. " + observatory_lead(game)
	if choices.has("salon") or game.state.level >= 9:
		return "Play the Glass Palace fixture. The shipyard photographs are on display between deals. Stay for the exhibition after the final count."
	if choices.has("carriage"):
		var account := passenger_account(game)+" "
		if game.playing_as("June"): return account+"Play the Velvet Salon fixture. Take Len’s red scarf with you."
		if not june_willing(game):
			return account+"Continue to the Velvet Salon. Your name is on the public draw. Stay for the count."
		if game.circuit_person("Len").status == "alive":
			return account+"Continue to the Velvet Salon, where June can compare what she remembers with the accounts you brought back."
		return account+"Play the Velvet Salon fixture. June has kept something of Len’s that she wants to show you."
	if choices.has("jazz"):
		if game.playing_as("June"): return "Play the Night Mail fixture. After the count you can go down the train to look for Len."
		var can_ask_enid: bool = LastCarriage.contact(game,"Enid Rusk") and not game.Household.distant(game,"Enid Rusk")
		match plot.get("enid_message",""):
			"promise": return "You passed June’s message to Enid. Play the Night Mail fixture. Enid will keep the outside step clear for June after the count if she makes it to the train."
			"score": return "Enid looked at the Blue Note score and couldn’t place the tune. Your next game is the Night Mail fixture."
		if choices.jazz == "ask_june":
			if can_ask_enid and june_willing(game):
				return "June offered to hold a door on the Night Mail. Bring her message to Enid Rusk between deals, then play the Night Mail fixture."
			return "June offered to hold a door when you spoke at the Blue Note. Qualify at the Night Mail and check who can help at the carriage."
		if choices.jazz == "june_refused": return "June kept Len’s business private. Play the Night Mail fixture. You can show Enid the copy of the score you took from the bandstand." if can_ask_enid else "You copied the band’s score. Play the Night Mail fixture and go down the train after the count."
		if choices.jazz == "read_score":
			return "You copied the band’s disputed score. The next public fixture is at the Night Mail. You can show it to Enid Rusk between deals if you want her opinion." if can_ask_enid else "You copied the band’s disputed score. The next public fixture is at the Night Mail."
		if choices.jazz == "leave_june": return "June told you she searched the Night Mail for Len. You left her to decide whether to go back. Your next public fixture is on the train."
		if not can_ask_enid: return "June searched the Night Mail for Len. Qualify there to reach the far carriage."
		return "Qualify at the Night Mail. June has been looking for Len there. Talk to Enid Rusk about reaching the far carriage."
	if choices.has("lock-in"):
		return Knowledge.blue_note_lead(game)
	if choices.has("billiards") and not choices.has("lock-in"):
		return Knowledge.blind_door_lead(game)
	if choices.has("boiler") and not choices.has("billiards"):
		if not chapter_actor_willing(game,"Connie Reed"): return "Qualify for the Green Rail. The railway’s closed-line report records the platform search."
		return "Qualify for the Green Rail and speak to Connie Reed, who searched the closed railway line after the flood."
	if choices.has("cellar"):
		if game.opening_contact() == "Kit":
			return "Len marked Ambrose Flint’s name on the score sheet. Qualify for the Boiler Room and %s." % ("ask Flint what he saw" if chapter_actor_willing(game,"Ambrose Flint") else "check the maintenance book")
		if not chapter_actor_willing(game,"Ambrose Flint"): return "Nell found Flint’s name on Len’s score sheet. Qualify for the Boiler Room and check the maintenance book he kept there."
		return "Keep playing the public circuit. Nell recognised Flint’s name on Len’s score sheet. Ask him what he saw at the Boiler Room."
	if game.venue().id == "cellar" and (game.state.result == "lost" or game.state.get("title_notice",false)):
		return "The Cellar title earns you a place at the Boiler Room."
	if choices.is_empty() and next_site != "cellar":
		var fixture := "Play your first fixture at %s." % game.venue_on_route(next_level,route).name
		if game.opening_contact() == "Kit" and not Knowledge.learned(game,"len/repair_docket"): return fixture
		return fixture + " The public circuit leads to the Blind Door. Mara was working at the Palace the night Len disappeared."
	if game.opening_contact() == "Kit":
		if Knowledge.learned(game,"len/repair_docket"):
			return "Play your Copper Cellar fixture. After the title, compare Len’s marks on the old score sheet with Kit’s slip."
		return "Start at the Copper Cellar. Win the qualifier and play Beatrice Pike for the house title."
	return "Earn a place in Cloverleaf’s Cassino circuit. Nell is trying to find her brother Len. Speak to her at the Copper Cellar." if game.venue().id != "cellar" else "Earn a place in Cloverleaf’s Cassino circuit. Nell wants your help finding her brother Len. Start at the Copper Cellar."

static func observatory_lead(game) -> String:
	if game.playing_as("Sylvia Crane"): return "Play the Observatory fixture, then compare your prints with the engraved plate. Both exposures bear the same time."
	if chapter_actor_willing(game,"Sylvia Crane"):
		if Knowledge.learned(game,"town/future_signal"):
			var comparison := sylvia_comparison(game)
			if comparison == "reported" and sylvia_has_copy(game) and not record(game).get("sky_floor",{}).has("arrival"):
				return "Tesla’s copy has reached Sylvia. At the Observatory, ask her how his time compares with the one you remembered."
			if not comparison.is_empty():
				return "Finish the public Observatory fixture and stay for Sylvia’s photographs after the count."
			if sylvia_has_copy(game):
				return "Play the public Observatory fixture. Ask Sylvia how Tesla’s reading compares with her exposure times."
			if record(game).get("town",{}).get("tesla",-1) == 0:
				return "At the Observatory, show Sylvia the receiver roll or tell her what you remember. Stay for the photographs after the fixture."
			return "At the Observatory, tell Sylvia what you remember of Tesla’s reading. Stay for the photographs after the fixture."
		return "Play the public Observatory fixture. Sylvia Crane keeps the championship calendar upstairs. Ask her why the patrons chose this week."
	return "At the Observatory, compare the dates on the photographic sleeves with the championship date."

static func persona_account(game, site: String, copy: String) -> String:
	var player: String = game.persona_id()
	if player == "nell" and site == "cellar":
		return "You know the fish marks on the sheet are Len’s. Alice says she spent the exhibition at the docks, although you saw her play. Elias remembers a different opponent. Len drew a fish by the same part of the exhibition score. Another fish marks Ambrose Flint’s name. He kept the Palace boilers going the night Len vanished."
	if player == "mara" and site == "lock-in":
		return "You remember the Palace stairs going down into a building you had never seen. You walked back to the kitchen without Len. June kept looking for him after the flood. You can let your staff help you find her at Bellwether, or face the people at the Palace yourself."
	if player == "june" and site == "jazz":
		return "You heard the tune at the Palace when you played in their experiment. The boy you wanted to help got better. A stranger showed you photos and said she had raised him. You have already looked for Len on the Night Mail. Enid may be able to hold an open carriage."
	if player == "june" and site == "salon":
		return "You remember Len giving you this scarf on holiday. Nell says he bought it for her and never took the trip. From the Salon window you see water rise to the tops of the doors. When the street dries, not everyone is still in it."
	match site:
		"boiler":
			if player == "ambrose_flint": return "You disconnected this pipe after the flood. You can still feel it warm through the sleeve of your work coat. Last week it called Nell’s name. You saw Len leave by the Palace service door that night. Connie Reed took the search down to the line while you stayed with the engineers."
		"billiards":
			if player == "connie_reed": return "You worked this platform when the crew went looking for Len. The train carried on past the demolished shed with Len at the window. Tonight an envelope came through that same window and landed against your boot. It’s for Nell at the Copper Cellar. You keep your hand under the flap while you decide what to do with it."
		"speakeasy":
			if player == "hester_bloom": return "The raiders went straight past the till and into the room where you keep the old expedition papers. One dropped a bag after he saw the man you thought died in the flood. Pearl holds the torn cord while you read its harbour launch tag. Silas Key signed this boat out. The tag gives no other name."
		"carriage":
			if player == "enid_rusk": return "You checked every door from the brake van to the guard’s compartment. You passed the same boy twice. Tomorrow’s paper says the harbour flooded. Alice is beyond the coupling with a photograph of herself and a child she doesn’t remember. Len is one carriage further down. You can see both of them from the step."
		"casino":
			if player == "marcel_finch": return "You straighten the frame. Your niece is leaning over the rail with her father. She remembers him holding her hat while they sailed home. You remember settling his funeral bill. In the yard book beside the print there’s a line through the order for that launch. You leave both pages where the visitors can see them."
		"penthouse":
			if player == "sylvia_crane": return "You opened both shutters together. The roof is sharp in both prints. Three stars show above it in one, a single star in the other. You check your exposure marks before placing the engraved plate beside your calculations. The match night you gave Edmund is still the only date that fits."
		"vault":
			if player == "dorian_quill":
				var account := "You bring the Meridian log down yourself. The captain drew the engravings before he died. Edmund called nine people to the Palace to see whether the marks could make a possible event happen. The harbour flooded. Len vanished. You’ve read three histories of that day, and never found a public record of the ninth player. Vale and Silas want the new experiment stopped. Sylvia still fears what an interruption would do."
				if dorian_has_prints(game): account += " Sylvia sent you both prints. You count the stars before opening her separate note. The counts differ, even though the exposures give the same minute."
				return account
	return copy

static func recorded_aftermath(game, ending: String) -> String:
	var plot := record(game)
	match ending:
		"revelation":
			match prepared_observation(game):
				"shutter": return "Your thumb finds the slip you wrote beside Sylvia’s shutter. You recognise your own pencilled figures even while you remember writing three different times."
				"atlas": return "You remember the two atlas pages under the Society’s reading lamp. Now you can feel the paving stones of both streets through the soles of your shoes."
				"receiver": return "Eight to three. You hear the wireless announcer and the scrape of Tesla’s pencil at once. You remember comparing the two scores at his bench."
		"restoration":
			match prepared_restoration(game):
				"society_records": return "By the tram stop a woman is measuring her boy against a doorpost. There are five pencil marks already. You remember a mother at a different door, standing on tiptoe to reach the top mark."
				"society_private": return "The room where the Bereaved kept the families’ copies is a lending library. The woman at the desk lends you a pencil to fill in your name. You know her handwriting. She asks how to spell yours."
				"ruth": return "At the laundry window you see the envelopes Ruth promised to keep apart. A boy has drawn a house on each. She turns them over and writes a customer’s change on the back."
		"severance":
			return SEVERANCE_AFTERMATH.get(prepared_interruption(game),"")
		"complicity":
			return "The championship programme lists %s beneath the patrons’ names." % plot.get("replacement","the Palace reserve")
		"escape":
			if plot.has("departed_with"): return "You kept the two tickets to the junction. %s has the timetable for the next train." % plot.departed_with
	return ""

const PARTNER_ENDINGS := {
	"Bess Snow": {
		"ascension":["Bess Snow","They wanted a photograph of me for the cutting room. I told them my sister could take it. They asked when she learnt. I said she learnt the same day I did. We used to take turns holding the lens cap.","","apartment"],
		"complicity":["Bess Snow","Put those papers in your drawer. My sister will be here in a minute. We promised each other one photograph we could keep without showing anybody.","","apartment"],
		"severance":["Bess Snow","The shop offered me mornings. I went in to see the cutting table. They’ve put a chair there. The last woman who asked for one took it with her when she left.","","apartment"],
		"restoration":["Street","Bess and her sister stand under the baker’s lamp in the same good coat, one arm each through the sleeves. The baker holds the camera so steadily that you can wait until they’ve both stopped laughing.","","tram_street"],
		"escape":["Bess Snow","I put the tea in the side pocket. Tell me when the water’s boiling and I’ll come out. I’ve a whole journey before anybody needs me to carry a tray.","","journeys/carriage"],
		"revelation":["Street","Bess brings the paper round the back of the bakery. Her sister is reading it on the bench. Bess slides an old apron under her so she won’t have to get up for the damp.","","tram_street"],
	},
	"Otto Reed": {
		"ascension":["Otto Reed","The lads want me to play a run I learnt this morning. I can do it now with my left hand. I miss a note where I usually miss one. I keep putting that note back.","","jazz"],
		"complicity":["Otto Reed","The committee sent me an envelope for a set I didn’t play. I’ve locked it under the bar till they ask. Put the record on. I’d like to hear the names before you turn it over.","","apartment"],
		"severance":["Otto Reed","The young fellow played all four numbers with his eyes on the floor. I left the glasses where they were and paid him at the piano. That’s where I used to want them to find me.","","jazz"],
		"restoration":["Street","The shopkeeper is scraping Otto’s name off the last of the sleeves. Otto asks for a clean label and gives you the pencil. He waits before telling you what to write.","","tram_street"],
		"escape":["Otto Reed","I brought the one you put in the wrong sleeve. Leave it where it is. If we get lost I’ll know which one to put on.","","journeys/carriage"],
		"revelation":["Street","Someone at the Blue Note keeps playing the run that comes before the last tune. Otto counts the change in his apron and waits for the young player to finish it himself.","","jazz"],
	},
	"Odette Bell": {
		"ascension":["Odette Bell","They’ve put my name on two bills for the same night. One was printed before I wrote the tune. I’ve booked the train for the one where my name is in my own hand.","","jazz"],
		"complicity":["Odette Bell","They’ll post the next fee here if you like. If the Palace sends anybody with it, ask to see what they want me to sign. I’ll hold the next job open till I hear from you.","","apartment"],
		"severance":["Odette Bell","I stopped one whole beat longer than usual. The drummer had his hands ready. He waited where I left him. Next time I’ll let him decide how much room he needs.","","jazz"],
		"restoration":["Street","Odette picks up a postcard of the old pier. There are two chairs on it where you remember a wall. She buys two and puts one in the pocket nearest your hand.","","tram_street"],
		"escape":["Odette Bell","I’m due at the piano straight off the packet. If the train gets in early, walk to the back door with me and see if anybody’s learnt the middle.","","journeys/carriage"],
		"revelation":["Street","Odette sends a card without a picture. Four small notes fill the place where the stamp should go. She has put the stamp on the other side so nobody can ask her to move the tune.","","apartment"],
	},
	"Enid Rusk": {
		"ascension":["Enid Rusk","The new lad asked me why there were two punches in his pocket. I told him to use the one he remembered learning on. I still know which one my father would have picked.","","carriage"],
		"complicity":["Enid Rusk","I told the committee we need boots, not a new chairman’s clock. They asked me what I’d say if you heard of it. I said I’d tell you myself when I got home.","","apartment"],
		"severance":["Enid Rusk","I walked the outside of the carriages before I let them pass the lamp. There were exactly as many wheels on the return. I wanted to be sure before I told you.","","carriage"],
		"restoration":["Street","Enid sits where the late carriage would have stopped. She asks whether you mind waiting for the guard to finish his bread before you go home.","","carriage"],
		"escape":["Enid Rusk","I’ve bought both tickets. I asked the inspector not to ask who needed to come back. Put your bag where I can see it and let him do the count himself.","","journeys/carriage"],
		"revelation":["Street","The station clerk has written a number beside Enid’s name instead of the time. She crosses it out carefully and asks the two passengers who were in the doorway to give their own times.","","carriage"]
	},
	"Mae Orr": {
		"ascension":["Mae Orr","Someone put my column on the front page with a date I haven’t lived through yet. They want me to write it again by Friday. Will you come and see if the women I put in it know me?","","carriage"],
		"complicity":["Mae Orr","The office gave me two new inches of column and an envelope I don’t want to open at work. You can sit with me while I read it. Keep the address face down.","","apartment"],
		"severance":["Mae Orr","I moved the correction up against the printer’s thumb. He said there wasn’t room. There’s room now. The women at the laundry get their names in this edition.","","carriage"],
		"restoration":["Street","Mae buys two papers. One runs the fixtures she remembers and the other puts the railway notes beside them. She gives you the one with no scores and asks when you’d like to go and watch.","","tram_street"],
		"escape":["Mae Orr","I’ve got a clean notebook. I’m keeping it that way till we’ve put our bags down. If they print a correction to the times, there’s somebody else to check it.","","journeys/carriage"],
		"revelation":["Street","Mae leaves one line of space beneath the two witness accounts. She tells the compositor she’s waiting for somebody who was there, and asks you to stand where you can see the proof.","","carriage"]
	},
	"Edna Spur": {
		"ascension":["Edna Spur","The company’s offered me a day at the coast on a train I’ve never worked. They say I served on it for years. I’ll buy my own ticket this time and see what I recognise.","","carriage"],
		"complicity":["Edna Spur","I put the company’s supper coupon under the good cup. We can have their supper another night. I’d rather see what you’ve brought home.","","apartment"],
		"severance":["Edna Spur","I sat on the landward side this time. There’s a whole row of windows past the old wall and there was a lamp on in every one. I never used to look there.","","carriage"],
		"restoration":["Street","Edna unwraps the cup at the shelter. The pane that was broken has a different reflection. She moves the cup until she can see both of you over the rim.","","carriage"],
		"escape":["Edna Spur","Leave the case with the good label by the window. We haven’t picked a side yet. We’ve another hour to see which view we fancy keeping.","","journeys/carriage"],
		"revelation":["Street","Edna helps a passenger to the shelter while the staff write up what they saw. She sets a cup on either side of the bench and leaves the passenger to choose where they can bear to look.","","carriage"]
	},
	"Leon Bellamy": {
		"ascension":["Leon Bellamy","There’s a plate out front that says I’ve always owned the practice rooms. I remembered paying for them this morning. Then the tram went by and I remembered the step. Come down there with me before they put a plate on that as well.","","jazz"],
		"complicity":["Leon Bellamy","They offered us double to keep playing while the steward cleared the passage. I asked what had happened to the people he moved. I lost the booking. You could go in and ask him again.","","jazz"],
		"severance":["Leon Bellamy","We’ve put a spare horn in the band cupboard. We each pay a little and anybody can use it. I came home with one key and nothing I have to practise before supper. See if you can hear those tram wheels from here.","","apartment"],
		"restoration":["Street","Leon is waiting out a shower under the arch. You tap the second beat against the stone. He looks up and asks if you’re waiting for the tram as well.","","tram_street"],
		"escape":["Leon Bellamy","Count the wheels when you’re past the goods yard. If it settles to the same beat as the tram, you can tap my part for me. I don’t mind if you come in wrong.","","journeys/carriage"],
		"revelation":["Street","You tap once on the dry step. The answering beat comes through your own front door. Leon lifts his fingers from the kitchen table while you’re still standing under the arch.","","apartment"],
	},
	"Lionel Ash": {
		"ascension":["Lionel Ash","There’s a framed score above the piano and the old choirmaster’s name under mine. Everybody remembers that I sent it in to be judged. I know how I meant the last bar to sound. I don’t know why it’s gone.","","jazz"],
		"complicity":["Lionel Ash","The new Palace engagement says they can send any band member away and still pay me as though they’d played. I sent the contract back with a space for everybody’s signature. If it comes to you, leave that space alone.","","jazz"],
		"severance":["Lionel Ash","I let the relief player count off a whole dance tonight. He did it while I was still marking the part. I came home with the marks. He can keep the time.","","apartment"],
		"restoration":["Street","Someone in the music shop strikes a key twice before you open the door. Lionel lays the cover back over the piano. He asks if there’s a tune you’d like him to look out for you.","","tram_street"],
		"escape":["Lionel Ash","I put the silly song in your pocket. There’s room to write another verse on the back if the train takes its time. It doesn’t have to be about leaving.","","journeys/carriage"],
		"revelation":["Street","Lionel covers the little piano in the music shop. In the empty apartment above it you hear him try the rhyme you laughed at. This time he waits for you to tell him where it went wrong.","","jazz"],
	},
	"Iona": {
		"ascension":["Iona","They sent me my first hand under glass. I know who built the five in the middle. I have a memory of taking it myself and another of watching you take it. Play it with me once more.","","jazz"],
		"complicity":["Iona","Your people sent round a list of who can sit at the practice board. I put it under the short leg where the floor dips. If they come back, you can tell them what I needed it for.","","jazz"],
		"severance":["Iona","They left the little table out. A girl came in on her own and asked what a build was. I left her my seat to deal. That’s why I’m home early.","","apartment"],
		"restoration":["Street","You leave Iona’s favourite chair free. She takes it and asks who taught you to leave the whole board in reach of the next player.","","tram_street"],
		"escape":["Iona","Go on. I’ll have somebody in your seat by Friday. If you play that hand again at the far end, write down what the other player does first.","","journeys/carriage"],
		"revelation":["Street","Iona turns the practice board. From her side you can see the card you wanted her to have. From yours you are still holding it.","","jazz"],
	},
	"Mabel Reed": {
		"ascension":["Mabel Reed","There’s a cinema bill with my name on it, framed in our hall. ‘First exhibition’, it says. It’s been there for years. I can still feel the paint drying on the picture I really made.","","apartment"],
		"complicity":["Mabel Reed","They want my name at the bottom of a notice telling people the Palace didn’t close anybody’s shop. I still have the names I was going to put on their signs. Do you want to see them?","","speakeasy"],
		"severance":["Mabel Reed","The picture house took the bill. I put the title where you can read it from the tram stop. The little painting’s at home. That one’s for us.","","apartment"],
		"restoration":["Street","Mabel paints a little ring where a cup has stained a board. You stop to watch. She asks you to step left so she can see whether it looks round from across the road.","","tram_street"],
		"escape":["Mabel Reed","If you see a good bill at the far end, send it folded. I’ll put it up over my bench. I’m leaving a bit of wall for it now.","","journeys/carriage"],
		"revelation":["Street","The letters on Mabel’s board are dry. On the other side of the road you watch her put the first wet one in. She asks you which end you want her to hold.","","speakeasy"],
	},
	"Will Lark": {
		"ascension":["Will Lark","The baker says I’ve opened his shop every morning since I was fourteen. I can remember the smell of the first loaf. I can remember being here with you that same morning.","","lock-in"],
		"complicity":["Will Lark","A man from the Palace said I owed him for the morning job. I went round and asked the baker myself. He says there isn’t a job. Would you ask your man what else he’s been promising in my name?","","lock-in"],
		"severance":["Will Lark","I got a morning’s trial. Two loaves came out burnt and I bought them for a penny. Cut the black bit off yours. I’ll play while you eat.","","apartment"],
		"restoration":["Street","In the baker’s doorway Will holds his thumb up to check a burn. You nearly tell him that’s the thumb he plays with. He thanks you for standing clear of the deliveries.","","tram_street"],
		"escape":["Will Lark","I’m staying for the trial at the baker’s. There’s a bit of the tune I’ve still got wrong. Write when you stop moving and I’ll tell you if I ever learnt it.","","journeys/carriage"],
		"revelation":["Street","Will keeps time on the step with the toe of his boot. From the empty bench beside you comes the note he always misses. He stops and lets it ring.","","lock-in"],
	},
	"Hester Bloom": {
		"ascension":["Hester Bloom","I found my name on every order in Mother’s book. Even the first one, when I was too small to lift the pail. There’s a bunch on our table I thought you brought me. Did you?","","apartment"],
		"complicity":["Hester Bloom","I took a Palace name off a gentleman’s wreath at his widow’s request. Your people sent it back with the name sewn in. Would you go with me when I take it to her?","","speakeasy"],
		"severance":["Hester Bloom","I set the shortest stems outside the shop and left the penny box off. Someone brought the jar back washed. It’s on our table now. We can use it for the long ones.","","apartment"],
		"restoration":["Street","Hester puts three short stems in your hand and turns to wrap the next order. When you start to say which one was her mother’s favourite, she looks up to ask whether you knew her.","","tram_street"],
		"escape":["Hester Bloom","I’ve put a little paper round the stems. Keep it on until the first stop or they’ll wet your cuff. I have orders to get out in the morning. Send me the name of a flower I can’t grow here.","","journeys/carriage"],
		"revelation":["Street","You turn the jar until the bent stem faces you. In the window Hester is still trimming it. When you turn round she asks you to pass the scissors she already has.","","apartment"],
	},
	"Pearl Finch": {
		"ascension":["Pearl Finch","They sent me an office and a payroll I don't remember signing. Every envelope says it’s been paid. I put them in the old wedding hat, where nobody is likely to give them out by mistake.","","speakeasy"],
		"complicity":["Pearl Finch","I got the wages out before the Palace men came round. They asked which of the staff had been in our flat. I told them to ask you themselves. If they do, I’d like to hear what you say.","","speakeasy"],
		"severance":["Pearl Finch","The table can stay up all week. I sold the folding one to a couple who came in for their wages together. Here’s your soup. It's gone cold once and that was my fault.","","apartment"],
		"restoration":["Street","Pearl measures a folding table in the shop doorway. You tell her it catches the thumb when it closes. She asks you to show her, since you seem to have handled one before.","","tram_street"],
		"escape":["Pearl Finch","I’ll stay till everyone gets what they’re owed. I can do that. Will you buy yourself a meal at the far end and write to tell me what you had?","","journeys/carriage"],
		"revelation":["Street","Pearl puts your wages on the table. Through the floor you hear her call the name on the envelope. You pick it up before she calls it again.","","apartment"],
	},
	"Sylvie Day": {
		"ascension":["Sylvie Day","My name’s on the kitchen door at the Palace. They say I’ve been in charge for years. When I opened the tea tin tonight there was a recipe in my handwriting I couldn’t read.","","speakeasy"],
		"complicity":["Sylvie Day","Your Palace man asked me to put my name to something he says I saw. I told him I was in the kitchen at the time. He said that was near enough. I kept the bit of paper.","","speakeasy"],
		"severance":["Sylvie Day","I did the pudding on my own stove tonight. It’s a bit wet underneath. Put that on the back of the recipe while I get two spoons. We can try it again next week.","","apartment"],
		"restoration":["Street","Sylvie holds the tea tin out to let you try a biscuit. You reach for the recipe at the bottom. She asks how you knew she kept it there.","","tram_street"],
		"escape":["Sylvie Day","I’m trying a kitchen shift tomorrow. Tell me what they put in the puddings wherever you get off. I can add it to the recipe when I know somebody’s actually tasted one.","","journeys/carriage"],
		"revelation":["Street","Sylvie reads the recipe as far as ‘two spoonfuls’. From the landing you hear her ask how many you put in. By the time you answer, she has crossed out a line she never wrote.","","apartment"],
	},
	"Martin Fuse": {
		"ascension":["Martin Fuse","They gave me a ring of keys for every room in the Palace. I keep trying the one with the bent tooth. There isn’t a lock it fits, but I remember coming home with it.","","lock-in"],
		"complicity":["Martin Fuse","A collector from your gallery had a key cut like mine. Would you go up and ask him for it? I want the staff to know who can still open their door.","","lock-in"],
		"severance":["Martin Fuse","You can open the night exit with one hand now. Will can carry a tray through without putting it down. I left him the lamp. I wanted to see how our own stair looks when I’m home early.","","apartment"],
		"restoration":["Street","Martin tries a latch twice and puts his screwdriver away. You ask what became of the spare screw he carried home. He checks his pocket and asks how you knew that was where he kept it.","","tram_street"],
		"escape":["Martin Fuse","I’ll see the cooks through the service door before I go home. Set your case by the train window so I can see which seat you took. Write when you find a place with a latch you can trust.","","journeys/carriage"],
		"revelation":["Street","You hear Martin work the latch three times. Light comes through the gap on the fourth push. When you put your hand on the handle, you are standing on the other side with him.","lock-in"],
	},
	"Mara": {
		"ascension":["Mara","Someone sent my old apron up from the Palace. They say I never left its kitchen. I remember you teaching me where you keep the spoons. Tell me where that was.","","lock-in"],
		"complicity":["Mara","They sent for two of my cooks tonight. I paid them off shift and made the delivery myself. If they want names, they can have mine. I want you to remember what you told me at the counter.","","lock-in"],
		"severance":["Mara","I left Will in charge of the soup. It’ll need another pinch and he knows it. I came home hungry. What are you making?","","apartment"],
		"restoration":["Street","Mara sends a bowl down the Palace counter. You reach for the cloth where she always left it. She asks you to stay on the other side with the guests.","","tram_street"],
		"escape":["Mara","I wrapped supper in yesterday’s paper. Write when you know where you’ll be. I have people here to see through the week. I’ll eat at that little table when I can get a minute.","","journeys/carriage"],
		"revelation":["Street","Mara sets down two bowls. The second is in a kitchen you recognise by touch. You reach for her sleeve and your hand comes away with the cloth from the Palace counter.","","lock-in"],
	},
	"Hettie Pike": {
		"ascension":["Hettie Pike","They put my slate in a glass case at the Palace. I read the little card underneath. It says I won the first prize. I remember the trophy being heavy. Where was Elsie sitting?","","cellar"],
		"complicity":["Hettie Pike","A fellow from the Palace said he’d put a score on my slate for me. It was the laundry girl’s name he rubbed out to make room. I went and got her so she could write it back herself.","","cellar"],
		"severance":["Hettie Pike","I carried the slate home dry for once. There’s space for one hand after supper if you do the count. I’ve got myself a better seven and I want you to see it.","","apartment"],
		"restoration":["Street","Hettie stops at the shop to read the washing times. She reads each one without a pause. When you offer her the chalk you’ve carried in your pocket she asks what she’d use it for.","","tram_street"],
		"escape":["Hettie Pike","Spell the address out when you write. I’ll do the reply myself. Leave it that way even if I put one of the letters round the wrong way.","","journeys/carriage"],
		"revelation":["Street","Hettie writes a seven that leaves a very small gap at the top. For a moment you can see the washhouse through it. You hear her ask you for the score and you don’t know which evening’s hand she means.","","cellar"],
	},
	"Milo Chen": {
		"ascension":["Milo Chen","The man at the bicycle shop says I own both sides of the goods road. My name is on all the bells. I can’t find one that sounds like the old one I wanted to fix.","","tram_street"],
		"complicity":["Milo Chen","Your man came for a word with the pot boy. I stood by the door till he said which boy he meant. I’d like you to ask him what he wanted before he comes back.","","cellar"],
		"severance":["Milo Chen","The bicycle’s missing a pedal. I bought it anyway. Come down after supper and tell me whether the mudguard rubs when I turn the wheel.","","apartment"],
		"restoration":["Street","Milo wheels a bicycle out of the shop. He sets it against the wall to hold the door for you. You recognise the crooked mudguard. He says it’s the first time he’s seen you down this road.","","tram_street"],
		"escape":["Milo Chen","Take the spoon with the rose. It’ll fit in a coat pocket. If they give you an egg at the junction you won’t have to ask for anything else.","","journeys/carriage"],
		"revelation":["Street","The bell in the bicycle shop rings after the lights go out. Milo puts a hand on the glass. On the other side you see the print of his hand appear on one of the wet towels from the Cellar.","","tram_street"],
	},
	"Cellar cashier": {
		"ascension":["Cellar cashier","There’s a key for every drawer. They say I’ve kept the Palace accounts since it opened. I knew a riddle that would tell me which of us had put the other one here. I seem to have forgotten it.","","cellar"],
		"complicity":["Cellar cashier","I copied the runners’ wages in my own book. Somebody came and took the other one. If you go upstairs, ask him why he needed it so badly. Don’t tell him I have another.","","cellar"],
		"severance":["Cellar cashier","I balanced the drawer before I left. Tomorrow I’m going to spend a whole morning looking at books I won’t have to add up. I’d like you there if you’ve a mind to come.","","apartment"],
		"restoration":["Street","Rose puts your change in a china dish. It has the same chip as the cup you used at her table. She asks if you’re waiting for the next customer.","","tram_street"],
		"escape":["Cellar cashier","I’ve written something for you in the envelope. Leave it folded till the train stops. It’ll give you something to think about while they change the engines.","","journeys/carriage"],
		"revelation":["Street","Rose turns the riddle over. You can see both sides at once. There is a time in her handwriting on each, and you remember keeping one and never being asked to the other.","","cellar"],
	},
	"Osric Bell": {
		"ascension":["Osric Bell","I opened my case and there was a key for every door between here and the Palace. Apparently I travelled with them for thirty years. Did I ever call on you before the night you let me leave the case behind?","","cellar"],
		"complicity":["Osric Bell","Someone from the Palace asked me to collect an empty suitcase from a mother on my round. He said it had never been paid for. I helped her find the receipt. I’d like you to ask why he wanted the case.","","cellar"],
		"severance":["Osric Bell","I sold two catches and a hinge all day. I came back with the same train fare in the same pocket. Will you split a pot with me before I start counting my troubles?","","apartment"],
		"restoration":["Street","The man buying tea at the railway shop has Bell’s sample case. When you ask him to leave it under the chair he turns the brass catch towards you and asks if you’re in the trade.","","tram_street"],
		"escape":["Osric Bell","I can still carry your letter as far as the west road. I’ve got calls to make there. Give it me plain with no receipt. I know who it’s from.","","journeys/carriage"],
		"revelation":["Street","You hear Bell open a catch in the dark. The sound comes again from the end of the quay. A little boat made out of his tea receipt is passing under the window, and you are holding the dry paper between your hands.","","tram_street"],
	},
	"Agnes Roe": {
		"ascension":["Agnes Roe","They sent me the key to a works that has my name over the gate. I know every machine in there. I can’t remember putting any of them in.","","boiler"],
		"complicity":["Agnes Roe","A Palace man asked me to keep the new pump running without putting its failures in the book. I’ll put my own name beside every fault. Let him come and ask me again.","","apartment"],
		"severance":["Agnes Roe","They can have my spare bench for the repairs. I’m keeping the small lamp at home. Come and hold it while I finish the boat.","","apartment"],
		"restoration":["Street","Agnes offers to fix the loose wheel on your case. She asks which train you’ve come in on. You know which of her fingers will find the bent pin first.","","tram_street"],
		"escape":["Agnes Roe","I’ve one more repair to finish here. Send me the name of the place you stop at. I’ll come myself if the trains still know where it is.","","journeys/carriage"],
		"revelation":["Street","You hear Agnes laughing as a stone takes water up her sleeve. At the same time you are standing on a dry pier, trying to remember what you were meant to show her.","","tram_street"],
	},
	"Kit": {
		"ascension":["Kit","Your chair’s been here all my working life. I remember planing the legs before you came in. Tell me what you remember before I take another shaving off it.","","apartment"],
		"complicity":["Kit","The steward sent me a job with no price and no name. I sent it back. If he wants a repair, he can knock like everybody else.","","apartment"],
		"severance":["Kit","They’ll want that landing made safe before they carry anything else out. I can do that. When I come home, leave the bird on the sill where I put it.","","apartment"],
		"restoration":["Street","Kit is fitting a shelf where you used to leave your coats. He shows a child how to hold the offcut. When you say his name, he asks who sent you.","","tram_street"],
		"escape":["Kit","I’ve two repairs left with my name on them. I’ll see them done. Tell me where they let you off, and I’ll know what to put on the label.","","journeys/carriage"],
		"revelation":["Street","You see Kit lay the wooden tern on the sill. In the glass behind it you can see him making the first cut in a piece of ash he hasn’t picked up yet.","","apartment"],
	},
	"Connie Reed": {
		"ascension":["Connie Reed","The Palace gave me a whole platform to myself. They say the board has always had my name at the top. All I wanted was to know when I’d have a Sunday free.","","tram_street"],
		"complicity":["Connie Reed","The clerk crossed another passenger out before I could copy the name. I’ll keep my own list. If you see somebody in the Palace who ought to be getting off my train, tell me yourself.","","tram_street"],
		"severance":["Connie Reed","They’re running the late local to the old timetable again. The guard knows each stop without looking. I stood by the gate and heard him call every one.","","tram_street"],
		"restoration":["Street","Connie puts a late arrival on the waiting-room bench beside you. She hears you humming the low part. She asks what tune it is.","","tram_street"],
		"escape":["Connie Reed","I’m staying on the roster. If you write, tell me where you got off. I know a porter who can tell me what it’s like there, even if you don’t put that bit in the letter.","","journeys/carriage"],
		"revelation":["Street","Connie sings the other part through the music-shop glass. A woman comes out with your record under her arm. There’s still a voice coming from the empty player.","","tram_street"],
	},
	"Vi Croft": {
		"ascension":["Vi Croft","They painted my name over the door. There’s a list of who I have to let in and another of who goes home. I remember giving them both lists. Will you tell me when I did that?","","billiards"],
		"complicity":["Vi Croft","Your Palace people asked me to put their guests ahead of the open list. I said they could pay the same sixpence and wait their turn. It’d help if you told them the same thing.","","billiards"],
		"severance":["Vi Croft","Ivy’s written the entry bill in letters I can read from behind the bar. We’re trying it Friday. I’ve left my cue in the rack. I want to see who takes it first.","","billiards"],
		"restoration":["Street","Vi moves her cue case so you can sit on the bench outside the baker’s. You both reach for the paper bag. She asks if you were waiting for somebody.","","tram_street"],
		"escape":["Vi Croft","There’s enough for the first stop in that bag. I have to stay and put the new list up. Write when you’re somewhere you can finish that story.","","journeys/carriage"],
		"revelation":["Street","The baker brings his bench inside. You can still feel Vi sitting beside you when he walks straight through the place where her knee was.","","tram_street"],
	},
}

static func ending_beats(game, id: String) -> Array:
	var plot := record(game)
	var rows: Array = []
	var companion: String = game.Household.resident(game)
	var date: String = game.Relationships.other_name(game,game.Relationships.current(game))
	var dated_partner: bool = PARTNER_ENDINGS.has(date) and game.patron_available(date)
	var partner := companion if not companion.is_empty() else date
	var coda: String = game.Household.venue_courtship(partner).get("coda","") if not partner.is_empty() and game.patron_available(partner) else ""
	var continuing_coda := not coda.is_empty() and id in ["complicity","severance","revelation"]
	var nell_date: bool = game.CellarLife.record(game,"pier").get("stage","") == "date" and game.Relationships.other_name(game,game.Relationships.current(game)) == "Nell" and game.patron_available("Nell")
	var beatrice_date: bool = game.Following.book(game).people.get("Beatrice Pike",{}).get("beatrice_tea",false) and game.Relationships.other_name(game,game.Relationships.current(game)) == "Beatrice Pike" and game.patron_available("Beatrice Pike")
	match id:
		"ascension":
			rows.append(["Street","You set down the first card in the ninth chair. The other players are still across the table. The end of the room is suddenly too far away to see.","","host"])
			rows.append(["Street","By morning the shipyard has a new order. The Gazette shows you receiving a trophy at a ceremony you cannot remember.","","tram_street"])
			var restored: String = ASCENSION_AFTERMATH.get(game.backstories.journal(game.profile).origin,"")
			match game.persona_id():
				"nell": restored = "Len brings you tea before his shift. He takes his coat from your peg and says he’s been using it for years."
				"mara": restored = "Every hook in the kitchen has a coat on it. The cook whose hook has been empty for six years calls you over to taste the soup."
				"june": restored = "Len brings your scarf to the bandstand. He remembers the holiday down to what you ate, and asks why you've stopped wearing the ring."
				"the_host": restored = "The original score book now names the ninth player. The signature looks like yours. Beneath it, in the same ink, someone has signed for the person who dealt."
			if not restored.is_empty(): rows.append(["Street",restored,"","apartment"])
		"complicity":
			var substitute: String = plot.get("replacement","the Palace reserve")
			var seat := "Elias comes down from the gallery and signs his own name in the register." if substitute == "Elias Vane" else "The dealer calls the Palace reserve down from the gallery."
			rows.append(["Street","You refuse the chair. The Host gives you a permanent place in the gallery. " + seat,"","host"])
			rows.append(["Street","In the following months people begin disappearing from the wealthier streets. The Palace keeps its tables open.","","penthouse"])
		"severance":
			rows.append(["Street","The last worker calls back from the stairs. The engraved plate comes out of its groove before the dealer can lay the next card. The next door opens onto a room that should be two floors below.","","host"])
			rows.append(["Street","The crew carries out the damaged equipment. The disturbances ease over the following week. The flood victims are still dead. Nobody has reopened the shipyard.","","cellar"])
			if game.circuit_person("Harrow’s wife").status == "erased":
				rows.append(["Street","Harrow’s file still gives the date of his wife’s death. The recent ward roster has no entry for her. One of the meal trays is still warm.","","apartment"])
		"restoration":
			rows.append(["Street","You see the flood coming over the first step. Then the step is dry. In another version of the same day, the stair has never been built.","","host"])
			rows.append(["Street","The laundry is open. The man at the till says the harbour never flooded. You recognise Len’s handwriting on the score board.","","tram_street"])
			if not game.playing_as("Nell") and companion != "Nell" and not nell_date:
				rows.append(["Nell","Are you waiting for the scorer? My brother will be down as soon as he’s had his tea. Have we met?","","tram_street"])
		"escape":
			rows.append(["Street","On the train you read a report saying the Palace burned down six years ago. The passenger beside you remembers the fire.","","journeys/carriage"])
			rows.append(["Street","You look back at Cloverleaf. The Palace is still lit. At your next stop a Cassino tournament poster bears the same empty chair as the Bellwether invitation.","","tram_street"])
		"revelation":
			rows.append(["Street","You leave the ninth chair empty. Before anyone calls the hand, you put your pencil to the page. You feel the chair under you, the train pulling out, the Night Mail water filling your mouth. In another room your bag is still unpacked. You never left for Cloverleaf.","","host"])
			rows.append(["Street","The pencil is still falling. Something folds and opens in the dark, too far across for either end to belong to the same night. You hear a knock from the table before your pencil strikes it.","","host"])
			rows.append(["Street","You wake at home. Your things are where you left them. On the desk is a blank score sheet with nine fish drawn around a gap.","","apartment"])
	if plot.has("origin_memory"):
		var art: String = {"escape":"journeys/carriage","restoration":"tram_street"}.get(id,"apartment")
		var moment := rows.size()-1 if id in ["revelation","escape"] else rows.size()
		rows.insert(moment,["Street",plot.origin_memory,"",art])
	if not companion.is_empty() and game.circuit_person(companion).status == "alive" and not nell_date and not beatrice_date and not dated_partner:
		match id:
			"ascension": rows.append([companion,"Our first night together was at the Palace. Don’t you remember? You took my coat before the band had finished.","","apartment"])
			"restoration": rows.append(["Street",companion+" passes you in the street without recognising you.","","tram_street"])
	if nell_date:
		match id:
			"ascension": rows.append(["Nell","What pier? You asked me downstairs at the Palace. There was a photographer on the landing. You told him to make sure he got both our names.","","tram_street"])
			"complicity": rows.append(["Nell","I said I wanted a walk where nobody asks us for scores. I’ve spent three evenings with the missing lists. If you hear something, tell me yourself. Don’t send me to your steward.","","apartment"])
			"severance": rows.append(["Nell","Come down to the pier on Sunday. I can’t promise I’ll feel much like talking. I’d like you there all the same.","","tram_street"])
			"restoration": rows.append(["Street","At the end of the pier Nell walks past your bench and stops to show her brother where a stone landed. Neither of them turns when you stand up.","","tram_street"])
			"escape":
				if plot.get("departed_with","") != "Nell": rows.insert(0,["Nell","I’m staying until I know who’s coming home. Leave me an address at the junction. You don’t have to put it on the outside of the envelope.","","journeys/carriage"])
			"revelation": rows.insert(1,["Street","For one moment Nell takes your hand on a pier you never went to. You recognise her voice before you recognise your own.","","tram_street"])
	if beatrice_date:
		match id:
			"ascension": rows.append(["Beatrice Pike","You’ve done well for me. They put my name on the Palace kitchen now. You said I always wanted a bigger kitchen. I remember saying it. Do you?","","cellar"])
			"complicity": rows.append(["Beatrice Pike","They sent another invitation for both of us. I put mine in the stove. I’ve made soup for the people who spend their evenings looking. Come and eat with us, if you can bear to sit with them.","","cellar"])
			"severance": rows.append(["Beatrice Pike","Come out with me tonight. Dot can have the kitchen. We’ve earned one meal we don’t have to clear away.","","cellar"])
			"restoration": rows.append(["Street","Beatrice takes your order at the shop by the bridge. You can see her name painted on the window. She asks if this is your first time in.","","tram_street"])
			"escape": rows.insert(0,["Beatrice Pike","Here’s something for the train. It’s only yesterday’s bread. I’ll stay till Dot can keep the kitchen going without me. Write when you know where you’re going.","","journeys/carriage"])
			"revelation": rows.insert(1,["Street","For a moment you’re clearing Beatrice’s plate at the shop by the bridge. Then you’re back with your hand above the table. You can still feel a chip in the china.","","host"])
	if dated_partner and PARTNER_ENDINGS[date].has(id):
		var beat: Array = PARTNER_ENDINGS[date][id]
		if id in ["escape","revelation"]: rows.insert(0 if id == "escape" else 1,beat)
		else: rows.append(beat)
	if continuing_coda and not dated_partner and not nell_date and not beatrice_date:
		var beat := ["Street",coda,"","apartment"]
		if id == "revelation": rows.insert(rows.size()-1,beat)
		else: rows.append(beat)
	var personal := recorded_aftermath(game,id)
	if not personal.is_empty() and id in ["restoration","revelation","severance"]:
		rows.insert(rows.size()-1 if id == "revelation" else rows.size(),["Street",personal,"","apartment" if id == "revelation" else "tram_street"])
	var publication: String = plot.get("publication","none")
	if plot.has("replacement"):
		rows.insert(1,["Street","The Host seats %s in the empty chair." % plot.replacement,"","host"])
	if plot.has("departed_with"):
		var train := "I’ve got both tickets. We can get another train from the junction."
		if plot.departed_with == "Nell" and nell_date:
			train = "Two tickets to the junction. You take the window. When we go past the pier, point out our bench to me. I’ve never seen it from this side."
		rows.insert(0,[plot.departed_with,train,"","journeys/carriage"])
	if id in ["complicity","severance"]:
		var past: Dictionary = plot.choices
		if past.has("carriage") and game.circuit_person("Alice Dyer").status == "dead" and game.patron_available("Ruth Dyer"):
			rows.append(["Ruth Dyer","The crew brought me Alice’s shift card. I’ve put it with her dock boots. Somebody will come for those next, if I let the company clear her peg.","","apartment"])
		if past.has("carriage") and game.patron_available("Len") and game.patron_available("Nell"):
			var aftercare := "I can’t put a date to everything. Nell bought me a new book anyway. I’ll start with the shift I worked this morning." if id == "severance" else "I’m writing down the names of people who’ve gone missing since the final. They’ve asked Nell to stop leaving a light in her window. She leaves it on."
			rows.append(["Len",aftercare,"","cellar"])
	var editor := "You print" if game.playing_as("Ren Navarro") else "Ren prints"
	if publication == "human":
		rows.append(["Street",editor+" the patrons’ names and the accounts of the people they harmed. The diagrams stay out of the paper.","","tram_street"])
	elif publication == "research":
		rows.append(["Street",editor+" the research with the names. By the next post, three letters from outside Cloverleaf ask to borrow the plates.","","tram_street"])
	if publication in ["human","research"] and plot.has("palace_signature"):
		rows.back()[1] += " Your signature sits beneath your statement on the Harbour Page."
	if id == "complicity":
		rows.append(["Street","At the next championship a newcomer waits by your coat. ‘Someone told me you can help. My brother is missing.’","","cellar"])
	elif id == "ascension":
		rows.append(["Street","At the Palace the Host brings in a fresh group. A steward lifts your name card off the table, leaving your old chair empty.","","host"])
	elif id in ["escape","revelation"] and publication != "none":
		# Newspaper coverage should not displace the final image of the chosen ending.
		var closing: Array = rows.pop_at(rows.size()-2)
		rows.append(closing)
	return rows
