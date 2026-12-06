extends RefCounted

const ART_DIRECTORY := "res://assets/art/tables/layered"
const TABLE_LAYOUTS = preload("res://data/table_art_layout.json")
static var STYLES: Dictionary = TABLE_LAYOUTS.data

# Each frame is centred on the playable felt. The supports are placed afterwards
# so the near apron or feet cannot pull the cards away from the centre.
const MATCH_FRAME := Rect2(64,106,780,356)
const VENUE_FRAME := Rect2(152,120,640,292)
const FELT_SHADER = preload("res://shaders/table_felt.gdshader")

static var loaded_style := ""
static var loaded_top: Texture2D
static var loaded_base: Texture2D

static func style(host: String, duel: Dictionary) -> String:
	if duel.has("asylum"): return "host"
	if duel.get("town","") == "ward": return "penthouse"
	if duel.get("tide",-1) >= 2: return "vault" if duel.tide == 2 else "host"
	return host

static func style_id(venue: String) -> String:
	return venue if STYLES.has(venue) else "cellar"

static func load_furniture(venue: String) -> void:
	var id := style_id(venue)
	if id == loaded_style: return
	loaded_top = load(ART_DIRECTORY.path_join("%s_top.png" % id))
	loaded_base = load(ART_DIRECTORY.path_join("%s_base.png" % id)) if STYLES[id].has("base") else null
	loaded_style = id

static func texture(venue: String) -> Texture2D:
	load_furniture(venue)
	return loaded_top

static func base_texture(venue: String) -> Texture2D:
	load_furniture(venue)
	return loaded_base

static func felt_centre(venue: String) -> Vector2:
	var offset: Array = STYLES[style_id(venue)].felt_centre
	return Vector2(offset[0],offset[1])

static func stock_position(venue: String) -> Vector2:
	var position: Array = STYLES[style_id(venue)].get("stock_position", [775, 266])
	return Vector2(position[0], position[1])

static func frame(venue: String,bounds: Rect2 = MATCH_FRAME) -> Rect2:
	var size := texture(venue).get_size()
	var centre := size * felt_centre(venue)
	var extent := centre.max(size-centre)*2.0
	var scale := minf(bounds.size.x / extent.x,bounds.size.y / extent.y)
	return Rect2(bounds.get_center()-centre*scale,size*scale)

static func base_frame(venue: String,top: Rect2) -> Rect2:
	var area: Array = STYLES[style_id(venue)].get("base",[])
	if area.is_empty(): return Rect2()
	return Rect2(top.position+Vector2(area[0],area[1])*top.size,Vector2(area[2],area[3])*top.size)

const FELT_PRESETS := {
	"Oxblood": "55061f", "Petrol": "123032", "Billiard green": "103f1d",
	"Charcoal": "242121", "Damson": "4c1a34", "Midnight blue": "2a3058",
	"Chestnut": "792a1a", "Mulberry": "8b5a7b", "Bottle green": "153e20",
	"Slate blue": "425475", "Burnt orange": "b24b1e", "Ivory": "eed9b8",
}

static func normalise_hex(input: String) -> String:
	var digits := input.strip_edges().trim_prefix("#").to_lower()
	if digits.length() != 6 or not Color.html_is_valid(digits):
		return ""
	return digits

static func felt_mask(table_style: String) -> Texture2D:
	return load(ART_DIRECTORY.path_join("%s_felt.png" % style_id(table_style)))

# A redraw recreates the board controls; retain only the latest material.
# Arbitrary colours typed into a preview must not accumulate cached resources.
static var recent_style := ""
static var recent_colour := ""
static var recent_material: ShaderMaterial

static func apply_felt(surface: TextureRect, table_style: String, hex: String) -> void:
	var colour := normalise_hex(hex)
	if colour.is_empty():
		surface.material = null
		return
	if recent_material == null or recent_style != table_style or recent_colour != colour:
		recent_style = table_style
		recent_colour = colour
		recent_material = ShaderMaterial.new()
		recent_material.shader = FELT_SHADER
		var middle := Color("#"+STYLES[style_id(table_style)].cloth_colour)
		var midpoint := Vector3(middle.r, middle.g, middle.b).dot(Vector3(0.299, 0.587, 0.114))
		recent_material.set_shader_parameter("textile_mask", felt_mask(table_style))
		recent_material.set_shader_parameter("cloth_midpoint", midpoint)
		recent_material.set_shader_parameter("dye", Color("#" + colour))
	surface.material = recent_material
