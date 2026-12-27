extends SceneTree
## Run with --script res://room_3d/dialogue_check.gd in an isolated test profile.
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed += 1
	else:
		print("PASS ",description)

func _pad(button: JoyButton) -> void:
	for down in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame
		await process_frame

func _run() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		push_error("Use a StarfallChecks- temporary profile.")
		quit(2)
		return
	var room = load("res://room_3d/room.tscn").instantiate()
	root.add_child(room)
	room.set_physics_process(false)
	var hud = room.hud
	const Plan := preload("res://room_3d/life_plan.gd")
	var mark = hud.hearth.bubble._icon
	var unmarked := []
	for who:String in Plan.JOBS:
		mark.identify(who.capitalize(),Plan.JOBS[who].role,true)
		if mark.symbol=="person" or mark.symbol.is_empty():
			unmarked.append(who)
	check(unmarked.is_empty(),"each scheduled profession has a mark, missing "+str(unmarked))
	mark.identify("Letter","Courier",false)
	check(mark.symbol=="book","a document has no speaker")
	room.hints.using_pad = false
	room.update_prompts()
	hud._process(6.0)
	check(hud.balance.is_visible_in_tree() and hud.coin_icon.is_visible_in_tree() and
			hud.balance.text==room.Story.Money.wallet(room.story.coins),"Wallet stays visible beyond four seconds")
	hud.notify("A new message")
	room.hints.hide()
	hud.show_page("board",{"line":"Welcome back!","options":[["stay","Take the key"],
			["","Maybe later"],["find_guild","Where’s the guild?"]]})
	check(hud.top.visible and not hud.toast.visible and hud.clock_label.is_visible_in_tree() and
			hud.food.is_visible_in_tree() and hud.balance.is_visible_in_tree(),"Both panels during a conversation")
	check(hud.choices[1].get_node("Shortcut").text == "2","Keyboard reply numbers")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() == hud.choices[1],"Preserve focus on device switch")
	check(hud.cancel.text.begins_with("B") and not hud.choices[0].get_node("Shortcut").visible,
			"Only show the pad prompt on the selected reply")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() == hud.choices[0],"Wrap to first reply")
	await _pad(JOY_BUTTON_B)
	check(not hud.panel.visible and hud.top.visible and hud.wallet.visible and hud.clock_label.visible,"Cancel restores HUD")
	room.story.coins = 0
	room._refresh()
	check(hud.balance.text=="0g  0s  0c" and hud.balance.is_visible_in_tree(),"Empty wallet still has a balance")
	room.hints.hide()
	hud.show_page("mara",{"line":"Guild order   ·   3/5 apples delivered. Look for the basket east of the lodge.\nMorning, did you notice the clerk? See that shuttered stall? It was Mum’s. The ink’s washed off my permit and the bell’s due any minute. Could you help me get a fresh copy?",
			"options":[["order","Give apples",false],["accept","Take the tip   +1 Coin"],
			["gift","Help her for free without asking any money for your trouble"]]})
	check(root.gui_get_focus_owner() == hud.choices[1],"Focus the first enabled reply")
	await _settle()
	await _point(hud.choices[0])
	check(_in_view(hud,1),"unavailable row ignores pointer focus")
	await _point(hud.choices[2])
	check(_in_view(hud,2) and hud.choices[2].get_node("Shortcut").text=="3",
			"moving the pointer selects a real answer")
	await _pad(JOY_BUTTON_DPAD_UP)
	check(_in_view(hud,1) and hud.choices[2].get_theme_stylebox("hover")==hud.choices[2].get_theme_stylebox("normal")
			and hud.choices[1].get_theme_stylebox("hover")==hud.choices[1].get_theme_stylebox("focus"),
			"only one lit row with a stationary mouse and a pad")
	var settings = root.get_node("Settings")
	settings.set_high_contrast(true)
	check(hud.cancel.get_theme_stylebox("focus").border_width_top==2 and
			hud.choices[1].get_theme_stylebox("focus").border_width_top==2 and
			hud.answers.sheet.get_theme_stylebox("panel").border_width_top==2,"contrast on current page")
	settings.set_high_contrast(false)
	check(hud.choices[1].get_theme_stylebox("focus").border_width_top==0 and
			hud.shop.get_theme_stylebox("focus").border_width_top==1,"return to regular contrast")
	await _pad(JOY_BUTTON_DPAD_UP)
	check(root.gui_get_focus_owner() == hud.choices[2],"Skip unavailable reply")
	for scale in [1.5,1.0,0.8]:
		root.content_scale_factor = scale
		for frame in 5:
			await process_frame
		check(root.get_visible_rect().encloses(hud.panel.get_global_rect()),"Fit at scale %s"%scale)
		check(hud.balance.is_visible_in_tree() and root.get_visible_rect().encloses(hud.wallet.get_global_rect())
				and not hud.wallet.get_global_rect().intersects(hud.panel.get_global_rect())
				and hud.weather_icon.is_visible_in_tree() and hud.day_label.is_visible_in_tree()
				and not hud.top.get_global_rect().intersects(hud.panel.get_global_rect()),"Keep both panels clear of priced replies at scale %s"%scale)
		check(hud.answers.scroll.clip_contents and not hud.hearth.bubble.get_global_rect().intersects(
				hud.panel.get_global_rect()) and _in_view(hud,2),
				"Keep long replies clear of dialogue at scale %s"%scale)
	await _book(room)
	await _at_the_stall(hud)
	print("Dialogue checks failed: ",failed)
	quit(1 if failed else 0)

func _settle() -> void:
	for tick in 6:
		await process_frame

func _keyboard(key:Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = down
		root.push_input(event,true)
		await process_frame
	await _settle()

func _point(control:Control) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = control.get_global_rect().get_center()
	motion.global_position = motion.position
	motion.relative = Vector2(0,46)
	motion.screen_relative = motion.relative
	root.push_input(motion,true)
	await _settle()

func _mouse(control:Control,button:MouseButton) -> void:
	var target := control.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = down
		event.position = target
		root.push_input(event,true)
		await process_frame
	await _settle()

func _in_view(hud,index:int) -> bool:
	var row:Button = hud.choices[index]
	if row!=root.gui_get_focus_owner():
		return false
	var scroll:Rect2 = hud.answers.scroll.get_global_rect().grow(1.)
	var area := row.get_global_rect()
	if not scroll.encloses(area):
		print("Offscreen reply ",index," ",area," in ",scroll," scroll ",hud.answers.scroll.scroll_vertical)
	return scroll.encloses(area)

func _book(room) -> void:
	# Deliberate worst case. Newlines, punctuation, literal markup, a
	# word longer than a line, a page turn and a resize while reading.
	const TITLE := "Mara’s notes from Suncrest"
	const JOURNAL := "Leave the cart near North Bridge. Meet me on the bank. [b]Rain[/b]? Take the long way round.\n"
	var body := TITLE+"\n\n"+JOURNAL.repeat(13)+"m".repeat(91)+"\nMeet me at the Sleeping Stag."
	var answers := []
	for i in 19:
		var line := "Stop %d"%(i+1)
		if i==9:
			line = "Ask about the evening in Honey Loaf and who left the door open for us"
		answers.append([str(i),line,i>=5 and i!=13])
	var hud = room.hud
	var speech = hud.speech
	var card = hud.hearth.bubble
	root.content_scale_factor = 1.5
	hud.show_page("board",{"line":body,"options":answers})
	await _settle()
	var ranges_ok := true
	var end := 0
	for span:Vector2i in speech.lines:
		if span.x!=end or span.y<span.x:
			ranges_ok = false
		end = span.y
	check(speech.pages>=4 and speech.lines.size()>=16 and ranges_ok and end==body.length()
			and speech.text==body and speech.marks.size()==15,"all characters survive shaping and paging")
	# The list has to be a viewport. Its oversized contents are allowed
	# outside the sheet, its drawing and hit tests are clipped.
	check(hud.answers.scroll.clip_contents and _in_view(hud,5) and hud.answers.scroll.scroll_vertical>0,
			"initial scroll skips five disabled prices")
	check(card._prev.disabled and not card._next.disabled and card._next.is_visible_in_tree()
			and card.get_global_rect().encloses(card._counter.get_global_rect()),"page rail in the speech card")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(speech.page==1 and _in_view(hud,5),"shoulder turns a page without moving selection")
	await _keyboard(KEY_PAGEDOWN)
	check(speech.page==2 and _in_view(hud,5),"Page Down retains the reply")
	await _mouse(card._prev,MOUSE_BUTTON_LEFT)
	check(speech.page==1 and _in_view(hud,5),"mouse previous keeps the reply")
	await _mouse(speech,MOUSE_BUTTON_WHEEL_DOWN)
	check(speech.page==2,"wheel over the text turns only the page")
	var first:int = speech._anchor
	root.content_scale_factor = 1.
	await _settle()
	var start:int = speech.page*speech._capacity
	var last := mini(start+speech._capacity,speech.lines.size())-1
	check(speech.lines[start].x<=first and first<speech.lines[last].y and _in_view(hud,5),
			"page after resize includes the previous reading position")
	for i in speech.pages:
		await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(speech.page+1==speech.pages and card._next.disabled and _in_view(hud,5),
			"the last page stops without choosing")
	await _keyboard(KEY_UP)
	check(_in_view(hud,-1),"keyboard wraps to the nineteenth option")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(_in_view(hud,5),"pad wraps to the first enabled option")
	var tracked := true
	for i in range(6,19):
		if i==13:
			continue
		await _pad(JOY_BUTTON_DPAD_DOWN)
		tracked = tracked and _in_view(hud,i)
	check(tracked,"selection scrolls across a wrapped row and skips a disabled choice")
	root.content_scale_factor = 1.5
	await _settle()
	check(_in_view(hud,-1) and hud.choices[-1].get_node("Shortcut").text=="A",
			"last row stays selected after resize")
	hud.notify("Someone’s at the door.")
	await _settle()
	check(not hud.toast.visible and hud.panel.visible,"late notification clear of text")
	await _pad(JOY_BUTTON_B)
	check(hud.toast.visible and not hud.panel.visible,"notification after leaving")
	hud.show_page("board",{"line":"No offers today.","options":[["n","Offer",false]]})
	await _settle()
	check(root.gui_get_focus_owner()==hud.cancel and not card._next.visible,
			"only cancel when all replies are disabled")
	await _pad(JOY_BUTTON_B)
	hud.show_page("board",{"line":"A letter.","options":[]})
	await _settle()
	check(not hud.answers.sheet.visible and hud.cancel.is_visible_in_tree(),"simple reading page")
	await _keyboard(KEY_ESCAPE)
	check(not hud.panel.visible,"Escape closes the letter")

# A previously narrow view used to keep its scrollbar after the sheet
# widened. The promise wrapped behind the bottom edge until it got focus.
func _at_the_stall(hud) -> void:
	root.content_scale_factor = 1.
	hud.show_page("board",{"line":"No pans yet. Forest Pass opens to freight at 11:30.",
			"options":[["name","Introduce myself"],["promise","I’ll meet you back at the stall"]]})
	await _settle()
	var answers = hud.answers
	var width:float = answers.preferred(root.get_visible_rect().size)
	var space:Rect2
	for narrow in [true,false,true,false]:
		answers.fit(answers.WIDTH if narrow else width,250.)
		await _settle()
		space = answers.scroll.get_global_rect().grow(.5)
		check(not answers.scroll.get_v_scroll_bar().visible and _in_view(hud,0) and
				space.encloses(hud.choices[1].get_global_rect()),"complete second promise before selection at width %.0f"%space.size.x)
	check(hud.speech.marks.size()==1,"highlight the affected pass")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check(_in_view(hud,1) and answers.scroll.scroll_vertical==0,"focus the promise without scrolling")
	await _pad(JOY_BUTTON_B)
	check(not hud.panel.visible,"leave without promising")
