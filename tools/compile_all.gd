extends SceneTree
## Loads every script in the game and exits with 1 if any of them does not compile.

func _init() -> void:
	var failed := 0
	var total := 0
	var folders: Array[String] = ["res://"]
	while folders:
		var folder: String = folders.pop_back()
		for d in DirAccess.get_directories_at(folder):
			if not d.begins_with("."): folders.append(folder.path_join(d))
		for f in DirAccess.get_files_at(folder):
			if f.get_extension() != "gd": continue
			total += 1
			var s: GDScript = load(folder.path_join(f))
			if s == null or not (s.can_instantiate() or s.is_abstract()):
				failed += 1
				print("FAILED ", folder.path_join(f))
	print("compiled ", total, " failed ", failed)
	quit(1 if failed else 0)
