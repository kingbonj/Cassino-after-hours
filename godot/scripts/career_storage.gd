extends RefCounted

# A checkpoint is portable on its own. Between checkpoints the small turn file
# records differences from that exact generation, including the current hand.
var baseline := {}
var generation := ""
var checkpoint_path := ""
var archived_runs: Dictionary
var archive_size := 0
var archive_bytes := PackedByteArray()

func invalidate_archive() -> void:
	generation = ""
	archived_runs = {}
	archive_bytes.clear()
	archive_size = 0

func active_records(profile: Dictionary) -> Dictionary:
	var records := profile.duplicate()
	if profile.has("personas"):
		var cast: Dictionary = profile.personas.duplicate()
		cast.erase("runs")
		records.personas = cast
	return records

func read(path: String) -> Dictionary:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file: return {}
	var data = file.get_var()
	if not data is Dictionary or not data.get("colors") is Dictionary: return {}
	var token: String = data.get("_checkpoint","")
	data.erase("_checkpoint")
	var packed: PackedByteArray = data.get("_careers",PackedByteArray())
	data.erase("_careers")
	var unpacked_size: int = data.get("_career_size",0)
	data.erase("_career_size")
	if not packed.is_empty():
		if unpacked_size <= 0 or not data.get("personas") is Dictionary: return {}
		var restored = bytes_to_var(packed.decompress(unpacked_size,FileAccess.COMPRESSION_ZSTD))
		if not restored is Dictionary: return {}
		data.personas.runs = restored
		archived_runs = restored
		archive_bytes = packed
		archive_size = unpacked_size
	checkpoint_path = path
	generation = token
	baseline = active_records(data).duplicate(true)
	if token != "" and FileAccess.file_exists(path+".turn"):
		var journal := FileAccess.open(path+".turn",FileAccess.READ)
		var patch = journal.get_var() if journal else null
		if patch is Dictionary and patch.get("base","") == token and patch.get("edits") is Array:
			var runs: Dictionary = data.get("personas",{}).get("runs",{})
			if not apply_edits(data,patch.edits):
				# Retain the last complete checkpoint if the turn journal was damaged.
				data = baseline.duplicate(true)
				if data.has("personas"): data.personas.runs = runs
	if data.has("personas"): data.personas.get_or_add("runs",{})
	return data

func apply_edits(records: Dictionary, edits: Array) -> bool:
	for row in edits:
		if not row is Array or row.size() not in [1,2]: return false
		if not row[0] is Array or row[0].is_empty(): return false
		var keys: Array = row[0]
		var target := records
		for key in keys.slice(0,-1):
			if not target.get(key) is Dictionary: return false
			target = target[key]
		if row.size() == 1:
			target.erase(keys.back())
		else:
			target[keys.back()] = row[1]
	return records.get("colors") is Dictionary

func changes(old: Dictionary, current: Dictionary, prefix: Array, edits: Array) -> void:
	for key in old:
		if not current.has(key): edits.append([prefix+[key]])
	for key in current:
		if old.has(key) and current[key] == old[key]: continue
		var path := prefix + [key]
		if old.get(key) is Dictionary and current[key] is Dictionary:
			changes(old[key],current[key],path,edits)
		else: edits.append([path,current[key]])

func store(path: String, profile: Dictionary, turn: bool) -> Error:
	var records := active_records(profile)
	if turn and path == checkpoint_path and not generation.is_empty() and FileAccess.file_exists(path):
		var edits := []
		changes(baseline,records,[],edits)
		return atomic_write(path+".turn",{"base":generation,"edits":edits})
	var next := records.duplicate()
	var runs: Dictionary = profile.get("personas",{}).get("runs",{})
	if not runs.is_empty():
		if archive_bytes.is_empty() or not is_same(archived_runs,runs):
			var raw := var_to_bytes(runs)
			archive_size = raw.size()
			archive_bytes = raw.compress(FileAccess.COMPRESSION_ZSTD)
			archived_runs = runs
		next._careers = archive_bytes
		next._career_size = archive_size
	var token := ResourceUID.create_id()
	next._checkpoint = str(token)
	var err := atomic_write(path,next)
	if err == OK:
		baseline = records.duplicate(true)
		generation = next._checkpoint
		checkpoint_path = path
		if FileAccess.file_exists(path+".turn"): DirAccess.remove_absolute(path+".turn")
	return err

func atomic_write(path: String, value: Dictionary) -> Error:
	var temporary := "%s.%s.%s.tmp" % [path,OS.get_process_id(),get_instance_id()]
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if not file: return FileAccess.get_open_error()
	file.store_var(value)
	file.flush()
	var err := file.get_error()
	file.close()
	if err == OK: err = DirAccess.rename_absolute(temporary,path)
	if err != OK: DirAccess.remove_absolute(temporary)
	return err
