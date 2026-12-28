extends "res://room_3d/check.gd"
## Uses a separate process for each half so menu state cannot leak between them.
const Slots := preload("res://room_3d/solo_slots.gd")
const Looks := preload("res://room_3d/character_look.gd")
const Story := preload("res://room_3d/market_story.gd")
const Evening := preload("res://room_3d/first_evening.gd")
const SECOND := 2
const OLD_MONEY := 43
const NEW_MONEY := 19
var capture := false
var menu

func _ready() -> void:
	var folder := ProjectSettings.globalize_path("user://")
	if not folder.contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	var resume := "--resume" in OS.get_cmdline_user_args()
	capture = "--capture" in OS.get_cmdline_user_args()
	if resume:
		await _resume_old()
	else:
		if not Slots.numbers().is_empty():
			get_tree().quit(2)
			return
		await _new()
	await finish_audio_check()
	print("SLOTS failures: ",errors)
	get_tree().quit(int(errors>0))

func _boot() -> void:
	add_child(room)
	await frames(3)
	room.lodge.frame_title()
	room.setup_menu()
	menu = room.party.menu
	await frames(4)

func _pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await frames(2)

func _new_traveller() -> Dictionary:
	var changed := Looks.preset(2)
	changed.name = "Ab"
	changed.outfit += 1
	return changed

func _customise() -> void:
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_A)
	verify(menu.creator._keyboard!=null,"open the on-screen keyboard from New Game")
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	for row in 4:
		await _pad(JOY_BUTTON_DPAD_DOWN)
	for col in 4:
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	verify(menu.creator.draft==_new_traveller(),"name, starting look and outfit chosen with the controller")
	await _pad(JOY_BUTTON_B)
	verify(menu.creator and not menu.creator._custom.visible,"B from Customise returns to starting looks")

func _new() -> void:
	var old := Story.new()
	old.coins = OLD_MONEY
	old.evening.choose(old,Evening.CITIZEN)
	old.outside = true
	old.street_point = [-132.,-30.,.72]
	old.saved_time = {day=6,seconds=42480,seed=21}
	verify(old.save(Story.SAVE)==OK,"legacy slot")
	var original := FileAccess.get_file_as_bytes(Story.SAVE)
	verify(Looks.save(Looks.preset(1))==OK,"save the new character choice")
	await _boot()
	verify(get_viewport().gui_get_focus_owner().text=="Continue Game","resume stays first")
	if capture:
		await shot("continue")
	await _pad(JOY_BUTTON_A)
	verify(menu._page==menu.Page.SAVES and not room._solo_running,"view saves before entering")
	verify("Day 6" in get_viewport().gui_get_focus_owner().get_child(0).text,"story preview")
	verify(room.look==Looks.fallback(0),"original look survives a later profile edit")
	await _pad(JOY_BUTTON_B)
	verify(room.look==Looks.preset(1),"back restores title character")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	verify(get_viewport().gui_get_focus_owner().text=="New Game","reach New Game independently")
	await _pad(JOY_BUTTON_A)
	verify(menu.creator!=null and not room._solo_running,"New Game opens the creator before the world")
	if not menu.creator:
		return
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	var draft: Dictionary = menu.creator.draft.duplicate()
	verify(draft.preset==2,"a different look can be chosen")
	if capture:
		await shot("new-character")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	verify(menu.creator and menu.creator._confirm.has_focus() and not menu.journal and
			not room._solo_running and not Slots.occupied(SECOND),"review is only a preview")
	if not menu.creator:
		return
	if capture:
		await shot("confirm")
	await _pad(JOY_BUTTON_DPAD_LEFT)
	verify(get_viewport().gui_get_focus_owner().text=="Back" and not room._solo_running,"controller can cancel the review")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_B)
	verify(menu.creator and menu.creator.draft==draft,"B from the confirm button keeps the draft")
	await _pad(JOY_BUTTON_B)
	verify(menu._page==menu.Page.HOME and not room._solo_running and Slots.numbers()==[1],"back to title without a new slot")
	verify(Looks.load_player()==Looks.preset(1) and room.look==Looks.preset(1),"cancel does not edit co-op")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	await _customise()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	verify(room.look==_new_traveller() and Looks.load_player()==Looks.preset(1),"new solo appearance stays separate from co-op")
	verify(room._solo_running and not room.outside and room.world_time.day==1 and int(room.world_time.hour())==7,"fresh morning at the lodge")
	verify(room.story.coins==Story.START_COIN and room.save_path==Slots.path(SECOND),"new money and distinct file")
	verify(Slots.occupied(SECOND) and room.story.evening.origin==Evening.ADVENTURER,"one save only on begin")
	verify(not room.story.evening.pinned and room.story.bag=={"journal":1,"biscuit":1},"supplies without tracking a job")
	verify(room.story.room_key==Story.KeyState.CARRIED and room.story.room_id==0 and not room.story.checkout_due,"Oak, key and freedom to leave")
	verify(not room.orbit.assist_outdoors and not menu.assist_outdoors,"manual orbit on a new solo start")
	room.story.memories.mark("rue",room.world_time.day).named = true
	room.story.coins = NEW_MONEY
	room.world_time.day = 3
	room._next_save = 0
	await frames(5)
	verify(FileAccess.get_file_as_bytes(Story.SAVE)==original and not FileAccess.file_exists(Story.SAVE+".bak"),"opening and saving a new game leaves original bytes untouched")
	var second := Story.new()
	verify(second.restore(Slots.path(SECOND)).is_empty() and second.coins==NEW_MONEY and second.saved_time.day==3,"autosave respects active slot")
	verify(second.memories.get_contact("rue").named and second.saved_living.rue.wages>0,
			"second character stores an introduction and their own postal history")
	verify(second.traveller==_new_traveller() and second.evening.origin==Evening.ADVENTURER,"appearance and origin bound to save")
	await _pad(JOY_BUTTON_START)
	menu._show_settings(menu.back)
	await frames(4)
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_DPAD_UP)
	verify(get_viewport().gui_get_focus_owner()==menu._camera,"controller reaches camera style")
	await _pad(JOY_BUTTON_A)
	verify(room.orbit.assist_outdoors and "Assisted" in menu._camera.text,"assisted orbit is still available")
	var choice := Story.new()
	verify(choice.restore(Slots.path(SECOND))=="" and choice.arrival.assisted,"assisted camera saved for this solo slot")
	await _pad(JOY_BUTTON_A)
	verify(not room.orbit.assist_outdoors and "Manual" in menu._camera.text,"back to manual orbit")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	verify(not room.orbit.guide_entries and not room.orbit.assist_outdoors,"guidance toggles separately")
	var config := ConfigFile.new()
	verify(config.load(room.VIEW_SETTINGS)==OK and config.get_value("camera","assist_outdoors")==true,
			"writing a different setting preserves the original camera preference")
	room.orbit.show_door(true)
	verify(room.orbit.pan_time==room.orbit.PAN_TIME,"no automatic opening turn with guidance off")
	await _pad(JOY_BUTTON_A)
	verify(room.orbit.guide_entries and not room.orbit.assist_outdoors,"manual camera can keep indoor guidance")
	if capture:
		await shot("manual")
	verify(Looks.save(Looks.preset(3))==OK,"different profile after starting")

func _resume_old() -> void:
	verify(Slots.numbers().size()==2,"two real files after restart")
	var saved := Story.new()
	saved.restore(Slots.path(SECOND))
	verify(not saved.arrival.assisted and saved.traveller==_new_traveller() and saved.coins==NEW_MONEY and saved.evening.origin==Evening.ADVENTURER,"new slot after process restart")
	verify(saved.memories.get_contact("rue").named and saved.saved_living.rue.wages>0,
			"introduction and post history survive the second launch")
	var fresh := FileAccess.get_file_as_bytes(Slots.path(SECOND))
	await _boot()
	menu._show_saves(0,1)
	await frames(4)
	if capture:
		await shot("chooser")
	await _pad(JOY_BUTTON_A)
	verify(room._solo_running and room.save_path==Story.SAVE and room.story.coins==OLD_MONEY,"controller continues original save")
	verify(not room.story.arrival and room.orbit.assist_outdoors,"legacy Citizen keeps device camera and ordinary ownership")
	verify(room.story.memories.contacts.is_empty() and room.living.table.people.rue.wages==0,
			"the original slot starts without the other character's friendship or wages")
	verify(room.actor.position.distance_to(Vector3(-132,0,-30))<.02 and absf(room.actor.rotation.y-.72)<.01,"street and facing persist across restart")
	verify(not room.restore_street(Vector3(0,0,32)) and not room.restore_street(Vector3(228,0,124)) and not room.restore_street(room.town.SQUARE),"reject open water, out of bounds and the fountain")
	var ladder := Vector3(room.Town.Layout.WILLOW_X,0,room.Town.Layout.WILLOW_MIDDLE)
	verify(room.restore_street(ladder) and absf(room.actor.position.y-room.Town.Layout.WILLOW_RISE)<.01,"recreate saved bridge height")
	verify(room.world_time.day==6 and room.outside and room.story.evening.origin==Evening.CITIZEN,"original world clock, location and background")
	room._save()
	verify(FileAccess.get_file_as_bytes(Slots.path(SECOND))==fresh,"original progress leaves second character untouched")
	for id in range(3,7):
		var fixture := Story.new()
		fixture.traveller = Looks.preset(id%Looks.PRESETS.size())
		verify(fixture.save(Slots.path(id))==OK,"extra slot "+str(id))
	menu._show_saves()
	await frames(4)
	verify(get_viewport().get_visible_rect().grow(1).encloses(menu._column.get_global_rect()),"page of four fits")
	menu._show_saves(1)
	await frames(4)
	verify(menu._page==menu.Page.SAVES,"second page")
	var bad := Slots.path(7)
	var f := FileAccess.open(bad,FileAccess.WRITE)
	f.store_string("{")
	f.close()
	verify(Slots.describe(7,room.look).locked and Slots.next_free()==8,"corrupt save reserved and labelled")
	var later := FileAccess.open(Slots.path(8),FileAccess.WRITE)
	later.store_string(JSON.stringify({version=Story.VERSION+1}))
	later.close()
	verify(Slots.describe(8,room.look).locked and Slots.next_free()==9,"newer save protected")
	DirAccess.rename_absolute(Slots.path(6),Slots.path(6)+".bak")
	verify(not Slots.describe(6,room.look).locked and 6 in Slots.numbers(),"backup-only slot available")
	verify(Looks.from_checkpoint({"name":"bad"}).is_empty(),"invalid cosmetic metadata rejected")
