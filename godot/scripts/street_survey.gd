extends TextureRect

signal camera_changed

const Wayfinding = preload("res://scripts/map_wayfinding.gd")
const Badges = preload("res://scripts/quest_indicators.gd")
const BRASS := Color("#efbd71")
const SHADOW := Color("#111720")
const ZOOM_STEPS := [1.0,1.25,1.5,1.8,2.15]
const KEY_PAN := 48.0
const PINCH_STEP := 0.17

# The artwork and the street addresses use the same survey coordinates.
var pins: Dictionary = {}
var pan := Vector2.ZERO
var footer_height := 0.0
var visible_area := Rect2()
var magnification := 1.0
var tracker: Control
var dock: Control
var footer_controls: Array[Control] = []
var clearance_zoom := 0.0
var dock_zoom := 0.0
var selected_marker: Control
var waypoint: Control
var waypoint_origin: Control
var route_points := PackedVector2Array()
var wayfinding: Node2D
var roads: Wayfinding
var zoom_step := 0
var manual_view := false
var drag_button := MOUSE_BUTTON_NONE
var pinch_change := 0.0
var last_pinch := 0
const HEADER := 59.0

func configure(markers: Array) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tooltip_text = "Drag to pan. Scroll or press + and − to zoom. Press 0 to reset the view."
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	wayfinding = Node2D.new()
	wayfinding.name = "MapWayfinding"
	wayfinding.draw.connect(draw_wayfinding)
	add_child(wayfinding)
	for marker: Control in markers:
		pins[marker] = marker.position
		if marker is BaseButton:
			marker.focus_entered.connect(reveal.bind(marker))
			marker.focus_exited.connect(refresh_labels,CONNECT_DEFERRED)
			marker.mouse_entered.connect(refresh_labels,CONNECT_DEFERRED)
			marker.mouse_exited.connect(refresh_labels,CONNECT_DEFERRED)
	get_viewport().size_changed.connect(fit_with_tracker,CONNECT_DEFERRED)
	fit_with_tracker()
	var focused := get_viewport().gui_get_focus_owner()
	if pins.has(focused): reveal(focused)

func watch_footer(controls: Array) -> void:
	footer_controls.assign(controls)
	for control in footer_controls:
		control.item_rect_changed.connect(avoid_footer,CONNECT_DEFERRED)
	avoid_footer()

func footer_bounds() -> Rect2:
	var blocked := Rect2()
	for control in footer_controls:
		if not is_instance_valid(control) or not control.is_visible_in_tree(): continue
		blocked = blocked.merge(control.get_rect()) if blocked.has_area() else control.get_rect()
	return blocked

func avoid_footer() -> void:
	if not is_inside_tree() or not visible_area.has_area() or manual_view: return
	if is_instance_valid(selected_marker):
		reveal(selected_marker)
		return
	var blocked := footer_bounds()
	if not blocked.has_area(): return
	blocked = blocked.grow(4)
	var shift := 0.0
	var northern_edge := INF
	var tracker_limit := -INF
	var tracked_bounds := tracker.get_rect().grow(1) if is_instance_valid(tracker) and tracker.is_visible_in_tree() else Rect2()
	for marker: Control in pins:
		var box := Rect2(marker.position,marker.size*magnification)
		northern_edge = minf(northern_edge,box.position.y)
		if blocked.intersects(box): shift = minf(shift,blocked.position.y-box.end.y)
		if tracked_bounds.has_area() and box.position.x < tracked_bounds.end.x and box.end.x > tracked_bounds.position.x and box.end.y > tracked_bounds.position.y:
			tracker_limit = maxf(tracker_limit,tracked_bounds.end.y-box.position.y)
	if shift == 0.0: return
	# On a wide viewport there is room to pan up. On narrower screens,
	# don't zoom or push the upper streets into the header merely to
	# expose an unselected address. Focusing an address reframes it.
	var header_limit := visible_area.position.y + HEADER + 4 - northern_edge
	pan.y += clampf(shift,minf(0.0,maxf(header_limit,tracker_limit)),0.0)
	fit()

func watch_dock(panel: Control) -> void:
	if dock == panel: return
	if is_instance_valid(dock):
		dock.item_rect_changed.disconnect(reveal_selection)
		dock.visibility_changed.disconnect(reveal_selection)
	dock = panel
	if dock:
		dock.item_rect_changed.connect(reveal_selection,CONNECT_DEFERRED)
		dock.visibility_changed.connect(reveal_selection,CONNECT_DEFERRED)
	else:
		dock_zoom = 0.0
	reveal_selection()

func reveal_selection() -> void:
	if not is_inside_tree(): return
	if is_instance_valid(selected_marker) and not manual_view: reveal(selected_marker)
	else:
		fit()
		avoid_footer()

func select_marker(marker: Control) -> void:
	if selected_marker != marker: dock_zoom = 0.0
	selected_marker = marker
	if wayfinding: wayfinding.queue_redraw()
	if is_instance_valid(marker): reveal(marker)
	else: reveal_selection()

func ground(marker: Control) -> Vector2:
	var inset: Vector2 = marker.get_meta("map_ground",Vector2(marker.size.x*.5,marker.size.y-3))
	return pins[marker] + inset

func set_waypoint(origin: Control, destination: Control) -> void:
	var changed := waypoint != destination
	waypoint = destination if pins.has(destination) else null
	waypoint_origin = origin if pins.has(origin) else null
	route_points.clear()
	if waypoint_origin and waypoint and waypoint != waypoint_origin:
		if not roads: roads = Wayfinding.new()
		route_points = roads.route(ground(waypoint_origin).round(),ground(waypoint).round())
	if wayfinding: wayfinding.queue_redraw()
	if changed and waypoint and not is_instance_valid(selected_marker):
		reveal(waypoint)
		avoid_tracker()
	else: refresh_labels()

func draw_wayfinding() -> void:
	var progress := 0.0
	for index in range(1,route_points.size()):
		var start := route_points[index-1]
		var end := route_points[index]
		var distance := start.distance_to(end)
		if distance <= .01: continue
		var along := start.direction_to(end)
		var position_on_segment := 0.0
		while position_on_segment < distance:
			var dash_position := fposmod(progress + position_on_segment,11.0)
			var length := minf(distance-position_on_segment,6.0-dash_position if dash_position < 6.0 else 11.0-dash_position)
			if length < .001: length = .001
			if dash_position < 6.0:
				var a := (start + along * position_on_segment).round()
				var b := (start + along * (position_on_segment + length)).round()
				wayfinding.draw_line(a,b,SHADOW,4.0)
				wayfinding.draw_line(a,b,BRASS,2.0)
			position_on_segment += length
		progress += distance
	if is_instance_valid(waypoint_origin):
		var at := ground(waypoint_origin).round() + Vector2(-25,6)
		wayfinding.draw_texture_rect(Badges.artwork(Badges.HOME),Rect2(at-Vector2(11,11),Vector2(22,22)),false)
	if is_instance_valid(waypoint):
		var point := ground(waypoint).round() + Vector2(0,5)
		var index := Badges.CLOSED_WAYPOINT if waypoint.get_meta("map_closed",false) else Badges.WAYPOINT
		wayfinding.draw_texture_rect(Badges.artwork(index),Rect2(point-Vector2(10,10),Vector2(20,20)),false)
	if is_instance_valid(selected_marker):
		var foot := ground(selected_marker).round() + Vector2(0,7)
		var span := roundf(selected_marker.size.x * .43)
		for side: int in [-1,1]:
			var corner := foot + Vector2(side * span,0)
			var bracket := PackedVector2Array([corner + Vector2(0,-9),corner,corner + Vector2(-side*12,0)])
			wayfinding.draw_polyline(bracket,SHADOW,4.0)
			wayfinding.draw_polyline(bracket,BRASS,2.0)

func watch_tracker(panel: Control) -> void:
	if is_instance_valid(tracker) and tracker == panel: return
	if is_instance_valid(tracker):
		tracker.item_rect_changed.disconnect(fit_with_tracker)
		tracker.visibility_changed.disconnect(fit_with_tracker)
	tracker = panel
	if tracker:
		tracker.item_rect_changed.connect(fit_with_tracker,CONNECT_DEFERRED)
		tracker.visibility_changed.connect(fit_with_tracker,CONNECT_DEFERRED)
	fit_with_tracker()

func fit_with_tracker() -> void:
	if not is_inside_tree(): return
	if manual_view:
		fit()
		return
	clearance_zoom = 0.0
	dock_zoom = 0.0
	fit()
	avoid_tracker()
	if is_instance_valid(selected_marker): reveal(selected_marker)
	else: avoid_footer()

func fit() -> void:
	if not is_inside_tree(): return
	var canvas := get_parent_control()
	var old_area := visible_area
	var old_centre := (old_area.get_center()-position)/magnification
	visible_area = canvas.get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	magnification = camera_magnification()
	var overflow := camera_overflow(magnification)
	if not old_area.is_equal_approx(visible_area):
		pan = (size*.5-old_centre)*magnification if manual_view and old_area.has_area() else Vector2(0,overflow.y)
	var covered_top := HEADER if is_instance_valid(tracker) and tracker.is_visible_in_tree() else 0.0
	pan = pan.clamp(-overflow - Vector2(0,0 if manual_view else footer_height),overflow + Vector2(0,0 if manual_view else covered_top))
	position = visible_area.get_center() - size * magnification * .5 + pan
	scale = Vector2.ONE * magnification
	for marker: Control in pins:
		marker.position = position + Vector2(pins[marker]) * magnification
		marker.scale = scale
	refresh_labels()

func camera_magnification() -> float:
	var cover := maxf(visible_area.size.x / size.x,visible_area.size.y / size.y)
	return maxf(maxf(clearance_zoom,dock_zoom),cover * ZOOM_STEPS[zoom_step])

func camera_overflow(at_magnification: float) -> Vector2:
	return (size * at_magnification - visible_area.size).max(Vector2.ZERO) * .5

func zoom_level() -> int:
	return roundi(100.0 * ZOOM_STEPS[zoom_step])

func can_zoom(steps: int) -> bool:
	return clampi(zoom_step+steps,0,ZOOM_STEPS.size()-1) != zoom_step

func zoom_by(steps: int) -> void:
	var anchor := visible_area.get_center()
	if is_instance_valid(selected_marker):
		var target := selected_marker.position + selected_marker.size*magnification*.5
		if map_pointer_area(target): anchor = target
	zoom_at(steps,anchor)

func zoom_at(steps: int, anchor: Vector2) -> void:
	if not can_zoom(steps) or not visible_area.has_area(): return
	var coordinate := (anchor-position)/magnification
	zoom_step = clampi(zoom_step+steps,0,ZOOM_STEPS.size()-1)
	manual_view = true
	clearance_zoom = 0.0
	dock_zoom = 0.0
	pan = anchor-visible_area.get_center()+(size*.5-coordinate)*camera_magnification()
	fit()
	camera_changed.emit()

func reset_view() -> void:
	zoom_step = 0
	manual_view = false
	clearance_zoom = 0.0
	dock_zoom = 0.0
	pan = Vector2(0,camera_overflow(camera_magnification()).y)
	fit_with_tracker()
	camera_changed.emit()

func camera_state() -> Dictionary:
	return {"step":zoom_step,"manual":manual_view,"centre":(visible_area.get_center()-position)/magnification}

func restore_camera(state: Dictionary) -> void:
	if state.is_empty() or not visible_area.has_area(): return
	zoom_step = clampi(state.get("step",0),0,ZOOM_STEPS.size()-1)
	manual_view = state.get("manual",false)
	if manual_view:
		clearance_zoom = 0.0
		dock_zoom = 0.0
	var centre: Vector2 = state.get("centre",size*.5)
	pan = (size*.5-centre)*camera_magnification()
	fit()
	camera_changed.emit()

func pan_view(delta: Vector2) -> void:
	if delta.is_zero_approx() or not visible_area.has_area(): return
	var current_pan := pan
	var centre := (visible_area.get_center()-position)/magnification
	clearance_zoom = 0.0
	dock_zoom = 0.0
	var next_magnification := camera_magnification()
	var overflow := camera_overflow(next_magnification)
	pan = ((size*.5-centre)*next_magnification+delta).clamp(-overflow,overflow)
	if pan.is_equal_approx(current_pan) and is_equal_approx(next_magnification,magnification): return
	manual_view = true
	fit()
	camera_changed.emit()

func map_pointer_area(point: Vector2) -> bool:
	return visible_area.grow_individual(0,-HEADER,0,0).has_point(point) \
		and (not is_instance_valid(dock) or not dock.get_rect().has_point(point)) \
		and (not is_instance_valid(tracker) or not tracker.is_visible_in_tree() or not tracker.get_rect().has_point(point)) \
		and not footer_bounds().has_point(point)

func accepts_camera_input() -> bool:
	return is_inside_tree() and is_visible_in_tree() and visible_area.has_area() and not get_parent_control().has_node("CampaignJournal")

func refresh_labels() -> void:
	if not is_inside_tree(): return
	var ordered := pins.keys().filter(func(marker): return marker is BaseButton)
	ordered.sort_custom(func(a: BaseButton,b: BaseButton): return label_priority(a) > label_priority(b))
	var labels: Array[Rect2] = []
	var readable := visible_area.grow_individual(-4,-HEADER-3,-4,-footer_height)
	for marker: BaseButton in ordered:
		var caption: Label = marker.get_meta("map_caption") if marker.has_meta("map_caption") else marker.get_node_or_null("MapCaption")
		if not caption: continue
		var bounds := Rect2(marker.position + caption.position*magnification,caption.size.max(caption.get_combined_minimum_size())*magnification)
		var fits := readable.encloses(bounds)
		if is_instance_valid(tracker) and tracker.is_visible_in_tree(): fits = fits and not tracker.get_rect().intersects(bounds)
		if is_instance_valid(dock) and dock.is_visible_in_tree(): fits = fits and not dock.get_rect().intersects(bounds)
		if fits and ordered.size() > 10 and label_priority(marker) == 0 and is_instance_valid(selected_marker):
			fits = Vector2(pins[marker]).distance_squared_to(pins[selected_marker]) < 276.0 * 276.0
		caption.visible = fits and not labels.any(func(other: Rect2): return other.intersects(bounds))
		if caption.visible: labels.append(bounds.grow(2))

func label_priority(marker: BaseButton) -> int:
	if marker == selected_marker: return 6
	if marker.has_focus() or marker.is_hovered(): return 5
	if marker == waypoint: return 4
	return marker.get_meta("map_label_priority",0)

func avoid_tracker(target: Control = null) -> void:
	if not is_instance_valid(tracker) or not tracker.is_visible_in_tree(): return
	var blocked := tracker.get_rect().grow(5)
	var obstructed: Control
	for marker: Control in ([target] if target else pins.keys()):
		if not blocked.intersects(Rect2(marker.position,marker.size*magnification)): continue
		if not obstructed or marker.position.y < obstructed.position.y: obstructed = marker
	if not obstructed: return
	# Keep the chart full-bleed while allowing its topmost overlapping pin
	# to come down past the tracker. Use existing pan space before zooming.
	var source_y: float = pins[obstructed].y
	if source_y <= 0.0: return
	var required_zoom := (blocked.end.y - visible_area.position.y - HEADER) / source_y
	if required_zoom > magnification:
		clearance_zoom = required_zoom
		fit()
	pan.y += maxf(0.0,blocked.end.y - obstructed.position.y)
	fit()

func reveal(marker: Control) -> void:
	var footer := footer_bounds()
	var bottom := maxf(footer_height,visible_area.end.y - footer.position.y if footer.has_area() else 0.0)
	var usable := visible_area.grow_individual(-8,-HEADER-6,-8,-8-bottom)
	fit_inside(marker,usable)
	avoid_tracker(marker)
	avoid_dock(marker)
	# Zooming away from the dock can move an edge pin out of view on the
	# other axis. Reframe it at the settled zoom before handing off focus.
	fit_inside(marker,usable)
	refresh_labels()

func fit_inside(marker: Control, usable: Rect2) -> void:
	var box := Rect2(marker.position,marker.size*magnification)
	var shift := (usable.position-box.position).max(Vector2.ZERO) - (box.end-usable.end).max(Vector2.ZERO)
	if shift != Vector2.ZERO:
		pan += shift
		fit()

func avoid_dock(marker: Control) -> void:
	if not is_instance_valid(dock) or not dock.is_visible_in_tree(): return
	var blocked := dock.get_rect().grow(6)
	var box := Rect2(marker.position,marker.size*magnification)
	if not blocked.intersects(box): return
	# Work out which edge can be cleared with least zoom. The chart's lower
	# and right edges must stay at or outside the actual viewport edges.
	var source_end: Vector2 = pins[marker] + marker.size
	var clearance := (visible_area.end-blocked.position) / (size-source_end).max(Vector2.ONE)
	clearance = clearance.max(Vector2.ONE*magnification)
	var axis := 0 if clearance.x < clearance.y else 1
	if is_equal_approx(clearance.x,clearance.y) and box.end.x-blocked.position.x < box.end.y-blocked.position.y:
		axis = 0
	if clearance[axis] > magnification:
		dock_zoom = clearance[axis]
		fit()
		box = Rect2(marker.position,marker.size*magnification)
	pan[axis] += minf(0.0,blocked.position[axis] - box.end[axis])
	fit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		drag_button = MOUSE_BUTTON_LEFT
		accept_event()

func _input(event: InputEvent) -> void:
	if not accepts_camera_input():
		drag_button = MOUSE_BUTTON_NONE
		return
	if not event is InputEventMouse and not event is InputEventMagnifyGesture: return
	var to_canvas := get_parent_control().get_global_transform_with_canvas().affine_inverse()
	if event is InputEventMouseMotion and drag_button != MOUSE_BUTTON_NONE:
		var drag_mask := 1 << (drag_button-1)
		if (event.button_mask & drag_mask) == 0:
			drag_button = MOUSE_BUTTON_NONE
			return
		pan_view(to_canvas.basis_xform(event.relative))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var button: int = event.button_index
		if not event.pressed and button == drag_button:
			drag_button = MOUSE_BUTTON_NONE
			get_viewport().set_input_as_handled()
			return
		if not event.pressed: return
		var anchor: Vector2 = to_canvas * event.position
		if not map_pointer_area(anchor): return
		match button:
			MOUSE_BUTTON_WHEEL_UP: zoom_at(1,anchor)
			MOUSE_BUTTON_WHEEL_DOWN: zoom_at(-1,anchor)
			MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT: drag_button = button
			_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture and event.factor > 0.0:
		var anchor: Vector2 = to_canvas * event.position
		if map_pointer_area(anchor):
			var now := Time.get_ticks_msec()
			if now-last_pinch > 250: pinch_change = 0.0
			last_pinch = now
			pinch_change += log(event.factor)
			var steps := int(pinch_change/PINCH_STEP)
			if steps != 0:
				pinch_change -= steps*PINCH_STEP
				zoom_at(steps,anchor)
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not accepts_camera_input() or not event is InputEventKey or not event.pressed: return
	match event.keycode:
		KEY_PLUS,KEY_EQUAL,KEY_KP_ADD: zoom_by(1)
		KEY_MINUS,KEY_KP_SUBTRACT: zoom_by(-1)
		KEY_0,KEY_KP_0: reset_view()
		KEY_W: pan_view(Vector2(0,KEY_PAN))
		KEY_A: pan_view(Vector2(KEY_PAN,0))
		KEY_S: pan_view(Vector2(0,-KEY_PAN))
		KEY_D: pan_view(Vector2(-KEY_PAN,0))
		_: return
	get_viewport().set_input_as_handled()
