extends "res://room_3d/hollows_check.gd"
## Walk all the company paths in many shapes. In the actual game inspect
## three expeditions, hold a conversation and follow the same crew to the lift.
const Company := preload("res://room_3d/deep_company.gd")
const SHAPES := 96
const ROUTE_STEP := .5
const WELCOME := Book.WALK_IN+1.

func _ready() -> void:
	if not ProjectSettings.globalize_path("user://").replace("\\","/").contains("/StarfallChecks-"):
		get_tree().quit(2)
		return
	_routes()
	add_child(room)
	await frames(12)
	room.setup_menu(false)
	await frames(4)
	field = room.training.field
	wild = field.wildlife
	d = room.depths
	capture = "--capture" in OS.get_cmdline_user_args()
	await _setup_depth()
	if floor_view:
		await _journey()
	await finish_audio_check()
	print("COMPANY failures: ",errors)
	get_tree().quit(int(errors>0))

func _routes() -> void:
	var book := Book.new()
	var party := Company.new()
	var checks := 0
	var minimum := 20.
	for index in SHAPES:
		var m := Map.new(GUIDE_SEED+index,index)
		for post in Map.FOES:
			book.outfit = {site=m.site,floor=m.level,crew=post,post=post,start=1.,result=Book.FRESH}
			var last := PackedVector2Array()
			for tick in ceili(Company.HOME_AGAIN/ROUTE_STEP):
				party.sample(m,book,tick*ROUTE_STEP+1.)
				for i in Company.SIZE:
					var p := party.positions[i]
					if not m.passable(p) or m.zone(p)>=0 or (last and p.distance_to(last[i])>1.):
						verify(false,"traveller off route at %s %s %s %s"%[index,post,i,p])
						return
					if party.solidity[i]>.9:
						for j in i:
							if party.solidity[j]>.9:
								minimum = minf(minimum,p.distance_to(party.positions[j]))
					checks += 1
				last = party.positions.duplicate()
	print("COMPANY paths ",checks," samples, closest pair ",minimum)
	verify(checks==SHAPES*Map.FOES*ceili(Company.HOME_AGAIN/ROUTE_STEP)*Company.SIZE and minimum>Company.RADIUS*2.,"travelling parties stay on safe ground without stacking")
	party.sample(Map.new(GUIDE_SEED,KEY),book,4.)
	verify(party.crew==Company.NONE,"another floor sees no copy")

func _at(seconds:float) -> void:
	room.world_time.day = floori(seconds/Book.DAY)+1
	room.world_time.seconds = fposmod(seconds,Book.DAY)*room.world_time.SPEED
	await frames(4)

func _journey() -> void:
	var s := d.book
	var group := floor_view.company
	var old_hp := s.health(KEY).duplicate()
	var m := floor_view.map
	var guard_rail:int = field.yard.movement_only.size()
	for team in Book.CREWS.size():
		var start := s.due
		await _at(start+17.)
		await frames(24)
		verify(group.crew==team and group.bodies.size()==Company.SIZE and room.deep_view.visitors.labels.size()==Company.SIZE,"met all four from "+Book.CREWS[team])
		var p := group.positions[0]
		await _step(p+group.headings[0]*4.4+Vector2.RIGHT,p)
		await _snap("walk"+str(team))
		await _at(start+WELCOME)
		p = group.positions[0]
		await _step(p+group.headings[0]*1.72,p,22)
		verify(d.prompt(room,room.story).contains(Book.CAPTAINS[team]),"nearest is the captain")
		await _use()
		verify(room.hud.toast.text==group.greeting(0),"A for a clue from "+Book.CAPTAINS[team])
		await _snap("guide"+str(team))
		if team==0:
			await _pad(JOY_BUTTON_BACK)
			await _snap("company_map")
			await _pad(JOY_BUTTON_B)
		await _at(start+Book.SETTLE+.1)
		verify(s.outfit.result==Book.HELP and s.health(KEY)==old_hp,"watched battle left for the player")
		await _at(start+Company.HOME_AGAIN+1.)
		verify(group.crew==Company.NONE and field.yard.movement_only.size()==guard_rail and room.deep_view.visitors.actors.is_empty(),"company gone by lift, no stale collision or portraits")
		await _at(start+Book.SALE+1.)
		verify(s.last.crew==team and s.runs==team+1 and not s.sales and Book.valid(s.snapshot()),"the Guild logs standing watch")
	await _step(Map.HOME+Vector2.UP*1.58,Map.HOME)
	await _use()
	verify(d.active.is_empty(),"no occupied levels after departure")
