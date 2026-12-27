class_name SaveStore
extends RefCounted

# Saved games on disk: one file per slot, holding a header (what the load list shows, see
# GameState.describe) and then the game state (GameState.capture).
#
# Files are Godot's binary Variant encoding, zstd-compressed. JSON would round floats and needs
# type tags for vectors and typed arrays; this keeps every value exact. Objects are never
# decoded (FileAccess.get_var's default), so a save file cannot run code.

const AUTOSAVE_SLOT: String = "Autosave"
const EXTENSION: String = ".save"

var directory: String

func _init(save_directory: String = "user://saves") -> void:
	directory = save_directory

func slot_path(slot_name: String) -> String:
	var file_name: String = ""
	for character: String in slot_name.strip_edges().to_lower():
		file_name += character if character.is_valid_identifier() or character.is_valid_int() else "-"
	file_name = file_name.strip_edges().trim_prefix("-").trim_suffix("-")
	return directory.path_join((file_name if file_name != "" else "save") + EXTENSION)

func write(slot_name: String, header: Dictionary, state: Dictionary) -> Error:
	wait()
	return write_file(slot_name, header, state)

# Written while the game plays on, as a grown realm's takes longer than a frame. `state` must be a copy nothing else
# changes (GameState.capture). Whatever else the store is asked waits for it.
func write_later(slot_name: String, header: Dictionary, state: Dictionary) -> void:
	wait()
	_writing = WorkerThreadPool.add_task(func() -> void: _error = write_file(slot_name, header, state), false, "Saving")

# Until nothing is being written. Returns how the last write went.
func wait() -> Error:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1
		if _error != OK:
			push_warning("Autosave failed: " + error_string(_error))
	return _error

var _writing: int = -1
var _error: Error = OK

func write_file(slot_name: String, header: Dictionary, state: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(directory)
	var path: String = slot_path(slot_name)
	# Write beside the old save and swap it in, so a crash mid-write never loses the last good save.
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open_compressed(temporary, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(header)
	file.store_var(state)
	var error: Error = file.get_error()
	file.close()
	# A full disk shows only once the file is closed, and must not cost the last good save.
	if error == OK and not is_whole(temporary):
		error = ERR_FILE_CANT_WRITE
	if error != OK:
		DirAccess.remove_absolute(temporary)
		return error
	# Rename replaces the old file in one step.
	return DirAccess.rename_absolute(temporary, path)

# Whether a compressed file was written to its end: Godot closes one with the same four letters it opens it with.
static func is_whole(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return false
	var first: PackedByteArray = file.get_buffer(4)
	file.seek_end(-4)
	return file.get_buffer(4) == first

# Headers of every readable save, newest first, each with its "path".
func list() -> Array[Dictionary]:
	wait()
	var saves: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(directory):
		return saves
	for file_name: String in DirAccess.get_files_at(directory):
		if not file_name.ends_with(EXTENSION):
			continue
		var header: Dictionary = read_header(directory.path_join(file_name))
		if not header.is_empty():
			saves.append(header)
	saves.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["saved_unix"]) > int(b["saved_unix"]) or (int(a["saved_unix"]) == int(b["saved_unix"]) and String(a["path"]) < String(b["path"])))
	return saves

func latest() -> Dictionary:
	var saves: Array[Dictionary] = list()
	return saves[0] if not saves.is_empty() else {}

# {} when the file is missing, unreadable, or from a newer build.
func read_header(path: String) -> Dictionary:
	wait()
	var file: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return {}
	var header: Variant = file.get_var()
	if not header is Dictionary or int((header as Dictionary).get("format", 0)) > GameState.FORMAT:
		return {}
	header["path"] = path
	return header

func read_state(path: String) -> Dictionary:
	wait()
	var file: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return {}
	file.get_var()
	var state: Variant = file.get_var()
	return state if state is Dictionary else {}

func delete(path: String) -> Error:
	wait()
	return DirAccess.remove_absolute(path)
