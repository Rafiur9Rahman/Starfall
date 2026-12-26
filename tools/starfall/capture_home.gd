extends "controller_home.gd"
## Capture the controller test as played. Use --disable-render-loop
## --fixed-fps 60 on a display in the same disposable profile for both runs.
## The driver neither sets a pose nor supplies coins or objects.
var written := {}
var second := false
var sitting_for := 0
var sleeping_for := 0
const SETTLE := 32
const LATCH_DISTANCE := .7

func _play(resume: bool) -> void:
	if not _test(DisplayServer.get_name()!="headless","use a display to record the cottage visit"):
		return
	second = resume
	_photo("continue" if second else "title")
	await super._play(resume)
	var required := ["continue","purchase","chair"] if second else [
		"title","map","door","rent","book","turn","room","sleep"]
	for label in required:
		_test(written.has(label),"recorded "+label)

func _photo(label: String) -> void:
	if written.has(label):
		return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if _test(frame and not frame.is_empty() and frame.save_png("user://home_"+label+".png")==OK,"captured "+label):
		written[label] = true

func _tick(count: int) -> void:
	for i in count:
		await process_frame
		if not is_instance_valid(scene) or not scene._solo_running or failures:
			continue
		if scene.atlas.visible and scene.atlas.routes.label==ROW:
			_photo("map")
		elif scene.desk.panel.is_open():
			var page = scene.desk.panel
			if page.page_name=="quote":
				_photo("purchase" if second else "rent")
			elif page.page_name=="edit" and page.item=="rush" and not page.place_button.disabled:
				_photo("room" if page.page.modulate.a==0.0 else "turn")
			elif scene.shop_id==HOME and page.page_name=="root":
				_photo("book")
		elif scene.shop_id==HOME:
			if scene.rest_left>0:
				sleeping_for += 1
				if sleeping_for==SETTLE:
					_photo("sleep")
			if scene.occupied and scene.sit_amount==1.:
				sitting_for += 1
				if sitting_for==SETTLE:
					_photo("chair")
		elif not second and scene.outside and scene.portal.opening and scene.portal.swing>=LATCH_DISTANCE:
			if scene.portal.id==HOME:
				_photo("door")
