extends RefCounted
## Selection and browsing stay on this device. A transfer requests one item or
## one stack by stable ID. The host rechecks access, quantities and capacity.
const Goods := preload("res://room_3d/goods.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const LEFT := 146
const RIGHT := 658
const WIDTH := 476
const GAP := 12
const TOP := 210
const HEIGHT := 300
const REGULAR_COLUMNS := 3
const DENSE_COLUMNS := 4
const REGULAR_ROWS := 2
const DENSE_ROWS := 4
var selected := ""
var taking := false
var cards := [{},{}]
var columns := REGULAR_COLUMNS
var index := 0
var pad := false
var _has_items := false
var one: Button
var stack: Button
var swap: Button
var leave: Button

func build(ui, message := "") -> void:
	var story = ui.room.story
	var heading := "THE SLEEPING STAG      /      RECEPTION"
	ui.sheet(heading,"Left luggage","",false)
	ui.label(ui.page,Rect2(818,104,316,54),"Private storage",19,ui.MINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	ui.status.position = Vector2(LEFT,517)
	ui.status.size = Vector2(RIGHT+WIDTH-LEFT,55)
	ui.status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.status.add_theme_font_size_override("font_size",18)
	if maxi(story.bag.size(),story.chest.size())>REGULAR_COLUMNS*REGULAR_ROWS:
		columns = DENSE_COLUMNS
	cards = [{},{}]
	_shelf(ui,false,story.bag,LEFT)
	_shelf(ui,true,story.chest,RIGHT)
	one = ui.button(ui.page,Rect2(LEFT,578,207,52),"",move.bind(ui,false),ui.PRIMARY)
	stack = ui.button(ui.page,Rect2(364,578,263,52),"",move.bind(ui,true))
	swap = ui.button(ui.page,Rect2(RIGHT,578,254,52),"",switch_side.bind(ui))
	leave = ui.button(ui.page,Rect2(924,578,210,52),"",ui.close)
	pad = ui.room.hints.using_pad if not _has_items else pad
	_has_items = not (story.bag.is_empty() and story.chest.is_empty())
	if cards[int(taking)].is_empty() and _has_items:
		taking = not taking
	var shelf: Dictionary = cards[int(taking)]
	if shelf.is_empty():
		selected = ""
		leave.grab_focus()
		ui.status.text = "Gather apples, lavender or shells in town to store them here."
		_controls(ui)
		return
	# Stay on the same item, otherwise choose its nearest surviving neighbour.
	for footer in [one,stack,swap,leave]:
		footer.focus_mode = Control.FOCUS_NONE
	var fallback: String = shelf.keys()[mini(index,shelf.size()-1)]
	shelf.get(selected,shelf[fallback]).grab_focus()
	if message:
		ui.status.text = message

func _shelf(ui, from_chest: bool, contents: Dictionary, x: int) -> void:
	var title := "At reception" if from_chest else "Item Box"
	ui.label(ui.page,Rect2(x,162,300,38),title,23,ui.PAPER,true)
	var types := contents.size()
	ui.label(ui.page,Rect2(x+300,162,WIDTH-300,38),"%d type%s"%[types,"" if types==1 else "s"],
			17,ui.MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if contents.is_empty():
		var empty: Panel = ui.panel(ui.page,Rect2(x,TOP,WIDTH,HEIGHT),Color("231e33"))
		ui.label(empty,Rect2(0,0,WIDTH,HEIGHT),"No items stored here." if from_chest else "No items to store.",
				19,ui.MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var shelf: Dictionary = cards[int(from_chest)]
	var dense := columns==DENSE_COLUMNS
	var rows := maxi(3,ceili(float(types)/columns)) if dense else REGULAR_ROWS
	var dim := Vector2((WIDTH+GAP)/float(columns)-GAP,(HEIGHT+GAP)/float(rows)-GAP)
	var step := dim+Vector2.ONE*GAP
	for id in Goods.ITEMS:
		if not contents.has(id):
			continue
		var i := shelf.size()
		var at := Vector2(x,TOP)+Vector2(i%columns,floori(float(i)/columns))*step
		var card: Button = ui.button(ui.page,Rect2(at,dim),"",Callable())
		shelf[id] = card
		card.focus_entered.connect(_select.bind(ui,from_chest,id))
		var span := (20 if rows>DENSE_ROWS else 32 if rows==DENSE_ROWS else 46) if dense else 74
		if rows<=DENSE_ROWS:
			Icon.place(card,id,Rect2((dim.x-span)*.5,(6 if rows==DENSE_ROWS else 13) if dense else 22,span,span))
		elif from_chest or ui.room.story.equipped!=id:
			Icon.place(card,id,Rect2(10,2,span,span))
		ui.label(card,Rect2(2,dim.y-24 if rows>DENSE_ROWS else dim.y-34,dim.x-4,22 if rows>DENSE_ROWS else 30),Goods.ITEMS[id].name,
				14 if dense else 17,ui.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		ui.label(card,Rect2(4,2,dim.x-13,23),"×%d"%contents[id],
				15 if dense else 18,ui.GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
		if not from_chest and ui.room.story.equipped==id:
			ui.label(card,Rect2(8,2,54,23),"Worn",14,ui.MINT)
	for i in range(types,columns*rows):
		var at := Vector2(x,TOP)+Vector2(i%columns,floori(float(i)/columns))*step
		ui.panel(ui.page,Rect2(at,dim),Color("231e33"),Color("403448"))

func _select(ui, from_chest: bool, id: String) -> void:
	taking = from_chest
	selected = id
	index = cards[int(taking)].keys().find(id)
	var story = ui.room.story
	ui.status.text = "%s     ·     In box  %d     ·     Stored  %d"%[
		Goods.ITEMS[id].name,story.bag.get(id,0),story.chest.get(id,0)]
	if not taking and Goods.available(story,id)==0:
		ui.status.text += "     ·     Take off to store"
	elif (not Goods.can_add(story,id) if taking else story.chest.get(id,0)>=Goods.STACK_LIMIT):
		ui.status.text += "     ·     Destination full"
	_controls(ui)

func _controls(ui) -> void:
	var verb := "Take" if taking else "Store"
	one.text = ("A" if pad else "Enter")+"    "+verb+" one"
	stack.text = ("X" if pad else "Space")+"    "+verb+" stack"
	swap.text = ("Y" if pad else "Tab")+"    Switch side"
	leave.text = ("B" if pad else "Esc")+"    Close"
	var story = ui.room.story
	var empty := selected.is_empty() or (not taking and Goods.available(story,selected)==0)
	var full: bool = not Goods.can_add(story,selected) if taking else story.chest.get(selected,0)>=Goods.STACK_LIMIT
	_enable(one,not empty and not full and not ui.pending)
	_enable(stack,not one.disabled)
	_enable(swap,not cards[int(not taking)].is_empty())

func _enable(button: Button, available: bool) -> void:
	button.disabled = not available
	button.modulate = Color.WHITE if available else Color(1,1,1,.48)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available else Control.CURSOR_ARROW

func move(ui, whole: bool) -> void:
	if one.disabled or ui.pending:
		return
	var kind := "take" if taking else "store"
	ui.pending = true
	_controls(ui)
	ui.room.inventory_action(kind+"_stack" if whole else kind,selected)

func switch_side(ui) -> void:
	if swap.disabled:
		return
	var other: Dictionary = cards[int(not taking)]
	other.get(selected,other.values()[mini(index,other.size()-1)]).grab_focus()

func input(ui, event: InputEvent) -> bool:
	var joy := event is InputEventJoypadButton
	if joy or event is InputEventKey or event is InputEventMouseButton:
		if pad!=joy:
			pad = joy
			_controls(ui)
	if event.is_action_pressed("ui_cancel") or (joy and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]) or (
			event is InputEventKey and event.keycode in [KEY_I,KEY_F2]):
		ui.close()
	elif (joy and event.button_index==JOY_BUTTON_Y) or (event is InputEventKey and event.keycode==KEY_TAB):
		switch_side(ui)
	elif (joy and event.button_index==JOY_BUTTON_X) or (event is InputEventKey and event.keycode==KEY_SPACE):
		move(ui,true)
	elif event.is_action_pressed("ui_accept") or (joy and event.button_index==JOY_BUTTON_A):
		if selected.is_empty():
			ui.close()
		else:
			move(ui,false)
	else:
		return false
	return true
