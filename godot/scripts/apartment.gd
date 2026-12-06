extends RefCounted

const Rumours = preload("res://scripts/rumours.gd")
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const Loot = preload("res://scripts/collectibles.gd")
const Talks = preload("res://scripts/evening_conversations.gd")
const Gazette = preload("res://scripts/harbour_gazette.gd")
const MapActivities = preload("res://scripts/map_activities.gd")
const Journeys = preload("res://scripts/journeys.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const PlayerSheet = preload("res://scripts/campaign_player_sheet.gd")
const ROOM := preload("res://assets/art/apartment.png")
const SUITE_GLASS := preload("res://assets/art/masks/asylum_suite_glass.png")
const ENVELOPE := preload("res://assets/art/threshold_envelope.png")
const DOOR_KNOCK := preload("res://assets/audio/foley/apartment_knock.wav")
const LOFT := preload("res://assets/art/sail_loft.png")
const Week = preload("res://scripts/harbour_week.gd")
const Fishing = preload("res://scripts/pier_fishing.gd")
const FestivalArt = preload("res://scripts/festivals.gd")
const TownView = preload("res://scripts/harbour_visits_view.gd")
const PIER = preload("res://assets/art/sunset_pier_observation.png")
const PierLandscape = preload("res://scripts/pier_landscape.gd")
const QUAY = preload("res://assets/art/oil_quay.png")
const BOSSA = preload("res://assets/audio/pier_bossa.mp3")
const PLATE_PATH := "res://assets/art/pier_species.png"
const MAP := preload("res://assets/art/harbour_street_plan_hd.png")
const Survey = preload("res://scripts/street_survey.gd")
const VENUE_SPRITES_PATH := "res://assets/art/map_venues.png"
const SPRITE_ORDER := ["cellar", "boiler", "billiards", "lock-in", "speakeasy", "jazz", "carriage", "salon", "casino", "penthouse", "vault", "host"]
const FESTIVAL_SPRITES := "res://assets/art/festivals/map_festival_landmarks.png"
const FESTIVAL_SPRITE_ORDER := ["big_top","floating_exchange","frost_baths","blackwater_railway","tallow_stage","lantern_cinema","low_water_pavilion","cable_house","last_oil"]
const CLOTHES_PATH := "res://assets/art/wardrobe_atelier.png"
const WARDROBE_ROW_EDGES := [0,207,417,624,833,1035,1254]
static var wardrobe_sheet: Image
static var wardrobe_sprites := {}
const GOLD := Color("#edc279")
const PAPER := Color("#f5e6c8")
const INK := Color("#141c28f4")
const PRINT_INK := Color("#292621")
const PRINT_RED := Color("#78372b")
const NEWSPRINT := Color("#e1d5b8")
const PRESS_HEADLINE = preload("res://assets/art/DejaVuSerif-Bold.ttf")
const PRESS_BODY = preload("res://assets/art/DejaVuSerif.ttf")
const STATIONS := ["WQAY · Quayside Rag", "WCCR · Circuit Wire", "WALT · Midnight Waltzes"]
const RADIO_RECORDS := [
	["quayside", "quayside_band", "quayside_late"],
	["circuit_wire", "wire_band", "wire_late"],
	["midnight_waltz", "waltz_band", "waltz_late"]
]
const CODA = preload("res://assets/audio/orleans_coda.wav")
var radio_coda := false
var radio_side := [0, 0, 0]
var map_departure := {}
var map_return := Callable()
var homecoming_pending := false

# The street plan is a 960 by 600 survey. Each point marks the base of the building.
const ADDRESSES := {
	"cellar": Vector2(143,400), "boiler": Vector2(138,291), "billiards": Vector2(327,226),
	"lock-in": Vector2(402,423), "speakeasy": Vector2(145,176), "jazz": Vector2(321,304),
	"carriage": Vector2(574,160), "salon": Vector2(622,351), "casino": Vector2(389,141),
	"penthouse": Vector2(761,157), "vault": Vector2(821,306), "host": Vector2(795,420)
}

var front: Control
var game: CassinoCampaign
var club := preload("res://scripts/asylum_view.gd").new()

func nightclub() -> void:
	if not game.Asylum.discovered(game): return
	if game.Asylum.barred(game) or game.Asylum.hostility_bar(game):
		notice="The porter has your photograph. The Asylum door is closed to you."
		map(0)
		return
	club.owner_ref = weakref(self)
	if front.current == "home_map":
		walk(true,club.floor_page,game.Asylum.ROUTE)
	else:
		club.floor_page()

func leave_nightclub() -> void:
	open_travel_map(game.Asylum.ROUTE,false,club.floor_page)

func open_travel_map(route := {}, homecoming := false, back := Callable()) -> void:
	map_return = back
	map_departure = route
	homecoming_pending = homecoming
	map(0)

func close_map() -> void:
	if map_return.is_valid():
		var back := map_return
		map_return = Callable()
		map_departure = {}
		back.call()
	else:
		map_apartment()

func map_apartment() -> void:
	map_return = Callable()
	var source := map_departure
	map_departure = {}
	homecoming_pending = false
	if source.is_empty(): room()
	else: walk(false,room,source)

var broadcast_start := 0
var notice := ""
var finish_walk: Callable

const HARBOUR_NOTE := "If you fancy seeing more of the harbour, the bartenders know where their regulars go after closing. I’ve left their names in your journal under Threads → People to ask. If you’ve come for the cards, go straight to your seat. The names will keep."

func setup(owner: Control, campaign: CassinoCampaign) -> void:
	front = owner
	if game != campaign:
		radio_coda = false
		map_return = Callable()
		finish_walk = Callable()
		map_departure = {}
		homecoming_pending = false
	game = campaign
	game.begin_campaign_session()
	if game.Asylum.uses_blood_supply(game) and not game.apartment().mail.has("night_dispensary"):
		game.Asylum.feed_age(game)
		game.apartment().mail.night_dispensary = ["Ward Seven · A card from the night porter","Use the hatch marked NIGHT DISPENSARY. Bring no money. The first ration is ready now. After that, call once every seven nights. Feeding adds one Cassino point to your next campaign game. After seven nights without blood you earn half the usual credits. After fourteen you must feed before taking a seat. The hatch is open even when the ward is closed. Find Ward Seven on the World Map."]
	if not front.soundtrack.finished.is_connected(next_record):
		front.soundtrack.finished.connect(next_record)
	notice = ""
	if game.itinerary().get("filed_final", false):
		notice = "Circuit cleared. Choose another unlocked deck on the map, or return to any table."
	if game.story_available():
		if game.tailor_progress() == 0 and not game.apartment().mail.has("local_introductions"):
			game.apartment().mail.local_introductions = ["A note on the harbour", HARBOUR_NOTE+" — "+game.Company.guide(game)]
		game.Overseas.sync(game)
		game.deliver_case_post()
		game.Tide.refresh(game)
		game.Evenings.deliver(game)
		game.Company.refresh(game)
		game.Company.file_door_promises(game)
		game.Evening.start_fixture(game)
		var mailbox: Dictionary = game.apartment().mail
		var rooms: Dictionary = game.circuit_file().rooms
		for index in rooms:
			var spec: Array = game.Circuit.ROOMS[int(index)]
			var key := "invite_%s_%s" % [game.state.color, index]
			if rooms[index].get("invited", false) and not mailbox.has(key):
				var sponsor: String = rooms[index].get("sponsor","")
				var greeting := "%s put your name on the list." % game.statements.witness_name(game,sponsor) if sponsor != "" else "Your name is on the list."
				mailbox[key] = ["Private invitation · " + str(spec[0]), greeting + " The listed stake is %d credits. The doorman has your name in the case file on the %s circuit." % [spec[2], game.color(game.state.color).name]]
	commit()

func commit() -> bool:
	if game.save() == OK:
		if is_instance_valid(front.ui) and front.ui.has_node("TrackedObjective"):
			refresh_tracker_for_page.call_deferred(weakref(front.ui))
		return true
	notice = "Could not save this career. Check free space and try again."
	return false

func canvas(id: String, image: Texture2D) -> void:
	front.page(id, "harbour", 0.42, image == PIER)
	Emphasis.ItemNames.bind_context(front.ui,game)
	var venue_scene := id.begins_with("home_ladder_") and (image.resource_path.begins_with("res://assets/generated/venue_") or image.resource_path == game.Asylum.PRIVATE)
	var room_key := image.resource_path.get_file().get_basename()
	if image == PIER:
		if front.soundtrack.stream != BOSSA:
			front.soundtrack.stop()
			front.soundtrack.stream = BOSSA
		front.play_music()
		front.soundtrack.volume_db -= 5
	elif venue_scene:
		var cue: String = "jazz" if image.resource_path == game.Asylum.PRIVATE else Journeys.venue_cue(room_key.trim_prefix("venue_"))
		var track: AudioStream = load("res://assets/audio/%s.ogg" % cue)
		if front.soundtrack.stream != track:
			front.soundtrack.stop()
			front.soundtrack.stream = track
			track.loop = true
		front.play_music()
	elif image.resource_path.begins_with("res://assets/art/harbour_visits/"):
		var site := image.resource_path.get_file().get_basename()
		var path := "res://assets/audio/%s.ogg" % game.Town.music(site)
		if front.soundtrack.stream == null or front.soundtrack.stream.resource_path != path:
			front.soundtrack.stream = load(path)
		front.play_music()
	elif id.begins_with("home_asylum"):
		club.owner_ref = weakref(self)
		club.music()
	elif image == LOFT: front.soundtrack.stop()
	elif id in ["home_tide_site","home_ladder_tide"]:
		var cue := preload("res://assets/audio/observatory_march.ogg") if id == "home_ladder_tide" else preload("res://assets/audio/private_3.ogg")
		if front.soundtrack.stream != cue: front.soundtrack.stream = cue
		front.play_music()
	else: tune()
	front.background.texture = load(game.Asylum.SUITE) if image == ROOM and game.Asylum.partner(game) else image
	front.background.material = null
	var painting: TextureRect = front.background
	front.tint_layer.color = Color.TRANSPARENT
	var night_pier := image==PIER and game.Asylum.turned(game)
	if image==PIER and is_instance_valid(front.pier_audio): front.pier_audio.night(night_pier)
	if image == PIER:
		PierLandscape.dress(painting,front.settings.values.motion,night_pier)
	elif venue_scene or image.resource_path.begins_with("res://assets/art/harbour_visits/"):
		painting.set_meta("animated_room","-")
		preload("res://scripts/stage_layout.gd").animate_room(painting,room_key.trim_prefix("venue_"),front.settings.values.motion)
		if painting.material is ShaderMaterial and id in ["home_ladder_fixture","home_ladder_closing"]:
			painting.material.set_shader_parameter("foyer",front.settings.values.motion)
	elif (image in [QUAY,ROOM,LOFT] or id.begins_with("home_asylum")) and front.settings.values.motion:
		var lamplight := ShaderMaterial.new()
		lamplight.shader = preload("res://shaders/room_life.gdshader")
		lamplight.set_shader_parameter("source", Vector2(.5,.20) if image == LOFT else Vector2(.32,.42))
		lamplight.set_shader_parameter("second", Vector2(.64, .44))
		painting.material = lamplight
	elif image == MAP:
		var chart := Survey.new()
		chart.texture = MAP
		chart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		chart.size = Vector2(960,600)
		chart.name = "StreetSurvey"
		chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		front.ui.add_child(chart)

	if id != "home_asylum_embrace":
		refresh_tracker_for_page.call_deferred(weakref(front.ui))
	front.room_weather.mix(painting.texture.resource_path.get_file().get_basename(),game.apartment().night,front.settings.effects_db(),not front.settings.values.effects_muted and front.settings.values.effects > 0)
	if image == ROOM:
		weather(true)
		var ledger := game.Evening.book(game)
		if ledger.has("wire_deadline") and not ledger.has("final"):
			watch_wire()

func watch_wire() -> void:
	var ledger := game.Evening.book(game)
	var timer := Timer.new()
	timer.wait_time = .2
	front.ui.add_child(timer)
	timer.timeout.connect(func():
		var left := float(ledger.wire_deadline) - Time.get_unix_time_from_system()
		if left <= 1.2 and left > 0 and not ledger.has("upstairs_cheer"):
			ledger.upstairs_cheer = true
			play_outside(preload("res://assets/audio/foley/crowd_outside.wav"),-17)
		if left <= 0:
			timer.stop()
			game.Evening.finish_fixture(game)
			commit()
			broadcast_start = Time.get_ticks_msec()
			if front.current == "home_radio": radio()
	)
	timer.start()

func weather(interior: bool, area: Control = null, surface := "foot") -> void:
	if not game.Evening.raining(game): return
	var heavy := posmod(int(game.apartment().night),4) == 2
	if front.settings.values.motion:
		var suite: bool = interior and front.background.texture.resource_path == game.Asylum.SUITE
		var sky: Control
		if suite:
			# Crop the mask exactly like the room painting so the panes stay aligned on resize.
			var glass := TextureRect.new()
			glass.texture = SUITE_GLASS
			glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			glass.stretch_mode = front.background.stretch_mode
			glass.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sky = glass
		else:
			sky = ColorRect.new()
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky.size = Vector2(960,600)
		var rain := ShaderMaterial.new()
		rain.shader = preload("res://shaders/night_rain.gdshader")
		rain.set_shader_parameter("window_only",interior)
		rain.set_shader_parameter("use_glass_mask",suite)
		rain.set_shader_parameter("heavy",heavy)
		sky.material = rain
		if area:
			area.add_child(sky)
			sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			front.ui.add_child(sky)
			preload("res://scripts/stage_layout.gd").cover_viewport(sky)
	if interior or front.settings.values.effects_muted or front.settings.values.effects == 0: return
	var glass := preload("res://assets/audio/foley/window_rain.wav")
	var tin := preload("res://assets/audio/foley/rain_on_tin.wav")
	match surface:
		"arches": play_weather(preload("res://assets/audio/foley/rain_downpipe.wav"),-12)
		"train","tram": play_weather(tin,-14)
		"hansom","cab": play_weather(glass,-14)
		"ferry","skiff": play_weather(preload("res://assets/audio/foley/rain_on_water.wav"),-12)
		_: play_weather(preload("res://assets/audio/foley/rain_outside.wav"),-11 if heavy else -15)

func play_weather(sample: AudioStreamWAV, attenuation: float) -> void:
	play_outside(sample, attenuation, FrontSettings.WEATHER_BUS)

func play_outside(sample: AudioStreamWAV, attenuation: float, bus := &"Master") -> void:
	if front.settings.values.effects_muted or front.settings.values.effects == 0: return
	var sound := AudioStreamPlayer.new()
	sound.stream = sample
	sound.bus = bus
	sound.volume_db = front.settings.effects_db()+attenuation
	front.ui.add_child(sound)
	sound.finished.connect(sound.queue_free, CONNECT_ONE_SHOT)
	sound.tree_exiting.connect(func():
		sound.stop()
		sound.stream = null,CONNECT_ONE_SHOT)
	sound.play()

# Keep the passengers and wooden end posts proportional as the central window widens.
func tram_scene(duration: float, carry_case: bool) -> Tween:
	var view := Control.new()
	front.ui.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.clip_contents = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var street := TextureRect.new()
	view.add_child(street)
	street.texture = load("res://assets/art/tram_street.png")
	street.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	street.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	street.mouse_filter = Control.MOUSE_FILTER_IGNORE
	street.anchor_bottom = 1.0
	var ride := Journeys.panorama(view,street,duration)
	weather(false,view,"tram")
	var carriage := NinePatchRect.new()
	view.add_child(carriage)
	carriage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carriage.texture = load("res://assets/art/tram_interior.png")
	carriage.region_rect = Rect2(20,40,1546,880)
	carriage.patch_margin_left = 600
	carriage.patch_margin_right = 130
	var instrument: Control
	if carry_case:
		instrument = Control.new()
		instrument.name = "TrumpetCase"
		instrument.mouse_filter = Control.MOUSE_FILTER_IGNORE
		instrument.size = Vector2(440,220)
		instrument.pivot_offset = instrument.size / 2
		instrument.rotation = deg_to_rad(5)
		front.ui.add_child(instrument)
		var shade := GradientTexture2D.new()
		shade.fill = GradientTexture2D.FILL_RADIAL
		shade.fill_from = Vector2(0.5,0.5)
		shade.fill_to = Vector2(1.0,0.5)
		shade.gradient = Gradient.new()
		shade.gradient.offsets = PackedFloat32Array([0.0,0.68,1.0])
		shade.gradient.colors = PackedColorArray([Color("#160e12ed"),Color("#1b1014be"),Color("#21121400")])
		var shadow := TextureRect.new()
		shadow.texture = shade
		shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow.size = Vector2(436,50)
		shadow.position = Vector2(5,186)
		shadow.rotation = deg_to_rad(-8)
		instrument.add_child(shadow)
		var leather: TextureRect = front.picture(load("res://assets/art/trumpet_case.png"),Rect2(Vector2.ZERO,instrument.size))
		leather.reparent(instrument,false)
		leather.modulate = Color("#e2c8b3")
	var layout := func():
		var zoom := view.size.y / carriage.region_rect.size.y
		carriage.scale = Vector2.ONE * zoom
		carriage.size = Vector2(view.size.x / zoom,carriage.region_rect.size.y)
		if instrument:
			instrument.scale = Vector2.ONE * zoom
			# Seat the case on the cushion just behind the stitched front lip.
			instrument.position = Vector2(view.size.x * 0.68,view.size.y * 0.894) - instrument.pivot_offset
	view.resized.connect(layout)
	layout.call()
	return ride

func travel_caption(control: Control, at_top: bool) -> void:
	var area := Rect2(control.position,control.size)
	control.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if at_top else Control.PRESET_CENTER_BOTTOM)
	control.position = Vector2((front.ui.size.x - 960) / 2 + area.position.x,area.position.y if at_top else front.ui.size.y - 600 + area.position.y)
	control.size = area.size

func depart() -> void:
	if front.current not in ["home_map","home_map_reserved"]: return
	if game.story_available():
		game.state.awaiting_seat = true
		if not game.match_in_progress() and game.state.result.is_empty() and not game.state.get("rare_guest","").is_empty():
			game.state.guest_arrival = 0
	var route := Journeys.destination(game)
	if route.key=="apartment_cards": front.launch(game)
	else: walk(true,func(): front.launch(game),route)

func walk(outbound: bool, arrive: Callable, route: Dictionary) -> void:
	if front.world_map_visible(): preload("res://scripts/campaign_lessons.gd").learnt(game,"map")
	var site: String = route.site
	var tram: bool = route.key == "jazz"
	var arches: bool = route.key == "boiler"
	var on_arrival := func():
		if not outbound and arches and not route.has("return_to"):
			game.Evening.homecoming(game)
			commit()
		arrive.call()
	if not front.settings.values.motion:
		on_arrival.call()
		return
	var ledger := game.BlueNote.book(game) if tram else game.Evening.book(game) if arches else game.apartment().get_or_add("journeys",{}).get_or_add(route.key,{}) as Dictionary
	var key := "outbound" if outbound else "homeward"
	var trips := int(ledger.get(key,0))
	var duration := 2.4 if trips > 0 else 7.0
	ledger[key] = trips+1
	front.page("home_walk","harbour")
	front.ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	front.ui.clip_contents = true
	front.background.hide()
	front.tint_layer.color = Color.BLACK
	front.soundtrack.stop()
	var tween: Tween
	var heading: String
	var line: String
	var street: Array = Journeys.STREETS.get(site,[])
	if tram:
		heading = "The Blue Note tram"
		line = game.BlueNote.travel_line(game,outbound,trips)
	elif arches:
		heading = "Under the railway arches"
		line = game.Evening.travel_line(game,outbound,trips)
	elif route.passage.is_empty():
		heading = street[1]
		line = street[2 if outbound else 3]
	else:
		heading = route.name
		line = route.passage[0 if outbound else 1]

	if not outbound:
		var returning_home := not route.has("return_to")
		heading = "The stairs to your apartment" if returning_home else "Returning · " + str(route.return_to)
		var case_on_tram: bool = tram and ledger.get("recovered",false) and not game.apartment().mail.has("blue_programme")
		if case_on_tram:
			tram_scene(duration,true)
		route = route.duplicate()
		route.asylum_home = returning_home and game.Asylum.partner(game)
		if route.asylum_home:
			heading = "Upstairs at the Asylum"
			line = "The last set is still playing. The porter holds the lift for you."
		tween = Journeys.arrival(front.ui,route,game.venue().id,returning_home,duration,case_on_tram)
		if site == "tide_observatory":
			match route.fate:
				"Daybreak": line = "Daylight touches the brass dome. For the first time you can see the steps all the way to the town."
				"Drowned": line = "The lamps burn under black water. The keeper draws the boat up to the last dry step."
	elif tram:
		tween = tram_scene(duration,false)
		play_outside(preload("res://assets/audio/foley/tram_bell.wav"),-11)
	elif arches:
		var picture: TextureRect = front.picture(load("res://assets/art/boiler_walk.png"),Rect2())
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tween = Journeys.panorama(front.ui,picture,duration)
		weather(false,front.ui,"arches")
	else:
		tween = Journeys.shot(front.ui,route,duration,weather.bind(route.transport))
	if not arches and not front.settings.values.music_muted and front.settings.values.music > 0:
		var club := AudioStreamPlayer.new()
		club.stream = BOSSA if route.music == "pier_bossa" else load("res://assets/audio/" + str(route.music) + ".ogg")
		front.ui.add_child(club)
		club.tree_exiting.connect(func():
			club.stop()
			club.stream = null,CONNECT_ONE_SHOT)
		club.volume_db = front.settings.music_db()+(-32 if outbound else -12)
		club.play(3.0)
		front.ui.create_tween().tween_property(club,"volume_db",front.settings.music_db()+(-12 if outbound else -32),duration)
	# Leave the handlebars, horse, rails and passengers visible at the lower edge.
	var at_top := outbound or tram
	var reading_size := FrontSettings.reading_size(19)
	var caption_height := ceilf(front.FONT.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,866,reading_size).y) + 10
	var panel_height := caption_height + 52
	var y := 10.0 if at_top else 590.0-panel_height
	var panel: Panel = front.block(Rect2(16,y,928,panel_height),Color("#151823e8"))
	travel_caption(panel,at_top)
	var title: Label = front.words(heading,Rect2(34,y+4,688,39),25,GOLD)
	var speaker := "Nell" if arches and game.Evening.travelling_with_nell(game) else "Tram schoolgirl" if tram else ""
	var spans := Emphasis.Speech.ranges(line,speaker)
	var caption: Control
	if spans.is_empty():
		var plain: Label = front.words(line,Rect2(34,y+44,866,caption_height),reading_size,PAPER)
		plain.max_lines_visible = -1
		caption=plain
	else:
		caption=Emphasis.paragraph(front.ui,line,PAPER,{},19,spans,game)
		caption.position=Vector2(34,y+44)
		caption.size=Vector2(866,caption_height)
	travel_caption(title,at_top)
	travel_caption(caption,at_top)
	commit()
	var page: Control = front.ui
	if outbound and site!="asylum" and not route.key.begins_with("town_") and not route.get("scenery_visit",false):
		warm_table_art(page,route)
	page.tree_exiting.connect(func():
		if front.ui == page: finish_walk = Callable(),CONNECT_ONE_SHOT)
	finish_walk = func():
		if front.current != "home_walk" or front.ui != page or not finish_walk.is_valid(): return
		finish_walk = Callable()
		on_arrival.call()
	var skip: Button = front.action("SKIP RIDE" if tram else "SKIP WALK" if arches else "SKIP JOURNEY",Rect2(744,y+4,174,38),finish_walk)
	skip.tooltip_text = "Arrive immediately."
	travel_caption(skip,at_top)
	skip.grab_focus()
	tween.tween_callback(finish_walk)

# Decode the destination's large sheets during the ride. The departing page
# holds them through the handoff, then the table owns only what it displays.
func warm_table_art(page: Control, route: Dictionary) -> void:
	var room: String = route.interior
	if room.is_empty(): room = "res://assets/generated/venue_" + route.site + ".png"
	var paths := PackedStringArray([room,"res://assets/art/decks/%s.png" % game.state.color])
	var pending := PackedStringArray()
	for path in paths:
		if ResourceLoader.load_threaded_request(path,"Texture2D") == OK:
			pending.append(path)
	page.tree_exiting.connect(func():
		var textures: Array[Resource] = []
		for path in pending:
			textures.append(ResourceLoader.load_threaded_get(path))
		page.set_meta("arrival_textures",textures),CONNECT_ONE_SHOT)

func conductor_notice(level: int) -> void:
	game.Evening.book(game).punch = true
	commit()
	folio("rail_notice","THE CONDUCTOR’S BOARD",MAP)
	front.ui.get_node("ApartmentExit").free()
	front.ui.set_meta("menu_back",map.bind(level))
	text_page([game.Evening.PUNCH])
	front.action("BACK TO MAP",Rect2(595,456,220,41),map.bind(level))

func next_record() -> void:
	if front.current.begins_with("home_asylum"):
		club.music()
		return
	if front.current == "home_tide_site":
		front.play_music()
		return
	if not front.current.begins_with("home") or front.current == "home_walk" or not game.apartment().get("radio_on", true):
		return
	var station := posmod(int(game.apartment().station), RADIO_RECORDS.size())
	if radio_coda:
		radio_coda = false
		if front.current == "home_radio":
			radio()
			return
	else: radio_side[station] = (radio_side[station] + 1) % RADIO_RECORDS[station].size()
	tune()

func tune() -> void:
	var h := game.apartment()
	if not h.get("radio_on", true):
		front.soundtrack.stop()
		return
	var station := posmod(int(h.station), RADIO_RECORDS.size())
	if station != 0: radio_coda = false
	var track: AudioStream = CODA if radio_coda else load("res://assets/audio/%s.ogg" % RADIO_RECORDS[station][radio_side[station]])
	if front.soundtrack.stream != track:
		front.soundtrack.stop()
		if track is AudioStreamOggVorbis: track.loop = false
		front.soundtrack.stream = track
		broadcast_start = Time.get_ticks_msec()
	front.play_music()

func registry(face := -1, origin_index := -1, draft := {}) -> void:
	var setting_up := bool(game.profile.get("registration_pending",false))
	folio("registry", "THE HARBOUR REGISTER" if setting_up else "CAREER PROFILE")
	if not setting_up: record_back()
	var book := game.backstories
	var ids: Array = book.content.origins.keys()
	var signed: String = book.journal(game.profile).origin
	var editable := game.can_edit_registration()
	if setting_up and draft.is_empty(): draft = game.profile.get("registration_draft",{}).duplicate()
	if face < 0: face = int(draft.get("registry_portrait",game.profile.get("registry_portrait",0)))
	face = clampi(face,0,book.AVATARS.size()-1)
	if origin_index < 0: origin_index = maxi(0,ids.find(draft.get("origin",signed)))
	if draft.is_empty():
		draft = {"player_name":game.persona_name(),"accent":game.profile.get("accent",0)}
	draft.registry_portrait = face
	if setting_up:
		draft.erase("sex")
		draft.origin = ids[origin_index]
		var back := func():
			game.profile.registration_draft = draft.duplicate()
			if commit(): front.careers(false,front.settings.values.slot)
			else: front.words(notice,Rect2(125,524,706,22),16,GOLD)
		front.ui.set_meta("menu_back",back)
	var entry: Dictionary = book.content.origins[ids[origin_index]]
	var portrait: Texture2D = book.portrait({"registry_portrait":face}) if game.persona_id()=="" else conversation_art.texture(game.persona_name(),"portrait")
	var likeness: TextureRect = front.player_portrait_preview(portrait,
		Rect2(Vector2(154,121 if editable else 179),CharacterArt.REGISTRATION_PORTRAIT_SIZE),draft.accent)
	game.Asylum.apply_appearance(game,likeness)
	if editable:
		var caption: Label = front.words(book.AVATARS[face],Rect2(125,254,186,28),15,PAPER,true)
		front.player_portrait_picker(book,Rect2(135,289,50,50),3,face,func(index):
			draft.registry_portrait = index
			likeness.texture = book.portrait({"registry_portrait":index})
			caption.text = book.AVATARS[index])
	front.words("Name",Rect2(338,105,269,21),15,GOLD)
	front.words("Hand accent",Rect2(616,105,197,21),15,GOLD)
	var name_field := LineEdit.new()
	name_field.name = "PlayerName"
	name_field.accessibility_name = "Player name"
	name_field.position = Vector2(338,129)
	name_field.size = Vector2(269,36)
	name_field.max_length = 20
	name_field.text = draft.player_name
	name_field.editable = editable
	name_field.tooltip_text = "Enter your campaign character’s name."
	front.ui.add_child(name_field)
	name_field.text_changed.connect(func(value): draft.player_name = value)
	var accent: OptionButton = front.player_accent_picker(Rect2(616,129,197,36),draft.accent,func(i): draft.accent = i)
	accent.disabled = not editable
	var selector: OptionButton = front.choice(ids.map(func(id): return book.content.origins[id].name),Rect2(338,175,475,40),origin_index,func(i): registry(int(draft.registry_portrait),i,draft))
	selector.disabled = not editable
	var canonical: bool = game.Ninth.active(game)
	var biography := [game.Ninth.origin_profile(ids[origin_index],entry) if canonical else book.description(entry)]
	if game.Asylum.barred(game): biography.push_front("Kindred · Estranged from the Voermans. Your home is the harbour flat.")
	elif game.Asylum.partner(game):
		biography.push_front("Kindred · Equal proprietor of the Asylum. Embraced by "+str(game.guests.cast[game.Asylum.book(game).sire].name)+".")
	if game.Asylum.turned(game): biography.insert(1,game.Asylum.SWEEP_SIGHT)
	text_page(biography,Rect2(338,221,470,167),17,PAPER)
	if not canonical:
		front.words("A reference earned on a favoured commission can get you into " + str(game.Circuit.ROOMS[entry.room][0]) + ".",Rect2(338,392,470,66),17,GOLD)
	if editable:
		front.action("SIGN REGISTER" if setting_up else "UPDATE PROFILE",Rect2(338,478,278,41),func():
			if game.register_player(draft,ids[origin_index]):
				game.profile.erase("registration_pending")
				game.profile.erase("registration_draft")
				if commit():
					if setting_up: game.remember_quit_checkpoint("when you signed the register")
					room()).tooltip_text = "Your campaign character is fixed for this playthrough."
	else:
		front.words("Your campaign profile is fixed for this playthrough.",Rect2(338,477,475,42),17,GOLD)

func room() -> void:
	if game.Ladder.active(game):
		front.LadderView.room(self)
		return
	if game.Asylum.book(game).has("film"):
		club.owner_ref = weakref(self)
		club.film()
		return
	if game.SailLoft.active(game):
		loft_scene()
		return
	if game.profile.get("registration_pending",false):
		registry()
		return
	canvas("home", ROOM)
	if game.story_available():
		var letters: int = game.apartment().mail.size()
		game.BlueNote.file_return(game)
		game.NightMail.homecoming(game)
		game.BlueNote.deliver_reference(game)
		if game.apartment().read.has("band_reference"): game.BlueNote.honour_reference(game)
		if game.Evening.book(game).has("choice") and not game.apartment().mail.has("arches_pass"):
			game.Evening.homecoming(game)
		if game.apartment().mail.size() != letters: commit()
	if game.SailLoft.sync(game): commit()
	if game.Following.sync(game): commit()
	if Gazette.sync(game): commit()
	if sync_home_mail(): commit()
	var h := game.apartment()
	game.Household.reconcile_story(game)
	var resident := game.Household.resident(game)
	if game.Household.home_tonight(game):
		if game.NightRoster.see(game,resident,"apartment"): game.persist_profile()
		var face: Texture2D=game.backstories.portrait(game.profile) if game.Household.custom_companion(game) else conversation_art.texture(resident,"portrait")
		if face:
			var portrait: TextureRect=front.picture(face,Rect2(685,87,52,52))
			if game.Household.custom_companion(game):
				if game.Asylum.household_turned(game.profile.apartments[""]): game.Asylum.colour_kindred(portrait)
			else: game.Asylum.apply_npc_appearance(game,portrait,resident)
		var short_line := "You’re home." if not game.Household.uneasy(game) else "Can we talk?"
		var hello: Button=front.action(Emphasis.Speech.display_name(resident)+"\n“"+short_line+"”",Rect2(739,87,199,54),preload("res://scripts/household_dialogue.gd").show.bind(self,resident,room,true))
		hello.tooltip_text=game.Household.greeting(game)
	var news: Dictionary = h.get("gazette", {})
	if not str(news.get("pending", "")).is_empty():
		var cable_extra: bool = str(news.pending).begins_with("overseas_")
		var delivery := "Cassino extra" if cable_extra else "Late edition"
		var paper: Button = front.action("HARBOUR GAZETTE\n%s  ·  Read" % delivery, Rect2(450, 379, 212, 65), open_delivery)
		paper.name = "DeliveredGazette"
		paper.add_theme_stylebox_override("normal", front.style(Color("#d4c6a6"), Color("#705c43")))
		paper.add_theme_color_override("font_color", Color("#312b29"))
		paper.tooltip_text = "Read and file this copy. The next delivery replaces an unread issue."
		if cable_extra: paper.tooltip_text = str(Gazette.articles(news.pending)[0]) + "\n" + paper.tooltip_text
	for address: String in game.Festivals.due(game):
		if address == news.get("pending","") or news.get("archive",{}).has(address): continue
		var programme: Button = front.action("GAZETTE SUPPLEMENT\nFestival programme",Rect2(450,314,212,58),open_delivery.bind(address))
		programme.tooltip_text = game.Festivals.paper(address)[0]
		break
	var unread := 0
	for key in h.mail:
		if not h.read.has(key) and not filed_match_paper(key):
			unread += 1
	HUD.plate(front.ui,Rect2(18,17,342,60))
	var player_left := 30
	if game.can_switch_campaign_deck():
		var avatar := Rect2(27,23,48,48)
		HUD.plate(front.ui,avatar.grow(2),HUD.LACQUER,FrontSettings.accent_colour(game.profile.get("accent",0)))
		game.Asylum.apply_appearance(game,front.picture(PlayerSheet.portrait(game),avatar))
		PlayerSheet.portrait_target(front.ui,avatar,front.open_player_sheet)
		player_left = 88
	var caption_width := 350 - player_left
	var place := "ABOVE THE ASYLUM" if game.Asylum.partner(game) else "YOUR APARTMENT"
	var household := game.Household.home_link(game)
	if not household.is_empty() and household.owner!=game.persona_id():
		place="AT HOME WITH "+resident.to_upper()
	front.words(place,Rect2(player_left,18,caption_width,37),17 if place.length()>19 else 23,GOLD).tooltip_text=place.capitalize()
	var date := WorldHistory.weekday_date(h.night)
	var date_and_player := "%s · %s" % [date,game.persona_name()]
	var date_caption := date_and_player if front.FONT.get_string_size(date_and_player,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x <= caption_width else date
	front.words(date_caption,Rect2(player_left,50,caption_width,20),16,PAPER).tooltip_text = date_and_player
	front.ui.set_meta("menu_back",front.apartment_pause)
	if game.Asylum.turned(game):
		front.words(game.Asylum.feed_status(game),Rect2(20,88,330,50),16,PAPER)
	var travel: Button = front.menu_action("WORLD MAP",Rect2(498,116,165,40),open_travel_map,true)
	HUD.style_action(travel,HUD.ActionStyle.PRIMARY)
	travel.grab_focus()
	if game.story_available():
		travel.tooltip_text = game.public_objective(false)
	if game.Asylum.partner(game):
		club.owner_ref = weakref(self)
		front.action("SIT TOGETHER",Rect2(690,204,177,33),club.after_hours).tooltip_text = "Spend a quiet moment with the proprietor at home tonight."
	front.action("WARDROBE", Rect2(747, 265, 130, 34), wardrobe)
	front.action("WIRELESS", Rect2(552, 278, 122, 34), radio).tooltip_text = "Tune the radio or switch it off."
	var desk: Button = front.action("JOURNAL",Rect2(265,330,155,34),journal)
	desk.name = "DeskJournal"
	desk.tooltip_text = "Open your campaign journal. The count shows new or updated threads."
	refresh_desk_count()
	front.action("REST", Rect2(44, 410, 93, 34), rest).tooltip_text = "Wake on %s. Your career saves when you wake." % WorldHistory.weekday_date(h.night+1)
	front.action("POST" + (" · %d NEW" % unread if unread else ""), Rect2(774, 432, 163, 35), post).tooltip_text = "Read new deliveries and filed correspondence."
	if unread > 0:
		var envelope := TextureButton.new()
		envelope.name = "ThresholdEnvelope"
		envelope.texture_normal = ENVELOPE
		envelope.ignore_texture_size = true
		envelope.stretch_mode = TextureButton.STRETCH_SCALE
		envelope.position = Vector2(1472, 778) * Vector2(960, 600) / Vector2(1586, 992)
		envelope.size = Vector2(83, 44) * Vector2(960, 600) / Vector2(1586, 992)
		envelope.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		envelope.tooltip_text = "Pick up the post from under the door."
		envelope.pressed.connect(post)
		front.ui.add_child(envelope)
	if game.story_available():
		var guest := home_guest()
		var guide := visiting_guide()
		if guest != "":
			front.picture(front.art.texture("seat_"+guest),Rect2(132,233,133,146))
			var who := game.social_actor(guest)
			front.action(who,Rect2(120,378,141,34), friend_visit.bind(guest)).tooltip_text = "Sit with "+who
		elif not home_invitees().is_empty():
			front.action("INVITE A FRIEND",Rect2(436,463,171,34),invite_friends).tooltip_text = "Ask a friend to come over this evening."
		if guide != "":
			var who := game.social_actor(guide)
			var topic := Talks.pending(game)
			if guide != guest:
				front.picture(conversation_art.texture(who,"portrait"),Rect2(690,320,48,48))
			front.action("TALK TO "+who.to_upper(),Rect2(743,328,189,36),guide_visit).tooltip_text = "Visiting tonight · "+(Talks.EVENTS[topic].title if topic != "" else "Ask about your next table.")
		announce_visitors(guest,guide)
	var urgent := personal_post()
	var kitchen_letter := "kitchen_names_" + str(game.state.color)
	var kitchen_pending := game.story_available() and game.statements.Reckonings.scene(game,"mara") == "mara/broken"
	if urgent != "" and (not kitchen_pending or not h.read.has(kitchen_letter) or urgent == "lantern_seal"):
		personal_notice("Under the door · " + letter_subject(urgent),"OPEN LETTER",read_letter.bind(urgent),"Read the personal letter.")
	elif kitchen_pending:
		personal_notice("Mara is waiting to hear from you about the kitchen names.","ARRANGE MEETING",open_statements.bind("mara"),"Reply to Mara’s request for a meeting at the hatch.")
	else:
		var line := notice
		if line.is_empty() and game.lantern_closed(): line = game.LANTERN_CLOSED
		if line.is_empty() and game.sealed_lantern_deck() != "": line = game.lantern_return_notice()
		if line.is_empty(): line = game.levy_status()
		if not line.is_empty():
			front.block(Rect2(18,535,923,47),INK)
			front.words(line,Rect2(32,541,900,34),18,PAPER)

	refresh_tracked_objective()

func refresh_tracker_for_page(page: WeakRef) -> void:
	if is_instance_valid(front) and front.ui == page.get_ref():
		refresh_tracked_objective()

func refresh_tracked_objective() -> void:
	if not is_instance_valid(front) or not is_instance_valid(front.ui): return
	var page: Control = front.ui
	if not front.current.begins_with("home") or front.current in ["home_walk","home_asylum_embrace"]: return
	if page.has_node("CampaignJournal") or page.has_node("FolioPaper"): return
	var tracker := preload("res://scripts/tracked_objective.gd")
	var navigation_height := 90.0 if front.current == "home_festival" else Survey.HEADER if front.world_map_visible() else 0.0 if front.current == "home" else -1.0
	var step := tracker.presentation(game)
	tracker.display(page,game,step,navigation_height,front.open_campaign_journal)
	var chart = page.get_node_or_null("StreetSurvey")
	if chart and front.world_map_visible():
		chart.watch_tracker(page.get_node_or_null("TrackedObjective"))
		update_map_waypoint(chart,step)

func update_map_waypoint(chart: Survey, step: Dictionary) -> void:
	var origin: Control
	var destination: Control
	var objective: String = step.get("objective","") if not step.get("finished",false) else ""
	var thread_key: String = step.get("key","")
	var address: Variant = null
	if not objective.is_empty():
		if thread_key in ["ninth_seat","knowledge/find_len"]:
			address = game.frontier()
		elif thread_key.begins_with("variant_") and game.Evenings.INVITES.has(thread_key.trim_prefix("variant_")):
			address = game.Evenings.venue_level(game,thread_key.trim_prefix("variant_"))
	var name_at := objective.length()
	for marker: Control in chart.pins:
		if not marker.has_meta("map_key"): continue
		var key: Variant = marker.get_meta("map_key")
		if is_same(key,"The Asylum" if game.Asylum.partner(game) else "Apartment"): origin = marker
		if objective.is_empty(): continue
		if address != null:
			if is_same(key,address): destination = marker
		elif thread_key.begins_with(game.Festivals.PREFIX):
			if marker.get_meta("festival_address","") == thread_key: destination = marker
		else:
			var found := objective.findn(marker.accessibility_name)
			if found < 0 and marker.accessibility_name.begins_with("The "):
				found = objective.findn(marker.accessibility_name.trim_prefix("The "))
			if found >= 0 and (found < name_at or (found == name_at and destination and marker.accessibility_name.length() > destination.accessibility_name.length())):
				name_at = found
				destination = marker
	chart.set_waypoint(origin,destination)


func personal_notice(line: String, caption: String, open: Callable, hint: String) -> void:
	front.block(Rect2(18,535,923,47),INK)
	front.picture(ENVELOPE,Rect2(27,543,29,28))
	front.words(line,Rect2(63,539,647,38),18,GOLD)
	front.action(caption,Rect2(721,541,207,34),open).tooltip_text = hint

const ReadingLayout = preload("res://scripts/dialogue_layout.gd")
const FOLIO_WIDTH := 910.0

func folio(id: String, title: String, setting := ROOM, back := Callable()) -> Panel:
	canvas("home_" + id, setting)
	var paper: Panel = front.block(Rect2(98, 48, 764, 500), HUD.WALNUT, GOLD)
	paper.name = "FolioPaper"
	front.words(title, Rect2(124, 65, 552, 42), 29, GOLD).name = "FolioTitle"
	if id == "registry" and game.profile.get("registration_pending",false):
		front.action("BACK",Rect2(705,70,137,35),func(): front.ui.get_meta("menu_back").call(),HUD.ActionStyle.QUIET).tooltip_text = "Keep your unsigned register and return to the career slots."
	elif back.is_valid():
		front.ui.set_meta("menu_back",back)
		front.action("VENUE",Rect2(705,70,137,35),back,HUD.ActionStyle.QUIET)
	else:
		front.action("APARTMENT",Rect2(705,70,137,35),room,HUD.ActionStyle.QUIET).name = "ApartmentExit"

	return paper

var conversation_art := preload("res://scripts/character_art.gd").new()

func people_here(title: String, people: Array, at: Vector2) -> void:
	if people.is_empty(): return
	var width := maxf(142, people.size() * 58 + 12)
	var rail := HUD.plate(front.ui,Rect2(at,Vector2(width,87)))
	rail.name = "PeopleHere"
	front.words(title,Rect2(at + Vector2(5,2),Vector2(width-10,20)),14,GOLD,true).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in people.size():
		var actor: String = people[i][0]
		var area := Rect2(at + Vector2((width-people.size()*58)/2 + i*58+3,27),Vector2(52,52))
		var texture := conversation_art.texture(actor,"portrait")
		var name_tag := game.Ninth.display(game,Emphasis.Speech.display_name(actor))
		var target: Button = front.action("" if texture else name_tag,area,people[i][1])
		target.set_meta("room_contact",actor)
		target.accessibility_name = "Speak to " + name_tag
		target.tooltip_text = target.accessibility_name
		if people[i].size() > 2 and not str(people[i][2]).is_empty():
			target.disabled = true
			var reason: String = people[i][2]
			target.accessibility_name = reason if reason.begins_with(name_tag) else name_tag+" · "+reason
			target.tooltip_text = target.accessibility_name
		if texture:
			var portrait: TextureRect = front.picture(texture,Rect2(area.position+Vector2(3,3),area.size-Vector2(6,6)))
			portrait.reparent(target,false)
			portrait.position = Vector2(3,3)
			portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			game.Asylum.apply_npc_appearance(game,portrait,actor)
		else:
			target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			target.add_theme_font_size_override("font_size",12)

		if not target.disabled and people[i].size() > 3 and not people[i][3].is_empty():
			var notice: Dictionary = people[i][3]
			var chip := IndicatorColours.badge(notice.symbol,notice.colour,23)
			chip.name = "QuestIndicator"
			chip.position = Vector2(area.size.x-21,-3)
			target.accessibility_description = IndicatorColours.caption(notice.symbol,notice.colour) + ". " + notice.tip
			target.add_child(chip)
			target.tooltip_text += " · " + notice.tip

func conversation_choices(area: Rect2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	front.ui.add_child(scroll)
	var replies := VBoxContainer.new()
	replies.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(replies)
	return replies

func conversation_reply(replies: VBoxContainer, caption: String, choose: Callable) -> Button:
	var reply: Button = front.action(caption,Rect2(),choose)
	reply.reparent(replies,false)
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.custom_minimum_size.y = 32
	return reply

func conversation(id: String, actor: String, heading: String, setting := ROOM, needs_answer := false, player_speaking := false) -> void:
	canvas("home_"+id,setting)
	var figure := preload("res://scripts/standing_figure.gd").new()
	front.ui.add_child(figure)
	var artwork: Control = figure
	if player_speaking:
		figure.present(actor,conversation_art.player_standing(game.profile.get("registry_portrait",-1)))
		if game.Asylum.turned(game): game.Asylum.colour_kindred(figure)
	elif id=="household" and game.Household.custom_companion(game):
		var slot: int=game.profile.get("registry_portrait",-1)
		figure.present(actor,conversation_art.player_standing(slot))
		if game.Asylum.household_turned(game.profile.apartments.get("",{})): game.Asylum.colour_kindred(figure)
	else:
		figure.present(actor,conversation_art.standing(actor))
		game.Asylum.apply_npc_appearance(game,figure,actor)
		if figure.texture == null and not actor.is_empty():
			var portrait := conversation_art.texture(actor,"portrait")
			if portrait:
				var photo: TextureRect = front.picture(portrait,Rect2(48,124,270,270))
				artwork = photo
				photo.set_meta("character",actor)
				photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				game.Asylum.apply_npc_appearance(game,photo,actor)
	var dialogue := preload("res://scripts/dialogue_layout.gd").sheet(front.ui,Rect2(368,55,554,489),game,actor,artwork)
	var label: Label = front.words(heading,Rect2(388,74,510,62),FrontSettings.reading_size(24),GOLD)
	if player_speaking:
		label.add_theme_color_override("font_color",Emphasis.Speech.player_colour(game))
		dialogue.set_meta("speaker_caption",label.text)
	if needs_answer: dialogue.add_to_group(&"dialogue_requires_answer")
	elif setting == ROOM: front.action("APARTMENT",Rect2(32,24,139,36),room,HUD.ActionStyle.QUIET)

func rumour_choice(actor: String, back: Callable, setting: Texture2D, area: Rect2) -> void:
	if Rumours.available(game,actor):
		Rumours.decorate(front.action(Rumours.CAPTION,area,show_rumour.bind(actor,back,setting)),game,actor)

func show_rumour(actor: String, back: Callable, setting := ROOM, supplied := {}) -> void:
	conversation("rumour",actor,actor,setting)
	var rows := conversation_choices(Rect2(390,146,508,274))
	rows.add_theme_constant_override("separation",12)
	var reply := Rumours.ask(game,actor) if supplied.is_empty() else supplied
	Rumours.show_reply(rows,game,reply,PAPER)
	var responses := Rumours.responses(game,actor,reply)
	for choice: String in responses:
		conversation_reply(rows,responses[choice],func(): show_rumour(actor,back,setting,Rumours.respond(game,actor,reply,choice)))
	front.ui.set_meta("town_back",back)
	front.action("BACK TO CONVERSATION",Rect2(602,480,296,38),back).grab_focus()

func text_page(lines: Array, area := Rect2(128,135,701,382), font_size := 20, ink := Color.WHITE, direct := false, tips := {}, map_links := {}, show_location := Callable()) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	front.ui.add_child(scroll)
	var sheet: Panel = front.ui.get_node_or_null("FolioPaper")
	if sheet and front.current in ["home_letter","home_journal","home_story_progress","home_rest_requests","home_world","home_calendar","home_friendly_tables","home_variant_tables","home_appointments","home_request_address"]:
		if not sheet.has_meta("content_fit"):
			sheet.set_meta("content_fit",true)
			ReadingLayout.use_stage(sheet,null,true,0,FOLIO_WIDTH)
	if not tips.is_empty() or front.current in ["home_letter","home_journal","home_story_progress","home_calendar"]:
		var entries := VBoxContainer.new()
		entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		entries.add_theme_constant_override("separation",10)
		scroll.add_child(entries)
		if front.current == "home_calendar":
			preload("res://scripts/campaign_lessons.gd").inline_tip(game,entries,"calendar")
		for line: String in lines:
			var split := line.find(" · ")
			var heading := line.left(split) if split > 0 and split < 55 else ""
			var body := line.substr(split+3) if heading != "" else line
			var entry := RichTextLabel.new()
			entry.fit_content = true
			entry.scroll_active = false
			entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			entry.add_theme_font_override("normal_font",preload("res://assets/art/CassinoPixel.ttf"))
			entry.add_theme_font_size_override("normal_font_size",FrontSettings.reading_size(font_size))
			entry.add_theme_color_override("default_color",ink)
			if map_links.has(line):
				var row := HBoxContainer.new()
				entries.add_child(row)
				row.add_child(entry)
				var show := Button.new()
				show.text = "Show on map"
				show.accessibility_name = "Show %s on the map" % heading
				show.tooltip_text = show.accessibility_name
				show.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(show)
				show.pressed.connect((show_location if show_location.is_valid() else map).bind(map_links[line]))
				scroll.follow_focus = true
			else: entries.add_child(entry)
			if heading != "":
				entry.push_color(GOLD if heading in ["Where you left off","Outstanding delivery","Campaign objective"] else Color("#a6d4e0"))
				Emphasis.ItemNames.append(entry,heading + " · ",game,true)
				entry.pop()
			Emphasis.append(entry,body,{},Emphasis.Speech.ranges(body,heading if Emphasis.Speech.cast.has(heading) else ""),game)
			if tips.has(line):
				entry.tooltip_text = tips[line]
			elif front.current == "home_letter":
				entry.tooltip_text = "Filed in Post under " + str(front.ui.get_node("LetterSubject").text) + "."
			elif front.current in ["home_journal","home_story_progress"]:
				entry.tooltip_text = ledger_source(heading)
			entry.accessibility_name = line
			entry.mouse_filter = Control.MOUSE_FILTER_PASS
		scroll.focus_mode = Control.FOCUS_ALL
		return scroll
	var dialogue: Control = front.ui.get_node_or_null("DialogueBox")
	var actor: String=dialogue.get_meta("speaker","") if dialogue else ""
	var prose := "\n\n".join(lines)
	var body: Control = scroll
	if dialogue and front.current not in ["home_ladder_dialogue","home_ladder_closing","home_ladder_asylum_night"]:
		var contact := ""
		match front.current:
			"home_guide","home_company": contact = "apartment"
			"home_town_chat","home_off_duty":
				contact = front.background.texture.resource_path if front.background.texture else "town"
		var greeting := game.opening_greeting(actor,prose) if contact.is_empty() else game.contact_greeting(actor,contact,prose)
		if greeting != "":
			var rows := VBoxContainer.new()
			rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			scroll.add_child(rows)
			Emphasis.paragraph(rows,greeting,ink,{},font_size,Emphasis.Speech.ranges(greeting,actor,true),game)
			body = rows
	var marks := Emphasis.phrases(prose) if dialogue else {}
	var spans := Emphasis.Speech.ranges(prose,actor,direct)
	if not marks.is_empty() or not spans.is_empty() or not Emphasis.ItemNames.mentions(prose).is_empty():
		Emphasis.paragraph(body,prose,ink,marks,font_size,spans,game)
		scroll.focus_mode = Control.FOCUS_ALL
		return scroll
	var text := Label.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", FrontSettings.reading_size(font_size))
	text.add_theme_color_override("font_color", ink)
	text.text = "\n\n".join(lines)
	body.add_child(text)
	scroll.focus_mode = Control.FOCUS_ALL
	return scroll

func ledger_source(heading: String) -> String:
	match heading:
		"Campaign objective", "Public circuit": return "From the public scorer’s record for your current deck."
		"Night copy": return "From " + game.Company.guide(game) + "’s account of the night at the table."
		"Signed receipt","Outstanding delivery","Optional witness delivery": return "From the witness file. The qualifying scorer signs when you deliver the exhibit."
		"Journal → Threads","Exhibit": return "Open the journal at your apartment desk. Under Threads, choose the named witness and open their statement."
		"Lantern inquiry": return "From Pearl’s sealed-hand notice and the inquiries you have made since the raid."
		"Forbidden Knowledge": return "A method you have learned in this career."
	return "Recorded in the Night Ledger."

func inspect_tally(blotted := false) -> void:
	folio("tally", "THE DOCK TALLY")
	var stage := game.dock_tally_stage()
	var image: TextureRect = front.picture(load("res://assets/art/dock_tally.png"), Rect2(128, 154, 408, 272))
	var heading := "The scorekeeper’s hand"
	var detail := "Three fish in the margin. Nell says Len drew the fat one when somebody paid for his supper. There is a grease spot over its eye."
	if stage >= 2:
		heading = "The subscription roll"
		detail = "Hold the sheet to the lamp. The pinholes fit the relief office file. Len’s figures came through the carbon; somebody filled in the payee afterwards, in blue."
	var settlement: String = game.inquiry().get("12", "")
	if stage == 3 and settlement in ["publish", "witness"]:
		heading = "A dry counterfoil"
		detail = "Nell’s thumbprint is still there. You lay the blotter on the stain and lift it clean. In the margin someone has begun a list of families who want their records back."
	elif stage == 3:
		heading = "The water stain"
		detail = "You saw water come out of a picture at the Palace. There is a bead of it on the old tally now. The blotter is within reach."
		if blotted:
			if not game.inquiry().get("tally_transfer_learned", false):
				game.inquiry().tally_transfer_learned = true
				if not commit():
					game.inquiry().erase("tally_transfer_learned")
					room()
					return
			heading = "Two dry streets"
			detail = "The left column dries under your thumb. Water wells up in the right. At the foot of each column there is a street address. You recognise the one where Nell sleeps."
			var wash := ShaderMaterial.new()
			wash.shader = preload("res://shaders/tally_water.gdshader")
			wash.set_shader_parameter("moving", front.settings.values.motion)
			image.material = wash
		else:
			front.action("BLOT THE PAGE", Rect2(558, 411, 262, 39), inspect_tally.bind(true)).tooltip_text = "Touch the water stain with the desk blotter."
	front.words(heading, Rect2(557, 153, 263, 64), 24, GOLD)
	front.words(detail, Rect2(557, 219, 265, 183), 18, PAPER)
	record_back()

func open_statements(witness := "") -> void:
	var paper := folio("statements", "WITNESS STATEMENTS")
	var book := preload("res://scripts/statement_panel.gd").new()
	front.ui.add_child(book)
	var leave := func():
		journal()
		var journal_view = front.ui.get_node_or_null("CampaignJournal")
		if journal_view and journal_view.thread_id != "witness/"+witness:
			journal_view.show_section("Threads")
			if journal_view.threads.has("witness/"+witness): journal_view.open_thread("witness/"+witness)
	book.page_exit = front.ui.get_node("ApartmentExit")
	book.page_exit.pressed.disconnect(room)
	book.page_exit.text = "BACK"
	book.page_exit.pressed.connect(leave)
	front.ui.set_meta("menu_back",leave)
	book.file_heading = front.ui.get_node("FolioTitle")
	book.setup(game, Rect2(124, 124, 710, 405), leave,-1,paper)
	if witness != "": book.interview(witness)

func observatory_objective() -> String:
	return game.Tide.observatory_objective(game)

func requests_page() -> void:
	journal()
	var book: Control = front.ui.get_node_or_null("CampaignJournal")
	if book and book.section_id != "Threads": book.show_section("Threads")

func open_request(entry: Dictionary) -> void:
	if game.Requests.at_venue(entry.kind):
		folio("request_address","WHERE TO GO")
		private_folio_back("BACK TO REQUESTS",requests_page)
		var lead := "World Map → " + str(entry.place) + ". Open Journal → Threads on the venue floor while the request is available."
		if game.Requests.LOCAL_OFFERS.has(entry.kind):
			var offer: Dictionary = game.Requests.LOCAL_OFFERS[entry.kind]
			lead = "World Map → %s. Before you sit, visit the bar and ask about %s." % [entry.place,offer.button]
		text_page([entry.subject,lead],Rect2(134,137,692,245))
		return
	match entry.kind:
		"carbon": carbon_visit()
		"fan","favor": read_letter(entry.key)

func dating_conversation() -> void:
	var link:=game.Relationships.current(game)
	if link.get("kind","")!="dating":
		journal()
		return
	var who:=game.Relationships.other_name(game,link)
	folio("date_letter","A LETTER TO "+who.to_upper())
	record_back()
	text_page(["You have paper and an envelope on the desk. You can write to %s to end the courtship." % who],Rect2(139,145,675,120))
	front.action("Put the paper away",Rect2(139,298,675,48),filed_records.bind(true)).grab_focus()
	front.action("Send a letter asking to remain friends",Rect2(139,354,675,48),func():
		if game.Household.part(game): journal()
		else: notice = "Your letter could not be saved. Please try again.")


func refresh_desk_count() -> void:
	var desk: Button = front.ui.get_node_or_null("DeskJournal")
	if not desk: return
	desk.text = preload("res://scripts/campaign_journal.gd").badge(game) if game.story_available() else "JOURNAL"
	if desk.text != "JOURNAL": desk.add_theme_color_override("font_color",front.GOLD)
	else: desk.remove_theme_color_override("font_color")

func journal() -> void:
	if front.current != "home": room()
	front.open_campaign_journal()

var personal_record_button := ""

func filed_records(full_log := false) -> void:
	folio("journal","PERSONAL RECORDS" if full_log else "READING ARCHIVE")
	var return_to := filed_records.bind(false) if full_log else journal
	var exit: Button = front.ui.get_node("ApartmentExit")
	exit.pressed.disconnect(room)
	exit.text = "BACK"
	exit.pressed.connect(return_to)
	front.ui.set_meta("menu_back",return_to)
	if not full_log:
		var ending: String = front.campaign_ending(game)
		if game.Ninth.staying(game.progress(game.state.color)) and not ending.is_empty():
			front.action("CHAMPIONSHIP RECORD",Rect2(138,380,579,47),front.review_ended_career.bind(game,ending,filed_records.bind(false)))
		var gazette: Button = front.action("THE HARBOUR GAZETTE",Rect2(138,141,579,47),newspaper_file)
		gazette.tooltip_text = "Read the editions you have collected and the weekly Cassino supplement."
		gazette.grab_focus()
		if game.Following.enabled(game):
			front.action("OVERSEAS CABLES",Rect2(138,208,579,47),world_page).tooltip_text = "Read the reports received from abroad."
		front.action("PERSONAL RECORDS",Rect2(138,316,579,47),filed_records.bind(true)).tooltip_text = "Review your career history, local records and personal papers."
		return
	var nav := ScrollContainer.new()
	nav.position = Vector2(120,120)
	nav.size = Vector2(219,408)
	nav.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	front.ui.add_child(nav)
	var sections := VBoxContainer.new()
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sections.add_theme_constant_override("separation",6)
	nav.add_child(sections)
	if game.story_available(): record_link(sections,"STORY SO FAR",story_progress)
	var leads := Rumours.leads(game)
	record_link(sections,"RUMOUR LEADS"+(" (%d)" % leads.size() if leads.size() else ""),rumour_leads)
	record_link(sections,"CAREER PROFILE",registry)
	if game.dock_tally_stage() > 0: record_link(sections,"DOCK TALLY",inspect_tally)
	if Fishing.completion(game) > 0: record_link(sections,"CATCH JOURNAL",home_catch_journal)
	var relationship := game.Relationships.current(game)
	if relationship.get("kind","") == "dating":
		var contact := game.Relationships.other_name(game,relationship)
		record_link(sections,"WRITE TO "+contact.to_upper(),dating_conversation)
	var lines: Array = []
	if game.story_available(): lines.append_array(game.champion_leads())
	if game.Household.resident(game)!="": lines.append("At home · "+Emphasis.Speech.display_name(game.Household.resident(game))+" lives with you.")
	lines.append_array(game.Household.book(game).get("separations",{}).values())
	for who in game.Household.book(game).get("departed",{}): lines.append(who+" · Moved out during the night. Their farewell is in Post.")
	var club_lead := game.Asylum.lead(game)
	if club_lead != "": lines.append("The Asylum · "+club_lead)
	for item in game.Asylum.book(game).get("items",[]): lines.append("Asylum keepsake · "+str(item))
	for id: String in game.Town.ledger(game):
		var lead := game.Town.directions(game,id)
		if lead!="": lines.append(game.Town.sites[id].title+" · "+lead)
	if game.Asylum.turned(game): lines.append("Night dispensary · "+game.Asylum.feed_status(game))
	lines.append_array(game.Following.notes(game))
	var quay_file := Week.wharf_record(game)
	if quay_file.get("withdrawn",false): lines.append("Mercy Ann · You returned the paybook to the tide clerk.")
	elif quay_file.has("resolved"): lines.append("Mercy Ann · The tide clerk restored M. Glass to the crew register.")
	elif quay_file.has("register"): lines.append("Mercy Ann · Take the rubbing to the tide office on a weekday.")
	elif quay_file.has("knot"): lines.append("Mercy Ann · Check the salvaged bench at Sunset Pier.")
	elif quay_file.has("ledger"): lines.append("Mercy Ann · Show the blue knot to the menders at the net loft.")
	if game.Following.enabled(game) and (game.apartment().read.has(game.SailLoft.INVITE) or game.SailLoft.book(game).has("stage")):
		var loft: Dictionary = game.SailLoft.book(game)
		if loft.has("gift"):
			lines.append(loft.gift+" · %d credits for helping May close the loft. " % loft.get("fee",6)+(game.SailLoft.OUTCOMES[loft.choice][2] if loft.get("shown",false) else "Gus at the Boiler Room bar might recognise her brass check."))
		elif loft.get("stage","") == "withdrawn": lines.append("Salter’s Draw Poker Rooms · You declined May’s invitation.")
		else: lines.append("Salter’s Draw Poker Rooms · World Map → Salter’s Draw Rooms. May’s letter is in Post.")
	if game.story_available():
		for guest in game.circuit_file().get("guest_comparisons",{}):
			lines.append(game.guests.cast[guest].name + " · " + game.guests.COMPARISONS[guest][4])
		for level in game.circuit_file().get("evidence_questions",{}):
			var entry: Array = game.Narrative.EVIDENCE_QUESTIONS[int(level)]
			lines.append(entry[2] + "\n" + entry[3])
	for id in game.circuit_file().get("guide_talks",{}) if game.story_available() else []:
		var transcript: Array = game.circuit_file().guide_talks[id]
		var discussion: Dictionary = Talks.EVENTS[id]
		for i in transcript.size():
			lines.append(discussion.title + " · " + Talks.line(id,i,transcript[i],false) + "\n" + Talks.line(id,i,transcript[i],true))
	var evening := game.Evening.book(game)
	var cutting := game.NightMail.journal(game)
	if game.carbon_pending(): lines.append("Open lead · Elias and Ruth are waiting for an answer. Open Post and choose The office copy before the family guarantee hearing.")
	if game.story_available() and (game.vane_record().has("keeper") or game.vane_record().has("carbon_outcome")):
		var custody := game.vane_record()
		lines.append(game.Narrative.CARBON_PAYOFF[custody.carbon_outcome] if custody.has("carbon_outcome") else game.Narrative.CARBON_REPLY[custody.keeper])
	var lantern := game.lantern_inquiry_note()
	if not lantern.is_empty(): lines.append("Lantern inquiry · " + lantern)
	if game.apartment().has("upset_wire"): lines.append("Circuit Wire · " + str(game.apartment().upset_wire.line))
	var band := game.BlueNote.journal(game)
	if band != "": lines.append(band)
	if evening.has("final"):
		lines.append("Sports cutting · Night %d. Ada Finch retained the Harbour Plate against Rose Mercer, 21–19." % evening.final.night)
	if game.apartment().mail.has("arches_pass"):
		lines.append("The pass under the arches · " + str(game.apartment().mail.arches_pass[1]))
	if not game.levy_status().is_empty(): lines.append(game.levy_status())
	var promises: Dictionary = game.Company.book(game).get("door_promises",{})
	for site in promises:
		var actor: String = game.DOOR_SPONSORS[site]
		var status := "Admission recorded" if game.admission_book().has(site) else "On the guest list" if game.sponsor_available(actor) else "Sponsor unavailable"
		if status == "Sponsor unavailable" and actor == "mara" and game.Ninth.mara_withholds_backing(game): status = "Backing withdrawn. The ordinary entrance fee applies"
		if game.uses_venue_memberships() and not game.admission_book().has(site): status = "Guest letter filed. Venue membership due at the table"
		lines.append("%s · %s · %s: “%s”" % [promises[site],status,game.social_actor(actor),game.GUEST_LIST_LINES[site][0]])
	for id in game.profile.get("origin_honours", {}):
		lines.append("Career achievement · " + str(game.backstories.content.origins[id].name) + " · Rare keepsake: " + str(game.profile.origin_honours[id]))
	var tide := game.Tide.book(game)
	if not tide.get("inlays", {}).is_empty():
		lines.append("Jeweller’s rim · %d inlays fitted · %s" % [tide.inlays.size(),", ".join(tide.inlays.values())])
	if game.story_available() and not tide.egg:
		for index in game.Tide.TRAILS.size():
			var lead := game.Tide.trail_lead(game,index)
			if lead != "" and tide.steps[index] < 5: lines.append("Folded slip · "+lead)
	if not tide.fragments.is_empty():
		lines.append("Keepsakes · " + ", ".join(tide.fragments) + (" · Assembled Fabergé egg" if tide.egg else ""))
	if game.story_available():
		for site in game.circuit_file().get("service_accounts",{}):
			var team: Dictionary = game.staff.roster[site]
			var actor: String = game.staff.accounts[site].witness
			if game.circuit_file().service_accounts[site] == "started":
				lines.append("%s’s account · Return to %s. Find %s under People Here at the bar and ask them to compare the two copies." % [team.bar,game.staff.address(game,site),team.server])
			else:
				var where := "Journal → Threads" if game.statements.available(game,actor) else "Statements opens at campaign table %d" % game.statements.opening_level(game,game.statements.cases[actor].district)
				lines.append("%s and %s · %s · %s" % [team.bar,team.server,game.statements.cases[actor].title,where])
		var bar_book: Dictionary = game.staff.ledger(game)
		for site in bar_book.get("cabinet", {}):
			var stock: Dictionary = game.staff.roster[site].stock
			lines.append("Under the counter · %s · %s" % [stock.name, stock.finding])
		if bar_book.has("band_stops") and not bar_book.get("band_withdrawn",false) and not game.profile.get("band_voucher_paid", false):
			lines.append(game.staff.receipt_lead(game))
		for page in game.circuit_file().get("night_copy",{}):
			lines.append("Night copy · Table %s · %s" % [page,game.circuit_file().night_copy[page]])
		var courier: String = game.circuit_file().get("courier", "")
		for actor in game.statements.cases:
			if not game.statements.has_lead(game,actor):
				continue
			var casefile := game.statements.record(game,actor)
			var title: String = game.statements.cases[actor].title
			var who := game.statements.witness_name(game,actor)
			if casefile.has("ending") and not game.circuit_file().get("story_heard",{}).has("case/"+actor+"/"+str(casefile.ending)):
				var location := game.statements.whereabouts(game,actor)
				if not location.is_empty():
					lines.append("%s · %s" % [title,location])
			if not casefile.has("ending") or game.statements.can_refer(game,actor):
				var opens := game.statements.opening_level(game,game.statements.cases[actor].district)
				if not game.statements.available(game,actor):
					lines.append("%s · %s · Statements opens at campaign table %d." % [who,title,opens])
				else:
					var next: Dictionary = game.statements.next_scene(game,actor)
					if next.has("wait") and game.statements.Reckonings.scene(game,actor) == "" and game.statements.trade_source(game,actor).is_empty():
						lines.append("%s · %s · %s" % [who,title,next.lead])
					else:
						lines.push_front("Journal → Threads · %s · %s" % [who,title])
			elif casefile.get("commission") == "delivered":
				lines.append("Signed receipt · %s took delivery of the %s. %s" % [game.statements.destination(actor),game.statements.cases[actor].exhibit,game.statements.receipt_terms(game,actor)])
		if not game.Ninth.active(game) and (game.petition_pending() or (courier == "" and game.apartment_lead().is_empty())):
			lines.append(("Witness petition · " if game.petition_pending() else "Case File · ") + game.case_lead())
		for spec in preload("res://scripts/score_puzzle.gd").catalogue:
			if spec.reward.has("knowledge") and game.profile.get("score_puzzles", {}).get(spec.id, {}).get("solved", false):
				lines.append("Forbidden Knowledge · " + str(preload("res://scripts/score_puzzle.gd").KNOWLEDGE[spec.reward.knowledge]))
		if game.knows_winter_reflection():
			lines.append("Forbidden Knowledge · The Winter negatives record the same window both flooded and dry.")
		if game.inquiry().get("tally_transfer_learned", false):
			lines.append("Forbidden Knowledge · Blotting one column transfers its water to the other. You saw it happen on the dock tally.")
		for id in game.circuit_file().get("witness_statements", {}):
			var report: Dictionary = game.statements.record(game, id)
			if not report.get("history",[]).is_empty():
				lines.append("%s · %s" % [game.statements.cases[id].title, report.history.back().reaction])
			if report.get("proof", false):
				lines.append("Exhibit · %s · From %s’s statement, “%s”." % [game.statements.cases[id].exhibit,game.statements.witness_name(game,id),game.statements.cases[id].title])
	for entry in game.apartment().log:
		lines.append(game.LANTERN_LOG if entry == game.LANTERN_OLD_LOG else entry)
	var h := game.apartment()
	if not game.Ninth.active(game) and h.clue == 2:
		lines.append("Open lead · Take the Copper Cellar table again and win the carbon copy.")
	elif not game.Ninth.active(game) and h.clue == 3:
		lines.append("Filed · The carbon copy carries the same signature on both sheets.")
	var collection := game.progress(game.state.color)
	for id in collection.get("table_records", {}):
		var record: Dictionary = collection.table_records[id]
		lines.append("%s · Best %d · Place %d" % [game.venue_at(record.level).name, record.score, record.place])
	var stories := game.backstories
	for id in stories.journal(game.profile).cast:
		var actor: Dictionary = stories.content.cast[id]
		var biography := game.biography_lines(id)
		for i in stories.heard(game.profile, id).size():
			lines.append(actor.name + " — “" + str(biography[i]) + "”")
	if cutting != "":
		if game.NightMail.book(game).get("settled",false): lines.append(cutting)
		else: lines.push_front(cutting)
	if game.story_available():
		var stake: Dictionary = game.circuit_file().get("first_stake",{})
		if stake.get("paid",false) and game.Narrative.ENTRY_CARBONS.has(stake.backer):
			if game.Ninth.active(game):
				var receipt: Array = h.mail.get("entry_carbon_"+game.state.color,[])
				if receipt.size() == 2: lines.append(receipt[1])
			else: lines.append("My entry carbon · " + str(game.Narrative.ENTRY_CARBONS[stake.backer]))
		var origin := game.backstories.origin(game.profile)
		if not origin.is_empty() and game.persona_id().is_empty():
			var acts := game.inquiry()
			var chapter := 3 if acts.has("12") else 2 if acts.has("8") else 1 if acts.has("4") else 0
			var reason: String = game.Ninth.MOTIVES.get(game.backstories.journal(game.profile).origin,origin.motive) if game.Ninth.active(game) else str(origin.motive) + "\n" + str(origin.beats[chapter])
			lines.push_front("My reason for playing · " + reason)
		var referral := game.statements.open_delivery_lead(game)
		if referral != "": lines.push_front("Optional witness delivery · " + referral)
	if game.story_available() and tide.egg: lines.push_front(observatory_objective())
	var lead := game.apartment_lead()
	if game.is_guest_duel():
		var reserved := Journeys.destination(game)
		lines.push_front("Reserved table · %s. Open the World Map to %s." % [reserved.name,"resume your deal" if game.state.result.is_empty() else "see your result"])
	if not lead.is_empty():
		lines.push_front(("Outstanding delivery · " if game.circuit_file().get("courier","") != "" and not game.lantern_closed() and game.sealed_lantern_deck() == "" else "Where you left off · ") + lead)
	for actor in game.circuit_file().get("reckonings",{}):
		var meeting: Dictionary = game.circuit_file().reckonings[actor]
		if not game.statements.Reckonings.SCENES.has(meeting.scene): continue
		var heading := "At the kitchen hatch" if actor == "mara" else "Meeting with " + game.statements.witness_name(game,actor)
		lines.append(heading + " · " + str(game.statements.Reckonings.SCENES[meeting.scene][3 + int(meeting.pick)]))
	text_page(lines if not lines.is_empty() else ["The first page is waiting for a result."], Rect2(358,120,483,408),17)

func record_link(rows: VBoxContainer, caption: String, callback: Callable) -> void:
	var link: Button = front.action(caption,Rect2(0,0,200,34),func():
		personal_record_button = caption
		callback.call())
	link.reparent(rows)
	link.custom_minimum_size.y = 34
	link.add_theme_font_size_override("font_size",15)
	link.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if caption == personal_record_button: link.grab_focus()

func record_back() -> void:
	var back := filed_records.bind(true)
	var header: Button = front.ui.get_node("ApartmentExit")
	header.pressed.disconnect(room)
	header.text = "BACK"
	header.pressed.connect(back)
	front.ui.set_meta("menu_back",back)

func rumour_leads() -> void:
	folio("rumour_leads","RUMOUR LEADS")
	record_back()
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(125,123)
	scroll.size = Vector2(707,397)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	front.ui.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",14)
	scroll.add_child(rows)
	var leads := Rumours.leads(game)
	var emphasis = Rumours.Emphasis
	var contacts := Rumours.local_contacts(game)
	if leads.is_empty() and contacts.is_empty():
		emphasis.paragraph(rows,"No leads filed yet. Check back as more venues on the circuit open.",PAPER,{},19)
	if not contacts.is_empty():
		var leads_to_ask := VBoxContainer.new()
		rows.add_child(leads_to_ask)
		emphasis.paragraph(leads_to_ask,"People to ask",GOLD,{},21)
		for contact: Dictionary in contacts:
			emphasis.paragraph(leads_to_ask,"Ask %s at %s." % [contact.actor,contact.venue],PAPER,
				{contact.actor:emphasis.Speech.colour(contact.actor,game),contact.venue:Rumours.PLACES})
		emphasis.paragraph(leads_to_ask,"Before taking your seat, visit the bar and ask the bartender about the bar and its regulars, then about rumours. Ask for another lead if the bartender has one. If the venue is closed, check the World Map’s Calendar.",PAPER,{},17)
	if Week.wharf_record(game).get("addresses",false):
		emphasis.paragraph(rows,"%s showed you the Tide Office, Net Loft and Sunset Pier on the World Map. The pier is open daily." % game.Company.guide(game),PAPER,{"Sunset Pier":Rumours.PLACES},17)
	if game.SailLoft.can_visit(game):
		emphasis.paragraph(rows,"May’s Draw Rooms · World Map → Salter’s Draw Rooms. One evening only.",PAPER,{"May’s Draw Rooms":Rumours.PLACES},17)
	for key: String in leads:
		var entry: Dictionary = leads[key]
		var is_raid := key == "lantern_raid"
		var place := "Paper Lantern" if is_raid else Rumours.address_name(game,key)
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation",4)
		rows.add_child(section)
		emphasis.paragraph(section,"The Lantern raid" if is_raid else place,Rumours.PLACES,{},21)
		var quote := Rumours.display(game,entry.reply)
		var speaker: String = entry.speaker
		quote.marks[speaker] = emphasis.Speech.colour(speaker,game)
		emphasis.paragraph(section,"From %s · “%s”" % [speaker,quote.text],PAPER,quote.marks)
		if entry.sources.size() > 1:
			var others: Array = entry.sources.slice(1)
			var marks := {}
			for actor: String in others: marks[actor] = emphasis.Speech.colour(actor,game)
			emphasis.paragraph(section,"Also heard from " + ", ".join(others),PAPER,marks,16)
		var direction: String = game.lantern_inquiry_note() if is_raid else "%s → %s" % [Rumours.destination_path(key),place]
		emphasis.paragraph(section,direction,PAPER,{place:Rumours.PLACES},17)
		if not is_raid:
			var contact := Rumours.next_contact(game,key)
			var host_name := Rumours.contact_name(game,key)
			emphasis.paragraph(section,contact,PAPER,{host_name:emphasis.Speech.colour(host_name,game),"Private Gallery":Rumours.PLACES},17)

func story_progress() -> void:
	folio("story_progress","STORY SO FAR")
	var acts := game.inquiry()
	var lines := ["Public circuit · %s deck. %d of %d venues cleared." % [game.color(game.state.color).name,game.progress(game.state.color).cleared,game.LEVELS]]
	for chapter in [4,8,12]:
		if acts.has(str(chapter)):
			var decision: Array = game.Narrative.DECISIONS[chapter][acts[str(chapter)]]
			lines.append("At "+game.venue_at(chapter).name+" · "+str(decision[0]).trim_suffix(".")+". "+str(decision[1]))
	var files: Dictionary = game.circuit_file().get("witness_statements",{})
	if not files.is_empty():
		lines.append("Witness statements · %d files opened. %d signed off. %d exhibits delivered." % [files.size(),files.values().filter(func(f):return f.has("ending")).size(),files.values().filter(func(f):return f.get("commission","")=="delivered").size()])
	var puzzles: Dictionary = game.profile.get("score_puzzles",{})
	if not puzzles.is_empty(): lines.append("Table puzzles · %d solved among %d encountered." % [puzzles.values().filter(func(f):return f.get("solved",false)).size(),puzzles.size()])
	var variants: Dictionary = game.apartment().get("variant_wins",{})
	if not variants.is_empty(): lines.append("Private invitations won · "+", ".join(variants.keys()))
	var tide := game.Tide.book(game)
	if not tide.get("inlays",{}).is_empty(): lines.append("Jeweller’s work · %d inlays fitted." % tide.inlays.size())
	for outcome in tide.get("outcomes",{}): lines.append("Observatory record · "+str(outcome))
	text_page(lines,Rect2(128,135,701,321))
	record_back()

func home_catch_journal() -> void:
	folio("fishing_journal","THE CATCH JOURNAL")
	var creel := Fishing.book(game)
	var home := game.apartment()
	var possible := Fishing.SPECIES.size()+Fishing.FINDS.size()+1
	var lines := ["Sunset Pier · %d of %d discoveries · %d%%" % [Fishing.completion(game),possible,floori(100.0*Fishing.completion(game)/possible)]]
	var stamp := Fishing.field_guide_stamp(game)
	if stamp != "": lines.append(stamp)
	for fish: Array in Fishing.SPECIES:
		var entry: Dictionary = creel.get(fish[0],{})
		var row: String = fish[0]+" · Still to catch" if entry.is_empty() else "%s · best %d cm · %d released" % [fish[0],entry.best,entry.count]
		if Fishing.is_champion(fish,entry.get("best",0)): row += " · CHAMPION CATCH"
		if entry.has("best_conditions"): row += "\n"+entry.best_conditions
		lines.append(row)
	for id in Fishing.FINDS:
		var entry: Dictionary = home.get("pier_finds",{}).get(id,{})
		var name: String = "Lockbox" if id == "chest" and game.Ladder.active(game) else Fishing.FINDS[id]
		lines.append("%s · %s" % [name,"Still to find" if entry.is_empty() else "%d recovered" % entry.count])
	lines.append("Moby · %d sightings" % home.moby_landings if home.get("moby_landings",0)>0 else "Legendary fish · Still to catch")
	text_page(lines,Rect2(128,126,704,327),18,PAPER)
	record_back()

func open_delivery(address := "") -> void:
	var news: Dictionary = game.apartment().gazette
	var site: String = news.pending if address.is_empty() else address
	if site.is_empty(): return
	var previous: Dictionary = game.profile.duplicate(true)
	Gazette.collect(news,address)
	if site.begins_with(game.Festivals.PREFIX): game.Festivals.read(game,site)
	game.Ninth.Knowledge.read_edition(game,site,news.archive[site].get("local_result",{}))
	if not commit():
		game.profile = previous
		game.capture_snapshot()
		room()
		return
	read_edition(site)

func gazette_sheet(id: String, section: String, back: Callable, typeset := false) -> Panel:
	canvas(id,ROOM)
	if typeset: front.ui.set_meta("menu_back",back)
	var paper: Panel = front.block(Rect2(64,28,832,538),NEWSPRINT,PRINT_INK)
	if typeset:
		var stock := press_rule(Rect2(68,32,824,530),NEWSPRINT)
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://shaders/newsprint.gdshader")
		stock.material = finish
	newspaper_headline("THE HARBOUR GAZETTE",Rect2(86,35,788,63),46 if typeset else 40,PRINT_INK,true,PRESS_HEADLINE if typeset else front.FONT)
	press_rule(Rect2(92,97,776,1))
	press_rule(Rect2(92,102,776,2))
	if typeset: newspaper_headline(section,Rect2(88,108,784,30),16,PRINT_RED,true,PRESS_BODY)
	else: front.words(section,Rect2(88,108,784,30),17,PRINT_RED,true)
	var arrow := press_button("←",Rect2(96,510,62,36),back)
	if typeset: HUD.style_action(arrow,HUD.ActionStyle.STANDARD)
	arrow.name = "PaperBack"
	arrow.accessibility_name = "Back"
	arrow.tooltip_text = "Return to the previous view."
	arrow.grab_focus()
	return paper

func press_rule(area: Rect2, colour := PRINT_INK) -> ColorRect:
	var rule := ColorRect.new()
	rule.position = area.position
	rule.size = area.size
	rule.color = colour
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.ui.add_child(rule)
	return rule

func press_button(caption: String, area: Rect2, callback: Callable) -> Button:
	var key: Button = front.action(caption,area,callback)
	for state in ["normal","hover","pressed","focus"]:
		var fill := Color.TRANSPARENT if state == "focus" else Color("#c9b997") if state in ["hover","pressed"] else NEWSPRINT
		key.add_theme_stylebox_override(state,HUD.frame(fill,PRINT_RED if state == "focus" else PRINT_INK,2 if state == "focus" else 1))
	for color in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		key.add_theme_color_override(color,PRINT_INK)
	return key

const GazetteDeal = preload("res://scripts/gazette_deal.gd")
const WorldHistory = preload("res://scripts/world_history.gd")

func weekly_column(number: int, back: Callable) -> void:
	gazette_sheet("home_gazette_deal","THE SCORER’S COLUMN     •     WEEK %d" % number,back)
	var issue := GazetteDeal.column(number)
	var record: Dictionary = game.apartment().get("gazette_deals",{}).get(str(number),{})
	front.words("On the cloth     " + "   ".join(issue.board.map(CassinoRules.label)),Rect2(107,146,742,43),25,PRINT_INK)
	front.words("Your hand     %s        Their reply     %s" % ["   ".join(issue.hand.map(CassinoRules.label)),CassinoRules.label(issue.reply)],Rect2(107,193,742,43),22,PRINT_INK)
	if record.is_empty():
		front.words("Play one card. They take the most points they can with the printed reply. Count Cassinos, aces and sweeps. How far ahead can you finish?",Rect2(107,240,740,77),18,PRINT_INK)
		for i in issue.lines.size():
			var b := press_button(issue.lines[i].label,Rect2(110+(i%2)*376,319+floori(i/2.0)*44,354,39),func():
				if GazetteDeal.file(game,number,i): weekly_column(number,back)
				else: front.words("Couldn’t file your score. Try again.",Rect2(110,482,710,25),18,PRINT_RED))
			b.tooltip_text = "File this play for week %d." % number
			if i==0: b.grab_focus()
		return
	var yours: Dictionary = issue.lines[record.choice]
	var local: Dictionary = issue.lines[issue.pick]
	front.words("YOUR SCORECARD",Rect2(107,246,740,34),19,PRINT_RED)
	front.words("%s. Reply: %s. You %d, opponent %d." % [yours.label,yours.answer,yours.won,yours.given],Rect2(107,280,740,62),20,PRINT_INK)
	front.words("%s’S SCORECARD" % str(issue.local).to_upper(),Rect2(107,349,740,34),19,PRINT_RED)
	front.words("%s. Reply: %s. %s %d, opponent %d." % [local.label,local.answer,issue.local,local.won,local.given],Rect2(107,384,740,64),20,PRINT_INK)
	front.words("Your margin %s%d    •    %s’s margin %s%d" % ["+" if yours.net>0 else "",yours.net,issue.local,"+" if local.net>0 else "",local.net],Rect2(107,456,740,38),20,PRINT_RED)

func newspaper_file(index := 0, focus_site := "") -> void:
	gazette_sheet("home_gazette_file","COLLECTED EDITIONS",filed_records)
	var news: Dictionary = game.apartment().get("gazette", {})
	press_button("THIS WEEK’S DEAL",Rect2(180,510,211,36),weekly_column.bind(GazetteDeal.week(game.apartment().night),newspaper_file.bind(index,focus_site))).tooltip_text = "Open the current weekly supplement."
	if game.Ninth.active(game):
		press_button("FROM OUR ARCHIVE",Rect2(410,510,231,36),newspaper_history.bind(newspaper_file.bind(index,focus_site))).tooltip_text = "Read older articles about Cloverleaf and its Cassino league."
	var saved: Array = news.get("archive", {}).keys()
	saved.reverse()
	if saved.is_empty():
		text_page(["The file is empty. Open the Harbour Gazette when it arrives at the apartment. The newsboy takes yesterday’s unread copy away."], Rect2(128,148,700,170),20,PRINT_INK)
		return
	var y := 148
	for i in range(index, mini(index + 5, saved.size())):
		var site: String = saved[i]
		var copy: Array = Gazette.articles(site)
		var headline: String = copy[0] if not copy.is_empty() else news.archive[site].local_result.headline
		if news.archive[site].get("overseas_lead",false): headline = game.Overseas.UPSET
		var button: Button = press_button("No. %d   ·   %s" % [news.issued.find(site)+1, headline], Rect2(128,y,701,47), read_edition.bind(site,1,index))
		button.tooltip_text = "Read this filed edition."
		if site == focus_site or (focus_site.is_empty() and i == index): button.grab_focus()
		y += 56
	if index > 0: press_button("NEWER", Rect2(495,478,145,36), newspaper_file.bind(index-5))
	if index+5 < saved.size(): press_button("OLDER", Rect2(656,478,173,36), newspaper_file.bind(index+5))
	front.words("%d filed of %d delivered" % [saved.size(),news.issued.size()],Rect2(128,434,700,36),18,PRINT_RED)

func newspaper_history(back: Callable) -> void:
	gazette_sheet("home_gazette_history","FROM OUR ARCHIVE",back)
	var entries := WorldHistory.archive()
	var y := 145
	for article: String in entries:
		var entry: Dictionary = entries[article]
		var link := press_button(entry.title,Rect2(128,y,701,41),read_newspaper_history.bind(article,back))
		link.tooltip_text = entry.source
		y += 50

func read_newspaper_history(article: String, back: Callable) -> void:
	var entry: Dictionary = WorldHistory.archive()[article]
	var paper := gazette_sheet("home_gazette_history_article","FROM OUR ARCHIVE",newspaper_history.bind(back))
	newspaper_headline(entry.title,Rect2(107,145,745,54),29,PRINT_INK)
	front.words(entry.source,Rect2(108,209,735,45),16,PRINT_RED)
	text_page([entry.text],Rect2(108,271,735,204),20,PRINT_INK)
	ReadingLayout.use_stage(paper,null,true,0,FOLIO_WIDTH)

func newspaper_headline(text: String, area: Rect2, point_size: int, ink: Color, centred := false, typeface: Font = preload("res://assets/art/CassinoPixel.ttf")) -> void:
	var label: Label = front.words(text,area,point_size,ink,centred)
	label.add_theme_font_override("font",typeface)
	label.max_lines_visible = -1
	while point_size > 17 and label.get_line_count() * (typeface.get_height(point_size) + label.get_theme_constant("line_spacing")) > area.size.y:
		point_size -= 1
		label.add_theme_font_size_override("font_size",point_size)
	label.max_lines_visible = maxi(1,floori(area.size.y / (typeface.get_height(point_size) + label.get_theme_constant("line_spacing"))))

func read_edition(site: String, page_no := 1, archive_index := -1) -> void:
	var news: Dictionary = game.apartment().gazette
	if not news.archive.has(site): return
	var articles: Array = Gazette.articles(site)
	var result: Dictionary = news.archive[site].get("local_result",{})
	var ink := PRINT_INK
	var red := PRINT_RED
	gazette_sheet("home_gazette","No. %d     •     LATE CITY EDITION     •     ONE PENNY     •     Page %d" % [news.issued.find(site)+1,page_no],room if archive_index < 0 else newspaper_file.bind(archive_index,site))
	var rail: Array = news.archive[site].get("rail",[])
	var wire: String = news.archive[site].wire
	var sports_only := articles.is_empty()
	var sports_page := 3 if rail.is_empty() else 4
	var upset: bool = news.archive[site].get("overseas_lead",false)
	if upset and page_no == 1:
		newspaper_headline(game.Overseas.UPSET,Rect2(95,145,770,87),31,ink)
		front.words(game.Overseas.UPSET_COPY,Rect2(96,236,763,110),20,ink)
		front.block(Rect2(96,354,765,2),ink)
		front.words("FROM THE HOME TABLES",Rect2(96,368,760,30),19,red)
		front.words(result.report if not result.is_empty() else articles[0],Rect2(96,402,761,97),20,ink)
	elif sports_only or (page_no == sports_page and not result.is_empty()):
		front.words("LOCAL CASSINO  ·  THE OFFICIAL COUNT",Rect2(96,151,760,32),20,red)
		newspaper_headline(result.headline,Rect2(96,188,760,83),29,ink)
		front.words(result.report if sports_only else "Elsewhere on the wire · "+str(articles[2]),Rect2(96,273,760,82),19,ink)
		front.block(Rect2(96,359,765,2),ink)
		front.words(result.scorecard,Rect2(96,377,760,53),21,ink)
		front.words(result.count,Rect2(96,434,760,64),18,ink)
	elif page_no == 1:
		newspaper_headline(articles[0],Rect2(95,144,770,76),32,ink)
		front.words(articles[1],Rect2(96,222,763,128),20,ink)
		front.block(Rect2(96,354,765,2),ink)
		front.words("FROM THE SPORTS WIRE" if result.is_empty() else "LOCAL CASSINO  ·  FULL SCORE INSIDE",Rect2(96,368,760,30),19,red)
		front.words(articles[2] if result.is_empty() else result.report,Rect2(96,402,761,97),20,ink)
	elif page_no == 2 and site.begins_with("overseas_"):
		front.words("FROM THE CABLE FILE",Rect2(96,148,760,34),20,red)
		print_columns([articles[2]+" · "+articles[3]],Rect2(96,193,766,220))
		front.block(Rect2(96,419,765,2),ink)
		front.words("SMALL ADVERTISEMENTS",Rect2(96,428,760,26),18,red)
		front.words(articles[4],Rect2(96,458,760,39),18,ink)
	elif page_no == 3:
		front.words("FROM THE RAILWAY DESK",Rect2(96,155,760,36),21,red)
		newspaper_headline(rail[0],Rect2(96,205,760,85),30,ink)
		front.words(rail[1],Rect2(96,298,760,168),21,ink)
	else:
		front.words("IN THE CHAMPION’S CORNER",Rect2(96,146,760,32),21,red)
		front.words(articles[3],Rect2(96,184,760,97),20,ink)
		front.block(Rect2(96,291,765,2),ink)
		front.words("SMALL ADVERTISEMENTS",Rect2(96,305,760,30),18,red)
		front.words(articles[4],Rect2(96,339,760,80),19,ink)
		if not wire.is_empty():
			var ticker := RichTextLabel.new()
			ticker.position = Vector2(96,421)
			ticker.size = Vector2(760,82)
			ticker.focus_mode = Control.FOCUS_ALL
			ticker.add_theme_color_override("default_color",red)
			ticker.add_theme_font_size_override("normal_font_size",18)
			ticker.add_theme_font_override("normal_font",front.FONT)
			ticker.text = "STOP PRESS  ·  " + wire
			front.ui.add_child(ticker)
	var edition := read_edition.bind(site,page_no,archive_index)
	press_button("SCORER’S COLUMN",Rect2(168,510,202,36),weekly_column.bind(int(news.archive[site].get("column_week",GazetteDeal.week(game.apartment().night))),edition)).tooltip_text = "Play this edition’s weekly deal."
	if not news.archive[site].get("harbour",{}).is_empty():
		press_button("HARBOUR PAGE",Rect2(380,510,164,36),harbour_page.bind(site,page_no,archive_index)).tooltip_text = "Read fixtures and letters to the editor."
	if int(news.archive[site].get("overseas_day",0)) > 0:
		press_button("CABLES",Rect2(554,510,105,36),world_page.bind(site,edition)).tooltip_text = "Read the overseas Cassino dispatches up to this edition."
	if sports_only:
		if upset: press_button("LOCAL SCORES" if page_no == 1 else "FRONT PAGE",Rect2(669,510,188,36),read_edition.bind(site,2 if page_no == 1 else 1,archive_index))
		return
	var pages := 2 if rail.is_empty() else 3
	if not result.is_empty(): pages += 1
	var caption := "TURN PAGE  ›" if page_no < pages else "‹  FRONT PAGE"
	if page_no == 2 and not rail.is_empty(): caption = "RAILWAY DESK  ›"
	if not result.is_empty() and page_no+1 == sports_page: caption = "LOCAL SCORES  ›"
	press_button(caption,Rect2(669,510,188,36),read_edition.bind(site,page_no % pages + 1,archive_index)).grab_focus()

func world_page(site := "", back := Callable()) -> void:
	var issue: Dictionary = game.apartment().get("gazette",{}).get("archive",{}).get(site,{})
	var day: int = game.Overseas.night(game) if site == "" else issue.get("overseas_day",0)
	var shield: int = game.Overseas.shield_progress(game) if site == "" else issue.get("overseas_shield",0)
	var foreign: bool = game.apartment().mail.has("foreign_front") if site == "" else issue.get("overseas_cutting",false)
	gazette_sheet("home_world_wire","OVERSEAS CASSINO  •  FROM OUR CORRESPONDENTS",back if back.is_valid() else filed_records)
	var lines := []
	if foreign:
		var cutting: Dictionary = game.Overseas.book(game).get("cutting",{})
		if not cutting.is_empty():
			lines.append("Cloverleaf on the Antwerp front page · ANTWERP, from the Sportblad. "+str(cutting.copy))
	lines.append_array(game.Overseas.reports(game.Overseas.SHIELD,shield))
	lines.append_array(game.Overseas.reports(game.Overseas.INTERNATIONAL,day))
	print_columns(lines)

func harbour_page(site: String, page_no := 1, archive_index := -1) -> void:
	var page: Dictionary = game.apartment().gazette.archive.get(site,{}).get("harbour",{})
	if page.is_empty(): return
	if page.get("printer",false) and not game.Harbour.book(game).has("saw_sort"):
		game.Harbour.book(game).saw_sort = true
		commit()
	gazette_sheet("home_harbour_page","No. %d     •     THE HARBOUR PAGE     •     FIXTURES AND LETTERS" % (game.apartment().gazette.issued.find(site)+1),read_edition.bind(site,page_no,archive_index))
	var columns: Array = page.lines.duplicate()
	var city: Array = Gazette.articles(site)
	if game.apartment().gazette.archive[site].get("overseas_lead",false) and not city.is_empty() and not site.begins_with("overseas_"):
		columns.push_front(city[0]+" · "+city[1])
	print_columns(columns)
	if page.open and not game.Harbour.book(game).has("reply"):
		for i in game.Harbour.REPLIES.size():
			var choice: String = game.Harbour.REPLIES.keys()[i]
			press_button(game.Harbour.REPLIES[choice][0],Rect2(325+i*250,510,242,36),send_harbour_reply.bind(site,choice,page_no,archive_index)).tooltip_text = game.Harbour.REPLIES[choice][1]
	elif game.Harbour.book(game).has("reply"):
		front.words("Your letter to the editor is on file.",Rect2(330,510,495,36),18,PRINT_RED)

func print_scroll(area: Rect2, typeset: bool) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	front.ui.add_child(scroll)
	if typeset:
		var bar := scroll.get_v_scroll_bar()
		var track := StyleBoxFlat.new()
		track.bg_color = Color("#86674435")
		track.content_margin_left = 2
		track.content_margin_right = 2
		var thumb := track.duplicate() as StyleBoxFlat
		thumb.bg_color = Color("#866744")
		for state in ["scroll","scroll_focus"]: bar.add_theme_stylebox_override(state,track)
		for state in ["grabber","grabber_highlight","grabber_pressed"]: bar.add_theme_stylebox_override(state,thumb)
	return scroll

func print_columns(columns: Array, area := Rect2(96,149,766,339), typeset := false) -> void:
	print_articles(print_scroll(area,typeset),columns,typeset)

func print_spread(lead: Array, score: Array, area: Rect2) -> void:
	var scroll := print_scroll(area,true)
	scroll.name = "MatchReportSpread"
	var spread := HBoxContainer.new()
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation",17)
	scroll.add_child(spread)
	var leading := print_articles(spread,lead,true)
	leading.size_flags_stretch_ratio = 1.12
	var divider := VSeparator.new()
	var line := StyleBoxLine.new()
	line.color = PRINT_INK
	line.thickness = 1
	line.vertical = true
	divider.add_theme_constant_override("separation",1)
	divider.add_theme_stylebox_override("separator",line)
	spread.add_child(divider)
	print_articles(spread,score,true)

func print_articles(parent: Control, columns: Array, typeset: bool) -> VBoxContainer:
	var stories := VBoxContainer.new()
	stories.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stories.add_theme_constant_override("separation",12 if typeset else 8)
	parent.add_child(stories)
	for column: String in columns:
		var article := VBoxContainer.new()
		article.add_theme_constant_override("separation",3)
		stories.add_child(article)
		var parts := column.split(" · ",true,1)
		if parts.size() == 2:
			var heading := Label.new()
			heading.text = parts[0]
			if typeset: heading.add_theme_font_override("font",PRESS_HEADLINE)
			heading.add_theme_font_size_override("font_size",FrontSettings.reading_size(18))
			heading.add_theme_color_override("font_color",PRINT_RED)
			heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			article.add_child(heading)
		var body := Label.new()
		body.text = parts[-1]
		if typeset: body.add_theme_font_override("font",PRESS_BODY)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_theme_color_override("font_color",PRINT_INK)
		body.add_theme_font_size_override("font_size",FrontSettings.reading_size(18))
		article.add_child(body)
	return stories

func send_harbour_reply(site: String, choice: String,page_no: int,archive_index: int) -> void:
	if game.Harbour.write(game,site,choice):
		commit()
		harbour_page(site,page_no,archive_index)

func post_letter(key: String) -> Array:
	var letter: Array = game.apartment().mail[key]
	var final_key := "public_final_%s_%d" % [game.state.color,game.LEVELS]
	if key == final_key and game.Ninth.active(game) and letter[0] != "Palace fixture desk · Championship invitation":
		# Current careers saved with the former hearing letter keep the advertised date.
		return game.championship_invitation(str(letter[1]).get_slice("\n\n",1))
	if key in ["threshold","receipt"] and game.Ninth.active(game):
		return ["Earlier circuit · "+str(letter[0]),"Filed with your old circuit papers.\n\n"+str(letter[1])]
	if key == "ninth_len_"+str(game.state.color) and game.Ninth.active(game) and str(letter[1]).contains("Please tell Mara what Connie saw"):
		return [letter[0],game.Ninth.Knowledge.nell_reply()]
	if key == "first" and game.Ninth.active(game) and str(letter[1]).contains("tracing of Len’s tally"):
		return game.first_victory_letter()
	return letter

func letter_subject(key: String) -> String:
	return game.Tide.EDITIONS.get(key,post_letter(key)[0])

func personal_post() -> String:
	var h := game.apartment()
	var priority := []
	for who in game.Household.book(game).get("departed",{}): priority.push_front("farewell_"+who)
	priority += ["lantern_seal" if game.sealed_lantern_deck() != "" else ""]
	if game.Ninth.active(game) and game.Ninth.LastCarriage.book(game).get("stage","") in ["offered","accepted"]:
		priority.append(game.Ninth.LastCarriage.letter_key(game))
	if game.statements.Reckonings.scene(game,"mara") == "mara/broken":
		priority.append("kitchen_names_"+str(game.state.color))
	var fate: String = game.Tide.book(game).fate
	if fate != "": priority.append("tide_"+fate.to_lower())
	if not game.Ninth.active(game):
		priority.append("amended_settlement_"+str(game.state.color))
		priority.append(("relief_return_" if game.inquiry().get("12") == "witness" else "relief_order_")+str(game.state.color))
		if game.inquiry().get("12","") != "witness": priority.append("petition_"+str(game.state.color))
	if game.Ninth.active(game) and not game.Ninth.record(game).choices.has("salon"):
		priority.append("ninth_salon_invitation_"+str(game.state.color))
	priority.append("entrusted_%s_%s" % [game.state.color,game.circuit_file().get("courier","")])
	priority.append(game.itinerary().get("final_booking",{}).get("letter",""))
	for key in priority:
		if h.mail.has(key) and not h.read.has(key): return key
	var keys: Array = h.mail.keys()
	keys.reverse()
	for key: String in keys:
		if key.begins_with("delivery_"+str(game.state.color)+"_") and not h.read.has(key): return key
	return ""

func sync_home_mail() -> bool:
	if not game.story_available(): return false
	var changed := Talks.sync_home_post(game)
	var mail: Dictionary = game.apartment().mail
	for actor in ["ellis","vane"]:
		var scene: String = game.statements.Reckonings.scene(game,actor)
		if scene.is_empty(): continue
		var key := "meeting_%s_%s" % [game.state.color,scene]
		if mail.has(key): continue
		var who := game.statements.witness_name(game,actor)
		mail[key] = [who+" · A word in private","I’d like to talk about what happened after your decision. Reply to arrange a meeting. — "+who]
		changed = true
	return changed

func filed_match_paper(key: String) -> bool:
	if not game.Ninth.active(game): return false
	return key in ["first","sports_desk_cutting"] or key.begins_with("entry_carbon_") or key.begins_with("title_")

func post(focused_letter := "", papers_open := false) -> void:
	if game.story_available(): game.deliver_case_post()
	sync_home_mail()
	game.Tide.observe(game, "post")
	var paper := folio("post", "LETTERS & DISPATCHES")
	ReadingLayout.use_stage(paper,null,true,0,FOLIO_WIDTH)
	if game.state.get("visitor_duel", {}).has("tide") or not game.Tide.offers(game).is_empty():
		front.action("APPOINTMENTS", Rect2(515, 70, 174, 35), appointments).tooltip_text = "Check where each invitation can be used."
	var h := game.apartment()
	var keys: Array = h.mail.keys()
	keys.reverse()
	var next := personal_post()
	var ordered := []
	var papers := []
	if next != "": ordered.append(next)
	for read in [false,true]:
		for key: String in keys:
			if key == next or h.read.has(key) != read: continue
			if filed_match_paper(key): papers.append(key)
			else: ordered.append(key)
	if focused_letter in papers: papers_open = true
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(128,135)
	scroll.size = Vector2(701,315)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	front.ui.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var post_help := preload("res://scripts/campaign_lessons.gd").inline_tip(game,rows,"post") if not keys.is_empty() else null
	if not papers.is_empty(): ordered.append("@papers")
	if papers_open: ordered.append_array(papers)
	for key in ordered:
		if key == "@papers":
			var drawer := Button.new()
			drawer.text = ("Close" if papers_open else "View")+" match receipts and references (%d)" % papers.size()
			drawer.tooltip_text = "Score slips, entry receipts and signed references from venue champions."
			drawer.pressed.connect(post.bind("@papers",not papers_open))
			rows.add_child(drawer)
			if focused_letter == key or ordered.front() == key: drawer.grab_focus()
			continue
		var letter := Button.new()
		letter.text = game.Ninth.display(game,("" if h.read.has(key) or filed_match_paper(key) else "New · ") + letter_subject(key))
		letter.alignment = HORIZONTAL_ALIGNMENT_LEFT
		letter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		letter.tooltip_text = "Open this letter."
		letter.pressed.connect(read_letter.bind(key))
		rows.add_child(letter)
		if key == focused_letter or (focused_letter not in ordered and key == ordered.front()):
			letter.grab_focus()
			scroll.ensure_control_visible.call_deferred(letter)
	if post_help and next != "" and rows.get_child_count() > 1: rows.move_child(post_help,1)
	if keys.is_empty():
		var empty := Label.new()
		empty.text = "Nothing under the door tonight."
		rows.add_child(empty)
	if has_friendly_tables() or keys.any(func(key): return str(key).begins_with("variant_")):
		front.action("PRIVATE GAMES",Rect2(128,474,250,42),variant_tables).tooltip_text = "Read private invitations and check their results."
	if game.carbon_pending():
		front.action("THE OFFICE COPY",Rect2(400,474,265,42),carbon_visit).tooltip_text = "Hear Elias and Ruth, then decide who carries the office copy."
	commit()

func read_letter(key: String) -> void:
	var h := game.apartment()
	if not h.mail.has(key): return
	h.read[key] = true
	game.Ninth.Knowledge.read_letter(game,key)
	var copy_prefix := "night_copy_%s_" % game.state.color
	if key.begins_with(copy_prefix):
		game.circuit_file().get_or_add("copy_read",{})[key.trim_prefix(copy_prefix)] = true
	if key == "band_reference": game.BlueNote.honour_reference(game)
	if key == "threshold" and not game.Ninth.active(game) and h.clue == 1: h.clue = 2
	commit()
	folio("letter","CORRESPONDENCE")
	var back_to_post := post.bind(key)
	front.ui.set_meta("menu_back",back_to_post)
	var letter: Array = post_letter(key).duplicate()
	if key.begins_with("variant_"):
		var variant := key.trim_prefix("variant_")
		if game.Evenings.INVITES.has(variant):
			letter[1] = game.Evenings.invitation_letter(game,variant)
	# Directions in letters are saved verbatim in older campaigns.
	letter[1] = str(letter[1]).replace(" under Around Town","").replace(" under Appointment Sites","").replace("World Map → Old Oil Quay → ","World Map → ")
	if key.begins_with("ash_"):
		var signal_id := key.trim_prefix("ash_")
		if game.Following.SERVICE_MARKS.has(signal_id):
			letter = [letter[0],str(letter[1])+"\n\n"+str(game.Following.SERVICE_MARKS[signal_id])]
	if key == "local_introductions":
		letter = [letter[0],HARBOUR_NOTE+" — "+str(letter[1]).rsplit(" — ",true,1)[-1] if " — " in str(letter[1]) else HARBOUR_NOTE]
	if key == "tide_egg":
		letter = [letter[0],str(letter[1]).replace("ask about the hem in apartment Appointments.","take it to The Keeper’s Stair to ask about the hem.")]
	if key == "asylum_gallery":
		letter[1] = str(letter[1]).replace("come play either of us. J.","come play either of us when we’re in. J.").replace("gallery on any evening","gallery whenever a proprietor is in")
		if not str(letter[1]).contains(game.Asylum.SHIFT_HOURS):
			letter[1] += "\n\n" + game.Asylum.SHIFT_HOURS
	if key=="asylum_gallery" and game.Relationships.reserved_club(game):
		letter=[letter[0],str(letter[1])+"\n\nThe porter has pencilled a note on the back. The gallery is now reserved for the owners’ household."]
	elif key=="asylum_gallery" and game.Asylum.barred(game):
		letter=[letter[0],str(letter[1])+"\n\nThe porter has struck your name from the list. This card no longer admits you."]
	var subject: Label = front.words(letter_subject(key),Rect2(129,130,699,60),FrontSettings.reading_size(23),GOLD)
	subject.name = "LetterSubject"
	subject.max_lines_visible = -1
	if key == game.Ninth.ash_followup_key(game) and game.Ninth.active(game):
		var plot := game.Ninth.record(game)
		var scene: Array = game.Ninth.ASH_FOLLOWUPS.get(plot.get("ash",""),[])
		var body: Array = [letter[1]]
		if not scene.is_empty():
			if plot.has("ash_answer_delivered"): body.append(scene[3+int(plot.ash_answer)][1])
			elif plot.has("ash_answer"): body.append("Your answer is in the outgoing post. You chose to "+str(scene[3+int(plot.ash_answer)][0]).to_lower()+".")
			else:
				if not game.Ninth.ash_contact_available(game,scene[0]): body.append("You still have the letter. A personal reply cannot reach "+str(scene[0])+" just now.")
				for index in 2:
					var reply: Button = front.action(scene[3+index][0],Rect2(129+350*index,427,338,42),func():
						var before := game.profile.duplicate(true)
						if game.Ninth.answer_ash_followup(game,index):
							if not commit():
								game.profile = before
								game.capture_snapshot()
								return
							read_letter(key))
					reply.disabled = not game.Ninth.ash_answer_can_reach(game,plot.ash,index)
		text_page(body,Rect2(129,201,699,208))
		front.action("BACK TO POST",Rect2(129,501,206,37),back_to_post,HUD.ActionStyle.QUIET)
		return
	if key == "ash_candidate" and game.Ninth.active(game):
		var approach: String = game.Ninth.record(game).get("ash","")
		text_page([letter[1],game.Ninth.ash_result(game),game.Ninth.ash_meeting_lead(game)],Rect2(129,201,699,210))
		if approach == "" and game.Ninth.Knowledge.ash_tip(game).get("state","") != "pending":
			var choices := [["withdraw","Return the unsigned note"]] if game.Ninth.ash_meeting_booked(game) else [["initiate","Attend their initiation"],["infiltrate","Attend and copy their notes"],["expose","Post a copy to Ren"],["withdraw","Return the unsigned note"]]
			for index in choices.size():
				var choice: Array = choices[index]
				var button: Button = front.action(choice[1],Rect2(129+350*(index%2),413+41*floori(index/2.0),338,36),func():
					var previous := game.profile.duplicate(true)
					if game.Ninth.choose_ash(game,choice[0]):
						if not commit():
							game.profile = previous
							game.capture_snapshot()
							front.words(notice,Rect2(342,497,485,48),15,PAPER)
							return
						read_letter(key))
				if choice[0] == "expose":
					button.disabled = not game.Ninth.Knowledge.ren_accepts_tip(game)
					if button.disabled: button.set_meta("inspect_unavailable",true)
					button.tooltip_text = "Send a sealed copy to Ren Navarro at the Gazette." if not button.disabled else "Ren is unavailable for a confidential tip."
		front.action("BACK TO POST",Rect2(129,501,206,37),back_to_post,HUD.ActionStyle.QUIET)
		return
	if key == "asylum_gallery":
		var directions := "World Map → The Asylum → Private Gallery." if game.Asylum.invited(game) else ""
		text_page([game.Ninth.display(game,letter[1]),directions],Rect2(129,203,699,244))
		front.action("BACK TO POST",Rect2(129,474,208,40),back_to_post,HUD.ActionStyle.QUIET)
		return
	if key == game.SailLoft.INVITE:
		var record: Dictionary = game.SailLoft.book(game)
		var contents := [letter[1]]
		if record.has("gift"): contents.append("Filed · The keys have gone back. You kept "+str(record.gift)+".")
		elif record.get("stage","") == "withdrawn": contents.append("Filed · You declined May’s invitation.")
		elif not record.has("stage"): contents.append("World Map → Salter’s Draw Rooms. May is waiting upstairs.")
		text_page(contents,Rect2(129,203,699,244))
		front.action("BACK TO POST",Rect2(129,474,208,40),back_to_post,HUD.ActionStyle.QUIET)
		return
	if key == "marseille_shutters":
		front.picture(load("res://assets/art/marseille_shutters.png"),Rect2(138,187,379,240))
		text_page([letter[1]],Rect2(530,195,291,240))
		front.action("BACK TO POST",Rect2(129,474,208,40),back_to_post,HUD.ActionStyle.QUIET)
		return
	if key == "foreign_front":
		var cutting: Dictionary = game.Overseas.book(game).cutting
		front.words("ANTWERPS SPORTBLAD",Rect2(129,187,690,52),32,GOLD,true)
		text_page([cutting.headline,cutting.copy,"Harbour cable · Translated for the morning edition."],Rect2(145,254,665,180))
		front.action("BACK TO POST",Rect2(129,474,208,40),back_to_post,HUD.ActionStyle.QUIET)
		return
	var content := [letter[1]]
	if key == "kitchen_names_"+str(game.state.color):
		content[0] = str(content[0]).replace("Leave word in the Visitors Book.","Reply to this note.")
	var guide_topic := key.trim_prefix("guide_case_%s_" % game.state.color)
	var can_request_guide := guide_topic in Talks.EVENTS and Talks.unlocked(game,guide_topic) and Talks.pending(game) != ""
	var current_call: Dictionary = h.get("guide_call",{})
	var guide_actor := game.Company.guide_actor(game)
	var awaiting_guide: bool = current_call.get("night",-1) > h.night and current_call.get("actor","") == guide_actor
	if can_request_guide and awaiting_guide:
		content.append("Expected at the apartment on night %d." % current_call.night)
	if key == "ash_short_bell" and not str(letter[1]).contains("violet pen"):
		content.append("The foot of the printed seven has been drawn in by hand in violet ink.")
	if key == "ash_short_bell" and game.Harbour.book(game).get("saw_sort",false):
		content.append("Set beside the printed fixture card, the two sevens have the same little kick of violet at the foot.")
	var card_owner := key.trim_prefix("calling_card_") if key.begins_with("calling_card_") else ""
	if card_owner in game.Company.FRIENDS:
		content[0] = game.Company.CALLING_CARDS[card_owner]
		var card_status: String = game.Company.visiting_status(game,card_owner)
		if card_status != "": content.append(card_status)
	var guest_site := key.trim_prefix("guest_list_") if key.begins_with("guest_list_") else ""
	if guest_site in game.DOOR_SPONSORS:
		var sponsor: String = game.DOOR_SPONSORS[guest_site]
		if game.admission_book().has(guest_site):
			content.append("Porter’s ledger · Your admission is recorded. You can return without paying again.")
		elif game.uses_venue_memberships():
			content.append("Porter’s ledger · This letter covers a visit. To play, pay the one-time venue membership when you take your seat.")
		elif not game.sponsor_available(sponsor):
			var reason := "The sponsor is unavailable."
			if sponsor == "mara" and game.Ninth.mara_withholds_backing(game): reason = "Mara withdrew her backing."
			content.append("Porter’s ledger · "+reason+" The ordinary entrance fee applies.")
	var champion_room := {}
	if key.begins_with("title_") and game.story_available():
		for chapter in game.content.chapters:
			for room in chapter.venues:
				if room.id != key.trim_prefix("title_") or not room.has("champion"): continue
				champion_room = room
				var host: Dictionary = room.champion
				var reference := game.champion_reference(host.witness)
				var attribution := reference.split(" · ",true,1)
				content[0] = attribution[1] if attribution.size() == 2 else host.reference
				if game.Tide.book(game).get("inlays",{}).has(room.id):
					content.append("Fitted · " + host.inlay + ". " + host.setting)
				elif reference.is_empty():
					content.append("Win the title at %s on this circuit or return to the circuit where you earned the reference." % room.name)
				elif game.champion_case_filed(room):
					content.append("Case filed · Open the World Map, select %s and choose Rematch Champion." % room.name)
				elif game.can_file_champion_carbon(room):
					content.append("There is no second witness to sign in person. File the maker’s carbon enclosed with this reference, then return for a title game.")
				else:
					var case := game.champion_investigation(host.witness)
					if not case.is_empty():
						content.append(game.champion_investigation_lead(room,case))
					else:
						content.append("Keep this reference for “%s”. Open Journal → Threads to follow the witness’s case." % game.statements.cases[host.witness].title)
	var amendment := ""
	var tide_letter := key.begins_with("tide_invite_") or key.begins_with("tide_trace_") or key.begins_with("tide_lead_")
	if tide_letter:
		var index := key.get_slice("_",2).to_int()
		if index >= 0 and index < game.Tide.TRAILS.size():
			var lead := game.Tide.trail_lead(game,index)
			if key.begins_with("tide_invite_") and game.Tide.book(game).steps[index]==4:
				var keeper := game.Tide.keeper(game,index)
				if str(letter[0]) != "Private game · "+keeper:
					content.append("The house has changed the booking. %s will keep this appointment." % keeper)
			if lead != "" and lead != letter[1]: content.append(lead)
	if key in ["tide_egg","hem","robes","tide_drowned","tide_daybreak"]:
		var tide := game.Tide.book(game)
		if tide.egg:
			if tide.get("vestments",0) == 2: content.append("Fitting complete · The cultist robes are in your wardrobe.")
			if tide.round == game.Tide.FIELD.size(): content.append("Daybreak · All six seats are cleared. Another circuit of the seats is optional.")
			else: content.append(observatory_objective())
	if key in ["blue_programme","band_reference"]:
		var update := game.BlueNote.journal(game)
		if update != "": content.append("Desk note · "+update)
	if key.begins_with("carbon_visit_"):
		var deck := key.trim_prefix("carbon_visit_")
		var file: Dictionary = game.profile.colors.get(deck,{}).get("circuit_file",{}).get("vane",{})
		if file.has("carbon_outcome"): content.append("Filed · "+str(game.Narrative.CARBON_PAYOFF[file.carbon_outcome]))
		elif file.has("keeper"): content.append("Signed receipt · "+str(game.Narrative.CARBON_REPLY[file.keeper]))
		elif file.get("visit_dismissed",false): content.append("No reply sent. Nobody was named to carry the office copy.")
		elif deck != game.state.color: content.append("This visit concerns the "+game.color(deck).name+" circuit.")
	if key == "lantern_seal":
		content.append("Desk note · "+game.lantern_inquiry_note())
	for deck in game.colors():
		var id: String = deck.id
		var file: Dictionary = game.profile.colors.get(id,{}).get("circuit_file",{})
		var invitation := "invite_"+id+"_"
		if key.begins_with(invitation):
			var district := key.trim_prefix(invitation)
			if file.get("rooms",{}).has(district):
				var custody := game.exhibit_custody(district.to_int(),"",id)
				if custody != "": content.append(custody)
				elif id == game.state.color and game.story_available():
					var terms := game.private_terms(district.to_int())
					content.append("Scorer’s note · "+str(terms.note) if terms.note != "" else "Current entry · %d credits." % terms.due)
				if id != game.state.color: content.append("This invitation belongs to the %s circuit." % deck.name)
		var docket := "entrusted_"+id+"_"
		if key.begins_with(docket) or key.begins_with("delivery_"+id+"_"):
			var witness := key.trim_prefix(docket).trim_prefix("delivery_"+id+"_")
			var status: String = file.get("witness_statements",{}).get(witness,{}).get("commission","")
			match status:
				"delivered":
					content.append("Filed · Delivery signed for at "+game.statements.destination(witness)+".")
					var status_line := game.statements.receipt_terms(game,witness,id)
					if status_line != "": content.append(status_line)
				"declined": content.append("Filed · Exhibit returned to its owner.")
				"carrying":
					if id == game.state.color and game.story_available(): content.append(game.statements.directions(game,witness))
					else: content.append("Still entrusted · "+game.statements.destination(witness)+".")
				_: content.append("Archived docket · No current commission on this circuit.")
			if id != game.state.color and status in ["delivered","carrying"]:
				content.append("This table belongs to the %s circuit. Select its deck from your portrait at the apartment." % deck.name)
		if key == "kitchen_names_"+id:
			var meeting: Dictionary = file.get("reckonings",{}).get("mara",{})
			if meeting.get("scene","") == "mara/broken":
				content.append("Filed at the hatch · "+str(game.statements.Reckonings.SCENES[meeting.scene][3+int(meeting.pick)]))
			elif not file.has("kitchen_promise"):
				content.append("Earlier correspondence · No current hatch meeting is recorded.")
			elif id != game.state.color:
				content.append("This letter belongs to the %s circuit." % deck.name)
		var petition := key == "petition_"+id
		var agreement := key == "settlement_%s_%s" % [id,file.get("guarantee","")]
		if petition and not file.has("amended_from"):
			if id != game.state.color: content.append("Select the %s deck from your portrait at the apartment first." % deck.name)
			content.append(game.PETITION_DIRECTIONS)
		if (petition or agreement or key == "statement_"+id+"_12") and file.has("amended_from"):
			amendment = "amended_settlement_"+id
			if petition: content.append("Filed · Vale presented this petition. The amended dispatch is attached.")
			elif agreement: content.append("Filed · The clerk attached this signed agreement to the amended ruling.")
			else: content.append("Later court entry · This ruling was superseded. See the amended settlement in your post.")
	if key.begins_with("variant_") and h.get("variant_wins",{}).has(key.trim_prefix("variant_")):
		content.append("Filed · You won the private game. The host has paid the prize.")
	elif key.trim_prefix("variant_") in game.Evenings.INVITES and not game.is_guest_duel():
		var name := key.trim_prefix("variant_")
		var reason: String = game.Evenings.unavailable(game,name,true)
		if reason != "": content.append(reason)
	var fan := key.trim_prefix("fan_fixture_").trim_prefix("fan_parcel_")
	if fan in game.Following.Supporters.FANS:
		var update: String = game.Following.Supporters.note(game,fan)
		if update != "": content.append(update)
		elif game.Following.phase(game,fan) in ["private","hurt","cordial"]: content.append("Filed. This invitation is closed.")
	var favor := key.trim_prefix("ash_")
	if favor in game.Following.FAVORS: content.append(game.Following.entry(game,favor))
	text_page(content,Rect2(129,203,699,244))
	front.action("BACK TO POST",Rect2(129,474,208,40),back_to_post,HUD.ActionStyle.QUIET)
	if fan in game.Following.Supporters.FANS:
		var bond: String = game.Following.phase(game,fan)
		if key.begins_with("fan_fixture_") and bond == "awaiting":
			front.action("SAVE A SEAT",Rect2(350,474,225,40),answer_fan_mail.bind(key,fan,"welcome")).tooltip_text = "Invite the supporter to watch this fixture."
			front.action("ASK FOR SPACE",Rect2(589,474,225,40),answer_fan_mail.bind(key,fan,"space")).tooltip_text = "Decline the visit."
		if key.begins_with("fan_parcel_") and bond == "parcel":
			front.action("UNWRAP PARCEL",Rect2(350,474,225,40),answer_fan_mail.bind(key,fan,"unwrap")).tooltip_text = "Keep the gift and read the enclosed invitation."
	elif favor in game.Following.FAVORS:
		var standing: String = game.Following.status(game,favor)
		if standing == "offered":
			front.action("GIVE YOUR WORD",Rect2(350,474,225,40),answer_circuit_letter.bind(key,"accept"))
		elif standing == "learned":
			front.action("SEND THE HOUR",Rect2(350,474,225,40),answer_circuit_letter.bind(key,"send"))
		if standing in ["offered","accepted","learned"]:
			front.action("DECLINE" if standing == "offered" else "WITHDRAW",Rect2(589,474,225,40),answer_circuit_letter.bind(key,"decline"))
	elif not champion_room.is_empty() and not game.Tide.book(game).get("inlays",{}).has(champion_room.id) and game.can_file_champion_carbon(champion_room):
		front.action("FILE MAKER’S CARBON",Rect2(365,474,270,40),func():
			if game.file_champion_carbon(champion_room): read_letter(key)
			else: front.words("Filing failed. Try again.",Rect2(640,474,250,40),16,PAPER))
	elif not champion_room.is_empty() or key == "lantern_seal" or key.begins_with("delivery_") or key.begins_with("entrusted_"):
		front.action("JOURNAL",Rect2(365,474,208,40),journal)
	elif key == "carbon_visit_"+str(game.state.color) and game.carbon_pending():
		front.action("THE OFFICE COPY",Rect2(365,474,230,40),carbon_visit)
	elif (tide_letter or key in ["tide_egg","tide_drowned","tide_daybreak","robes","hem"]) and (not game.Tide.offers(game).is_empty() or game.state.get("visitor_duel",{}).has("tide")):
		front.action("APPOINTMENTS",Rect2(365,474,230,40),appointments)
	elif key.begins_with("private_score_"):
		front.action("PRIVATE GAMES",Rect2(365,474,230,40),friendly_tables)
	elif key.begins_with("variant_"):
		var name := key.trim_prefix("variant_")
		front.action("PRIVATE GAMES",Rect2(351,474,202,40),variant_tables)
		if game.Evenings.outstanding(game,name) and not game.Evenings.booked(game,name):
			var reason: String = game.Evenings.booking_barrier(game,name)
			var reply: Button = front.action("ACCEPT INVITATION",Rect2(563,474,262,40),book_variant.bind(key,name),HUD.ActionStyle.PRIMARY)
			reply.disabled = not reason.is_empty()
			reply.tooltip_text = reason if reply.disabled else "Tell the host you’ll play on an open evening. You can visit later."
	elif amendment != "" and h.mail.has(amendment):
		front.action("AMENDED DISPATCH",Rect2(365,474,230,40),read_letter.bind(amendment))
	elif key == "kitchen_names_"+str(game.state.color) and game.statements.Reckonings.scene(game,"mara") == "mara/broken":
		front.action("ARRANGE MEETING",Rect2(365,474,230,40),open_statements.bind("mara"))
	elif key.begins_with("meeting_%s_" % game.state.color):
		for actor in ["ellis","vane"]:
			var scene: String = game.statements.Reckonings.scene(game,actor)
			if scene != "" and key == "meeting_%s_%s" % [game.state.color,scene]:
				front.action("ARRANGE MEETING",Rect2(365,474,230,40),open_statements.bind(actor))
	elif can_request_guide and not awaiting_guide and visiting_guide().is_empty() and guide_actor != "" and game.Company.can_visit_home(game,guide_actor):
		front.action("REQUEST A VISIT",Rect2(365,474,230,40),request_guide_visit.bind(key)).tooltip_text = "Ask your guide to come by tomorrow night."
	elif key == "local_introductions":
		front.action("PEOPLE TO ASK",Rect2(365,474,230,40),front.open_campaign_journal.bind("local_introductions")).tooltip_text = "Open the guide’s list of local contacts."

func answer_fan_mail(key: String, who: String, choice: String) -> void:
	if game.Following.Supporters.answer(game,who,choice):
		read_letter(key)

func answer_circuit_letter(key: String, choice: String) -> void:
	if game.Following.answer(game,key.trim_prefix("ash_"),choice):
		commit()
		read_letter(key)

func carbon_visit() -> void:
	if not game.carbon_pending():
		post()
		return
	conversation("carbon_visit","Elias Vane","At the kitchen table",ROOM,true)
	var flag := preload("res://scripts/critical_decision.gd").new()
	front.ui.add_child(flag)
	flag.position = Vector2(866,80)
	text_page([game.Narrative.CARBON_CONFESSION[game.vane_record()["5"]]],Rect2(391,145,505,218))
	for i in 2:
		var keeper: String = ["elias","family"][i]
		var option: Button = front.action(["Let Elias carry the correction","Give the copy to Ruth"][i],Rect2(391,389+i*55,505,44),func():
			if game.entrust_carbon(keeper):
				folio("carbon_answer","THE SIGNED RECEIPT")
				text_page([game.Narrative.CARBON_REPLY[keeper]])
			else:
				front.words("The reply could not be saved. Try again.",Rect2(134,494,685,37),18,PAPER))
		option.tooltip_text = option.text
		if i == 0: option.grab_focus()

func reserved_table() -> BaseButton:
	var destination := Journeys.destination(game)
	var note := "Your table is reserved at %s." % destination.name if game.state.result.is_empty() else "Return to %s for your result." % destination.name
	if destination.key.begins_with("town_"):
		var site: String = destination.key.trim_prefix("town_")
		return address_pin(destination.name,LOCAL_STREETS[site],LANDMARKS.find(site),depart,note)
	if destination.site == "asylum" or (destination.key == "apartment_cards" and game.Asylum.partner(game)):
		return address_pin("The Asylum",Vector2(490,205),-1,depart,note)
	if destination.key == "apartment_cards":
		return address_pin("Apartment",Vector2(258,341),15,depart,note)
	if destination.site == "tide_observatory" or destination.site == "service_stair":
		var stair: bool = destination.site == "service_stair"
		return address_pin(destination.name,Vector2(657,233) if stair else Vector2(909,413),13 if stair else 14,depart,note)
	return draw_map_venue(game.state.level,[],note)

func has_friendly_tables() -> bool:
	return not game.private_games.calls(game).is_empty() or not game.profile.get("private_prizes", {}).is_empty()

func has_variant_invitations() -> bool:
	return game.Evenings.INVITES.keys().any(func(variant): return game.apartment().mail.has("variant_"+variant) and not game.apartment().get("declined_variants",{}).has(variant))

func private_folio_back(caption: String, back: Callable) -> void:
	front.ui.set_meta("menu_back",back)
	front.action(caption,Rect2(492,70,197,35),back)

func play_home_challenge() -> void:
	front.launch(game)

func friendly_tables() -> void:
	folio("friendly_tables","FRIENDLY TABLES")
	if has_variant_invitations(): private_folio_back("PRIVATE GAMES",variant_tables)
	else: private_folio_back("BACK TO POST",post)
	var lines: Array[String] = []
	var calls: Dictionary = game.private_games.calls(game)
	for who in calls:
		if calls[who] == "abandoned":
			lines.append("%s · You withdrew your challenge." % who)
			continue
		var status := "Reserved" if calls[who] == "invited" else "Waiting for a winning public score"
		if not game.private_games.admitted(game,who): status = "Unavailable"
		lines.append("%s · %s\n%s" % [who,status,game.private_games.directions(game,who)])
	var owned: Dictionary = game.profile.get("private_prizes",{})
	var tips := {}
	for who in owned:
		var giver := Emphasis.Speech.display_name(who)
		var line := "%s · Keepsake won · %s" % [giver,owned[who]]
		lines.append(line)
		tips[line] = str(owned[who])+"\nKeepsake won in a private game with "+giver+"."
	text_page(lines,Rect2(132,131,694,373),20,Color.WHITE,false,tips)

func book_variant(key: String, name: String) -> void:
	if not game.Evenings.book(game,name): return
	if not commit():
		game.apartment().variant_bookings.erase(name)
		game.capture_snapshot()
		front.words(notice,Rect2(134,430,691,38),16,PAPER)
		return
	read_letter(key)

func variant_tables() -> void:
	if has_friendly_tables() and not has_variant_invitations():
		friendly_tables()
		return
	folio("variant_tables","PRIVATE GAMES")
	private_folio_back("BACK TO POST",post)
	if has_friendly_tables(): front.action("FRIENDLY TABLES",Rect2(132,474,220,38),friendly_tables)
	var invites: Array[String] = []
	var home := game.apartment()
	for name in game.Evenings.INVITES:
		if not home.mail.has("variant_" + name): continue
		var spec: Array = game.Evenings.INVITES[name]
		if not home.read.has("variant_"+name):
			invites.append("%s · Unopened letter in Post" % spec[2])
			continue
		if home.get("declined_variants",{}).has(name):
			invites.append("%s · Invitation declined" % spec[2])
			continue
		var host: String = game.visitors.npc(game.Evenings.host_id(game,name)).name
		var level: int = game.Evenings.venue_level(game,name)
		var won: bool = home.get("variant_wins",{}).has(name)
		var address := "%s · %s" % [game.venue_at(level).name,game.Week.hours(game.venue_at(level).id)] if level > 0 else "The host has yet to post an address."
		var status := "Prize claimed"
		if not won:
			status = "Accepted" if game.Evenings.booked(game,name) else "Awaiting your reply"
			var barrier: String = game.Evenings.unavailable(game,name,true)
			if not barrier.is_empty(): status += " · "+barrier
		invites.append("%s · %s · %s\n%s" % [spec[2],host,status,address])
	text_page(invites,Rect2(132,131,694,330))

func appointments() -> void:
	folio("appointments", "PRIVATE APPOINTMENTS")
	private_folio_back("BACK TO POST",post)
	var lines: Array[String] = []
	for index in game.Tide.offers(game):
		var seat := game.Tide.keeper(game,index) if index < 3 else "The Tide Observatory"
		lines.append("%s\n%s" % [seat,game.Tide.appointment_address(game,index)])
	if game.Tide.book(game).egg:
		lines.append(observatory_objective())
	if lines.is_empty(): lines.append("No appointments are open tonight.")
	text_page(lines,Rect2(132,132,694,374))

func tide_route(index: int) -> Dictionary:
	var observatory := index == 3
	var site := "tide_observatory" if observatory else "service_stair"
	return {"site":site,"key":"fragment_%d" % index,"transport":Journeys.TRANSPORT[site],
		"name":"The Tide Observatory" if observatory else "The Keeper’s Stair",
		"interior":"res://assets/art/tide_clock.png" if observatory else "res://assets/art/keeper_stair.png",
		"music":"private_3","passage":[],"fate":game.Tide.book(game).get("fate","")}

func tide_map() -> void:
	map(0)

func off_duty_conversation(actor: String, site: String, art: Texture2D, back: Callable, reply := "") -> void:
	if not game.off_duty_contact(actor,site) or not game.NightRoster.busy(game,actor,site).is_empty():
		back.call()
		return
	if game.NightRoster.see(game,actor,site): game.persist_profile()
	conversation("off_duty",actor,Emphasis.Speech.display_name(actor),art)
	front.ui.set_meta("menu_back",back)
	var choices := conversation_choices(Rect2(390,285,505,169))
	var challenge = preload("res://scripts/challenge_offer.gd")
	if site == "asylum":
		challenge.add_to(choices,game,actor,play_home_challenge,false,"",true)
	elif game.private_games.can_ask(game,actor):
		var ask: Button = challenge.ask_button(game,actor)
		var surface: Control = front.ui
		var actions := surface.get_node("DialogueBox/ConversationActions")
		actions.add_child(ask)
		actions.move_child(ask,0)
		ask.pressed.connect(func():
			challenge.present(surface,game,{"line":"I can talk a moment. I can’t leave my post for cards."},Callable(),actor))
	var topic := game.personal_conversation(actor,true)
	var line := reply if not reply.is_empty() else "We have a moment before I’m needed again."
	if game.Social.refuses(game,actor):
		text_page([game.Social.refusal(game,actor)],Rect2(389,145,505,134),19,PAPER,true)
		front.action("BACK",Rect2(390,470,247,38),back).grab_focus()
		return
	elif game.Household.distant(game,actor): line = game.Household.professional_line()
	elif reply.is_empty() and not topic.is_empty(): line = topic[1]
	var lines := [line]
	if reply.is_empty():
		var greeting := game.contact_greeting(actor,site,line)
		if greeting != "": lines.push_front(greeting)
	text_page(lines,Rect2(389,145,505,134),19,PAPER,true)
	if reply.is_empty() and not topic.is_empty():
		for i in topic[2].size():
			conversation_reply(choices,topic[2][i][0],func():
				var answer := game.answer_personal_conversation(actor,topic[0],i,true)
				off_duty_conversation(actor,site,art,back,answer if not answer.is_empty() else "The reply could not be saved."))
	var restart := off_duty_conversation.bind(actor,site,art,back)
	if Rumours.available(game,actor):
		Rumours.decorate(conversation_reply(choices,Rumours.CAPTION,show_rumour.bind(actor,restart,art)),game,actor)
	var recollection := game.Household.venue_date_recollection(game,actor,site)
	if not recollection.is_empty():
		conversation_reply(choices,recollection.topic,off_duty_conversation.bind(actor,site,art,back,recollection.line))
	if game.Household.can_flirt(game,actor) or game.Household.proposal_pending(game,actor) or game.Household.date_due(game,actor) or game.Household.friendship_available(game,actor,site):
		conversation_reply(choices,"A QUIET MOMENT",preload("res://scripts/household_dialogue.gd").show.bind(self,actor,restart,true,"quiet","",site))
	front.action("BACK",Rect2(390,470,247,38),back).grab_focus()

func tide_site(index: int, reply := "") -> void:
	var route := tide_route(index)
	var tide := game.Tide.book(game)
	if index == 3 and not tide.egg or index == 2 and tide.steps[2] < 4:
		tide_map()
		return
	var leave := open_travel_map.bind(route,false,tide_site.bind(index))
	canvas("home_tide_site",load(route.interior))
	front.ui.set_meta("menu_back",leave)
	front.block(Rect2(117,235,726,292),INK,GOLD)
	front.words(route.name,Rect2(137,249,684,42),26,GOLD)
	front.action("WORLD MAP",Rect2(743,23,185,38),leave)
	if index in [2,3]:
		var contacts: Array = []
		var contact_site: String = "observatory" if index == 3 else route.site
		var staff: Array = ["Keeper"] if index == 2 else [
			game.NightRoster.Weekly.duty_actor(game,"observatory","bar",game.apartment().night),
			game.NightRoster.Weekly.duty_actor(game,"observatory","server",game.apartment().night)]
		for actor: String in staff:
			if game.off_duty_contact(actor,contact_site):
				contacts.append([actor,off_duty_conversation.bind(actor,contact_site,load(route.interior),tide_site.bind(index))])
		if not contacts.is_empty():
			people_here("ON THE STAIR" if index == 2 else "AT THE OBSERVATORY",contacts,Vector2(767,74))
	if not reply.is_empty(): front.words(reply,Rect2(137,291,684,43),16,PAPER)
	var fitting: bool = index == 2 and tide.egg and tide.get("vestments",0) < 2
	if fitting:
		var step: int = tide.get("vestments",0)
		var required: int = [34,33][step]
		var dressed: bool = game.apartment().outfit == required
		var question: String = ["Can you read the accession mark inside this hem?", "Which star do the needle holes mark?"][step]
		var line: String = ["It is a loan. The owner’s line was left blank.", "No star. These are the lights below the quay."][step]
		text_page(["The keeper asks, “%s”" % question] if dressed else [game.Tide.observatory_objective(game,true)],Rect2(137,334,684,94))
		if dressed:
			front.action(line,Rect2(137,450,684,45),func():
				if game.Wardrobe.fitting(game):
					commit()
					tide_site(index))
		return
	if not game.Tide.offers(game).has(index):
		text_page(["The keeper has already paid out the prize for this table."],Rect2(137,334,684,94))
		return
	var seat := ""
	if index == 3:
		seat = "Play the six seats again" if tide.round == game.Tide.FIELD.size() else "Present the egg · " + str(game.Tide.FIELD[tide.round][0])
		if tide.round in [3,4,5]: seat += " · win by 2"
	else: seat = "Play " + game.Tide.keeper(game,index)
	var reason := ""
	if game.fatigued(): reason = game.Asylum.feed_status(game)
	elif game.state.has("victory_reward"): reason = "Open the victory chest at your saved table first."
	elif index == 3 and tide.round in [4,5] and (game.apartment().outfit != 35 or not game.Wardrobe.owned(game,35)):
		reason = observatory_objective()
	var play: Button = front.action(seat,Rect2(137,450,684,45),func():
		if index == 3 and not tide.has("promise") and tide.round % game.Tide.FIELD.size() == 0: observatory_door()
		else: begin_tide_appointment(index))
	play.disabled = not reason.is_empty()
	play.tooltip_text = reason if play.disabled else "Play heads-up Cassino. This appointment can be retried."
	if play.disabled: text_page([reason],Rect2(137,334,684,107),17)

func observatory_door() -> void:
	conversation("doorstep",game.Company.guide(game),"AT THE OBSERVATORY",load(tide_route(3).interior),true)
	text_page(game.Tide.doorstep(game), Rect2(388, 139, 510, 185))
	var index := 0
	for key in game.Tide.PROMISES:
		var answer: Array = game.Tide.PROMISES[key]
		var pick: Button = front.action(answer[0], Rect2(388, 330 + index * 47, 510, 42), begin_tide_appointment.bind(3,key))
		pick.tooltip_text = answer[1]
		index += 1
	front.action("STEP BACK FROM THE DOOR",Rect2(388,488,510,38),tide_site.bind(3)).tooltip_text = "The appointment will wait."

func begin_tide_appointment(index: int, commitment := "") -> void:
	if game.Tide.reserve(game,index,commitment): front.launch(game)
	elif not front.ui.has_node("AppointmentError"):
		front.words("The appointment couldn’t be saved. Try again.",Rect2(137,530,684,26),16,GOLD).name = "AppointmentError"

func festival_booking(address: String) -> Dictionary:
	var edition: Dictionary = game.apartment().get("festivals",{}).get(address,{})
	var id := address.get_slice("/",1)
	var year := int(address.get_slice("/",2))
	if not game.Festivals.has_booking(id,year,edition,game.apartment().night): return {}
	var night := game.Festivals.fixture_night(id,year,edition)
	return {"night":night,"title":game.Festivals.fixture_title(id,edition.get("round",0)),"saved":edition.has("live")}

func rest(confirmed := false) -> void:
	if not confirmed:
		var calls := game.Requests.expiring(game,"rest")
		var deadlines: Array[String] = game.Ninth.quest_rest_warnings(game)
		deadlines.append_array(game.CellarLife.rest_warnings(game))
		var evening := game.Household.evening_rest_warning(game)
		if not evening.is_empty(): deadlines.append(evening)
		var has_quest_deadlines := not deadlines.is_empty()
		var festival := ""
		for address: String in game.Festivals.due(game):
			var booking := festival_booking(address)
			if booking.get("night",-1) != game.apartment().night: continue
			festival = game.Festivals.catalogue()[address.get_slice("/",1)].name
			if booking.saved:
				deadlines.append("%s · %s. Your saved hand must be finished tonight." % [festival,booking.title])
			else:
				deadlines.append("%s · %s is tonight. Resting will give up your seat." % [festival,booking.title])
		if not calls.is_empty() or not deadlines.is_empty():
			folio("rest_requests","UNRESOLVED INTERACTIONS")
			var lines := ["Sleeping tonight will close these opportunities."]
			for entry in calls: lines.append(entry.subject)
			lines.append_array(deadlines)
			text_page(lines,Rect2(131,143,690,245))
			var review: Callable = journal if has_quest_deadlines else requests_page
			var review_label := "OPEN JOURNAL" if has_quest_deadlines else "REVIEW REQUESTS"
			var mixed_deadlines := not festival.is_empty() and (not calls.is_empty() or has_quest_deadlines)
			if not festival.is_empty() and not mixed_deadlines:
				review = map.bind(festival)
				review_label = "FIND YOUR FIXTURE"
			front.action(review_label,Rect2(133,421,215 if mixed_deadlines else 275,44),review).grab_focus()
			if mixed_deadlines:
				front.action("FIND YOUR FIXTURE",Rect2(354,421,240,44),map.bind(festival))
			front.action("SLEEP ANYWAY",Rect2(600,421,222,44) if mixed_deadlines else Rect2(423,421,260,44),rest.bind(true))
			return
	var reopening := game.lantern_closed()
	var previous := game.storage.active_records(game.profile).duplicate(true)
	if game.profile.has("personas"): previous.personas.runs = game.profile.personas.get("runs",{})
	var previous_table := game.state.duplicate(true)
	front.rest_save_notice("Autosaving…")
	if DisplayServer.get_name() != "headless": RenderingServer.force_draw(false)
	game.rest_at_home()
	var date := WorldHistory.date_for_night(game.apartment().night)
	notice = date + (" · A folded score slip lies under the door." if not game.Ninth.active(game) and game.apartment().clue == 1 else " · The street lamps have come on.")
	if reopening: notice = game.lantern_return_notice()
	if game.Asylum.turned(game) and game.Asylum.feed_age(game) in [7,14]: notice += " "+game.Asylum.feed_status(game)
	var saved := commit()
	if saved: game.remember_quit_checkpoint("your last rest")
	if not saved:
		game.profile = previous
		game.state = previous_table
	room()
	front.rest_save_notice("Autosaved · " + date if saved else "Rest could not be saved. Try again.",true)

func wardrobe_art(index: int) -> Texture2D:
	if index == game.Wardrobe.SCARLET_JACKET: return load("res://assets/art/scarlet_ring/jacket.png")
	var fishing_tier := Fishing.Gear.outfit_tier(index)
	if fishing_tier >= 0: return Fishing.Gear.artwork(fishing_tier,false)
	if wardrobe_sprites.has(index): return wardrobe_sprites[index]
	if index >= FestivalArt.FIRST_GARMENT:
		var sprite: AtlasTexture = FestivalArt.artwork(FestivalArt.garment_event(index),"attire")
		if sprite == null: return null
		var stamp := sprite.atlas.get_image().get_region(Rect2i(sprite.region))
		var bounds := stamp.get_used_rect()
		wardrobe_sprites[index] = FestivalArt.atlas_region(sprite.atlas,
			Rect2(sprite.region.position+Vector2(bounds.position),Vector2(bounds.size))) if bounds.has_area() else sprite
		return wardrobe_sprites[index]
	if wardrobe_sheet == null:
		var sheet: Texture2D = load(CLOTHES_PATH)
		wardrobe_sheet = sheet.get_image()
		wardrobe_sheet.convert(Image.FORMAT_RGBA8)
	var row := floori(index/6.0)
	var left := (index%6)*209
	var right := left+209
	# These two robes sit either side of the last nominal column edge.
	if index == 34: right = 1006
	if index == 35: left = 1006
	var top: int = WARDROBE_ROW_EDGES[row]
	var bottom: int = WARDROBE_ROW_EDGES[row+1]
	var sprite := wardrobe_sheet.get_region(Rect2i(left,top,right-left,bottom-top))
	var texture := cut_wardrobe_matte(sprite)
	wardrobe_sprites[index] = texture
	return texture

func cut_wardrobe_matte(sprite: Image) -> ImageTexture:
	var pixels := sprite.get_data()
	var width := sprite.get_width()
	var height := sprite.get_height()
	# Remove the original atlas's plum matte only where it connects to the
	# outside. Deep shadows inside dark fabrics can have the same colour.
	for i in range(0,pixels.size(),4):
		var distance := maxi(abs(pixels[i]-22),maxi(abs(pixels[i+1]-2),abs(pixels[i+2]-23)))
		pixels[i+3] = 255 if distance > 10 else 0
	var border := PackedInt32Array()
	for x in width:
		border.append(x)
		border.append((height-1)*width+x)
	for y in range(1,height-1):
		border.append(y*width)
		border.append(y*width+width-1)
	while not border.is_empty():
		var point := border[border.size()-1]
		border.resize(border.size()-1)
		if pixels[point*4+3] != 0: continue
		pixels[point*4+3] = 1
		var column := point%width
		if column > 0: border.append(point-1)
		if column < width-1: border.append(point+1)
		if point >= width: border.append(point-width)
		if point < width*(height-1): border.append(point+width)
	for i in range(3,pixels.size(),4):
		pixels[i] = 0 if pixels[i] == 1 else 255
	sprite.set_data(width,height,false,Image.FORMAT_RGBA8,pixels)
	return ImageTexture.create_from_image(sprite.get_region(sprite.get_used_rect()))

func wardrobe(index := -1, back := Callable(), back_caption := "", setting := ROOM) -> void:
	folio("wardrobe", "THE WARDROBE",setting,back if setting != ROOM else Callable())
	if back.is_valid(): front.ui.set_meta("menu_back",back)
	var home := game.apartment()
	var clothes: Array = game.Wardrobe.CLOTHES
	var owned_ids: Array[int] = []
	var names := []
	for i in clothes.size():
		if game.Wardrobe.owned(game,i):
			owned_ids.append(i)
			names.append(clothes[i][0])
	if index not in owned_ids:
		index = int(home.outfit) if int(home.outfit) in owned_ids else owned_ids[0]
	var selected: Array = clothes[index]
	var popup := PopupPanel.new()
	popup.theme = front.theme
	front.ui.add_child(popup)
	var list := ItemList.new()
	list.name = "WardrobeList"
	popup.add_child(list)
	var select_outfit := func(row: int):
		popup.hide()
		wardrobe(owned_ids[row],back,back_caption,setting)
	var selector: Button = front.action(selected[0],Rect2(375,131,455,40),func():
		var opener: Control = front.ui.get_node("WardrobeSelector")
		var anchor: Rect2 = opener.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,opener.size)
		var viewport: Rect2 = front.get_viewport_rect()
		var height := mini(295,ceili(list.get_theme_font("font").get_height(list.get_theme_font_size("font_size"))+8)*owned_ids.size()+16)
		popup.popup(Rect2i(Vector2i(anchor.position.x,anchor.end.y),Vector2i(anchor.size.x,minf(height,viewport.end.y-anchor.end.y-8))))
		list.grab_focus()
		list.ensure_current_is_visible())
	selector.name = "WardrobeSelector"
	selector.accessibility_name = "Choose outfit · "+str(selected[0])
	var item_ink := Emphasis.ItemNames.colour(selected[0])
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		selector.add_theme_color_override(state,item_ink)
	for row in owned_ids.size():
		var title: String = names[row]
		list.add_item(title)
		list.set_item_metadata(row,owned_ids[row])
		list.set_item_custom_fg_color(row,preload("res://scripts/item_names.gd").colour(title))
		list.set_item_tooltip(row,game.Wardrobe.use_tooltip(game,owned_ids[row]))
	list.select(owned_ids.find(index))
	list.item_activated.connect(select_outfit)
	list.item_clicked.connect(func(row: int,_point: Vector2,button: int):
		if button == MOUSE_BUTTON_LEFT: select_outfit.call(row))
	popup.popup_hide.connect(func():
		if is_instance_valid(selector) and selector.is_inside_tree(): selector.grab_focus())
	selector.tooltip_text = game.Wardrobe.use_tooltip(game,index)
	activity_tip("wardrobe",Rect2(374,481,470,65))
	var swatch := wardrobe_art(index)
	var cell := swatch.get_size()
	var specimen := Rect2(Vector2.ZERO,cell * minf(241.0/cell.x,295.0/cell.y))
	specimen.position = Vector2(242,297) - specimen.size/2
	front.block(specimen.grow(5),Color("#392c31"),GOLD)
	var outfit_effect: String = ["Street clothes","Tailored dress","Evening dress"][selected[2]] + " · " + game.Wardrobe.USE[selected[3]]
	var tip: String = selector.tooltip_text
	Loot.hover(front.picture(swatch,specimen),tip)
	Loot.hover(front.words(selected[0],Rect2(375,184,455,45),26,preload("res://scripts/item_names.gd").colour(selected[0])),tip)
	Loot.hover(front.words(outfit_effect,Rect2(375,239,455,64),20,PAPER),tip)
	front.words("Currently worn" if index == home.outfit else "Ready to wear",Rect2(375,306,455,60),18,PAPER)
	var wear: Button = front.action("Wearing" if index == home.outfit else "Wear this outfit",Rect2(375,374,450,45),func():
		var prior: int = home.outfit
		if game.Wardrobe.wear(game,index):
			if not game.Ladder.active(game): preload("res://scripts/campaign_lessons.gd").learnt(game,"wardrobe")
			if not commit(): home.outfit = prior
			wardrobe(index,back,back_caption,setting))
	wear.disabled = index == home.outfit or (game.Ladder.active(game) and game.Ladder.has_saved_fixture(game))
	wear.tooltip_text = tip
	if not game.Ladder.active(game) and game.tailor_progress() >= 11:
		var pin: Button = front.action(("Unpin" if home.get("pin",false) else "Pin to lapel") + " · Silver lapel pin",Rect2(375,433,450,42),func():
			home.pin = not home.get("pin",false)
			commit()
			wardrobe(index,back,back_caption,setting))
		pin.disabled = game.Wardrobe.garment(game)[2] < 2
		pin.tooltip_text = game.Wardrobe.pin_tooltip(game)
	if back.is_valid() and not back_caption.is_empty():
		front.action(back_caption,Rect2(132,469,221,38),back)
	elif game.Tide.book(game).egg:
		front.action("APPOINTMENTS",Rect2(132,469,221,38),appointments).tooltip_text = "Return to the Observatory correspondence."


func map(selected: Variant) -> void:
	if homecoming_pending:
		canvas("home_map_homecoming",MAP)
		var header_start: int = front.ui.get_child_count()
		map_header()
		front.words("HOMEWARD",Rect2(24,8,214,41),28,GOLD)
		front.words("Your result is filed. Return home for the evening’s news.",Rect2(455,8,249,41),15,PAPER)
		map_back_button()
		pin_map_controls(header_start,false)
		var suite := game.Asylum.partner(game)
		var apartment := address_pin("Apartment · Asylum suite" if suite else "Apartment",Vector2(490,205) if suite else Vector2(258,341),-1 if suite else 15,map_apartment,"Return home.",false,MapActivities.notices(game).get("apartment",[]))
		var chart: Survey = front.ui.get_node("StreetSurvey")
		chart.configure([apartment])
		add_restricted_map_zoom_controls(chart)
		apartment.grab_focus()
		refresh_tracked_objective()
		return
	if game.is_guest_duel():
		canvas("home_map_reserved",MAP)
		var header_start: int = front.ui.get_child_count()
		map_header()
		front.words("RESERVED TABLE",Rect2(24,8,184,42),23,GOLD)
		map_back_button()
		pin_map_controls(header_start,false)
		var chart: Survey = front.ui.get_node("StreetSurvey")
		if game.fatigued():
			text_page([game.Asylum.feed_status(game)],Rect2(138,127,670,60))
			var ward := address_pin("Ward Seven",Vector2(470,270),5,TownView.travel.bind(self,"ward"),game.Asylum.feed_status(game))
			chart.configure([ward])
			ward.grab_focus()
		else:
			var marker := reserved_table()
			chart.configure([marker])
			marker.grab_focus()
		add_restricted_map_zoom_controls(chart)
		refresh_tracked_objective()
		return
	canvas("home_map", MAP)
	var header_start: int = front.ui.get_child_count()
	map_header()
	front.words(game.Ninth.TOWN.to_upper() if game.Ninth.active(game) else "THE CITY CIRCUIT", Rect2(24,8,204,41), 26, GOLD)
	var calendar_button: Button = front.action("CALENDAR",Rect2(455,11,103,34),func(): calendar(front.ui.get_meta("map_selection",0)))
	calendar_button.tooltip_text = "Check today’s openings, weekly schedules and booked finals."
	var activities := MapActivities.notices(game)
	map_back_button()
	pin_map_controls(header_start, false)
	var first_marker: int = front.ui.get_child_count()
	var toolbar: Array = front.ui.get_children().slice(header_start,first_marker)
	front.ui.set_meta("map_selection",0)
	for level in range(1, game.LEVELS + 1):
		if not game.ticket(level).is_empty():
			draw_map_venue(level,activities.get(game.venue_at(level).id,[]))
	club.owner_ref = weakref(self)
	if game.Asylum.discovered(game):
		var notices: Array = activities.get("asylum",[]).duplicate()
		if game.Asylum.partner(game): notices.append_array(activities.get("apartment",[]))
		club.map_pin(notices)
	if game.Asylum.partner(game):
		address_pin("Old apartment",Vector2(258,341),15,old_apartment,"Visit your former address.")
	else:
		address_pin("Apartment",Vector2(258,341),15,map_apartment,"Return home.",false,activities.get("apartment",[]))
	draw_local_addresses(activities)
	for address: String in game.Festivals.due(game):
		var id := address.get_slice("/",1)
		var year := int(address.get_slice("/",2))
		var event: Dictionary = game.Festivals.catalogue()[id]
		var closed: bool = not game.Festivals.open(game,id,year)
		var edition := game.Festivals.part(game,id,year)
		var festival_notices := []
		var today: int = game.apartment().night
		var can_play: bool = game.Festivals.has_booking(id,year,edition,today) or game.Festivals.can_enrol(id,year,edition,today)
		if not closed and (can_play or not edition.has("attended") or not edition.get("midway_paid",false)):
			festival_notices.append({"colour":IndicatorColours.REPEATABLE,"symbol":"!","detail":"Festival programme and Cassino competition" if can_play else event.game})
		var open_date: int = game.Festivals.first_night(id,year)
		var marker := address_pin(event.name,Vector2(event.map[0],event.map[1]),12,
			preload("res://scripts/festival_view.gd").travel.bind(self,id,year),event.address+"\n"+game.Festivals.dates(id,year),closed,festival_notices,
			WorldHistory.weekday_date(open_date) if closed else "")
		var index := FESTIVAL_SPRITE_ORDER.find(id)
		var icon := AtlasTexture.new()
		icon.atlas = load(FESTIVAL_SPRITES)
		icon.region = Rect2(index % 3 * 418, floori(index / 3.0) * 418,418,418)
		icon.filter_clip = true
		marker.get_child(0).texture = icon
		marker.set_meta("festival_address",address)
		marker.set_meta("map_label_priority",1)
	var chart: Survey = front.ui.get_node("StreetSurvey")
	chart.configure(front.ui.get_children().slice(first_marker))
	var footer_start: int = front.ui.get_child_count()
	front.action("Map key",Rect2(20,554,97,34),func():
		circuit_primer(7 if game.Ninth.active(game) else 6,front.ui.get_meta("map_selection",0))).tooltip_text = "Read the quest diamonds and map controls."
	front.action("Places",Rect2(126,554,87,34),open_map_places).tooltip_text = "Browse places open tonight, all known places or current events."
	front.action("GUIDE",Rect2(222,554,83,34),func():
		circuit_primer(0,front.ui.get_meta("map_selection",0))).tooltip_text = "Ask about scoring, money, staff and the calendar."
	add_map_zoom_controls(chart)
	pin_map_controls(footer_start,true)
	chart.watch_footer(front.ui.get_children().slice(footer_start))
	for control: Control in toolbar: front.ui.move_child(control,-1)
	for marker in front.ui.get_children():
		if marker.has_meta("map_key") and is_same(marker.get_meta("map_key"),selected):
			marker.grab_focus()
			inspect_marker(marker)
			break
	if is_same(front.ui.get_meta("map_selection",0),0):
		if not front.get_viewport().gui_get_focus_owner(): calendar_button.grab_focus()
		var help := activity_tip("map",Rect2(312,464,625,87))
		if help:
			chart.footer_height = 85
			chart.fit()
			var strip := help.get_child(0)
			strip.tree_exiting.connect(func():
				if is_instance_valid(chart) and chart.is_inside_tree() and chart.footer_height == 85:
					chart.footer_height = 0
					chart.fit())
	refresh_tracked_objective()

func add_restricted_map_zoom_controls(chart: Survey) -> void:
	var first: int = front.ui.get_child_count()
	add_map_zoom_controls(chart,20)
	pin_map_controls(first,true)
	chart.watch_footer(front.ui.get_children().slice(first))

func add_map_zoom_controls(chart: Survey, left := 320) -> void:
	var zoom_out: Button = front.action("−",Rect2(left,554,40,34),chart.zoom_by.bind(-1))
	var reset: Button = front.action("100%",Rect2(left+46,554,74,34),chart.reset_view)
	var zoom_in: Button = front.action("+",Rect2(left+126,554,40,34),chart.zoom_by.bind(1))
	zoom_out.name = "MapZoomOut"
	reset.name = "MapResetView"
	zoom_in.name = "MapZoomIn"
	zoom_out.accessibility_name = "Zoom out"
	reset.accessibility_name = "Reset view"
	zoom_in.accessibility_name = "Zoom in"
	zoom_out.tooltip_text = "Zoom out · Scroll down or left trigger"
	reset.tooltip_text = "Reset map view · 0\nDrag the chart or use the right stick to pan."
	zoom_in.tooltip_text = "Zoom in · Scroll up or right trigger"
	var update := func():
		reset.text = "%d%%" % chart.zoom_level()
		reset.accessibility_description = "Map zoom %d percent" % chart.zoom_level()
		if (zoom_out.has_focus() and not chart.can_zoom(-1)) or (zoom_in.has_focus() and not chart.can_zoom(1)):
			reset.grab_focus()
		zoom_out.disabled = not chart.can_zoom(-1)
		zoom_in.disabled = not chart.can_zoom(1)
	chart.camera_changed.connect(update)
	update.call()

func activity_tip(subject: String, area: Rect2) -> Control:
	return preload("res://scripts/campaign_lessons.gd").placed_tip(game,front.ui,subject,area)

# Chart coordinates, shared with the public venue markers.
const LANDMARKS := ["whaling","wire","light","tesla","press","ward","reading","hotel","cinema"]
const LOCAL_STREETS := {
	"whaling":Vector2(297,453), "wire":Vector2(509,337), "light":Vector2(889,189),
	"tesla":Vector2(113,437), "press":Vector2(505,405), "ward":Vector2(677,397),
	"reading":Vector2(581,405), "hotel":Vector2(909,345), "cinema":Vector2(525,473)
}

func address_pin(title: String, point: Vector2, tile: int, travel: Callable, tip: String, closed := false, notices: Array = [], next_opening := "") -> Button:
	var marker := Button.new()
	marker.size = Vector2(74,62)
	marker.position = point - marker.size * .5
	marker.accessibility_name = title
	marker.set_meta("map_address",true)
	marker.set_meta("map_description",tip)
	if not next_opening.is_empty(): marker.set_meta("map_next_opening",next_opening)
	if title == "Apartment": marker.set_meta("map_label_priority",2)
	marker.tooltip_text = title+"\n"+tip
	for state in ["normal","disabled","hover","pressed","focus","hover_pressed"]:
		marker.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	front.ui.add_child(marker)
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://assets/art/map_local_landmarks.png")
	atlas.region = Rect2(tile % 4 * 160, floori(tile / 4.0) * 152,160,152)
	atlas.filter_clip = true
	var picture := TextureRect.new()
	picture.texture = preload("res://assets/art/asylum_marker.png") if tile < 0 else atlas
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = marker.size
	picture.pivot_offset = Vector2(marker.size.x*.5,marker.size.y)
	if closed: picture.material = Week.closed_art
	marker.add_child(picture)
	connect_map_marker(marker,title,travel,closed)
	mark_map_activity(marker,notices)
	var caption := Label.new()
	caption.name = "MapCaption"
	caption.text = title
	caption.add_theme_font_size_override("font_size",15)
	caption.add_theme_constant_override("outline_size",4)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.position = Vector2(clampf((marker.size.x-caption.get_minimum_size().x)/2, -marker.position.x,960-marker.position.x-caption.get_minimum_size().x),-18)
	marker.add_child(caption)
	var highlight := func():
		var active: bool = marker.has_focus() or marker.is_hovered() or is_same(front.ui.get_meta("map_selection",0),title)
		caption.modulate = GOLD if active else PAPER
		picture.modulate = Color(1.3,1.23,1.1) if active and not closed else Color.WHITE
		picture.scale = Vector2.ONE * (1.06 if active else 1.0)
		marker.z_index = 2 if active else 0
	for event in [marker.focus_entered,marker.focus_exited,marker.mouse_entered,marker.mouse_exited]: event.connect(highlight)
	marker.set_meta("map_highlight",highlight)
	highlight.call()
	return marker

func connect_map_marker(marker: BaseButton, key: Variant, travel: Callable, closed: bool) -> void:
	marker.set_meta("map_key",key)
	marker.set_meta("map_closed",closed)
	if travel.is_valid(): marker.set_meta("map_travel",travel)
	if closed:
		var latch := TextureRect.new()
		latch.name = "ClosedMarker"
		latch.texture = IndicatorColours.artwork(IndicatorColours.LOCK)
		latch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		latch.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		latch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		latch.position = Vector2(marker.size.x-21,marker.size.y-26)
		latch.size = Vector2(21,21)
		latch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(latch)
	marker.focus_entered.connect(inspect_marker.bind(marker))
	marker.pressed.connect(func():
		inspect_marker(marker)
		var alternative: Button
		for child in front.ui.get_children():
			if not child.has_meta("map_detail") or not child is Button or child.disabled: continue
			if child.has_meta("travel_action"):
				child.grab_focus()
				return
			if child.text in ["OPEN CALENDAR","SHOW MAP","SHOW HOME","CHOOSE EARLIER VENUE"]: alternative = child
		if alternative: alternative.grab_focus())

func clear_map_details() -> void:
	var chart: Survey = front.ui.get_node("StreetSurvey")
	var previous: Control = chart.selected_marker
	chart.watch_dock(null)
	front.ui.set_meta("map_selection",0)
	chart.select_marker(null)
	if is_instance_valid(previous):
		var highlight: Callable = previous.get_meta("map_highlight",Callable())
		if highlight.is_valid(): highlight.call()
	for child in front.ui.get_children():
		if child.has_meta("map_detail"):
			front.ui.remove_child(child)
			child.queue_free()

func inspect_marker(marker: BaseButton) -> void:
	if not front.world_map_visible() or not marker.is_inside_tree(): return
	var key: Variant = marker.get_meta("map_key")
	if is_same(front.ui.get_meta("map_selection",0),key): return
	clear_map_details()
	var guide: Control = front.ui.get_node_or_null("LocationGuide")
	if guide:
		# Dismissing the guide with a controller can move focus to this pin
		# while the guide button is still emitting its pressed signal.
		front.ui.remove_child(guide)
		guide.queue_free()
	front.ui.set_meta("map_selection",key)
	var first: int = front.ui.get_child_count()
	var dock: Panel = front.block(Rect2(620,374,328,214),HUD.WALNUT)
	dock.name = "MapDock"
	dock.add_theme_stylebox_override("panel",HUD.frame(HUD.WALNUT,HUD.BRASS))
	dock.mouse_filter = Control.MOUSE_FILTER_STOP
	var title: Label = front.words(marker.accessibility_name,Rect2(694,386,209,42),20,GOLD)
	title.tooltip_text = marker.accessibility_name
	var art: Texture2D = marker.texture_normal if marker is TextureButton else marker.get_child(0).texture
	if art:
		var thumbnail: TextureRect = front.picture(art,Rect2(631,381,55,52))
		thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front.action("×",Rect2(910,381,28,27),clear_map_details).tooltip_text = "Close destination details."
	if typeof(key) == TYPE_INT:
		draw_address_details(key,marker.get_meta("activity_details",[]))
	else:
		var closed: bool = marker.get_meta("map_closed",false)
		var next_date: String = marker.get_meta("map_next_opening","")
		var status := "Open tonight" if not closed else "Unavailable tonight" if next_date.is_empty() else "Opens " + next_date
		front.words(status,Rect2(634,433,299,29),15,PAPER).name = "MapStatus"
		var details: String = marker.get_meta("map_description",marker.tooltip_text.trim_prefix(marker.accessibility_name).strip_edges().trim_prefix("·").strip_edges())
		var activities: Array = marker.get_meta("activity_details",[])
		if not activities.is_empty(): details += "\n" + "\n".join(activities)
		text_page([details],Rect2(634,463,299,74),15,PAPER)
		var travel: Button = front.menu_action("TRAVEL",Rect2(634,547,126,34),marker.get_meta("map_travel"),true)
		travel.set_meta("travel_action",true)
		travel.disabled = closed
		travel.tooltip_text = details
		if closed and not next_date.is_empty():
			front.action("OPEN CALENDAR",Rect2(766,547,170,34),calendar.bind(key)).tooltip_text = status
	for control: Control in front.ui.get_children().slice(first):
		control.set_meta("map_detail",true)
	pin_map_controls(first,true)
	var chart: Survey = front.ui.get_node("StreetSurvey")
	chart.watch_dock(dock)
	chart.select_marker(marker)
	var highlight: Callable = marker.get_meta("map_highlight",Callable())
	if highlight.is_valid(): highlight.call()
	if chart.pins.has(marker): chart.reveal(marker)

func draw_local_addresses(activities: Dictionary) -> void:
	for id: String in game.Town.sites:
		if not game.Town.discovered(game,id): continue
		var site: Dictionary = game.Town.site(game,id)
		var tip: String = site.actor+" · "+game.Town.hours(id)
		if not game.Town.open(game,id): tip += "\n"+game.Town.closure(game,id)
		if game.Town.dispensary_open(game,id): tip += "\nNight dispensary open."
		var closed: bool = not game.Town.can_visit(game,id)
		address_pin(site.name,LOCAL_STREETS[id],LANDMARKS.find(id),TownView.travel.bind(self,id),tip,closed,activities.get("town_"+id,[]),next_map_opening(site.days) if closed else "")
	for entry in [["office","Tide Office",Vector2(381,469)],["net_loft","Net Loft",Vector2(305,521)]]:
		if not Week.knows_quay_address(game,entry[0]): continue
		var closed := Week.closure(entry[0],game.apartment().night)
		var route := harbour_route(entry[1],QUAY.resource_path)
		address_pin(entry[1],entry[2],9 if entry[0] == "office" else 10,walk.bind(true,quay.bind(entry[0]),route),"Open "+Week.hours(entry[0])+". "+closed,closed != "",[],next_map_opening(Week.HOURS[entry[0]]) if closed != "" else "")
	if Week.knows_quay_address(game,"pier"):
		address_pin("Sunset Pier",Vector2(229,535),11,walk.bind(true,pier,harbour_route("Sunset Pier",PIER.resource_path)),"Fish off the old slip. Open every day.",false,activities.get("pier",[]))
	if game.SailLoft.can_visit(game):
		address_pin("Salter’s Draw Rooms",Vector2(457,541),12,start_loft,"May is waiting above the sail loft.",false,activities.get("sail_loft",[]))
	var tide := game.Tide.book(game)
	for index in [2,3]:
		if not (tide.egg if index == 3 else tide.steps[2] >= 4): continue
		var route := tide_route(index)
		address_pin(route.name,Vector2(657,233) if index == 2 else Vector2(909,413),13 if index == 2 else 14,walk.bind(true,tide_site.bind(index),route),"Visit by appointment.",false,activities.get(route.site,[]))

func old_apartment() -> void:
	var route := harbour_route("Your old apartment",game.Asylum.VACANT)
	route.passage = ["You turn into your old street. The landing lamp is still burning.","Your old landing falls quiet behind you."]
	walk(true,club.vacant,route)

func map_back_button() -> void:
	front.ui.set_meta("menu_back",close_map)
	front.action("PAUSE",Rect2(719,11,106,34),front.apartment_pause).tooltip_text = "Pause without closing the map. Keyboard P."
	front.action("BACK",Rect2(834,11,106,34),close_map).tooltip_text = "Close the world map."

func map_header() -> void:
	var header: Panel = front.block(Rect2(0,0,960,Survey.HEADER),HUD.WALNUT)
	var band := StyleBoxFlat.new()
	band.bg_color = HUD.WALNUT
	band.border_color = HUD.BRONZE
	band.border_width_bottom = 1
	header.add_theme_stylebox_override("panel",band)
	var date: Label = front.words(WorldHistory.weekday_date(game.apartment().night),Rect2(216,8,230,41),15,PAPER)
	date.name = "MapDate"
	date.tooltip_text = date.text

func next_map_opening(days: Array) -> String:
	var night: int = game.apartment().night
	for offset in range(1,8):
		if Week.weekday(night+offset) in days:
			return WorldHistory.weekday_date(night+offset)
	return ""

func pin_map_controls(first: int, bottom: bool) -> void:
	var chart: TextureRect = front.background
	for control: Control in front.ui.get_children().slice(first):
		var design_y := control.position.y
		var design_x := control.position.x
		var dock_item := bottom and design_x >= 600
		control.z_index = 2
		var pinned: WeakRef = weakref(control)
		var fit := func():
			var current := pinned.get_ref() as Control
			if not current or not current.is_inside_tree(): return
			var canvas := current.get_parent_control()
			var bounds: Rect2 = canvas.get_global_transform_with_canvas().affine_inverse() * canvas.get_viewport_rect()
			if current is Panel and not bottom:
				current.position.x = bounds.position.x
				current.size.x = bounds.size.x
			elif bottom:
				current.position.x = design_x + (bounds.end.x - 960 if dock_item else bounds.position.x)
			if not bottom and current is Button and current.text in ["PAUSE","BACK"]:
				current.position.x = bounds.end.x - current.size.x - (135 if current.text == "PAUSE" else 20)
			current.position.y = design_y + (bounds.end.y - 600 if bottom else bounds.position.y)
		fit.call()
		chart.resized.connect(fit, CONNECT_DEFERRED)
		control.tree_exiting.connect(func(): chart.resized.disconnect(fit), CONNECT_ONE_SHOT)

func open_map_places() -> void:
	var chart: Survey = front.ui.get_node("StreetSurvey")
	var selected: Variant = front.ui.get_meta("map_selection",0)
	var back := chart_return(selected)
	var camera := chart.camera_state()
	var places: Array[Dictionary] = []
	for marker: Control in chart.pins:
		if not marker.has_meta("map_key"): continue
		var opening: String = marker.get_meta("map_next_opening","")
		var closed: bool = marker.get_meta("map_closed",false)
		var status := "Open tonight" if not closed else "Unavailable tonight" if opening.is_empty() else "Opens " + opening
		places.append({"key":marker.get_meta("map_key"),"title":marker.accessibility_name,"closed":closed,"event":marker.has_meta("festival_address"),"status":status})
	places.sort_custom(func(a,b): return a.title.naturalnocasecmp_to(b.title) < 0)
	var show_location := func(key: Variant): return_to_chart(key,camera,true)
	map_places("Tonight",places,back,show_location)

func map_places(filter: String, places: Array[Dictionary], back: Callable, show_location: Callable) -> void:
	folio("places","PLACES IN CLOVERLEAF",MAP)
	front.ui.get_node("ApartmentExit").free()
	front.ui.set_meta("menu_back",back)
	front.action("BACK TO MAP",Rect2(681,70,161,35),back)
	front.words(WorldHistory.weekday_date(game.apartment().night),Rect2(122,108,700,29),17,GOLD).name = "PlacesDate"
	var tabs := ["Tonight","All known","Events"]
	for i in tabs.size():
		var tab: String = tabs[i]
		var button: Button = front.menu_action(tab,Rect2(122 + i*146,146,136,34),map_places.bind(tab,places,back,show_location),tab == filter)
		if tab == filter: button.grab_focus()
	var scroll := ScrollContainer.new()
	scroll.name = "MapPlaces"
	scroll.position = Vector2(122,191)
	scroll.size = Vector2(716,326)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	front.ui.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for place: Dictionary in places:
		if (filter == "Tonight" and place.closed) or (filter == "Events" and not place.event): continue
		var item := Button.new()
		item.text = "%s · %s" % [place.title,place.status]
		item.set_meta("map_place_key",place.key)
		item.accessibility_name = "Show %s on the map" % place.title
		item.tooltip_text = place.status
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.custom_minimum_size.y = 34
		HUD.button(item)
		item.pressed.connect(show_location.bind(place.key))
		rows.add_child(item)
	if rows.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "No festivals listed in the current Gazette." if filter == "Events" else "No destinations available tonight."
		rows.add_child(empty)

func chart_return(selected: Variant) -> Callable:
	var chart: Survey = front.ui.get_node_or_null("StreetSurvey")
	if not chart: return map.bind(selected)
	var camera := chart.camera_state()
	var focus: Control = front.get_viewport().gui_get_focus_owner()
	var button_text: String = focus.text if focus is Button and focus != null else ""
	return func():
		return_to_chart(selected,camera)
		if not button_text.is_empty():
			for button in front.ui.get_children():
				if button is Button and button.text == button_text and not button.disabled:
					button.grab_focus()
					break

func return_to_chart(selected: Variant, camera: Dictionary, reveal := false) -> void:
	map(selected)
	var chart: Survey = front.ui.get_node("StreetSurvey")
	chart.restore_camera(camera)
	if reveal and is_instance_valid(chart.selected_marker):
		chart.reveal(chart.selected_marker)

func circuit_primer(topic := 0, selected: Variant = 0, back := Callable()) -> void:
	if not back.is_valid(): back = chart_return(selected)
	var who := game.Company.guide(game)
	conversation("circuit_primer",who,"Before you sit down",MAP)
	front.ui.set_meta("menu_back",back)
	var replies := [
		"Two figures to watch in a public qualifier. Cassino points decide who comes first. Your captures also build a campaign score. Finish outright first and reach the score target to face the champion. " + str(game.Variety.PLAYBOOK[game.state.color][1]),
		"Keep two accounts. Credits pay the door and the drinks bill. The Cassino points you bring home from a win buy permanent changes to your cards. Choosing one offer gives up the other.",
		"A barman can start a statement. Ask the server about the same incident to get both names on it. I file the lead under Threads in your journal. If all you need is a look at a rival’s hand, wait for your drink to arrive before you offer the server a tip.",
		"Check the calendar if a door is shut. Resting at home takes us to the next day. If money’s short, a win on a cleared table still brings a chest and a quarter of the usual victory credits. Once your name’s on a door register you can go back for free.",
		"Read the paper before the next venue opens. I can keep the issues you’ve read in the journal. The delivery boy takes the old one away when he brings the next.",
		"Come here, I’ll show you on the map. That’s the Tide Office on Old Oil Quay. The net menders work along the same wall, at the Net Loft. Follow the planks to the end and you’re at Sunset Pier. There’s a rod you can borrow. Even on Sundays."
	]
	var subjects := ["How do I play this deck?", "Which purse pays for what?", "Who can help at the table?", "What if the door is shut?", "Can I keep the papers?", "Where can I go on a night off?", "What do the map diamonds mean?"]
	if game.Ninth.active(game):
		replies[2] = "Order a drink and let the server bring it to you. If you want a look at a rival’s hand, that’s the time to offer a tip."
		subjects.insert(replies.size(),"How do I follow up a case?")
		replies.append("When someone asks you to look into something, ask who else was there. Find that person and bring it up in conversation. Open Threads in your Journal and choose the case to read what each witness told you.")
	if topic == 5 and not Week.wharf_record(game).get("addresses",false):
		Week.wharf_record(game).addresses = true
		Week.wharf_record(game).address_source = who
		if not commit():
			Week.wharf_record(game).erase("addresses")
			Week.wharf_record(game).erase("address_source")
			replies[topic] += " " + notice
	var topics: OptionButton = front.choice(subjects,Rect2(390,145,505,38),topic,func(i): circuit_primer(i,selected,back))
	topics.tooltip_text = "Choose a question for your guide."
	topics.grab_focus()
	if topic == replies.size():
		front.words("!  Available here     ?  Ready to turn in",Rect2(390,198,505,28),18,PAPER)
		var y := 234
		for tint: Color in [IndicatorColours.CAMPAIGN,IndicatorColours.OPTIONAL,IndicatorColours.REPEATABLE,IndicatorColours.CRITICAL,IndicatorColours.ROMANCE]:
			var icon := IndicatorColours.badge("!",tint)
			front.ui.add_child(icon)
			icon.position = Vector2(391,y)
			if tint not in [IndicatorColours.CRITICAL,IndicatorColours.ROMANCE]:
				var turn_in := IndicatorColours.badge("?",tint)
				front.ui.add_child(turn_in)
				turn_in.position = Vector2(419,y)
			front.words(IndicatorColours.CAPTIONS[tint],Rect2(460,y,435,25),17,PAPER)
			y += 32
		text_page(["The dashed line follows your tracked lead. A latch marks a closed venue you can inspect. Scroll to zoom or drag the streets to pan."],Rect2(390,394,505,68),16,PAPER)
	else:
		text_page([replies[topic]],Rect2(390,200,505,206),20,Color.WHITE,true)
	front.action("BACK TO MAP",Rect2(390,469 if topic == replies.size() else 422,230,39),back).tooltip_text = "Return to the venue markers."

func draw_address_details(selected: int, activities: Array) -> void:
	var route := game.itinerary()
	if selected == 0: return
	var venue := game.venue_at(selected)
	var barrier := game.travel_barrier(selected)
	var quote := game.entrance_quote(selected)
	var balance: int = game.progress(route.color).credits
	var membership: bool = game.uses_venue_memberships()
	var short: bool = quote.due > balance
	if barrier.begins_with("Entrance levy") or (membership and short and not game.ticket(selected).is_empty()):
		var destination := game.venue_at(selected)
		var wallet := game.progress(route.color)
		if wallet.get("saving_for_door",{}).get("site","") != destination.id:
			wallet.saving_for_door = {"site":destination.id,"name":destination.name,"fee":quote.due}
			commit()
	var msg := barrier
	var apartment_key := "The Asylum" if game.Asylum.partner(game) else "Apartment"
	if msg.is_empty():
		var edition: Dictionary = game.ticket(selected)
		if selected == game.frontier() and not route.get("filed_final", false):
			if membership and quote.admitted:
				msg = "Membership is covered. Take your seat when you’re ready."
			elif membership:
				msg = "Visit freely. To play, pay %d credits once when you take your seat. You have %d." % [quote.due,balance]
				if short: msg += " Earn %d more to play." % (quote.due-balance)
			elif quote.admitted:
				msg = "Your name is on the door register. Entry is free."
			elif quote.sponsor != "":
				msg = "%s put you on the guest list. The %d-credit levy is waived." % [quote.sponsor,quote.levy]
			else:
				msg = "One-time entrance levy: %d credits. You have %d. Every return visit is free." % [quote.due,balance]
		else:
			msg = "Friendly tables when patrons are present. %s ranked replays pay 25%% victory credits and a chest." % game.color(edition.color).name
			if not game.levy_status().is_empty():
				msg = game.levy_status() + (" · Win here for replay credits." if edition.color == route.color else " · This replay pays a different deck.")
	var lead := game.replay_lead(selected) if not barrier.begins_with("Clear ") else ""
	var started: bool = route.get("venue_seated",false) or not str(route.get("last","")).is_empty()
	var continuing: bool = route.get("result","") == "lost" or route.get("return_after_loss",false) or (started and game.match_in_progress())
	if barrier.is_empty() and selected == route.level and route.get("result","") == "" and route.get("title_notice",false):
		msg = "Qualifier won. Your title seat against %s is reserved." % game.boss_at(selected).name
	elif barrier.is_empty() and selected == route.level and game.Ninth.pending(game):
		msg = "The title is won. Return to finish the chapter before travelling onward."
	elif continuing and barrier.is_empty() and game.story_available() and selected == game.frontier() and selected == route.level:
		msg = game.public_objective(false)
		if route.get("left_match",false): msg = "Match forfeited. " + msg
	elif selected == 4 and selected == game.frontier() and not quote.admitted and lead.is_empty():
		lead = "House card · Royal Cassino tonight. The host will offer a rules recap before play."
	if barrier.is_empty() and game.venue_at(selected).id == "carriage" and not game.NightMail.book(game).has("route") and not game.NightMail.book(game).has("request_closed"):
		lead = "At the bar · Mae Orr is laying out the disputed sweep from the late edition."
	if lead == "" and barrier.is_empty():
		lead = "Venue title · %s · Royal Cassino" % game.boss_at(selected).name
	var site: String = game.venue_at(selected).id
	var next_opening := next_map_opening(Week.HOURS[site]) if not Week.open(site,game.apartment().night) else ""
	var booking: Dictionary = route.get("final_booking",{})
	if booking.get("level",0) == selected and booking.get("night",0) > game.apartment().night:
		next_opening = WorldHistory.weekday_date(booking.night)
		msg = "Your booked seat is held for that evening and later open nights."
	var status := "Open tonight" if barrier.is_empty() else "Opens " + next_opening if not next_opening.is_empty() else "See entry requirements"
	front.words(status,Rect2(634,433,299,24),15,PAPER).name = "MapStatus"
	var details: Array[String] = []
	if membership and quote.due > 0:
		var fee := "%d credits · First seat" % quote.due
		if short and barrier.is_empty(): fee += "\nEarn %d more to play." % (quote.due-balance)
		details.append(fee)
	elif membership and quote.admitted:
		details.append("Membership covered")
	var hours := "Hours · " + Week.hours(site)
	var dress := game.required_dress(selected)
	if dress > 0: hours += " · Dress: " + str(game.OUTFITS[dress])
	if selected == 12: hours += " · Silver lapel pin required"
	if selected == game.frontier() and not route.get("filed_final",false) and game.Ninth.active(game):
		var chapter_lead := game.Ninth.summary(game,true)
		if game.Ninth.pending(game) and selected == route.level:
			details.append("Return to finish the chapter.")
		elif route.get("result","") == "lost" and selected == route.level:
			details.append("Take your seat to retry the fixture.")
		elif site == "boiler" and not game.Ninth.record(game).choices.has(site):
			details.append("Ask Flint after the title." if game.Ninth.chapter_actor_willing(game,"Ambrose Flint") else "Check the maintenance book after the title.")
		elif not route.get("title_notice",false):
			details.append("Play the public fixture.")
		if not chapter_lead.is_empty() and chapter_lead not in details: details.append(chapter_lead)
	if not (barrier.begins_with("Closed on ") and not next_opening.is_empty()): details.append(msg)
	details.append(hours)
	if not lead.is_empty(): details.append(lead)
	details.append_array(activities)
	var board_notice: bool = venue.id == "boiler"
	text_page(["\n".join(details)],Rect2(634,460,299,57 if board_notice else 83),15,PAPER)
	if board_notice:
		var board_action: Button = front.action("Conductor’s board",Rect2(634,519,167,23),conductor_notice.bind(selected))
		board_action.add_theme_font_size_override("font_size",14)
		board_action.tooltip_text = "Read the railway notice outside the arches."
	if not barrier.is_empty():
		var unavailable: Button = front.menu_action("TRAVEL",Rect2(634,547,111,34),func(): pass,true)
		unavailable.disabled = true
		unavailable.set_meta("travel_action",true)
		unavailable.tooltip_text = barrier
	if barrier.is_empty():
		var travel_label := "PAY %d & TRAVEL" % quote.due if not membership and quote.due > 0 else "VISIT" if membership and quote.due > 0 else "TRAVEL"
		var travel: Button = front.menu_action(travel_label, Rect2(634,547,303 if not membership and quote.due > 0 else 111,34), func():
			if game.visit_level(selected):
				depart()
			else:
				map(selected)
				if game.travel_barrier(selected).is_empty():
					front.rest_save_notice("Couldn’t save the journey. Try again.",true), true)
		travel.set_meta("travel_action",true)
		travel.tooltip_text = ("Visit %s. The %d-credit membership is paid when you take a seat." % [venue.name,quote.due]) if membership and quote.due > 0 else "Travel to " + venue.name + "."
		if membership and short:
			draw_levy_recovery()
		elif game.can_rematch_title(selected):
			front.action("REMATCH CHAMPION", Rect2(751,547,185,34),func():
				if game.visit_level(selected,true): depart()).tooltip_text = "Play the Royal title table directly. Win a chest and 25% victory credits."
	elif game.fatigued():
		front.action("SHOW MAP",Rect2(751,547,185,34),map.bind(game.Town.sites.ward.name)).tooltip_text="Find Ward Seven. " + game.Asylum.feed_status(game)
	elif not game.final_wait(selected).is_empty() or not game.public_daily_wait(selected).is_empty() or barrier.begins_with("Closed on "):
		front.action("OPEN CALENDAR",Rect2(751,547,185,34),calendar.bind(selected)).tooltip_text = barrier
	elif barrier == game.LANTERN_CLOSED:
		front.action("SHOW HOME",Rect2(751,547,185,34),map.bind(apartment_key)).tooltip_text = "Find your rooms and rest before returning."
	elif short and barrier.begins_with("Entrance levy"):
		draw_levy_recovery()
	else:
		var required := game.required_dress(selected)
		var garment := required if game.Wardrobe.garment(game)[2] < required else -1
		var clothing: String = game.Wardrobe.CLOTHES[garment][0] if garment >= 0 else "the required outfit"
		front.action("SHOW HOME",Rect2(751,547,185,34),map.bind(apartment_key)).tooltip_text = "Find your wardrobe and check %s." % clothing

func draw_levy_recovery() -> void:
	var replay := game.free_replay_for_levy()
	var recovery := "Open %s on the map. Win a ranked replay to earn credits." % game.venue_at(replay).name if replay > 0 else "Check cleared venues on this circuit for your next free ranked replay."
	var button: Button = front.action("CHOOSE EARLIER VENUE",Rect2(751,547,185,34),map.bind(replay))
	button.add_theme_font_size_override("font_size",13)
	button.tooltip_text = recovery

const IndicatorColours = preload("res://scripts/quest_indicators.gd")

func mark_map_activity(marker: BaseButton, notices: Array) -> void:
	if notices.is_empty(): return
	var details: Array[String] = []
	var symbols := {}
	for notice: Dictionary in notices:
		var tint: Color = notice.colour
		var symbol: String = notice.symbol
		var line := game.Ninth.display(game,notice.detail)
		if not symbol.is_empty() and IndicatorColours.CAPTIONS.has(tint):
			line = IndicatorColours.caption(symbol,tint) + " · " + line
			if not symbols.has(tint) or symbol == "?": symbols[tint] = symbol
		details.append(line)
	marker.set_meta("activity_details",details)
	marker.tooltip_text += "\n\nAt this address\n" + "\n".join(details)
	marker.accessibility_description = marker.tooltip_text
	if marker.get_meta("map_closed",false): return
	var colours := IndicatorColours.MAP_ORDER.filter(func(tint): return symbols.has(tint))
	if not colours.is_empty(): marker.set_meta("map_label_priority",2)
	# Keep badges in the top-right of the hit area, away from the entrance.
	for i in colours.size():
		var column := floori(i/3.0)
		var extent := 21 if colours.size() == 1 else 18
		var badge := IndicatorColours.badge(symbols[colours[i]],colours[i],extent)
		badge.name = "MapActivity" if i == 0 else "MapActivity%d" % (i+1)
		badge.position = Vector2(marker.size.x - (1+column)*extent,2 + (i%3)*extent)
		marker.add_child(badge)

func draw_map_venue(level: int, notices: Array, reservation := "") -> Button:
	var venue := game.venue_at(level)
	var marker := Button.new()
	marker.flat = true
	var label_width: float = ceilf(front.FONT.get_string_size(venue.name,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)
	marker.size = Vector2(85,63)
	marker.accessibility_name = venue.name
	marker.set_meta("map_venue", venue.id)
	marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var barrier := game.travel_barrier(level) if reservation.is_empty() else ""
	if not Week.open(venue.id,game.apartment().night): marker.set_meta("map_next_opening",next_map_opening(Week.HOURS[venue.id]))
	marker.tooltip_text = barrier
	if barrier.is_empty():
		marker.tooltip_text = "Inspect " + venue.name
	marker.tooltip_text += "\nOpen "+Week.hours(venue.id)
	var sponsor_id: String = game.DOOR_SPONSORS.get(venue.id,"")
	if not game.uses_venue_memberships() and sponsor_id != "" and not game.admission_book().has(venue.id) and game.sponsor_available(sponsor_id):
		marker.tooltip_text += "\nA friend of %s can get on the guest list here." % game.social_actor(sponsor_id)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		marker.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	front.ui.add_child(marker)
	marker.position = ADDRESSES[venue.id] - Vector2(marker.size.x*.5,marker.size.y)
	var index := SPRITE_ORDER.find(venue.id)
	var sprite := AtlasTexture.new()
	sprite.atlas = load(VENUE_SPRITES_PATH)
	sprite.region = Rect2(index % 4 * 160, floori(index / 4.0) * 152, 160, 152)
	sprite.filter_clip = true
	var icon := TextureRect.new()
	icon.texture = sprite
	if not barrier.is_empty(): icon.material = Week.closed_art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size = marker.size
	icon.pivot_offset = Vector2(42.5, 63)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(icon)
	var caption := Label.new()
	caption.name = "MapCaption"
	caption.text = venue.name
	caption.position = Vector2((marker.size.x-label_width)*.5,-22)
	caption.size = Vector2(label_width,22)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_constant_override("outline_size", 5)
	caption.add_theme_color_override("font_shadow_color",Color("#0b1017"))
	caption.add_theme_constant_override("shadow_offset_y",2)
	caption.add_theme_color_override("font_outline_color", Color("#141b21"))
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(caption)
	var route: Dictionary = game.itinerary()
	var active_campaign: bool = reservation.is_empty() and game.Ninth.active(game) and not route.get("filed_final",false)
	var campaign_turn_in: bool = active_campaign and level == route.level and barrier.is_empty() and game.Ninth.pending(game)
	var can_take_seat: bool = game.membership_due(venue.id) <= game.progress(route.color).credits
	var next_fixture: bool = active_campaign and level == game.frontier() and barrier.is_empty() and can_take_seat and (level > int(route.level) or str(route.get("result","")) in ["","lost"])
	if campaign_turn_in:
		notices = notices.duplicate()
		var chapter: Dictionary = game.Ninth.SCENES.get(venue.id,{})
		notices.push_front({"symbol":"?","colour":IndicatorColours.CAMPAIGN,"detail":"Campaign follow-up · " + str(chapter.get("title","The final offer")) + "."})
	elif next_fixture:
		notices = notices.duplicate()
		notices.push_front({"symbol":"!","colour":IndicatorColours.CAMPAIGN,"detail":"Campaign fixture · Take your seat when you are ready."})
	var highlight := func():
		var active: bool = is_same(front.ui.get_meta("map_selection",0),level) or marker.has_focus() or marker.is_hovered()
		icon.modulate = Color(1.35,1.27,1.1) if active and barrier.is_empty() else Color.WHITE
		icon.scale = Vector2.ONE * (1.08 if active else 1.0)
		caption.modulate = Color("#b0b0b0") if not barrier.is_empty() else GOLD if active else PAPER
	for signal_ in [marker.mouse_entered, marker.mouse_exited, marker.focus_entered, marker.focus_exited]:
		signal_.connect(highlight)
	marker.set_meta("map_highlight",highlight)
	if reservation.is_empty():
		connect_map_marker(marker,level,Callable(),not barrier.is_empty())
		mark_map_activity(marker,notices)
	else:
		marker.tooltip_text = venue.name+"\n"+reservation
		connect_map_marker(marker,venue.name,depart,false)
	highlight.call()
	return marker

func radio() -> void:
	folio("radio", "THE WIRELESS")
	var h := game.apartment()
	var powered: bool = h.get("radio_on", true)
	front.action("SWITCH OFF" if powered else "SWITCH ON", Rect2(360, 471, 240, 39), toggle_radio).tooltip_text = "Control the apartment wireless."
	if not powered:
		front.words("The wireless is off.", Rect2(169, 213, 620, 147), 23, PAPER, true)
		return
	front.words(STATIONS[h.station], Rect2(153, 142, 638, 49), 28, GOLD, true)
	var shell_trace: bool = not game.Ladder.active(game) and h.station == 1 and game.Tide.book(game).steps[1] in [1,2]
	if shell_trace:
		front.action("HEAR THE BAND’S FOUR NOTES",Rect2(155,365,310,35),listen_for_shell).tooltip_text = "Compare the band’s phrase with the call letters on your Blue Note scorecard."
	if h.station == 1 and game.Ninth.active(game):
		var plot: Dictionary = game.Ninth.record(game)
		if plot.has("receiver_due") and h.night >= plot.receiver_due and not plot.has("receiver_returned") and not plot.has("receiver_withdrawn"):
			front.action("FERRY MATCH RESULT",Rect2(498,365,307,35) if shell_trace else Rect2(314,365,332,35),func():
				var previous: Dictionary = game.profile.duplicate(true)
				plot.receiver_heard = true
				if not commit():
					game.profile = previous
					game.capture_snapshot()
					radio()
					front.words(notice,Rect2(165,102,630,35),16,GOLD,true)
					return
				folio("radio","CIRCUIT WIRE")
				front.words("“Opening deal at the Ferry Club. Ferry eight, Rail three. The Rail captain has asked for a fresh pencil.”",Rect2(165,210,632,150),23,PAPER,true)
				front.action("BACK TO WIRELESS",Rect2(320,410,320,45),radio).grab_focus())
	if h.station == 0 and game.Overseas.dedication_due(game):
		game.Overseas.book(game).broadcast = true
		radio_coda = true
		commit()
		tune()
	if radio_coda:
		front.words(game.Overseas.DEDICATION,Rect2(169,213,620,147),23,PAPER,true)
		radio_controls()
		return
	var stories: Array = []
	var evening := game.Evening.book(game)
	match int(h.station):
		0: stories = ["Quayside requests: this next side is for the crew of the last ferry home.", "Send your next request on the back of a ferry ticket."]
		1:
			if game.Following.enabled(game):
				var season: int = game.Harbour.phase(game)
				if season >= 0: stories.append(game.Harbour.SEASON[season])
				stories.append_array(game.Overseas.latest_cables(game))
				var fame := game.tailor_progress()
				if fame >= 9: stories.append("The picture house is chalking %s's finishes on slides between reels. Last night's audience stayed for the score." % game.persona_name())
				elif fame >= 5: stories.append("Extra trams after the fixture tonight. Conductors say half the upstairs deck is going to see %s." % game.persona_name())
				elif fame >= 1: stories.append("A request for %s from the women at the steam laundry. They've sent their own scorecard in with it." % game.persona_name())
			if game.Town.record(game,"wire").get("stage",0)==3:
				stories.append("Circuit Wire correction. "+(game.persona_name()+" at the microphone." if game.Town.record(game,"wire").choice==0 else "Here is the official scorer.")+" A king stayed on the cloth. Credit the capture and strike the sweep.")
			if game.Asylum.bill_copy(game)!="": stories.append("Outside broadcast · The Asylum. "+game.Asylum.bill_copy(game))
			if h.has("upset_wire") and h.night <= int(h.upset_wire.night)+1: stories.append(h.upset_wire.line)
			if evening.has("fixture_night"):
				if evening.has("final"):
					stories.append(("From the record book. " if h.night > evening.final.night else "") + game.Evening.RESULT)
				else: stories.append(game.Evening.PREVIEW)
			stories.append("At the Cassino desk, %s has cleared %d of twelve tables on the %s circuit." % [game.persona_name(), game.progress(game.state.color).cleared, game.color(game.state.color).name])
			if game.lantern_closed():
				stories.push_front("From the sports desk. The Paper Lantern has suspended play. Pearl Finch says the cards are under seal. Entry tickets will be honoured when the room reopens.")
			elif game.sealed_lantern_deck() != "":
				stories.push_front("Paper Lantern regulars may return to their seats. The scorer will resume from the last recorded capture.")
			elif h.has("public_score"):
				stories.append("Latest public result. " + str(h.public_score))
			var column := GazetteDeal.broadcast(game)
			if column != "": stories.push_front(column)
			var railway := game.NightMail.press_copy(game)
			if railway!="": stories.append(railway)
			var fate: String = game.Tide.book(game).fate
			if fate == "Daybreak":
				stories.append("The tide has turned. At the harbour men are taking the boards off the windows. Our engineer has gone home to wake his children.")
			elif fate == "Drowned":
				stories.append("This is Circuit Wire. If anyone on the high ground can hear our carrier, please leave a light on. The stairs to the studio are under water.")
			var tournament: Dictionary = game.profile.get("tournament_record", {})
			if not tournament.is_empty():
				if tournament.has("latest"):
					stories.append(tournament.latest)
				stories.append("Tournament ledger: %d wins. Personal high score, %d." % [tournament.wins, tournament.best])
			if game.Ninth.active(game):
				stories.append("A note for listeners who asked about Royal rules. The league hall will lay out yesterday’s title hand after the six o’clock news. Bring your own pack if you want to follow along.")
			else:
				if h.clue > 0:
					stories.append("A second score sheet is said to be circulating on the docks. The house clerk declined to comment." if h.clue < 3 else "The carbon copy turned up at the Cellar. The clerk has asked for tomorrow's edition.")
				match game.dock_tally_stage():
					0, 1: stories.append("Harbour notice. Anyone missing a coat after Friday’s flood supper may collect it from the porter. One still has a week’s wages in the lining.")
					2: stories.append("The relief office has withdrawn its published accounts. Holders of the first edition are asked to bring it in by hand.")
					3: stories.append("The relief kitchen will take statements until noon. Please give the clerk your own address and check the carbon before you leave." if game.inquiry().has("12") else "The tide gauge at the Palace reads low water. Across the quay, Mrs Darrow has taken her children upstairs. We have a man there with a measuring stick.")
			for id in game.circuit_file().get("witness_statements", {}):
				var file: Dictionary = game.statements.record(game, id)
				var report: String = Gazette.witness_bulletin(id, file.get("ending", ""))
				if report != "": stories.append(report)
			stories.append("Back to the wire after the next record.")
		2: stories = ["For listeners still awake, the midnight programme continues.", "Shipping weather. Rain through the small hours; porters are covering the morning mail." if game.Evening.raining(game) else "Shipping weather. Clear off the breakwater. No delay to the morning mail."]
	if h.station == 1 and evening.has("wire_deadline") and evening.has("final") and evening.final.night == h.night:
		stories.erase(game.Evening.RESULT)
		stories.push_front(game.Evening.RESULT)
	var caption: Label = front.words(stories[bulletin_index(stories.size())], Rect2(169, 213, 620, 147), 23, PAPER, true)
	if h.station == 1 and evening.has("fixture_night") and not evening.has("final"):
		caption.text = game.Evening.PREVIEW
		if not evening.has("wire_deadline"):
			evening.wire_deadline = Time.get_unix_time_from_system()+7.7
			commit()
			watch_wire()
		front.soundtrack.volume_db = front.settings.music_db()-8
		radio_controls()
		return
	var cycle := Timer.new()
	cycle.wait_time = 0.5
	front.ui.add_child(cycle)
	cycle.timeout.connect(func():
		caption.text = stories[bulletin_index(stories.size())])
	cycle.start()
	var hold: Button = front.action("HOLD BULLETIN",Rect2(141,473,210,35),hold_bulletin.bind(cycle,caption,stories))
	hold.name = "HoldBulletin"
	hold.tooltip_text = "Keep this bulletin on screen while the record plays."
	radio_controls()

func listen_for_shell() -> void:
	var stage: int = game.Tide.book(game).steps[1]
	if not game.apartment().get("radio_on",true) or game.apartment().station != 1 or stage not in [1,2]: return
	if stage == 1:
		var previous: Dictionary = game.profile.duplicate(true)
		game.Tide.observe(game,"radio")
		if not commit():
			game.profile = previous
			game.capture_snapshot()
			radio()
			front.words(notice,Rect2(165,103,630,35),16,GOLD,true)
			return
	folio("radio","CIRCUIT WIRE")
	front.words(game.Tide.trace_text(game,1),Rect2(169,210,620,150),23,PAPER,true)
	front.action("BACK TO THE WIRELESS",Rect2(309,471,342,39),radio).grab_focus()

func hold_bulletin(cycle: Timer, caption: Label, stories: Array) -> void:
	var hold: Button = front.ui.get_node("HoldBulletin")
	if cycle.is_stopped():
		broadcast_start = Time.get_ticks_msec() - maxi(0,stories.find(caption.text)) * 8000
		cycle.start()
		hold.text = "HOLD BULLETIN"
	else:
		cycle.stop()
		hold.text = "RESUME TEXT"

func radio_controls() -> void:
	if game.apartment().station == 0 and game.Overseas.book(game).has("broadcast") and not radio_coda:
		front.action("REPLAY DEDICATION",Rect2(334,365,291,34),func():
			radio_coda = true
			radio()).tooltip_text = "Hear the New Orleans ending again."
	front.action("PREVIOUS STATION", Rect2(171, 405, 268, 50), change_station.bind(-1))
	front.action("NEXT STATION", Rect2(522, 405, 268, 50), change_station.bind(1))

func change_station(delta: int) -> void:
	var h := game.apartment()
	h.station = posmod(h.station + delta, STATIONS.size())
	commit()
	radio()


func bulletin_index(count: int) -> int:
	return floori((Time.get_ticks_msec() - broadcast_start) / 8000.0) % count

func toggle_radio() -> void:
	var h := game.apartment()
	radio_coda = false
	h.radio_on = not h.get("radio_on", true)
	broadcast_start = Time.get_ticks_msec()
	commit()
	radio()

func home_invitees() -> Array:
	var resident := game.Household.resident(game)
	return game.Company.book(game).friends.keys().filter(func(actor):
		var who := game.social_actor(actor)
		return who != resident and game.Company.can_visit_home(game,actor) and game.NightRoster.can_invite_home(game,who))

func home_guest() -> String:
	var guest: String = game.Company.book(game).guest
	if guest.is_empty() or not game.Company.can_visit_home(game,guest): return ""
	var who := game.social_actor(guest)
	if who == game.Household.resident(game) or not game.at_night_post(who,"apartment"): return ""
	return guest

func invite_friends() -> void:
	folio("invite_friends","INVITE A FRIEND")
	var guests := home_invitees()
	for i in guests.size():
		var actor: String = guests[i]
		var who := game.social_actor(actor)
		var button: Button = front.action("Invite over · "+who,Rect2(128,131+i*55,701,43),invite_friend.bind(actor))
		button.tooltip_text = "Invite "+who+" over this evening."
		if i == 0: button.grab_focus()

func invite_friend(actor: String) -> void:
	var company := game.Company.book(game)
	if home_guest() != "" or actor not in home_invitees():
		room()
		return
	var previous: String = company.guest
	company.guest = actor
	game.apartment().get("door_knocks",{}).get("actors",{}).erase(actor)
	if not commit():
		company.guest = previous
		notice = "The invitation couldn’t be saved. Try again."
	room()

func visiting_guide() -> String:
	var actor := game.Company.guide_actor(game)
	if actor.is_empty() or not game.Company.can_visit_home(game,actor): return ""
	if actor == home_guest(): return actor
	var who := game.social_actor(actor)
	var call: Dictionary = game.apartment().get("guide_call",{})
	if call.get("actor","") != actor or call.get("night",-1) != game.apartment().night: return ""
	if who == game.Household.resident(game): return ""
	return actor if game.NightRoster.location(game.NightRoster.bookings(game),who,"apartment") == "apartment" else ""

func request_guide_visit(letter: String) -> void:
	var home := game.apartment()
	var previous: Dictionary = home.get("guide_call",{})
	if Talks.schedule_visit(game):
		if not commit(): home.guide_call = previous
	read_letter(letter)

func announce_visitors(guest: String, guide: String) -> void:
	var home := game.apartment()
	var heard: Dictionary = home.get("door_knocks",{})
	if heard.get("night",-1) != home.night: heard = {"night":home.night,"actors":{}}
	var fresh := false
	var sightings_changed := false
	for actor: String in [guest,guide]:
		if actor.is_empty(): continue
		if game.NightRoster.see(game,game.social_actor(actor),"apartment"): sightings_changed = true
		if heard.actors.has(actor): continue
		heard.actors[actor] = true
		fresh = true
	if not fresh:
		if sightings_changed: commit()
		return
	home.door_knocks = heard
	commit()
	play_outside(DOOR_KNOCK,-4)
	var area := Rect2(735,232,160,29) if game.Asylum.partner(game) else Rect2(800,390,145,29)
	var backdrop: Panel = front.block(area,INK)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cue: Label = front.words("*knock knock*",area,17,PAPER,true)
	cue.name = "DoorKnockSubtitle"
	cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var animation := cue.create_tween().set_parallel()
	animation.tween_property(cue,"modulate:a",0.0,.35).set_delay(2.1)
	animation.tween_property(backdrop,"modulate:a",0.0,.35).set_delay(2.1)
	animation.chain().tween_callback(backdrop.queue_free)
	animation.chain().tween_callback(cue.queue_free)

func guide_visit() -> void:
	var actor := visiting_guide()
	if actor.is_empty():
		room()
		return
	var who := game.social_actor(actor)
	conversation("guide",who,who)
	text_page([game.public_objective()],Rect2(391,145,504,156),19,PAPER)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(391,313)
	scroll.size = Vector2(504,153)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	front.ui.add_child(scroll)
	var topics := VBoxContainer.new()
	topics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topics.add_theme_constant_override("separation",7)
	scroll.add_child(topics)
	preload("res://scripts/challenge_offer.gd").add_to(topics,game,who,play_home_challenge,true)
	for id in Talks.EVENTS:
		if not Talks.unlocked(game,id) or game.circuit_file().get("guide_talks",{}).get(id,[]).size() >= 3: continue
		var topic: Button = front.action(Talks.EVENTS[id].title,Rect2(),guide_conversation.bind(id))
		topic.reparent(topics,false)
		topic.custom_minimum_size.y = 39
	front.action("SEE THEM TO THE DOOR",Rect2(621,479,274,40),dismiss_visitor.bind(actor))

func dismiss_visitor(actor: String) -> void:
	var home := game.apartment()
	var company := game.Company.book(game)
	if company.guest == actor: company.guest = ""
	if home.get("guide_call",{}).get("actor","") == actor and home.guide_call.night == home.night:
		home.erase("guide_call")
	commit()
	room()

func guide_conversation(id: String) -> void:
	if visiting_guide().is_empty() or not Talks.unlocked(game,id): return
	var event: Dictionary = Talks.EVENTS[id]
	var history: Array = game.circuit_file().get("guide_talks",{}).get(id,[])
	var step := history.size()
	conversation("guide_conversation",game.Company.guide(game),event.title,ROOM,step < 3)
	var transcript := [game.Company.guide(game) + " · " + Talks.opening(game,id)]
	for i in step:
		transcript.append("You · " + Talks.line(id,i,history[i],false))
		transcript.append(Talks.line(id,i,history[i],true))
	if step == 3:
		var recipient: String = Talks.EXHIBITS[id][1] if history[2] == 2 else event.actors[history[2]]
		transcript.append(game.statements.lead_line(game,recipient,true))
	if step > 0 and step < 3:
		text_page([transcript[-2],transcript[-1]],Rect2(390,145,506,210))
	else:
		text_page(transcript,Rect2(390,145,506,step * 30 + 196))
	if step == 3:
		front.action("BACK TO CONVERSATION",Rect2(390,455,506,40),guide_visit)
		return
	var choices := Talks.questions(game,id,step)
	for i in choices.size():
		var button = front.action(choices[i],Rect2(390,352+i*56,506,52),func():
			if Talks.answer(game,id,step,i): guide_conversation(id)
			else: front.words("The answer could not be saved.",Rect2(140,505,640,30),17,GOLD))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if i == 2: preload("res://scripts/statement_panel.gd").style_reply(button,"Forbidden knowledge")
		button.size = Vector2(506,52)

func friend_visit(actor: String, topic := "") -> void:
	var company := game.Company.book(game)
	if home_guest() != actor or not company.friends.has(actor):
		room()
		return
	var friend: Array = game.Company.FRIENDS[actor]
	var who := game.social_actor(actor)
	conversation("company",who,who)
	var returning: bool = company.evenings.has(actor)
	var line: String = game.Company.RETURN_VISITS[actor][0] if returning else friend[0]
	if topic == "walk":
		line = "Give me a minute to fetch my coat. I’ll sit at the rail." if game.Evening.travelling_with_nell(game) else "Another evening, then. See you at home."
	elif topic == "stay":
		line = game.Company.NEXT_EVENING[actor] if company.evenings.has(actor) else friend[2]
		company.evenings[actor] = true
	elif topic == "clue":
		var record := game.statements.record(game,actor)
		if record.get("commission") == "delivered":
			line = "%s signed for it. %s" % [game.statements.destination(actor),game.statements.receipt_terms(game,actor)]
		elif record.get("commission") == "carrying":
			line = game.statements.directions(game,actor)
		elif game.statements.available(game,actor) and not record.has("ending"):
			var scene := game.statements.next_scene(game,actor)
			line = str(scene.lead) if scene.has("wait") else "There's something in my statement about %s. Find my name under Threads in your journal." % game.statements.cases[actor].exhibit
		elif game.statements.can_refer(game,actor):
			line = "Since you signed my statement I've had a word with %s. Open my statement under Threads in your journal before you go." % game.statements.destination(actor)
		else:
			line = game.apartment_lead()
			if line.is_empty(): line = game.case_lead()
	if topic == "":
		var recall := game.settlement_recollection(actor)
		if recall != "": line = recall
	var dialogue := [line]
	var supper := game.Company.supper_visit(game,actor,topic)
	if supper!="":
		if topic=="stay" or game.settlement_recollection(actor)=="": dialogue=[supper]
		else: dialogue.append(supper)
	for site in company.get("door_promises",{}):
		if not game.uses_venue_memberships() and game.DOOR_SPONSORS[site] == actor and not game.admission_book().has(site) and game.sponsor_available(actor) and topic == "":
			dialogue.append(game.GUEST_LIST_LINES[site][0])
	text_page(dialogue,Rect2(390,144,508,218),20,PAPER,topic in ["","walk"])
	var activity: String = game.Company.RETURN_VISITS[actor][1] if company.evenings.has(actor) else friend[1]
	if actor in ["mara","nell"] and game.Asylum.turned(game):
		activity = "Sit together at supper"
	var replies := conversation_choices(Rect2(390,369,508,101))
	conversation_reply(replies,activity,friend_visit.bind(actor,"stay"))
	conversation_reply(replies,"Ask about the case",friend_visit.bind(actor,"clue"))
	preload("res://scripts/challenge_offer.gd").add_to(replies,game,who,play_home_challenge,true)
	if topic in ["","stay"] and (game.Household.can_flirt(game,who) or game.Household.proposal_pending(game,who) or game.Household.date_due(game,who)):
		conversation_reply(replies,"A QUIET MOMENT",preload("res://scripts/household_dialogue.gd").show.bind(self,who,friend_visit.bind(actor),true)).tooltip_text="Take a moment for the two of you."
	if actor == "nell":
		var joined := game.Evening.travelling_with_nell(game)
		front.action("Walk alone" if joined else "Come to the Boiler Room?",Rect2(390,477,256,40),func():
			game.Evening.book(game).escort_night = 0 if joined else game.apartment().night
			friend_visit(actor,"walk")).tooltip_text = "Choose company for the Boiler Room this evening."
	front.action("See them to the door",Rect2(655,477,243,40),dismiss_visitor.bind(actor))
	commit()

func start_loft() -> void:
	if game.SailLoft.enter(game):
		if commit(): walk(true,loft_scene,game.SailLoft.ROUTE)
		else: game.SailLoft.book(game).erase("stage")

func loft_scene(departing := false) -> void:
	if not game.SailLoft.active(game): return
	var record: Dictionary = game.SailLoft.book(game)
	conversation("sail_loft","May Salter","MAY SALTER · THE DRAW ROOMS",LOFT,departing or record.stage == "chairs")
	if departing and record.stage != "farewell":
		text_page(["May gets up to fetch the string. ‘If you need to go, just help me stack them. The carrier will take the lot in the morning.’"],Rect2(388,151,510,152))
		front.action("STACK THE CHAIRS AND FINISH",Rect2(388,338,510,42),loft_stack).tooltip_text = "Leave the chairs for collection and receive May’s payment."
		front.action("STAY A LITTLE LONGER",Rect2(388,387,510,42),loft_scene).tooltip_text = "Continue this evening’s visit."
		return
	if record.stage == "door":
		front.action("WRAP UP",Rect2(32,24,165,36),loft_scene.bind(true)).tooltip_text = "Speak to May about leaving early."
	match record.stage:
		"door":
			var line: String = game.SailLoft.OPENING
			if record.get("topic") == "draw": line = game.SailLoft.DRAW
			if record.get("topic") == "history": line = game.SailLoft.HISTORY
			text_page([line],Rect2(388,151,510,174))
			front.action("Is anybody coming to play?",Rect2(388,335,510,40),loft_topic.bind("draw")).tooltip_text = "Ask May about her poker game."
			front.action("Who sat in these chairs?",Rect2(388,383,510,40),loft_topic.bind("history")).tooltip_text = "Ask how the room used to sound."
			front.action("Let me help you close up.",Rect2(388,431,510,40),loft_topic.bind("chairs")).tooltip_text = "Help May decide what to do with the furniture."
			rumour_choice("May Salter",loft_scene,LOFT,Rect2(388,479,510,37))
		"chairs":
			text_page([game.SailLoft.JOB],Rect2(388,151,510,165))
			var row := 0
			for choice in game.SailLoft.OUTCOMES:
				front.action(game.SailLoft.OUTCOMES[choice][0],Rect2(388,330+row*46,510,42),loft_choice.bind(choice)).tooltip_text = "Choose where the room’s chairs go."
				row += 1
		"farewell":
			text_page([game.SailLoft.OUTCOMES[record.choice][1],"May counts %d credits into your palm and lays her brass No. 12 on top. ‘That's yours. Gus at the Boiler Room will know whose it was.’" % game.credit_reward(6)],Rect2(388,151,510,245))
			front.action("TAKE THE CHECK & SAY GOODNIGHT",Rect2(388,425,510,42),loft_goodnight).tooltip_text = "Return to the World Map with %d credits. Review May’s brass No. 12 in your quest rewards." % game.credit_reward(6)

func loft_topic(topic: String) -> void:
	if not game.SailLoft.active(game) or game.SailLoft.book(game).stage != "door": return
	var record: Dictionary = game.SailLoft.book(game)
	if topic == "chairs": record.stage = "chairs"
	else: record.topic = topic
	commit()
	loft_scene()

func loft_choice(choice: String) -> void:
	if game.SailLoft.decide(game,choice):
		commit()
		loft_scene()

func loft_goodnight() -> void:
	var before := game.SailLoft.book(game).duplicate(true)
	if not game.SailLoft.close(game): return
	var fee: int = game.SailLoft.book(game).fee
	if not commit():
		game.apartment().salters_loft = before
		game.progress(game.state.color).credits -= fee
		loft_scene()
		return
	open_travel_map(game.SailLoft.ROUTE)

func loft_stack() -> void:
	if not game.SailLoft.active(game) or game.SailLoft.book(game).stage == "farewell": return
	game.SailLoft.book(game).stage = "chairs"
	loft_choice("stack")

func calendar(selected: Variant = 0) -> void:
	var back := chart_return(selected)
	var chart: Survey = front.ui.get_node_or_null("StreetSurvey")
	var camera := chart.camera_state() if chart else {}
	folio("calendar","THE HARBOUR WEEK")
	front.ui.get_node("ApartmentExit").free()
	front.ui.set_meta("town_back",back)
	front.action("BACK TO MAP",Rect2(675,70,169,35),back).tooltip_text = "Return to the map and choose where to travel."
	var night: int = game.apartment().night
	front.words(WorldHistory.weekday_date(night),Rect2(120,112,720,32),21,GOLD).name = "CalendarDate"
	var lines := []
	var addresses := {}
	for address: String in game.Festivals.due(game):
		var id := address.get_slice("/",1)
		var year := int(address.get_slice("/",2))
		var event: Dictionary = game.Festivals.catalogue()[id]
		var entry: String = event.name+" · "+game.Festivals.dates(id,year)+"\n"+event.address
		var fixture := festival_booking(address)
		if not fixture.is_empty():
			var ticket := "Saved fixture" if fixture.saved else "Booked fixture"
			var fixture_date := WorldHistory.date_for_night(fixture.night)
			if fixture.night == night: fixture_date = "Tonight, " + fixture_date
			entry += "\n%s · %s · %s" % [ticket,fixture.title,fixture_date]
		lines.append(entry)
		addresses[lines.back()] = event.name
	if game.Asylum.discovered(game):
		lines.append("The Asylum · Entry barred by the owners." if game.Asylum.barred(game) else "The Asylum · Open every night. Private gallery by invitation.\n" + game.Asylum.SHIFT_HOURS)
		addresses[lines.back()] = "The Asylum"
	var booking: Dictionary = game.itinerary().get("final_booking",{})
	if not booking.is_empty():
		var fixture := "Booked championship" if game.public_booking_match(booking.level) == "Championship match" else "Booked final"
		lines.append("%s · %s · %s. Your seat is held." % [fixture,game.venue_at(booking.level).name,WorldHistory.weekday_date(booking.night)])
		addresses[lines.back()] = booking.level
	var rescue := game.Ninth.LastCarriage
	var platform: Dictionary = rescue.book(game) if game.Ninth.active(game) else {}
	if platform.get("stage","") in ["offered","accepted"] and game.apartment().read.has(rescue.letter_key(game)):
		var next_stop: Array = platform.nights.filter(func(day): return day >= night)
		if not next_stop.is_empty():
			var day: int = next_stop.front()
			var when := "Tonight" if day == night else WorldHistory.weekday_date(day)
			var final_day: int = next_stop.back()
			if day != final_day:
				when += ". Last stop " + WorldHistory.weekday_date(final_day)
			else:
				when += " is the last stop"
			lines.append("The Last Carriage · %s. Meet Nell on the far platform at The Night Mail before you take a seat." % when)
			addresses[lines.back()] = game.LocalInvestigations.site_level(game,"carriage")
	var resident := game.Household.resident(game)
	if game.Household.evening_status(game,resident) == "planned":
		var promise := game.Household.evening_request(game,resident)
		var name: String = game.Social.NAMES.get(resident,resident)
		if promise.night == night and not game.Household.home_tonight(game):
			lines.append("Evening with %s · They couldn’t make it home tonight. Check again after resting." % name)
		else:
			lines.append("Evening with %s · %s. Meet at home." % [name,WorldHistory.weekday_date(promise.night)])
	for who: String in game.Household.book(game).get("social_attempts",{}):
		var meeting := game.Household.next_appointment(game,who)
		if meeting.is_empty(): continue
		var destination := game.Household.appointment_place(game,meeting.site,who)
		var when := "Tonight" if meeting.night == night else WorldHistory.weekday_date(meeting.night)
		var name := Emphasis.Speech.display_name(who)
		lines.append("Evening with %s · %s at %s." % [name,when,destination])
		var level := game.LocalInvestigations.site_level(game,meeting.site)
		if level > 0: addresses[lines.back()] = level
		elif meeting.site.begins_with("town_"): addresses[lines.back()] = destination
		elif meeting.site == "asylum": addresses[lines.back()] = "The Asylum"
		elif meeting.site == "service_stair": addresses[lines.back()] = "The Keeper’s Stair"
		elif meeting.site == "observatory": addresses[lines.back()] = "The Tide Observatory"
	for variant: String in game.Evenings.INVITES:
		if not game.Evenings.outstanding(game,variant) or not game.Evenings.booked(game,variant): continue
		var level := game.Evenings.venue_level(game,variant)
		if level <= 0: continue
		var venue := game.venue_at(level)
		var who: String = game.visitors.npc(game.Evenings.host_id(game,variant)).name
		var barrier := game.Evenings.unavailable(game,variant)
		lines.append("Arranged %s match · %s with %s. %s" % [variant,venue.name,who,"Open "+Week.hours(venue.id)+"." if barrier.is_empty() else barrier])
		addresses[lines.back()] = level
	for level in range(1,game.LEVELS+1):
		if game.ticket(level).is_empty(): continue
		var venue := game.venue_at(level)
		var closure := game.travel_barrier(level)
		if closure.begins_with("Closed on ") and not Week.open(venue.id,night):
			closure = "Opens " + next_map_opening(Week.HOURS[venue.id])
		lines.append("%s · %s\n%s" % [venue.name,Week.hours(venue.id),"Open today" if closure.is_empty() else closure])
		addresses[lines.back()] = level
	for site: String in Week.QUAY_ADDRESSES:
		if Week.knows_quay_address(game,site):
			var status := "Open tonight" if Week.open(site,night) else "Opens " + next_map_opening(Week.HOURS[site])
			lines.append("%s · %s\n%s" % [Week.QUAY_ADDRESSES[site],Week.hours(site),status])
			addresses[lines.back()] = Week.QUAY_ADDRESSES[site]
	for id: String in game.Town.sites:
		if game.Town.discovered(game,id):
			var closure: String = game.Town.closure(game,id)
			var status := "Open tonight" if closure.is_empty() else "Opens " + next_map_opening(game.Town.sites[id].days)
			if not closure.is_empty() and game.Town.dispensary_open(game,id): status += " Night dispensary open."
			lines.append("%s · %s\n%s" % [game.Town.sites[id].name,game.Town.hours(id),status])
			addresses[lines.back()] = game.Town.sites[id].name
	if game.Asylum.turned(game): lines.append("Night dispensary · "+game.Asylum.feed_status(game))
	lines.append("Sleep at the apartment to advance one day. Private invitations keep their own appointments.")
	# An address's Calendar shortcut brings its schedule or appointment to the top.
	var pinned := lines.filter(func(line): return is_same(addresses.get(line),selected))
	if not pinned.is_empty():
		lines = pinned + lines.filter(func(line): return line not in pinned)
	var show_location := func(key: Variant): return_to_chart(key,camera,true)
	text_page(lines,Rect2(120,151,721,378),18,PAPER,false,{},addresses,show_location)

func harbour_route(name: String, art: String) -> Dictionary:
	if art == PIER.resource_path:
		return {"site":"sunset_pier","key":"town_harbour_"+name,"transport":"foot","name":name,"approach":art,"interior":art,"moonlit":game.Asylum.turned(game),"music":"pier_bossa","scenery_visit":true,"passage":["The pavement ends at a flight of wooden steps. Below, a float bobs beside the outermost piling.","The boards creak underfoot as you walk back up the slip."],"fate":""}
	var loft: bool = name == Week.QUAY_ADDRESSES.net_loft
	var vacant: bool = art == game.Asylum.VACANT
	var camera := Vector2(-.17,-.065) if loft else Vector2(.075,.15) if not vacant else Vector2(.015,-.23)
	var address := "net_loft" if loft else "vacant_flat" if vacant else "tide_office"
	return {"site":"oil_quay","approach":"res://assets/art/journeys/town_" + address + ".webp",
		"key":"town_harbour_"+name,"transport":"foot","name":name,"camera":camera,"indoors":vacant,
		"interior":art,"music":"quayside","passage":["Follow the old oil sheds towards the net menders." if loft else "The road slopes down past the old oil sheds." if not vacant else "The entrance is quiet. You can hear your footsteps on the landing.","The quay lamps fall behind you."],"fate":""}

func harbour_map() -> void:
	map(0)

func quay(site: String, reply := "") -> void:
	if not Week.open(site,game.apartment().night):
		harbour_map()
		return
	pier_bite_at = 0
	canvas("home_quay",QUAY)
	var night: int = game.apartment().night
	var is_office := site == "office"
	var title := "Tide Office" if is_office else "Net Loft"
	var leave := open_travel_map.bind(harbour_route(title,QUAY.resource_path),false,quay.bind(site))
	front.ui.set_meta("menu_back",leave)
	front.block(Rect2(18,16,399,58),INK,GOLD)
	front.words(title.to_upper()+" · "+Week.DAYS[Week.weekday(night)],Rect2(32,22,374,42),23,GOLD)
	front.action("WORLD MAP",Rect2(772,24,159,36),leave)
	front.block(Rect2(27,364,906,195),INK,GOLD)
	front.words(title,Rect2(47,375,840,37),24,GOLD)
	var ambient: String = Week.OFFICE[Week.weekday(night)] if is_office else Week.NETS[Week.weekday(night)]
	front.words(ambient if reply.is_empty() else reply,Rect2(47,414,854,74),19,PAPER)
	front.action("EXAMINE PAYBOOK" if is_office else "INSPECT BLUE TWINE",Rect2(48,504,242,37),func():
		var before := Week.wharf_record(game).duplicate(true)
		var response := Week.examine(game,site)
		if not commit():
			game.apartment().old_quay=before
			response=notice
		quay(site,response)).tooltip_text = "Look at the traces left by the whaling fleet."

var fishing_rng := RandomNumberGenerator.new()
const PIER_HOOK_WINDOW_MS := 10000
var pier_bite_at := 0
const PIER_FIRST_BITE_MIN_MS := 5000
const PIER_FIRST_BITE_MAX_MS := 120000
var pier_second_bite := false

func pier_has_bite(now: int) -> bool:
	if pier_bite_at == 0: return false
	while now >= pier_bite_at + PIER_HOOK_WINDOW_MS:
		pier_second_bite = not pier_second_bite
		var delay := bite_delay(1000,6000) if pier_second_bite else first_bite_delay()
		pier_bite_at += PIER_HOOK_WINDOW_MS + delay
		front.pier_audio.notified = false
	return now >= pier_bite_at

func pier_timer(parent: Node, now: int, biting: bool, callback: Callable) -> void:
	var deadline := pier_bite_at + (PIER_HOOK_WINDOW_MS if biting else 0)
	var timer := Timer.new()
	timer.one_shot = true
	parent.add_child(timer)
	timer.timeout.connect(callback)
	timer.timeout.connect(timer.queue_free)
	timer.start(maxf(.001,(deadline-now)/1000.0))

func next_pier_tide(zone: int,bait: int) -> void:
	var h := game.apartment()
	var prior: int = h.get("pier_tide",0)
	h.pier_tide = prior + 1
	if not commit(): h.pier_tide = prior
	pier(zone,"ready",{},bait)

func pier(zone := 0, phase := "ready", catch_info := {}, bait := 0) -> void:
	var now := Time.get_ticks_msec()
	var following_line := phase == "line"
	if following_line:
		phase = "bite" if pier_has_bite(now) else "waiting"
	else:
		pier_bite_at = 0
	canvas("home_pier",PIER)
	var ladder: bool = game.Ladder.active(game)
	var leave := room if ladder else open_travel_map.bind(harbour_route("Sunset Pier",PIER.resource_path),false,pier.bind(zone))
	front.ui.set_meta("menu_back",leave)
	front.ui.set_meta("explore_location",true)
	front.action("APARTMENT" if ladder else "WORLD MAP",Rect2(23,24,179,37),leave).tooltip_text = "Put the rod away."
	var resume := pier.bind(zone,"line" if following_line else phase,catch_info,bait)
	var guide: Button = front.action("CATCH BOOK",Rect2(758,24,179,37),pier_book.bind(0,zone,bait,resume))
	guide.tooltip_text = "Read your illustrated record of the harbour’s fish."
	if not ladder and phase == "ready" and game.CellarLife.at_pier(game):
		people_here("AT THE RAIL",[["Nell",nell_at_pier.bind(resume)]],Vector2(400,62))
	if not ladder and phase == "ready": activity_tip("pier",Rect2(153,321,654,78))
	if phase == "waiting": guide.grab_focus()
	var water := Fishing.tide(Fishing.water_night(game))
	front.block(Rect2(23,413,914,151),INK,GOLD)
	var guide_complete: bool = phase == "landed" and catch_info.get("completed_guide",false)
	front.words("Field guide complete" if guide_complete else "SUNSET PIER",Rect2(41,423,300,36),22 if guide_complete else 25,GOLD)
	var used := Fishing.casts_used(game)
	front.words("30/30 species" if guide_complete else "%s · %d/10 catches" % [Fishing.TIDES[water],used],Rect2(353,423,375,36),19,GOLD)
	var message: String = Fishing.SIGNS[water]
	if phase == "waiting": message = "The float rides the swell. Wait for it to dip."
	if phase == "waiting" and pier_second_bite: message = "Missed it. Watch the float for a second nibble."
	if phase == "bite":
		front.pier_audio.bite()
		message = "The float slips under. Reel in before it gets away."
	if phase == "ready" and used >= Fishing.DAILY_CASTS:
		message = "The water has changed. Fish the next tide to cast again." if ladder else "Too late for another cast. Rest at home to fish tomorrow."
	if phase == "landed" and catch_info.has("find"):
		message = Fishing.FINDS[catch_info.find]+" · Logged in your catch book."
		if catch_info.find in Fishing.JUNK or catch_info.find in Fishing.KEEPSAKES:
			var recovered: int = game.apartment().pier_finds[catch_info.find].count
			message = Fishing.FINDS[catch_info.find]+(" · First find" if recovered == 1 else " · %d recovered" % recovered)
			if ladder and catch_info.find in Fishing.KEEPSAKES and catch_info.has("contents"):
				message = Fishing.FINDS[catch_info.find]+" · "+str(catch_info.contents)
		if catch_info.find == "chest":
			message = str(catch_info.contents) if ladder else "Lootbox opened · "+str(catch_info.contents)
	elif phase == "landed":
		var species: Array = Fishing.SPECIES[catch_info.id]
		message = "%s · %d cm · %s" % [species[0],catch_info.length,catch_info.get("note","Released")]
		if Fishing.is_champion(species,catch_info.length):
			front.block(Rect2(735,482,186,26),Color("#503918"),GOLD)
			front.words("CHAMPION CATCH",Rect2(737,482,182,26),16,GOLD,true)
			message = "%s · %d cm · Species maximum" % [species[0],catch_info.length]
		if catch_info.get("moby",false): message = "Moby! The white cod rolls back into the tide. 164 cm."
		pier_picture(fish_plate(catch_info.id) if not catch_info.get("moby",false) else load("res://assets/art/moby_badge.png"),Rect2(745,419,169,60 if Fishing.is_champion(species,catch_info.length) else 82))
	if phase == "failed": message = "The catch book could not be saved. Try recording this catch again."
	var message_ink := PAPER
	if phase == "landed" and ladder and catch_info.has("box_tier"): message_ink = game.Ladder.box_colour(catch_info.box_tier)
	var prize: Dictionary = game.loot.item(catch_info.get("landing_prize","")) if phase == "landed" else {}
	front.words(message,Rect2(41,461,692,47 if prize.is_empty() else 24),18,message_ink)
	if not prize.is_empty():
		var ribbon: Label = front.words("Legendary find · %s added to Collection" % prize.name,Rect2(41,485,692,24),17,Loot.COLOURS[prize.tier])
		Loot.hover(ribbon,Loot.tooltip(prize,"",true))
	if phase in ["ready","landed"]:
		var record: Dictionary = Week.wharf_record(game)
		var show_bench: bool = record.has("knot") and not record.has("register") and not record.get("withdrawn",false)
		var width := 167 if show_bench else 212
		var slot := func(i: int) -> Rect2: return Rect2(42+i*(width+10),516,width,37)
		front.choice(Fishing.ZONES,slot.call(0),zone,func(i): pier(i,"ready",{},bait)).tooltip_text = "Choose where to cast. The catch book lists each fish’s usual water."
		front.choice(Fishing.BAITS,slot.call(1),bait,func(i): pier(zone,"ready",{},i)).tooltip_text = "Choose free tackle. The catch book lists what each species takes."
		var next_tide: bool = ladder and used >= Fishing.DAILY_CASTS
		var cast: Button = front.action("NEXT TIDE" if next_tide else "CAST LINE" if used < Fishing.DAILY_CASTS else "REST TO FISH",
			slot.call(2),next_pier_tide.bind(zone,bait) if next_tide else start_cast.bind(zone,bait))
		front.action("SIT A WHILE",slot.call(3),front.observe_pier).tooltip_text = "Watch the water without controls. Click or press Escape to return."
		cast.disabled = not ladder and used >= Fishing.DAILY_CASTS
		var outfit := Fishing.Gear.outfit_tier(int(game.apartment().get("outfit",0)))
		var gear := Fishing.Gear.bonuses(game)
		var timing := "The first bite takes 5–120 seconds."
		if gear.wait_reduction > 0:
			var pace := (100-int(gear.wait_reduction))/100.0
			timing = "The first bite takes %.1f–%.1f seconds with %s." % [5*pace,120*pace,game.Wardrobe.name_for(game,outfit)]
		cast.tooltip_text = timing+" Reel in within 10 seconds."
		if next_tide: cast.tooltip_text = "Fish the next tide to reset your catch allowance."
		if cast.disabled: cast.tooltip_text = "Rest at home to fish tomorrow."
		if not cast.disabled: cast.grab_focus()
		if show_bench:
			front.action("CHECK THE BENCH",slot.call(4),pier_bench.bind(zone,bait)).tooltip_text = "Examine the timber salvaged from the Mercy Ann."
	elif phase in ["waiting","bite"]:
		var cork := preload("res://scripts/pier_float.gd").new()
		front.ui.add_child(cork)
		front.ui.move_child(cork,0)
		cork.present(zone,phase == "bite",front.settings.values.motion)
		front.ui.set_meta("rod_resume",resume)
		pier_timer(front.ui,now,phase == "bite",refresh_rod.bind(resume))
		if phase == "waiting":
			front.action("RETRIEVE LINE",Rect2(42,516,200,37),pier.bind(zone,"ready",{},bait)).tooltip_text = "Bring the line back empty."
		else:
			var reel: Button = front.action("REEL IN",Rect2(42,516,200,37),func():
				if pier_bite_at == 0: return
				if pier_has_bite(Time.get_ticks_msec()):
					record_fish(zone,Fishing.draw(zone,fishing_rng,bait,water,Fishing.Gear.bonuses(game)),bait)
				else: resume.call())
			reel.tooltip_text = "Land, record and release this fish."
			reel.grab_focus()
	else:
		front.action("RETRY RECORD",Rect2(42,516,200,37),record_fish.bind(zone,catch_info,bait))

func refresh_rod(resume: Callable) -> void:
	if front.ui.has_node("CampaignJournal"):
		# Let the hook clock continue while reading, without replacing the book.
		var journal: Control = front.ui.get_node("CampaignJournal")
		var status: Label = journal.get_node_or_null("RodStatus")
		if not status:
			status = front.words("",Rect2(168,4,624,32),18,GOLD,true)
			status.name = "RodStatus"
			status.add_theme_constant_override("outline_size",4)
			status.reparent(journal,false)
			status.position = Vector2(168,-32)
		update_line_status(status)
	else: resume.call()

func start_cast(zone: int,bait: int) -> void:
	if Fishing.casts_used(game) >= Fishing.DAILY_CASTS:
		pier(zone,"ready",{},bait)
		return
	preload("res://scripts/campaign_lessons.gd").learnt(game,"pier")
	pier_second_bite = false
	pier_bite_at = Time.get_ticks_msec() + first_bite_delay()
	front.pier_audio.notified = false
	pier(zone,"line",{},bait)

func first_bite_delay() -> int:
	return bite_delay(PIER_FIRST_BITE_MIN_MS,PIER_FIRST_BITE_MAX_MS)

func bite_delay(minimum: int, maximum: int) -> int:
	var reduction: int = Fishing.Gear.bonuses(game).wait_reduction
	return roundi(fishing_rng.randi_range(minimum,maximum)*(100-reduction)/100.0)

func nell_at_pier(back: Callable) -> void:
	if not game.CellarLife.at_pier(game):
		back.call()
		return
	conversation("nell_pier","Nell","A walk to Sunset Pier",PIER)
	front.ui.set_meta("town_back",back)
	var romance := game.CellarLife.pier_romance_available(game)
	var opening := "My brother taught me to skim a stone here. Six skips, and he still called it five because the last one barely touched. I never brought anyone else to this end of the pier. I wanted to bring you. Did you think this was a walk, or did you mean something more?"
	if not romance: opening = "I said I’d come, so here I am. Things haven’t been as easy between us since we made the plan. Would you mind if we just took a walk as friends?"
	text_page([opening],Rect2(389,145,505,167),19,PAPER,true)
	var choices := conversation_choices(Rect2(390,326,502,135))
	if romance:
		var date := conversation_reply(choices,"I’d like to see you again, if you want that too.",answer_nell_at_pier.bind("date",back))
		IndicatorColours.decision(date,true)
	conversation_reply(choices,"I’d like us to keep coming here as friends.",answer_nell_at_pier.bind("friend",back))
	front.action("BACK TO THE PIER",Rect2(389,477,256,37),back)

func answer_nell_at_pier(choice: String, back: Callable) -> void:
	if not game.CellarLife.settle_pier(game,choice):
		nell_at_pier(back)
		return
	conversation("nell_pier","Nell","A walk to Sunset Pier",PIER)
	front.ui.set_meta("town_back",back)
	var reply := "I do. You can take my hand. But leave my name out of the sports page, even if you win something. Let me tell people myself." if choice == "date" else "Good. I’ve brought enough tea for a friend, anyway. Catch me trying to skim one and you’ll see why Len kept cheating me out of that sixth."
	text_page([reply],Rect2(389,145,505,167),19,PAPER,true)
	front.action("BACK TO THE PIER",Rect2(389,477,256,37),back).grab_focus()

func record_fish(zone: int, fish: Dictionary, bait: int) -> void:
	if fish.has("find"):
		pier(zone,"landed" if Fishing.land(game,fish) else "failed",fish,bait)
		return
	var entry: Dictionary = Fishing.book(game).get(Fishing.SPECIES[fish.id][0],{})
	fish.conditions = "%s · %s · %s" % [Fishing.ZONES[zone],Fishing.BAITS[bait],Fishing.TIDES[Fishing.tide(Fishing.water_night(game))]]
	fish.completed_guide = entry.is_empty() and Fishing.book(game).size() == Fishing.SPECIES.size()-1
	fish.note = "First in your book" if entry.is_empty() else ("Personal best" if fish.length > entry.best else "Released")
	pier(zone,"landed" if Fishing.land(game,fish) else "failed",fish,bait)

func pier_bench(zone: int,bait: int) -> void:
	var w := Week.wharf_record(game)
	if not w.has("knot") or w.has("register") or w.get("withdrawn",false): return
	w.register = true
	var saved := commit()
	if saved: game.remember_quit_checkpoint("your last rest")
	if not saved: w.erase("register")
	canvas("home_pier",PIER)
	front.block(Rect2(47,382,865,169),INK,GOLD)
	front.words("A thumb has polished one corner of the galley plate. You rub a pencil over it. M. GLASS. The tide clerk will want to see this." if saved else notice,Rect2(66,403,818,74),21,PAPER)
	var back := pier.bind(zone,"ready",{},bait)
	front.ui.set_meta("menu_back",back)
	front.action("BACK TO THE PIER",Rect2(65,490,233,37),back)

func fish_plate(id: int) -> AtlasTexture:
	var art := AtlasTexture.new()
	var row := floori(id/6.0)
	art.atlas = load(PLATE_PATH)
	art.region = Rect2(id%6*128,row*104,128,104)
	art.filter_clip = true
	return art

func pier_picture(texture: Texture2D, area: Rect2) -> void:
	var sprite: TextureRect = front.picture(texture,area)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func pier_line_status() -> void:
	if pier_bite_at == 0: return
	front.block(Rect2(294,12,372,34),INK,GOLD)
	var status: Label = front.words("Your line is out",Rect2(300,13,360,31),17,PAPER,true)
	update_line_status(status)

func update_line_status(status: Label) -> void:
	var now := Time.get_ticks_msec()
	var biting := pier_has_bite(now)
	if biting: front.pier_audio.bite()
	status.text = "A bite · Return to your rod!" if biting else ("Missed it · Watch for another bite" if pier_second_bite else "Your line is out")
	pier_timer(status,now,biting,update_line_status.bind(status))

func pier_book(page_index: int,zone: int,bait: int,return_to_pier: Callable, selected_fish := -1) -> void:
	canvas("home_pier_book",PIER)
	front.ui.set_meta("menu_back",return_to_pier)
	pier_line_status()
	var creel := Fishing.book(game)
	front.block(Rect2(74,60,812,473),INK,GOLD)
	front.words("FIELD GUIDE COMPLETE · 30/30" if Fishing.field_guide_stamp(game) != "" else "CATCH BOOK · %d / 30 fish" % creel.size(),Rect2(96,75,520,40),26,GOLD)
	var finds: Button = front.action("FINDS",Rect2(532,77,130,36),pier_finds.bind(pier_book.bind(page_index,zone,bait,return_to_pier,-2)))
	finds.tooltip_text = "See salvage, vouchers, legendary catches and completion."
	if selected_fish == -2: finds.grab_focus()
	front.action("BACK TO PIER",Rect2(684,77,178,36),return_to_pier)
	for i in 5:
		var id := page_index*5+i
		var fish: Array = Fishing.SPECIES[id]
		var entry: Dictionary = creel.get(fish[0],{})
		var y := 128+i*64
		var champion := Fishing.is_champion(fish,entry.get("best",0))
		if champion: front.block(Rect2(94,y,583,60),Color("#30291f"),Color("#9b7848"))
		pier_picture(fish_plate(id),Rect2(99,y,102,59))
		front.words(fish[0]+" · "+Fishing.RARITY[fish[1]],Rect2(215,y,462,29),19,GOLD if champion else PAPER)
		var details := "%s · Takes %s" % [Fishing.ZONES[fish[2]],Fishing.BAITS[Fishing.TAKES[id]].to_lower()]
		if not entry.is_empty(): details = "%d released · best %d cm" % [entry.count,entry.best]
		if champion: details = "Champion catch · PB %d cm · %d released" % [entry.best,entry.count]
		front.words(details,Rect2(215,y+28,462,29),16,GOLD)
		var notes: Button = front.action("FIELD NOTES",Rect2(697,y+12,154,35),fish_notes.bind(id,zone,bait,return_to_pier))
		notes.tooltip_text = "Read about "+fish[0]+" and see its usual water and tackle."
		if selected_fish == id: notes.grab_focus()
	front.action("PREVIOUS",Rect2(102,468,165,37),pier_book.bind(page_index-1,zone,bait,return_to_pier)).disabled = page_index == 0
	front.words("%d / 6" % (page_index+1),Rect2(379,468,180,37),19,PAPER,true)
	front.action("NEXT",Rect2(688,468,166,37),pier_book.bind(page_index+1,zone,bait,return_to_pier)).disabled = page_index == 5

func fish_notes(id: int, zone: int, bait: int, return_to_pier: Callable) -> void:
	canvas("home_pier_book",PIER)
	var back := pier_book.bind(floori(id/5.0),zone,bait,return_to_pier,id)
	front.ui.set_meta("menu_back",back)
	pier_line_status()
	var fish: Array = Fishing.SPECIES[id]
	var entry: Dictionary = Fishing.book(game).get(fish[0],{})
	front.block(Rect2(74,78,812,437),INK,GOLD)
	front.words(fish[0],Rect2(98,93,695,42),27,GOLD)
	pier_picture(fish_plate(id),Rect2(98,149,248,177))
	front.words(Fishing.FIELD_NOTES[id],Rect2(375,145,480,116),20,PAPER)
	var water := Fishing.tide(Fishing.water_night(game))
	var rarity_bonus: int = Fishing.Gear.bonuses(game).rarity_weight
	var odds := Fishing.species_odds(id,zone,bait,water,rarity_bonus)
	var suggested := Fishing.species_odds(id,fish[2],Fishing.TAKES[id],water,rarity_bonus)
	if id == 11 and not game.Ladder.active(game):
		odds += .1
		suggested += .1
	var comparison := "This setup: %.2f%% per bite" % odds if zone == fish[2] and bait == Fishing.TAKES[id] else "Current %.2f%% · Suggested %.2f%% per bite" % [odds,suggested]
	front.words("%s · %s · %s\n%s" % [Fishing.RARITY[fish[1]],Fishing.ZONES[fish[2]],Fishing.BAITS[Fishing.TAKES[id]],comparison],Rect2(375,256,480,72),18,GOLD)
	var note := "Measured range: %d–%d cm. Land a %d cm specimen for a champion catch." % [fish[3],fish[4],fish[4]]
	if not entry.is_empty():
		note = "First landed on night %d · %d released · PB %d cm · Champion at %d cm" % [entry.first_night,entry.count,entry.best,fish[4]]
		if entry.has("best_conditions"): note += "\nBest catch: "+entry.best_conditions
		if id == 11 and game.apartment().get("moby_landings",0) > 0: note += "\nMoby sightings: %d" % game.apartment().moby_landings
	var champion := Fishing.is_champion(fish,entry.get("best",0))
	if champion:
		front.block(Rect2(584,97,268,34),Color("#503918"),GOLD)
		front.words("CHAMPION CATCH",Rect2(588,98,260,32),18,GOLD,true)
	front.words(note,Rect2(100,331,750,94),18,GOLD if champion else PAPER)
	front.action("BACK TO BOOK",Rect2(99,449,220,39),back).tooltip_text = "Return to this page of the catch book."
	var change: Button = front.action("LINE IS OUT" if pier_bite_at else "TRY THIS SETUP",Rect2(598,449,251,39),pier.bind(fish[2],"ready",{},Fishing.TAKES[id]))
	change.disabled = pier_bite_at != 0
	change.tooltip_text = "Finish this cast before changing tackle." if change.disabled else "Select this water and tackle for your next cast."

func pier_finds(back: Callable) -> void:
	canvas("home_pier_book",PIER)
	front.ui.set_meta("menu_back",back)
	pier_line_status()
	var home := game.apartment()
	var finds: Dictionary = home.get("pier_finds",{})
	var possible: int = Fishing.SPECIES.size()+Fishing.FINDS.size()+1
	var count := Fishing.completion(game)
	front.block(Rect2(74,60,812,473),INK,GOLD)
	front.words("FISHING JOURNAL · %d%%" % floori(100.0*count/possible),Rect2(98,75,530,40),25,GOLD)
	front.action("BACK TO BOOK",Rect2(677,78,184,36),back)
	var lines := ["%d of %d discoveries · %d of 30 species" % [count,possible,Fishing.book(game).size()]]
	var tips := {}
	for id in Fishing.FINDS:
		var entry: Dictionary = finds.get(id,{})
		var name: String = "Lockbox" if id == "chest" and game.Ladder.active(game) else Fishing.FINDS[id]
		var odds := str({"chest":"1 in 100","drink":"1 in 50","hint":"1 in 25"}.get(id,"1 in 40"))
		if id in Fishing.JUNK: odds = "Junk" if game.Ladder.active(game) else "Junk · 4.7%"
		var line := "%s · %s · %s" % [name,odds,"Still to find" if entry.is_empty() else "%d recovered, first on night %d" % [entry.count,entry.first_night]]
		lines.append(line)
		if entry.is_empty() and (id != "chest" or not game.Ladder.active(game)): continue
		var use: String = {"chest":"Opens when landed. The contents go to your collection.","drink":"Pays for one drink at the bar.","hint":"Spend it from Actions for one suggested move."}.get(id,"Harbour junk." if id in Fishing.JUNK else "A keepsake recovered at Sunset Pier.")
		if game.Ladder.active(game):
			if id == "chest": use = "A recovered lockbox can be any rarity from Standard to Legendary. Open it in your apartment’s Collection."
			if id in Fishing.KEEPSAKES:
				use = Collectibles.effect_text(Fishing.keepsake(id))+" Equip in Loadout."
		tips[line] = "%s\n%s\n%s" % [name,odds,use]
	var legendary := "Legendary catch · " if game.Ladder.active(game) else "Legendary catch · 1 in 1,000 · "
	lines.append(legendary+("Moby, %d released" % home.moby_landings if home.get("moby_landings",0)>0 else "Still to find"))
	var kinds := "Ordinary fish take 50% of bites and keepsakes 10%." if game.Ladder.active(game) else \
		"Ordinary fish take 50% of bites, harbour junk 32.9% and keepsakes 10%."
	lines.append(kinds+" For ordinary fish, each extra centimetre is rarer within its species.")
	text_page(lines,Rect2(99,131,748,370),18,PAPER,false,tips)
