extends RefCounted
## Pella and Kit share a place and a sign. Visitors see the same tableau
## at the end of each walk. The host owns movement even with nobody nearby.
const Ties := preload("res://room_3d/town_ties.gd")
const Trip := preload("res://room_3d/social_walk.gd")
const CEDAR := Color("894843")
const BRASS := Color("f6b74c")
const MINT := Color("5eb082")
const DUSK := Color("b46bbb")
const CREAM := Color("ffedc2")
const GREEN := Color("164f50")
const ROSY := Color("e05f66")
# A lane can pass within half a metre just before its final turn.
# Only start the measuring scene after both walk cycles have landed.
const CONTACT := Trip.ARRIVE
const SIZE := Vector3(2.57,.67,.85)
const SPREAD := 1.09
const AHEAD := 1.56
var game
var town
var beds := {}
var journeys := {}

static func front(site: String) -> float:
	return -1. if site==Ties.QUAY else 1.

static func pin(site: String) -> Vector2:
	return Ties.SITES[site]+Vector2.DOWN*front(site)*3.03

static func spot(site: String, who: String) -> Vector3:
	var center: Vector2 = Ties.SITES[site]
	return Vector3(center.x+(-SPREAD if who=="pella" else SPREAD),0,center.y+front(site)*AHEAD)

func build(room) -> void:
	game = room
	town = room.town
	var k = game.kit
	for place: String in Ties.SITES:
		var p: Vector2 = Ties.SITES[place]
		town.reserve_plot(Rect2(p-Vector2(1.77,1.49),Vector2(3.54,2.98)))
		var box: Node3D = k.group(town,place,Vector3(p.x,0,p.y))
		if place==Ties.QUAY:
			box.rotation.y = PI
		town._block(box,SIZE)
		k.box(box,Vector3.UP*.35,Vector3(2.56,.6,.82),CEDAR,.06)
		k.box(box,Vector3.UP*.66,Vector3(2.42,.056,.71),GREEN,.03)
		for y in [.18,.56]:
			k.box(box,Vector3.UP*y,Vector3(2.62,.061,.87),BRASS,.01)
		for i in range(-4,5):
			var bud := Vector3(.268*i,.83+.092*sin(i*3.72),.186*cos(i*5.7))
			k.rod(box,bud+Vector3.DOWN*.27,bud,.019,MINT)
			k.ball(box,bud+Vector3.DOWN*.06,Vector3(.178,.085,.134),MINT,7)
			for j in 5:
				k.ball(box,bud+Vector3(sin(j*TAU/5)*.092,.011,cos(j*TAU/5)*.092),Vector3(.082,.087,.082),DUSK if i%2 else ROSY,6)
			k.ball(box,bud+Vector3.UP*.046,Vector3.ONE*.076,CREAM,7)
		k.batch(box)
		var board: Node3D = k.group(box,"Carved sign")
		for side in [-1,1]:
			k.cyl(board,Vector3(side*.858,1.136,-.176),.044,.044,.92,CEDAR)
		k.box(board,Vector3(0,1.52,-.178),Vector3(2.14,.57,.107),BRASS,.054)
		k.box(board,Vector3(0,1.52,-.15),Vector3(2.079,.5,.13),GREEN,.044)
		var label: Label3D = town._text(board,"",Vector3(0,1.52,-.074),.0055,false)
		k.batch(board)
		var rule: Node3D = k.group(box,"Measuring tape",Vector3(0,1.02,.73))
		k.box(rule,Vector3.ZERO,Vector3(2.19,.075,.021),CREAM)
		for n in range(-14,15):
			k.box(rule,Vector3(n*.075,.012,.012),Vector3(.009,.054 if n%4==0 else .032,.008),CEDAR)
		k.batch(rule)
		var meal: Node3D = k.group(box,"The lunch spot",Vector3(0,.028,AHEAD))
		k.box(meal,Vector3.ZERO,Vector3(1.23,.025,1.01),ROSY)
		for i in range(-2,3):
			k.box(meal,Vector3(i*.24,.013,0),Vector3(.03,.006,.998),CREAM)
			k.box(meal,Vector3(0,.014,i*.239),Vector3(1.22,.006,.032),CREAM)
		for side in [-1,1]:
			var place_setting := Vector3(side*.235,.022,side*.23)
			k.cyl(meal,place_setting,.198,.21,.026,CREAM)
			k.ball(meal,place_setting+Vector3.UP*.078,Vector3(.162,.087,.125),BRASS)
			var cup := Vector3(-place_setting.x,.124,place_setting.z)
			k.cyl(meal,cup,.088,.111,.19,GREEN)
			k.cyl(meal,cup+Vector3.UP*.091,.093,.093,.015,CEDAR)
		k.batch(meal)
		beds[place] = [board,label,rule,meal]
		board.hide()
		rule.hide()
		meal.hide()

func together(book: Ties) -> bool:
	if book.garden<Ties.Step.MEASURE:
		return false
	for who in Ties.PAIR:
		if town.locals[who].npc.position.distance_to(spot(book.site,who))>CONTACT:
			return false
	return true

func step(dt: float) -> void:
	var book: Ties = game.story.ties
	if book.garden<Ties.Step.MEASURE and journeys.is_empty():
		return
	var lunch := book.picnic(Ties.time(game))
	var meeting := book.garden in [Ties.Step.MEASURE,Ties.Step.PAINTED] or lunch
	for who in Ties.PAIR:
		var walker = town.locals[who]
		var chatting: bool = town.engaged(who)
		if meeting and not chatting:
			var dest := spot(book.site,who)
			if not journeys.has(who):
				var resume: Vector3 = town.homes.hand_over(who)
				if not resume.is_finite():
					continue
				game.atlas.routes.build(town)
				journeys[who] = Trip.new(walker,game.atlas.routes,dest)
				journeys[who].home = resume
			elif journeys[who].target!=dest:
				journeys[who].returning = false
				journeys[who].start(dest)
		if not journeys.has(who):
			continue
		var trip: Trip = journeys[who]
		if not meeting and not chatting:
			if not trip.returning:
				trip.returning = true
				trip.start(trip.home)
			if trip.arrived():
				journeys.erase(who)
				walker.npc.velocity = Vector3.ZERO
				continue
		var face: Vector3 = town.locals.kit.npc.position if who=="pella" else town.locals.pella.npc.position
		if chatting:
			if not town.party_active:
				face = game.actor.position
			elif not town.visitors.is_empty():
				face = town._nearest_visitor(walker.npc.position).position
		if chatting or trip.arrived() or not trip.from_clock(town,dt):
			trip.advance(dt,chatting,face,who=="kit" and not lunch and not trip.returning)

func present() -> void:
	var book: Ties = game.story.ties
	var together_now := together(book)
	var picnic := together_now and book.picnic(Ties.time(game))
	town.locals.kit.model.painting_tools(not picnic)
	for place in beds:
		var parts: Array = beds[place]
		var here: bool = place==book.site
		parts[0].visible = here and book.garden>=Ties.Step.PAINTED
		if parts[1].text!=book.sign:
			parts[1].text = book.sign
		parts[2].visible = here and together_now and book.garden==Ties.Step.MEASURE
		parts[3].visible = here and picnic
