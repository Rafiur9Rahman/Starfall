extends RefCounted
## A public room shares the street threshold, wall cuts and sight lines
## used by the market. Keep their furnishing and activities independent.
const Plan := preload("res://room_3d/shop_catalog.gd")
const Inn := preload("res://room_3d/lodge_set.gd")
const Resident := preload("res://room_3d/resident.gd")
const Kit := preload("res://room_3d/kit.gd")
const TURN := 6.5
const LINTEL := Vector3(0,3.53,.24)
var inn: Inn
var k: Kit
var clerk: Resident
var root: Node3D
var back: Node3D
var sides: Array[Node3D] = []

func shell(shop, parent: Node3D, id: String, street: String, tint: Color, trim: Color) -> void:
	inn = shop.inn
	k = shop.k
	root = parent
	inn._floor(root,Plan.SIZE)
	back = inn._wall(root,-Plan.EXIT,0,Plan.SIZE.x,tint)
	var front := inn._wall(root,Plan.EXIT,PI,Plan.SIZE.x,trim,true)
	var arch := Inn.Architecture.new()
	arch.k = k
	arch._door(front)
	shop.game.town.entries.room_door(id,inn,front,arch)
	shop.game.guild._mark(front,street,LINTEL,3.17)
	for side in [-1,1]:
		var wall := inn._wall(root,Vector3.RIGHT*side*Plan.SIZE.x*.5,-side*PI*.5,Plan.SIZE.y,trim)
		sides.append(wall)
		inn._window(front,side*5.44)
		inn.architecture._lantern(front,side*2.96,3.16)
		for x in [-3.78,3.78]:
			inn.architecture._lantern(wall,x,3.22)
	k.batch(front)

func staff(shop, id: String, who: String, role: int, at: Vector3) -> void:
	clerk = Resident.new()
	shop.staff[id] = clerk
	root.add_child(clerk)
	clerk.position = at
	clerk.build(k,who,Resident.ROUTE_ROLES.find(role))
	var step := k.group(root,"Counter step",Vector3(at.x,0,at.z))
	k.box(step,Vector3.UP*.5*at.y,Vector3(1.52,at.y,1.16),Inn.OAK)
	inn._block(step,Vector3(1.52,1.93,1.16))

func turn(game, delta: float, speaking: bool) -> void:
	var to: Vector3 = game.actor.position-clerk.global_position
	var yaw := clampf(wrapf(atan2(to.x,to.z),-PI,PI),-1.21,1.21)
	clerk.rotation.y = lerp_angle(clerk.rotation.y,yaw,1.0-exp(-TURN*delta))
	clerk.pose(delta,0,speaking)

func focus(game, at: Vector3, offset: Vector3, aim: Vector3) -> void:
	var lens: Camera3D = game.orbit.lens
	var point := root.global_position+at
	lens.position = point+offset
	lens.look_at(point+aim)
	for wall in inn.walls:
		wall.visible = wall.to_local(lens.position).z>game.orbit.CUT_DISTANCE
	game.orbit._clear_view()
