extends SceneTree
## External harness only. The actual room, assets and game scripts must
## resolve through --main-pack. No copy of the test ships to players.
func _initialize() -> void:
	call_deferred("_begin")

func _begin() -> void:
	var script_path := OS.get_environment("STARFALL_PACK_CHECK").replace("\\","/")
	var test_path := (script_path.ends_with("/room_3d/party_check.gd")
		or script_path.ends_with("/room_3d/combat_party_check.gd")
		or script_path.ends_with("/room_3d/living_party_check.gd")
		or script_path.ends_with("/room_3d/kitchen_party_check.gd")
		or script_path.ends_with("/room_3d/halls_party_check.gd")
		or script_path.ends_with("/room_3d/guild_party_check.gd")
		or script_path.ends_with("/room_3d/branch_party_check.gd")
		or script_path.ends_with("/room_3d/depth_party_check.gd")
		or script_path.ends_with("/room_3d/cottage_party_check.gd")
		or script_path.ends_with("/room_3d/quay_party_check.gd")
		or script_path.ends_with("/room_3d/wild_party_check.gd"))
	if not test_path or not OS.get_user_data_dir().contains("starfall-party-"):
		push_error("Run via party_check.mjs with isolated profiles.")
		quit(1)
		return
	if ResourceLoader.exists("res://room_3d/party_check.gd"):
		push_error("Expected a release pack without project tests.")
		quit(1)
		return
	var check := load(script_path) as GDScript
	if check==null or not check.can_instantiate():
		push_error("Could not load the external party test.")
		quit(1)
		return
	# ENet uses the complete node path, including this parent, on all peers.
	var test: Node = check.new()
	test.name = "PartyCheck"
	root.add_child(test)
	current_scene = test
