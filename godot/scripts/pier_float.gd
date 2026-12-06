extends Node2D

# All positions are in the pier's 960 x 600 design space.
const WATER := [Vector2(431,365),Vector2(748,300),Vector2(605,350)]
const LINE_END := Vector2(223,423)
var target: Vector2
var biting := false
var moving := true
var elapsed := 0.0

func present(zone: int, hooked: bool, animate: bool) -> void:
	target = WATER[zone]
	biting = hooked
	moving = animate
	set_process(moving)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	var cast := 1.0 if biting or not moving else minf(elapsed/.58,1.0)
	var cork := LINE_END.lerp(target,cast)
	cork.y -= sin(cast*PI)*52
	var swell := sin(elapsed*2.2)
	cork.y += swell*1.7
	if biting:
		# The cork ducks twice on the initial tug, then holds low in the water.
		var tug := exp(-elapsed*1.6)*sin(elapsed*10.0) if moving else 0.0
		cork.y += 4.0 + 5.0*tug
	var middle := LINE_END.lerp(cork,.58)
	middle.y += 7
	draw_polyline(PackedVector2Array([LINE_END,middle,cork]),Color("#e9dcc180"),1,true)
	draw_line(cork+Vector2(0,-6 if not biting else -3),cork,Color("#b84c35"),3,true)
	draw_line(cork,cork+Vector2(0,2),Color.IVORY,3,true)
	if cast < 1: return
	var cycle := fmod(elapsed*.55,1.0) if moving else .4
	var radius := (5.0+cycle*13.0) if biting else (3.0+cycle*6.0)
	draw_set_transform(cork+Vector2(0,2),0,Vector2(1,.24))
	draw_arc(Vector2.ZERO,radius,0,TAU,28,Color(1,.91,.77,.56*(1-cycle)),1,true)
	if biting:
		var inner := fmod(cycle+.5,1.0)
		draw_arc(Vector2.ZERO,4.0+inner*14.0,0,TAU,28,Color(1,.91,.77,.40*(1-inner)),1,true)
