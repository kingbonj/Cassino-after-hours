extends CanvasLayer

const NIB := preload("res://assets/cursors/nib.png")
const POINT := preload("res://assets/cursors/point.png")
const OPEN := preload("res://assets/cursors/open.png")
const GRIP := preload("res://assets/cursors/grip.png")
const MARQUEE := preload("res://assets/cursors/marquee.png")
const SHAPES := [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_DRAG]
var gesture := ""
var owner_id := 0

class ClickSpark extends Node2D:
	var phase := 0.0
	func _draw() -> void:
		for ray in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var p: Vector2 = ray * (4 + floorf(phase*7))
			draw_rect(Rect2(p,Vector2(2,2)),Color(1,.85,.52,1-phase))
			draw_rect(Rect2(p+ray,Vector2.ONE),Color(1,.98,.82,1-phase))

func _ready() -> void:
	layer = 120
	apply_shapes()
	get_window().window_input.connect(window_event)
	get_window().focus_exited.connect(end_grip)

func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		for shape in SHAPES: Input.set_custom_mouse_cursor(null,shape)

func apply_shapes() -> void:
	if DisplayServer.get_name() == "headless": return
	var textures := [NIB, POINT, OPEN]
	var tips := [Vector2(2,2),Vector2(2,2),Vector2(11,3)]
	for i in SHAPES.size():
		if gesture == "grab":
			Input.set_custom_mouse_cursor(GRIP,SHAPES[i],Vector2(3,11))
		elif gesture == "area":
			Input.set_custom_mouse_cursor(MARQUEE,SHAPES[i],Vector2(9,8))
		else:
			Input.set_custom_mouse_cursor(textures[i],SHAPES[i],tips[i])

func grip(kind: String, source: Node) -> void:
	owner_id = source.get_instance_id()
	if gesture == kind: return
	gesture = kind
	apply_shapes()

func release(source: Node) -> void:
	if owner_id == source.get_instance_id(): end_grip()

func end_grip() -> void:
	if gesture.is_empty(): return
	owner_id = 0
	gesture = ""
	apply_shapes()

func window_event(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		end_grip()
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if not event.pressed:
		end_grip()
		return
	var hovered := get_viewport().gui_get_hovered_control()
	while hovered:
		if hovered is BaseButton:
			if not hovered.disabled and hovered.mouse_default_cursor_shape == Control.CURSOR_DRAG:
				grip("grab",hovered)
			break
		hovered = hovered.get_parent_control()
	var front := get_tree().get_first_node_in_group("game_front")
	if front and (front.observing_scenery or not front.settings.values.motion): return
	var spark := ClickSpark.new()
	add_child(spark)
	# Keep the spark in the same canvas coordinates as the controls at every window scale.
	spark.position = get_viewport().get_mouse_position()
	var burst := spark.create_tween()
	burst.tween_method(func(p: float):
		spark.phase = p
		spark.queue_redraw(),0.0,1.0,.18)
	burst.tween_callback(spark.queue_free)
