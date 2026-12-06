extends Button

const HUD = preload("res://scripts/brass_hud.gd")
const PIXEL = preload("res://assets/art/CassinoPixel.ttf")

func setup_face(texture: Texture2D, dimensions: Vector2) -> void:
	size = dimensions
	var blank := StyleBoxEmpty.new()
	for style in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(style, blank)
	add_theme_stylebox_override("focus",HUD.focus_frame())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var face := TextureRect.new()
	face.texture = texture
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_SCALE
	face.size = dimensions
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	add_child(face)

var lift_tween: Tween
var artwork_positions: Array[Vector2] = []
var tooltip_lines: Array[Dictionary] = []

func enable_lift() -> void:
	for child in get_children():
		artwork_positions.append(child.position)
	mouse_entered.connect(update_lift)
	mouse_exited.connect(update_lift)
	focus_entered.connect(update_lift)
	focus_exited.connect(update_lift)

func update_lift() -> void:
	if lift_tween:
		lift_tween.kill()
	lift_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var offset := Vector2.UP * 3 if is_hovered() or has_focus() else Vector2.ZERO
	for index in artwork_positions.size():
		lift_tween.tween_property(get_child(index), "position", artwork_positions[index] + offset, .12)

func _make_custom_tooltip(_copy: String) -> Object:
	var tooltip := PanelContainer.new()
	tooltip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tooltip.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(10,8)))
	tooltip.add_child(make_inspection_rows())
	return tooltip

func make_inspection_rows() -> VBoxContainer:
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = 280
	rows.size.x = 280
	rows.add_theme_constant_override("separation", 5)
	for line in tooltip_lines:
		var prose := Label.new()
		prose.custom_minimum_size.x = 280
		prose.size.x = 280
		prose.text = line.text
		prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prose.add_theme_font_override("font", PIXEL)
		prose.add_theme_font_size_override("font_size", 15)
		prose.add_theme_color_override("font_color", line.ink)
		rows.add_child(prose)
	return rows
