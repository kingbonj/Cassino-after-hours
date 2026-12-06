extends RefCounted

const Circuit = preload("res://scripts/circuit_inquiry.gd")
const PassingScenery = preload("res://scripts/travel_foreground.gd")
const Stage = preload("res://scripts/stage_layout.gd")
const PierLandscape = preload("res://scripts/pier_landscape.gd")

# Camera moves in units of the visible frame, keeping the shot full bleed at any aspect.
# Movement, heading, journey out, journey back.
const STREETS = {
	"cellar":[Vector2(.05,.18),"Down the copper steps","A boy on the top step deals three bottle tops to a friend. Below them, someone chalks up the evening’s first sweep.","Up by the street lamp, the boys are still arguing about who took the last top."],
	"billiards":[Vector2(.20,0),"Cycling to the Green Rail","Your front wheel scatters rain from the kerb. A cue cracks behind the green glass. In the barber’s window next door, a little slate gives the Cassino score.","The barber rubs out the score with his sleeve. The green reflection follows you halfway up the street."],
	"lock-in":[Vector2(-.14,.06),"The elevated train","From the rear platform you spot the turn by the railway cut. An apron hangs from a nail beneath the tracks. Turn there, the porter said. Voices carry through the brick before you see the door.","A goods train rattles overhead. On the far side of the arch, you can hear your own footsteps again."],
	"speakeasy":[Vector2(.13,.06),"The florist’s night bus","From the open top deck you spot the florist’s lamp. A delivery boy rolls the empty flower buckets aside. Warm air from a hidden staircase stirs the paper round the lilies.","The stair door clicks shut. The florist puts the lilies back across the threshold."],
	"carriage":[Vector2(.19,.015),"The Night Mail crossing","The rails run straight onto the ferry deck. A steward takes the carriage brake off, and the pier begins sliding past the windows.","The ferry noses against the home quay. A porter drops the gangway while the last scores are still passing from carriage to carriage."],
	"salon":[Vector2(.05,-.17),"A hansom to the Salon","The horse walks the last block. Rain ticks on the glass above the marble stairs. Halfway up, a seamstress swaps the score with a doorman pinning on his white gloves.","Someone has left a violet on the bottom stair. The lamps go out upstairs, one landing at a time."],
	"casino":[Vector2(-.22,.02),"A cab across the Palace forecourt","The cab rank is three deep. One driver stands on his running board, calling the score to the cars at the back.","The doorman folds his white gloves into his pocket. Down the rank the drivers are playing the last hand over again."],
	"penthouse":[Vector2(0,-.24),"The brass cage lift","The liftman closes the brass gate. The roofs drop away until the only lit windows level with yours belong to the Observatory.","Floor numbers tick backwards. At street level the liftman leans out to ask who took most spades."],
	"vault":[Vector2(-.06,.19),"Last bus to the Counting Room","The cashier gets off at your stop. Beyond the bus shelter she counts the landings by touch. At the last one she unlocks a door the colour of old pennies.","A clerk brings his lamp as far as the first landing. Above him the harbour air smells of salt again."],
	"scarlet_ring":[Vector2(.16,.035),"Along the quay to the Scarlet Ring","The boxing bell carries right across the water. At the red canopy, an usher takes the fight placard down and pins up the card draw.","Outside, the last few ticket holders are comparing their score slips under the quay lamps."],
	"host":[Vector2(.15,-.04),"The Host’s drive","The motor rolls through the gates with its lamps dipped. No one takes your coat until the driver has turned the car to face the street.","The driver holds the door, then takes the long way past the houses where people are still awake."],
	"service_stair":[Vector2(-.03,.24),"Beneath the quay","The keeper fits a narrow key under the handrail. Far below the quay, a clock strikes once more than it should.","Your hand finds the last iron rung. Above the quay wall the water keeps ordinary harbour time."],
	"tide_observatory":[Vector2(.06,-.13),"The keeper’s skiff","The keeper pulls for the causeway steps. The egg warms in your hand as the dome opens a hand’s breadth.","The keeper turns the last lamp landward. You follow its reflection across the causeway."]
}
const TRANSPORT = {
	"cellar":"foot", "boiler":"foot", "billiards":"cycle", "lock-in":"train",
	"speakeasy":"bus", "jazz":"tram", "carriage":"ferry", "salon":"hansom",
	"casino":"cab", "penthouse":"lift", "vault":"bus", "scarlet_ring":"foot", "host":"cab",
	"service_stair":"foot", "tide_observatory":"skiff"
}
const ROOM_PASSAGES = [
	["Bell unlatches the hatch behind the chalkboard. A second table waits beneath the joists.","Bell holds the hatch as you climb back past the running score."],
	["A porter wheels the linen cart aside. Through the staff passage the executive lamps burn green.","You take the staff passage back. The linen cart has moved exactly one door along."],
	["The navigator draws the chart curtain across the quay windows. Your chair is set beside the compass.","You duck under the chart curtain and catch the ferry lights through the glass."],
	["A clerk parts the archive grilles. Your footfalls raise dust from the runners between the files.","The grille catches behind you. The clerk sets the key back on its chain."],
	["The steward lifts a panel in the dance floor. Down the short flight, the music above is all bass.","On the last rung you feel the band keeping time through the boards."],
	["You pass the counters after hours. At the claims window a single desk lamp burns.","The claims clerk shades her lamp so you can find the passage back."],
	["The usher threads between empty benches and opens the witness door with both hands.","The benches stand empty again. Your coat brushes the rail on the way out."]
]
const ANNEX_PASSAGES = {
	"boiler":["Follow the steam line past the coal scales to the stoker’s bench.","The stokers part to let you back through with the changing shift."],
	"lock-in":["The locksmith takes you past a hundred hanging keys. Only the last hook is empty.","The locksmith closes the cupboard and hangs the last key on its hook."],
	"carriage":["Duck under the chain on the ferry deck. The purser has cleared the berth tickets from his cabin table.","Outside the cabin the deck moves underfoot. The porter offers you the rail."],
	"salon":["The tailor raises the fitting-room curtain. Pins glitter around the baize like shavings of silver.","The curtain drops behind you. A hem rustles against the boards."],
	"penthouse":["A maid takes the service lift up one floor and lets you through the linen press.","You ride back down among the folded sheets and their blue laundry tickets."]
}

static func venue_cue(site: String) -> String:
	return "vault" if site == "scarlet_ring" else site

static func table_cue(duel: Dictionary, fallback: String) -> String:
	if duel.get("tide", -1) == 3:
		return "observatory_dance" if int(duel.get("round_index", 0)) < 3 else "observatory_march"
	if duel.get("room", -1) == 6 and fallback == "private_6" and duel.get("restricted", false):
		return "witness_hearing"
	return fallback

static func destination(game, venue_override := {}) -> Dictionary:
	if game.Ladder.at_asylum(game) or venue_override.get("id","") == "asylum":
		return game.Asylum.ROUTE.merged({"interior":game.Asylum.PRIVATE},true)
	var venue: Dictionary = game.venue() if venue_override.is_empty() else venue_override
	var site: String = venue.id
	var title: String = venue.name
	var key := site
	var passage := []
	var music := venue_cue(site)
	var interior := ""
	var approach := ""
	var fate := ""
	var duel: Dictionary = game.state.get("visitor_duel",{}) if venue_override.is_empty() else {}
	if not duel.is_empty():
		music = "private_%d" % Circuit.district(site)
		interior = "res://assets/generated/venue_" + site + ".png"
	if duel.has("town") or duel.has("local_town"): return game.Town.route(duel.get("town",duel.get("local_town","")))
	if duel.get("club_challenge",false):
		return {"site":"asylum","transport":"foot","indoors":true,"approach":game.Asylum.CLUB,"name":"The Asylum · At the rail","key":"asylum_rail","interior":game.Asylum.CLUB,"music":game.Asylum.ROUTE.music,"passage":[],"fate":""}
	if duel.has("asylum"):
		return {"site":"asylum","transport":"foot","indoors":true,"approach":game.Asylum.CLUB,"name":"The Asylum · Private gallery","key":"asylum_gallery","interior":game.Asylum.PRIVATE,"music":"private_3","passage":["The porter draws the velvet rope aside.","Below the gallery the dancers are calling for another tune."],"fate":""}
	elif duel.has("friendly"):
		var choice: Dictionary = duel.friendly
		title = choice.title
		if choice.has("room"):
			music = "annex_" + str(choice.annex) if choice.has("annex") else "private_%d" % choice.room
			interior = "res://assets/art/rooms/" + music + ".png"
			approach = "res://assets/art/journeys/" + music + "_hd.png"
		key = "friendly_" + site
		passage = ["The dealer sets out a clean pack.","The house table is still busy as you get up."]
	elif duel.has("tide"):
		var index: int = duel.tide
		key = "fragment_%d" % index
		if index == 3 and duel.round_index == game.Tide.FIELD.size()-1 and not game.state.result.is_empty():
			fate = game.Tide.book(game).fate
		if index >= 2:
			site = "tide_observatory" if index == 3 else "service_stair"
			title = "The Tide Observatory" if index == 3 else "The Keeper’s Stair"
			interior = "res://assets/art/tide_clock.png" if index == 3 else "res://assets/art/keeper_stair.png"
		else:
			passage = ["The last chairs go up. %s is waiting by the tradesmen’s door." % game.duel_opponent().name,"The tradesmen’s door swings shut. Your footsteps carry across the empty street."]
			title += " · After hours"
	elif duel.has("room"):
		var index: int = duel.room
		var annex: String = duel.get("annex",duel.get("local_qualifier",""))
		title = Circuit.ROOMS[index][0] if annex.is_empty() else Circuit.ANNEXES[annex][0]
		passage = ROOM_PASSAGES[index] if annex.is_empty() else ANNEX_PASSAGES[annex]
		music = "private_%d" % index if annex.is_empty() else "annex_" + annex
		key = music
		interior = "res://assets/art/rooms/" + music + ".png"
		approach = "res://assets/art/journeys/" + music + "_hd.png"
		if not duel.restricted: title += " · Qualifier"
		if duel.get("perspective",-1) >= 0: title = Circuit.PERSPECTIVES[index][1]
	elif duel.has("variant"):
		var spec: Array = game.Evenings.INVITES[duel.variant]
		title = spec[2]
		key = "invitation_" + str(duel.variant)
		passage = ["At %s, %s waves you through to a table set for two." % [venue.name,game.duel_opponent().name],"%s sees you to the door. Outside, the public scores are still posted under the lamp." % game.duel_opponent().name]
	elif duel.get("from_home", false):
		title = "Above the Asylum" if game.Asylum.partner(game) else "Your apartment"
		key = "apartment_cards"
		interior = game.Asylum.SUITE if game.Asylum.partner(game) else "res://assets/art/apartment.png"
	elif not duel.is_empty():
		title = game.duel_opponent().name + " · Private table"
		key = "guest_" + duel.get("guest",duel.get("id",""))
		passage = ["Your opponent draws back the screen. The house has kept the little side table free.","The screen falls back into place. The noise from the main room comes up again."]
	var route := {"transport":TRANSPORT[site],"site":site,"key":key,"name":title,"passage":passage,"music":table_cue(duel, music),"interior":interior,"fate":fate,"stay_at_table":duel.get("friendly",{}).get("public",false)}
	if not approach.is_empty():
		route.approach = approach
		route.camera = Vector2(-.08,.16) if key.begins_with("annex") else Vector2(.11,.08)
	return route

# The last street, the climb to the player's door, then the room they can explore.
# A private-table rematch instead dissolves straight back into the suspended venue.
static func arrival(parent: Control, route: Dictionary, public_site: String, home: bool, duration: float, has_prelude: bool) -> Tween:
	if not has_prelude:
		var departure := Stage.backdrop(parent)
		departure.name = "LastLook"
		var source: String = route.interior
		if source.is_empty():
			source = "res://assets/generated/venue_" + route.site + ".png"
		departure.texture = load(source)
		if route.site == "sunset_pier":
			PierLandscape.dress(departure,true,route.get("moonlit",false))
		else:
			Stage.animate_room(departure,source.get_file().get_basename() if route.key.begins_with("town_") else route.site,true)
	var landing: TextureRect
	var doorway: ShaderMaterial
	if home and not route.get("asylum_home",false):
		landing = Stage.backdrop(parent)
		landing.name = "ApartmentLanding"
		landing.texture = load("res://assets/art/apartment_landing.png")
		doorway = ShaderMaterial.new()
		doorway.shader = preload("res://shaders/apartment_landing.gdshader")
		doorway.set_shader_parameter("room",preload("res://assets/art/apartment.png"))
		landing.material = doorway
	var interior := Stage.backdrop(parent)
	interior.name = "ApartmentArrival" if home else "PublicTableArrival"
	if home:
		interior.texture = load(preload("res://scripts/asylum.gd").SUITE) if route.get("asylum_home",false) else preload("res://assets/art/apartment.png")
	else:
		interior.texture = load("res://assets/generated/venue_" + public_site + ".png")
		Stage.animate_room(interior,public_site,true)
	var travel_fraction := minf(duration / 7.0, 1.0)
	var advance := func(t: float):
		if landing:
			landing.modulate.a = smoothstep(.30 if has_prelude else .10,.48 if has_prelude else .27,t)
			doorway.set_shader_parameter("opened",smoothstep(.55,.84,t))
			var climb := travel_fraction * smoothstep(.32 if has_prelude else .14,.82,t)
			landing.anchor_left = -.16 * climb
			landing.anchor_right = 1.0 + .17 * climb
			landing.anchor_top = -.11 * climb
			landing.anchor_bottom = 1.0 + .22 * climb
		interior.modulate.a = smoothstep(.81,.97,t) if landing else smoothstep(.24,.83,t)
	advance.call(0.0)
	var journey := parent.create_tween()
	journey.tween_method(advance,0.0,1.0,duration)
	return journey

# Show the last stretch on a return visit at the original camera speed.
static func camera_progress(t: float, duration: float) -> float:
	return 1.0 - (1.0 - smoothstep(0.0,1.0,t)) * minf(duration / 7.0,1.0)

static func panorama(view: Control, picture: TextureRect, duration: float) -> Tween:
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pan := func(t: float):
		var aspect := picture.texture.get_size().aspect()
		var overhang := maxf(view.size.x*.042, view.size.y * aspect - view.size.x)
		var distance := overhang * camera_progress(t,duration)
		picture.offset_left = -distance
		picture.offset_right = overhang - distance
	pan.call(0.0)
	var ride := view.create_tween()
	ride.tween_method(pan,0.0,1.0,duration)
	return ride

static func shot(parent: Control, route: Dictionary, duration: float, weather: Callable) -> Tween:
	var site: String = route.site
	var frame := Control.new()
	parent.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := Stage.backdrop(frame)
	picture.name = "DestinationApproach"
	var spec: Array = STREETS.get(site,[])
	if route.has("approach"):
		picture.texture = load(route.approach)
	elif route.get("indoors",false):
		picture.texture = load("res://assets/generated/venue_" + site + ".png")
	elif site in ["boiler","jazz"]:
		picture.texture = load("res://assets/art/boiler_walk.png" if site == "boiler" else "res://assets/art/tram_street.png")
	elif not spec.is_empty():
		picture.texture = load("res://assets/art/journeys/" + site + ".png")
	else:
		picture.texture = load(route.interior if not route.interior.is_empty() else "res://assets/art/title_harbour.png")
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if site == "sunset_pier":
		PierLandscape.dress(picture,true,route.get("moonlit",false))
		# Track gently along the planks as the float and water come into view.
		var drift := func(t: float):
			var offset := camera_progress(t,duration) * .06
			picture.anchor_left = -.065 + offset
			picture.anchor_right = 1.005 + offset
			picture.anchor_top = -.035
			picture.anchor_bottom = 1.035
		drift.call(0.0)
		var walk := frame.create_tween()
		walk.tween_method(drift,0.0,1.0,duration)
		return walk
	var glints := ShaderMaterial.new()
	glints.shader = preload("res://shaders/journey_lights.gdshader")
	glints.set_shader_parameter("phase", float(STREETS.keys().find(site)))
	if not route.has("approach") and not route.get("indoors",false) and site in ["carriage","tide_observatory","service_stair","cellar"]:
		glints.set_shader_parameter("waterline", {"carriage":.56,"tide_observatory":.72,"service_stair":.84,"cellar":.39}[site])
		glints.set_shader_parameter("water_left", {"carriage":.64,"cellar":.74}.get(site,0.0))
	glints.set_shader_parameter("stars",site == "tide_observatory")
	picture.material = glints
	var mode: String = route.transport
	if site not in ["vault","penthouse","service_stair"] and not route.get("indoors",false):
		weather.call(false,frame)
	var scenery := PassingScenery.new()
	scenery.mode = mode
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(scenery)
	scenery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vehicle := TextureRect.new()
	vehicle.name = "PassengerView"
	frame.add_child(vehicle)
	vehicle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vehicle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vehicle.stretch_mode = TextureRect.STRETCH_SCALE
	vehicle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if mode == "tram":
		vehicle.texture = load("res://assets/art/tram_interior.png")
	else:
		vehicle.texture = load("res://assets/art/journeys/transport/" + mode + ".png")
	if mode in ["skiff","hansom"]:
		var passenger := ShaderMaterial.new()
		passenger.shader = preload("res://shaders/travel_passenger.gdshader")
		passenger.set_shader_parameter("rowing",mode == "skiff")
		passenger.set_shader_parameter("horse",mode == "hansom")
		vehicle.material = passenger
	var inner: TextureRect
	if not route.interior.is_empty() and route.get("approach","") != route.interior:
		inner = Stage.backdrop(frame)
		inner.texture = load(route.interior)
		inner.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		Stage.animate_room(inner, route.interior.get_file().get_basename().trim_prefix("venue_"), true)
	var vector: Vector2 = route.get("camera",Vector2(.12,0) if spec.is_empty() else spec[0])
	var pan := func(t: float):
		var camera := camera_progress(t,duration)
		scenery.progress = camera
		scenery.queue_redraw()
		pose_vehicle(vehicle,frame.size,mode,t,duration)
		if inner:
			inner.modulate.a = smoothstep(.38,.78,t)
			inner.anchor_left = -.025 - .045*camera
			inner.anchor_right = 1.025 + .045*camera
			inner.anchor_top = -.025 - .03*camera
			inner.anchor_bottom = 1.025 + .03*camera
		var drift := vector * (camera-.5)
		var extra := Vector2(.05,.05) + vector.abs()*.5
		if mode == "ferry": drift.y += .008*sin(t*duration*TAU*.28)
		var push := .035*camera if route.has("camera") or site in ["host","service_stair","tide_observatory","cellar"] else 0.0
		picture.anchor_left = -extra.x + drift.x - push
		picture.anchor_right = 1.0 + extra.x + drift.x + push
		picture.anchor_top = -extra.y + drift.y - push
		picture.anchor_bottom = 1.0 + extra.y + drift.y + push
	pan.call(0.0)
	var ride := frame.create_tween()
	ride.tween_method(pan,0.0,1.0,duration)
	return ride

static func pose_vehicle(vehicle: TextureRect, frame: Vector2, mode: String, t: float, duration: float) -> void:
	var wave := t*duration*TAU
	var sway := Vector2.ZERO
	var tilt := 0.0
	if vehicle.material:
		vehicle.material.set_shader_parameter("stride",wave*(.55 if mode == "skiff" else 1.1))
	var width := frame.x*1.10
	var centre := .50
	var height_limit := .60 if mode in ["train","ferry","skiff"] else .47
	match mode:
		"foot":
			width = minf(frame.x*.33,frame.y*.62)
			centre = 1.0 - width*.47/frame.x
			sway = Vector2(4*sin(wave*.87),7*cos(wave*1.74))
			tilt = .035*sin(wave*.87)
		"cycle":
			width = frame.x*1.045
			sway = Vector2(8*sin(wave*.93),4*absf(sin(wave*1.86)))
			tilt = .023*sin(wave*.93)
		"ferry","skiff":
			sway = Vector2(5*sin(wave*.40),7*sin(wave*.55))
			tilt = .018*sin(wave*.36)
			if mode == "skiff": width = minf(frame.x*.86,frame.y*1.8)
		"hansom":
			sway = Vector2(3*sin(wave*1.1),7*absf(sin(wave*1.1)))
			tilt = .009*sin(wave*1.1)
		"tram":
			height_limit = 1.04
			sway.y = 2*sin(wave*1.7)
		"lift":
			sway.y = 2*cos(wave*.7)
		_:
			sway = Vector2(2*sin(wave*.7),3*sin(wave*1.7)+sin(wave*3.8))
			tilt = .007*cos(wave*.72)
	var ratio := vehicle.texture.get_size().aspect()
	var height := width/ratio
	if mode in ["tram","lift","cab","hansom"]:
		width = maxf(width,(frame.y+18)*ratio)
		height = width/ratio
		# Keep the window pillars in shot while framing the road above the dashboard.
		height_limit = .88 if mode != "tram" else 1.02
	elif mode == "foot":
		height_limit = .43
	vehicle.size = Vector2(width,height)
	vehicle.pivot_offset = Vector2(width*.5,height)
	var settle := smoothstep(.78,1.0,t)
	vehicle.rotation = tilt*(1.0-settle)
	var shown := minf(height,frame.y*height_limit)
	if mode in ["tram","lift","cab","hansom"]:
		shown = maxf(frame.y+13,height*.88)
	vehicle.position = Vector2(frame.x*centre-width*.5,frame.y-shown+9) + sway*(1.0-settle)
