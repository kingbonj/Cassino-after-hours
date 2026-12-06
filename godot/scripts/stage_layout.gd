extends RefCounted

const SIZE := Vector2(960, 600)

static func center(layer: Control) -> void:
	layer.set_anchors_preset(Control.PRESET_CENTER)
	layer.offset_left = -SIZE.x / 2
	layer.offset_right = SIZE.x / 2
	layer.offset_top = -SIZE.y / 2
	layer.offset_bottom = SIZE.y / 2

# Centre-stage controls keep their design coordinates while the scenery fills the viewport.
static func cover_viewport(layer: Control, bleed := 0.0) -> void:
	var parent := layer.get_parent_control()
	var painting: WeakRef = weakref(layer)
	var fit := func():
		var current := painting.get_ref() as Control
		if not current or not current.is_inside_tree(): return
		var canvas := current.get_parent_control()
		var area: Rect2 = canvas.get_global_transform_with_canvas().affine_inverse() * canvas.get_viewport_rect()
		# Full-screen paintings can bleed past fractional canvas-to-screen edges.
		area = area.grow(bleed)
		current.position = area.position
		current.size = area.size
	fit.call()
	parent.item_rect_changed.connect(fit, CONNECT_DEFERRED)
	layer.get_viewport().size_changed.connect(fit, CONNECT_DEFERRED)
	layer.tree_exiting.connect(func():
		parent.item_rect_changed.disconnect(fit)
		layer.get_viewport().size_changed.disconnect(fit),CONNECT_ONE_SHOT)

static func backdrop(parent: Control) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = "Backdrop"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	parent.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return picture

# Coordinates refer to features in the venue paintings, so the movement follows
# the same crop as the scene when the window changes aspect ratio.
enum { LAMPLIGHT, STEAM, PASSING_LIGHT, STAGE_BEAM, RAIN_GLASS, GLINT, EMBERS, DUST, VELVET, WATERLIGHT }
const ROOM_LIGHTS := {
	"big_top_interior":[LAMPLIGHT,Vector2(.135,.25),Vector2(.864,.25)],
	"floating_exchange_interior":[WATERLIGHT,Vector2(.74,.58),Vector2(.64,.29)],
	"frost_baths_interior":[STEAM,Vector2(.76,.62),Vector2(.62,.42)],
	"blackwater_railway_interior":[PASSING_LIGHT,Vector2(.84,.44),Vector2(.57,.26)],
	"tallow_stage_interior":[STAGE_BEAM,Vector2(.50,.18),Vector2(.53,.73)],
	"lantern_cinema_interior":[STAGE_BEAM,Vector2(.55,.27),Vector2(.48,.61)],
	"low_water_pavilion_interior":[WATERLIGHT,Vector2(.76,.43),Vector2(.63,.68)],
	"cable_house_interior":[GLINT,Vector2(.20,.46),Vector2(.77,.39)],
	"last_oil_interior":[LAMPLIGHT,Vector2(.24,.34),Vector2(.71,.46)],
	"cellar": [STEAM, Vector2(.09,.59), Vector2(.88,.34)],
	"boiler": [EMBERS, Vector2(.18,.67), Vector2(.26,.88)],
	"billiards": [LAMPLIGHT, Vector2(.63,.28), Vector2(.68,.70)],
	"lock-in": [RAIN_GLASS, Vector2(.80,.37), Vector2(.77,.82)],
	"speakeasy": [GLINT, Vector2(.18,.46), Vector2(.35,.55)],
	"jazz": [STAGE_BEAM, Vector2(.12,.20), Vector2(.30,.70)],
	"carriage": [PASSING_LIGHT, Vector2(.15,.32), Vector2(.23,.72)],
	"salon": [GLINT, Vector2(.88,.31), Vector2(.76,.72)],
	"casino": [DUST, Vector2(.84,.23), Vector2(.77,.76)],
	"penthouse": [RAIN_GLASS, Vector2(.16,.27), Vector2(.33,.80)],
	"scarlet_ring": [GLINT, Vector2(.50,.29), Vector2(.87,.42)],
	"vault": [GLINT, Vector2(.83,.49), Vector2(.67,.79)],
	"host": [VELVET, Vector2(.84,.44), Vector2(.54,.36)],
	"private_0": [LAMPLIGHT, Vector2(.12,.14), Vector2(.14,.55)],
	"private_1": [GLINT, Vector2(.46,.18), Vector2(.74,.19)],
	"private_2": [WATERLIGHT, Vector2(.92,.43), Vector2(.85,.79)],
	"private_3": [DUST, Vector2(.09,.16), Vector2(.33,.74)],
	"private_4": [DUST, Vector2(.60,.40), Vector2(.48,.77)],
	"private_5": [GLINT, Vector2(.49,.16), Vector2(.78,.49)],
	"private_6": [PASSING_LIGHT, Vector2(.90,.34), Vector2(.84,.77)],
	"annex_boiler": [EMBERS, Vector2(.07,.48), Vector2(.13,.77)],
	"annex_carriage": [WATERLIGHT, Vector2(.23,.36), Vector2(.23,.78)],
	"annex_lock-in": [GLINT, Vector2(.89,.26), Vector2(.92,.58)],
	"annex_penthouse": [RAIN_GLASS, Vector2(.46,.22), Vector2(.42,.75)],
	"annex_salon": [VELVET, Vector2(.055,.32), Vector2(.57,.39)],
	"keeper_stair": [WATERLIGHT, Vector2(.96,.73), Vector2(.92,.58)],
	"tide_clock": [WATERLIGHT, Vector2(.64,.78), Vector2(.74,.32)],
	"asylum_club": [STAGE_BEAM, Vector2(.66,.29), Vector2(.75,.38)],
	"asylum_private": [LAMPLIGHT, Vector2(.33,.52), Vector2(.72,.50)],
	"composing_room": [LAMPLIGHT, Vector2(.49,.17), Vector2(.04,.25)],
	"whaling": [STEAM, Vector2(.30,.43), Vector2(.27,.56)],
	"light": [PASSING_LIGHT, Vector2(.76,.38), Vector2(.49,.62)],
	"press": [DUST, Vector2(.61,.09), Vector2(.50,.47)],
	"reading": [LAMPLIGHT, Vector2(.50,.15), Vector2(.19,.34)],
	"ward": [LAMPLIGHT, Vector2(.15,.47), Vector2(.76,.12)],
	"hotel": [RAIN_GLASS, Vector2(.64,.42), Vector2(.58,.83)],
	"tesla": [GLINT, Vector2(.69,.61), Vector2(.21,.46)],
	"cinema": [DUST, Vector2(.67,.54), Vector2(.29,.42)],
	"wire": [GLINT, Vector2(.24,.44), Vector2(.77,.49)]
}

# Light reflected by timber, tiled walls, baize, or window glass around each table.
const BOUNCE := {
	"cellar": Color("#ffe5c4"), "boiler": Color("#f9dac6"), "billiards": Color("#e1f1cf"),
	"lock-in": Color("#e6e8f0"), "speakeasy": Color("#ffe2cc"), "jazz": Color("#f4dded"),
	"carriage": Color("#ddebf2"), "salon": Color("#ffe9d9"), "casino": Color("#f7e8cb"),
	"penthouse": Color("#d4e3ec"), "vault": Color("#d8e8e4"), "host": Color("#f1dfc6")
}

# Mipmaps average the artwork at small sizes. Magnification follows the player's filter.
static func scaled_art_filter(artwork_filter: CanvasItem.TextureFilter) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if artwork_filter == CanvasItem.TEXTURE_FILTER_LINEAR else CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

static func show_table_room(picture: TextureRect, path: String, motion: bool, artwork_filter: CanvasItem.TextureFilter) -> void:
	picture.texture_filter = scaled_art_filter(artwork_filter)
	if not picture.texture or picture.texture.resource_path != path:
		picture.texture = load(path)
	animate_room(picture,path.get_file().get_basename().trim_prefix("venue_"),motion)

static func animate_room(picture: TextureRect, venue: String, enabled: bool) -> void:
	var key := venue if ROOM_LIGHTS.has(venue) else ""
	if picture.get_meta("animated_room", "-") == key and picture.get_meta("room_motion", true) == enabled:
		return
	picture.set_meta("animated_room", key)
	picture.set_meta("room_motion", enabled)
	if key.is_empty():
		picture.material = null
		return
	var light := ShaderMaterial.new()
	light.shader = preload("res://shaders/room_life.gdshader") if enabled else preload("res://shaders/room_still.gdshader")
	var spec: Array = ROOM_LIGHTS[key]
	light.set_shader_parameter("effect", spec[0])
	light.set_shader_parameter("motion", enabled)
	light.set_shader_parameter("bounce", BOUNCE.get(key,Color.WHITE))
	light.set_shader_parameter("source", spec[1])
	light.set_shader_parameter("second", spec[2])
	light.set_shader_parameter("phase", ROOM_LIGHTS.keys().find(key)*1.7)
	picture.material = light
