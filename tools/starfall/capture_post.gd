extends "controller_post.gd"
## Record the same two controller runs without changing time, pose or camera.
## Use the ordinary renderer with --disable-render-loop --fixed-fps 60.
## The inherited launcher requires a disposable StarfallChecks- profile.
const VIEWS := {
	-84.:"bridge",
	-150.:"gate",
	-236.:"fork",
	-320.:"trough",
	-702.:"beacon",
	-861.:"three_ways",
	-951.:"village"
}
var _written := {}
var _second := false

func _play(resume:bool) -> void:
	if not _test(DisplayServer.get_name()!="headless","use a display to record the trip"):
		return
	_second = resume
	_photo("continue" if resume else "title")
	await super._play(resume)
	var required := ["continue","reopened","village","early","arrival","keep","boarding","homeward"] if resume else [
			"title","at_desk","promise","leaving","bridge","fork","trough","hill"]
	for label in required:
		_test(_written.has(label),"recorded "+label)

func _photo(label:String) -> void:
	if _written.has(label):
		return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if _test(frame and not frame.is_empty() and frame.save_png("user://post_"+label+".png")==OK,"capture "+label):
		_written[label] = true

func _button(id:JoyButton) -> void:
	await super._button(id)
	if not is_instance_valid(scene) or not is_instance_valid(life):
		return
	if id==DOWN and scene.town.chatting==RUE:
		_photo("keep" if _second else "promise")
	elif id==JOY_BUTTON_BACK and scene.atlas.visible:
		_photo("map_"+("hill" if _second else ("oven" if _memory().promise else "desk")))

func _steer(v:Vector2) -> void:
	super._steer(v)
	if not life or not scene.outside:
		return
	var z := _feet().y
	for line:float in VIEWS:
		if z<=line and z>line-1.:
			_photo(VIEWS[line])

func _report(label:String) -> void:
	super._report(label)
	if label=="stopped":
		label = "early" if _second else ("hill" if _feet().y<=HILL else "at_desk")
	_photo(label)
