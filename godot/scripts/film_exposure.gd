extends Control

# Weather and water cover the landscape as its aspect ratio changes.
var scene := ""
var seconds := 0.0

func stage(key: String, enabled: bool) -> void:
	scene = key
	seconds = 0.0 if enabled else 3.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(enabled)
	queue_redraw()

func _process(delta: float) -> void:
	seconds += delta
	queue_redraw()

func _draw() -> void:
	var progress := smoothstep(.2,2.8,seconds)
	draw_set_transform(Vector2.ZERO,0,size / Vector2(900,349))
	if scene in ["Drowned","Daybreak"]:
		var height := lerpf(294,210,progress) if scene == "Drowned" else lerpf(240,339,progress)
		var water := PackedVector2Array([Vector2(0,349)])
		for x in range(0,901,10):
			water.append(Vector2(x,height+3*sin(x*.024+seconds*1.8)))
		water.append(Vector2(900,349))
		draw_colored_polygon(water,Color("#204354c8"))
		for i in 16:
			var x := fposmod(i*61+seconds*6,900)
			draw_line(Vector2(x,height+6+i%3*4),Vector2(x+14,height+6+i%3*4),Color("#b0c9c28a"),1)
	elif scene in ["arrival1","arrival5","close8","arrival9"]:
		for i in 75:
			var point := Vector2(fposmod(i*137-seconds*32,904),fposmod(i*83+seconds*172,361)-8)
			draw_line(point,point+Vector2(-2,7),Color("#d4d9de48"),1)
