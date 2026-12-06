extends Control

const ATLAS = preload("res://assets/art/pier_activity_sprites.png")
const WATER = preload("res://shaders/pier_water.gdshader")
const GULLS := [
	Rect2(110,125,292,251), Rect2(550,213,435,125), Rect2(1138,230,261,193)
]
const TRAWLER := Rect2(56,603,401,281)
const SKIFF := Rect2(574,711,392,171)
const DRIFT := Rect2(1074,770,408,124)
const GULL_PIVOTS := [Vector2(.68,.74),Vector2(.59,.56),Vector2(.64,.28)]
const GULL_WIDTHS := [.044,.060,.042]

var moving := true
var moonlit := false
var clock := 0.0
var water_material: ShaderMaterial

static func dress(picture: TextureRect, animate: bool, at_night: bool) -> void:
	var previous := picture.get_node_or_null("PierLife")
	if previous: previous.free()
	var material := ShaderMaterial.new()
	material.shader = WATER
	material.set_shader_parameter("moonlit",at_night)
	material.set_shader_parameter("moving",animate)
	picture.material = material
	var life := new()
	life.name = "PierLife"
	life.moonlit = at_night
	life.water_material = material
	life.moving = animate
	life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	life.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	life.clip_contents = true
	picture.add_child(life)
	life.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	life.resized.connect(life.queue_redraw)
	life.set_process(animate)

func _process(_delta: float) -> void:
	# Preserve the independent cycles when the player opens the book or casts.
	clock = Time.get_ticks_msec() / 1000.0
	water_material.set_shader_parameter("scenic_time",clock)
	queue_redraw()

func _draw() -> void:
	var picture := get_parent() as TextureRect
	if picture == null or picture.texture == null or size.x < 1 or size.y < 1: return
	var source := picture.texture.get_size()
	var cover := source * maxf(size.x / source.x,size.y / source.y)
	var origin := (size-cover) * .5
	if not moonlit and moving:
		for number in 4:
			gull(number,origin,cover)
	trawler(origin,cover)
	fishers(origin,cover)
	floating_wood(origin,cover)

func gull(index: int, origin: Vector2, cover: Vector2) -> void:
	var flight := [49.1,61.3,83.7,109.9][index] as float
	var along := fposmod(clock + [15.0,33.0,44.0,83.0][index],flight) / flight
	var direction := -1.0 if index % 2 == 0 else 1.0
	var x := lerpf(-.085,1.085,along if direction > 0 else 1.0-along)
	var height := [.085,.165,.222,.109][index] as float
	var wing := fposmod(clock * [4.0,3.7,4.4,3.9][index] + index*.6,4.0)
	var flapping := sin(along*TAU * (3 + index) + index*2) > .06
	var pose: int = [0,1,2,1][floori(wing)] if flapping else 1
	var y := height + .017*sin(along*TAU*1.4+index) + .008*sin(along*TAU*3.2)
	var scale := [1.02,.64,.37,.53][index] as float
	var body := origin + Vector2(x,y) * cover
	var wing_width: float = cover.x * GULL_WIDTHS[pose] * scale
	var pivot: Vector2 = GULL_PIVOTS[pose]
	if direction < 0: pivot.x = 1.0 - pivot.x
	draw_sprite(GULLS[pose],body,wing_width,pivot,0.0,direction < 0,Color(1,1,1,.84))

func trawler(origin: Vector2, cover: Vector2) -> void:
	var across := fposmod(clock+41.0,149.3) / 149.3
	var x := lerpf(.57,1.12,across)
	var visible := smoothstep(.57,.64,x)
	var hull := origin + Vector2(x,.411 + .0014*sin(clock*.87)) * cover
	var beam := .036 * cover.x
	var colour := Color(.68,.66,.83,visible) if moonlit else Color(.93,.79,.83,visible)
	draw_wake(hull,beam,.23*visible,clock*.32)
	draw_sprite(TRAWLER,hull,beam,Vector2(.50,.96),.008*sin(clock*.93),false,colour)
	if not moving: return
	for plume in 5:
		var rise := fposmod(clock*.37+plume*.216,1.0)
		var cloud := hull + Vector2(-beam*(.04 + rise*.76),-beam*(.41+rise*.42))
		draw_circle(cloud,beam*(.025+rise*.052),Color(.29,.22,.28,.18*(1.0-rise)*visible),false,1.0,true)

func fishers(origin: Vector2, cover: Vector2) -> void:
	var swing := .010*sin(clock*.054) + .002*sin(clock*.79)
	var hull := origin + Vector2(.71 + swing,.506 + .0027*sin(clock*1.49) + .001*sin(clock*2.11)) * cover
	var beam := .074 * cover.x
	var angle := .017*sin(clock*1.49+.4)
	var colour := Color(.62,.69,.91,.91) if moonlit else Color(.88,.77,.84,.91)
	draw_wake(hull,beam,.27,clock*.28)
	draw_sprite(SKIFF,hull,beam,Vector2(.5,.94),angle,false,colour)
	if not moving: return
	var cast := fposmod(clock+7.0,38.7)
	var tip := hull + Vector2(.044,-.0065)*cover
	if cast < 1.6:
		var line_shape := PackedVector2Array([hull + Vector2(.033,-.025)*cover,tip + Vector2(0,.025*sin(cast*PI/1.6))*cover,tip])
		draw_polyline(line_shape,Color(1.0,.9,.76,.41*sin(cast*PI/1.6)),maxf(1.0,cover.x*.001),true)
	if cast >= .85 and cast < 3.3:
		var pulse := (cast-.85) / 2.45
		draw_set_transform(tip,0.0,Vector2(1,.32))
		draw_arc(Vector2.ZERO,beam*(.025+pulse*.24),0,TAU,32,Color(1.0,.83,.66,.33*(1.0-pulse)),maxf(1,cover.x*.0013),true)
		draw_set_transform(Vector2.ZERO)

func floating_wood(origin: Vector2, cover: Vector2) -> void:
	var drift := fposmod(clock+67.0,191.6) / 191.6
	var x := lerpf(.30,1.10,drift)
	var opacity := smoothstep(.30,.40,x)
	var location := origin + Vector2(x,.63 + drift*.022 + .003*sin(clock*1.3+x*12.0))*cover
	draw_wake(location,.020*cover.x,.18*opacity,clock*.4)
	draw_sprite(DRIFT,location,.020*cover.x,Vector2(.50,.65),.06*sin(clock*.72),false,Color(.63,.55,.75,opacity) if moonlit else Color(.84,.64,.72,opacity))

func draw_wake(hull: Vector2, width: float, strength: float, phase: float) -> void:
	for row in 4:
		var slide := fposmod(phase+row*.245,1.0)
		var point := hull + Vector2(-slide*width*.21,(.025+row*.029)*width)
		var colour := Color(.73,.75,1.0,strength*(1.0-slide)) if moonlit else Color(1.0,.72,.48,strength*(1.0-slide))
		draw_line(point-Vector2(width*(.35+slide*.20),0),point+Vector2(width*.23,0),colour,maxf(1.0,width*.011),true)

func draw_sprite(region: Rect2, location: Vector2, width: float, pivot: Vector2, angle: float, flipped: bool, colour: Color) -> void:
	var extent := Vector2(width,width/region.size.aspect())
	var offset := -extent*pivot
	if flipped: offset.x = -(1.0-pivot.x)*extent.x
	draw_set_transform(location,angle,Vector2(-1,1) if flipped else Vector2.ONE)
	draw_texture_rect_region(ATLAS,Rect2(offset,extent),region,colour)
	draw_set_transform(Vector2.ZERO)
