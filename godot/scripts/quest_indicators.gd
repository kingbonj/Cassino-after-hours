extends RefCounted

const CAMPAIGN := Color("#f5c45e")
const OPTIONAL := Color("#d2dce7")
const REPEATABLE := Color("#d19664")
const CRITICAL := Color("#ff656e")
const ROMANCE := Color("#fa92cc")
const COMPLETE := "✓"
const MAP_ORDER := [CAMPAIGN, CRITICAL, ROMANCE, OPTIONAL, REPEATABLE]
const CAPTIONS := {
	CAMPAIGN: "Main quest", OPTIONAL: "Side quest", REPEATABLE: "Repeatable activity",
	CRITICAL: "Critical decision", ROMANCE: "Romantic relationship decision",
}
const BADGE_ATLAS := preload("res://assets/art/map_badges.png")
const HUD := preload("res://scripts/brass_hud.gd")
const LOCK := 8
const HOME := 9
const WAYPOINT := 10
const CLOSED_WAYPOINT := 11
const REGIONS := [
	Rect2(80,78,278,278), Rect2(417,78,278,278), Rect2(754,78,278,278), Rect2(1092,78,278,278),
	Rect2(80,401,278,278), Rect2(417,401,278,278), Rect2(754,401,278,278), Rect2(1092,401,278,278),
	Rect2(81,743,274,274), Rect2(419,741,274,274), Rect2(756,745,274,274), Rect2(1092,745,274,274),
]
const BADGE_INDEX := {CAMPAIGN:0, OPTIONAL:2, REPEATABLE:4, CRITICAL:6, ROMANCE:7}
static var textures := {}

class Icon extends TextureRect:
	var symbol: String
	var tint: Color

static func caption(symbol: String, tint: Color) -> String:
	if symbol == COMPLETE: return "Completed"
	var title: String = CAPTIONS.get(tint,"")
	return title + " turn-in" if symbol == "?" else title

static func texture(symbol: String, tint: Color) -> Texture2D:
	if symbol == COMPLETE: return artwork(CLOSED_WAYPOINT)
	var index: int = BADGE_INDEX[tint]
	return artwork(index+1 if symbol == "?" and index < 6 else index)

static func artwork(index: int) -> AtlasTexture:
	if textures.has(index): return textures[index]
	var result := AtlasTexture.new()
	result.atlas = BADGE_ATLAS
	result.region = REGIONS[index]
	result.filter_clip = true
	textures[index] = result
	return result

static func badge(symbol: String, tint: Color, extent := 25) -> Icon:
	var icon := Icon.new()
	icon.symbol = symbol
	icon.tint = tint
	icon.texture = texture(symbol,tint)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2(extent,extent)
	if symbol == COMPLETE:
		var center := CenterContainer.new()
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.add_child(center)
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var tick := TextureRect.new()
		tick.texture = HUD.skin().get_icon("checked","CheckBox")
		tick.custom_minimum_size = Vector2.ONE * roundf(extent * 0.62)
		tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(tick)
	return icon

static func decision(reply: Button, romantic := false) -> void:
	attach(reply,"DecisionIndicator","!",ROMANCE if romantic else CRITICAL)
	reply.accessibility_name = ("Relationship decision. " if romantic else "Critical decision. ") + reply.text

static func quest(reply: Button, notice: Dictionary) -> void:
	attach(reply,"QuestIndicator",notice.symbol,notice.colour)
	reply.tooltip_text = notice.tip
	reply.accessibility_description = caption(notice.symbol,notice.colour) + ". " + notice.tip

static func attach(reply: Button, node_name: String, symbol: String, tint: Color) -> void:
	var icon := badge(symbol,tint)
	icon.name = node_name
	reply.add_child(icon)
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT,Control.PRESET_MODE_KEEP_SIZE)
	icon.offset_left -= 4
	icon.offset_right -= 4
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var style := reply.get_theme_stylebox(state).duplicate()
		style.set_content_margin(SIDE_RIGHT,maxf(33,style.get_margin(SIDE_RIGHT)))
		reply.add_theme_stylebox_override(state,style)
