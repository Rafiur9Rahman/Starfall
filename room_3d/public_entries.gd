extends RefCounted
## Shared meshes, private collision rights. Keeping the centre gate separate
## lets a visitor hold a door while a second visitor stops at its handle.
const Arch := preload("res://room_3d/architecture.gd")
const Portal := preload("res://room_3d/public_door.gd")
const JAMB := Portal.Passage.JAMB
const NAMES := {"bakery":"loaf","scribe":"quill","inn":"starling"}
const LEAF_CLEARANCE := .17
const RECESS := 1.42
var outside := {}
var inside := {}
var _showing := {}

func shop_wall(town, parent: Node3D, size: Vector3, kind: String, arch, where: Vector3,
		jamb := JAMB) -> void:
	var key: String = NAMES.get(kind,kind)
	var span := size.x*.5-jamb
	for side in [-1,1]:
		var wing: StaticBody3D = town._block(parent,Vector3(span,size.y,size.z))
		wing.position.x = side*(jamb+span*.5)
	var rear: StaticBody3D = town._block(parent,Vector3(jamb*2,size.y,size.z-RECESS))
	rear.position.z = -RECESS*.5
	var gate: StaticBody3D = town._block(parent,Vector3(jamb*2,Arch.INSIDE_LINTEL,Portal.GATE_DEPTH))
	gate.position.z = parent.to_local(where).z+LEAF_CLEARANCE
	var normal := parent.global_basis.z.normalized()
	outside[key] = {at=where,normal=normal,gate=gate,arch=arch,jamb=jamb}
	_showing[key] = 0.0

func room_door(key: String, inn, wall: Node3D, arch, jamb := JAMB) -> void:
	var gate: StaticBody3D = inn._block(wall,Vector3(2*jamb,Arch.INSIDE_LINTEL,Portal.GATE_DEPTH),
			Vector3.BACK*LEAF_CLEARANCE,true)
	inside[key] = {at=wall.global_position,normal=Vector3.FORWARD,gate=gate,arch=arch,jamb=jamb}

func present(game) -> void:
	var players: Array = game.party.play.members.values() if game.party and game.party.active else []
	for key in outside:
		var amount: float = game.portal.swing if game.portal.id==key else 0.0
		for member in players:
			if member.body.portal.id==key:
				amount = maxf(amount,member.body.portal.swing)
		if key==game.Shops.Stores.ID:
			amount = maxf(amount,game.retail.view.swing)
		if amount==_showing[key]:
			continue
		_showing[key] = amount
		var ease := smoothstep(0,1,amount)
		outside[key].arch.set_door_open(ease)
		inside[key].arch.set_door_open(ease)
