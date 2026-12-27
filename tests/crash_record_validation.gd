extends SceneTree

# What the game writes down when it stopped without closing (CrashRecord), and the credits its licences ask for.

const FOLDER: String = "user://test_crash_record"

var failure_count: int = 0

func _init() -> void:
	call_deferred("run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failure_count += 1
		push_error("FAILED: " + message)

func clear(folder: String) -> void:
	for inner: String in DirAccess.get_directories_at(folder):
		clear(folder.path_join(inner))
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)

func write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)

func run() -> void:
	clear(FOLDER)
	DirAccess.make_dir_recursive_absolute(FOLDER.path_join("logs"))
	CrashRecord.folder = FOLDER
	_check(CrashRecord.begin() == "", "the first start has nothing to tell")
	CrashRecord.end()
	_check(CrashRecord.begin() == "", "nor one after a proper end")
	var home: String = OS.get_environment("USERPROFILE") if OS.get_environment("USERPROFILE") != "" else OS.get_environment("HOME")
	write(FOLDER.path_join("logs/godot2026-01-01T10.00.00.log"), "an older session")
	write(FOLDER.path_join("logs/godot2026-01-02T10.00.00.log"), "x".repeat(CrashRecord.LOG_BYTES) + "\nit fell over at %s/saves" % home.replace("\\", "/"))
	write(FOLDER.path_join("logs/godot.log"), "this session")
	var path: String = CrashRecord.begin()
	var text: String = FileAccess.get_file_as_string(path)
	_check(path != "" and text.contains("it fell over at ~/saves") and text.contains("Started ") and text.contains("Godot 4"), "after one that never closed, its log's end and the build are kept")
	_check(home == "" or not text.contains(home) and not text.contains(home.replace("\\", "/")), "and the player's own folder isn't named")
	_check(not text.contains("this session") and not text.contains("an older session") and text.length() < CrashRecord.LOG_BYTES + 2000, "only that session's, and only its end")
	for index in range(CrashRecord.KEPT + 3):
		write(FOLDER.path_join("crashes/crash_2025-01-%02d.txt" % (index + 1)), "old")
	CrashRecord.begin()
	_check(DirAccess.get_files_at(FOLDER.path_join("crashes")).size() == CrashRecord.KEPT and FileAccess.file_exists(path), "the oldest go first")
	clear(FOLDER)

	var parts: Array[Dictionary] = Credits.tell()
	var told: String = str(parts)
	_check(told.contains("Permission is hereby granted") and told.contains("Juan Linietsky") and told.contains("FreeType") and told.contains("Expat"), "the engine's licence and those of what is in it")
	var menu: GameMenu = GameMenu.new()
	menu.setup(SaveStore.new("user://test_crash_record_saves"))
	root.add_child(menu)
	menu.show_start()
	var plain: int = menu.content.get_child_count()
	menu.crash_record = path
	menu.show_start()
	_check(menu.content.get_child_count() == plain + 2, "the start page says so")
	menu.show_credits(menu.show_start)
	_check(menu.content.find_children("*", "RichTextLabel", true, false).size() == 1, "and the credits open")
	menu.go_back()
	_check(menu.content.get_child_count() == plain + 2, "and close")
	menu.free()
	if failure_count > 0:
		push_error("Crash record validation failed: %d failure(s)" % failure_count)
		quit(1)
		return
	print("Crash record validation passed.")
	quit()
