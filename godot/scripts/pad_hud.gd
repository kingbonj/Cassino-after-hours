extends Control

const HUD = preload("res://scripts/brass_hud.gd")
const PIXEL = preload("res://assets/art/CassinoPixel.ttf")
const GOLD := Color("#ffda91")
var family := "generic"
var focus_box := Rect2()
var action := "Choose"
var table_zones := false
var scrolling := false
var raw_bindings := {}
var brand := {"xbox":"Xbox","ps":"PlayStation","generic":"Gamepad"}

func icon(at: Vector2, key: int) -> void:
	var ink := Color("#f4ebdd")
	if not raw_bindings.is_empty():
		draw_string(ThemeDB.fallback_font,at+Vector2(-12,5),str(int(raw_bindings.find_key(key if raw_bindings.values().has(key) else JOY_BUTTON_B))+1),HORIZONTAL_ALIGNMENT_CENTER,24,15,GOLD)
	elif family == "generic":
		for i in 4:
			var offset: Vector2 = [Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.UP][i] * 6
			draw_circle(at+offset,3.6,ink if i == key else Color("#726a71"))
	elif family == "ps":
		match key:
			0:
				draw_line(at-Vector2(5,5),at+Vector2(5,5),Color("#a7c9ff"),2)
				draw_line(at+Vector2(5,-5),at+Vector2(-5,5),Color("#a7c9ff"),2)
			1: draw_arc(at,6,0,TAU,24,Color("#ffa59b"),2,true)
			3: draw_polyline(PackedVector2Array([at+Vector2(0,-7),at+Vector2(7,6),at+Vector2(-7,6),at+Vector2(0,-7)]),Color("#91dcc4"),2,true)
			2: draw_rect(Rect2(at-Vector2(6,6),Vector2(12,12)),Color("#efb8df"),false,2)
	else:
		draw_circle(at,9,[Color("#438859"),Color("#ac463e"),Color("#347bb6"),Color("#99721e")][key])
		draw_string(ThemeDB.fallback_font,at+Vector2(-9,5),["A","B","X","Y"][key],HORIZONTAL_ALIGNMENT_CENTER,18,13,Color.WHITE)

func _draw() -> void:
	if focus_box.has_area():
		draw_rect(focus_box.grow(2),Color("#1c1424"),false,4)
		draw_rect(focus_box.grow(2),HUD.TEAL,false,2)
	var y := size.y-16
	draw_rect(Rect2(0,y-16,size.x,32),HUD.WALNUT)
	draw_rect(Rect2(0,y-16,size.x,1),HUD.BRONZE)
	var x := (size.x-930)*0.5
	var font := PIXEL
	icon(Vector2(x+12,y),0)
	var chosen := TextLine.new()
	chosen.add_string(action,font,15)
	chosen.width = 218
	chosen.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	chosen.draw(get_canvas_item(),Vector2(x+28,y+5-chosen.get_line_ascent()))
	icon(Vector2(x+261,y),1)
	draw_string(font,Vector2(x+276,y+5),"Back",HORIZONTAL_ALIGNMENT_LEFT,-1,15)
	icon(Vector2(x+338,y),2)
	draw_string(font,Vector2(x+354,y+5),"Hold: inspect" if not raw_bindings.is_empty() and JOY_BUTTON_X not in raw_bindings.values() else "Inspect",HORIZONTAL_ALIGNMENT_LEFT,-1,15)
	var shoulders := "L1 / R1" if family == "ps" else "LB / RB" if family == "xbox" else "Shoulders"
	var cycling := shoulders+"  Previous / next"
	if not raw_bindings.is_empty():
		var next := int(raw_bindings.find_key(JOY_BUTTON_RIGHT_SHOULDER))+1
		cycling = "%d  Next control" % next
		if JOY_BUTTON_LEFT_SHOULDER in raw_bindings.values():
			cycling = "%d / %d  Previous / next" % [int(raw_bindings.find_key(JOY_BUTTON_LEFT_SHOULDER))+1,next]
	draw_string(font,Vector2(x+443,y+5),cycling,HORIZONTAL_ALIGNMENT_LEFT,-1,15)
	if table_zones:
		icon(Vector2(x+660,y),3)
		draw_string(font,Vector2(x+674,y+5),"Hand / felt / play",HORIZONTAL_ALIGNMENT_LEFT,-1,15)
	else:
		draw_string(font,Vector2(x+653,y+5),"Right stick  Scroll" if scrolling else "D-pad / stick  Move",HORIZONTAL_ALIGNMENT_LEFT,-1,15)
	draw_string(font,Vector2(x+815,y+5),brand[family],HORIZONTAL_ALIGNMENT_RIGHT,110,15,GOLD)
