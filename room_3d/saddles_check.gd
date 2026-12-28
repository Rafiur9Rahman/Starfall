extends "res://room_3d/public_rooms_check.gd"
## The fixture moves only between visits. Whistle at a real gate, ride up
## the public street at minimum view, leave the saddle off the sill, enter
## with the horse following and ride away on the same horse after dinner.
const GATES := {
	"Tideglass":K.HIGHWAYS[5][1], "Suncrest":K.Road.CLIMB[-5],
	"Mossbell":K.HIGHWAYS[0][-2], "Cinderstep":K.HIGHWAYS[1][-2],
	"Cairnwatch":K.HIGHWAYS[2][-2], "Crownmere":K.HIGHWAYS[7][-2],
	"Driftlight":K.DRIFT+Vector2.LEFT*62.
}
const SETTLE := 34
const STEER_LIMIT := 2900
const TURN := .67
const ALIGHT := 5.11
const BREAD_COURT := Vector2(0,2.63)
const LEDGER_COURT := Vector2(-7.07,0)
const COAT := "Honey"

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	room.save_path = temp_path
	add_child(room)
	await frames(10)
	verify(room.story.start_adventurer(),"solo traveller")
	room.lodge.check_out(room.story)
	room.story.horse = COAT
	room.set_view_distance(0,false)
	room.set_camera_assist(true,false)
	room._travel(true,false)
	await frames(7)
	var args := OS.get_cmdline_user_args()
	for id:String in Sites.IDS:
		var city := Sites.town(id)
		if "--only" in args and city not in args and id not in args:
			continue
		var earlier := errors
		await _visit(city,id)
		if errors!=earlier or not room.outside or room.ride.index!=-1:
			verify(false,"interrupted the ride in "+id)
			break
	print("SADDLES failures: ",errors)
	await finish_audio_check()
	get_tree().quit(int(errors>0))

func _visit(city:String,id:String) -> void:
	room.story.satiety = Meals.CAP
	room.world_time.seconds = NIGHT*Clock.HOUR_SECONDS
	room.refresh_weather()
	await _place_outdoors(GATES[city])
	verify(room.town.raining,"rainy approach · "+id)
	if not await _saddle(id):
		return
	var ride := _street(id)
	if not await _follow_street(ride,id):
		return
	await pad(JOY_BUTTON_A)
	await frames(SETTLE)
	if room.ride.mounted:
		verify(false,"dismount near "+id+" at "+str(room.actor.position))
		return
	verify(room.ride.mount_name()==COAT and not room.ride.near_door(room,room.ride.tied),
		"alight clear of the door · "+id)
	# The horse can arrive on either side. Clear its nose before
	# following a route which begins on the far side of the saddle.
	var spot:Vector2 = room.atlas.location(room)
	var tied := Vector2(room.ride.tied.x,room.ride.tied.z)
	var heading:Vector2 = Vector2(room.actor.basis.z.x,room.actor.basis.z.z)
	if spot.direction_to(tied).dot(spot.direction_to(Sites.step(id)))>.53:
		var around := PackedVector2Array([spot+heading*room.ride.REACH,tied+heading*room.ride.REACH])
		if not await _walk(around):
			verify(false,"walk around the horse · "+id)
			return
	if not await _walk_to(id,"street"):
		return
	await frames(64)
	if not await _enter(id):
		return
	verify(room.ride.index==-1 and room.story.horse==COAT,"leave the horse safely outside · "+id)
	if not await _leave(id):
		return
	var walk:PackedVector2Array = room.atlas.routes.route(room.atlas.location(room),ride[-1])
	if not await _walk(walk) or not await _saddle(id+" again"):
		verify(false,"call after the visit at "+str(room.actor.position))
		return
	var back := PackedVector2Array([ride[-1],ride[-1].move_toward(ride[-2],room.ride.ENTRANCE_GAP+TURN)])
	if not await _follow_street(back,id+" away"):
		return
	await pad(JOY_BUTTON_A)
	await frames(SETTLE)
	await pad(JOY_BUTTON_DPAD_LEFT)
	await frames(10)
	verify(not room.ride.mounted and room.ride.index==-1 and room.story.horse==COAT,"ride away and recall · "+id)

func _saddle(label:String) -> bool:
	await pad(JOY_BUTTON_DPAD_LEFT)
	await frames(10)
	await pad(JOY_BUTTON_A)
	await frames(SETTLE)
	var ready:bool = room.ride.mounted and room.ride.mount_name()==COAT
	verify(ready,"whistle and mount at "+label+" "+str(room.actor.position))
	return ready

func _street(id:String) -> PackedVector2Array:
	var centre := Sites.centre(id)
	var approach := Sites.door(id)+Sites.facing(id)*ALIGHT
	var street := PackedVector2Array()
	# Follow the main road as far as the turn into each quarter.
	match id:
		"mill_bakery","grain_lodge":
			for at:Vector2 in K.Road.CLIMB.slice(-4,-1):
				street.append(at)
			# Leave the bakery queue for pedestrians. The horses stop
			# in the open part of the court, between the two stalls.
			if id=="mill_bakery":
				street.append(centre+BREAD_COURT)
			else:
				street.append(centre)
				street.append(centre+LEDGER_COURT)
			return street
		"beacon_inn","copper_guild":
			if id=="copper_guild":
				street.append(centre)
			var bend := centre+Vector2.RIGHT*(-23.74 if id=="beacon_inn" else 23.74)
			street.append(bend)
			street.append(Vector2(bend.x,approach.y))
		_:
			if id=="shift_kitchen":
				street.append(centre)
			street.append(Vector2(approach.x,centre.y))
	street.append(approach)
	return street

func _follow_street(path:PackedVector2Array,label:String) -> bool:
	var ticks := 0
	var valid := true
	var at:Vector2 = room.atlas.location(room)
	for dest in path:
		while at.distance_to(dest)>TURN and ticks<STEER_LIMIT:
			steer(at.direction_to(dest).rotated(room.orbit.yaw))
			await frames(1)
			ticks += 1
			valid = valid and room.ride.mounted and absf(room.actor.position.y-Town.Layout.street_y(room.actor.position))<.026
			var next:Vector2 = room.atlas.location(room)
			valid = valid and next.distance_to(at)<.16
			at = next
		if ticks>=STEER_LIMIT:
			print("BLOCKED ",at," → ",dest," on ",path)
			break
	steer(Vector2.ZERO)
	await frames(SETTLE)
	print("RIDE ",label," ",ticks," ticks to ",room.actor.position)
	var okay:bool = ticks<STEER_LIMIT and valid and room.actor.position.distance_to(Town.Layout.base(path[-1]))<1.
	verify(okay,"horse and rider on the ground · "+label)
	return okay
