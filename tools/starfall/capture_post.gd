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
const TICKS_PER_FRAME := 2
const BRIDGE_TICKS := 210
const ARRIVAL_METRES := 5.5
const COACH_LEAD_SECONDS := .6
const SIM_HZ := 60
const READ_TICKS := 156
const CLIP_LIMIT := SIM_HZ*12
var _clips := false
var _clip := ""
var _duration := 0
var _counts := {}
var _written := {}
var _second := false

func _play(resume:bool) -> void:
	if not _test(DisplayServer.get_name()!="headless","use a display to record the trip"):
		return
	_clips = "--clips" in OS.get_cmdline_user_args()
	_second = resume
	_photo("continue" if resume else "title")
	await super._play(resume)
	if _clips:
		_finish_clip()
		for cut in (["oven","coach"] if resume else ["bridge"]):
			_test(_counts.get(cut,0)>0,"continuous "+cut+" recording")
		if resume and not failures:
			var duration:float = life.Plan.BOARDING/life.Plan.Day.SPEED
			_test(_counts.coach*TICKS_PER_FRAME>duration*SIM_HZ,"record the full step aboard and departure")
	var required := ["continue","reopened","village","early","arrival","keep","boarding","homeward"] if resume else [
			"title","at_desk","promise","leaving","bridge","fork","trough","hill"]
	for label in required:
		_test(_written.has(label),"recorded "+label)

func _begin_clip(label:String) -> void:
	if not _clips or _clip==label or _counts.has(label):
		return
	_finish_clip()
	_clip = label
	_duration = 0

func _finish_clip() -> void:
	if _clip:
		_counts[_clip] = ceili(float(_duration)/TICKS_PER_FRAME)
		print("CLIP ",_clip," frames ",_counts[_clip])
		_clip = ""

func _tick(count:int) -> void:
	for i in count:
		await process_frame
		if not _clips or failures:
			continue
		if _second and _written.has("early"):
			if rue.stage==life.Diary.WALK_IN and scene.actor.position.distance_to(rue.at(life.table.now))<ARRIVAL_METRES:
				_begin_clip("oven")
			# The timetable stores game seconds. A single 60 Hz tick already
			# advances it by a whole second on the 24-minute day.
			elif rue.stage==life.Diary.BOARD and rue.due-life.table.now<=COACH_LEAD_SECONDS*life.Plan.Day.SPEED:
				_begin_clip("coach")
		if not _clip:
			continue
		if _duration%TICKS_PER_FRAME==0:
			RenderingServer.force_draw(false)
			var frame := root.get_texture().get_image()
			var path := "user://clip_%s_%04d.png"%[_clip,_duration/TICKS_PER_FRAME]
			if not frame or frame.is_empty() or frame.save_png(path)!=OK:
				_test(false,"write "+path)
		_duration += 1
		if _duration>=CLIP_LIMIT:
			_test(false,"finish "+_clip+" in time")
		elif _clip=="bridge" and _duration>=BRIDGE_TICKS:
			_finish_clip()

func _photo(label:String) -> void:
	if _written.has(label):
		return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if _test(frame and not frame.is_empty() and frame.save_png("user://post_"+label+".png")==OK,"capture "+label):
		_written[label] = true
		if label=="bridge":
			_begin_clip(label)

func _button(id:JoyButton) -> void:
	await super._button(id)
	if not is_instance_valid(scene) or not is_instance_valid(life):
		return
	if id==DOWN and scene.town.chatting==RUE:
		_photo("keep" if _second else "promise")
		if _clip=="oven":
			await _tick(READ_TICKS)
	elif _clip=="oven" and id==ACT and _written.has("keep"):
		await _tick(MENU_TICKS)
		_finish_clip()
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
