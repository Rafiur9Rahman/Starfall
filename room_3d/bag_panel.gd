extends CanvasLayer
## Shared layout for the personal bag, local counters and trade receipt.
const Money := preload("res://room_3d/money.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const Goods := preload("res://room_3d/goods.gd")
const SERIF := preload("res://data/theme/shop_serif.tres")
const INK := Color("1c182e")
const PLUM := Color("302841")
const EDGE := Color("5d4b64")
const GOLD := Color("ffd18a")
const PAPER := Color("fff1da")
const MUTED := Color("c6bbd6")
const MINT := Color("8fe7d4")
const ROSE := Color("ffadaa")
const BASE := Vector2(1280,720)
const FRAME := Rect2(105,61,1070,598)
const PRIMARY := 1
const SELECTED := 2
const DISABLED := 3

var room
var veil := ColorRect.new()
var page: Control
var status: Label
var captured := false

func build(scene) -> void:
	room = scene
	layer = 8
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color("100b21ac")
	veil.resized.connect(_fit)
	veil.hide()

func is_open() -> bool:
	return veil.visible

func _fit() -> void:
	if page:
		page.scale = Vector2.ONE * minf(veil.size.x/BASE.x,veil.size.y/BASE.y)
		page.position = (veil.size-BASE*page.scale)*.5

func close() -> void:
	veil.hide()
	if page:
		page.hide()
		page.queue_free()
		page = null
	room.hints.show()
	room.hud.show()
	if room.party:
		room.party.menu.show()
	room.interact_queued = false
	if captured and get_window().has_focus() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func sheet(eyebrow: String, title: String, message: String, show_coin := true) -> void:
	if not is_open():
		room.interact_queued = false
		room.hints.hide()
		room.hud.hide()
		if room.party:
			room.party.menu.hide()
		room.hud.toast.hide()
		captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		veil.show()
	if page:
		page.hide()
		page.queue_free()
	page = Control.new()
	veil.add_child(page)
	page.size = BASE
	_fit()
	var board := panel(page,FRAME,INK,Color("b4885e"),20)
	var shade := board.get_theme_stylebox("panel") as StyleBoxFlat
	shade.shadow_size = 22
	shade.shadow_color = Color("0b061966")
	label(page,Rect2(146,84,670,21),eyebrow,14,MINT)
	var heading := label(page,Rect2(144,105,700,55),title,36,PAPER,true)
	heading.clip_text = true
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if show_coin:
		Icon.place(page,"coin",Rect2(871,107,40,40))
		label(page,Rect2(916,100,214,53),Money.wallet(room.story.coins),16 if room.story.coins>=100000000 else 22,GOLD,true)
	status = label(page,Rect2(146,580,840,58),message,16,MINT)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func box(fill: Color, rim: Color, radius := 11) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = rim
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	return style

func panel(parent: Control, rect: Rect2, fill := PLUM, rim := EDGE, radius := 12) -> Panel:
	var node := Panel.new()
	parent.add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	node.add_theme_stylebox_override("panel",box(fill,rim,radius))
	return node

func label(parent: Control, rect: Rect2, words: String, height: int, tint := PAPER, serif := false,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	parent.add_child(node)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size",height)
	node.add_theme_color_override("font_color",tint)
	if serif:
		node.add_theme_font_override("font",SERIF)
	node.text = words
	return node

func button(parent: Control, rect: Rect2, words: String, action: Callable, tone := 0) -> Button:
	var btn := Button.new()
	parent.add_child(btn)
	btn.position = rect.position
	btn.size = rect.size
	btn.text = words
	btn.disabled = tone == DISABLED
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if btn.disabled else Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size",17)
	for state in ["normal","pressed","hover","focus","disabled"]:
		var tint := GOLD if tone == SELECTED else PAPER
		var lit: bool = state in ["hover","pressed"]
		var bg := Color("473957") if lit else PLUM
		var rim := GOLD if lit or tone == SELECTED else EDGE
		if tone == PRIMARY:
			bg = Color("ffe6b1") if lit else GOLD
			tint = INK
		elif tone == SELECTED and not lit:
			bg = Color("513742")
		elif tone == DISABLED:
			tint = Color("a399b2")
			bg = Color("231f34")
			rim = Color("42364f")
			btn.focus_mode = Control.FOCUS_NONE
		var style := box(bg,rim)
		if state == "focus":
			style.set_expand_margin_all(3)
			style.set_border_width_all(2)
			style.border_color = MINT
			style.draw_center = false
		btn.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",tint)
		btn.add_theme_stylebox_override(state,style)
	if action.is_valid() and not btn.disabled:
		btn.pressed.connect(action)
	return btn

func link(from: Control, side: Side, to: Control) -> void:
	from.set_focus_neighbor(side,from.get_path_to(to))

func friend_name(number: int) -> String:
	if not room.party.play.members.has(number):
		return "P%d"%(number+1)
	return "P%d  ·  %s"%[number+1,room.party.play.members[number].body.look.name]
