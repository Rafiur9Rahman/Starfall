extends Node3D
## This machine only. Both people leave with the scenery cell. The
## register, interaction point and any response to danger stay on the host.
const Plan := preload("res://room_3d/watch_plan.gd")
const Guard := preload("res://room_3d/watch_guard.gd")
const Craft := preload("res://room_3d/watch_tower.gd")
const CONTACT := 5.
const GLANCE := 1.02
const TURN := 4.7
const HALF_WATCH := 4.63
const SHOUT := 2.8
const ARROW_TIME := .28
const AMBER := Color("ffac42")
const LAMP_POWER := 2.53
var town
var post:Plan.Post
var keeper:Guard
var bow:Guard
var _warm:Array[Callable] = []
var _light := OmniLight3D.new()
var _elapsed := 0.
var _target := Vector3.ZERO
var _arrow:Node3D
var _draw := 0.
var _alert := 0.
var _flight := 0.
var _spark:MeshInstance3D

func start(place,station:Plan.Post) -> void:
	town = place
	post = station
	_elapsed = absf(post.feet.x)
	add_child(_light)
	_light.position = Plan.LIGHT+Vector3.BACK*.87
	_light.light_color = AMBER
	_light.omni_range = 7.3
	_light.light_energy = LAMP_POWER*town.weather._brightness
	town._fade_light(_light)
	var k = town.kit
	var colors:Array = Craft.PAINT[post.style]
	keeper = _recruit(post.sentry,to_local(post.guard),colors[0],post.style,false)
	bow = _recruit(post.title+" archer",Plan.LOOKOUT,colors[1],post.style+2,true)
	_spark = k.ball(self,Vector3(0,Plan.PLATFORM+2.6,2.21),Vector3(.34,.38,.34),k.mat(Color("ff5c34"),0.,2.38),9)
	_spark.hide()
	_arrow = k.group(self,"Warning shot")
	k.rod(_arrow,Vector3.ZERO,Vector3.BACK*.83,.023,k.GOLD,5)
	k.ball(_arrow,Vector3.ZERO,Vector3(.056,.056,.162),AMBER,7)
	_arrow.hide()

func _recruit(label:String,at:Vector3,colour:Color,variant:int,raised:bool) -> Guard:
	var actor := Guard.new()
	actor.name = label
	add_child(actor)
	actor.position = at
	actor.uniform = colour
	actor.archer = raised
	actor.hide()
	_warm.append_array(actor.build_steps(town.kit,label,variant))
	_warm.append(actor.arm.bind(town.kit))
	_warm.append(actor.show)
	return actor

func signal_danger(at:Vector3,release:bool) -> void:
	_target = to_local(at)
	_alert = SHOUT
	_draw = 0. if release else 1.
	_flight = ARROW_TIME if release and not Settings.reduced_motion else 0.

func alarmed() -> bool:
	return _alert>0.

func _process(delta:float) -> void:
	if not _warm.is_empty():
		var build:Callable = _warm.pop_front()
		build.call()
		if not _warm.is_empty():
			return
	_light.light_energy = LAMP_POWER*town.weather._brightness
	_elapsed += delta
	_alert = maxf(0.,_alert-delta)
	_flight = maxf(0.,_flight-delta)
	_spark.visible = alarmed()
	_arrow.visible = _flight>0.
	if _arrow.visible:
		var origin := bow.position+bow.basis*Vector3(.29,1.13,.68)
		_arrow.position = origin.lerp(_target,1.-_flight/ARROW_TIME)
		_arrow.look_at(to_global(_target))
	var nearby := to_local(town.player.global_position)-keeper.position
	var talk:bool = town.chatting==post.key
	var scan := 0. if Settings.reduced_motion else sin(_elapsed*PI/HALF_WATCH)*GLANCE
	var weight := 1.-exp(-delta*TURN)
	var focus := _target-keeper.position if alarmed() else nearby
	var follow := alarmed() or talk or nearby.length_squared()<CONTACT*CONTACT
	var heading := atan2(focus.x,focus.z) if follow else -scan*.63
	keeper.rotation.y = lerp_angle(keeper.rotation.y,heading,weight)
	keeper.pose(delta,0.,talk)
	var aim := _target-bow.position
	bow.rotation.y = lerp_angle(bow.rotation.y,atan2(aim.x,aim.z) if alarmed() else scan,weight)
	bow.aim = move_toward(bow.aim,_draw if alarmed() else 0.,delta*TURN)
	bow.pose(delta,0.,false)
