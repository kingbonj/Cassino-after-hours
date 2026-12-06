extends RefCounted

const DATA = preload("res://data/item_inspection_notes.json")

static func with_note(copy: String) -> String:
	if DATA.data.is_empty() or copy.is_empty(): return copy
	var key := copy.get_slice("\n",0).strip_edges().to_lower().replace("’","'")
	var note: String = DATA.data.get(key,"")
	if note.is_empty() or copy.ends_with("\n"+note): return copy
	return copy+"\n\n"+note
