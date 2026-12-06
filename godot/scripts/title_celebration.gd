extends Control
## A short ribbon and spark effect in the margins of the title receipt.

const COLOURS := [Color("#f3cd83"),Color("#c78249"),Color("#ae676e"),Color("#7ac0a6"),Color("#fae6bb")]
const MATCH_DURATION := 3.4

var elapsed := 0.0
var ribbons: Array[Dictionary] = []
var sparks: Array[Dictionary] = []

func begin(final_title: bool) -> void:
	name = "TitleCelebration"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for index in (68 if final_title else 32):
		var side := 1 if index % 2 else -1
		ribbons.append({"origin":Vector2(480+side*rng.randf_range(370,445),rng.randf_range(75,410)),
			"speed":rng.randf_range(25,135),"drift":rng.randf_range(-21,21),"phase":rng.randf_range(0,TAU),
			"delay":rng.randf_range(0,.65),"ink":COLOURS[index%COLOURS.size()]})
	if final_title:
		for index in 52:
			var side := 1 if index % 2 else -1
			var angle := rng.randf_range(0,TAU)
			sparks.append({"origin":Vector2(480+side*421,141 if side < 0 else 209),"ray":Vector2.from_angle(angle)*rng.randf_range(32,67),
				"delay":rng.randf_range(.15,.4)+(.47 if side > 0 else 0),"ink":COLOURS[index%COLOURS.size()]})
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= MATCH_DURATION:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	for ribbon in ribbons:
		var age: float = elapsed-ribbon.delay
		if age <= 0.0: continue
		var point: Vector2 = ribbon.origin+Vector2(ribbon.drift*age+sin(age*4.0+ribbon.phase)*9.0,
			ribbon.speed*age+18.0*age*age)
		if point.x > 108.0 and point.x < 851.0 and point.y > 51.0 and point.y < 543.0: continue
		var fade := minf(age*5.0,1.0-smoothstep(1.2,2.7,age))
		var width := 1.0+floorf(absf(cos(age*6.0+ribbon.phase))*3.0)
		draw_rect(Rect2(point.round(),Vector2(width,5.0)),Color(ribbon.ink,fade*.87))
	for spark in sparks:
		var age: float = (elapsed-spark.delay)/1.22
		if age <= 0.0 or age >= 1.0: continue
		var ink := Color(spark.ink,(1.0-age)*minf(age*8.0,1.0))
		var tip: Vector2 = spark.origin+spark.ray*sqrt(age)+Vector2(0,age*age*21.0)
		if tip.x > 108.0 and tip.x < 851.0: continue
		draw_line((tip-spark.ray.normalized()*6.0*(1.0-age)).round(),tip.round(),ink,2.0)
