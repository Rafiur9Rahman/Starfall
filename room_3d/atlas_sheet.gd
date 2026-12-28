extends Control
## Background and legend stay crisp at UI scale. Only the chart scales.
const Ink := preload("res://room_3d/atlas_ink.gd")
const COLOURS := preload("res://room_3d/party_menu.gd").COLOURS
const SERIF := preload("res://data/theme/shop_serif.tres")
const VIOLET := Color("201b32")
const AUBERGINE := Color("30253e")
const PAPER := Color("fff0cf")
const GOLD := Color("f6c56e")
const COPPER := Color("ab7550")
const SEA := Color("194247")
const AQUA := Color("84ecdb")
const TEAL := Color("277469")
const DIM := Color("c6b7bf")
const PIN := Color("aa3f2c")
const Stops := preload("res://room_3d/wayside.gd")
const Sites := preload("res://room_3d/wild_sites.gd")
const OCHRE := Color("e88449")
const BLOCK_GAP := 17.0
const LIST_TEXT := 202
const LIST_FONT := 19
const LIST_MIN := 15
const PIN_TEXT := 280
const PIN_FONT := 18
# Rectangles and gaps here are in chart pixels at the 1280 × 720 desk.
const SIGN_HEIGHT := 34.
const SIGN_INSET := 27.
const FLAG_HEIGHT := 31.
const FLAG_WIDTH := 23.
const FLAG_POLE := 2.
const SELECTED_RADIUS := 10.
const SELECTED_RIM := 11.5
const SIGN_OFFSET := 46.
const SIGN_EDGE := 3.
const SIGN_ABOVE := 72.
const DISTRICT_HEIGHT := 26.
const LABEL_GAP := 3.
const BADGE_RADIUS := 13.
const CURSOR_RADIUS := 24.
const LOC_RADIUS := 14.
const DISTRICTS := {
	"Windmill Farm":Vector2(-98,-68), "Observatory":Vector2(-11,-74),
	"Artisan Row":Vector2(91,-36), "Willowbank":Vector2(-98,47),
	"Festival Green":Vector2(-9,100), "Starfall Harbour":Vector2(70,108),
	"Lantern Market":Vector2(-37,-35),
	# The district names sit south of the doors and their destination stars.
	"Larkspur Gardens":Vector2(-54,168),"South Quay":Vector2(60,168),
	"Suncrest":Vector2(5,-982), "Sheep Gate":Vector2(8,-159),
	"Quiet Bank":Vector2(-15,-287), "Cart Lane":Vector2(87,-279),
	"Watering Trough":Vector2(91,-328)
}
# At regional scale use the paper either side of the narrow road. Leader
# lines let the labels stay legible without hiding pins or the other lane.
const MILESTONES := [
	["Suncrest Oven",1,"1,080 m"], ["Watering Trough",-1,"250 m",-79],
	["Quiet Bank",-1,"",-54], ["Ember Camp",1,"Danger · East",-29],
	["Parked Cart",1,"Cart Lane",5], ["Bellhorn Glade",-1,"Danger · West",-4],
	["Road Fork",-1,"155 m",-34], ["Sheep Gate",1,"70 m",8], ["North Bridge",-1,"0 m",3],
	["Three Ways",-1,"972 m",44], ["Beacon Rise",1,"800 m"], ["Bluebell Hollow",1,"593 m"],
	["Pine Rest",-1,"427 m",-57]]
const KEY_SIZE := Vector2(278,28)
const KEY_MARGIN := 42.
# Keep city captions on the unused parchment margin. The anchors below
# use desk pixels. The leaders follow the road survey, even on a controller.
const CITIES := {
	"Sleeping Stag":["Starfall",Vector2(295,459),"Capital"],
	"Suncrest Oven":["Suncrest",Vector2(408,119),"Grain fields"],
	"Mossbell":["Mossbell",Vector2(98,361),"Forest town"],
	"Cinderstep":["Cinderstep",Vector2(98,155),"Foundries"],
	"Cairnwatch":["Cairnwatch",Vector2(647,37),"High pass"],
	"Crownmere":["Crownmere",Vector2(726,163),"Old ruins"],
	"Tideglass":["Tideglass",Vector2(726,356),"Seaport"],
	"Driftlight":["Driftlight",Vector2(660,485),"Island"]
}
const CITY_SIZE := Vector2(149,51)
const WINDS := 16
const ROSE := Vector2(48,61)
const ROSE_RADIUS := 37.
var atlas
var window := Control.new()
var ink := Ink.new()
var marks := Node2D.new()

func build(host) -> void:
	atlas = host
	mouse_filter = MOUSE_FILTER_IGNORE
	window.mouse_filter = MOUSE_FILTER_IGNORE
	size = atlas.DESK
	add_child(window)
	window.position = atlas.WINDOW.position
	window.size = atlas.WINDOW.size
	window.clip_contents = true
	ink.town = atlas.room.town
	window.add_child(ink)
	window.add_child(marks)
	marks.draw.connect(_draw_marks)

func refresh() -> void:
	ink.position = atlas.at(Vector2.ZERO)
	ink.scale = Vector2.ONE*atlas.scale_m()
	queue_redraw()
	marks.queue_redraw()

func _box(on: CanvasItem, rect: Rect2, bg: Color, line: Color, radius := 8, border := 1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = line
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border)
	on.draw_style_box(style,rect)

# The destination and distance have separate columns. Keep the exact
# pin key and shorten only the extra breathing room around separators.
static func list_name(key: String) -> String:
	return key.replace("  ·  "," · ")

static func type_size(words: String, width := LIST_TEXT, preferred := LIST_FONT) -> int:
	var fs := preferred
	while fs>LIST_MIN and SERIF.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:
		fs -= 1
	return fs

func _title(on: CanvasItem, p: Vector2, words: String, fs: int, color: Color,
		width := -1.0, serif := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	on.draw_string(SERIF if serif else get_theme_default_font(),p,words,align,width,fs,color)

func _star(on: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	var points := PackedVector2Array()
	for i in range(8):
		points.append(p+Vector2.UP.rotated(i*PI*.25)*(r if i%2==0 else .31*r))
	on.draw_colored_polygon(points,c)

func _draw() -> void:
	draw_rect(Rect2(-2500,-2500,6300,5700),Color("171426fc"))
	_box(self,Rect2(18,14,1244,692),VIOLET,COPPER,17)
	draw_rect(Rect2(28,24,1224,672),Color("946b4e"),false,1)
	_star(self,Vector2(59,56),16,GOLD)
	_title(self,Vector2(87,68),"Starfall",37,PAPER,-1,true)
	var northern:bool = atlas.zoom==atlas.REGION or not atlas.K.CAPITAL.has_point(atlas.centre)
	_title(self,Vector2(260,64),"W O R L D    A T L A S" if atlas.zoom==atlas.KINGDOM else ("R O A D    M A P" if northern else "T O W N    M A P"),15,GOLD)
	var pad: bool = atlas.room.hints.using_pad
	var food:Rect2 = atlas.FOOD
	_box(self,food,SEA,GOLD)
	var search := "Find food"
	if atlas.food_note:
		search = "Free fruit" if atlas._offer_fruit else "Kitchens"
	_title(self,food.position+Vector2(0,30),("R3    " if pad else "F    ")+search,18,GOLD,food.size.x,true,HORIZONTAL_ALIGNMENT_CENTER)
	var close: Rect2 = atlas.CLOSE
	_box(self,close,AUBERGINE,COPPER)
	_title(self,close.position+Vector2(0,30),"B   Close" if pad else "Esc   Close",17,PAPER,close.size.x,false,HORIZONTAL_ALIGNMENT_CENTER)
	_box(self,atlas.WINDOW.grow(3),Color("eed39c"),GOLD,3)
	var world:bool = atlas.zoom==atlas.KINGDOM
	var heading := "Places"
	if world:
		if atlas.first==0:
			heading = "Towns"
		elif atlas.first==atlas.rows:
			heading = "Wilds"
		elif atlas.first==atlas.rows*2:
			heading = "Stops"
	_title(self,Vector2(899,123),heading,27,PAPER,-1,true)
	_title(self,Vector2(1014,121),"Direct",16,DIM)
	_title(self,Vector2(1064,121),"%02d – %02d   /   %02d"%[atlas.first+1,atlas.first+atlas.shown(),atlas.titles.size()],16,GOLD,167,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var here: Vector2 = atlas.location(atlas.room)
	var height:float = atlas.row_height()
	for row in atlas.shown():
		var idx: int = atlas.first+row
		var pos: Vector2 = atlas.LIST.position+Vector2.DOWN*row*height
		var label: String = atlas.titles[idx]
		var active: bool = idx==atlas.selected
		var over: bool = idx==atlas.hover
		var rect := Rect2(pos,Vector2(atlas.LIST.size.x-6,height-6))
		var bg := PAPER if active else (Color("443555") if over else AUBERGINE)
		var line := GOLD if over else bg
		var c := SEA if active else PAPER
		_box(self,rect,bg,line)
		var middle := floorf((height-6.)*.5)
		var icon := pos+Vector2(22,middle)
		if label in Sites.TITLES:
			_danger(self,icon)
		elif label in Stops.STOPS:
			_bench(self,icon)
		else:
			_star(self,icon,9,TEAL if active else GOLD)
		var display:String = CITIES[label][0] if world and label in CITIES else list_name(label)
		_title(self,pos+Vector2(42,middle+7),display,type_size(display),c,LIST_TEXT,true)
		var metres := ceili(here.distance_to(atlas.places[label]))
		_title(self,pos+Vector2(245,middle+6),"%d m"%metres if metres>1 else "Here",16,SEA if active else DIM,71,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var track := Rect2(1239,148,3,386)
	draw_rect(track,AUBERGINE)
	var step: float = track.size.y/atlas.titles.size()
	draw_rect(Rect2(track.position+Vector2.DOWN*step*atlas.first,Vector2(3,step*atlas.shown())),GOLD)
	draw_line(Vector2(900,551),Vector2(1230,551),COPPER)
	_box(self,atlas.CLEAR,SEA,TEAL,8)
	_star(self,Vector2(924,598),12,AQUA)
	var routed: bool = atlas.routes.goal.is_finite()
	var note: String = atlas.routes.label if routed else "Choose a destination"
	if atlas.food_note:
		note = atlas.food_note
	if atlas.warning:
		note = atlas.warning
	_title(self,Vector2(948,592),note,type_size(note,PIN_TEXT,PIN_FONT),PAPER,PIN_TEXT,true)
	var help := "Route  %d m    ·    X   Clear"%ceili(atlas.routes.meters) if routed else ("A   Set waypoint" if pad else "Click the map or a place")
	if atlas.food_note:
		help = ("A" if pad else "Enter")+"   "+("Replace waypoint" if routed else "Set waypoint")+"   ·   "+("B" if pad else "Esc")+"   Back"
	_title(self,Vector2(948,615),help,16,AQUA)
	var guide := "Left stick   Move     Up / Down   Places     Left / Right   Page     LB / RB   Zoom     Y   Find me     A   Set waypoint" if pad else "WASD   Move     Up / Down   Places     Left / Right   Page     Wheel   Zoom     Y   Find me     Enter   Set waypoint"
	_title(self,Vector2(45,673),guide,17,PAPER,1188,false,HORIZONTAL_ALIGNMENT_CENTER)
	_title(self,Vector2(650,63),"NORTH UP     •     %d m"%roundi(atlas.WINDOW.size.x/atlas.scale_m()),15,DIM,215,false,HORIZONTAL_ALIGNMENT_RIGHT)

func _label_area(entry: Array) -> Rect2:
	var pin: Vector2 = atlas.at(atlas.places[entry[0]])
	var x := KEY_MARGIN if entry[1]<0 else window.size.x-KEY_MARGIN-KEY_SIZE.x
	var shift:float = entry[3] if entry.size()>3 else 0.
	return Rect2(Vector2(x,pin.y-KEY_SIZE.y*.5+shift),KEY_SIZE)

func _danger(canvas:CanvasItem,p:Vector2) -> void:
	var shape := PackedVector2Array([p+Vector2(-9,7),p+Vector2(0,-10),p+Vector2(9,7)])
	canvas.draw_colored_polygon(shape,PIN)
	shape.append(shape[0])
	canvas.draw_polyline(shape,PAPER,1.4,true)
	canvas.draw_line(p+Vector2(0,-4),p+Vector2(0,1),PAPER,1.7,true)
	canvas.draw_circle(p+Vector2.DOWN*4,1.16,PAPER,true,-1,true)

func _bench(canvas:CanvasItem,p:Vector2) -> void:
	canvas.draw_circle(p,7.7,PAPER,true,-1,true)
	canvas.draw_circle(p,6.65,TEAL,true,-1,true)
	for h in [-2.6,.5]:
		canvas.draw_line(p+Vector2(-4,h),p+Vector2(4,h),PAPER,1.67)
	for x in [-2.5,2.5]:
		canvas.draw_line(p+Vector2(x,1.),p+Vector2(x,3.8),PAPER,1.5)

func city_at(world:Vector2) -> int:
	var pin:Vector2 = atlas.at(world)
	# At kingdom scale a stop and a trail can both be within snap range.
	var best:float = atlas.SNAP*atlas.SNAP
	var winner := -1
	for names in [CITIES,Sites.TITLES,Stops.STOPS]:
		for label in names:
			var distance:float = atlas.at(atlas.places[label]).distance_squared_to(pin)
			if distance<best:
				best = distance
				winner = atlas.titles.find(label)
	return winner

func place_at(point: Vector2) -> int:
	if atlas.zoom==atlas.KINGDOM:
		for key in CITIES:
			if Rect2(CITIES[key][1]-CITY_SIZE*.5,CITY_SIZE).has_point(point):
				return atlas.titles.find(key)
	if atlas.on_route_map():
		for entry in MILESTONES:
			if _label_area(entry).has_point(point):
				return atlas.titles.find(entry[0])
	return -1

func _kingdom() -> bool:
	# Draw danger spurs first, so the high roads read as unbroken safe ways.
	for site in Sites.COUNT:
		var spur := PackedVector2Array()
		for p:Vector2 in Sites.PATHS[site]:
			spur.append(atlas.at(p))
		marks.draw_polyline(spur,PIN,3.2,true)
		marks.draw_polyline(spur,OCHRE,1.62,true)
	var road := PackedVector2Array()
	for p:Vector2 in atlas.ROAD.APPROACH+atlas.ROAD.CART_LANE+atlas.ROAD.CLIMB:
		road.append(atlas.at(p))
	marks.draw_polyline(road,Color("3f5841"),4.1,true)
	marks.draw_polyline(road,PAPER,2.3,true)
	for i in atlas.K.HIGHWAYS.size():
		var line := PackedVector2Array()
		for p in atlas.K.HIGHWAYS[i]:
			line.append(atlas.at(p))
		marks.draw_polyline(line,Color("3f5841"),4.1,true)
		marks.draw_polyline(line,PAPER if i<atlas.K.SEA_START else AQUA,2.3,true)
	for stop in Stops.STOPS:
		_bench(marks,atlas.at(atlas.places[stop]))
	for title in Sites.TITLES:
		_danger(marks,atlas.at(atlas.places[title]))
	for key in CITIES:
		var def:Array = CITIES[key]
		var centre:Vector2 = def[1]
		var index:int = atlas.titles.find(key)
		var pin:Vector2 = atlas.at(atlas.places[key])
		var chosen:bool = index==atlas.selected
		var lit:bool = chosen or atlas.hover==index or key==atlas.routes.label
		var area := Rect2(centre-CITY_SIZE*.5,CITY_SIZE)
		marks.draw_line(centre,pin,VIOLET,2.2,true)
		marks.draw_circle(pin,9.,VIOLET,true,-1,true)
		marks.draw_circle(pin,7.,GOLD if lit else PAPER,true,-1,true)
		marks.draw_circle(pin,4.,PIN,true,-1,true)
		_box(marks,area,VIOLET if lit else PAPER,COPPER,8,2)
		_title(marks,area.position+Vector2(0,23),def[0],19,GOLD if lit else SEA,CITY_SIZE.x,true,HORIZONTAL_ALIGNMENT_CENTER)
		_title(marks,area.position+Vector2(0,41),def[2],14,PAPER if lit else AUBERGINE,CITY_SIZE.x,false,HORIZONTAL_ALIGNMENT_CENTER)
	var key_at := Vector2(28,207)
	_title(marks,key_at,"Routes",20,SEA,-1,true)
	for i in 2:
		var p := key_at+Vector2(1,24+i*27)
		marks.draw_line(p,p+Vector2.RIGHT*24,SEA,5)
		marks.draw_line(p,p+Vector2.RIGHT*24,PAPER if i==0 else AQUA,2.5)
		_title(marks,p+Vector2(31,5),"High road" if i==0 else "Causeway",15,SEA)
	_danger(marks,key_at+Vector2(13,78))
	_title(marks,key_at+Vector2(32,83),"Danger trail",15,SEA)
	_bench(marks,key_at+Vector2(13,105))
	_title(marks,key_at+Vector2(32,110),"Rest stop",15,SEA)
	return atlas.selected<0 or atlas.titles[atlas.selected] in CITIES

func _milestones() -> bool:
	var marked := false
	_box(marks,Rect2(91,17,256,62),Color("fff0cfed"),COPPER,9)
	_title(marks,Vector2(107,43),"From North Bridge",18,SEA,-1,true)
	_title(marks,Vector2(107,65),"Stone roads · Dirt means danger",14,VIOLET)
	for entry in MILESTONES:
		var title: String = entry[0]
		var pin: Vector2 = atlas.at(atlas.places[title])
		var index: int = atlas.titles.find(title)
		var chosen: bool = index==atlas.selected
		marked = marked or chosen
		var heading := title
		if entry[2]!="":
			heading += "  ·  "+entry[2]
		var area := _label_area(entry)
		var border := GOLD if chosen or index==atlas.hover else COPPER
		marks.draw_line(area.get_center(),pin+Vector2.RIGHT*entry[1]*8,Color("9f764a"),1.75,true)
		_box(marks,area,VIOLET if chosen else PAPER,border,8)
		_title(marks,area.position+Vector2.DOWN*20,heading,16,PAPER if chosen else SEA,area.size.x,true,HORIZONTAL_ALIGNMENT_CENTER)
	return marked or atlas.selected<0

func _destination_box(text: String, point: Vector2) -> Rect2:
	if text.is_empty():
		return Rect2()
	var width := ceilf(SERIF.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,PIN_FONT).x+SIGN_INSET)
	var x := clampf(point.x-width*.5,SIGN_EDGE,window.size.x-width-SIGN_EDGE)
	var y := point.y+(-SIGN_OFFSET if point.y>SIGN_ABOVE else SIGN_OFFSET)
	return Rect2(x,y-SIGN_HEIGHT*.5,width,SIGN_HEIGHT)

# Local captions are secondary to the actual doors, party members and
# chosen destination. Reserve the measured signs, including a long Home
# or Trade title. Keep the road key and kingdom page on their own layouts.
func _district_boxes(used: PackedVector2Array, loc: Vector2, cursor: Vector2, sign: Rect2) -> Dictionary:
	var labels := {}
	if atlas.on_route_map() or atlas.zoom==atlas.KINGDOM:
		return labels
	var bounds := Rect2(Vector2.ZERO,window.size).grow(-1)
	var reserved: Array[Rect2] = [
		Rect2(loc,Vector2.ZERO).grow(LOC_RADIUS),
		Rect2(cursor,Vector2.ZERO).grow(CURSOR_RADIUS),
		Rect2(ROSE,Vector2.ZERO).grow(ROSE_RADIUS)]
	for rect: Rect2 in [atlas.PLUS,atlas.MINUS,atlas.HOME]:
		reserved.append(Rect2(rect.position-atlas.WINDOW.position,rect.size))
	if sign.has_area():
		reserved.append(sign)
	if atlas.routes.goal.is_finite():
		reserved.append(Rect2(atlas.at(atlas.routes.goal)+Vector2.UP*FLAG_HEIGHT,Vector2(FLAG_WIDTH,FLAG_HEIGHT)).grow(FLAG_POLE))
	for title in DISTRICTS:
		if atlas.selected>=0 and atlas.titles[atlas.selected]==title:
			continue
		var p: Vector2 = atlas.at(DISTRICTS[title])
		if not bounds.has_point(p):
			continue
		var width := ceilf(SERIF.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+18)
		var size_px := Vector2(width,DISTRICT_HEIGHT)
		var box := Rect2(p-size_px*.5,size_px)
		var padded := box.grow(LABEL_GAP)
		if not bounds.encloses(box) or not _room_for_caption(padded,reserved,used):
			continue
		labels[title] = box
		reserved.append(box)
	return labels

static func _room_for_caption(box: Rect2, reserved: Array[Rect2], used: PackedVector2Array) -> bool:
	for other in reserved:
		if box.intersects(other):
			return false
	var clear := box.grow(BADGE_RADIUS)
	for spot in used:
		if clear.has_point(spot):
			return false
	return true

func _draw_marks() -> void:
	var room = atlas.room
	var route = atlas.routes
	var area := Rect2(Vector2.ZERO,window.size).grow(26)
	var world:bool = atlas.zoom==atlas.KINGDOM
	var named:bool = world and _kingdom()
	if route.goal.is_finite():
		var points := PackedVector2Array()
		for p in route.remaining():
			var step:Vector2 = atlas.at(p)
			if points.is_empty() or step.distance_squared_to(points[-1])>=2.25:
				points.append(step)
		if points.size()>1:
			marks.draw_polyline(points,SEA,7,true)
			marks.draw_polyline(points,AQUA,3.5,true)
	if atlas.on_route_map():
		named = _milestones()
	var used := PackedVector2Array()
	var loc: Vector2 = atlas.at(atlas.location(room))
	var target: Vector2 = atlas.at(atlas.cursor)
	var point: Vector2 = target if atlas.selected<0 else atlas.at(atlas.places[atlas.titles[atlas.selected]])
	used.append(point)
	used.append(loc)
	if route.goal.is_finite():
		var pin: Vector2 = atlas.at(route.goal)
		used.append(pin)
		marks.draw_line(pin,pin+Vector2.UP*(FLAG_HEIGHT-1),VIOLET,FLAG_POLE*2.,true)
		marks.draw_colored_polygon(PackedVector2Array([pin+Vector2(0,-FLAG_HEIGHT),pin+Vector2(FLAG_WIDTH,-23),pin+Vector2(0,-14)]),PIN)
		marks.draw_circle(pin,5,PAPER)
		marks.draw_circle(pin,3,PIN)
	for i in atlas.titles.size():
		if world:
			break
		if atlas.on_route_map() and not MILESTONES.any(func(entry):return entry[0]==atlas.titles[i]):
			continue
		var spot: Vector2 = atlas.at(atlas.places[atlas.titles[i]])
		if not area.has_point(spot):
			continue
		var clear := true
		for other in used:
			if spot.distance_to(other)<BLOCK_GAP:
				clear = false
				break
		if clear:
			if atlas.titles[i] in Sites.TITLES:
				_danger(marks,spot)
				used.append(spot)
				continue
			marks.draw_circle(spot,8.5,PAPER,true,-1,true)
			marks.draw_circle(spot,7,SEA,true,-1,true)
			_star(marks,spot,5.6,GOLD)
			used.append(spot)
	if room.party and room.party.active:
		for number in room.party.play.members:
			var m = room.party.play.members[number]
			if number==room.party.slot or (not room.party.hosting and not m.received):
				continue
			var actual: Vector2 = atlas.at(atlas.location(m.body))
			var badge := actual
			for i in 10:
				var clear := true
				for other in used:
					if badge.distance_to(other)<23:
						clear = false
						break
				if clear:
					break
				badge = actual+Vector2.RIGHT.rotated(i*PI*.25)*(25 if i<8 else 48)
			marks.draw_line(actual,badge,SEA,2)
			marks.draw_circle(badge,BADGE_RADIUS,VIOLET)
			marks.draw_circle(badge,11,COLOURS[number])
			_title(marks,badge+Vector2(-12,5),str(number+1),15,SEA,24,true,HORIZONTAL_ALIGNMENT_CENTER)
			used.append(badge)
	marks.draw_circle(loc,LOC_RADIUS,PAPER,true,-1,true)
	marks.draw_circle(loc,12,SEA,true,-1,true)
	var dir: Vector2 = Vector2.DOWN.rotated(-room.actor.rotation.y) if room.outside else Vector2.UP
	var wing := dir.orthogonal()*7.0
	marks.draw_colored_polygon(PackedVector2Array([loc+dir*10,loc-dir*7+wing,loc-dir*4,loc-dir*7-wing]),AQUA)
	# A lodge-to-quay overview puts adjacent doors only 21 px apart.
	# A rim keeps the next doorway visible while the cursor is snapped.
	var selected: bool = atlas.selected>=0 and point.distance_to(loc)>LOC_RADIUS
	if selected and atlas.zoom>=0 and target.is_equal_approx(point):
		marks.draw_circle(point,SELECTED_RIM,PAPER,true,-1,true)
	else:
		for i in 4:
			var ray := Vector2.UP.rotated(i*PI*.5)
			marks.draw_line(target+ray*13,target+ray*CURSOR_RADIUS,VIOLET,4,true)
			marks.draw_line(target+ray*13,target+ray*22,PAPER,1.7,true)
	if selected:
		marks.draw_circle(point,SELECTED_RADIUS,VIOLET,true,-1,true)
		_star(marks,point,8.5,GOLD)
	var nameplate := ""
	if atlas.selected>=0:
		nameplate = atlas.titles[atlas.selected]
	elif loc.distance_to(target)<3.0:
		nameplate = "You are here"
	var sign := _destination_box("" if named else nameplate,point)
	if sign.has_area():
		_box(marks,sign,VIOLET,GOLD)
		_title(marks,Vector2(sign.position.x,sign.get_center().y+6),nameplate,PIN_FONT,PAPER,sign.size.x,true,HORIZONTAL_ALIGNMENT_CENTER)
	var labels := _district_boxes(used,loc,target,sign)
	for title in labels:
		var rect: Rect2 = labels[title]
		_box(marks,rect,Color("fef0c9e9"),Color("77654b"),8)
		_title(marks,Vector2(rect.position.x,rect.get_center().y+6),title,16,SEA,rect.size.x,true,HORIZONTAL_ALIGNMENT_CENTER)
	_rose()
	for key: String in ["+","−","Find me"]:
		var rect: Rect2 = {"+":atlas.PLUS,"−":atlas.MINUS,"Find me":atlas.HOME}[key]
		rect.position -= atlas.WINDOW.position
		_box(marks,rect,SEA,GOLD)
		_title(marks,rect.position+Vector2(0,30),key,24 if rect.size.x<60 else 17,PAPER,rect.size.x,true,HORIZONTAL_ALIGNMENT_CENTER)

func _rose() -> void:
	marks.draw_circle(ROSE,35,Color("feefd4d7"),true,-1,true)
	marks.draw_arc(ROSE,33,0,TAU,64,SEA,1.4,true)
	for i in WINDS:
		var ray := Vector2.UP.rotated(i*TAU/WINDS)
		marks.draw_line(ROSE+ray*27,ROSE+ray*31,SEA,1.2,true)
	_star(marks,ROSE,27,SEA)
	_star(marks,ROSE,14,GOLD)
	_title(marks,ROSE+Vector2(-14,-35),"N",17,SEA,28,true,HORIZONTAL_ALIGNMENT_CENTER)
