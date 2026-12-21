extends Control
## The guest register and the personal journal share a view. Browsing a card
## never touches a save. Only a confirmed choice goes to the game or host.
signal decided(action: String)
const Money := preload("res://room_3d/money.gd")
const Evening := preload("res://room_3d/first_evening.gd")
const Stage := preload("res://room_3d/character_stage.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const PAPER := Color("fff0d0")
const GOLD := Color("ffd28b")
const INK := Color("21182d")
const MUTED := Color("c9bed5")
const MINT := Color("95e5d0")
const EDGE := Color("62526e")
const BACKGROUNDS := [Evening.ADVENTURER,Evening.CITIZEN]
const CARD_Y := 179
const CARD_STEP := 124
const CARD_HEIGHT := 109
const PANEL_LEFT := 611
const PANEL_SIZE := Vector2(636,650)
const INSET := 38
const CONTENT_WIDTH := 560

var canvas := Control.new()
var stage := Stage.new()
var panel := Panel.new()
var cards: Array[Button] = []
var confirm := Button.new()
var cancel := Button.new()
var _intro: Label
var _description: Label
var _heading: Label
var _items := HBoxContainer.new()
var _selected := 0
var _story
var _picking := true
var _starting := false

func build(look: Dictionary, story, bedroom: String, starting := false) -> void:
	_starting = starting
	_story = story
	_picking = not story.evening.signed_in()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(canvas)
	canvas.size = Stage.CANVAS
	resized.connect(_fit)
	_fit()
	canvas.add_child(stage)
	stage.dress(look)
	_label(canvas,Rect2(32,27,566,26),"T H E   S L E E P I N G   S T A G",14,GOLD,false,true)
	var name_line := _label(canvas,Rect2(30,50,570,62),look.name,40,PAPER,true,true)
	name_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_line.clip_text = true
	var home := "Room "+bedroom
	if not _picking:
		home = Evening.BACKGROUNDS[story.evening.origin]+"     ·     "+home
	_label(canvas,Rect2(20,617,590,37),home,23,PAPER,true,true)
	_label(canvas,Rect2(20,657,590,26),"Drag or use the right stick to turn",16,MUTED,false,true)
	if story.ties.imprint:
		_petal(story.ties.imprint)
	canvas.add_child(panel)
	panel.position = Vector2(PANEL_LEFT,(Stage.CANVAS.y-PANEL_SIZE.y)*.5)
	panel.size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel",_box(Color("211b31"),Color("846454"),22))
	var cap := "G U E S T   R E G I S T E R" if _picking else "P E R S O N A L   J O U R N A L"
	_label(panel,Rect2(INSET,28,CONTENT_WIDTH,26),cap,15,MINT)
	var title := "How will you begin?" if _picking else "Your first day"
	_label(panel,Rect2(INSET,59,CONTENT_WIDTH,54),title,39,PAPER,true)
	# Existing solo and hosted saves may have spent or earned Coin before
	# seeing the register. Show their real wallet without promising a grant.
	var intro := "You have %s. Track either job or keep exploring."%Money.amount(story.coins)
	if _picking:
		var at_start: bool = story.room_key==story.KeyState.ON_DESK and story.evening.origin=="" and not story.outside and story.coins==story.START_COIN
		intro = "You start at the lodge with %s."%Money.amount(story.coins) if at_start else "You have %s. Choose your first job for free."%Money.amount(story.coins)
	_intro = _label(panel,Rect2(INSET,117,CONTENT_WIDTH,34),intro,19,GOLD)
	for i in Evening.JOBS.size():
		_card(i)
	_heading = _label(panel,Rect2(INSET,440,CONTENT_WIDTH,28),"",17,GOLD)
	_description = _label(panel,Rect2(INSET,475,CONTENT_WIDTH,64),"",18,PAPER)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_items.position = Vector2(INSET,477)
	_items.size = Vector2(CONTENT_WIDTH,58)
	_items.add_theme_constant_override("separation",14)
	panel.add_child(_items)
	if starting:
		_action(cancel,Rect2(INSET,560,98,55),false)
		cancel.text = "Back"
		var later := Button.new()
		_action(later,Rect2(INSET+110,560,150,55),false)
		later.text = "Decide later"
		later.pressed.connect(decided.emit.bind(Evening.LATER))
		_action(confirm,Rect2(INSET+272,560,CONTENT_WIDTH-272,55),true)
	else:
		_action(cancel,Rect2(INSET,560,162,55),false)
		cancel.text = "Decide later" if _picking else "Close"
		_action(confirm,Rect2(INSET+178,560,CONTENT_WIDTH-178,55),true)
	cancel.pressed.connect(_cancel)
	confirm.pressed.connect(_commit)
	_selected = Evening.JOBS.find(story.evening.pinned)
	if _selected<0:
		_selected = 1 if story.evening.watch==Evening.Stage.PAID else 0
	_select(_selected)
	cards[_selected].grab_focus()

func _fit() -> void:
	canvas.scale = Vector2.ONE*minf(size.x/Stage.CANVAS.x,size.y/Stage.CANVAS.y)
	canvas.position = (size-Stage.CANVAS*canvas.scale)*.5

func _box(fill: Color, edge: Color, radius := 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func _label(parent: Control, rect: Rect2, words: String, height: int, tint: Color, serif := false, centred := false) -> Label:
	var line := Label.new()
	parent.add_child(line)
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.text = words
	line.position = rect.position
	line.size = rect.size
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	if serif:
		line.add_theme_font_override("font",SERIF)
	line.add_theme_font_size_override("font_size",height)
	line.add_theme_color_override("font_color",tint)
	return line

func _action(button: Button, rect: Rect2, primary: bool) -> void:
	panel.add_child(button)
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed","disabled"]:
		var fill := (GOLD if state=="normal" else PAPER) if primary else Color("332942")
		if state=="disabled":
			fill = Color("453a50")
		button.add_theme_stylebox_override(state,_box(fill,GOLD if primary and state!="disabled" else EDGE))
		button.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",
				MUTED if state=="disabled" else (INK if primary else PAPER))
	button.add_theme_color_override("font_focus_color",INK if primary else GOLD)
	var focus := _box(Color.TRANSPARENT,MINT)
	focus.draw_center = false
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(3)
	button.add_theme_stylebox_override("focus",focus)
	button.gui_input.connect(_accept.bind(button))

func _accept(event: InputEvent, button: Button) -> void:
	if event.is_action_pressed("interact") and not button.disabled:
		button.accept_event()
		button.pressed.emit()

func _card(i: int) -> void:
	var button := Button.new()
	cards.append(button)
	_action(button,Rect2(INSET,CARD_Y+i*CARD_STEP,CONTENT_WIDTH,CARD_HEIGHT),false)
	var job: String = Evening.JOBS[i]
	var title: String = Evening.BACKGROUNDS[BACKGROUNDS[i]] if _picking else Evening.TITLES[job]
	var tint := MINT if i==0 else GOLD
	var detail := "Light the bridge beacon for Nell." if i==0 else "Bring supper to the lodge."
	var tag := ""
	if not _picking:
		tag = "+%s"%Money.amount(Evening.PAY)
		var progress: int = _story.evening.stage(job)
		detail = ["Visit the north bridge","Report to Nell","North road lit"][progress] if i==0 else ["Help Nia at Honey Loaf","Serve at the lodge","Supper served"][progress]
		if progress==Evening.Stage.PAID:
			tag = "Paid"
		elif _story.evening.pinned==job:
			tag = "Tracking"
	_label(button,Rect2(110,15,315,45),title,28,PAPER,true)
	_label(button,Rect2(110,60,430,29),detail,18,MUTED)
	var reward := _label(button,Rect2(428,23,108,28),tag,16,tint)
	reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.draw.connect(_emblem.bind(button,i,tint))
	button.focus_entered.connect(_select.bind(i))
	button.pressed.connect(_inspect.bind(i))
	# Hovering across the second card on the way to Begin must never
	# change the player's choice. A click or directional focus selects.

func _emblem(button: Button, i: int, tint: Color) -> void:
	var centre := Vector2(55,CARD_HEIGHT*.5)
	button.draw_circle(centre,36,Color("151425"))
	button.draw_arc(centre,36,0,TAU,64,tint.darkened(.45),1.5,true)
	if i==0:
		for j in 4:
			var axis := Vector2.UP.rotated(j*PI*.5)
			button.draw_line(centre+axis*19,centre+axis*27,tint,2,true)
		var points := PackedVector2Array()
		for j in 8:
			points.append(centre+Vector2.UP.rotated(PI*.25*j+.34)*(20 if j%2==0 else 6))
		button.draw_colored_polygon(points,tint)
		button.draw_circle(centre,5,INK)
		button.draw_circle(centre,2,GOLD)
	else:
		for side in [-1,1]:
			var start := centre+Vector2(-5*side,21)
			var axis := Vector2(.4*side,-1).normalized()
			button.draw_line(start,start+axis*41,tint,2,true)
			for j in 6:
				var foot := start+axis*(j*5+10)
				var tip := foot+axis.rotated((.78 if j%2==0 else -.78)*side)*10
				button.draw_line(foot,tip,tint,3.4,true)
				button.draw_circle(tip,1.6,tint)
		button.draw_circle(centre+Vector2.UP*22,2,tint)

func _select(i: int) -> void:
	_selected = i
	for j in cards.size():
		var selected := i==j
		var fill := Color("324246") if i==0 else Color("483440")
		for state in ["normal","hover","pressed"]:
			cards[j].add_theme_stylebox_override(state,_box(fill if selected else Color("30273f"),
					(MINT if i==0 else GOLD) if selected else EDGE))
	var job: String = Evening.JOBS[i]
	var background: String = BACKGROUNDS[i]
	var evening: Evening = _story.evening
	confirm.disabled = false
	_items.visible = _picking
	_description.visible = not _picking
	if _picking:
		_heading.text = "Your starting supplies     ·     Both jobs stay open"
		for child in _items.get_children():
			_items.remove_child(child)
			child.queue_free()
		for id in Evening.PACKS[background]:
			var slot := Control.new()
			slot.mouse_filter = MOUSE_FILTER_IGNORE
			slot.custom_minimum_size = Vector2(266,54)
			_items.add_child(slot)
			Icon.place(slot,id,Rect2(0,0,52,52))
			_label(slot,Rect2(62,0,200,54),Evening.Goods.ITEMS[id].name,18,PAPER)
		confirm.disabled = not evening.pack_fits(_story.bag,background,_story.box_slots)
		confirm.text = "Make room in your Item Box" if confirm.disabled else "Begin as "+Evening.BACKGROUNDS[background]
	else:
		_heading.text = "Next step"
		_description.text = evening.instructions(job,_story.bag)
		confirm.disabled = evening.stage(job)==Evening.Stage.PAID
		if confirm.disabled:
			_heading.text = "Completed"
		confirm.text = "Paid   ·   %s"%Money.amount(Evening.PAY) if confirm.disabled else ("Stop tracking" if evening.pinned==job else "Track this job")
	for j in cards.size():
		var down := cards[j+1] if j+1<cards.size() else (cancel if confirm.disabled else confirm)
		cards[j].focus_neighbor_bottom = cards[j].get_path_to(down)
		cards[j].focus_neighbor_top = cards[j].get_path_to(cards[j-1] if j else cancel)
		cards[j].focus_neighbor_right = cards[j].get_path_to(cancel if confirm.disabled else confirm)
	for action in [confirm,cancel]:
		action.focus_neighbor_top = action.get_path_to(cards[i])
		action.focus_neighbor_bottom = action.get_path_to(cards[0])

func _inspect(i: int) -> void:
	_select(i)
	if not confirm.disabled:
		confirm.grab_focus()

func _commit() -> void:
	if confirm.disabled:
		return
	var job: String = Evening.JOBS[_selected]
	decided.emit(BACKGROUNDS[_selected] if _picking else (Evening.UNPIN if _story.evening.pinned==job else job))

func _cancel() -> void:
	decided.emit(Evening.LATER if not _starting and _story.evening.origin=="" else "")

func back() -> void:
	if not _starting and confirm.has_focus():
		cards[_selected].grab_focus()
	else:
		_cancel()
func _petal(type: String) -> void:
	var badge := Panel.new()
	canvas.add_child(badge)
	badge.position = Vector2(35,472)
	badge.size = Vector2(154,88)
	badge.add_theme_stylebox_override("panel",_box(Color("30253b"),GOLD,12))
	var tint := GOLD if type=="gold" else Color("cb95ff")
	for i in 6:
		var leaf := Panel.new()
		leaf.add_theme_stylebox_override("panel",_box(tint,PAPER,9))
		leaf.size = Vector2(11,18)
		leaf.pivot_offset = Vector2(5,20)
		leaf.position = Vector2(71,9)
		leaf.rotation = i*TAU/6
		leaf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(leaf)
	_label(badge,Rect2(0,52,154,25),"Marigold" if type=="gold" else "Violet",16,PAPER,true,true)
