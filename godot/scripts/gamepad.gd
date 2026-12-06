extends CanvasLayer

const HUD = preload("res://scripts/brass_hud.gd")
const Hud := preload("res://scripts/pad_hud.gd")
const STRIP := 32
var hud := Hud.new()
var active := false
var device := -1
var modal: PanelContainer
var panel_rows: VBoxContainer
var origin: Control
var window_panel: WeakRef
var window_back: Callable
var key_buffer := ""
var value_label: Label
var shift := false
var last_scope := 0
var remembered := ""
var remembered_at := Vector2.ZERO
var axes := Vector2.ZERO
var map_pan_x := 0.0
var triggers := Vector2.ZERO
var scroll_axis := 0.0
var scroll_fraction := 0.0
var direction := Vector2.ZERO
var repeat_in := 0.0
var dpad := Vector2.ZERO
var base_size: Vector2i
var profiles := ConfigFile.new()
const PROFILE_PATH := "user://controller-layouts.cfg"
const RAW_KEYS := [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_X]
const RAW_LABELS := ["Choose","Back","Next control","Previous control","Inspect"]
var binding := false
var pending_bindings := {}
var binding_step := 0
var pressed_at := 0
var held_back := false
var bindings := {}
var detected := "generic"

func profile_id(id: int) -> String:
	return Input.get_joy_guid(id) + "/" + Input.get_joy_name(id)

func prompt_style() -> int:
	return clampi(int(profiles.get_value("display","style",0)),0,3)

func set_style(index: int) -> void:
	profiles.set_value("display","style",index)
	profiles.save(PROFILE_PATH)
	hud.family = [detected,"xbox","ps","generic"][index]
	hud.queue_redraw()

func start_binding() -> void:
	if not active:
		var pads := Input.get_connected_joypads()
		if pads.is_empty(): return
		activate(pads[0])
	close_panel()
	binding = true
	binding_step = 0
	pressed_at = 0
	pending_bindings = {}
	panel("Controller setup",null)
	value_label = Label.new()
	panel_rows.add_child(value_label)
	binding_prompt()

func binding_prompt() -> void:
	value_label.text = "Press and release a button for " + RAW_LABELS[binding_step] + "."
	if binding_step >= 3: value_label.text += "\nPress Choose again to skip this assignment."
	value_label.text += "\nHold any button for one second to cancel."

func bind_raw(index: int) -> void:
	var skip: bool = binding_step >= 3 and pending_bindings.get(index,-1) == JOY_BUTTON_A
	if pending_bindings.has(index) and not skip:
		binding_prompt()
		value_label.text += "\nThat button already has an assignment."
		return
	if not skip: pending_bindings[index] = RAW_KEYS[binding_step]
	binding_step += 1
	if binding_step == RAW_KEYS.size():
		bindings = pending_bindings.duplicate()
		profiles.set_value("bindings",profile_id(device),bindings)
		profiles.save(PROFILE_PATH)
		close_panel()
	else: binding_prompt()


func _ready() -> void:
	profiles.load(PROFILE_PATH)
	layer = 110
	base_size = get_window().content_scale_size
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.hide()
	set_process(false)
	Input.joy_connection_changed.connect(connection)
	if not Input.get_connected_joypads().is_empty():
		activate(Input.get_connected_joypads()[0])

static func identify(name_tag: String, info: Dictionary, guid: String) -> String:
	var tag := (name_tag+" "+str(info.get("raw_name",""))).to_lower()
	var vendor := str(info.get("vendor_id","")).to_lower().trim_prefix("0x")
	if vendor in ["054c","54c","1356"] or ["dualsense","dualshock","playstation","ps3","ps4","ps5","sony"].any(func(t): return t in tag): return "ps"
	if vendor in ["045e","45e","1118"] or "xbox" in tag or "x-box" in tag or guid == "__XINPUT_DEVICE__" or info.has("xinput_index"): return "xbox"
	return "generic"

func connection(id: int, connected: bool) -> void:
	if connected and device < 0: activate(id)
	elif not connected and id == device:
		deactivate()
		for other in Input.get_connected_joypads():
			if other != id:
				activate(other)
				break

func front() -> Control:
	return get_tree().get_first_node_in_group("game_front") as Control

var hide_scene_hud := false

func scenery_only(enabled: bool) -> void:
	hide_scene_hud = enabled
	hud.visible = active and not enabled
	var f := front()
	if f: f.offset_bottom = -STRIP if active and not enabled else 0
	apply_input_layout.call_deferred()

func activate(id: int) -> void:
	if active and device == id: return
	if binding: close_panel()
	device = id
	active = true
	set_process(true)
	reset_motion()
	detected = identify(Input.get_joy_name(id),Input.get_joy_info(id),Input.get_joy_guid(id))
	hud.family = [detected,"xbox","ps","generic"][prompt_style()]
	bindings = profiles.get_value("bindings",profile_id(id),{})
	if id in Input.get_connected_joypads() and not Input.is_joy_known(id) and bindings.is_empty(): start_binding()
	apply_input_layout.call_deferred()
	if front(): front().offset_bottom = 0 if hide_scene_hud else -STRIP
	hud.visible = not hide_scene_hud
	hud.queue_redraw()

func deactivate() -> void:
	close_panel()
	active = false
	device = -1
	reset_motion()
	hud.hide()
	set_process(false)
	apply_input_layout.call_deferred()

# A mouse event may still be dispatching to a native tooltip window.
# Resize the viewport once input dispatch has finished.
func apply_input_layout() -> void:
	var target := base_size + Vector2i(0,STRIP) if active and not hide_scene_hud else base_size
	if get_window().content_scale_size != target: get_window().content_scale_size = target
	var host := front()
	if host: host.offset_bottom = -STRIP if active and not hide_scene_hud else 0

func reset_motion() -> void:
	held_back = false
	axes = Vector2.ZERO
	dpad = Vector2.ZERO
	direction = Vector2.ZERO
	map_pan_x = 0.0
	triggers = Vector2.ZERO
	scroll_axis = 0
	scroll_fraction = 0

func use_window(panel: Control, go_back: Callable) -> void:
	window_panel = weakref(panel)
	window_back = go_back

func active_window_panel() -> Control:
	var panel: Control = window_panel.get_ref() if window_panel else null
	return panel if panel and panel.is_visible_in_tree() and not panel.get_window().is_queued_for_deletion() else null

func scope() -> Control:
	if is_instance_valid(modal): return modal
	var panel := active_window_panel()
	if panel: return panel
	var f := front()
	if not f: return null
	if is_instance_valid(f.table):
		return f.table.overlay if is_instance_valid(f.table.overlay) else f.table.board
	return f.ui if is_instance_valid(f.ui) else null

func map_chart() -> Control:
	var f := front()
	if not f or not f.world_map_visible() or not is_instance_valid(f.ui) or scope() != f.ui: return null
	var chart: Control = f.ui.get_node_or_null("StreetSurvey")
	return chart if chart and chart.accepts_camera_input() else null

func eligible(c: Control) -> bool:
	if not c.is_visible_in_tree() or c.is_queued_for_deletion(): return false
	if c is ScrollContainer: return c.get_v_scroll_bar().visible or c.get_h_scroll_bar().visible
	if c is BaseButton: return c.focus_mode != Control.FOCUS_NONE and (not c.disabled or c.has_meta("inspect_unavailable"))
	return c.has_meta("pad_inspect") or c is Slider or c is LineEdit

func items(root: Control) -> Array[Control]:
	var list: Array[Control] = []
	for c in root.find_children("*","Control",true,false):
		if eligible(c): list.append(c)
	return list

func caption(c: Control) -> String:
	if c.accessibility_name != "": return c.accessibility_name.trim_suffix(" · Selected")
	if c is Button and c.text != "": return c.text
	if c is ScrollContainer: return "Read panel"
	return c.tooltip_text.get_slice("\n",0)

func pick(c: Control) -> void:
	if c is ScrollContainer: c.focus_mode = Control.FOCUS_ALL
	c.grab_focus()
	var parent := c.get_parent()
	while parent:
		if parent is ScrollContainer: parent.ensure_control_visible(c)
		parent = parent.get_parent()

func focus_item() -> Control:
	var root := scope()
	if not root: return null
	var c := root.get_viewport().gui_get_focus_owner()
	if c and root.is_ancestor_of(c) and eligible(c):
		last_scope = root.get_instance_id()
		remembered = caption(c)
		remembered_at = c.get_global_rect().get_center()
		return c
	var candidates := items(root)
	if candidates.is_empty(): return null
	if last_scope == root.get_instance_id() and remembered != "":
		var best: Control
		var distance := INF
		for item in candidates:
			if caption(item) != remembered: continue
			var d := remembered_at.distance_squared_to(item.get_global_rect().get_center())
			if d < distance:
				best = item
				distance = d
		if best: c = best
		else: c = candidates[0]
	else: c = candidates[0]
	pick(c)
	last_scope = root.get_instance_id()
	remembered = caption(c)
	remembered_at = c.get_global_rect().get_center()
	return c

func next_card_zone() -> void:
	var current := focus_item()
	if not current: return
	var choices := items(scope())
	var zones := ["hand","felt","action"]
	var index := zones.find(current.get_meta("pad_zone",""))
	for offset in range(1,4):
		var target: String = zones[posmod(index+offset,3)]
		for item in choices:
			if item.get_meta("pad_zone","") == target:
				pick(item)
				return

func cycle(step: int) -> void:
	var c := focus_item()
	if not c: return
	var list := items(scope())
	pick(list[posmod(list.find(c)+step,list.size())])

func move(dir: Vector2) -> void:
	var c := focus_item()
	if not c: return
	if dir.x != 0 and c is Slider:
		c.value += dir.x * c.step
		return
	var pos := c.get_global_rect().get_center()
	var best: Control
	var score := INF
	for other in items(scope()):
		if c == other: continue
		var delta := other.get_global_rect().get_center()-pos
		var ahead := delta.dot(dir)
		if ahead < 1: continue
		var lateral := absf(delta.cross(dir))
		var cost := ahead + lateral*2.5 + lateral*lateral/ahead
		if cost < score:
			score = cost
			best = other
	if best: pick(best)

func scroll_for(c: Control) -> ScrollContainer:
	var parent: Node = c
	while parent:
		if parent is ScrollContainer: return parent
		parent = parent.get_parent()
	var root := scope()
	if root:
		for box in root.find_children("*","ScrollContainer",true,false):
			if eligible(box): return box
	return null

func _process(dt: float) -> void:
	if not active or hide_scene_hud: return
	var f := front()
	if f and f.offset_bottom != -STRIP: f.offset_bottom = -STRIP
	var scoped_panel := active_window_panel()
	var focused := scoped_panel.get_window() if scoped_panel else get_window()
	if not focused.has_focus() and DisplayServer.get_name() != "headless":
		reset_motion()
		return
	if direction != Vector2.ZERO:
		repeat_in -= dt
		if repeat_in <= 0:
			move(direction)
			repeat_in = 0.13
	var c := focus_item()
	var rect := Rect2()
	var hint := "Choose"
	var scroll: ScrollContainer
	var chart := map_chart()
	if c:
		rect = c.get_global_rect()
		if c is ScrollContainer or (not chart and absf(scroll_axis) > 0): scroll = scroll_for(c)
		var ancestor := c.get_parent()
		while ancestor:
			if ancestor is ScrollContainer:
				scroll = ancestor
				rect = rect.intersection(ancestor.get_global_rect())
			ancestor = ancestor.get_parent()
		if c is LineEdit: hint = "Edit value"
		elif c is Slider: hint = "Adjust value"
		elif c is ScrollContainer: hint = "Read panel"
		elif c.has_meta("pad_zone") and c.get_meta("pad_zone") != "action": hint = "Select " + caption(c)
		elif c.accessibility_name != "": hint = caption(c)
		elif c is Button: hint = c.text.replace("\n"," ")
		if c is Button and not c.flat and c.get_theme_stylebox("focus") is StyleBoxTexture:
			rect = Rect2()
	if scroll and absf(scroll_axis) > 0:
		scroll_fraction += scroll_axis * 470.0 * dt
		scroll.scroll_vertical += int(scroll_fraction)
		scroll_fraction -= int(scroll_fraction)
	elif chart:
		var pan_input := Vector2(map_pan_x,scroll_axis).limit_length()
		if not pan_input.is_zero_approx(): chart.pan_view(-pan_input*350.0*dt)
	hud.raw_bindings = bindings
	var table_zones: bool = f != null and is_instance_valid(f.table) and scope() == f.table.board and f.table.game.state.get("result","") == "" and bindings.is_empty()
	if hud.focus_box != rect or hud.action != hint or hud.scrolling != is_instance_valid(scroll) or hud.table_zones != table_zones:
		hud.table_zones = table_zones
		hud.focus_box = rect
		hud.action = hint
		hud.scrolling = is_instance_valid(scroll)
		hud.queue_redraw()

func _input(event: InputEvent) -> void:
	if hide_scene_hud:
		if event is InputEventJoypadButton:
			var action_button: int = bindings.get(event.button_index, -1 if event.button_index in RAW_KEYS and not bindings.is_empty() else event.button_index)
			if event.pressed and action_button in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START]:
				var f := front()
				if f: f.close_scenery_observation()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton or event is InputEventKey or (event is InputEventMouseMotion and event.relative.length() > 2):
		if active and is_instance_valid(modal):
			if event is InputEventMouseMotion: return
			if event is InputEventMouseButton and modal.get_global_rect().has_point(event.position): return
			if event is InputEventKey and event.keycode != KEY_ESCAPE: return
			deactivate()
			get_viewport().set_input_as_handled()
		elif active: deactivate()
		return
	if not event is InputEventJoypadMotion and not event is InputEventJoypadButton: return
	if not active or device != event.device:
		if event is InputEventJoypadMotion and absf(event.axis_value) < .55: return
		if event is InputEventJoypadButton and not event.pressed: return
		activate(event.device)
	get_viewport().set_input_as_handled()
	if event is InputEventJoypadMotion:
		if binding: return
		var v: float = event.axis_value if absf(event.axis_value) > .48 else 0.0
		match event.axis:
			JOY_AXIS_LEFT_X: axes.x = v
			JOY_AXIS_LEFT_Y: axes.y = v
			JOY_AXIS_RIGHT_X: map_pan_x = v
			JOY_AXIS_RIGHT_Y: scroll_axis = v
			JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT:
				var trigger := 0 if event.axis == JOY_AXIS_TRIGGER_LEFT else 1
				var previous := triggers[trigger]
				triggers[trigger] = v
				if v > .55 and previous <= .55:
					var chart := map_chart()
					if chart: chart.zoom_by(-1 if trigger == 0 else 1)
		update_direction()
		return
	var id: int = event.button_index
	if binding:
		if event.pressed: pressed_at = Time.get_ticks_msec()
		elif pressed_at > 0:
			if Time.get_ticks_msec()-pressed_at >= 1000: close_panel()
			else: bind_raw(id)
			pressed_at = 0
		return
	if not bindings.is_empty():
		if bindings.has(id): id = bindings[id]
		elif id in RAW_KEYS: return
	if id == JOY_BUTTON_B and not bindings.is_empty() and JOY_BUTTON_X not in bindings.values():
		if event.pressed:
			held_back = true
			pressed_at = Time.get_ticks_msec()
		elif held_back:
			held_back = false
			if Time.get_ticks_msec()-pressed_at >= 500: inspect_item()
			else: back()
		return
	if id in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		var v := 1 if event.pressed else 0
		match id:
			JOY_BUTTON_DPAD_UP: dpad.y = -v
			JOY_BUTTON_DPAD_DOWN: dpad.y = v
			JOY_BUTTON_DPAD_LEFT: dpad.x = -v
			JOY_BUTTON_DPAD_RIGHT: dpad.x = v
		update_direction()
		return
	if not event.pressed: return
	match id:
		JOY_BUTTON_A: confirm()
		JOY_BUTTON_B: back()
		JOY_BUTTON_X: inspect_item()
		JOY_BUTTON_Y: next_card_zone()
		JOY_BUTTON_LEFT_SHOULDER: cycle(-1)
		JOY_BUTTON_RIGHT_SHOULDER: cycle(1)
		JOY_BUTTON_START:
			if is_instance_valid(modal): close_panel()
			elif active_window_panel(): return
			elif front() and is_instance_valid(front().table):
				var table: Control = front().table
				if is_instance_valid(table.overlay) and table.overlay.get_meta("pause_music",false):
					if table.overlay.get_meta("pause_confirmation",false): table.draw_pause()
					else: table.resume_table_pause()
				else: table.open_pause()
			elif front() and front().current == "home_pause": front().resume_campaign()
			elif front() and not front().apartment_paused and (front().is_exploration_screen() or front().current.begins_with("home_")):
				front().apartment_pause()

func update_direction() -> void:
	var input := dpad if dpad != Vector2.ZERO else axes
	var next := Vector2(signf(input.x),0) if absf(input.x)>absf(input.y) else Vector2(0,signf(input.y))
	if next == direction: return
	direction = next
	if direction != Vector2.ZERO:
		move(direction)
		repeat_in = .38

func back() -> void:
	if is_instance_valid(modal):
		close_panel()
		return
	if active_window_panel() and window_back.is_valid():
		window_back.call()
		return
	var f := front()
	if not f: return
	if f.observing_scenery:
		f.close_scenery_observation()
		return
	if is_instance_valid(f.table):
		var cancel := InputEventAction.new()
		cancel.action = "ui_cancel"
		cancel.pressed = true
		f.table._unhandled_input(cancel)
	elif is_instance_valid(f.ui) and f.ui.has_node("CampaignPlayerSheet"):
		f.ui.get_node("CampaignPlayerSheet").leave.call()
	elif preload("res://scripts/dialogue_layout.gd").awaiting_answer(f.ui):
		return
	elif f.is_exploration_screen() and not f.ui.has_node("CampaignJournal") and f.ui.has_meta("town_back"):
		f.ui.get_meta("town_back").call()
	elif f.is_exploration_screen() and not f.ui.has_node("CampaignJournal") and f.ui.has_meta("menu_back") and not f.world_map_visible():
		f.ui.get_meta("menu_back").call()
	else:
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		f._unhandled_input(escape)

func confirm() -> void:
	var c := focus_item()
	if not c: return
	if c is BaseButton and c.disabled:
		inspect_item()
	elif c is OptionButton: option_panel(c)
	elif c is LineEdit: edit_panel(c)
	elif c is Slider: value_panel(c)
	elif c is ScrollContainer:
		var page_height := roundi(c.size.y*0.75)
		c.scroll_vertical = 0 if c.scroll_vertical >= c.get_v_scroll_bar().max_value-c.size.y-1 else c.scroll_vertical+page_height
	elif c is BaseButton:
		# Use Godot's GUI path, including toggle state and button groups.
		var target := c.get_viewport()
		for down in [true,false]:
			if not is_instance_valid(target) or not target.is_inside_tree(): break
			var accept := InputEventAction.new()
			accept.action = "ui_accept"
			accept.pressed = down
			target.push_input(accept,true)

func close_panel() -> void:
	binding = false
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
		modal = null
		if is_instance_valid(origin) and origin.is_visible_in_tree(): pick(origin)
		origin = null

func panel(title: String, c: Control) -> void:
	origin = c
	modal = PanelContainer.new()
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	modal.offset_left = -305
	modal.offset_right = 305
	modal.offset_top = -232
	modal.offset_bottom = 200
	modal.theme = HUD.skin()
	modal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	modal.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(16,16),2))
	panel_rows = VBoxContainer.new()
	modal.add_child(panel_rows)
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size",22)
	panel_rows.add_child(heading)
	# Draw the focus ring above the dialog too.
	move_child(hud,-1)

func panel_button(parent: Control, title: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func inspect_item() -> void:
	if is_instance_valid(modal):
		close_panel()
		return
	var c := focus_item()
	if not c: return
	panel("Inspect",c)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel_rows.add_child(scroll)
	if c.has_method("make_inspection_rows"):
		var rows: VBoxContainer = c.make_inspection_rows()
		rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(rows)
		panel_button(panel_rows, "Close", close_panel).grab_focus()
		return
	var text := Label.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.text = c.tooltip_text
	if text.text.is_empty(): text.text = caption(c)
	scroll.add_child(text)
	panel_button(panel_rows,"Close",close_panel).grab_focus()

func option_panel(c: OptionButton) -> void:
	panel(c.tooltip_text.get_slice("\n",0).left(44),c)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	panel_rows.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for i in c.item_count:
		if c.is_item_separator(i): continue
		var b := panel_button(rows,c.get_item_text(i),func():
			close_panel()
			c.select(i)
			c.item_selected.emit(i))
		b.icon = c.get_item_icon(i)
		b.disabled = c.is_item_disabled(i)
		if i == c.selected and not b.disabled: pick(b)

func value_panel(c: Slider) -> void:
	panel("Adjust value",c)
	value_label = Label.new()
	value_label.text = str(c.value)
	panel_rows.add_child(value_label)
	for step in [-10,-1,1,10]:
		panel_button(panel_rows,"%+d" % step,func():
			c.value += step*c.step
			value_label.text = str(c.value))
	panel_button(panel_rows,"Done",close_panel).grab_focus()

func edit_panel(c: LineEdit) -> void:
	panel("Enter number" if c.get_parent() is SpinBox else c.accessibility_name if not c.accessibility_name.is_empty() else "Enter text",c)
	key_buffer = c.text
	shift = false
	value_label = Label.new()
	value_label.text = key_buffer
	panel_rows.add_child(value_label)
	key_grid(c)

func key_grid(c: LineEdit) -> void:
	var numerical := c.get_parent() is SpinBox
	var keys := "0123456789" if numerical else "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-'." if shift else "abcdefghijklmnopqrstuvwxyz0123456789-'."
	var grid := GridContainer.new()
	grid.columns = 10
	panel_rows.add_child(grid)
	for ch in keys:
		var key := panel_button(grid,ch,func():
			if c.max_length == 0 or key_buffer.length() < c.max_length:
				key_buffer += ch
				value_label.text = key_buffer)
		key.custom_minimum_size.x = 49
	var controls := HBoxContainer.new()
	panel_rows.add_child(controls)
	panel_button(controls,"Delete",func():
		key_buffer = key_buffer.left(-1)
		value_label.text = key_buffer)
	panel_button(controls,"Clear",func():
		key_buffer = ""
		value_label.text = "")
	if not numerical:
		panel_button(controls,"Space",func():
			if key_buffer.length() < c.max_length: key_buffer += " "
			value_label.text = key_buffer)
		panel_button(controls,"Case",func():
			shift = not shift
			panel_rows.remove_child(grid)
			grid.queue_free()
			panel_rows.remove_child(controls)
			controls.queue_free()
			key_grid(c))
	panel_button(controls,"Done",func():
		if numerical: c.get_parent().value = clampf(key_buffer.to_float(),c.get_parent().min_value,c.get_parent().max_value)
		else:
			c.text = key_buffer
			c.text_changed.emit(key_buffer)
		close_panel())
	pick(grid.get_child(0))
