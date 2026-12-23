extends SceneTree

var failures := 0

func _initialize() -> void:
	_scan_scripts("res://scripts")
	var main_scene := load("res://scenes/main.tscn")
	if main_scene == null:
		push_error("Could not load main scene.")
		failures += 1
	if failures > 0:
		push_error("GDScript validation failed: %d issue(s)." % failures)
		quit(1)
	else:
		print("GDScript validation passed.")
		quit(0)

func _scan_scripts(directory_path: String) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("Could not open directory: " + directory_path)
		failures += 1
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while not entry.is_empty():
		if entry != "." and entry != "..":
			var entry_path := directory_path.path_join(entry)
			if directory.current_is_dir():
				_scan_scripts(entry_path)
			elif entry.ends_with(".gd"):
				var resource: Resource = load(entry_path)
				if resource == null or not (resource is Script):
					push_error("Could not compile script: " + entry_path)
					failures += 1
				else:
					var compile_result: Error = (resource as Script).reload()
					if compile_result != OK:
						push_error("Script reload failed: " + entry_path)
						failures += 1
		entry = directory.get_next()
	directory.list_dir_end()
