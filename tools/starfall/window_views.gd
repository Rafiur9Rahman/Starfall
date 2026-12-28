extends Node
## Offline only. Capture our actual streets in the game renderer, from
## each side of a real building. No editor, player saves or live viewports
## are needed to use the finished panes. See tools/astra/README.md.
const GAME := preload("res://room_3d/room.tscn")
const Windows := preload("res://room_3d/shop_windows.gd")
const Plan := preload("res://room_3d/shop_catalog.gd")
const Town := preload("res://room_3d/town.gd")
const SETTLE_LIMIT := 270
const SUN := [12.,22.]
const QUALITY := .85
const EYE := Windows.EYE
const CLEARANCE := .18
const SHOPFRONT := 2.14
const VERANDA := 3.34
const FRAME := .53
# At the Guild the 21 m lighthouse fills the upper pane. Give the
# lantern and its cap room inside the arched window. This is the lens
# that makes the street texture, independent of the player's camera.
const BEACON_FOV := 124.
const BEACON_PITCH := 20.
const BRANCH := "--public-rooms"
var room
var camera: Camera3D
var failed := false

@onready var root := get_tree().root

func _ready() -> void:
	call_deferred("_bake")

func _bake() -> void:
	if DisplayServer.get_name()=="headless" or "--bake-views" not in OS.get_cmdline_user_args():
		push_error("Run with a real renderer and -- --bake-views in an isolated profile.")
		get_tree().quit(1)
		return
	room = GAME.instantiate()
	add_child(room)
	await get_tree().process_frame
	room._travel(true,false)
	room.set_physics_process(false)
	room.orbit.set_process(false)
	room.town.sound.enabled = false
	camera = room.orbit.lens
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = Windows.FOV
	root.content_scale_size = Windows.TILE*2
	root.size = Windows.TILE*2
	for layer in root.find_children("*","CanvasLayer",true,false):
		layer.hide()
	for body in root.find_children("*","CharacterBody3D",true,false):
		body.hide()
	var args := OS.get_cmdline_user_args()
	var names := Plan.Branch.IDS if BRANCH in args else Windows.SHOPS
	for id:String in names:
		if BRANCH in args and "--all" not in args and id not in args:
			continue
		await _building(id)
		if failed:
			break
	get_tree().quit(1 if failed else 0)

func _building(id: String) -> void:
	var branch := id in Plan.Branch.IDS
	var door: Vector3 = Town.Layout.base(Plan.Branch.door(id)) if branch else Plan.DOORS[id]
	var bounds: Vector3 = Town.Districts.HALL if id=="studio" else Town.WALL
	var basis := Basis(Vector3.UP,PI if id in Plan.NORTH_FACING else 0.)
	var offset := 0.
	if branch:
		var spec:Dictionary = Plan.Branch.SITES[id]
		bounds = Vector3(spec.left+spec.right,spec.height,spec.depth)
		offset = (spec.right-spec.left)*.5
	var center := door-basis.z*bounds.z*.5+basis.x*offset
	room.actor.position = door+basis.z*2.
	for frame in SETTLE_LIMIT:
		await get_tree().process_frame
		if frame>=10 and room.town.stream.settled():
			break
	if not room.town.stream.settled():
		push_error("Scenery did not settle at "+id)
		failed = true
		return
	var size := Windows.TILE
	var atlas := Image.create_empty(size.x*2,size.y*4,false,Image.FORMAT_RGB8)
	for column in SUN.size():
		room.town.apply_weather(SUN[column],.13,0.)
		for row in 4:
			camera.fov = Windows.FOV
			var orientation := basis*Basis(Vector3.UP,row*TAU*.25)
			var depth := (bounds.z if row%2==0 else bounds.x)*.5
			var at := center+Vector3.UP*EYE-orientation.z*(depth+(FRAME if branch else CLEARANCE))
			# Capture beyond the door medallion and its awning. These two
			# party walls face neighbours, so use the end of their shared alley.
			if row==2:
				at = door+Vector3.UP*EYE+basis.z*(VERANDA if branch else SHOPFRONT)
				if id=="chart_hall":
					camera.fov = BEACON_FOV
					orientation *= Basis(Vector3.RIGHT,deg_to_rad(BEACON_PITCH))
				elif id=="mill_bakery":
					# Face along the lane. The south cottage is only a few
					# steps across, and the old bread sign hangs off the west.
					at = door+Vector3.UP*EYE+basis.z*Plan.Branch.MAT
					orientation = basis*Basis(Vector3.UP,PI*.565)
			elif id in ["grain_lodge","mill_bakery"] and row%2:
				# Suncrest cottages share these plots. Capture from the
				# open end of the party wall looking down Bread Lane.
				at += basis.z*(bounds.z*.5+Plan.Branch.MAT)
				if id=="mill_bakery":
					# Step past the oven lamp on the west and out from
					# under the east cottage's striped shade.
					at += basis.z*(2.806 if row==1 else 2.13)
			elif id in ["cap_terrace","shift_kitchen"] and row==1:
				# The kitchen windows face the tree and the forge from
				# the inside bend, clear of the roots and drive wheels.
				at += basis.z*(bounds.z*.5+2.31)
				orientation = basis*Basis(Vector3.UP,PI*.354)
			elif (id in ["chart_hall","watch_lodge","reading_hall","sail_hall"] and row==3) or (id in ["beacon_inn","watch_lodge"] and row==1):
				# Step clear of the pine, the Beacon Hearth hatch and
				# the brass lamp at the corner of Lighthouse Square.
				at += basis.z*(bounds.z*.5+2.642)
			elif id=="arch_kitchen" and row==3:
				# View the civic landmark from beyond the flower stall.
				at += basis.z*(bounds.z*.5+3.511)
			elif (id=="bell_nursery" and row==3) or (id=="copper_guild" and row==1):
				# The express counter is attached to this wall.
				at += basis.z*(bounds.z*.5+1.266)
			elif (id=="loaf" and row==1) or (id=="quill" and row==3):
				at += basis.z*(bounds.z*.5+SHOPFRONT)
			camera.global_transform = Transform3D(orientation,at)
			camera.reset_physics_interpolation()
			# An offline branch bake can run with --disable-render-loop.
			# Stream the street once, then render only the camera views.
			for i in (1 if branch else 3):
				await get_tree().process_frame
				# Hide dynamic labels and walkers after the town has updated.
				for label in room.town.signs.values():
					label.hide()
				for body in room.town.find_children("*","CharacterBody3D",true,false):
					body.hide()
				for layer in root.find_children("*","CanvasLayer",true,false):
					layer.hide()
				if branch:
					RenderingServer.force_draw(false)
				else:
					await RenderingServer.frame_post_draw
			var picture := root.get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
			atlas.blit_rect(picture,Rect2i(Vector2i.ZERO,size),Vector2i(column*size.x,row*size.y))
	var tex := PortableCompressedTexture2D.new()
	tex.keep_compressed_buffer = true
	tex.create_from_image(atlas,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY,false,QUALITY)
	var output := Windows.sheet(id)
	if ResourceSaver.save(tex,output)!=OK:
		push_error("Could not save "+output)
		failed = true
	if "--preview" in OS.get_cmdline_user_args():
		atlas.save_png("user://"+id+"_panes.png")
	print(id," baked ",output)
