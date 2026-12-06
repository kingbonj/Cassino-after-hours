extends RefCounted

const HUD = preload("res://scripts/brass_hud.gd")

static func grid(parent: Control) -> GridContainer:
	var menu := GridContainer.new()
	menu.name = "DrinkMenu"
	menu.columns = 2
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_theme_constant_override("h_separation",10)
	menu.add_theme_constant_override("v_separation",8)
	parent.add_child(menu)
	return menu

static func card(menu: GridContainer, art: GeneratedArt, drink: Dictionary, effect_text: String,
		preparation: String, timing_text: String, caption: String, reserved := false) -> Button:
	var ink := DrinkService.colour(drink)
	var card := PanelContainer.new()
	card.name = drink.id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var normal := HUD.inset(HUD.WALNUT,HUD.BRONZE,Vector2(9,7))
	var highlighted := HUD.inset(HUD.FELT.darkened(.35),HUD.BRASS,Vector2(9,7))
	var update_plate := func(active: bool): card.add_theme_stylebox_override("panel",highlighted if active or reserved else normal)
	update_plate.call(false)
	menu.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	card.add_child(row)
	var preview := TextureRect.new()
	preview.name = "DrinkArt"
	preview.texture = DrinkService.artwork(art,drink)
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size = Vector2(60,76)
	preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(preview)
	var separator := VSeparator.new()
	separator.add_theme_constant_override("separation",1)
	var line := StyleBoxLine.new()
	line.color = HUD.BRONZE.darkened(.25)
	line.thickness = 1
	line.vertical = true
	separator.add_theme_stylebox_override("separator",line)
	row.add_child(separator)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",2)
	row.add_child(copy)
	var qualifier_badge := preparation.begins_with("×") and preparation.ends_with(" qualifier score")
	var heading_parent: Container = copy
	if qualifier_badge:
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation",6)
		copy.add_child(top)
		heading_parent = top
	var heading := Label.new()
	heading.name = "DrinkName"
	heading.text = drink.name
	heading.add_theme_font_size_override("font_size",FrontSettings.reading_size(17))
	heading.add_theme_color_override("font_color",ink)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_parent.add_child(heading)
	if qualifier_badge:
		var multiplier := Label.new()
		multiplier.name = "DrinkPreparation"
		multiplier.text = preparation.trim_suffix(" score")
		multiplier.add_theme_font_size_override("font_size",FrontSettings.reading_size(13))
		multiplier.add_theme_color_override("font_color",HUD.QUIET_INK)
		heading_parent.add_child(multiplier)
	var effect := Label.new()
	effect.name = "DrinkEffect"
	effect.text = effect_text
	effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	effect.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect.add_theme_font_size_override("font_size",FrontSettings.reading_size(15))
	effect.add_theme_color_override("font_color",HUD.PAPER)
	copy.add_child(effect)
	if not preparation.is_empty() and not qualifier_badge:
		var fit := Label.new()
		fit.name = "DrinkPreparation"
		fit.text = preparation
		fit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fit.add_theme_font_size_override("font_size",FrontSettings.reading_size(13))
		fit.add_theme_color_override("font_color",HUD.QUIET_INK)
		copy.add_child(fit)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",7)
	copy.add_child(actions)
	var timing := Label.new()
	timing.name = "DrinkTiming"
	timing.text = timing_text.replace("\n", " · ")
	timing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timing.add_theme_font_size_override("font_size",FrontSettings.reading_size(13))
	timing.add_theme_color_override("font_color",HUD.QUIET_INK)
	actions.add_child(timing)
	var order := Button.new()
	order.text = caption
	order.name = "Order"
	order.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	HUD.style_action(order,HUD.ActionStyle.TABLE_TOOL)
	order.custom_minimum_size.y = 29
	order.size_flags_vertical = Control.SIZE_SHRINK_END
	order.add_theme_font_size_override("font_size",FrontSettings.reading_size(14))
	actions.add_child(order)
	order.focus_entered.connect(update_plate.bind(true))
	order.focus_exited.connect(func(): update_plate.call(order.is_hovered()))
	order.mouse_entered.connect(func(): update_plate.call(not order.disabled))
	order.mouse_exited.connect(func(): update_plate.call(order.has_focus()))
	return order
