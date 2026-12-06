extends RefCounted

static func populate(rows: VBoxContainer, game, at_home: bool, open: Callable, refresh: Callable, subset: Array = []) -> void:
	var requests: Array = game.Requests.entries(game) if subset.is_empty() else subset
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.text = "No outstanding requests." if requests.is_empty() else "You can speak to venue callers after the deal. Leaving after a win can close their requests. Dismissing sends no reply."
	rows.add_child(hint)
	for request in requests:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var caption := str(request.subject) + "\n" + str(request.place)
		var read := Button.new()
		read.text = caption
		read.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		read.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		read.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var at_table: bool = game.Requests.at_venue(request.kind)
		read.disabled = not at_home and request.kind in ["fan","carbon","favor"]
		if at_home and at_table: read.text = caption + " · Directions"
		read.tooltip_text = "Open this conversation."
		if at_home and at_table: read.tooltip_text = "Read the address and where to find the caller."
		if read.disabled: read.tooltip_text = "Open Requests at the apartment to answer."
		read.pressed.connect(open.bind(request))
		row.add_child(read)
		var ignore := Button.new()
		ignore.text = "Dismiss"
		ignore.accessibility_name = "Dismiss · " + str(request.subject)
		ignore.tooltip_text = "Remove this request without replying."
		row.add_child(ignore)
		ignore.pressed.connect(func():
			read.hide()
			ignore.hide()
			var question := Label.new()
			question.text = "Dismiss permanently?\n" + str(request.subject)
			question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(question)
			var keep := Button.new()
			keep.text = "Keep request"
			row.add_child(keep)
			keep.pressed.connect(refresh)
			keep.grab_focus()
			var confirm := Button.new()
			confirm.text = "Yes, dismiss"
			row.add_child(confirm)
			confirm.pressed.connect(func():
				if game.Requests.dismiss(game,request): refresh.call()
				else: hint.text = "Could not dismiss this request. Please try again."))
