extends "res://room_3d/branch_check.gd"
const B := G.Butcher
const Goods := B.Goods
const Wildlife := preload("res://room_3d/wild_habitats.gd")
const Sites := Wildlife.Sites
const GL := Sites.GLADE
const X := JOY_BUTTON_X
const DOWN := JOY_BUTTON_DPAD_DOWN
const LEFT := JOY_BUTTON_DPAD_LEFT
const RIGHT := JOY_BUTTON_DPAD_RIGHT

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(FOCUS_TICKS)
	room._travel(true,false)
	room.story.order.member = true
	_numbers()
	await _field()
	await _butcher()
	await _grid()
	await finish_audio_check()
	print("COUNTER failures: ",errors)
	get_tree().quit(int(errors>0))

func _numbers() -> void:
	var s := Story.new()
	var b:G = s.order.book
	var desk:B = b.counter
	var day:int = room.world_time.day
	s.bag = {"bellhorn":2}
	verify(not desk.quote(s,B.SALE+B.WHOLE,day).action,"registration needed")
	s.order.member = true
	for mask in B.SELECTION:
		s.bag = {"bellhorn":2}
		s.coins = 100
		var q := desk.quote(s,B.CUT+str(mask),day)
		verify(q.action and not q.hold and q.bag.bellhorn==1,"one animal per quote "+str(mask))
		var value:int = q.net+q.fee
		for id in B.PARTS:
			value += q.bag.get(id,0)*B.price(id)
			verify(q.keep.get(id,0)+q.sold.get(id,0)==B.PIECES[id],"nothing vanishes or doubles")
		verify(value==B.FEE+B.BUY_WHOLE,"sales equal retained value plus gross")
		verify(not b.act(room,s,R.SUN,q.action+"0") and s.bag.bellhorn==2,"a modified quote is inert")
		s.coins += 1
		verify(not b.act(room,s,R.SUN,q.action),"new money requires a new quote")
		s.coins -= 1
		verify(b.act(room,s,R.SUN,q.action)!="" and s.bag==q.bag and s.coins==100+q.net,"integer exchange as printed")
		b.next()
		verify(not b.act(room,s,R.SUN,q.action) and s.bag.bellhorn==1,"no repeat")
	s.coins = 0
	verify(not desk.quote(s,B.CUT+"7",day).action and desk.quote(s,B.CUT+"1",day).action,"sales can cover the fee")
	s.coins = Goods.MAX_COIN
	verify(not desk.quote(s,B.SALE+B.WHOLE,day).action,"full purse cannot lose a find")
	s.bag = {"bellhorn":1,"game_meat":98,"horn":99,"hide":98}
	s.coins = 100
	var cut := desk.quote(s,B.CUT+"7",day)
	verify(cut.hold=={"game_meat":1,"horn":1} and cut.bag.game_meat==99 and cut.bag.hide==99,"split a full stack safely")
	s.bag.game_meat -= 1
	verify(not b.act(room,s,R.SUN,cut.action) and desk.held.is_empty() and s.bag.bellhorn==1,"old capacity cannot commit")
	for id in B.WANTED:
		s.bag = {id:2}
		var sale := desk.quote(s,B.SALE+id,day)
		verify(not sale.problem and sale.net==B.price(id) and sale.bag.get(id)==1,"buy exactly one "+id)
	for bad in [{held={"game_meat":3},issued=1,office=R.SUN},{held={"horn":1},issued=0,office=R.SUN},
			{held={"coin":1},issued=1,office=R.SUN},{held="hide",issued=1,office=""},{held={},issued=0,office="town"}]:
		verify(not B.valid(bad,true),"reject bogus receipt")

func _field() -> void:
	await _at(Sites.ENTRY[GL])
	var wild:Wildlife = room.training.field.wildlife
	var group := wild.groups[GL]
	verify(group.awake,"field is independent of Guild jobs")
	var unit := group.members[0]
	unit.drop = unit.point+Vector2(0,.1)
	verify(unit.hit(999,wild.now,wild.now+200.) and not unit.hit(999,wild.now,wild.now+200.),"one fallen Bellhorn")
	var proof := wild.snapshot()
	verify(Wildlife.Pack.valid(proof) and proof[GL].members[0].haul,"whole animal saves before collection")
	var wrong := proof.duplicate(true)
	wrong[GL].members[1].haul = true
	verify(not Wildlife.Pack.valid(wrong),"no parcel on a grazing animal")
	var fresh := Wildlife.Pack.new(GL,1,0)
	var sync := Wildlife.Sync.new()
	sync.receive([fresh],sync.pack(group))
	verify(fresh.members[0].haul and fresh.members[0].drop.is_finite(),"client sees the flower AND sealed find")
	room.actor.position = Wildlife.Terrain.ground(unit.point+Vector2.RIGHT)
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0
	room.orbit.pitch = deg_to_rad(27.)
	room.orbit._frame(1.)
	await frames(48)
	await _picture("drop")
	room.story.bag[B.WHOLE] = Goods.STACK_LIMIT
	await _pad(X)
	verify(unit.haul and room.story.bag.bellhorn==Goods.STACK_LIMIT,"full box leaves sealed find")
	room.story.bag.clear()
	await _pad(X)
	verify(not unit.haul and room.story.bag.get("bellhorn")==1 and unit.drop.is_finite(),"pick up whole, leave shed flower")
	await _pad(X)
	await _pad(X)
	verify(not unit.drop.is_finite() and room.story.bag.get("bellhorn")==1 and room.story.bag.get("moonbell")==1,"no duplication")
	await _at(Posts.STEP)

func _open() -> void:
	await _pad(PAD_A)
	await _pad(DIRECTORY)
	await _pad(SHOULDER)
	await _pad(SHOULDER)
	verify(room.hud.papers.desk.tab==2,"monster counter by controller")

func _butcher() -> void:
	var s = room.story
	var d = room.hud.papers.desk
	var b:G = s.order.book
	var amount:int = s.coins
	s.bag[B.WHOLE] = 2
	await _open()
	await _picture("sell")
	await _pad(PAD_A)
	verify(s.coins==amount and d.pending and s.bag.bellhorn==2,"first A is only a review")
	await _pad(PAD_B)
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.coins==amount+B.BUY_WHOLE and s.bag.get("bellhorn")==1,"sell one directly")
	for id in Goods.ITEMS:
		if s.bag.size()>=s.box_slots:
			break
		if id!=B.WHOLE and id not in B.PARTS:
			s.bag[id] = 1
	await _open()
	await _pad(DOWN)
	await _picture("cuts")
	await _pad(PAD_A)
	await _pad(LEFT)
	verify(not d.pending and d.offer().action.contains(B.CUT+"7"),"changing cut cancels old confirmation")
	var quoted:String = d.offer().action
	await _pad(PAD_A)
	await _picture("hold")
	await _pad(PAD_A)
	verify(not s.bag.has(B.WHOLE) and s.bag.get("game_meat")==2 and s.bag.size()==s.box_slots,"consume before fitting meat")
	verify(b.counter.held=={"horn":1,"hide":1} and b.counter.office==R.SUN and s.coins==amount+B.BUY_WHOLE-B.FEE,"leave two and pay once")
	verify(not b.act(room,s,R.SUN,quoted),"receipt cannot repeat")
	var on_disk := Story.new()
	on_disk.restore(temp_path)
	verify(not on_disk.recovered and on_disk.order.book.snapshot()==b.snapshot(),"personal claim survives file round trip")
	s.bag[B.WHOLE] = 1
	s.bag.erase("apple")
	verify(not b.counter.quote(s,B.CUT+"1",room.world_time.day).action,"no second order overwrites a claim")
	s.bag.erase("bellhorn")
	await _walk_to_branch("Cinderstep")
	await _pad(SHOULDER)
	await _pad(SHOULDER)
	verify(d.offer().key=="receipt","receipt appears first in another office")
	var claim:String = d.offer().action
	await _picture("receipt")
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.bag.get("hide")==1 and b.counter.held=={"horn":1},"partial collection takes a single slot")
	verify(not b.act(room,s,"Cinderstep",claim) and b.counter.held.has("horn"),"stale collection cannot change parcel")
	s.bag.erase("hide")
	await _pad(PAD_A)
	await _pad(SHOULDER)
	await _pad(SHOULDER)
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.bag.get("horn")==1 and not b.counter.held and b.counter.issued==0 and b.counter.office=="","receipt closes at zero")
	verify(s.coins==amount+B.BUY_WHOLE-B.FEE,"collection never charges a second fee")
	s.satiety = 200
	verify(s.Meals.snack(s,"game_meat")!="" and s.satiety>200,"the kitchen cures meat for the road")

func _grid() -> void:
	var s = room.story
	s.box_slots = Goods.MAX_SPACE
	for id in Goods.ITEMS:
		s.bag[id] = 2
	await _pad(DIRECTORY)
	await _picture("boxed")
	var bag = room.bag
	verify(bag._cards.size()==Goods.ITEMS.size(),"every item is accessible in a full box")
	for k in bag._cards:
		var ctl:Button = bag._cards[k]
		verify(ctl.position.y+ctl.size.y<=575 and ctl.position.x+ctl.size.x<=760,"no overlap for "+k)
	await _pad(PAD_B)
