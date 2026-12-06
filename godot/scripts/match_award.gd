extends Control

const PAPER := Color("#fae9c9")
const INKS := [Color("#ffc766"),Color("#d3dbe4"),Color("#e0a681"),Color("#a2a0a9")]
const FILES := ["gold","silver","bronze","gunmetal"]
const MEDALS_ROOT := "res://assets/art/medals/"
const VERDICTS := {"win": "CONGRATULATIONS!", "loss": "BETTER LUCK NEXT TIME!", "tie": "HONOURS SHARED!", "advance": "YOU ADVANCE!", "scheduled": "FIXTURE FILED!"}
const PIXEL = preload("res://assets/art/CassinoPixel.ttf")
const HUD = preload("res://scripts/brass_hud.gd")
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")

var outcome: String
var accent: Color
var progress := 1.0
var medal: Texture2D
var placement := 1

func setup(result: String, caption: String, area: Rect2, reduced: bool, place: int, names := {}, game = null) -> void:
	name = "MatchAward"
	outcome = result
	placement = clampi(place,1,4)
	accent = INKS[placement-1]
	medal = load(MEDALS_ROOT+FILES[placement-1]+".png")
	position = area.position
	size = area.size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.position = Vector2(92, 3)
	copy.size = Vector2(size.x-106,size.y-6)
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.add_theme_constant_override("separation",0)
	add_child(copy)
	for primary in [true,false]:
		if not primary and not names.is_empty():
			Emphasis.paragraph(copy,caption,PAPER,names,16,[],game)
			continue
		var line := Label.new()
		line.text = VERDICTS[result] if primary else caption
		line.add_theme_font_override("font",PIXEL)
		line.add_theme_font_size_override("font_size",27 if primary else FrontSettings.reading_size(16))
		line.add_theme_color_override("font_color",accent if primary else PAPER)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.add_child(line)
	if reduced: return
	copy.modulate.a = 0
	var reveal := create_tween().set_parallel()
	reveal.tween_method(set_progress, 0.0, 1.0, .72)
	reveal.tween_property(copy,"modulate:a",1.0,.30).set_delay(.12)
	reveal.tween_property(copy,"position:x",92,.26).from(101).set_delay(.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	set_progress(0)

func set_progress(value: float) -> void:
	progress = value
	queue_redraw()

func _draw() -> void:
	if outcome.is_empty(): return
	draw_style_box(HUD.frame(HUD.LACQUER,accent),Rect2(Vector2.ZERO,size))
	draw_line(Vector2(79,8),Vector2(79,size.y-8),Color(accent,.4))
	var stamp := smoothstep(0.0,.47,progress)
	var centre := Vector2(40, floorf(size.y/2)-3)
	draw_set_transform(centre + Vector2(0,roundf((1.0-stamp)*-12)),0,Vector2.ONE*(.78+.22*stamp))
	if medal:
		draw_texture_rect(medal,Rect2(-29,-31,58,62),false)
	if progress > .44 and progress < 1:
		draw_set_transform(centre,0,Vector2.ONE)
		var glint := sin((progress-.44)/.56*PI)
		var p := Vector2(13,-14)
		draw_line(p-Vector2(6*glint,0),p+Vector2(6*glint,0),PAPER,2)
		draw_line(p-Vector2(0,6*glint),p+Vector2(0,6*glint),PAPER,2)


# Count seats strictly ahead so equal totals share a medal. Disqualified
# entries always finish behind every eligible entrant.
static func rank_at(entries: Array, seat: int) -> int:
	var player: Dictionary = {}
	for row in entries:
		if row.seat == seat: player = row
	if player.is_empty(): return 1
	if player.get("dq",false): return entries.size()
	var ahead := 0
	for row in entries:
		if not row.get("dq",false) and row.score > player.score: ahead += 1
	return 1+ahead
