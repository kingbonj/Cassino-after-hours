extends Node2D

# Input, card bounds and the selection box use the table control’s coordinates.
const INK := Color("#172b34")
const EDGE := Color("#76ffdb")

class Mark extends Control:
	func _draw() -> void:
		var bounds := Rect2(Vector2.ZERO, (get_parent() as Control).size)
		draw_rect(bounds.grow(-2), INK, false, 4)
		draw_rect(bounds.grow(-3), EDGE, false, 2)
		var side := clampf(bounds.size.x * .37, 10, 21)
		var badge := Rect2(bounds.end - Vector2(side + 2, side + 2), Vector2(side, side))
		draw_rect(badge, INK)
		var p := badge.position
		draw_polyline(PackedVector2Array([p + Vector2(.17,.50)*side, p + Vector2(.4,.73)*side, p + Vector2(.83,.23)*side]), EDGE, maxf(2,side*.16))

static func mark(button: Button, chosen: bool) -> void:
	button.mouse_default_cursor_shape = Control.CURSOR_DRAG
	var marker := Mark.new()
	marker.name = "SelectionMark"
	button.add_child(marker)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_marked(button, chosen)

static func set_marked(button: Button, chosen: bool) -> void:
	button.get_node("SelectionMark").visible = chosen
	button.accessibility_name = button.accessibility_name.trim_suffix(" · Selected") + (" · Selected" if chosen else "")

var cards: Array
var buttons: Array
var initial: Array
var preview: Array
var enabled: Callable
var commit: Callable
var area: Rect2
var tracking := false
var dragging := false
var box_select := false
var removing := false
var origin: Vector2
var last: Vector2
var first := -1
var hand_targets: Dictionary = {}
var held: Button
var held_position: Vector2
var held_depth := 0

func register_hand(button: Button, choose_targets: Callable) -> void:
	hand_targets[button] = choose_targets

func release_hand() -> void:
	if is_instance_valid(held):
		held.position = held_position
		held.z_index = held_depth
	held = null

func setup(parent: Control, region: Rect2, items: Array, views: Array, selection: Array, can_start: Callable, apply: Callable) -> void:
	parent.add_child(self)
	transform = Transform2D.IDENTITY
	area = region
	cards = items
	buttons = views
	initial = selection.duplicate()
	enabled = can_start
	commit = apply
	var window := get_window()
	if window != null:
		window.focus_exited.connect(cancel)

func _exit_tree() -> void:
	release_hand()
	get_node("/root/MouseCursor").release(self)

func cancel() -> void:
	if tracking:
		tracking = false
		release_hand()
		get_node("/root/MouseCursor").release(self)
		show_selection(initial)
		queue_redraw()

func show_selection(value: Array) -> void:
	for i in cards.size():
		buttons[i].get_node("SelectionMark").visible = value.has(cards[i])

func _draw() -> void:
	if tracking and dragging and box_select:
		draw_set_transform_matrix(get_global_transform().affine_inverse() * get_parent().get_global_transform())
		var rect := Rect2(origin, last - origin).abs().intersection(area)
		draw_rect(rect, Color(EDGE, .12))
		draw_rect(rect, EDGE, false, 1.5)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not enabled.call():
		cancel()
		return
	if tracking and event.is_action_pressed("ui_cancel"):
		cancel()
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventMouseMotion and not event is InputEventMouseButton:
		return
	if event is InputEventMouseMotion and not tracking: return
	var point: Vector2 = get_parent().make_input_local(event).position
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			if not area.has_point(point):
				for button: Button in hand_targets:
					if not button.disabled and Rect2(Vector2.ZERO,button.size).has_point(button.make_input_local(event).position):
						held = button
						held_position = held.position
						held_depth = held.z_index
						break
				if held == null: return
			first = -1
			for i in buttons.size():
				if buttons[i].get_rect().has_point(point):
					first = i
					break
			origin = point
			last = point
			preview = initial.duplicate()
			box_select = first < 0 and held == null
			removing = first >= 0 and initial.has(cards[first])
			dragging = false
			tracking = true
			if not box_select: get_node("/root/MouseCursor").grip("grab",self)
		elif tracking:
			update_drag(point)
			tracking = false
			get_node("/root/MouseCursor").release(self)
			get_viewport().set_input_as_handled()
			if held != null:
				var button := held
				release_hand()
				if dragging and area.has_point(point):
					var on_card := buttons.any(func(target): return target.get_rect().has_point(point))
					hand_targets[button].call(preview if on_card else [])
				elif not dragging and Rect2(Vector2.ZERO,button.size).has_point(button.make_input_local(event).position):
					button.grab_focus()
					button.pressed.emit()
				else:
					show_selection(initial)
			elif dragging:
				commit.call(preview)
			elif first >= 0 and buttons[first].get_rect().has_point(point):
				paint(first)
				commit.call(preview)
			else:
				queue_redraw()
			return
		else:
			return
	elif tracking:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			cancel()
			return
		update_drag(point)
	else:
		return
	get_viewport().set_input_as_handled()

func update_drag(point: Vector2) -> void:
	if not dragging and origin.distance_to(point) < 4:
		return
	if not dragging and box_select: get_node("/root/MouseCursor").grip("area",self)
	if held != null:
		held.position = held_position + point - origin
		held.z_index = 2
	dragging = true
	if box_select:
		preview = initial.duplicate()
	var box := Rect2(origin, point - origin).abs()
	for i in buttons.size():
		var rect: Rect2 = buttons[i].get_rect()
		if box_select:
			if box.intersects(rect, true):
				paint(i)
		elif crosses(rect, last, point):
			paint(i)
	last = point
	show_selection(preview)
	if box_select: queue_redraw()

func paint(index: int) -> void:
	if removing:
		preview.erase(cards[index])
	elif not preview.has(cards[index]):
		preview.append(cards[index])

static func crosses(rect: Rect2, a: Vector2, b: Vector2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var top_right := Vector2(rect.end.x, rect.position.y)
	var bottom_left := Vector2(rect.position.x, rect.end.y)
	var corners := [rect.position, top_right, rect.end, bottom_left]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4]) != null:
			return true
	return false
