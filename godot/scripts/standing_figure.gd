extends TextureRect

# Column coordinates belong to the dialogue layout. The floor belongs to the viewport.
const BODY_HEIGHT := 384.0

var column_left := 10.0
var column_width := 350.0
var floor_inset := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	get_viewport().size_changed.connect(place)
	get_parent_control().resized.connect(place)
	place()

func present(actor: String, art: Texture2D, left := 10.0, width := 350.0) -> void:
	texture = art
	column_left = left
	column_width = width
	set_meta("character",actor)
	set_meta("pose","standing")
	visible = art != null
	if is_inside_tree(): place()

func place() -> void:
	if not texture or not is_inside_tree(): return
	var parent_layout := get_parent_control()
	var visible_area := get_viewport_rect()
	var inverse := parent_layout.get_global_transform_with_canvas().affine_inverse()
	var floor_y := (inverse * visible_area.end).y - floor_inset
	var headroom := (inverse * visible_area.position).y + 88
	var source := texture.get_size()
	var standing_height := BODY_HEIGHT * .76 if get_meta("character", "") == "Child" else BODY_HEIGHT
	var factor := minf(minf(standing_height,floor_y-headroom)/source.y,column_width/source.x)
	size = (source*factor).round()
	position = Vector2(roundf(column_left+(column_width-size.x)*.5),floor_y-size.y)
