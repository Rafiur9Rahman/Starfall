extends Control
## Only the dressed traveller needs a live 3D viewport. The six cards
## share one texture baked from the same models by bake_portraits.gd.
const Model := preload("res://room_3d/oracle_model.gd")
const Kit := preload("res://room_3d/kit.gd")
const CANVAS := Vector2(1280,720)
const CENTRE := Vector2(315,354)
const FLOOR := Vector2(315,553)
const LIGHT := Color("ffdc9d")
const BODY_RECT := Rect2(52,92,526,492)
const BODY_HEIGHT := 2.05
const FACE_HEIGHT := 1.25
const CAMERA_TILT := -6.0
const DRAG_SPEED := .012
const STICK_SPEED := 3.4
const STICK_DEADZONE := .18
const START_YAW := -.20
const POSES := ["Idle","Walk","Run"]
const SPEEDS := [0.0,Model.WALK,Model.RUN]
const GLOW_STEPS := 96
const PORTRAITS := "res://room_3d/view_portraits.res"
const CARD_RECT := Rect2(15,2,146,119)
const CARD_SCALE := 2
const TILE := Vector2i(CARD_RECT.size)*CARD_SCALE

var kit := Kit.new()
var display: SubViewport
var cards: Texture2D
var model: Model
var yaw := START_YAW
var pose := 0
var dragging := false

func _ready() -> void:
	size = CANVAS
	mouse_filter = MOUSE_FILTER_IGNORE
	display = _studio(self,BODY_RECT,false)
	var turn := Control.new()
	add_child(turn)
	turn.position = BODY_RECT.position
	turn.size = BODY_RECT.size
	turn.mouse_default_cursor_shape = CURSOR_DRAG
	turn.gui_input.connect(_drag)

func _studio(parent: Control, rect: Rect2, portrait: bool) -> SubViewport:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = TILE if portrait else Vector2i(rect.size)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE if portrait else SubViewport.UPDATE_WHEN_VISIBLE
	parent.add_child(view)
	if not portrait:
		_image(parent,rect,view.get_texture())
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = FACE_HEIGHT if portrait else BODY_HEIGHT
	camera.rotation_degrees.x = CAMERA_TILT
	camera.position = Vector3.UP * (1.27 if portrait else .90) + camera.basis.z * 4.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffeaff")
	env.ambient_light_energy = .51
	camera.environment = env
	view.add_child(camera)
	camera.current = true
	_light(view,Vector3(-34,-37,0),Color("ffe7c6"),1.05)
	_light(view,Vector3(-10,53,0),Color("cbdcff"),.48)
	_light(view,Vector3(-30,152,0),Color("ffc679"),1.65)
	return view

func _light(view: SubViewport, angle: Vector3, tint: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	view.add_child(light)
	light.rotation_degrees = angle
	light.light_color = tint
	light.light_energy = energy

func _image(parent: Control, rect: Rect2, texture: Texture2D) -> void:
	var image := TextureRect.new()
	image.position = rect.position
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.size = rect.size
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	image.mouse_filter = MOUSE_FILTER_IGNORE
	image.texture = texture
	parent.add_child(image)

func portrait(parent: Control, index: int) -> void:
	if not cards:
		cards = load(PORTRAITS)
	var face := AtlasTexture.new()
	face.atlas = cards
	face.region = Rect2(TILE.x*index,0,TILE.x,TILE.y)
	face.filter_clip = true
	_image(parent,CARD_RECT,face)

func dress(look: Dictionary) -> void:
	if model:
		model.hide()
		model.queue_free()
	model = Model.new()
	display.add_child(model)
	model.build(kit,0,look)
	model.rotation.y = yaw
	model.pose(0,0,0)

func _drag(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
	elif dragging and event is InputEventMouseMotion:
		yaw += event.relative.x * DRAG_SPEED

func _process(delta: float) -> void:
	if not model or not is_visible_in_tree():
		return
	for pad in Input.get_connected_joypads():
		var axis := Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X)
		if absf(axis) > STICK_DEADZONE:
			yaw += axis * delta * STICK_SPEED
	model.rotation.y = yaw
	model.pose(delta,SPEEDS[pose],0)

func _star(at: Vector2, radius: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at+Vector2.UP.rotated(TAU*i/8.0)*radius*(.25 if i%2 else 1.0))
	draw_colored_polygon(points,colour)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,CANVAS),Color("161325"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	for i in GLOW_STEPS:
		var f := float(i)/GLOW_STEPS
		draw_circle(CENTRE+Vector2.DOWN*65,630*(1-f),Color("161325").lerp(Color("815276"),f*f))
	# Thin brass celestial dial with a small pearl at each quarter.
	for radius in [213,225]:
		draw_arc(CENTRE,radius,0,TAU,200,Color("b5886d99"),1,true)
	for i in 72:
		var axis := Vector2.UP.rotated(TAU*i/72.0)
		draw_line(CENTRE+axis*214,CENTRE+axis*(224 if i%3 == 0 else 218),Color("edb88185"),1,true)
		if i%18 == 0:
			draw_circle(CENTRE+axis*219,10,Color("372641"))
			_star(CENTRE+axis*219,12,LIGHT)
	for i in 116:
		var pos := Vector2(rng.randf_range(15,616),rng.randf_range(20,560))
		if pos.y < 128 and absf(pos.x-CENTRE.x) < 170:
			continue
		if i%8 == 0:
			_star(pos,rng.randf_range(3,8),LIGHT)
		else:
			draw_circle(pos,rng.randf_range(.7,1.6),Color("ffebc990"))
	# Rolling silhouettes behind the plinth, kept clear of the controls.
	for i in 3:
		var hills := PackedVector2Array([Vector2(0,720)])
		for x in range(0,681,40):
			var y := 476+i*57+sin(x*.012+i*2.1)*21+rng.randf_range(-19,19)
			hills.append(Vector2(x,y))
		hills.append(Vector2(680,720))
		draw_colored_polygon(hills,[Color("392945"),Color("271f38"),Color("191628")][i])
	draw_set_transform(FLOOR,0,Vector2(1,.21))
	draw_circle(Vector2(0,57),205,Color("120f22"))
	draw_circle(Vector2(0,38),195,Color("98634f"))
	draw_circle(Vector2(0,30),195,Color("2d2135"))
	draw_circle(Vector2.ZERO,196,Color("cb9062"))
	draw_circle(Vector2.ZERO,192,Color("564057"))
	draw_arc(Vector2.ZERO,171,0,TAU,150,Color("cc9369"),2,true)
	for i in 22:
		draw_circle(Vector2.ZERO,123-i*4,Color("190c2311"))
	draw_set_transform(Vector2.ZERO)
