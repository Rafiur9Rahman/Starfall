extends "controller_mine.gd"
## Optional second pass on the existing pad trip. Draw the personal
## sword on the verge, then put it away and complete the original route
## with the loan staff. A second launch still tests the saved return.
const RIGHT := JOY_BUTTON_DPAD_RIGHT

func _picture(label:String) -> void:
	if "--pictures" not in OS.get_cmdline_user_args():
		return
	await _tick(MENU_TICKS)
	RenderingServer.force_draw(false)
	var image := root.get_texture().get_image()
	_test(image.save_png("user://"+label+".png")==OK,label+" at "+str(image.get_size()))

func _field() -> bool:
	if not await _walk(FIRST_PATH):
		return false
	var combat = scene.training
	var f = combat.mine()
	if not _test(f!=null and combat.has_starter() and combat.eligible(scene),"sword available after walking into Bellhorn Glade"):
		return false
	var pack:Dictionary = scene.story.bag.duplicate()
	for key in [BAG,RIGHT,RIGHT,ACT]:
		await _button(key)
	if not _test(scene.bag.selected==scene.bag.STARTER and _focus()=="Draw sword","select Cinderbell in the field"):
		return false
	await _button(ACT)
	await _tick(EQUIP_TICKS)
	if not _test(not scene.bag.is_open() and combat.blade_equipped() and not f.held and
			f.state==combat.Fighter.State.REST,"start in a ready stance without attacking"):
		return false
	await _picture("bellhorn")
	await _button(JOY_BUTTON_LEFT_STICK)
	await _tick(EQUIP_TICKS)
	if not _test(f.gear==combat.Fighter.NONE and scene.story.bag==pack,"stow the sword, no stack consumed"):
		return false
	return await super._field()

func _enter() -> bool:
	if not await super._enter():
		return false
	await _picture("gallery")
	return true

func _surface() -> void:
	if not _test(scene.training.has_starter(),"the personal sword survives a save on floor 2"):
		return
	await _picture("second_landing")
	await super._surface()
