extends RefCounted

const LACQUER := Color("#211c20f8")
const WALNUT := Color("#19161af8")
const BRASS := Color("#dfae72")
const BRONZE := Color("#a07b57")
const ACTION_GOLD := Color("#a98555")
const ACTION_RIM := Color("#c1a076")
const PAPER := Color("#f9e5bb")
const TEAL := Color("#9edcc8")
const FELT := Color("#21453e")
const OXBLOOD := Color("#502223")
const FOCUS_INK := Color("#fff4dc")
const DARK_INK := Color("#21151b")
const QUIET_INK := Color("#cbb9ab")
const SELECTED_INK := Color("#c7ede0")
const FONT = preload("res://assets/art/CassinoPixel.ttf")
const CORNER_STEP := 4
const SLICE := 12
const EDGE := 28

static var frames := {}
static var skins := {}
static var focus_styles := {}

enum ActionStyle { STANDARD, PRIMARY, QUIET, TAB, PLAY, TABLE_TOOL }

static func constrain_label(label: Label, extent: Vector2, wrap := false) -> void:
	label.clip_text = true
	label.clip_contents = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var spacing := label.get_theme_constant("line_spacing")
		var height := label.get_line_height()
		label.max_lines_visible = maxi(1,floori((extent.y+spacing)/maxf(1.0,height+spacing)))
	label.size = extent

# Fixed-size score and identity fields can wrap before stepping down a size.
static func fit_label(label: Label, minimum_size := 12) -> void:
	var extent := label.size
	var font_size := label.get_theme_font_size("font_size")
	for size in range(font_size,mini(minimum_size,font_size)-1,-1):
		label.add_theme_font_size_override("font_size",size)
		constrain_label(label,extent,true)
		if label.get_line_height() <= extent.y and label.get_line_count() <= label.max_lines_visible: break
	label.tooltip_text = label.text
	label.mouse_filter = Control.MOUSE_FILTER_PASS

# One nearest-filtered tile, stretched only along the straight runs.
static func frame(fill: Color, rim: Color, strength := 1) -> StyleBoxTexture:
	var key := "%s/%s/%d" % [fill.to_html(),rim.to_html(),strength]
	if frames.has(key): return frames[key]
	var pixels := Image.create_empty(EDGE,EDGE,false,Image.FORMAT_RGBA8)
	for y in range(EDGE):
		for x in range(EDGE):
			var side := mini(x,EDGE-1-x)
			var row := mini(y,EDGE-1-y)
			if not inside(side,row,0): continue
			pixels.set_pixel(x,y,fill if inside(side,row,strength) else rim)
	var style := StyleBoxTexture.new()
	style.texture = ImageTexture.create_from_image(pixels)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		style.set_texture_margin(side,SLICE)
		style.set_content_margin(side,6 if side in [SIDE_LEFT,SIDE_RIGHT] else 2)
	frames[key] = style
	return style

static func inside(x: int, y: int, inset: int) -> bool:
	if x < inset or y < inset: return false
	var row := y-inset
	var step := 2*CORNER_STEP if row < CORNER_STEP else CORNER_STEP if row < 2*CORNER_STEP else 0
	return x >= inset+step

static func plate(parent: Control, area: Rect2, fill := LACQUER, rim := BRASS, strength := 1) -> Panel:
	var surface := Panel.new()
	surface.position = area.position.round()
	surface.size = area.size
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	surface.add_theme_stylebox_override("panel",frame(fill,rim,strength))
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(surface)
	return surface

static func rule(parent: Control, area: Rect2) -> ColorRect:
	var strip := ColorRect.new()
	strip.position = area.position
	strip.size = area.size
	strip.color = BRONZE
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(strip)
	return strip

static func button(control: Button, primary := false, teal := false) -> void:
	var fill := FELT if teal else OXBLOOD if primary else WALNUT
	var rim := BRASS
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var states := button_frames(fill,rim if primary else BRASS.darkened(.28))
	for state in states: control.add_theme_stylebox_override(state,states[state])
	control.add_theme_color_override("font_color",PAPER)
	control.add_theme_color_override("font_hover_color",Color("#fff4d9"))
	control.add_theme_color_override("font_focus_color",Color("#fff4d9"))
	control.add_theme_color_override("font_disabled_color",Color("#ae9290"))

static func style_action(control: Button, role: ActionStyle) -> void:
	if role == ActionStyle.STANDARD:
		button(control)
		return
	control.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var states := button_frames(WALNUT,BRASS.darkened(.28))
	var normal := PAPER
	var hover := FOCUS_INK
	var selected := SELECTED_INK
	match role:
		ActionStyle.PRIMARY:
			states.normal = frame(ACTION_GOLD,ACTION_RIM)
			states.hover = frame(ACTION_GOLD.lightened(.07),ACTION_RIM)
			states.pressed = frame(ACTION_GOLD.darkened(.06),ACTION_RIM)
			states.hover_pressed = states.pressed
			normal = DARK_INK
			hover = DARK_INK
			selected = DARK_INK
		ActionStyle.QUIET:
			states.normal = frame(Color.TRANSPARENT,BRONZE.darkened(.20))
			states.hover = frame(WALNUT.lightened(.09),BRONZE)
			normal = QUIET_INK
		ActionStyle.TAB:
			states.normal = frame(WALNUT.darkened(.08),BRONZE.darkened(.18))
			states.pressed = frame(FELT,TEAL.darkened(.18),2)
			states.hover_pressed = frame(FELT.lightened(.08),TEAL,2)
		ActionStyle.PLAY, ActionStyle.TABLE_TOOL:
			if role == ActionStyle.PLAY:
				states.normal = frame(FELT,BRASS)
				states.pressed = frame(FELT.darkened(.12),BRASS)
				states.hover_pressed = states.pressed
			states.hover = frame(FELT.lightened(.12),BRASS)
	for state in states: control.add_theme_stylebox_override(state,states[state])
	control.add_theme_color_override("font_color",normal)
	control.add_theme_color_override("font_hover_color",hover)
	control.add_theme_color_override("font_focus_color",normal)
	control.add_theme_color_override("font_pressed_color",selected)
	control.add_theme_color_override("font_hover_pressed_color",selected)
	control.add_theme_color_override("font_disabled_color",Color("#ae9290"))

static func focus_frame(ink := FOCUS_INK) -> StyleBoxTexture:
	if focus_styles.has(ink): return focus_styles[ink]
	# Inset keyboard focus leaves the brass rim visible.
	var style: StyleBoxTexture = frame(Color.TRANSPARENT,Color.TRANSPARENT).duplicate()
	var pixels := style.texture.get_image()
	for y in EDGE:
		for x in EDGE:
			var side := mini(x,EDGE-1-x)
			var row := mini(y,EDGE-1-y)
			if inside(side,row,3) and not inside(side,row,4):
				pixels.set_pixel(x,y,ink)
	style.texture = ImageTexture.create_from_image(pixels)
	focus_styles[ink] = style
	return style

static func button_frames(fill := WALNUT, rim := BRONZE) -> Dictionary:
	return {
		"normal":frame(fill,rim),
		"hover":frame(fill.lightened(.10),BRASS.lightened(.15)),
		"pressed":frame(FELT,BRASS),
		"hover_pressed":frame(FELT.lightened(.10),BRASS),
		"disabled":frame(WALNUT.darkened(.11),BRONZE.darkened(.38)),
		"focus":focus_frame()
	}

static func divider(parent: Control) -> HSeparator:
	var divider_line := HSeparator.new()
	var rule_style := StyleBoxLine.new()
	rule_style.color = BRONZE
	rule_style.thickness = 1
	divider_line.add_theme_stylebox_override("separator",rule_style)
	divider_line.add_theme_constant_override("separation",3)
	divider_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(divider_line)
	return divider_line

static func inset(fill: Color, rim: Color, padding: Vector2, strength := 1) -> StyleBoxTexture:
	var style: StyleBoxTexture = frame(fill,rim,strength).duplicate()
	for side in [SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,padding.y)
	for side in [SIDE_LEFT,SIDE_RIGHT]: style.set_content_margin(side,padding.x)
	return style

static func strip(fill: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_content_margin_all(width)
	return style

static func glyph(rows: Array, ink: Color) -> ImageTexture:
	var pixels := Image.create_empty(rows[0].length()+4,rows.size()+4,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] != " ": pixels.set_pixel(x+2,y+2,ink)
	return ImageTexture.create_from_image(pixels)

static func skin(reading_size := 18) -> Theme:
	if skins.has(reading_size): return skins[reading_size]
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = reading_size
	theme.set_color("font_color","Label",PAPER)
	theme.set_color("default_color","RichTextLabel",PAPER)
	var states := button_frames(WALNUT,BRASS.darkened(.28))
	for widget in ["Button","OptionButton","CheckButton","CheckBox","MenuButton","LinkButton"]:
		for state in states:
			var keep_icon_only: bool = widget in ["CheckBox","CheckButton","LinkButton"] and state in ["normal","pressed","disabled"]
			theme.set_stylebox(state,widget,StyleBoxEmpty.new() if keep_icon_only else states[state])
		theme.set_color("font_color",widget,PAPER)
		theme.set_color("font_hover_color",widget,Color("#fff4d9"))
		theme.set_color("font_pressed_color",widget,PAPER)
		theme.set_color("font_focus_color",widget,Color("#fff4d9"))
		theme.set_color("font_disabled_color",widget,Color("#ae9290"))
	for widget in ["Panel","PanelContainer","PopupPanel","PopupMenu","AcceptDialog"]:
		theme.set_stylebox("panel",widget,inset(WALNUT,BRASS,Vector2(8,6)))
	theme.set_stylebox("panel","TooltipPanel",inset(WALNUT,BRASS,Vector2(9,7)))
	theme.set_color("font_color","TooltipLabel",PAPER)
	theme.set_stylebox("hover","PopupMenu",frame(FELT,TEAL.darkened(.25)))
	theme.set_color("font_color","PopupMenu",PAPER)
	theme.set_color("font_hover_color","PopupMenu",Color("#fff4d9"))
	theme.set_color("font_disabled_color","PopupMenu",Color("#ae9290"))
	theme.set_stylebox("embedded_border","Window",inset(WALNUT,BRASS,Vector2(12,9),2))
	theme.set_stylebox("embedded_unfocused_border","Window",inset(WALNUT,BRONZE,Vector2(12,9),2))
	theme.set_color("title_color","Window",PAPER)
	var down := ["#     #","##   ##"," ## ## ","  ###  ","   #   "]
	var up := down.duplicate()
	up.reverse()
	var right := ["#    ","###  ","#####","###  ","#    "]
	var left := right.map(func(row: String): return row.reverse())
	var cross := ["#     #"," ## ## ","   #   "," ## ## ","#     #"]
	theme.set_icon("close","Window",glyph(cross,PAPER))
	theme.set_icon("close_pressed","Window",glyph(cross,TEAL))
	theme.set_icon("arrow","OptionButton",glyph(down,BRASS))
	theme.set_icon("submenu","PopupMenu",glyph(right,BRASS))
	theme.set_icon("submenu_mirrored","PopupMenu",glyph(left,BRASS))
	for side in ["up","down"]:
		var arrow: Array = up if side == "up" else down
		for variant in ["","_hover","_pressed","_disabled"]:
			var ink := BRONZE if variant == "_disabled" else TEAL if variant == "_pressed" else BRASS
			theme.set_icon(side+variant,"SpinBox",glyph(arrow,ink))
	var tick := ["      ##","     ## ","#   ##  ","## ##   "," ###    ","  #     "]
	var empty := [" #### ","#    #","#    #","#    #","#    #"," #### "]
	var selected := [" #### ","######","######","######","######"," #### "]
	for widget in ["CheckBox","CheckButton","PopupMenu","Tree"]:
		for variant in ["","_disabled"]:
			var ink := BRONZE if variant == "_disabled" else TEAL
			theme.set_icon("checked"+variant,widget,glyph(tick,ink))
			theme.set_icon("unchecked"+variant,widget,glyph(empty,BRONZE if variant == "_disabled" else BRASS))
			theme.set_icon("radio_checked"+variant,widget,glyph(selected,ink))
			theme.set_icon("radio_unchecked"+variant,widget,glyph(empty,BRASS))
	for widget in ["TabBar","TabContainer"]:
		var tabs := {"tab_selected":"pressed","tab_unselected":"normal","tab_hovered":"hover","tab_disabled":"disabled","tab_focus":"focus"}
		for tab in tabs: theme.set_stylebox(tab,widget,states[tabs[tab]])
		for turn in ["increment","decrement"]:
			theme.set_icon(turn,widget,glyph(right if turn == "increment" else left,BRASS))
	theme.set_stylebox("panel","TabContainer",frame(WALNUT,BRONZE))
	for widget in ["ItemList","Tree"]:
		theme.set_stylebox("panel",widget,inset(WALNUT,BRONZE,Vector2(6,4)))
		theme.set_stylebox("focus",widget,states.focus)
		theme.set_stylebox("selected",widget,states.pressed)
		theme.set_stylebox("selected_focus",widget,states.hover_pressed)
		theme.set_stylebox("hovered",widget,states.hover)
		theme.set_color("font_color",widget,PAPER)
		theme.set_color("font_selected_color",widget,Color("#fff4d9"))
	for widget in ["LineEdit","TextEdit"]:
		theme.set_stylebox("normal",widget,inset(WALNUT,BRONZE,Vector2(8,4)))
		theme.set_stylebox("read_only",widget,inset(WALNUT,BRONZE.darkened(.3),Vector2(8,4)))
		theme.set_stylebox("focus",widget,states.focus)
		theme.set_color("font_color",widget,PAPER)
		theme.set_color("caret_color",widget,TEAL)
		theme.set_color("selection_color",widget,FELT.lightened(.15))
	for widget in ["VScrollBar","HScrollBar","VSlider","HSlider"]:
		theme.set_stylebox("scroll",widget,strip(WALNUT,4))
		theme.set_stylebox("scroll_focus",widget,strip(WALNUT,4))
		theme.set_stylebox("grabber",widget,strip(BRONZE,4))
		theme.set_stylebox("grabber_highlight",widget,strip(BRASS,4))
		theme.set_stylebox("grabber_pressed",widget,strip(TEAL,4))
		theme.set_stylebox("slider",widget,strip(WALNUT,3))
		theme.set_stylebox("grabber_area",widget,strip(BRONZE,3))
		theme.set_stylebox("grabber_area_highlight",widget,strip(BRASS,3))
		if widget.ends_with("Slider"):
			for variant in ["","_highlight","_disabled"]:
				var ink := BRONZE if variant == "_disabled" else TEAL if variant == "_highlight" else BRASS
				theme.set_icon("grabber"+variant,widget,glyph(selected,ink))
	theme.set_stylebox("background","ProgressBar",inset(WALNUT,BRONZE,Vector2(3,3)))
	theme.set_stylebox("fill","ProgressBar",strip(FELT.lightened(.20),3))
	theme.set_color("font_color","ProgressBar",PAPER)
	skins[reading_size] = theme
	return theme
