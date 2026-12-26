extends Node
const Book := preload("res://room_3d/deep_log.gd")
const Share := preload("res://room_3d/deep_share.gd")
const Map := Book.Map
const Goods := Book.Goods
const SEED := 12
var errors := 0

func check(ok:bool,detail:String) -> void:
	if not ok:
		print("FAIL ",detail)
		errors += 1
	else:
		print("PASS ",detail)

func _copy(book:Book) -> Book:
	var d:Dictionary = JSON.parse_string(JSON.stringify(book.snapshot()))
	var b := Book.new()
	if not Book.valid(d):
		print("FAIL invalid snapshot ",d)
		errors += 1
		return b
	b.restore(d,book.world_seed)
	return b

func _seals() -> void:
	var book := Book.new()
	var h := []
	for i in Map.COUNT:
		h.append({toll=0})
	check(not book.open(0,2,0.) and not book.open(1,2,0.) and not book.accessible(0),"toll never pooled")
	check(book.open(0,3,12.) and not book.open(0,4,13.) and book.at_front(0),"a single opening per site")
	check(not Book.valid(book.snapshot(),h),"an opening requires the recorded toll")
	h[0].toll = 3
	check(Book.valid(book.snapshot(),h),"opened at the verge")
	check(not book.hit(0,2,1000) and not book.ring(0,0) and not book.hit(1,0,30),"no cross shaft hits or attacks through a gate")
	book.hit(0,0,13)
	book.hit(0,1,100)
	check(book.ring(0,1) and not book.ring(0,1) and not book.hit(0,2,100),"right wing first and no repeat")
	var old := book.snapshot()
	book = _copy(book)
	check(book.health(0)==[43,0,120] and book.lit(0)==2,"wounded west and lit east survive")
	book.hit(0,0,100)
	book.ring(0,0)
	check(book.hit(0,2,120) and not book.hit(0,2,120) and not book.at_front(0) and book.at_front(Map.COUNT),"one descent per kill")
	check(old.shafts[0].hp[0]==43 and book.lit(0)==Map.SEALS and not book.lit(Map.COUNT),"no shared mutable health or lit seals across floors")
	var final := Map.id(0,Map.MAX_DEPTH)
	book._new_level(0,Map.MAX_DEPTH)
	for i in Map.FOES:
		book.hit(final,i,999)
		book.ring(final,i)
	check(book.accessible(final) and not book.at_front(final) and not book.accessible(final+Map.COUNT) and Book.valid(book.snapshot()),"closed final floor never wraps addresses")
	check(JSON.stringify(book.snapshot()).length()<1024,"constant space for cleared galleries")
	for value in [-1,INF,3.5,{},null,"0"]:
		var bad := old.duplicate(true)
		bad.shafts[0].hp[1] = value
		check(not Book.valid(bad),"reject malformed heart "+str(value))
	old.shafts[0].hp[1] = 1
	check(not Book.valid(old),"cannot place a living foe behind a lit seal")

func _crews() -> void:
	var b := Book.new()
	b.world_seed = SEED
	b.open(0,3,0.)
	b.step(Book.FIRST_TRIP,{})
	var job := b.outfit.duplicate()
	check(job.crew==0 and job.site==0 and job.floor==1 and b.due==job.start+Book.SETTLE,"sent a real crew to an open room")
	var c := _copy(b)
	c.step(c.due,{0:true})
	c.step(c.due,{})
	check(c.last.result==Book.HELP and c.sales==0 and c.health(0)==Map.hp_set(0,1),"witnessed combat belongs to players")
	c = _copy(b)
	c.hit(0,job.post,999)
	c.step(c.due,{})
	c.step(c.due,{})
	check(c.last.result==Book.BEACON and c.lit(0)>0 and not c.sales,"no imaginary cargo from a fallen sentry")
	c = _copy(b)
	c.step(c.due,{1:true})
	check(c.outfit.result==Book.CLEAR and c.health(0)[job.post]==0 and not c.sales,"others can finish an unattended room, sale waits")
	c = _copy(c)
	c.step(c.due,{})
	var sale:int = c.bank[0]
	c.step(c.due-1.,{})
	check(sale==Goods.ITEMS[Book.CARGO[0]].sell and c.sales==1 and c.bank[0]==sale and c.meal(Map.BRANCH[0],1) and not c.meal(Map.BRANCH[0],2),"one paid sale and supper in the right city")
	var seed_book := _copy(c)
	var end := Book.DAY*32
	while c.due>0. and c.due<=end:
		c.step(c.due,{})
		c = _copy(c)
	for k in 90:
		seed_book.step(end,{})
	check(seed_book.snapshot()==c.snapshot() and c.failures>0 and c.shafts[0].floor>2 and c.bank.min()>0,"one month sleeping and hundreds of serialised events converge")
	check(c.sales+c.failures==c.runs,"every unattended contest has a single outcome")
	for who in Book.CREWS.size():
		check(Book.FEES[who]==Goods.ITEMS[Book.CARGO[who]].sell,"crew price "+Book.CREWS[who])
	var bad := c.snapshot()
	bad.bank[0] += 1
	check(not Book.valid(bad),"reject mismatched sale ledger")

func _shares() -> void:
	var account := Share.new()
	var story := {bag={},box_slots=Goods.BASE_SPACE}
	var m := Map.new(1,0)
	for i in 2:
		account.earn(m)
	for item in Goods.ITEMS:
		if story.bag.size()<Goods.BASE_SPACE:
			story.bag[item] = 1
	account.collect(story)
	check(account.held[m.reward]==2,"a full box never consumes a claim")
	story.bag = {m.reward:Goods.STACK_LIMIT-1}
	account.collect(story)
	var stash:Dictionary = JSON.parse_string(JSON.stringify(account.snapshot()))
	account.restore(stash)
	check(account.held[m.reward]==1 and story.bag[m.reward]==Goods.STACK_LIMIT and Share.valid(stash),"split a stack and preserve the receipt")
	story.bag.clear()
	account.collect(story)
	account.collect(story)
	check(account.held.is_empty() and story.bag[m.reward]==1,"no duplicate claims after a restart")
	stash.held[m.reward] = 4
	check(not Share.valid(stash),"no extra claims")
	stash.held = {apple=1}
	check(not Share.valid(stash),"no forged item IDs")

func _ready() -> void:
	_seals()
	_crews()
	_shares()
	print("DESCENT failures: ",errors)
	get_tree().quit(int(errors>0))
