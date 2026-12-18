extends Control
## A close view of the lodge runner, opened through the breakfast table.
## This view sends only a stitch name through the normal answer path.
const Cloth := preload("res://room_3d/apron_cloth.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const DESK := Vector2(1280,720)
const RUNNER := Rect2(69,93,531,527)
const PATCH := Vector2(212,206)
const OFFSET := Vector2(116,141)
const STRIDE := Vector2(225,221)
const LETTER := Rect2(571,119,613,479)
const ACTION := Rect2(636,493,476,64)
const CLOSE := Rect2(1006,626,182,50)
const INK := Color("362735")
const WASH := Color("170e21d6")
const CREAM := Color("ffefcb")
const FRAY := Color("ffc46f")
const WOOL := Color("702f40")
const SEAM := Color("ffdea0")
const TEAL := Color("195857")
const PARCHMENT := Color("f8deb3")
const THREAD := Color("ac7143")
const DIM := Color("6c5051")
const INDIGO := Color("292037")
const HIT_ACTION := 6
const HIT_CLOSE := 7
const STICK := .69
const RELEASE := .32
var story
var hud
var selected := 0
var _pad := false
var _stick := Vector2.ZERO
var _press := -1
var icons: Array[Control] = []

func build(owner_hud) -> void:
	hud = owner_hud
	hud.panel.add_child(self)
	custom_minimum_size = DESK
	focus_mode = FOCUS_ALL
	mouse_filter = MOUSE_FILTER_STOP
	for i in Cloth.IDS.size():
		var at := _square(i).position+Vector2(51,39)
		icons.append(Icon.place(self,Cloth.ICONS[i],Rect2(at,Vector2.ONE*110)))
	hide()

func unfold(record) -> void:
	story = record
	var next: int = record.apron.waiting(record)
	selected = maxi(next,0)
	_press = -1
	_stick = Vector2.ZERO
	hud.hearth.hide()
	hud.replies.hide()
	show()
	resize_to_fit()
	grab_focus()
	hud.get_parent().fx.play("paper")
	refresh()

func refresh() -> void:
	if not visible:
		return
	for i in Cloth.IDS.size():
		icons[i].modulate.a = 1. if _sewn(i) or Cloth.earned(story,Cloth.IDS[i]) else .51
	queue_redraw()

func device(pad: bool) -> void:
	_pad = pad
	if visible:
		queue_redraw()

func put_away() -> void:
	if visible:
		hide()
		story = null
		hud.panel.scale = Vector2.ONE
		hud.panel.reset_size()

func resize_to_fit() -> void:
	var view := get_viewport_rect().size
	var factor := minf(view.x/DESK.x,view.y/DESK.y)
	hud.panel.size = DESK
	hud.panel.scale = Vector2.ONE*factor
	hud.panel.position = ((view-DESK*factor)*.5).round()

func _sewn(i: int) -> bool:
	return Cloth.IDS[i] in story.apron.patches

func _ready_to_sew() -> bool:
	var id: String = Cloth.IDS[selected]
	return id not in story.apron.mine and Cloth.earned(story,id)

func _square(i: int) -> Rect2:
	return Rect2(OFFSET+Vector2(i%2,i>>1)*STRIDE,PATCH)

func _hit(p: Vector2) -> int:
	if CLOSE.has_point(p):
		return HIT_CLOSE
	if _ready_to_sew() and ACTION.has_point(p):
		return HIT_ACTION
	for i in Cloth.IDS.size():
		if _square(i).has_point(p):
			return i
	return -1

func _select(i: int) -> void:
	if selected!=i:
		selected = i
		queue_redraw()

func _commit() -> void:
	if _ready_to_sew():
		hud.chosen.emit(Cloth.SEW+Cloth.IDS[selected])

func handle(event: InputEvent) -> bool:
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var axis: int = event.axis
		if absf(event.axis_value)<RELEASE:
			_stick[axis] = 0.
		elif absf(event.axis_value)>STICK and _stick[axis]==0.:
			_stick[axis] = signf(event.axis_value)
			if _stick[1-axis]==0.:
				_select(selected^(1<<axis))
		return true
	if event is InputEventKey and event.echo:
		return true
	var key := int(event.keycode) if event is InputEventKey and event.pressed else -1
	var btn := int(event.button_index) if event is InputEventJoypadButton and event.pressed else -1
	if key==KEY_ESCAPE or btn==JOY_BUTTON_B:
		hud.chosen.emit("")
	elif key in [KEY_ENTER,KEY_E,KEY_SPACE] or btn==JOY_BUTTON_A:
		_commit()
	elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D] or btn in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		_select(selected^1)
	elif key in [KEY_UP,KEY_W,KEY_DOWN,KEY_S] or btn in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		_select(selected^2)
	elif key>=KEY_1 and key<KEY_1+Cloth.IDS.size():
		_select(key-KEY_1)
	else:
		return false
	return true

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var idx := _hit(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if idx>=0 else CURSOR_ARROW
		if event is InputEventMouseButton:
			accept_event()
			if event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
				hud.chosen.emit("")
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:
					_press = idx
				elif _press==idx and idx>=0:
					_press = -1
					if idx==HIT_CLOSE:
						hud.chosen.emit("")
					elif idx==HIT_ACTION:
						_commit()
					else:
						_select(idx)
		return
	if handle(event):
		accept_event()

func _box(rect: Rect2,colour: Color,radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(radius)
	draw_style_box(style,rect)

func _thread(r: Rect2,colour: Color,gap := 6.) -> void:
	var corners := [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	for i in corners.size():
		draw_dashed_line(corners[i-1],corners[i],colour,2.,gap,true,true)

func _text(at: Vector2,s: String,height: int,tint: Color,width := -1.,title := false,center := false) -> void:
	var f := SERIF if title else get_theme_default_font()
	draw_string(f,at,s,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,width,height,tint)

# Embroider the local name on personal stitches. A change of character
# name updates the signature, without publishing an account identifier.
func monogram() -> String:
	var name_parts := String(hud.get_parent().look.name).split(" ",false)
	if name_parts.is_empty():
		return "✦"
	var initials := name_parts[0].left(1)
	if name_parts.size()>1:
		initials += name_parts[-1].left(1)
	return initials.to_upper().left(2)

func _swatch(i: int) -> void:
	var rect := _square(i)
	var mine: bool = Cloth.IDS[i] in story.apron.mine
	var ready := Cloth.earned(story,Cloth.IDS[i])
	var focus := i==selected
	_box(rect.grow(5),FRAY if focus else INK,14)
	var dye: Color = Cloth.TINTS[i] if _sewn(i) else DIM
	_box(rect,dye,10)
	for n in 6:
		var p := rect.position+Vector2.ONE*(15.+n*32.)
		draw_line(Vector2(rect.position.x+2,p.y),Vector2(rect.end.x-2,p.y),Color("f5c88a16"),9.)
		draw_line(Vector2(p.x,rect.position.y+2),Vector2(p.x,rect.end.y-2),Color("170e2117"),9.)
	_thread(rect.grow(-9),SEAM if focus else Color("eed298a8"))
	var mark := "Yours" if mine else "Ready to sew" if ready else "In the cloth" if _sewn(i) else "A loose thread"
	_text(rect.position+Vector2(0,174),mark,18,CREAM,rect.size.x,true,true)
	if mine:
		var stamp := rect.position+Vector2(176,36)
		draw_circle(stamp,19,SEAM,true,-1,true)
		draw_circle(stamp,17,dye.darkened(.4),true,-1,true)
		_text(stamp+Vector2(-16,5),monogram(),15,CREAM,32,true,true)
	elif ready:
		draw_circle(rect.position+Vector2(181,31),11,INK,true,-1,true)
		draw_circle(rect.position+Vector2(181,31),7,FRAY,true,-1,true)

func _draw() -> void:
	if not visible or not story:
		return
	draw_rect(Rect2(-2000,-2000,5280,4720),WASH)
	_text(Vector2(75,61),"The apron cloth",36,CREAM,-1,true)
	_text(Vector2(473,55),"T H E    S L E E P I N G    S T A G",15,FRAY)
	_box(RUNNER.grow(3),THREAD,13)
	_box(RUNNER,WOOL,12)
	_thread(RUNNER.grow(-12),SEAM)
	_thread(RUNNER.grow(-20),Color("d58862"))
	for i in Cloth.IDS.size():
		_swatch(i)
	_box(LETTER.grow(2),THREAD,10)
	_box(LETTER,CREAM,9)
	draw_rect(LETTER.grow(-13),Color("d5ad76"),false,1)
	var id: String = Cloth.IDS[selected]
	var ready := Cloth.earned(story,id)
	var mine: bool = id in story.apron.mine
	var header: String = "A note from "+Cloth.WRITERS[selected] if ready else "A story to bring to the table"
	_text(Vector2(636,183),header.to_upper(),16,TEAL,494.)
	_text(Vector2(636,234),Cloth.NAMES[selected],35,INK,500.,true)
	draw_line(Vector2(636,253),Vector2(1117,253),THREAD)
	var words: String = story.apron.caption(story,selected)
	var f := get_theme_default_font()
	var fs := 21
	while fs>17 and f.get_multiline_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,484,fs).y>195:
		fs -= 1
	draw_multiline_string(f,Vector2(636,292),words,HORIZONTAL_ALIGNMENT_LEFT,484,fs,-1,INK)
	if _ready_to_sew():
		_box(ACTION,TEAL,13)
		var action := "Add your initials" if _sewn(selected) else "Stitch this square"
		_text(ACTION.position+Vector2(0,39),("A     " if _pad else "Enter     ")+action,21,CREAM,ACTION.size.x,true,true)
	else:
		_box(ACTION,PARCHMENT,13)
		var line := "Your stitches are here" if mine else "Someone else stitched this square" if _sewn(selected) else "Bring this story back when you’re ready"
		_text(ACTION.position+Vector2(0,39),line,19,INK,ACTION.size.x,true,true)
	_box(CLOSE,INDIGO,14)
	_text(CLOSE.position+Vector2(0,32),("B    " if _pad else "Esc    ")+"Close",19,CREAM,CLOSE.size.x,false,true)
	var count: int = story.apron.patches.size()
	_text(Vector2(74,661),("D-pad" if _pad else "Arrows")+"    Read a square",18,CREAM)
	_text(Vector2(402,661),"Our cloth is complete" if count==Cloth.IDS.size() else "%d of %d sewn at this table"%[count,Cloth.IDS.size()],19,FRAY,-1,true)
