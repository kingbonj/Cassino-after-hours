extends RefCounted

const ItemNames = preload("res://scripts/item_names.gd")
const Notes = preload("res://scripts/item_inspection_notes.gd")

const Loot = preload("res://scripts/collectibles.gd")
const PAPER := Color("#f9e5bb")
const DESCRIPTION := Color("#d5c6b7")
const ROUTE := Color("#8ed8de")

# Measure at the chosen width before the popup is placed against the screen edge.
static func make(copy: String, font: Font, pixels: int, limit: float, omit_title := false) -> RichTextLabel:
	copy = Notes.with_note(copy)
	var block := RichTextLabel.new()
	block.fit_content = true
	block.scroll_active = false
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_font_override("normal_font",font)
	block.add_theme_font_size_override("normal_font_size",pixels)
	block.add_theme_color_override("default_color",PAPER)
	block.add_theme_constant_override("line_separation",1)
	var bold := FontVariation.new()
	bold.base_font = font
	bold.variation_embolden = 0.55
	var lines := copy.split("\n",false)
	var tier := -1
	if lines.size() > 1: tier = Loot.NAMES.find(lines[1].get_slice(" · ",0))
	var width := 1.0
	for i in range(1 if omit_title else 0,lines.size()):
		var line := lines[i]
		var face := font
		var colour := PAPER
		if i == 0:
			face = bold
			if tier >= 0: colour = Loot.COLOURS[tier]
		elif i == 1 and tier >= 0:
			colour = Loot.COLOURS[tier]
		elif tier >= 0 and i >= 3 and i == lines.size()-1 and (i >= 4 or not lines[2].begins_with("Equip in ")):
			colour = DESCRIPTION
		if block.get_parsed_text() != "":
			ItemNames.append(block,"\n")
			if i != 1 or tier < 0:
				block.push_font_size(maxi(4,pixels/3))
				ItemNames.append(block,"\n")
				block.pop()
		block.push_font(face,pixels)
		block.push_color(colour)
		var path_start := line.find("Main Menu →")
		if path_start >= 0 and "Main Menu → Collection → Items" in line:
			var path := "Main Menu → Collection → Items"
			ItemNames.append(block,line.left(path_start))
			block.push_color(ROUTE)
			ItemNames.append(block,path)
			block.pop()
			ItemNames.append(block,line.substr(path_start+path.length()))
		elif " → " in line or " > " in line:
			block.push_color(ROUTE)
			ItemNames.append(block,line)
			block.pop()
		else:
			ItemNames.append(block,line)
		block.pop()
		block.pop()
		width = maxf(width,face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x+3)
	width = minf(ceilf(width),maxf(1,limit))
	block.custom_minimum_size.x = width
	block.size.x = width
	return block
