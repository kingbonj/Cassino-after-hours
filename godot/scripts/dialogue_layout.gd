extends RefCounted

const HUD = preload("res://scripts/brass_hud.gd")
const Actions = preload("res://scripts/dialogue_actions.gd")
const Speech = preload("res://scripts/spoken_text.gd")

const ItemNames = preload("res://scripts/item_names.gd")

const MARGIN := 22.0
const PADDING := 14.0
const MAX_WIDTH := 760.0
const SCROLL_PREVIEW := 58.0

static func sheet(parent: Control, area: Rect2, game, actor := "", artwork: Control = null) -> Panel:
	ItemNames.bind_context(parent,game)
	var panel := HUD.plate(parent,area,HUD.WALNUT,HUD.BRASS,2)
	panel.name = "DialogueBox"
	panel.set_meta("speaker",actor)
	panel.set_meta("speaker_caption",game.Ninth.display(game,Speech.display_name(actor)))
	Actions.install(panel,game,actor)
	if panel.has_node("ConversationActions"):
		Actions.header_rule(panel)
	use_stage(panel,artwork)
	return panel

static func use_stage(panel: Panel, artwork: Control = null, centered := false, top_inset := 0.0, max_width := MAX_WIDTH) -> void:
	var reference: WeakRef = weakref(panel)
	var viewport := panel.get_viewport()
	panel.set_meta("fit_to_viewport",true)
	panel.set_meta("dialogue_max_width",max_width)
	if top_inset > 0: panel.set_meta("dialogue_top_inset",top_inset)
	if artwork: panel.set_meta("dialogue_artwork",weakref(artwork))
	var reflow := func(): fit(reference,544.0,centered)
	viewport.size_changed.connect(reflow,CONNECT_DEFERRED)
	panel.tree_exiting.connect(func(): viewport.size_changed.disconnect(reflow),CONNECT_ONE_SHOT)
	reflow.call_deferred()

static func available_area(surface: Control) -> Rect2:
	var area := surface.get_viewport_rect()
	var host := surface.get_tree().get_first_node_in_group("game_front") as Control
	if host and host.is_ancestor_of(surface):
		# The front shrinks when the controller prompts are using the bottom strip.
		var stage: Rect2 = host.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,host.size)
		area = area.intersection(stage)
	return surface.get_global_transform_with_canvas().affine_inverse() * area

static func artwork_for(box: Panel) -> Control:
	if not box or not box.has_meta("dialogue_artwork"): return null
	var reference: WeakRef = box.get_meta("dialogue_artwork")
	return reference.get_ref() as Control

static func awaiting_answer(surface: Control) -> bool:
	if not is_instance_valid(surface) or not surface.is_inside_tree(): return false
	for prompt in surface.get_tree().get_nodes_in_group(&"dialogue_requires_answer"):
		if (prompt == surface or surface.is_ancestor_of(prompt)) and prompt.is_visible_in_tree():
			return true
	return false

# Keep each authored row together (including critical markers, exhibits and
# controller targets), then pack the rows against a common lower edge.
static func content_height(child: Control, width: float) -> float:
	# Wrapped text needs its final column width before Godot's first container pass.
	if child is Button and child.has_meta("dialogue_caption_height"):
		Actions.fit_caption(child,width)
	else:
		child.size.x = width
	if child is VBoxContainer:
		var height := 0.0
		var count := 0
		for item in child.get_children():
			if item is Control and item.visible:
				height += content_height(item,width)
				count += 1
		return height + maxi(0,count-1) * child.get_theme_constant("separation")
	if child is GridContainer:
		var grid := child as GridContainer
		var spacing := grid.get_theme_constant("h_separation")
		var column_width := (width - spacing * (grid.columns-1)) / grid.columns
		var row_height := 0.0
		var height := 0.0
		var count := 0
		for item in grid.get_children():
			if item is not Control or not item.visible: continue
			if count > 0 and count % grid.columns == 0:
				height += row_height + grid.get_theme_constant("v_separation")
				row_height = 0.0
			row_height = maxf(row_height,content_height(item,column_width))
			count += 1
		return height + row_height
	return maxf(child.custom_minimum_size.y,child.get_minimum_size().y)

# A conversation can gain or lose replies after it opens. Wait for containers
# to finish wrapping, then remeasure once even if several columns changed.
static func content_changed(reference: WeakRef, content_ref: WeakRef, bottom: float, centered: bool) -> void:
	var box := reference.get_ref() as Panel
	var content := content_ref.get_ref() as Control
	if not box or not box.is_inside_tree() or not content: return
	var minimum := content.get_combined_minimum_size()
	if content.get_meta("dialogue_measured_minimum",Vector2(-1,-1)) == minimum: return
	content.set_meta("dialogue_measured_minimum",minimum)
	if box.get_meta("refit_pending",false): return
	box.set_meta("refit_pending",true)
	await box.get_tree().process_frame
	box = reference.get_ref() as Panel
	if not box or not box.is_inside_tree(): return
	box.remove_meta("refit_pending")
	fit(reference,bottom,centered)

static func fit(reference: WeakRef, bottom: float, centered := false) -> void:
	var box := reference.get_ref() as Panel
	if not box or not box.is_inside_tree(): return
	if not awaiting_answer(box.get_parent()): Actions.adopt_departure(box)
	var header := 32.0 if box.has_node("ConversationActions") else 0.0
	var origin: Rect2 = box.get_meta("authored_frame",box.get_rect())
	box.set_meta("authored_frame",origin)
	var frame := origin
	var top_limit := origin.position.y
	if box.get_meta("fit_to_viewport",false):
		var area := available_area(box.get_parent()).grow(-MARGIN)
		top_limit = maxf(area.position.y,float(box.get_meta("dialogue_top_inset",area.position.y)))
		bottom = area.end.y
		var art := artwork_for(box)
		var max_width: float = box.get_meta("dialogue_max_width",MAX_WIDTH)
		if centered:
			frame.size.x = minf(max_width,area.size.x)
			frame.position.x = area.get_center().x - frame.size.x/2
		elif art and art.is_visible_in_tree():
			frame.position.x = maxf(area.position.x,art.get_rect().end.x + MARGIN)
			frame.size.x = minf(max_width,area.end.x-frame.position.x)
		else:
			frame.position.x = maxf(area.position.x,origin.position.x)
			frame.size.x = minf(max_width,area.end.x-frame.position.x)
			if origin.position.x < 300:
				frame.size.x = minf(frame.size.x,origin.size.x)
		frame.size.x = maxf(1,frame.size.x)
	box.position.x = frame.position.x
	box.size.x = frame.size.x
	var rows: Array[Control] = []
	var positions: Dictionary = box.get_meta("authored_rows",{})
	var scale_x := frame.size.x / origin.size.x
	for node in box.get_parent().get_children():
		if node is Control and node.get_index() > box.get_index() and node.visible:
			var authored: Rect2 = positions.get(node.get_instance_id(),node.get_rect())
			if authored.position.x < origin.position.x or authored.position.y < origin.position.y: continue
			positions[node.get_instance_id()] = authored
			rows.append(node)
			node.position.x = frame.position.x + (authored.position.x-origin.position.x)*scale_x
			if node is Button and node.has_meta("dialogue_caption_height"):
				var width := authored.size.x * scale_x
				var right: bool = node.get_meta("dialogue_caption_right")
				var edge: float = node.position.x + width
				Actions.fit_caption(node,edge-frame.position.x-PADDING if right else frame.end.x-PADDING-node.position.x)
				if right: node.position.x = edge-node.size.x
			else:
				node.size.x = authored.size.x * scale_x
	box.set_meta("authored_rows",positions)
	rows.sort_custom(func(a: Control,b: Control): return positions[a.get_instance_id()].position.y < positions[b.get_instance_id()].position.y)
	if rows.is_empty(): return
	var header_title: Label
	var header_width := frame.size.x-168.0
	if header > 0 and rows.size() > 1:
		for row in rows:
			if row is not Label or row.text != box.get_meta("speaker_caption",""): continue
			var width: float = row.get_theme_font("font").get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,row.get_theme_font_size("font_size")).x
			if width <= header_width:
				header_title = row
				break
	if header_title: rows.erase(header_title)
	var groups: Array[Dictionary] = []
	var minimum := header
	var previous_end := -INF
	var i := 0
	while i < rows.size():
		var start: float = positions[rows[i].get_instance_id()].position.y
		var end := start
		var j := i
		var wanted := 0.0
		var baseline := 0.0
		var heights := {}
		while j < rows.size():
			var node := rows[j]
			var authored: Rect2 = positions[node.get_instance_id()]
			if j > i and authored.position.y >= end-4: break
			end = maxf(end,authored.end.y)
			var offset := authored.position.y-start
			var height := authored.size.y
			if node is ScrollContainer:
				height = scroll_height(node,reference,bottom,centered)
				baseline = maxf(baseline,offset+minf(height,SCROLL_PREVIEW))
			elif node is Label:
				var lines: int = node.get_line_count()
				if node.max_lines_visible > 0: lines = mini(lines,node.max_lines_visible)
				height = lines * node.get_line_height() + maxi(0,lines-1) * node.get_theme_constant("line_spacing")
				baseline = maxf(baseline,offset+height)
			else:
				height = maxf(height,node.get_combined_minimum_size().y)
				baseline = maxf(baseline,offset+height)
			heights[node] = Vector2(offset,height)
			wanted = maxf(wanted,offset+height)
			j += 1
		var gap := clampf(start-previous_end,3,9) if i > 0 else 0.0
		minimum += gap+baseline
		groups.append({"heights":heights,"gap":gap,"height":baseline,"wanted":wanted})
		previous_end = end
		i = j

	# Reserve room for every reply group and footer, then distribute the extra
	# space across any prose and choices that still need it.
	var spare := maxf(0,bottom-top_limit-2*PADDING-minimum)
	var growing := groups.filter(func(group): return group.wanted > group.height)
	growing.sort_custom(func(a,b): return a.wanted-a.height < b.wanted-b.height)
	for index in growing.size():
		var group: Dictionary = growing[index]
		var growth := minf(group.wanted-group.height,spare/(growing.size()-index))
		group.height += growth
		spare -= growth
	var height := header+2*PADDING
	for group in groups: height += group.gap+group.height
	var top := (top_limit+bottom-height)*.5 if centered else bottom-height
	box.position.y = top
	box.size.y = height
	var cursor := top+PADDING+header
	for group in groups:
		cursor += group.gap
		for node: Control in group.heights:
			var measured: Vector2 = group.heights[node]
			node.position.y = cursor+measured.x
			node.size.y = minf(measured.y,group.height-measured.x)
		cursor += group.height
	if header_title:
		header_title.position = Vector2(frame.position.x+20,top+7)
		header_title.size = Vector2(header_width,34)
	var footer_rule := box.get_node_or_null("DialogueFooterRule") as ColorRect
	var advance := box.get_parent().get_node_or_null("StoryAdvance") as Button
	if footer_rule and advance:
		footer_rule.position = Vector2(PADDING,advance.position.y-top-5)
		footer_rule.size = Vector2(frame.size.x-2*PADDING,1)

static func scroll_height(scroll: ScrollContainer, reference: WeakRef, bottom: float, centered: bool) -> float:
	for child in scroll.get_children():
		if child is not Control or not child.visible: continue
		# Ignore the scrollbar controls owned by the container.
		if child is ScrollBar: continue
		if not child.has_meta("dialogue_measured_minimum"):
			child.set_meta("dialogue_measured_minimum",child.get_combined_minimum_size())
			child.minimum_size_changed.connect(content_changed.bind(reference,weakref(child),bottom,centered))
		return ceilf(content_height(child,scroll.size.x))+2
	return 0.0
