extends RefCounted
## Local player identities and the root of each player's saved games.

const Storage = preload("res://scripts/career_storage.gd")
const ROOT := "user://players"
const INDEX := "user://players.cfg"
const QUICK := "user://quick-play.save"
const LEDGER := "user://career-achievements.save"

static func read() -> Dictionary:
	var file := FileAccess.open(INDEX,FileAccess.READ)
	var stored: Variant = file.get_var() if file else null
	return stored if stored is Dictionary else {"active":"","players":{},"imported":false}

static func path(id: String, filename: String) -> String:
	return filename if id.is_empty() else ROOT.path_join(id).path_join(filename.get_file())

static func identity(id: String) -> Dictionary:
	return read().get("players",{}).get(id,{})

static func activate(id: String) -> Error:
	var index := read()
	if not index.players.has(id): return ERR_DOES_NOT_EXIST
	index.active = id
	return Storage.new().atomic_write(INDEX,index)

static func create(player: Dictionary, legacy_quick: String) -> Error:
	var index := read()
	var id := str(ResourceUID.create_id())
	var directory := ROOT.path_join(id)
	var error := DirAccess.make_dir_recursive_absolute(directory)
	if error != OK: return error
	if not index.imported:
		error = import_legacy(id,legacy_quick)
		if error != OK:
			remove_contents(directory)
			return error
		index.imported = true
	index.players[id] = player
	index.active = id
	error = Storage.new().atomic_write(INDEX,index)
	if error != OK: remove_contents(directory)
	return error

static func import_legacy(id: String, legacy_quick: String) -> Error:
	for name: String in DirAccess.get_files_at("user://"):
		if not name.begins_with("ladder-v02") or not (name.ends_with(".save") or name.ends_with(".save.turn")):
			continue
		var error := DirAccess.copy_absolute("user://"+name,path(id,name))
		if error != OK: return error
	for mapping: Array in [[legacy_quick,QUICK],[legacy_quick+".turn",QUICK+".turn"],[LEDGER,LEDGER]]:
		if FileAccess.file_exists(mapping[0]):
			var error := DirAccess.copy_absolute(mapping[0],path(id,mapping[1]))
			if error != OK: return error
	return OK

static func edit(id: String, player: Dictionary) -> Error:
	var index := read()
	if not index.players.has(id): return ERR_DOES_NOT_EXIST
	index.players[id] = player
	return Storage.new().atomic_write(INDEX,index)

static func remove(id: String) -> Error:
	var index := read()
	if not id.is_valid_int() or not index.players.has(id): return ERR_DOES_NOT_EXIST
	var directory := ROOT.path_join(id)
	var retired := directory+".deleted"
	var error := DirAccess.rename_absolute(directory,retired)
	if error != OK: return error
	index.players.erase(id)
	if index.active == id:
		index.active = "" if index.players.is_empty() else index.players.keys()[0]
	error = Storage.new().atomic_write(INDEX,index)
	if error != OK:
		DirAccess.rename_absolute(retired,directory)
		return error
	remove_contents(retired)
	return OK

static func remove_contents(directory: String) -> void:
	for file: String in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	DirAccess.remove_absolute(directory)
