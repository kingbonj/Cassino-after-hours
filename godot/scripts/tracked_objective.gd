extends RefCounted

const QuestState = preload("res://scripts/journal_quest_state.gd")
const Brief = preload("res://scripts/journal_thread_brief.gd")
const Journal = preload("res://scripts/campaign_journal.gd")
const Indicators = preload("res://scripts/quest_indicators.gd")
const MapActivities = preload("res://scripts/map_activities.gd")
const FONT = preload("res://assets/art/CassinoPixel.ttf")
const HUD = preload("res://scripts/brass_hud.gd")

const MARGIN := 8.0
const READING_WIDTH := 270.0
const MAX_WIDTH := 350.0
const EXPANDED := &"quest_tracker_expanded"
const PAPER := Color("#ffe2a8")
const INK := Color("#17111d")
const BADGE_SIZE := 25
const ARROW_SIZE := 24
const HEADER_GAP := 4
const PUBLIC_THREADS := ["ninth_seat","knowledge/find_len","knowledge/finch_exhibition","knowledge/observatory","knowledge/palace_repeat","lantern_raid"]

class Disclosure extends Button:
	func _draw() -> void:
		var center := size / 2
		var points := PackedVector2Array([Vector2(-5,-2),Vector2(5,-2),Vector2(0,4)]) if button_pressed else PackedVector2Array([Vector2(-2,-5),Vector2(4,0),Vector2(-2,5)])
		for i in points.size():
			points[i] += center
		draw_colored_polygon(points,PAPER)
		points.append(points[0])
		draw_polyline(points,INK,1.5)

class QuestTracker extends PanelContainer:
	var game: CassinoCampaign
	var title := Button.new()
	var arrow := Disclosure.new()
	var instructions := Label.new()
	var header := HBoxContainer.new()
	var emblem: Indicators.Icon
	var thread_key := ""
	var finished := false
	var expires := 0
	var navigation_height := 0.0
	var open_thread: Callable

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		z_index = 3
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_theme_stylebox_override("panel",paper())
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation",2)
		add_child(rows)
		header.alignment = BoxContainer.ALIGNMENT_END
		header.add_theme_constant_override("separation",HEADER_GAP)
		rows.add_child(header)
		title.name = "QuestTitle"
		title.flat = true
		title.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		title.add_theme_font_override("font",FONT)
		title.add_theme_color_override("font_color",PAPER)
		title.add_theme_color_override("font_outline_color",INK)
		title.add_theme_constant_override("outline_size",4)
		title.add_theme_font_size_override("font_size",FrontSettings.reading_size(15))
		style_button(title)
		title.pressed.connect(func(): open_thread.call(thread_key))
		header.add_child(title)
		arrow.name = "ExpandObjective"
		arrow.toggle_mode = true
		arrow.flat = true
		arrow.custom_minimum_size = Vector2(ARROW_SIZE,ARROW_SIZE)
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arrow.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		style_button(arrow)
		arrow.pressed.connect(func():
			var expanded := not bool(game.get_meta(EXPANDED,false))
			game.set_meta(EXPANDED,expanded)
			disclose(expanded))
		header.add_child(arrow)
		instructions.name = "Objective"
		instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		instructions.add_theme_font_override("font",FONT)
		instructions.add_theme_font_size_override("font_size",FrontSettings.reading_size(15))
		instructions.add_theme_color_override("font_color",PAPER)
		instructions.add_theme_color_override("font_outline_color",INK)
		instructions.add_theme_constant_override("outline_size",4)
		rows.add_child(instructions)
		get_viewport().size_changed.connect(place,CONNECT_DEFERRED)
		get_parent_control().item_rect_changed.connect(place,CONNECT_DEFERRED)

	func set_step(step: Dictionary, available: bool) -> void:
		thread_key = step.key
		set_meta("thread_key",thread_key)
		finished = step.finished
		expires = int(step.check_until) if finished else 0
		if not is_instance_valid(emblem) or emblem.symbol != step.symbol or emblem.tint != step.colour:
			if is_instance_valid(emblem):
				header.remove_child(emblem)
				emblem.queue_free()
			emblem = Indicators.badge(step.symbol,step.colour,BADGE_SIZE)
			emblem.name = "QuestBadge"
			emblem.custom_minimum_size = Vector2(BADGE_SIZE,BADGE_SIZE)
			emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			header.add_child(emblem)
			header.move_child(emblem,0)
		title.text = step.title
		var category := Indicators.caption(step.symbol,step.colour)
		title.accessibility_name = "Open %s in the Journal" % step.title
		title.accessibility_description = category
		title.tooltip_text = "%s · %s\nOpen this thread in the Journal." % [category,step.title]
		title.disabled = not available
		instructions.text = step.objective
		disclose(bool(game.get_meta(EXPANDED,false)))
		show()
		set_process(finished)

	func disclose(expanded: bool) -> void:
		arrow.set_pressed_no_signal(expanded)
		arrow.tooltip_text = "Collapse objective" if expanded else "Expand objective"
		arrow.accessibility_name = arrow.tooltip_text
		arrow.queue_redraw()
		instructions.visible = expanded
		update_minimum_size()
		place()
		queue_sort()

	func place() -> void:
		if not is_inside_tree(): return
		var host := get_parent_control()
		var bounds: Rect2 = host.get_global_transform_with_canvas().affine_inverse() * host.get_viewport_rect()
		var title_width := ceilf(FONT.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.get_theme_font_size("font_size")).x) + 8.0
		var surround: float = get_theme_stylebox("panel").get_minimum_size().x + BADGE_SIZE + ARROW_SIZE + 2 * HEADER_GAP
		var preferred := clampf(title_width + surround,READING_WIDTH if instructions.visible else 0.0,MAX_WIDTH)
		var width := minf(preferred,bounds.size.x - 2 * MARGIN)
		title.custom_minimum_size.x = minf(title_width,maxf(width - surround,0.0))
		var x := bounds.end.x - width - MARGIN
		var top := bounds.position.y + maxf(navigation_height,0.0)
		if navigation_height < 0.0:
			# Interior navigation is attached to the scenery's controls.
			for child in host.get_children():
				if child is BaseButton and child.visible and child.position.y <= 92.0 and child.get_rect().end.x > x:
					top = maxf(top,child.get_rect().end.y)
		size.x = width
		position = Vector2(x,top + MARGIN)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			# Containers grow to fit wrapped text, but do not shrink again by themselves.
			size.y = get_combined_minimum_size().y

	func _process(_delta: float) -> void:
		if Time.get_ticks_msec() >= expires:
			hide()
			set_process(false)

	static func paper() -> StyleBoxEmpty:
		var style := StyleBoxEmpty.new()
		style.content_margin_left = 9
		style.content_margin_right = 7
		style.content_margin_top = 3
		style.content_margin_bottom = 3
		return style

	static func style_button(button: Button) -> void:
		var empty := StyleBoxEmpty.new()
		var focus := HUD.frame(Color.TRANSPARENT,HUD.BRASS).duplicate() as StyleBoxTexture
		for style: StyleBox in [empty,focus]:
			style.set_content_margin(SIDE_LEFT,3)
			style.set_content_margin(SIDE_RIGHT,3)
			style.set_content_margin(SIDE_TOP,2)
			style.set_content_margin(SIDE_BOTTOM,2)
		for state in ["normal","hover","pressed","hover_pressed","disabled"]:
			button.add_theme_stylebox_override(state,empty)
		button.add_theme_stylebox_override("focus",focus)

static func indicator(game: CassinoCampaign,key: String,thread: Dictionary) -> Dictionary:
	if key in PUBLIC_THREADS:
		if MapActivities.campaign_decision_pending(game):
			return {"symbol":"!","colour":Indicators.CRITICAL}
		return {"symbol":"?" if game.Ninth.pending(game) else "!","colour":Indicators.CAMPAIGN}
	if key in ["cellar_tea","nell_pier"] or key.begins_with("personal_evening/") or key.begins_with("shared_evening/") or (key == "asylum" and game.Asylum.decision_available(game,"accept")):
		return {"symbol":"!","colour":Indicators.ROMANCE}
	var family_decision: bool = thread.get("requests",[]).any(func(request): return request.kind == "carbon")
	if (key == "last_carriage" and MapActivities.platform_decision_pending(game)) or (key == "cutting_shed" and MapActivities.shed_decision_pending(game)) or family_decision:
		return {"symbol":"!","colour":Indicators.CRITICAL}
	if key.begins_with("weekly_scorecard/"):
		return {"symbol":"!","colour":Indicators.REPEATABLE}
	return {"symbol":"?" if ready_to_report(game,key) else "!","colour":Indicators.OPTIONAL}

static func ready_to_report(game: CassinoCampaign,key: String) -> bool:
	var cases = Journal.LocalInvestigations
	if cases.owns_key(key): return cases.can_report(game,key.trim_prefix(cases.PREFIX))
	match key:
		Journal.CrateInvestigation.KEY: return Journal.CrateInvestigation.record(game).get("stage","") == "report"
		Journal.WashTicket.KEY:
			var actions := Journal.WashTicket.action_at(game,Journal.WashTicket.OWNER,Journal.WashTicket.SITE)
			return not actions.is_empty() and actions[0] == "report"
		Journal.ClockCase.KEY: return Journal.ClockCase.can_report(game)
		Journal.Ringside.KEY:
			var actions := Journal.Ringside.action_at(game,Journal.Ringside.IDA,Journal.Ringside.HOME)
			return not actions.is_empty() and actions[0] == "report"
		"ward_patient": return game.Ninth.WardCase.action(game) == game.Ninth.WardCase.REPORT
		"night_mail": return game.NightMail.inquiry_active(game) and game.NightMail.book(game).has("scorer_statement")
		"cellar_bus": return game.CellarLife.bus_ready(game)
	if game.Town.sites.has(key): return game.Town.record(game,key).get("stage",0) == 2
	return false

static func presentation(game: CassinoCampaign) -> Dictionary:
	if game.state.is_empty() or game.is_classic() or game.state.get("practice",false): return {}
	var key := QuestState.active(game)
	var last: Dictionary = game.get_meta("hud_quest_step",{})
	var now := Time.get_ticks_msec()
	if key.is_empty():
		if last.get("finished",false) and now < int(last.check_until): return last
		if game.has_meta("hud_quest_step"): game.remove_meta("hud_quest_step")
		return {}
	var thread: Dictionary = Journal.collect_threads(game).get(key,{})
	var variant: String = game.state.get("visitor_duel",{}).get("variant","")
	if thread.is_empty() and not variant.is_empty() and key == "variant_"+variant:
		thread = {"title":variant+" Cassino"}
	var objective := ""
	if not thread.is_empty() and str(thread.get("status","")).is_empty():
		objective = game.Ninth.display(game,str(Brief.describe(game,key,thread).get("objective","")).strip_edges())
	var session: String = str(game.itinerary().get("color",""))
	if objective.is_empty():
		if thread.is_empty() or str(thread.get("status","")) != "":
			if not QuestState.track(game,""): return {}
			if thread.get("status","") == "Completed" and last.get("key","") == key and last.get("career","") == session:
				var complete := {"key":key,"career":session,"title":thread.title,"objective":"Completed · "+str(thread.title),"check_until":now+3500,"finished":true}
				complete.merge({"symbol":Indicators.COMPLETE,"colour":last.get("colour",Indicators.OPTIONAL)})
				game.set_meta("hud_quest_step",complete)
				return complete
		return {}
	var next := {"key":key,"career":session,"title":thread.title,"objective":objective,"finished":false}
	next.merge(indicator(game,key,thread))
	if next == last: return last
	game.set_meta("hud_quest_step",next)
	return next

static func current(game: CassinoCampaign) -> String:
	var step := presentation(game)
	return "" if step.get("finished",false) else str(step.get("objective",""))

static func display(parent: Control, game: CassinoCampaign, step: Dictionary, navigation_height: float, open_thread: Callable, available := true) -> void:
	var control := parent.get_node_or_null("TrackedObjective") as QuestTracker
	if step.is_empty() or (step.finished and Time.get_ticks_msec() >= int(step.check_until)):
		if control:
			parent.remove_child(control)
			control.queue_free()
		return
	if not control:
		control = QuestTracker.new()
		control.name = "TrackedObjective"
		control.game = game
		control.open_thread = open_thread
		parent.add_child(control)
	control.navigation_height = navigation_height
	control.set_step(step,available)
