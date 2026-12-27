extends RefCounted
## The conversation camera moves first. Project from its final transform
## every frame, so a bubble never trails behind its speaker during a turn.
const Card := preload("res://room_3d/speech_card.gd")
const Shop := preload("res://room_3d/shop_catalog.gd")
const MARGIN := 28.0
const SAFE_TOP := 83.0
const EYES := 1.38
const FACE_RADIUS := .415
const REPLY_GAP := 15.0
const MIN_REPLY_WIDTH := 385.0
const TABLE_WIDTH := .354
const TABLE_COMPACT_WIDTH := .433
const CROWN := 1.98
const SHORT_LIMIT := 217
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

func build(hud) -> void:
	hud.add_child(greeting)
	greeting.build(hud,Label.new(),Label.new(),Label.new(),true)
	hud.add_child(bubble)
	bubble.build(hud,hud.nameplate,hud.role,hud.speech)

func hide() -> void:
	bubble.hide()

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
		if who in town.workers:
			return town.workers[who]
		if who in town.speakers:
			return town.speakers[who]
		if town.life and town.life.actors.has(who):
			return town.life.actors[who].npc
		if who in town.locals:
			return town.locals[who].npc
		if who=="toma":
			return town.schedule.walker.npc
	return null

func welcome(actor: Node3D, title: String, words: String, duration := WELCOME_TIME) -> void:
	_greeting_actor = actor
	_time = duration
	greeting.nameplate.text = title
	greeting.speech.text = words
	greeting.hide()

func _entry(room, hud, delta: float, view: Vector2) -> void:
	var zone: String = room.shop_id
	if zone.is_empty():
		zone = "street" if room.outside else "guild" if room.in_guild else "starling" if room.in_tavern else "lodging"
	if zone!=_zone:
		var entering := not _zone.is_empty() and zone in WELCOME
		_zone = zone
		_time = 0.0
		if entering:
			var line: Array = WELCOME[zone]
			welcome(_host(room),line[0],line[1])
	if hud.panel.visible or room.bag.is_open() or room.desk.panel.is_open() or (room.party and room.party.menu.is_open()):
		_time = 0.0
	if _time<=0.0 or not is_instance_valid(_greeting_actor) or not _greeting_actor.is_visible_in_tree():
		greeting.hide()
		return
	_time -= delta
	var lens: Camera3D = room.orbit.lens
	var point := _greeting_actor.global_position+Vector3.UP*CROWN
	var anchor := lens.unproject_position(point)
	if lens.is_position_behind(point) or not Rect2(Vector2.ZERO,view).has_point(anchor):
		greeting.hide()
		return
	var width := clampf(view.x*.34,310.,430.)
	greeting.measure(width,18 if view.x<1024 else 20)
	greeting.modulate.a = 1.0 if Settings.reduced_motion else smoothstep(0,FADE,_time)
	if anchor.y>SAFE_TOP+greeting.size.y+Card.TAIL:
		greeting.above(anchor,view)
	else:
		var after := anchor.x<view.x*.5
		var x := anchor.x+54 if after else anchor.x-width-54
		if x<MARGIN or x+width>view.x-MARGIN:
			greeting.hide()
			return
		greeting.point_from(anchor,Vector2(x,clampf(anchor.y,SAFE_TOP+10,view.y-greeting.size.y-MARGIN)))

func update(room, hud, delta: float) -> void:
	var view: Vector2 = hud.get_viewport().get_visible_rect().size
	_entry(room,hud,delta,view)
	if not hud.panel.visible or hud.papers.visible or hud.sky_dial.visible or hud.cloth.visible:
		return
	var actor := _speaker(room)
	var lens: Camera3D = room.orbit.lens
	var eyes := Vector2.INF
	var head := Vector2.INF
	if actor and not lens.is_position_behind(actor.global_position):
		eyes = lens.unproject_position(actor.global_position+Vector3.UP*EYES)
		head = lens.unproject_position(actor.global_position+Vector3.UP*CROWN)
	var player := lens.unproject_position(room.actor.position+Vector3.UP*EYES)
	var spoken: bool = eyes.is_finite() and hud.speech.text.length()<=SHORT_LIMIT
	var left := not spoken or eyes.x>view.x*.5
	# Keep the replies on the emptier side when both faces are near centre.
	if spoken and absf(eyes.x-view.x*.5)<view.x*.105:
		left = player.x>=eyes.x
	var width := clampf(view.x*.356,335.,505.)
	var compact := view.y<600 or view.x<1024
	var panel: PanelContainer = hud.panel
	if room.town.chatting==room.Story.After.TABLE and spoken:
		_supper(panel,view,eyes,head,room.town.supper.table==0,compact)
		return
	var single: bool = hud.choices.is_empty() and not hud.shop.visible
	var actions_width := 0. if single else minf(width,view.x*.445)
	var gap := 0.
	var room_on_side := 0.
	if spoken:
		# Reserve the actual on-screen half-width of this speaker's head.
		# In a close shot the tail can otherwise end over their cheek or eye.
		var cheek := lens.unproject_position(actor.global_position+Vector3.UP*EYES+lens.global_basis.x*FACE_RADIUS)
		gap = maxf(Card.TAIL+absf(cheek.x-eyes.x),clampf(view.x*.053,49.,88.))
		room_on_side = (eyes.x if left else view.x-eyes.x)-gap-MARGIN
		if room_on_side>=MIN_REPLY_WIDTH:
			actions_width = minf(actions_width,room_on_side)
	panel.size = Vector2(actions_width,0)
	panel.position = Vector2(MARGIN if left else view.x-MARGIN-panel.size.x,view.y-MARGIN-panel.size.y).round()
	if not spoken:
		_reading(panel,view,compact)
		return
	var font := 19 if compact else 23
	var available := panel.position.y-MARGIN-SAFE_TOP
	bubble.measure(clampf(room_on_side,view.x*.29,width),font)
	# Above a small figure in a wide shot, beside a close-up. The tail has
	# a fixed length so a character walking off screen cannot point elsewhere.
	if head.y-bubble.size.y-Card.TAIL>SAFE_TOP and head.y<panel.position.y:
		bubble.above(head,view)
	elif room_on_side>=bubble.size.x-1.0 and bubble.size.y<=available:
		var x := eyes.x-gap-bubble.size.x if left else eyes.x+gap
		var y := clampf(eyes.y-bubble.size.y*.61,SAFE_TOP,panel.position.y-MARGIN-bubble.size.y)
		bubble.point_from(eyes,Vector2(x,y))
		# Keep short replies and the close prompt just under the speaker's
		# words. Leave a wide list at the foot of the view if space is tight.
		if room_on_side>=panel.size.x:
			panel.position = Vector2(clampf(x,MARGIN,view.x-MARGIN-panel.size.x),
					bubble.position.y+bubble.size.y+REPLY_GAP).round()
	else:
		_reading(panel,view,compact)

func _reading(panel: PanelContainer, view: Vector2, compact: bool) -> void:
	# At enlarged UI scale use two separate columns. The reader can see
	# the whole text, every price and the balance without scrolling.
	var gap := 21.0
	if view.y<610 or panel.size.y>view.y*.42:
		panel.position.x = view.x-panel.size.x-MARGIN
		bubble.measure(view.x-panel.size.x-MARGIN*2-gap,18 if compact else 21)
		bubble.set_place(Vector2(MARGIN,maxf(SAFE_TOP,view.y-bubble.size.y-MARGIN)))
		return
	bubble.measure(minf(view.x-2*MARGIN,704.),20 if compact else 23)
	var available := view.y-panel.size.y-MARGIN*2-gap
	panel.position.x = (view.x-panel.size.x)*.5
	bubble.set_place(Vector2((view.x-bubble.size.x)*.5,maxf(SAFE_TOP,available-bubble.size.y)))

# At the evening table two people share the same conversation.
# Leave both faces open as the speaker changes, even with enlarged text.
func _supper(panel: PanelContainer, view: Vector2, eyes: Vector2, head: Vector2, left: bool, compact: bool) -> void:
	var width := minf(view.x*(TABLE_COMPACT_WIDTH if compact else TABLE_WIDTH),505.)
	var x := MARGIN if left else view.x-MARGIN-width
	panel.size = Vector2(width,0)
	bubble.measure(width,18 if compact else 23)
	var total := bubble.size.y+REPLY_GAP+panel.size.y
	var y := clampf(eyes.y-bubble.size.y*.57,SAFE_TOP,maxf(SAFE_TOP,view.y-total-MARGIN))
	bubble.at_table(Vector2(eyes.x,head.y),Vector2(x,y))
	panel.position = Vector2(x,y+bubble.size.y+REPLY_GAP).round()
