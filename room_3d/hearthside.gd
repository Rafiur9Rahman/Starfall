extends RefCounted
## The conversation camera moves first. Project from its final transform
## every frame, so a bubble never trails behind its speaker during a turn.
const Card := preload("res://room_3d/speech_card.gd")
const Shop := preload("res://room_3d/shop_catalog.gd")
const MARGIN := 18.
const SAFE_TOP := Card.ABOVE_NAME+12.
const EYES := 1.38
const FACE_RADIUS := .355
const CLEARANCE := 9.
const REPLY_GAP := 10.
const TABLE_WIDTH := .354
const TABLE_COMPACT_WIDTH := .433
const GREETING_HEIGHT := 1.91
const GREETING_MAX := 430.
const CLOSE_COLUMNS := [344.,260.,196.,148.,112.]
const GREETING_HOURS := [6.,12.,18.]
const GREETING_RANGE := 3.3
const WIDTH := .497
const WIDE := 836.
const READ_WIDTH := 706.
const MIN_COLUMN := 235.
const ORDER_COLUMNS := [472.,344.,MIN_COLUMN]
const BREAKPOINT := 1024.
const TYPE := 18
const SMALL := 16
const TARGET_FOOT := 84.
const CARD_LIMIT := .35
const COMPACT_CARD_LIMIT := .38
const JITTER := 2.
const WELCOME_TIME := 5.1
const FADE := .31
const WELCOME := {
	"museum":["Safi","Welcome to the Observatory! The star wheel’s up the steps. You can turn it yourself."],
	"hospital":["Alma","Come in, love. There’s always a pot of soup on the left. Help yourself."],
	"loaf":["Nia","Welcome to Honey Loaf! Pick any free table. Mina will bring you a menu."],
	"quill":["Orin","Welcome to Ink & Quill. Looking for a book or a little help with the paperwork?"],
	"guild":["Nell","Welcome to the guild! The board’s open to everyone. See me if you’d like to join."],
	"starling":["Pip","Welcome to the Starling! Come warm yourself by the fire."],
	"tea":["Juno","Welcome to Tide & Tea. Find a seat and I’ll bring the menu."],
	"florist":["Iris","Mind the bucket. Welcome to Briar & Bloom!"],
	"smith":["Dain","Welcome to Cinderbell. Come round the anvil, away from the sparks."],
	"tailor":["Sela","Welcome to Silk & Thimble. How’s that stitching holding up?"],
	"studio":["Oriel","Welcome to Skyglass. Which do you like best, morning light or moonlight?"],
	"lodging":["Innkeeper","Welcome back to the Sleeping Stag. Come to the desk if you need a room."]
}
var bubble := Card.new()
var greeting := Card.new()
var _zone := ""
var _time := 0.0
var _greeting_actor: Node3D
var _desk_day := -1
var _stale := true
var _view := Vector2.ZERO
var _person := Rect2()
var _player := Rect2()
var _directions := Rect2()
var _needs := Rect2()
var _party := Rect2()
var _source:Node3D
var _hello_size := Vector2.ZERO
var _hello_full := Vector2.ZERO
var _columns := {}

func build(hud) -> void:
	hud.add_child(greeting)
	greeting.build(hud,Label.new(),Label.new(),Card.Words.new(),true)
	hud.add_child(bubble)
	bubble.build(hud,hud.nameplate,hud.role,hud.speech)

func invalidate() -> void:
	_stale = true

func hide() -> void:
	bubble.hide()
	invalidate()

func _host(room) -> Node3D:
	if room.in_guild:
		return room.guild.registrar
	if room.in_tavern:
		return room.tavern.keeper
	if room.shop_id in Shop.ROW:
		return room.shops.artisan.staff[room.shop_id]
	if room.shop_id=="tea":
		return room.shops.tearoom.keeper if room.town.juno_inside else null
	if room.shop_id:
		return room.shops.staff.get(room.shop_id)
	if not room.outside:
		return room.lodge.house.keeper
	return null

func _speaker(room) -> Node3D:
	var town = room.town
	var who: String = town.chatting
	if who==town.supper.INVITE:
		return town.supper.models.zella
	if who==room.Story.After.TABLE:
		return town.supper.models[room.story.after.speaker()]
	if who==room.dining.ORDER:
		return room.dining.waiter_near()
	if room.lodge.focus=="desk" or room.guild.focus=="registrar":
		return _host(room)
	if room.shop_id:
		if who=="nico":
			return room.shops.ward.patient
		if who in ["alma","safi"]:
			return _host(room)
		if who=="mara":
			return town.bakery.mara
		if who=="kit":
			return town.homes.artist
		if who=="wren":
			return town.bakery.wren
		if who in Shop.VENDORS or who in Shop.MASTERS.values() or who=="service":
			return _host(room)
	elif room.in_tavern:
		if who=="toma":
			return room.tavern.visitor
		if who=="bar":
			return room.tavern.keeper
	elif room.outside:
		if who in town.watch.active:
			return town.watch.active[who].keeper
		if who in town.workers:
			return town.workers[who]
		if who in town.speakers:
			return town.speakers[who]
		if town.life and town.life.actors.has(who):
			return town.life.actors[who].npc
		if who in town.locals:
			return town.locals[who].npc
	return null

func welcome(actor: Node3D, title: String, words: String, duration := WELCOME_TIME) -> void:
	_greeting_actor = actor
	_time = duration
	greeting.nameplate.text = title
	greeting.speech.text = words
	_hello_size = Vector2.ZERO
	greeting.hide()

func _reception(room) -> void:
	var day:int = room.world_time.day
	if _desk_day==day or room.occupied or room.actor.position.distance_to(room.lodge.Inn.KEEPER)>GREETING_RANGE:
		return
	if room.lodge.target(room,room.story)!="desk":
		return
	_desk_day = day
	var h:float = room.world_time.hour()
	var line := "Evening. Come in and get warm."
	if h>=GREETING_HOURS[0] and h<GREETING_HOURS[1]:
		line = "Morning! Sleep well?" if room.story.room_key==room.lodge.KEY.CARRIED else "Morning! Tea’s on."
	elif h>=GREETING_HOURS[1] and h<GREETING_HOURS[2]:
		line = "Hello! How’s your day going?"
	welcome(room.lodge.house.keeper,"Innkeeper",line)

func _entry(room,hud,delta:float,view:Vector2) -> void:
	var zone:String = room.shop_id
	if zone.is_empty():
		zone = "street" if room.outside else "guild" if room.in_guild else "starling" if room.in_tavern else "lodging"
	if zone!=_zone:
		var entering := not _zone.is_empty() and zone in WELCOME
		_zone = zone
		_time = 0.
		if entering:
			var line:Array = WELCOME[zone]
			welcome(_host(room),line[0],line[1])
	var busy:bool = hud.panel.visible or room.bag.is_open() or room.atlas.visible or room.desk.panel.is_open() or (
			room.party and room.party.menu.is_open())
	if busy:
		_time = 0.
	elif zone=="lodging":
		_reception(room)
	if _time<=0. or not is_instance_valid(_greeting_actor) or not _greeting_actor.is_visible_in_tree():
		greeting.hide()
		return
	_time -= delta
	var lens:Camera3D = room.orbit.lens
	var point := _greeting_actor.global_position+Vector3.UP*GREETING_HEIGHT
	var anchor := lens.unproject_position(point)
	var seated:bool = zone in Shop.Branch.KITCHENS and room.occupied
	var in_view := not lens.is_position_behind(point) and Rect2(Vector2.ZERO,view).has_point(anchor)
	if not seated and not in_view:
		greeting.hide()
		return
	if _hello_size!=view:
		_hello_size = view
		var px := SMALL if view.x<BREAKPOINT else TYPE
		var words := greeting.get_theme_default_font().get_string_size(greeting.speech.text,
				HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		greeting.measure(clampf(ceilf(words+2.*Card.INSET+1.),Card.SLIM_GREETING,minf(view.x*.4,GREETING_MAX)),px)
		_hello_full = greeting.size
		_columns.clear()
	greeting.modulate.a = 1.0 if Settings.reduced_motion else smoothstep(0,FADE,_time)
	if seated:
		_at_chair(room,hud,lens,anchor if in_view else Vector2.INF,view)
		return
	_resize_hello(_hello_full.x)
	if anchor.y>MARGIN+greeting.size.y+Card.TAIL:
		greeting.above(anchor,view)
	else:
		var x := anchor.x+64. if anchor.x<view.x*.5 else anchor.x-greeting.size.x-64.
		if x<MARGIN or x+greeting.size.x>view.x-MARGIN:
			greeting.hide()
			return
		greeting.point_from(anchor,Vector2(x,maxf(anchor.y,MARGIN)))
	var rect := greeting.get_global_rect()
	if rect.end.y>=minf(hud.top.position.y,hud.wallet.position.y) or (
			hud.minimap.visible and rect.intersects(hud.minimap.get_global_rect())) or (
			hud.toast.visible and rect.intersects(hud.toast.get_global_rect())) or rect.intersects(_face(lens,room.actor)):
		greeting.hide()

# Only for the guest the server walked over to. At a low table the
# server's hat can be outside the shot. If a pointer would be misleading,
# keep the named line as a caption away from both faces and the controls.
func _at_chair(room,hud,lens:Camera3D,anchor:Vector2,view:Vector2) -> void:
	var head := _face(lens,_greeting_actor)
	var guest := _face(lens,room.actor)
	var limit := minf(hud.top.position.y,hud.wallet.position.y)-MARGIN
	var avoid := [head,guest,hud.corners.party_rect()]
	for control:Control in [hud.toast,hud.minimap,room.hints.bar]:
		if control.is_visible_in_tree():
			avoid.append(control.get_global_rect())
	var outside := head.merge(guest)
	var width := _hello_full.x
	var height := _hello_full.y
	var last := limit-height
	if anchor.is_finite():
		var above := anchor.y-Card.TAIL-height
		var high := Vector2(clampf(anchor.x-width*.5,MARGIN,view.x-width-MARGIN),above)
		if above>=MARGIN and above<=last and _open(high,avoid,_hello_full):
			_resize_hello(width)
			greeting.above(anchor,view)
			return
		var gap := Card.TAIL+CLEARANCE
		for x:float in [head.end.x+gap,head.position.x-width-gap,outside.end.x+gap,outside.position.x-width-gap]:
			if x<MARGIN or x+width>view.x-MARGIN:
				continue
			var at := Vector2(x,clampf(anchor.y-height*.5,MARGIN,last))
			if _open(at,avoid,_hello_full):
				_resize_hello(width)
				greeting.point_from(anchor,at)
				return
	# Looking through the server's back, the orbit has already made
	# it transparent. Keep the focus of the head clear, but let the
	# caption use a shoulder instead of wrapping into single words.
	if room.orbit.faded.has(_greeting_actor):
		avoid[0] = Rect2(head.get_center(),Vector2.ONE)
	if room.hints.bar.is_visible_in_tree():
		limit = minf(limit,room.hints.bar.get_global_rect().position.y-MARGIN)
	if _caption(view,limit,avoid,_hello_full):
		return
	# At minimum zoom try a shorter line at the left or right edge.
	# Cache the measured heights for this greeting while orbiting.
	for column:float in CLOSE_COLUMNS:
		if column>=width:
			continue
		if not _columns.has(column):
			_resize_hello(column)
			_columns[column] = greeting.size
		if _caption(view,limit,avoid,_columns[column]):
			return
	greeting.hide()

func _caption(view:Vector2,limit:float,avoid:Array,extent:Vector2) -> bool:
	var last := limit-extent.y
	if last<MARGIN:
		return false
	var edge := MARGIN if extent==_hello_full else CLEARANCE
	for y:float in [last,MARGIN]:
		for x:float in [(view.x-extent.x)*.5,edge,view.x-extent.x-edge]:
			var at := Vector2(x,y)
			if _open(at,avoid,extent):
				_resize_hello(extent.x)
				greeting.set_place(at)
				return true
	return false

func _resize_hello(width:float) -> void:
	if width!=greeting.size.x:
		greeting.measure(width,SMALL if _hello_size.x<BREAKPOINT or width<MIN_COLUMN else TYPE)

func _open(at:Vector2,avoid:Array,extent:Vector2) -> bool:
	var safe := Rect2(at.round(),extent).grow(CLEARANCE)
	for area:Rect2 in avoid:
		if safe.intersects(area):
			return false
	return true

func _face(lens:Camera3D,actor:Node3D) -> Rect2:
	if not is_instance_valid(actor) or not actor.is_visible_in_tree():
		return Rect2()
	var eyes := actor.global_position+Vector3.UP*EYES
	if lens.is_position_behind(eyes):
		return Rect2()
	var point := lens.unproject_position(eyes)
	var edge := lens.unproject_position(eyes+lens.global_basis.x*FACE_RADIUS)
	var radius := maxf(15.,point.distance_to(edge))+CLEARANCE
	return Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2.)

# Link the three bites to the standing/cancel action. Following the soup
# with a projected bar puts it right over the face across the table.
# At close zoom, try the ends of this row and the top margin as well.
func meal_marker(room,staff:Node3D,extent:Vector2) -> Vector2:
	var lens:Camera3D = room.orbit.lens
	var hud = room.hud
	var view:Vector2 = hud.get_viewport().get_visible_rect().size
	var hint:Rect2 = room.hints.bar.get_global_rect()
	var head := _face(lens,staff)
	if room.orbit.faded.has(staff):
		head = Rect2(head.get_center(),Vector2.ONE)
	var avoid := [_face(lens,room.actor),head,hud.corners.party_rect()]
	for item:Control in [room.hints.bar,hud.top,hud.wallet,hud.toast,hud.minimap,greeting]:
		if item.is_visible_in_tree():
			avoid.append(item.get_global_rect())
	var x := (view.x-extent.x)*.5
	var row := minf(hint.position.y,view.y)-extent.y-MARGIN
	var under := minf(hud.top.position.y,hud.wallet.position.y)-extent.y-MARGIN
	for y:float in [row,under,MARGIN]:
		if y<MARGIN:
			continue
		for left:float in [x,MARGIN,view.x-extent.x-MARGIN]:
			var at := Vector2(left,y)
			if _open(at,avoid,extent):
				return (at+extent*.5).round()
	return Vector2.INF

func _moved(now:Rect2,last:Rect2) -> bool:
	return now.position.distance_to(last.position)>JITTER or absf(now.size.x-last.size.x)>JITTER

func update(room,hud,delta:float) -> void:
	var view:Vector2 = hud.get_viewport().get_visible_rect().size.floor()
	_entry(room,hud,delta,view)
	if not hud.panel.visible or hud.papers.visible or hud.sky_dial.visible or hud.cloth.visible:
		return
	var actor := _speaker(room)
	var lens:Camera3D = room.orbit.lens
	var person := _face(lens,actor)
	var ordering:bool = room.town.chatting==room.dining.ORDER and room.shop_id in Shop.Branch.KITCHENS
	# A second order often comes from across the room. Leave the
	# server's face clear without pointing a speech tail at the till.
	if ordering:
		var staff:Node3D = room.dining.staff[room.shop_id].set_piece.staff
		if not actor:
			person = _face(lens,staff)
		if person.has_area() and room.orbit.faded.has(staff):
			person = Rect2(person.get_center(),Vector2.ONE)
			actor = null
	var player := _face(lens,room.actor)
	var directions:Rect2 = hud.top.get_global_rect()
	var needs:Rect2 = hud.wallet.get_global_rect()
	var party:Rect2 = hud.corners.party_rect()
	if not _stale and _source==actor and _view==view and directions==_directions and (
			needs==_needs and party==_party and not _moved(person,_person) and not _moved(player,_player)):
		return
	_stale = false
	_source = actor
	_person = person
	_player = player
	_directions = directions
	_needs = needs
	_party = party
	_view = view
	var visible_person := actor!=null and person.has_area() and Rect2(Vector2.ZERO,view).has_point(person.get_center())
	var compact := view.y<600. or view.x<BREAKPOINT
	var px := SMALL if compact else TYPE
	var width:float = hud.answers.preferred(view)
	if visible_person and room.town.chatting==room.Story.After.TABLE:
		_supper(hud,room.town.supper.table==0,compact,px)
		return
	var centre := person.get_center() if visible_person else view*.5
	var column := lerpf(centre.x,player.get_center().x,.02) if visible_person and player.has_area() else centre.x
	_replies(hud,column,width,ordering)
	if visible_person and (_above(hud,px) or _beside(hud,px)):
		return
	if ordering and _order_card(hud,px):
		return
	_reading(hud,px,visible_person)


func _limits(hud,x:float,width:float) -> float:
	var lower:float = _view.y-hud.corners.bottom
	for zone:Rect2 in [_directions,_needs,_party]:
		if zone.has_area() and x+width+REPLY_GAP>zone.position.x and x-REPLY_GAP<zone.end.x:
			lower = minf(lower,zone.position.y-REPLY_GAP)
	return lower

func _replies(hud,column:float,width:float,ordering:bool) -> void:
	var panel:PanelContainer = hud.panel
	# Leave all three ordinary rows in view at the largest text size.
	var preferred := _view.y*(COMPACT_CARD_LIMIT if _view.y<600. else CARD_LIMIT)
	hud.answers.fit(width,preferred)
	var anchor := _place_options(hud,column)
	if not anchor.is_finite() and _player.has_area():
		# A wide price or a long reply can straddle the player's head.
		# Try wrapping in the larger side column before reducing height.
		var column_width := floorf(maxf(_player.position.x,_view.x-_player.end.x)-MARGIN-CLEARANCE)
		if column_width>=MIN_COLUMN and column_width<width:
			hud.answers.fit(column_width,preferred)
			anchor = _place_options(hud,column)
	if ordering and not anchor.is_finite():
		# At a table a large server in the foreground can take up the
		# middle of the frame. A single dish fits in a narrow column.
		var left := minf(_player.position.x,_person.position.x)
		var right := _view.x-maxf(_player.end.x,_person.end.x)
		var open := clampf(maxf(left,right)-MARGIN-CLEARANCE,MIN_COLUMN,width)
		hud.answers.fit(open,preferred)
		anchor = _place_options(hud,column)
	if not anchor.is_finite():
		var x := clampf(column-width*.5,MARGIN,_view.x-MARGIN-width)
		var limit := _limits(hud,x,width)
		var headroom := maxf(_player.end.y,_person.end.y)
		hud.answers.fit(width,limit-headroom-REPLY_GAP)
		anchor = Vector2(x,limit-panel.size.y)
	panel.position = anchor.round()

func _place_options(hud,column:float) -> Vector2:
	var panel:PanelContainer = hud.panel
	var bottom := _view.y-minf(TARGET_FOOT,_view.y*.117)
	var at := column-panel.size.x*.5
	# A rounded edge must stay outside the protected face, even at
	# fractional UI scales. Check the actual pixel before accepting it.
	var positions := [at,floorf(_player.position.x-panel.size.x),ceilf(_player.end.x),
			(_view.x-panel.size.x)*.5,MARGIN,_view.x-MARGIN-panel.size.x]
	if _person.has_area():
		positions.append(floorf(_person.position.x-panel.size.x))
		positions.append(ceilf(_person.end.x))
	var best := INF
	var anchor := Vector2.INF
	for candidate:float in positions:
		var x := roundf(clampf(candidate,MARGIN,_view.x-MARGIN-panel.size.x))
		var end := _limits(hud,x,panel.size.x)
		var y := floorf(minf(bottom,end)-panel.size.y)
		var rect := Rect2(x,y,panel.size.x,panel.size.y)
		for face in [_player,_person]:
			if face.has_area() and rect.intersects(face):
				rect.position.y = maxf(rect.position.y,face.end.y+1.)
		if rect.end.y>end:
			continue
		var cost := absf(x-at)+absf(rect.end.y-bottom)*1.4
		if cost<best:
			anchor = rect.position
			best = cost
	return anchor

func _above(hud,px:int) -> bool:
	var point := Vector2(_person.get_center().x,_person.position.y)
	var width := floorf(minf(_view.x-2.*MARGIN,clampf(_view.x*WIDTH,512.,758.)))
	for trial in [width,minf(WIDE,_view.x-2.*MARGIN)]:
		var x := clampf(point.x-trial*.5,MARGIN,_view.x-trial-MARGIN)
		var lowest := minf(point.y-Card.TAIL,hud.panel.position.y-REPLY_GAP)
		if _player.has_area() and _player.position.x<x+trial and _player.end.x>x:
			# Card placement rounds to whole pixels. Round the upper bound down.
			lowest = minf(lowest,floorf(_player.position.y))
		var height := bubble.natural(trial,px)
		if lowest-height<SAFE_TOP or point.y-lowest>Card.TAIL*2.:
			continue
		bubble.measure(trial,px)
		bubble.above(Vector2(point.x,lowest+Card.TAIL),_view)
		return true
	return false

func _beside(hud,px:int) -> bool:
	var point := _person.get_center()
	var left := point.x>_view.x*.5 if not _player.has_area() else _player.get_center().x>point.x
	for side in [left,not left]:
		var x := _person.end.x+Card.TAIL
		var width := _person.position.x-Card.TAIL-MARGIN if side else _view.x-x-MARGIN
		width = floorf(minf(width,620.))
		if width<MIN_COLUMN:
			continue
		if side:
			x = _person.position.x-Card.TAIL-width
		var limit := _limits(hud,x,width)
		var replies:Rect2 = hud.panel.get_global_rect()
		if replies.end.x>x and replies.position.x<x+width:
			limit = minf(limit,replies.position.y-REPLY_GAP)
		if limit-SAFE_TOP<125.:
			continue
		bubble.measure(width,px,limit-SAFE_TOP)
		var top := clampf(point.y-bubble.size.y*.5,SAFE_TOP,limit-bubble.size.y)
		var rect := Rect2(x,top,width,bubble.size.y).grow_side(SIDE_TOP,Card.ABOVE_NAME)
		if _player.has_area() and rect.intersects(_player):
			continue
		bubble.point_from(point,Vector2(x,top))
		return true
	return false

# Start clear of the controls and try a shorter column alongside
# either chair before using the ordinary paged fallback. The badge
# above the price is part of the footprint too.
func _order_card(hud,px:int) -> bool:
	var limit:float = hud.panel.position.y-REPLY_GAP
	var wide := minf(_view.x-2.*MARGIN,READ_WIDTH)
	var avoid := [_player,_person,_party]
	for width:float in [wide]+ORDER_COLUMNS:
		if width>wide:
			continue
		var height := bubble.natural(width,px)
		if height>limit-SAFE_TOP:
			continue
		var size := Vector2(width,height+Card.ABOVE_NAME)
		for y:float in [SAFE_TOP,limit-height]:
			for x:float in [(_view.x-width)*.5,MARGIN,_view.x-MARGIN-width]:
				if _open(Vector2(x,y-Card.ABOVE_NAME),avoid,size):
					bubble.measure(width,px,limit-SAFE_TOP,false)
					bubble.set_place(Vector2(x,y))
					return true
	return false

func _reading(hud,px:int,person:=false) -> void:
	# A book, a chest, a quoted purchase or an off-camera service gets a
	# centred reading area, with no pointer aimed at the wrong character.
	var width := minf(_view.x-2.*MARGIN,READ_WIDTH)
	var limit:float = hud.panel.position.y-REPLY_GAP-SAFE_TOP
	bubble.measure(width,px,limit,person)
	var y := maxf(SAFE_TOP,SAFE_TOP+(limit-bubble.size.y)*.48)
	var at := Vector2((_view.x-width)*.5,y)
	if person:
		at.y = SAFE_TOP
		bubble.at_table(Vector2(_person.get_center().x,_person.position.y),at)
	else:
		bubble.set_place(at)

func _supper(hud,left:bool,compact:bool,px:int) -> void:
	var width := floorf(minf(_view.x*(TABLE_COMPACT_WIDTH if compact else TABLE_WIDTH),505.))
	var x := MARGIN if left else _view.x-MARGIN-width
	var max_y := _limits(hud,x,width)
	hud.answers.fit(width,minf(_view.y*CARD_LIMIT,max_y*.44))
	var limit:float = max_y-hud.panel.size.y-REPLY_GAP
	bubble.measure(width,px,limit-SAFE_TOP)
	var eyes := _person.get_center()
	var y := clampf(eyes.y-bubble.size.y*.57,SAFE_TOP,limit-bubble.size.y)
	bubble.at_table(Vector2(eyes.x,_person.position.y),Vector2(x,y))
	hud.panel.position = Vector2(x,y+bubble.size.y+REPLY_GAP).round()
