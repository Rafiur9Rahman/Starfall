extends SceneTree
## Loads only the external test driver. All runtime preloads resolve in
## the freshly extracted game, including the packed Windows resources.
func _initialize() -> void:
	call_deferred("_begin")

func _begin() -> void:
	var driver := OS.get_environment("STARFALL_PLAYTEST_CHECK").replace("\\","/")
	if not driver.ends_with("/combat_check.gd") or not OS.get_user_data_dir().contains("StarfallChecks-"):
		push_error("Run from build_playtest.py with an isolated profile.")
		quit(2)
		return
	if ResourceLoader.exists("res://room_3d/check.gd") or FileAccess.file_exists("res://tools/attack_studio_v3/Studio/project.godot"):
		push_error("Expected the standalone runtime only.")
		quit(2)
		return
	var script := load(driver) as GDScript
	if script==null or not script.can_instantiate():
		push_error("External check could not load against this game.")
		quit(2)
		return
	var check:Node = script.new()
	root.add_child(check)
	current_scene = check
