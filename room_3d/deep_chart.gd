extends Control
## One survey at two scales. Camera direction uses the same convention as
## the outdoor minimap. Only real positions on this landing have a pip.
const Floor := preload("res://room_3d/deep_floor.gd")
const Map := Floor.Map
const UnitType := Floor.Unit
const SERIF := preload("res://data/theme/shop_serif.tres")
const INK := Color("171329f5")
const SHADOW := Color("120e20")
const MUTED := Color("b3adc8")
const MINT := Color("88f5d9")
const IVORY := Color("fff1ce")
const GOLD := Color("ffd37d")
const BRASS := Color("bd8050")
const ALERT := Color("ff907c")
const WATER := Color("25213c")
const MAP_FLOOR := Color("514a68")
const HERO := Color("fff9e8")
const PARTY := [Color("ffcb72"),Color("92b9ff"),Color("ff98ce"),Color("a8f2ad")]
const MINI := Vector2(200,200)
const CENTRE := Vector2(411,364)
const MAG := 7.45
const SMALL := 2.15
const CLOSE := Rect2(1002,609,192,50)
const LINE := 2.
const LEAD := 28.
var game
var wide := false
var at := MINI*.5
var ratio := SMALL
var font:Font
var frame:StyleBoxFlat
var layer_key := -1
var runs := []
var level:Floor
var tint := MINT

func build(owner_room,large:=false) -> void:
	game = owner_room
	wide = large
	font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame = StyleBoxFlat.new()
	frame.bg_color = INK
	frame.border_color = BRASS
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(20)
	if wide:
		size = Vector2(1280,720)
		at = CENTRE
		ratio = MAG
	else:
		set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		offset_left = 19.
		offset_top = -19.-MINI.y
		offset_right = 19.+MINI.x
		offset_bottom = -19.
	hide()

func _word(s:String,p:Vector2,w:float,px:int,ink:Color,serif:=false,mid:=false) -> void:
	draw_string(SERIF if serif else font,p,s,HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_LEFT,w,px,ink)

func _where(point:Vector2) -> Vector2:
	return at+point*ratio

func _diamond(p:Vector2,r:float,c:Color) -> void:
	var points := PackedVector2Array([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r])
	draw_colored_polygon(points,c)

func _bell(p:Vector2,i:int,lit:bool) -> void:
	var r := 12. if wide else 5.5
	var color := MINT if lit else GOLD
	draw_circle(p,r+1.5,SHADOW)
	_diamond(p,r+1.,color)
	if wide:
		_word("W" if not i else "E",p+Vector2(-10,5),20,13,SHADOW,false,true)
	elif lit:
		draw_circle(p,2.,SHADOW)

func _square(cell:Rect2i,color:Color) -> void:
	var r := Rect2(_where(Vector2(cell.position)*Map.TILE),Vector2(cell.size)*Map.TILE*ratio)
	draw_rect(r,color)

func _pawn(body,slot:int,us:bool) -> void:
	if not body.outside or Map.at(body.actor.position)!=layer_key:
		return
	var point := _where(level.map.from_here(body.actor.position))
	var hue:Color = HERO if us else PARTY[slot]
	var r := (10. if wide else 6.)*(1. if us else .75)
	draw_circle(point,r+1.,SHADOW)
	if us:
		var arrow := Vector2.UP.rotated(-game.orbit.yaw)
		var tip := point+arrow*r*1.4
		var a := point-arrow*r*.86+arrow.orthogonal()*r*.85
		var b := a-arrow.orthogonal()*r*1.7
		draw_colored_polygon(PackedVector2Array([tip,a,point-arrow*r*.4,b]),hue)
		draw_polyline(PackedVector2Array([tip,a,point-arrow*r*.4,b,tip]),SHADOW,1.,true)
	else:
		draw_circle(point,r-.6,hue)
	if wide:
		_word("You" if us else "P"+str(slot+1),point+Vector2(-21,-15),42,14,hue,false,true)

func _legend() -> void:
	var m := level.map
	var book = game.depths.book
	var lit:int = book.lit(layer_key)
	var live:bool = book.at_front(layer_key)
	var x := 794.
	var margin := Vector2(x,90)
	draw_line(Vector2(x-42,88),Vector2(x-42,639),BRASS,1.3,true)
	_word("THE  UNDERWAYS     /     FLOOR  %02d"%m.level,margin,418,15,GOLD)
	_word(Map.TITLES[m.site],Vector2(x,141),420,35,IVORY,true)
	_word(Map.Sites.TITLES[m.site]+"   ·   "+Map.BRANCH[m.site],Vector2(x,174),426,18,MUTED)
	for i in Map.FOES:
		var y := 240.+i*77.
		var guard := i==Map.GUARD
		var hit:int = book.health(layer_key)[i]
		var done:bool = not live if guard else bool(lit & (1<<i))
		var text:String = level.name_of(i) if guard else Map.WINGS[i]+" bell"
		var shade := MINT if done else GOLD
		var action := "Rung" if done else "Ring the bell"
		if hit:
			action = level.name_of(i)+"   ·   %d HP"%hit
		if guard:
			action = ("Defeated" if done else "Vault sealed" if lit!=Map.SEALS else "Vault open   ·   %d HP"%hit)
			_diamond(Vector2(x+13,y-2),13,shade)
		else:
			_bell(Vector2(x+13,y-2),i,done)
		_word(text,Vector2(x+45,y+4),347,21,IVORY,true)
		_word(action,Vector2(x+45,y+29),347,17,shade)
	draw_line(Vector2(x,449),Vector2(1194,449),BRASS,1.)
	var tip := "Ring both bells, then head north."
	var more := "Leave by the south lift at any time."
	if not live:
		tip = "West chest   ·   East lift to daylight"
		more = "Descend at the north arch." if m.level<Map.MAX_DEPTH else "You’ve reached the last landing."
	elif lit==Map.SEALS:
		tip = "The guardian waits in the north vault."
		more = "Stay in the vault to earn your share."
	_word(tip,Vector2(x,496),430,19,IVORY)
	_word(more,Vector2(x,526),430,17,MUTED)
	var keeper:int = game.depths.challenge(layer_key)
	if keeper>=0:
		_word("Optional   ·   "+game.depths.Keepers.NAMES[keeper]+" at the centre star",Vector2(x,561),426,17,GOLD)
	else:
		_word("Lift to floor %d by the south wall."%(m.level-1) if m.level>1 else "A white arrow shows your view.",Vector2(x,561),426,16,MUTED)
	draw_rect(CLOSE,Color("3a314e"))
	draw_rect(CLOSE,BRASS,false,1.5)
	_word("B    Close map" if game.hints.using_pad else "M    Close map",CLOSE.position+Vector2(0,32),CLOSE.size.x,17,GOLD,false,true)

func forget() -> void:
	level = null
	layer_key = -1
	runs.clear()
	hide()

func _draw() -> void:
	var key:int = game.depths.local()
	var current:Floor = game.depths.active.get(key)
	if not current:
		return
	if key!=layer_key or current!=level:
		level = current
		runs = level.map.walls()
		layer_key = key
		tint = Map.PAINT[level.map.site]
	var m := level.map
	var lit:int = game.depths.book.lit(key)
	if wide:
		draw_rect(Rect2(-size,3.*size),Color("0e0b1dbd"))
		draw_style_box(frame,Rect2(40,30,1200,660))
		_legend()
		for i in range(-4,5):
			var v := Vector2(i*MAG*8.,268)
			draw_line(at+v,at+Vector2(v.x,-v.y),Color("2d2744"),1)
			draw_line(at+Vector2(v.y,v.x),at+Vector2(-v.y,v.x),Color("2d2744"),1)
		_word("N",at+Vector2(-15,-282),30,16,GOLD,false,true)
		_word("LIFT   ·   "+Map.Sites.TITLES[m.site].to_upper(),at+Vector2(-158,295),316,14,GOLD,false,true)
	else:
		draw_style_box(frame,Rect2(Vector2.ZERO,MINI))
		_word("N",Vector2(86,20),28,13,GOLD,false,true)
		_word("F%d"%m.level,Vector2(13,22),60,15,IVORY,true)
	_square(Map.START,MAP_FLOOR)
	_square(Map.HUB,MAP_FLOOR)
	for passage in m.links:
		_square(passage,MAP_FLOOR)
	for i in Map.FOES:
		var complete:bool = not game.depths.book.at_front(key) if i==Map.GUARD else bool(lit & (1<<i))
		_square(m.rooms[i],MAP_FLOOR.lerp(tint,.28) if complete else Color("382c47") if i==Map.GUARD and lit!=Map.SEALS else MAP_FLOOR)
	for run in runs:
		var side:Vector2 = run[1].orthogonal()*run[2]*.5
		draw_line(_where(run[0]-side),_where(run[0]+side),Color("b1a1ab"),2. if wide else 1.,true)
	var gate := _where(Vector2(0,Map.DOOR_Z))
	draw_line(gate-Vector2.RIGHT*6.*ratio,gate+Vector2.RIGHT*6.*ratio,MINT if lit==Map.SEALS else ALERT,4. if wide else 2.)
	for i in Map.GUARD:
		_bell(_where(m.bells[i]),i,bool(lit&(1<<i)))
	for u:UnitType in level.enemies:
		if u.hp:
			var spot := _where(u.point)
			var r := (9. if wide else 4.5) if Map.index(u.id)==Map.GUARD else (6. if wide else 3.2)
			draw_circle(spot,r+1.,SHADOW)
			draw_circle(spot,r,ALERT)
	var exits := [Map.HOME]
	if m.level>1:
		exits.append(game.depths.UP)
	if not game.depths.book.at_front(key):
		exits.append(Map.HOIST)
		if game.depths.challenge(key)>=0:
			var star := _where(Map.ALTAR)
			_diamond(star,12. if wide else 7.,GOLD)
			_diamond(star,6. if wide else 3.,Map.PAINT[m.site])
		if m.level<Map.MAX_DEPTH:
			exits.append(Map.DOWN)
		_diamond(_where(Map.CACHE),10. if wide else 5.,GOLD)
	for p:Vector2 in exits:
		var origin := _where(p)
		var direction := 1 if p==Map.DOWN else -1
		var v := Vector2.DOWN*direction*(6. if wide else 3.4)
		draw_polyline(PackedVector2Array([origin-v+v.orthogonal(),origin+v,origin-v-v.orthogonal()]),MINT,3. if wide else 2.,true)
	var company := level.company
	if company.crew>=0:
		var badge := _where(company.positions[0])
		var team:Color = company.Book.COATS[company.crew]
		_diamond(badge,10. if wide else 5.,IVORY)
		_diamond(badge,7. if wide else 3.,team)
		if wide:
			_word(company.Book.CREWS[company.crew]+"   ·   "+company.name_of(0),Vector2(794,600),425,16,team.lightened(.7))
	if game.training._online():
		for slot:int in game.party.play.members:
			var b = game.party.play.members[slot].body
			if b!=game:
				_pawn(b,slot,false)
	_pawn(game,0,true)
