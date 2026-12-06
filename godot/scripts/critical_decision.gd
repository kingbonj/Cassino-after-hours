extends Button

const Indicators = preload("res://scripts/quest_indicators.gd")
const CAPTION := "Critical decision"
const ABANDON_WARNING := "This will permanently end this questline for this playthrough. You cannot return to finish it. Any choices or rewards that depended on finishing it will be lost."

func _init() -> void:
	name = "CriticalDecision"
	icon = Indicators.texture("!",Indicators.CRITICAL)
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_constant_override("icon_max_width",25)
	tooltip_text = CAPTION
	accessibility_name = CAPTION
	custom_minimum_size = Vector2(30,28)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state in ["normal","hover","pressed","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	# Keep the normal keyboard focus ring. The badge has no game action.
	mouse_default_cursor_shape = Control.CURSOR_ARROW

