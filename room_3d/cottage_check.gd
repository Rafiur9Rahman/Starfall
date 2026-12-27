extends "res://room_3d/town_check.gd"
## State boundaries and review views. The separate homewalk route uses only
## pad events from the real title screen. Here the fixture can fill a bag,
## move a clock and seat a visitor in just the wrong spot.
const Title := preload("res://room_3d/cottage_book.gd")
const Floor := Title.Plan
const ID := "clover"
const AT := Story.Shops.DOORS.clover
const INSIDE := Story.Shops.ORIGINS.clover
const WAY := "Clover Row  ·  Homes"
const BOX := ["apple","shell","lavender","print","nuts","posy","biscuit","pear","orange","loaf","satchel","pin"]
const ENCLOSED := {"table":[6,0,0],"books":[9,2,0],"rush":[3,0,0],"linen":[3,5,0],"light":[3,3,0],"fern":[3,8,0]}
const CORNER := Vector2(4.5,3.5)
const CORNER_SEAT := {"rush":[10,6,0],"books":[7,8,0]}
const SCREENED := {"rush":[6,6,0],"fern":[3,6,0],"light":[9,6,0]}
const BY_DOOR := {"rush":[3,8,3],"linen":[3,5,3],"table":[6,7,1]}
const EXIT_POINT := INSIDE+Floor.ENTRY
const DAY := 12
var book: Title
var desk
var story
var interior
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(5)
	desk = room.desk
	book = room.housing.book
	interior = room.housing.view
	story = room.story
	if capture:
		await _pictures()
	else:
		_boundaries()
		_earning_a_key()
		_visitors()
		_paths()
		_metrics()
		await _street()
		await _seat_access()
		await _inside()
		await _checkout()
		await _recovery()
		await _four_sills()
		room.guild.place(room,story,true,Story.Shops.ORIGINS.quill+Story.Shops.EXIT+Vector3.FORWARD*1.6,false,"quill")
		await street_preview("quill",1)
		_together()
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("COTTAGE failures: ",errors)
	get_tree().quit(int(errors>0))

func _boundaries() -> void:
	var fresh := Title.new()
	var s := Story.new()
	s.coins = 0
	for buy in [false,true]:
		verify(not fresh.claim("host",ID,s,DAY,buy) and not fresh.records and s.coins==0,"empty wallet cannot claim "+str(buy))
	s.coins = Title.RENT
	verify(fresh.claim("host",ID,s,DAY,false) and s.coins==0,"exact lease balance")
	verify(not fresh.claim("host",ID,s,DAY,false) and not fresh.purchase("host",ID,s,"light"),"no repeated payment or loan")
	s.coins = Title.PRICE
	verify(not fresh.claim("host","poppy",s,DAY,true) and not fresh.claim("else",ID,s,DAY,true),"one key per person and address")
	verify(fresh.claim("host",ID,s,DAY,true) and s.coins==Title.RENT,"rent paid in full towards purchase")
	verify(not fresh.claim("host",ID,s,DAY,true) and fresh.expire(Title.Clock.MAX_DAY*Title.Clock.DAY_SECONDS).is_empty(),"permanent title and no second charge")
	verify(not fresh.purchase("host",ID,s,"rush") and fresh.purchase("host",ID,s,"light") and not fresh.purchase("host",ID,s,"light"),"no duplicate furniture")
	var rec: Dictionary = fresh.records.host
	for bad in [[0,2,0],[6,-8,0],[-7,-6,1],[11,0,0],[4,2,4],[3,-1,.1],[-3,4,0]]:
		verify(fresh.arrange("host",ID,"light",bad,[],[])!="" and rec.layout==Floor.FIRST,"reject blocked or invalid square "+str(bad))
	verify(fresh.arrange("host",ID,"light",[6,2,0],[Vector2(3,1)],[])!="","cannot place on another visitor")
	verify(fresh.arrange("host",ID,"rush",[],[],["rush"])!="","cannot store an occupied seat")
	verify(not fresh.arrange("host",ID,"rush",[-9,5,2],[],[]),"move a free chair")
	verify(fresh.arrange("host",ID,"undo",[],[],["rush"])!="","undo checks the seated visitor")
	verify(not fresh.arrange("host",ID,"undo",[],[],[]) and rec.layout==Floor.FIRST,"undo after standing")
	verify(fresh.arrange("host",ID,"undo",[],[],[])!="","undo cannot rewind a payment")
	verify(Title.valid(JSON.parse_string(JSON.stringify(fresh.records))),"JSON round trip preserves quantities")
	for field in ["until","credit","layout","pieces","previous","guests","display"]:
		var invalid := fresh.records.duplicate(true)
		invalid.host[field] = ["rush","rush"] if field=="pieces" else null
		verify(not Title.valid(invalid),"reject damaged "+field)
	var fake_rent := fresh.records.duplicate(true)
	fake_rent.host.until = DAY+Title.NIGHTS
	fake_rent.host.credit = 0
	verify(not Title.valid(fake_rent),"an occupied house needs a payment")
	var duplicate := fresh.records.duplicate(true)
	duplicate.guest = duplicate.host.duplicate(true)
	verify(not Title.valid(duplicate,{"host":true,"guest":true}),"reject two titles for one house")

func _earning_a_key() -> void:
	# Exercise the existing gather and counter prices. The bag and farm
	# checks cover reaching those vendors and observing pickup cooldowns.
	var ledger := Title.new()
	var neighbour := Story.new()
	neighbour.coins = 0
	const BATCH := 5
	var day := DAY
	for i in Title.PRICE/Title.RENT:
		for shell in BATCH:
			neighbour.inventory_action("gather","shell")
			neighbour.inventory_action("sell","shell",Story.TOMA)
		var left := ledger.price("host")
		var last := left==Title.RENT
		if last:
			verify(not ledger.claim("host",ID,neighbour,day,false),"the last six Silver cannot go on another rental")
		verify(neighbour.coins==Title.RENT and neighbour.bag.is_empty() and
				ledger.claim("host",ID,neighbour,day,last) and neighbour.coins==0 and ledger.price("host")==left-Title.RENT,
				"five sea shells pay for two nights or the last share of the deed on day "+str(day))
		day += Title.NIGHTS
		ledger.expire(day*Title.Clock.DAY_SECONDS)
		ledger.restore(JSON.parse_string(JSON.stringify(ledger.records)))
	verify(ledger.access("host",ID)==Title.OWNER and ledger.price("host")==0 and
			Title.valid(ledger.records),"sales from zero to a permanent key across checkouts and reloads")

func _visitors() -> void:
	var ledger := Title.new()
	var owner := Story.new()
	var s := Story.new()
	var names := ["host","first","next","last"]
	var roster := {}
	for i in names.size():
		roster[names[i]] = true
		verify(ledger.claim(names[i],Floor.IDS[i],owner if not i else Story.new(),DAY,true),"four independent properties "+str(i))
	verify(ledger.access("first",ID)==Title.PRIVATE and not ledger.view("first",false)[ID].has("layout"),"private interiors stay off other players’ menus")
	verify(ledger.invite("host",ID,"first",Title.VISIT) and not ledger.invite("first",ID,"next",Title.HELP),"only owner invites")
	verify(ledger.arrange("first",ID,"rush",[],[],[])!="","visitors cannot pack")
	verify(ledger.invite("host",ID,"first",Title.HELP) and not ledger.arrange("first",ID,"rush",[],[],[]),"helpers can arrange")
	verify(not ledger.purchase("first",ID,s,"books") and s.coins==Title.Money.START,"helpers cannot spend the owner’s Coin")
	owner.bag = {"bell_brass":1}
	verify(ledger.display("host",owner,"bell_brass") and not owner.bag,"one real find leaves the bag")
	verify(not ledger.display("host",owner,"bell_brass") and not ledger.display("first",s,""),"no second use or theft")
	var restored := Title.new()
	restored.restore(JSON.parse_string(JSON.stringify(ledger.records)))
	verify(Title.valid(restored.records,roster) and restored.access("first",ID)==Title.HELP,"helper identity survives JSON and admission order")
	verify(not str(restored.view("first",false)).contains("guests"),"no ACL or offline player keys in public packet")
	for item in BOX:
		owner.bag[item] = 1
	verify(not restored.display("host",owner,"") and restored.records.host.display=="bell_brass","full bag keeps the find on the mantel")
	owner.bag.erase("shell")
	verify(restored.display("host",owner,"") and not restored.display("host",owner,"") and owner.bag.bell_brass==1,"one return from the mantel")
	verify(restored.invite("host",ID,"",Title.PRIVATE) and restored.access("first",ID)==Title.PRIVATE,"recall offline keys")

func _paths() -> void:
	# Standing on the far side of this barrier fits physically. The only
	# corridor out goes through the last piece, which must be refused.
	var blocked := Floor.obstruction(ENCLOSED,[CORNER])
	verify(blocked=="Keep a path open for everyone" and not Floor.obstruction(ENCLOSED),"do not surround a visitor with furniture")
	var suggestions := Floor.FIRST.merged(Floor.SUGGEST,true)
	verify(not Floor.obstruction(suggestions),"all six suggested places can be used together")
	var boxes := {}
	for item in suggestions:
		boxes[item] = Floor.footprint(item,suggestions[item])
	var seen := Floor._reachable(boxes)
	var leaks := 0
	for x in range(-Floor.REACH.x,Floor.REACH.x+1):
		for z in range(-Floor.REACH.y,Floor.REACH.y+1):
			var p := Vector2(x,z)*Floor.STEP
			if Floor._connected(p,seen) and not Floor._clear(p,boxes):
				leaks += 1
	verify(leaks==0 and Floor._connected(Vector2.ZERO,seen),"floor grid respects every occupied footprint")

func _metrics() -> void:
	var ledger := Title.new()
	var players := {}
	for id in Floor.IDS:
		ledger.claim(id,id,Story.new(),DAY,true)
		players[id] = true
	var start := Time.get_ticks_usec()
	for i in 20:
		if not Title.valid(ledger.records,players):
			verify(false,"benchmark valid private floor")
			break
	print("COTTAGE four occupied homes   ·   mean full validation %.3f ms"%[(Time.get_ticks_usec()-start)/20000.])

func _street() -> void:
	# Home payments don't change a carried inn key or tomorrow's breakfast.
	story.room_key = Story.KeyState.CARRIED
	story.last_breakfast = room.world_time.day
	story.chest = {"apple":7}
	room._travel(true,false)
	room.set_view_distance(0,false)
	room.set_entry_guidance(false,false)
	room.set_camera_assist(false,false)
	await _position(AT+Story.Shops.LANDING)
	verify(room.town.nearest()==ID and room.atlas.places[WAY].is_equal_approx(Vector2(42,140.85)),"Clover Row maps to the actual latch")
	var fruit: Vector2 = room.forage.picking_point("apple",room.atlas.places[WAY],room.atlas.routes)
	verify(fruit.distance_to(room.atlas.places[WAY])<6.,"a hungry neighbour can pin fresh fruit along the flower bed")
	await _position(room.town.Layout.base(fruit))
	verify(room.forage.nearest(room)=="apple" and room.town.nearest()=="","the pick-up is outside the latch and on clear paving")
	await _position(AT+Story.Shops.LANDING)
	var yaw: float = room.orbit.yaw
	var before: int = story.coins
	var serial: int = desk.sequence
	await press(KEY_M)
	desk.start(0)
	verify(room.atlas.visible and not desk.panel.is_open() and not desk.pending,"map keeps focus over a delayed lease offer")
	await press(KEY_ESCAPE)
	await press(KEY_I)
	desk.start(0)
	verify(room.bag.is_open() and not desk.panel.is_open() and not desk.pending,"Item Box declines a delayed lease offer")
	await press(KEY_ESCAPE)
	verify(desk.sequence==serial+2 and not room.bag.is_open() and story.coins==before and not book.records,"both slips returned unused")
	await press(KEY_E)
	verify(desk.panel.is_open() and not room.portal.opening,"unclaimed door offers terms only")
	var initial: int = story.coins
	var slip: int = desk.panel.ticket
	desk.choose(0,slip,99,Vector3i.ZERO)
	verify(not desk.pending and story.coins==initial,"out-of-range choice closes without charging")
	await press(KEY_E)
	await press(KEY_E)
	var token: int = desk.panel.ticket
	story.coins -= 1
	desk.choose(0,token,0,Vector3i.ZERO)
	verify(not desk.pending and not book.records,"reject a stale balance")
	story.coins = initial
	await press(KEY_E)
	await _click(desk.panel.options[0])
	verify(desk.panel.page_name=="quote","mouse opens exact lease details")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	verify(not desk.pending and story.coins==initial,"Escape leaves the price uncharged")
	await press(KEY_E)
	await press(KEY_E)
	token = desk.panel.ticket
	var baseline := FileAccess.get_file_as_bytes(temp_path)
	room.save_path = temp_path+"/missing"
	await press(KEY_E)
	verify(room.hud.save_warning.is_visible_in_tree() and FileAccess.get_file_as_bytes(temp_path)==baseline,
		"the success toast cannot hide a failed lease save")
	room.save_path = temp_path
	room._save()
	verify(not room.hud.save_warning.visible and JSON.parse_string(FileAccess.get_file_as_string(temp_path)).homes.host.id==ID,
		"retry writes the lease and clears the warning")
	desk.choose(0,token,0,Vector3i.ZERO)
	verify(book.access("host",ID)==Title.OWNER and story.coins==initial-Title.RENT,"replaying a lease slip does nothing")
	await press(KEY_F)
	verify(desk.panel.page_name=="root" and desk.panel.options.size()==1,"read your own plaque without paying or opening")
	await press(KEY_ESCAPE)
	await press(KEY_E)
	await frames(36)
	verify(is_equal_approx(yaw,room.orbit.yaw) and not room.orbit.assist_outdoors,"manual entry does not turn camera")
	room.portal.reset(room)
	room.set_entry_guidance(true,false)
	await through_public_door()
	verify(room.shop_id==ID and room._free(room.actor.position) and interior.room_set.visible,"enter a furnished home")
	verify(room.atlas.location(room)==room.atlas.places[WAY],"indoor map stays on the home street")

func _furnish(layout: Dictionary, point: Vector3) -> void:
	verify(not Floor.obstruction(layout),"valid furnishing "+str(layout.rush))
	book.records.host.layout = layout.duplicate(true)
	room.housing._publish(ID)
	await _position(INSIDE+point)
	verify(room.nearest_chair()==interior.anchors[ID].rush.node and room._free(room.actor.position),
		"beside the rush chair at "+str(point))

# Use the actual interact button. Direct calls to _stand alone wouldn't
# catch the door taking precedence or a shortcut through the chair back.
func _seat_access() -> void:
	const SETTLE := 65
	var original: Dictionary = book.records.duplicate(true)
	book.records.host.pieces = Floor.PIECES.keys()
	await _furnish(CORNER_SEAT,Vector3(3.93,0,3))
	await press(KEY_E)
	await frames(SETTLE)
	verify(room.sit_amount==1. and "Stand up" in room.housing.guide()[1],"seat from the connected side of the cabinet")
	await press(KEY_E)
	await frames(SETTLE)
	var spot: Vector3 = room.actor.position-INSIDE
	verify(not room.occupied and not Floor.obstruction(CORNER_SEAT,[Vector2(spot.x,spot.z)]),"stand on the aisle side")
	Input.action_press(&"move_left")
	await frames(120)
	Input.action_release(&"move_left")
	verify(room.actor.position.x<INSIDE.x,"walk out past the cabinet")
	await _furnish(SCREENED,Vector3(3,0,1.9))
	var old: Vector3 = room.actor.position
	await press(KEY_E)
	await frames(SETTLE)
	verify(not room.occupied and room.actor.position.is_equal_approx(old),"never walk through a blocked chair back")
	await _furnish(SCREENED,Vector3(3,0,4.07))
	await press(KEY_E)
	await frames(SETTLE)
	verify(room.sit_amount==1.,"the free front approach still works")
	await press(KEY_E)
	await frames(SETTLE)
	await _furnish(BY_DOOR,Vector3(.495,0,4))
	await pad_button(JOY_BUTTON_A,true)
	await pad_button(JOY_BUTTON_A,false)
	await frames(SETTLE)
	verify(not room.portal.opening and room.sit_amount==1.,"chair beside the mat gets the sit prompt and button")
	await press(KEY_E)
	await frames(SETTLE)
	for side in [-1,1]:
		var layout := {"rush":[side*3,8,0],"table":[side*7,8,2]}
		await _furnish(layout,Vector3(side*.435,0,4.18))
		await press(KEY_E)
		await frames(SETTLE)
		verify(room.sit_amount==1. and not room.portal.opening,"arm beside the door "+str(side))
		await press(KEY_E)
		await frames(SETTLE)
		verify(room.shops.target(room)=="seat" and not room.occupied,"same chair has priority after standing "+str(side))
	await _position(INSIDE+Vector3.BACK*3.6)
	await press(KEY_E)
	verify(room.portal.opening and not room.occupied,"the middle of the mat keeps the latch")
	room.portal.reset(room)
	room.housing.restore(original)

func _inside() -> void:
	for item in Floor.SEATS:
		var slot: Dictionary = interior.anchors[ID][item]
		verify(slot.body.collision_layer==room.FURNITURE_LAYER and not room._free(slot.node.global_position),"chair collision "+item)
		verify(interior.models[item].is_visible_in_tree() and not interior.anchors.mallow[item].node.is_visible_in_tree(),"one rendered chair "+item)
	await _position(INSIDE+Vector3(0,0,.42))
	await press(KEY_F)
	var headings := desk.panel.page.find_children("*","Label",true,false) as Array
	verify(headings.any(func(l): return l.text.begins_with("Your lease")),"distinguish a lease from a permanent deed in the book")
	await press(KEY_E)
	await press(KEY_E)
	verify(desk.panel.item=="rush" and interior.ghost.visible,"F opens the cottage book and E reaches the editor")
	var lens: Camera3D = room.orbit.lens
	var pose := lens.transform
	var zoom: float = room.orbit.desired_distance
	key_event(KEY_TAB,true)
	await frames(2)
	var above: Camera3D = interior.overview
	verify(get_viewport().get_camera_3d()==above and not desk.panel.page.visible and interior.ghost.visible and not interior.models.rush.visible,"hold Tab for one local preview above the room")
	var framed := 0
	for x in [-1,1]:
		for z in [-1,1]:
			var corner := INSIDE+Vector3(x*Floor.SIZE.x,0,z*Floor.SIZE.y)*.5
			if above.get_viewport().get_visible_rect().has_point(above.unproject_position(corner)):
				framed += 1
	verify(framed==4,"all four corners fit the overhead view")
	await press(KEY_R)
	await press(KEY_S)
	await press(KEY_E)
	verify(above.current and desk.panel.cursor==Vector3i(-9,5,2) and book.records.host.layout==Floor.FIRST,"turn and move while looking down, release before placing")
	await press(KEY_W)
	for i in 3:
		await press(KEY_R)
	key_event(KEY_TAB,false)
	await frames(2)
	verify(lens.current and lens.transform==pose and room.orbit.desired_distance==zoom and desk.panel.item=="rush","release restores the exact walking lens and editor")
	for held in [true,false]:
		var right := InputEventMouseButton.new()
		right.button_index = MOUSE_BUTTON_RIGHT
		right.pressed = held
		get_viewport().push_input(right,true)
		await frames(2)
		verify(above.current==held and lens.current!=held and desk.panel.page.visible!=held,"right mouse hold "+str(held))
	for i in 9:
		await press(KEY_D)
	await press(KEY_E)
	verify(desk.panel.place_button.disabled and "aisle" in desk.panel.status.text and book.records.host.layout==Floor.FIRST,"invalid preview gives a specific reason and stays local")
	await _click(desk.panel.floorplan,Vector2(3,0))
	await press(KEY_R)
	verify(desk.panel.cursor==Vector3i(6,0,2) and not desk.panel.place_button.disabled,"mouse positions a chair and R rotates it")
	await _click(desk.panel.place_button)
	verify(book.records.host.layout.rush==[6,0,2] and interior.models.rush.visible and not interior.ghost.visible,"mouse commits only the previewed placement")
	var token: int = desk.panel.ticket
	desk.choose(0,token,0,Vector3i.ZERO)
	desk.choose(0,desk.panel.ticket,0,Vector3i(0,0,0))
	verify(book.records.host.layout.rush==[6,0,2],"host rejects forged doorway placement")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	story.bag = {"bell_brass":1}
	await press(KEY_F)
	await press(KEY_DOWN)
	await press(KEY_E)
	await press(KEY_E)
	verify(book.records.host.display=="bell_brass" and interior.trophies.bell_brass.is_visible_in_tree() and not story.bag,"hang and show a real bell fragment")
	await press(KEY_ESCAPE)
	verify(story.room_key==Story.KeyState.CARRIED and story.last_breakfast==1 and story.chest.apple==7 and not story.checkout_due,"independent luggage, breakfast and inn key")
	await frames(164)
	verify(room.town.stream.active.is_empty() and not room._free(INSIDE+Floor.BED),"outdoor art unloaded, indoor bed still solid")
	await _position(INSIDE+Vector3.BACK*3.48)
	for distance in room.town.stream.FAR_METRES.size():
		await street_preview(ID,distance)

func _checkout() -> void:
	var old := Story.new()
	room._save()
	verify(old.restore(temp_path)=="" and not old.save_locked,"solo checkpoint readable")
	verify(old.shop_id==ID and old.saved_homes.host.display=="bell_brass" and not old.bag.has("bell_brass"),"restart in a furnished home with no duplicate")
	var coins: int = story.coins
	var end: int = book.records.host.until
	for item in BOX:
		story.bag[item] = 1
	room.world_time.day = end
	room.world_time.seconds = Title.CHECKOUT*Title.Clock.HOUR_SECONDS-.5
	room.housing.advance()
	verify(room.shop_id==ID and book.access("host",ID)==Title.OWNER,"lease valid up to checkout")
	room.world_time.seconds += .5
	room.housing.advance()
	verify(room.outside and not book.tenants and story.coins==coins and story.bag.size()==BOX.size(),"expiry ejects safely without debt")
	verify(book.records.host.layout.rush==[6,0,2] and book.records.host.display=="bell_brass","full bag at expiry keeps every item")
	room.housing.resume(room,story,"host",EXIT_POINT,false,ID)
	verify(room.outside and room.actor.position.is_equal_approx(AT+Story.Shops.LANDING),"old room record cannot unlock an expired house")
	verify(book.claim("host","mallow",story,end,true) and book.records.host.display=="bell_brass" and book.records.host.layout.rush==[6,0,2],"credit and packed furniture follow a move")
	room.housing._publish("mallow")
	room.housing.resume(room,story,"host",Story.Shops.ORIGINS.mallow+Vector3.RIGHT*3,false,"mallow")
	verify(room.actor.position==Story.Shops.ORIGINS.mallow+Floor.ENTRY,"resume in clear entry if a chair occupies the old spot")
	await press(KEY_M)
	var label := "Home  ·  Mallow"
	verify(room.atlas.visible and room.atlas.titles.front()==label and room.atlas.places[label].is_equal_approx(Vector2(66,140.85)),"personal home pin follows a change of address")
	await press(KEY_ESCAPE)
	# A helper can move furniture while a guest is offline. A collision
	# test alone would allow that guest to resume behind a row of pieces.
	var origin: Vector3 = Story.Shops.ORIGINS.mallow
	var guest_spot := origin+Vector3(CORNER.x,0,CORNER.y)
	var open_spot := origin+Vector3.FORWARD
	var before := book.records.duplicate(true)
	var owner: Dictionary = book.records.host
	owner.pieces = Floor.PIECES.keys()
	owner.layout = ENCLOSED.duplicate(true)
	verify(book.invite("host","mallow","guest",Title.VISIT),"lend a visitor key before rejoining")
	room.housing._publish("mallow")
	await frames(2)
	verify(room._free(guest_spot),"the returning guest fits beyond the barrier")
	room.housing.resume(room,story,"guest",guest_spot,false,"mallow")
	verify(room.actor.position==origin+Floor.ENTRY,"a visitor resumes by the door if the old route out is closed")
	room.housing.resume(room,story,"guest",open_spot,false,"mallow")
	verify(room.actor.position==open_spot,"a still reachable indoor checkpoint stays exact")
	room.housing.restore(before)

func _recovery() -> void:
	var buyer := Story.new()
	var path := temp_path+".title"
	buyer.saved_homes = book.records.duplicate(true)
	verify(buyer.save(path)==OK and buyer.save(path)==OK,"two property saves")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.homes.host.layout.table = [0,0,0]
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var other := Story.new()
	other.restore(path)
	verify(other.recovered and not other.save_locked and other.saved_homes.host.display=="bell_brass","bad floor recovers the complete prior title, not empty storage")

func _four_sills() -> void:
	# Start each case on the path. Use the actual latch and walk across
	# both sills. Try manual and assisted framing at both zoom limits.
	room.guild.place(room,story,false,Vector3.INF,false,room.shop_id)
	room.housing.restore({})
	story.coins = Title.Money.START
	for i in Floor.IDS.size():
		var id: String = Floor.IDS[i]
		var street: Vector3 = Story.Shops.DOORS[id]+Story.Shops.landing(id)
		var origin: Vector3 = Story.Shops.ORIGINS[id]
		var guided := i%2==1
		var close := i<2
		var zoom: float = room.orbit.MIN_DISTANCE if close else room.orbit.MAX_DISTANCE
		room.set_camera_assist(guided,false)
		room.set_entry_guidance(guided,false)
		room.set_view_distance(0 if close else 2,false)
		await _position(street,0.,24.,zoom)
		verify(room.town.nearest()==id and room._free(room.actor.position),id+" clear front path")
		for j in 3:
			await press(KEY_E)
		verify(book.access("host",id)==Title.OWNER and story.coins==Title.Money.START-(i+1)*Title.RENT,id+" one payment")
		await through_public_door()
		verify(room.shop_id==id and interior.shown==id and room._free(room.actor.position),id+" right interior")
		verify(room.orbit.assist_outdoors==guided and is_equal_approx(room.orbit.desired_distance,zoom),id+" keeps the chosen zoom on entry")
		verify(interior.models.rush.get_parent()==interior.anchors[id].rush.node and
				interior.models.rush.is_visible_in_tree(),id+" the chair follows its own anchor")
		var yaw: float = room.orbit.yaw
		await right_stick(JOY_AXIS_RIGHT_X,1.)
		await frames(26)
		await right_stick(JOY_AXIS_RIGHT_X,0.)
		verify(absf(angle_difference(yaw,room.orbit.yaw))>.15,id+" free look")
		await press(KEY_F)
		await press(KEY_E)
		await press(KEY_E)
		await pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
		verify(interior.overview.current and interior.overview.global_position.x==origin.x,id+" the overhead view follows the visit")
		await pad_button(JOY_BUTTON_B,true)
		await pad_button(JOY_BUTTON_B,false)
		await pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
		verify(room.orbit.lens.current and book.records.host.layout==Floor.FIRST,id+" B cancels without a change")
		await press(KEY_ESCAPE)
		await press(KEY_ESCAPE)
		await _position(origin+Floor.EXIT+Vector3.FORWARD*1.5,PI,24.,zoom)
		if guided:
			await wheel(MOUSE_BUTTON_WHEEL_DOWN if close else MOUSE_BUTTON_WHEEL_UP)
			verify(room.orbit.desired_distance!=zoom,id+" a deliberate indoor zoom")
			zoom = room.orbit.desired_distance
		await through_public_door()
		verify(room.outside and room.actor.position.distance_to(street)<1. and not interior.room_set.visible,id+" on the original mat")
		verify(is_equal_approx(room.orbit.desired_distance,zoom) and room.orbit.assist_outdoors==guided,id+" keeps the last zoom on exit")
		book.pack(id)
		room.housing._publish(id)

func _click(control: Control, offset := Vector2.ZERO) -> void:
	var where: Vector2 = control.get_global_rect().get_center()+offset*desk.panel.page.scale*desk.panel.floorplan.UNIT if control==desk.panel.floorplan else control.get_global_rect().get_center()
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = where
		event.global_position = where
		get_viewport().push_input(event,true)
		await frames(2)

func _position(at: Vector3, yaw := 0., pitch := 24., distance := 9.45) -> void:
	room.actor.position = at
	room.actor.rotation.y = PI+yaw
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = yaw
	room.orbit.pitch = deg_to_rad(pitch)
	room.orbit.pan_time = room.orbit.PAN_TIME
	room.orbit.desired_distance = distance
	room.orbit.distance = distance
	room.orbit._frame(1.)
	await frames(5)

func _photo(label: String) -> void:
	# With --disable-render-loop render just the inspection frames on
	# slow software displays. Simulation steps still run at 60 Hz.
	if "--still" in OS.get_cmdline_user_args():
		RenderingServer.force_draw(false)
		var image := get_viewport().get_texture().get_image()
		verify(image.save_png("user://"+label+".png")==OK,"saved "+label+" "+str(image.get_size()))
	else:
		await shot(label)

# Use four real host bodies, replacing only the outgoing RPCs. The
# socket test exercises the paired receipts during a live eviction.
class CheckoutHost extends "res://room_3d/party.gd":
	var sent := 0
	var dismissed := []
	func send_homes() -> void:
		sent += 1
	func send_counter(number: int, page: Dictionary) -> void:
		if page.has("notice"):
			dismissed.append(number)

func _together() -> void:
	var host := CheckoutHost.new()
	var save := host.progress.store
	save.path = temp_path+".checkout"
	room.party = host
	room.add_child(host)
	host.build(room)
	host.hosting = true
	verify(host.progress.open(room)==OK,"fresh four-key world")
	host._start(0)
	var sky = room.world_time
	sky.day = DAY+Title.NIGHTS
	sky.seconds = Title.CHECKOUT*Title.Clock.HOUR_SECONDS-1.
	for i in Floor.IDS.size():
		var id: String = Floor.IDS[i]
		var key := "host" if i==0 else ("visitor%d"%i).sha256_text()
		if i:
			host.play.add_member(i,room.Looks.preset(i))
		host.progress.arrive(host,i,key)
		var visitor = host.play.members[i]
		visitor.story.coins = Title.RENT
		verify(book.claim(key,id,visitor.story,DAY,false),"last night at "+id)
		room.housing._publish(id)
		room.housing.resume(visitor.body,visitor.story,key,Vector3.INF,false,id)
		desk.start(i)
	verify(desk.pending.size()==Floor.IDS.size() and host.progress.save(host)==OK,"four open books one second before checkout")
	var before := FileAccess.get_file_as_bytes(save.path)
	var old: Dictionary = room.housing.revisions.duplicate()
	host.sent = 0
	sky.seconds += 1.
	room.housing.advance()
	verify(host.sent==1 and not book.tenants and not interior.lots,"one housing update for all four leases")
	verify(not desk.pending and not desk.panel.is_open() and host.dismissed.size()==Floor.IDS.size()-1,"all live books returned")
	verify(FileAccess.get_file_as_bytes(save.path+".bak")==before,"one rotation preserves the pre-checkout backup")
	var after: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.path))
	for i in Floor.IDS.size():
		var id: String = Floor.IDS[i]
		var key := host.progress.identity(i)
		var saved: Dictionary = after.players[key].story
		verify(saved.outside and not saved.shop_id and not saved.coins and not after.homes[key].id
			and after.homes[key].credit==Title.RENT and host.play.members[i].body.outside
			and room.housing.revision(id)==old[id]+1,"checkout and credit saved together at "+id)
	host.shutdown()

func _pictures() -> void:
	room._travel(true,false)
	room.world_time.seconds = 15.7*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await _position(AT+Vector3.BACK*6.3,-.38,16.,9.9)
	await frames(55)
	await _photo("quay")
	await _position(AT+Story.Shops.LANDING,0,15.,7.8)
	await _photo("porch")
	await press(KEY_E)
	await _photo("latch")
	await press(KEY_E)
	await _photo("terms")
	await press(KEY_E)
	for id in ["light","fern","books"]:
		book.purchase("host",ID,story,id)
		book.arrange("host",ID,id,Floor.SUGGEST[id],[],[])
	story.bag = {"bell_brass":1}
	book.display("host",story,"bell_brass")
	room.housing._publish(ID)
	room.guild.place(room,story,true,Vector3.INF,false,ID)
	await frames(36)
	room.hud.toast.hide()
	await _photo("inside")
	await _position(INSIDE+Vector3(.2,0,.61),-.48,23.,8.)
	await _photo("firelight")
	await _position(INSIDE+Vector3(0,0,1.4),0.,28.,9.3)
	await press(KEY_F)
	await press(KEY_E)
	await _photo("arrange")
	await press(KEY_E)
	for i in 15:
		await press(KEY_D)
	await press(KEY_R)
	await _photo("preview")
	key_event(KEY_TAB,true)
	await frames(4)
	await _photo("overhead")
	key_event(KEY_TAB,false)
	await frames(3)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await _position(INSIDE+Vector3(-1.47,0,3.25),.57,21.,6.5)
	await press(KEY_E)
	await frames(59)
	await _photo("seat")
	await press(KEY_E)
	await frames(57)
	room.world_time.seconds = 21.4*room.WorldTime.HOUR_SECONDS
	room.refresh_weather()
	await _position(INSIDE+Vector3(-2.1,0,-1.26),-.51,16.,7.2)
	await _photo("evening")
	await _position(INSIDE+Vector3(-3.7,0,-1.33),.33,23.,6.5)
	await press(KEY_E)
	await frames(37)
	await _photo("rest")
