extends "res://tools/starfall/trials/bay/inputs.gd"
## All three opponents, all three rides, all six ranged variants. The only
## training shortcuts speed up the countdown and re-centre between rounds.
const Book = preload("res://room_3d/armoury/catalogue.gd")
const M = Book.Move
const FAMILY = [LEFT,UP,RIGHT]
const SPELLS = [A,X,Y]
var hit_cases:={}
var seen:={}
var rounds=0
var h
var f

func chord(btn,hold:=1):
	button(LB)
	tick()
	button(btn)
	tick(hold)
	button(btn,false)
	tick()
	button(LB,false)
	tick()

func equip_at(family,index):
	tap(FAMILY[family])
	tick(35)
	for n in 4:
		if f.variant==index:break
		chord(RIGHT)
		tick(35)
	check(f.gear==family and f.variant==index and f.rig.variant==index,"Selection %d / %d"%[family,index])

func pier():
	clean()
	g.gallery()
	g.wh.start()
	tick()
	for family in 3:
		for index in range(1,4):
			equip_at(family,index)
			check(f.rig.weapon.visible and f.rig.weapon.is_visible_in_tree(),"Visible on pier")
			check(not g.wh.aboard and g.wh.walker==-1,"Armoury input leaves whistle alone")
			var series=f.arts.sequence
			chord(A)
			check(not f.arts.busy and f.arts.sequence==series and not g.wh.aboard,"No casting or boarding on pier")
	g.gallery()
	bay(1)
	equip_at(1,1)
	var assist=g.assist
	button(LB)
	tick(20)
	check(g.arms.legend.visible and g.arms.legend.opened>.14,"Reading moves")
	button(LB,false)
	tick()
	check(g.assist==assist,"Reading the list does not change assist")
	tap(LB)
	check(g.assist!=assist,"LB alone still toggles aim assist")
	var id=h.id
	chord(A,9)
	check(h.id==id and h.motion.state==h.Swim.State.SWIM,"No false jump or call")
	tick(64)
	button(RB)
	tick()
	tap(UP)
	button(RB,false)
	tick(104)
	check(h.id==2 and f.variant==1,"Rider transfer keeps weapon")
	tap(START)
	check(g.mode==g.Mode.PAUSED and not g.arms.legend.visible,"No overlay on pause")
	tap(B)
	tick(12)

func run_match(ride,foe,family,choice):
	clean()
	g.gallery()
	g.select_page(ride)
	g.select_monster(foe)
	g.begin(false,true)
	g.countdown=.01
	tick()
	equip_at(family,choice)
	var index=Book.weapon(family,choice)
	check(g.hero.id==ride and g.boss.id==foe and g.mode==g.Mode.BATTLE,"Real encounter")
	check(f.arts.cells==0 and not f.arts.busy,"Fresh fight clears shield and pending damage")
	var assist=g.assist
	for slot in 3:
		var art=index*3+slot
		var name=Book.TITLES[art]
		# Split discharges an old wire if present. Also exercise its
		# direct-fire mode when the creature has evaded both pins.
		if art==M.SPLIT and ride==2:
			tick(300)
		var seq=f.arts.sequence
		var tonic=h.tonic
		var start=h.special_delay
		var before=h.landed_hits
		var basic=h.last_fire
		var total=g.boss.hp
		chord(SPELLS[slot],4)
		check(f.arts.action==art and f.arts.sequence==seq+1,name+" accepted once")
		check(h.tonic==tonic and h.special_delay<=start and not h.rising_leap,name+" never consumes a mount skill or tonic")
		check(g.assist==assist and h.id==ride and h.motion.state!=h.Swim.State.LEAP,name+" no jump or change of mount")
		seen[art]=true
		tick(60)
		if h.landed_hits>before and g.boss.hp<total:hit_cases[art]=true
		check(h.last_fire==basic and f.shot.is_empty() and not f.arts.busy,name+" no ordinary projectile")
		check(f.arts.cooldown[art]>0.,name+" cooling")
		chord(SPELLS[slot])
		check(f.arts.sequence==seq+1,name+" no double cast")
		check(h.position.is_finite() and R.flat(h.position).length()<=R.RADIUS+.01,name+" within arena")
		if art==M.HOME:check(f.arts.mark<0,"Home burns the marker")
	rounds+=1
	tick(6)

func protections():
	bay(0)
	equip_at(2,1)
	chord(A)
	check(not h.hit(34.,Vector3.ZERO,false,"wake") and f.arts.cells==2,"Pearlsong catches wake")
	tick(60)
	h.hit(25.,Vector3.ZERO,true,"bite1")
	var low=h.hp
	chord(X)
	tick(54)
	check(h.hp>low and f.arts.cells==0,"Pearl stitch spends landed charge")
	chord(Y)
	tick(33)
	check(not h.hit(19.,Vector3.ZERO,false,"crest0"),"Ebb passage stops crest")
	check(h.hit(19.,Vector3.ZERO,true,"bite1"),"Bites penetrate passage")
	tick(60)
	equip_at(2,2)
	chord(X)
	tick(65)
	check(f.arts.cells==1,"Bee returns nectar")
	chord(Y)
	tick(17)
	check(not h.hit(11.,Vector3.ZERO,false,"wake") and f.arts.cells==0,"Cell spent on incoming hit")
	tick(58)
	equip_at(2,3)
	chord(A)
	tick(44)
	var anchored=h.position
	walk(Vector2.RIGHT)
	tick(37)
	walk(Vector2.ZERO)
	tick(28)
	var gap=h.position.distance_to(anchored)
	chord(X)
	tick(52)
	check(gap>1. and h.position.distance_to(anchored)<.3,"Return to charted position")
	tick(23)
	equip_at(1,2)
	tap(A)
	tick(15)
	check(h.motion.state==h.Swim.State.LEAP,"Unmodified jump works")
	var jumps=h.motion.can_double
	chord(A)
	check(f.arts.spent>=1 and h.motion.can_double==jumps,"Aerial Crosswind does not grant or spend a jump")
	tick(61)
	bay(2)
	equip_at(1,3)
	check(not g.has_target() and g.arms.enemies(f).is_empty(),"Shoals never become targets")
	var fish=g.fish.active.size()
	chord(A)
	tick(50)
	chord(X)
	tick(50)
	chord(Y)
	tick(61)
	check(h.landed_hits==0 and g.fish.active.size()==fish,"Ordinary fish left alone")

func run():
	boot()
	await process_frame
	h=g.hero
	f=h.fighter
	pier()
	for ride in 3:
		for foe in 3:
			for family in range(1,3):
				for choice in range(1,4):
					run_match(ride,foe,family,choice)
		await process_frame
	protections()
	check(seen.size()==18 and rounds==54,"Six variants on every rider against every monster")
	for art in [M.TRELLIS,M.BLOOM,M.GARDEN,M.CROSSWIND,M.SKIP,M.HORIZON,M.PINS,M.RETURN,M.SPLIT,M.HONEY,M.CONJUNCTION]:
		check(hit_cases.has(art),Book.TITLES[art]+" damages at least one valid moving monster")
	print("ARMOURY ",rounds," mounted rounds, ",seen.size()," techniques, damaging contacts ",hit_cases.keys())
	done()
