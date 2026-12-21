extends SceneTree
## Build the six fixed starter cards from the same game models, lighting
## and pose as the interactive preview. Run with -- --bake-portraits.
func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	var folder := OS.get_user_data_dir().replace("\\","/")
	if not folder.contains("/StarfallChecks-") or DisplayServer.get_name()=="headless" or "--bake-portraits" not in OS.get_cmdline_user_args():
		push_error("Use a fresh StarfallChecks- profile, real renderer and -- --bake-portraits.")
		quit(2)
		return
	# Load after autoloads. No need for the lodge, a camera route or a save.
	var stage = load("res://room_3d/character_stage.gd").new()
	var looks = load("res://room_3d/character_look.gd")
	var holder := Control.new()
	root.add_child(holder)
	var views: Array[SubViewport] = []
	for i in looks.PRESETS.size():
		var view:SubViewport = stage._studio(holder,stage.CARD_RECT,true)
		var bust = stage.Model.new()
		view.add_child(bust)
		bust.build(stage.kit,0,looks.preset(i))
		bust.rotation.y = stage.START_YAW
		bust.pose(0,0,0)
		views.append(view)
	await RenderingServer.frame_post_draw
	var tile:Vector2i = stage.TILE
	var strip := Image.create_empty(tile.x*views.size(),tile.y,false,Image.FORMAT_RGBA8)
	for i in views.size():
		var image := views[i].get_texture().get_image()
		if image==null or image.get_size()!=tile or not image.get_used_rect().has_area():
			push_error("Missing portrait "+str(i))
			stage.free()
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		strip.blit_rect(image,Rect2i(Vector2i.ZERO,tile),Vector2i.RIGHT*tile.x*i)
	var texture := ImageTexture.create_from_image(strip)
	var result := ResourceSaver.save(texture,stage.PORTRAITS,ResourceSaver.FLAG_COMPRESS)
	stage.free()
	if result!=OK:
		push_error(error_string(result))
		quit(1)
		return
	print("Baked ",views.size()," portraits at ",strip.get_size())
	quit(0)
