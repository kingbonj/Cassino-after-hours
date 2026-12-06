extends RefCounted

# Public qualifiers use the same heads-up deck, dealer and scoring at every branch.
const DISTRICTS = [
	["cellar", "boiler"], ["billiards", "lock-in"], ["speakeasy", "carriage"],
	["jazz", "salon"], ["casino", "penthouse"], ["vault"], ["host"]
]
# Room, host, stake, purse, exhibit, authenticated testimony
const ROOMS = [
	["The Cellar", "osric", 6, 16, "Brass Counter", "Bell turns the counter over. Under six years of thumb grease is Len’s fish. The boy was recording sweeps long before the Palace hired him."],
	["Executive Lounge", "gideon", 9, 21, "Saint’s Seal", "The seal fits both the flood relief receipt and the Palace entry pass. Mara could cash the cheque only by letting a Palace clerk use the kitchen door."],
	["Sealed Chart Room", "ida", 12, 26, "Meridian Manifest", "The staff manifest calls Len a passenger. The carbon underneath calls him freight. Both bear the same punch mark."],
	["Archive Vault", "vera", 15, 32, "Redacted Ledger", "June paid for a dry street. The amount she initialled was money. Someone drew a line through the currency and wrote years."],
	["Underfloor Room", "agnes", 18, 38, "Winter Photograph", "Nell stands ankle-deep in floodwater beside Len. In the shop window their reflections stand on dry boards. The photographer kept both negatives."],
	["Vault of Claims", "iris", 21, 44, "Unregistered Wager", "The founders reserved a right of refusal. Vale kept the clause under his blotter after the printers removed it from the public forms."],
	["Witness Room", "odette", 24, 50, "Original Counterfoil", "The final strip fits the torn edge of the flood contract. The hand beside the tenth line belongs to a scorer. A witness cannot pledge another life."]
]
const PALETTE = {"Persuasion":"#397ED1", "Intimidation":"#3C9B65", "Charm":"#D76BA4", "Accusation":"#C35A50", "Insight":"#C49B45", "Forbidden knowledge":"#A18ACD", "Standard":"#bbb6a9"}
# Speaker, scene, prompt, ordinary answer, ordinary reply, special skill,
# prerequisite, special answer, special reply, evidence gained on either route.
# Method, reply, recorded answer, and the witness who can use the finding.
const INTERVIEW_EXHIBITS = [
	["tally","Blot the fish beside Len’s name. Which column takes the water?","Nell sets down the receipt. The subscription column darkens. She signs beside the wet mark and sends Ruth the duplicate.","ruth_dyer"],
	["chair","Keep the diners’ names sealed. Which chair signed the kitchen cheque?","Mara covers the supper names. Only the steward’s chair leaves an impression beside the cheque. She sends the Sunday dealer a tracing.","otto"],
	["carbon","Separate the time slip and the platform copy. Which ticket gets wet?","Vale watches the water creep across the goods ticket. He gives Alice the punch number instead of copying another passenger’s name.","alice_dyer"],
	["reflection","Turn the station photograph. Does the clerk still stand beside the clock?","June shades the glass. The hands change places but the clerk stays put. She seals the witnesses’ names and has the clerk initial both exposures.","palace_clerk"],
	["tally","Blot the cheque before Nell tears it. Who would inherit the wet entry?","Nell holds the cheque still. The debit rises under the kitchen, not the Cellar. She hands Mara the tracing and tears the cheque herself.","mara"],
	["carbon","Part the duplicate register before comparing its watermarks. Where does tomorrow’s rain fall?","Vale sets one volume on each sill. The dry-bank address beads first. He enters both readings and sends Quinn the shelf marks.","quinn"],
	["chair","Test the witness line against the chair before anyone stakes a name.","The Host turns the register sideways. The scorer’s shallow dent ends short of the claimant’s signature. He sends the scorer’s impression to Len’s file.","len"]
]

const INTERVIEWS = [
	["Nell","The missing tally","Nell slides a score page under your elbow. “If anyone asks, you found it on the floor.”","Put your name on the receipt.","Nell keeps the signed receipt. For the first time she lets someone else carry the original.","Charm","familiar","Draw a fish beside your name.","She laughs despite herself. “His always swam left.” She shows you the mark that distinguishes Len’s hand.","Altered tally"],
	["Mara","The relief cheque","“Six people ate because I signed. Would you like to tell me which one should have gone hungry?”","Ask who delivered the money.","Mara unpicks the receipt from her apron hem. The Palace messenger signed twice.","Persuasion","Altered tally","Offer to keep the kitchen names out of print.","She gives you the delivery stub and asks you to remember whose wages it covered.","Delivery stub"],
	["Vale","One empty berth","Vale counts the punches in the train register. “You can ask for the manifest. You can’t ask the train to come back.”","Copy the public departure time.","The station clock stopped at eleven. The inspector entered midnight.","Insight","Delivery stub","Compare the delivery time with the last departure.","Vale checks the shift clock and crosses out his own signature. “I was an hour early for a train that had already left.”","Station clock"],
	["June","The public hearing","June has invited the clerk to hear your complaint. Everyone in the gallery can see his hands shaking.","Name June and her kitchen witnesses without proof.","The clerk slips out during the shouting. His chair is empty next morning. The court sends you his deposition by post.","Accusation","Station clock","Show the clerk’s impossible timestamp.","You seal the kitchen names. June signs a correction in front of the gallery. The clerk stays to add the time in his own hand.","Clerk’s deposition"],
	["Nell","The beneficiary","“They’ve offered to pay off the Cellar. All I have to do is stop asking for Len’s wages.”","Let Nell refuse the offer herself.","She tears the cheque across its signature and keeps the half with the account number.","Intimidation","Clerk’s deposition","Tell the cashier his name goes in the paper.","He brings the account slip. Nell folds it without thanking you. Tomorrow she must still work here.","Beneficiary slip"],
	["Vale","The duplicate register","Two receipts bear tomorrow’s date. Vale holds one against the light. The watermarks swim apart.","File both copies with the audit.","Vale records a discrepancy against his own department. The receipts stay in the book.","Forbidden knowledge","Winter Photograph","Match the watermarks to the second negative.","“Two dry streets,” Vale says. “Only one was paid for.” He initials the discrepancy.","Audit discrepancy"],
	["The Host","The claimant","The Host pushes the witness register towards you. “There is always a person at the other end of a signature.”","Read the witness line aloud.","The clerk enters your reading in the minutes. A witness observes the stake. Only a claimant can offer it.","Persuasion","Audit discrepancy","Ask Vale to countersign the exception.","Vale sets his pen beside yours. For once the correction carries the same weight as the original.","Witness minutes"]
]

# The filing clerk gives this referral with the completed district interview.
const REFERRALS := [
	"The receipt charges the entry to relief. Mara kept the kitchen accounts. Ask her who brought the money.",
	"The kitchen stub is signed for delivery. Vale kept the train register. Ask him when the messenger could have left.",
	"The station time is in dispute. June can put the clock entry to the clerk who recorded it.",
	"The clerk’s deposition names the Cellar. Nell can say what the Palace offered her family in return for dropping the claim.",
	"The slip gives the account number. Vale can check which copy of the register carries that account.",
	"Vale has entered the discrepancy. Take it to the Host’s register to find out what a witness’s signature actually binds."
]

static func reply_caption(skill: String, line: String) -> String:
	return line if skill.is_empty() or skill == "Standard" else skill + " · " + line

static func district(venue: String) -> int:
	for i in DISTRICTS.size():
		if venue in DISTRICTS[i]:
			return i
	return -1

static func median(scores: Array) -> int:
	var ordered := scores.duplicate()
	ordered.sort()
	return ordered[2] if ordered.size() == 5 else 0

# Version 1, 90th percentile of five-deal medians from fixed-seed reference play.
const BENCHMARK = [8, 7, 8, 7, 8, 8, 9]

# Each perspective uses a public qualifier's unmodified rules and an isolated score.
const PERSPECTIVES = {
	1: ["Ellis", "The door book", "You signed the staff in before the flood. One player is listed twice. The manager wants a clean sheet before the last hand.", "Keep both signatures", "Make a carbon first", "Ellis kept an independent record of the second signature."],
	2: ["Mara", "The midnight edition", "Your original source sold you a false departure time. The press is running while you sit at the table.", "Print a signed correction", "Hold the page for evidence", "Mara put the source’s mistake on record."],
	3: ["June", "The salon guest", "The steward expects you to surrender the family register after the deal. You have one chance to give someone else access.", "Lend it to Nell", "Deposit it with the court", "June put the register beyond the Palace’s reach."]
}
const PROFILE_CLUES = {
	"Elias Vane": [], "Alice Dyer": [], "Osric Bell": [], "Ellis": [], "Ruth Dyer": [],
	"Nell": ["Altered tally", "Brass Counter", "Beneficiary slip", "Winter Photograph"],
	"Mara": ["Delivery stub", "Saint’s Seal", "Meridian Manifest"],
	"June": ["Clerk’s deposition", "Redacted Ledger", "Winter Photograph"],
	"Vale": ["Station clock", "Meridian Manifest", "Audit discrepancy", "Unregistered Wager"],
	"The Host": ["Witness minutes", "Unregistered Wager", "Original Counterfoil"],
	"Len": ["Altered tally", "Meridian Manifest", "Original Counterfoil"]
}

# Every response settles the audience. Evidence keys are exhibits the player owns.
const AUDIENCE = {
	"chair": {"skill":"Forbidden knowledge", "puzzle":"the_ninth_chair", "line":"Your ninth chair signed the carbon. The scorer’s stool left only a dent. Show me which seat actually accepted the wager.", "reply":"The Host puts the two carbons beside your hand. Only one carries ink. He initials the distinction while the scorer looks on."},
	"supper_guard": {"skill":"Persuasion", "witness":"elspeth", "line":"The supper committee will escort your clerk. Sign him out to them before the hearing.", "reply":"Elspeth produces the supper-room key. The Host signs a pass for the clerk and two escorts. For the rest of the hearing somebody from the kitchen stays beside the staff door."},
	"decline": {"skill":"Standard", "line":"I’ll pay my own way.", "reply":"The Host takes the envelope back. He leaves a blank receipt on the table for the next visitor."},
	"favour": {"skill":"Standard", "line":"Take the 18 credits and sign the receipt.", "reply":"The Host counts out eighteen credits. In the little space marked consideration he writes your name."},
	"terms": {"skill":"Persuasion", "requires":"Delivery stub", "line":"Put the promise to the kitchen in writing.", "reply":"He adds a line protecting the kitchen staff. Mara folds the paper into her apron."},
	"press": {"skill":"Intimidation", "requires":"Clerk’s deposition", "line":"The court has a copy. Call off your collector.", "reply":"He calls the collector in front of you. After you leave, he asks the porter who else saw you come upstairs."},
	"familiar": {"skill":"Charm", "requires":"Brass Counter", "line":"Slide Bell’s counter back with the old Cellar salute.", "reply":"For an instant he does it too. Two knuckles to the felt. He slips you the receipt he kept from his own first night."},
	"charge": {"skill":"Accusation", "requires":"Redacted Ledger", "line":"June initialled a sum in money. Who changed the unit?", "reply":"He places his thumb over the correction. When he lifts it, the ink matches the stain. You take down his answer verbatim."},
	"read": {"skill":"Insight", "requires":"Station clock", "line":"You dated my receipt before the train came in.", "reply":"He turns his watch face down. The invitation and the train timetable were printed on the same press."},
	"double": {"skill":"Forbidden knowledge", "requires":"Winter Photograph", "line":"Which reflection signed the other receipt?", "reply":"He opens his hand. In the mirror it stays shut. The second receipt falls onto your side of the felt."}
}

# Version 2. Independent Red openings, qualifier scores filed before title promotion,
# 100 deals per venue with the native AI. Rank excludes optional sweep bonuses.
const PUBLIC_BENCHMARK = {
	"cellar": 6, "boiler": 5, "billiards": 3, "lock-in": 8, "speakeasy": 5,
	"jazz": 4, "carriage": 8, "salon": 8, "casino": 3, "penthouse": 8, "vault": 5, "host": 8
}

const PERSPECTIVE_RESULTS = {
	1:["Ellis leaves both names in the door book. The porter loses a shift defending the entry, then testifies with the book in his hands.", "Ellis gives the clean sheet to the manager. The porter keeps his shift. His hidden carbon supplies the entry at the hearing."],
	2:["Mara signs the correction herself. Her editor pulls her column. The clerk who supplied the wrong time comes forward to share the blame.", "Mara holds the edition at her own expense. The station porter brings the clock key. Next morning the paper prints both departure times."],
	3:["June lets Nell carry the family register home. The kitchen workers add the names of six people the Palace counted only as wages.", "June deposits the register at court. The kitchen names stay sealed. The judge gives Ruth an independently certified copy."]
}

# Each choice determines where the authenticated original ends up.
const DISCLOSURES = [
	[["Return the brass counter to the Cellar", "Nell sets the counter beside the chalk. The next scorer turns it over and copies Len’s fish."], ["Lodge the counter with the clerk", "The clerk makes a rubbing for the Cellar and seals the original with Len’s score sheets."]],
	[["Give the seal to the kitchen", "Mara stamps the unpaid cooks’ receipts before she lets the seal out of her sight."], ["Ask the cashier for an impression", "The cashier brings his own wax. The chipped saint matches the figure on every relief cheque."]],
	[["Read the crew list on the quay", "An engineer hears his own name called as freight. He signs the margin beside Len."], ["Seal the carbon for the inspector", "The inspector counts two punches through one berth. She issues an order to preserve the ferry book."]],
	[["Show June her altered entry", "June draws a ring around the overwritten pound sign. She insists on signing the correction herself."], ["Send the entry to the relief hall", "Someone at the hall recognises her father’s handwriting beneath the word years. He was the bank’s copyist."]],
	[["Hang the two negatives together", "At shift change the street gathers around the panes. Six neighbours identify the same window."], ["Send a print to the laundry", "Ruth sends the print back against its negative. The chemist’s marks coincide. Hold them to the lamp and the water stands at two heights in the very same window."]],
	[["Enter the refusal in the minutes", "The next claimant points to the line in the minutes. For the first time the cashier has to give a stake back."], ["Ask the printer for a proof", "The printer pulls the missing line in fresh ink. Vale signs his name underneath the impression."]],
	[["Have the clerk read the tenth line", "The clerk reads witness aloud. One of the nine takes his hat off. Nobody asks the scorer to sit down."], ["Let the families keep the counterfoil", "The families pass it along the bench. The last to hold it is a girl who knows the scorer’s mark from home."]]
]

# Second public venues in a district have their own local final and signed exhibit.
const ANNEXES = {
	"boiler":["The Stoker’s Bench","moss","Furnace Token","The stoker set a token on the damper each night the cellar flooded. One bears tomorrow’s shift number."],
	"lock-in":["The Key Cupboard","edwin","Duplicate Cabinet Key","The locksmith filed two keys on the same blank. His invoice names the Palace as the second customer."],
	"carriage":["The Purser’s Cabin","ren","Cancelled Berth Ticket","A conductor punched this ticket twice. Held against the manifest, its two holes mark the same passenger."],
	"salon":["The Fitting Room","juno","Altered Cuff","A tailor unpicks the champion’s cuff. Inside, a laundry mark gives the address omitted from June’s invoice."],
	"penthouse":["The Linen Office","marnie","Blue Laundry Ticket","The blue ticket records who collected the Palace linen on the morning Ruth’s laundry went under."]
}

const ANNEX_RECEIPTS = {
	"boiler":["Leave the token on the shift board","The next stoker adds his own hours beneath the date."],
	"lock-in":["Ask the locksmith to fit the key","He opens the relief cabinet in front of the clerk. Inside lies a second wages book."],
	"carriage":["Send the ticket to the harbour office","The harbourmaster changes the passenger count in ink."],
	"salon":["Ask the tailor to testify","The tailor brings his order book. The Palace ordered that cuff before June qualified."],
	"penthouse":["Deliver the blue ticket to Ruth","Ruth recognises the van number. At the hearing she names the collector herself."]
}
