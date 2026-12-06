extends VBoxContainer

var main: VBoxContainer
var room: VBoxContainer
var cards: VBoxContainer
var people: VBoxContainer
var active: VBoxContainer
var return_focus: Control
var main_scroll := 0

func setup(parent: VBoxContainer) -> void:
	name = "StaffTopics"
	parent.add_child(self)
	main = column()
	room = column()
	cards = column()
	people = column()
	main.show()
	active = main

func column() -> VBoxContainer:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation",4)
	add_child(group)
	group.hide()
	return group

func open(group: VBoxContainer) -> void:
	if group == active: return
	if active == main:
		main_scroll = get_parent().get_parent().scroll_vertical
		return_focus = get_viewport().gui_get_focus_owner()
	active.hide()
	active = group
	group.show()
	var scroller := get_parent().get_parent() as ScrollContainer
	scroller.scroll_vertical = 0
	var dialogue := scroller.get_parent().get_node_or_null("DialogueBox") as Panel
	if dialogue:
		preload("res://scripts/dialogue_layout.gd").fit(weakref(dialogue),544.0)
	if group == main:
		if is_instance_valid(return_focus) and return_focus.is_visible_in_tree(): return_focus.grab_focus()
		scroller.set_deferred("scroll_vertical",main_scroll)
	else:
		for choice in group.find_children("*","Button",true,false):
			if choice.is_visible_in_tree() and (not choice.disabled or choice.has_meta("inspect_unavailable")):
				choice.grab_focus()
				break

func back() -> bool:
	if active == main: return false
	open(main)
	return true
