extends RefCounted
## A small, optional honesty stall. No crimes inferred from movement,
## no automatic fines. Only a real, explicit unpaid pickup starts a record.
const Memory := preload("res://room_3d/life_memory.gd")
const Goods := Memory.Goods
const Plan := Memory.Plan
const Diary := preload("res://room_3d/life_diary.gd")
const Road := Diary.Paths.Road
const TRAY := "honesty"
const TAKE := "tray_take"
const BUY := "tray_buy"
const RETURN := "tray_settle"
const ITEM := "biscuit"
const PRICE := Goods.ITEMS.biscuit.buy
const VALUE := "2 Silver"
const PITCH := Vector2(37.1,-966.8)
const LOOK := 1.1
const AT := Vector2(38.09,-966.3)
const SPOT := Vector2(38.73,-966.23)
const REACH := 1.5
const SIGHT := 5.6
const TORCH := 3.55
const COSINE := .32
const EYE := 1.29
const SHARE := 2.15
const WATCH := Plan.GUARD
const SHEPHERD := Plan.SHEPHERD
const HEART := Color("ad3929")
const LINEN := Color("fff5d2")
var world

func build(owner) -> void:
	world = owner
	var town = world.town
	town.stream.detail(AT,"Honesty tin",_draw)
	town.signs[TRAY] = town._text(town,"Honesty tray",point()+Vector3.UP*2.38,.0054,true)

static func point() -> Vector3:
	return Road.ground(AT)

static func in_reach(pos:Vector3) -> bool:
	return pos.distance_to(point())<=REACH and pos.x>AT.x and pos.z>PITCH.y-.6

func _draw(root:Node3D) -> void:
	root.position = Road.ground(PITCH)
	root.rotation.y = LOOK
	var k = world.town.kit
	k.box(root,Vector3(0,1.26,.98),Vector3(1.35,.085,.59),LINEN,.035)
	k.box(root,Vector3(0,1.08,1.19),Vector3(1.54,.34,.089),HEART,.035)
	k.box(root,Vector3(0,1.08,1.238),Vector3(1.46,.26,.032),LINEN)
	world.town._text(root,"2 SILVER",Vector3(0,1.08,1.26),.0041,false).modulate = HEART
	k.cyl(root,Vector3(.39,1.48,1.04),.156,.145,.328,HEART)
	k.cyl(root,Vector3(.39,1.65,1.04),.158,.158,.045,k.GOLD)
	k.box(root,Vector3(.39,1.68,1.04),Vector3(.145,.012,.038),k.DARK)
	for i in 3:
		for level in 2:
			k.cyl(root,Vector3(-.5+i*.28,1.334+.068*level,1.04),.124,.124,.068,Color("db8b37"),10)
	k.batch_town(root)

func _visible(a,at:Vector3,limit:float) -> bool:
	var origin:Vector3 = a.npc.position
	var dir := origin.direction_to(at)
	if origin.distance_to(at)>limit or Vector3.BACK.rotated(Vector3.UP,a.heading).dot(dir)<COSINE:
		return false
	var eye := Vector3.UP*EYE
	var query := PhysicsRayQueryParameters3D.create(origin+eye,at+eye,world.town.STREET,[a.npc.get_rid()])
	return a.npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func witnesses(mem:Memory,body) -> Dictionary:
	var seen := {}
	var hour:float = world.room.world_time.hour()
	var limit := TORCH if world.town.raining or hour<6. or hour>=20. else SIGHT
	for id in world.actors:
		var a = world.actors[id]
		if a.talkable() and _visible(a,body.actor.position,limit):
			seen[id] = Memory.NAME if mem.get_contact(id).named else Memory.FACE
	return seen

static func informed(report:Dictionary,id:String) -> bool:
	return not report.is_empty() and (report.seen.has(id) or id==WATCH and report.source!="")

static func settle_option(story) -> Array:
	return [RETURN,"Put back "+VALUE,story.coins>=PRICE]

static func tray_page(story,day:int) -> Dictionary:
	var mem:Memory = story.memories
	var note := "Honey biscuits for the road. Leave %s in the red tin. One per traveller each day."%VALUE
	var options := []
	if not mem.incident.is_empty() and mem.incident.paid==0.:
		note = "You took a biscuit on day %d. The tin is still short %s. You can put the money back here."%[
				mem.tray_day,VALUE]
		options.append(settle_option(story))
	elif day==mem.tray_day:
		note = "One biscuit each. There’ll be a fresh tray tomorrow."
	elif not Goods.can_add(story,ITEM):
		note = "Your Item Box is full. Come back when there’s room for a biscuit."
	else:
		options.append([BUY,"Pay %s for one biscuit"%VALUE,story.coins>=PRICE])
		options.append([TAKE,"Take one without paying"])
	return {who=TRAY,title="Honesty tray",role="Suncrest",line=note,options=options}

static func recollection(id:String,story,body,sheet:Dictionary) -> void:
	var report:Dictionary = story.memories.incident
	if not informed(report,id):
		return
	if report.paid>0.:
		if id in report.receipt:
			sheet.line = "Thanks for putting the two Silver back. That squares us up."
		return
	var direct:bool = report.seen.has(id)
	var evidence:String = report.seen[id] if direct else report.evidence
	var name_text:String = body.look.name+", " if evidence==Memory.NAME or story.memories.get_contact(id).named else ""
	if id==WATCH:
		var source:String = "I saw you at the tray." if direct else report.source.capitalize()+" told me what happened at the tray."
		sheet.line = name_text+source+" You can put back the two Silver here."
		sheet.options.push_front(settle_option(story))
		sheet.options = sheet.options.slice(0,3)
	else:
		sheet.line = name_text+"I saw you take the biscuit. There’s still time to put two Silver in the red tin."

func act(id:String,action:String,story,body) -> String:
	var mem:Memory = story.memories
	var now:float = world.room.world_time.elapsed_seconds()
	var day:int = world.room.world_time.day
	if action==RETURN:
		if id!=TRAY and (id!=WATCH or not informed(mem.incident,WATCH)):
			return ""
		if mem.incident.is_empty() or mem.incident.paid>0. or story.coins<PRICE:
			return ""
		story.coins -= PRICE
		mem.incident.paid = now
		if id==WATCH:
			mem.incident.receipt.append(id)
		# A witness at the same counter can see the return. A person in
		# another town does not suddenly know that the tin was settled.
		for witness in witnesses(mem,body):
			if informed(mem.incident,witness) and witness not in mem.incident.receipt:
				mem.incident.receipt.append(witness)
		return "Returned %s   ·   Paid in full"%VALUE
	if id!=TRAY or action not in [BUY,TAKE] or day==mem.tray_day or not Goods.can_add(story,ITEM):
		return ""
	if not mem.incident.is_empty() and mem.incident.paid==0.:
		return ""
	if action==BUY:
		if story.coins<PRICE:
			return ""
		story.coins -= PRICE
		mem.incident.clear()
	else:
		mem.incident = {when=now,seen=witnesses(mem,body),source="",evidence="",told=0.,paid=0.,receipt=[]}
	story.bag[ITEM] = story.bag.get(ITEM,0)+1
	mem.tray_day = day
	if action==BUY:
		return "Honey biscuit   ·   −"+VALUE
	return "Unpaid biscuit   ·   The tin takes "+VALUE

# Kip tells the watch only during their overlapping, face-to-face lunch.
# This is a scheduled encounter, even if the guest in question went home.
static func report_meeting(incident:Dictionary,time:float) -> bool:
	if incident.is_empty() or incident.when>time or not incident.seen.has(SHEPHERD):
		return false
	if incident.paid>0.:
		if WATCH in incident.receipt and SHEPHERD not in incident.receipt:
			incident.receipt.append(SHEPHERD)
			return true
		return false
	if informed(incident,WATCH):
		return false
	incident.source = SHEPHERD
	incident.evidence = incident.seen[SHEPHERD]
	incident.told = time
	return true

func exchange(d:Diary,time:float) -> void:
	if d.who not in [SHEPHERD,WATCH]:
		return
	var other:Diary = world.table.people[WATCH if d.who==SHEPHERD else SHEPHERD]
	if other.stage!=Diary.VISIT or other.due<=time:
		return
	if (d.at(time)+d.offset).distance_to(other.at(time)+other.offset)>SHARE:
		return
	var room = world.room
	if not world.town.party_active:
		report_meeting(room.story.memories.incident,time)
	elif not world.town.party_guest:
		var party = room.party
		for number in party.play.members:
			var story = party.play.members[number].story
			if report_meeting(story.memories.incident,time):
				party.send_market(number,"")
				party.progress.request_save()
		var progress = party.progress
		for key in progress.store.players:
			if not progress.present(key) and report_meeting(progress.store.players[key].story.memories.incident,time):
				progress.request_save()
