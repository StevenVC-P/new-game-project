class_name CrashRecord
extends RefCounted

# What was happening when the game last stopped without closing. A marker is written when the game starts and taken away
# when it quits, so a marker already there means it never got to. The engine keeps the last few sessions' logs; the one
# that ended so is copied, with the build and the machine named, where a player can find it and send it if they choose.
# Nothing is sent by the game, and the player's own folder is written as "~".

# Where it is all kept; tests use a folder of their own.
static var folder: String = "user://"
const MARKER: String = "running.txt"
const RECORDS: String = "crashes"
const KEPT: int = 10
# The end of a log is what matters, and a long game's can be large.
const LOG_BYTES: int = 400000

# At the game's start. The path of a record just made, "" when last time ended well.
static func begin() -> String:
	var marker: String = folder.path_join(MARKER)
	var made: String = ""
	if FileAccess.file_exists(marker):
		made = write(FileAccess.get_file_as_string(marker))
	var file: FileAccess = FileAccess.open(marker, FileAccess.WRITE)
	if file != null:
		file.store_string("Started %s, build %s" % [Time.get_datetime_string_from_system(false, true), get_build()])
	return made

# At its proper end.
static func end() -> void:
	DirAccess.remove_absolute(folder.path_join(MARKER))

static func get_build() -> String:
	return "%s %s, Godot %s" % [ProjectSettings.get_setting("application/config/name", ""), ProjectSettings.get_setting("application/config/version", "?"), Engine.get_version_info()["string"]]

static func write(session: String) -> String:
	var records: String = folder.path_join(RECORDS)
	DirAccess.make_dir_recursive_absolute(records)
	var path: String = records.path_join("crash_%s.txt" % Time.get_datetime_string_from_system().replace(":", "-"))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string("\n".join([
		"This session of the game stopped without closing.", session,
		"%s, %s" % [OS.get_distribution_name(), OS.get_version()],
		"%s, %d threads, %d MB of memory" % [OS.get_processor_name(), OS.get_processor_count(), int(OS.get_memory_info().get("physical", 0)) / 1048576],
		"%s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()],
		"", "--- The end of its log ---", hide_home(read_last_log()), ""]))
	file.close()
	var all: Array = Array(DirAccess.get_files_at(records)).filter(func(name: String) -> bool: return name.begins_with("crash_"))
	all.sort()
	for old: String in all.slice(0, maxi(0, all.size() - KEPT)):
		DirAccess.remove_absolute(records.path_join(old))
	return path

# The session before this one's: the engine writes godot.log, and renames it by its time when the next begins.
static func read_last_log() -> String:
	var logs: String = folder.path_join("logs")
	var newest: String = ""
	for name: String in DirAccess.get_files_at(logs):
		if name != "godot.log" and name.ends_with(".log") and name > newest:
			newest = name
	if newest == "":
		return "No log was kept."
	var file: FileAccess = FileAccess.open(logs.path_join(newest), FileAccess.READ)
	if file == null:
		return "Its log could not be read."
	file.seek(maxi(0, file.get_length() - LOG_BYTES))
	return file.get_buffer(LOG_BYTES).get_string_from_utf8()

static func hide_home(text: String) -> String:
	for variable: String in ["USERPROFILE", "HOME"]:
		var home: String = OS.get_environment(variable)
		if home != "":
			text = text.replacen(home, "~").replacen(home.replace("\\", "/"), "~")
	return text
