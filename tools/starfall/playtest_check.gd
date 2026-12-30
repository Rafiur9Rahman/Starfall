extends SceneTree
## Loads only the external test driver. All runtime preloads resolve in
## the freshly extracted game, including the packed Windows resources.
func _initialize() -> void:
	call_deferred("_begin")

func _begin() -> void:
	var driver := OS.get_environment("STARFALL_PLAYTEST_CHECK").replace("\\","/")
	const ALLOWED := ["armoury_check.gd","armoury_field_check.gd","combat_check.gd","living_check.gd","road_book_check.gd","traffic_check.gd",
		"companions_check.gd","mail_coach_check.gd","guild_check.gd","postings_check.gd",
		"branch_check.gd","escort_check.gd","keeper_check.gd","counter_check.gd","standing_check.gd",
		"survey_check.gd","descent_check.gd","hollows_check.gd","underways_check.gd","company_check.gd","cottage_check.gd","quay_check.gd"]
	if driver.get_file() not in ALLOWED or not driver.is_absolute_path() or not OS.get_user_data_dir().contains("StarfallChecks-"):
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
