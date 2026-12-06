extends Control

# Mid-distance objects pass between the painted skyline and the passenger.
var mode: String
var progress := 0.0

func _draw() -> void:
	var w := size.x
	var h := size.y
	var iron := Color("#151b29")
	var rim := Color("#414555")
	if mode == "lift":
		# Landings and their undersides pass down the cage on the ascent.
		var y := (fposmod(progress*3.0+.33,1.0)*1.25-.15)*h
		draw_rect(Rect2(0,y,w,5),rim)
		draw_rect(Rect2(0,y+5,w,9),iron)
		for x in [0.04,0.94]:
			draw_line(Vector2(x*w,y+9),Vector2(x*w+23,y+36),iron,4)
	elif mode == "train":
		var x := (1.15-fposmod(progress*2.1+.11,1.0)*1.45)*w
		draw_line(Vector2(x,0),Vector2(x,h),iron,9)
		draw_line(Vector2(x,h*.32),Vector2(x+w*.16,0),iron,6)
		draw_line(Vector2(x+5,0),Vector2(x+5,h),rim,2)
	elif mode in ["cab","bus","cycle","hansom"]:
		# A kerbside lamp overtakes the distant buildings as the vehicle passes.
		var x := (1.2-fposmod(progress*1.25+.09,1.0)*1.5)*w
		var y := h*.32
		draw_rect(Rect2(x-2,y+12,4,h),iron)
		draw_colored_polygon(PackedVector2Array([Vector2(x-8,y-1),Vector2(x+8,y-1),Vector2(x+5,y+14),Vector2(x-5,y+14)]),iron)
		draw_rect(Rect2(x-4,y+2,8,8),Color("#ffce86"))
		draw_line(Vector2(x,y-5),Vector2(x,y+13),iron,2)
