extends RefCounted

const READ_COLOUR := Color("#a6a2ad")

static func read_before(game, actor: String, question: String, answer: String) -> bool:
	var file: Dictionary = game.circuit_file()
	return file.get("enquiries_read",{}).get(actor,{}).get(question,"") == answer and not answer.is_empty()

static func muted(option: Button, tip: String) -> void:
	for state in ["font_color","font_focus_color","font_hover_color","font_pressed_color"]:
		option.add_theme_color_override(state,READ_COLOUR)
	option.tooltip_text = tip
	option.accessibility_description = tip

# Only informational replies use this marker. Reading the same answer again
# never reruns a quest decision or a relationship award.
static func enquiry(option: Button, game, actor: String, answer: String) -> void:
	if read_before(game,actor,option.text,answer):
		muted(option,"Already discussed. Ask again to hear the answer.")

static func open(game, actor: String, question: String, answer: String, present: Callable) -> void:
	question = game.Ninth.display(game,question)
	if not read_before(game,actor,question,answer):
		var history: Dictionary = game.circuit_file().get_or_add("enquiries_read",{}).get_or_add(actor,{})
		var old: String = history.get(question,"")
		history[question] = answer
		if game.save() != OK:
			if old.is_empty(): history.erase(question)
			else: history[question] = old
			game.capture_snapshot()
	present.call()
