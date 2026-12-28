extends "res://room_3d/town_check.gd"
## Controller navigation from Pause to both destinations in every chapter.
const Book := preload("res://room_3d/life_book.gd")
const Plan := Book.Plan
const Paths := Book.Paths
const Public := preload("res://room_3d/life_public.gd")
const Talk := preload("res://room_3d/life_talk.gd")
const NORTH_GATE := Book.K.MOSS+Vector2(-3.25,-34.)
const WAIT := 10
const TEST_SEED := 713
const LAMP_DAY := 5
const LAMP_MORNING := (LAMP_DAY-1)*Plan.D/Plan.H
const LAMP_OPEN := 18.
var menu
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(WAIT)
	room.setup_menu(false)
	room.party._resume()
	room.begin_solo()
	room.world_time.weather_seed = TEST_SEED
	menu = room.party.menu
	room._travel(true,false)
	await frames(WAIT)
	await _book()
	await _notes()
	await _reading_rooms()
	await _notices()
	await _counter()
	await _meeting()
	await _lamp_signs()
	print("ROAD BOOK failures: ",errors)
	get_tree().quit(int(errors>0))

func _pad(id:JoyButton) -> void:
	await pad_button(id,true)
	await pad_button(id,false)

func _focus() -> String:
	var focus := get_tree().root.gui_get_focus_owner()
	return focus.text if focus is Button else ""

func _image(label:String) -> void:
	if capture:
		await frames(2)
		RenderingServer.force_draw(false)
		var picture := get_viewport().get_texture().get_image()
		verify(picture.save_png("user://"+label+".png")==OK,"saved "+label)

func _open() -> void:
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)

func _book() -> void:
	await _open()
	verify(menu.is_open() and menu._page==menu.Page.ROADS and "Ink & Quill" in _focus(),"Start > down > right > A")
	if menu._page!=menu.Page.ROADS:
		print("Selected ",_focus())
		return
	var at:float = room.world_time.elapsed_seconds()
	await _image("book_first")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(menu._road_page==Book.PAGES.size()-1,"wrap to the last page with LB")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_B)
	verify(menu._page==menu.Page.PAUSE and _focus()=="Resume","B returns to pause")
	await _pad(JOY_BUTTON_B)
	verify(not menu.is_open() and absf(room.world_time.elapsed_seconds()-at)<WAIT,"solo clock paused while browsing")
	for i in Book.PAGES.size():
		for which in 2:
			await _open()
			for page in i:
				await _pad(JOY_BUTTON_RIGHT_SHOULDER)
			if i==2 and which==0:
				await _image("book_west")
			if which==1:
				await _pad(JOY_BUTTON_DPAD_DOWN)
			var title:String = Book.PAGES[i][4][which][0]
			var correct:bool = menu._road_page==i and title in _focus()
			await _pad(JOY_BUTTON_A)
			await frames(WAIT)
			var guide = room.atlas.routes
			verify(correct and not menu.is_open() and guide.label==title and guide.path.size()>1,
					"pad route to "+title+"   "+str(guide.goal))
			if i==0 and which==1:
				await _pad(JOY_BUTTON_BACK)
				verify(room.atlas.visible and guide.label==title,"ordinary map retains the oven")
				await _image("book_atlas")
				await _pad(JOY_BUTTON_B)
			room.atlas._clear()

func _place(hour:float,point:Vector2) -> void:
	room.world_time.day = floori(hour/24.)+1
	room.world_time.seconds = fposmod(hour,24.)*Plan.H
	room.refresh_weather()
	room.actor.position = Town.Layout.base(point)
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = 0.
	room.orbit.pitch = deg_to_rad(16.)
	room.orbit.desired_distance = 5.2
	room.orbit._frame(1.)
	for i in 280:
		await frames(1)
		if i>WAIT and room.town.stream.settled():
			break

func _notes() -> void:
	var mem:Talk.Memory = room.story.memories
	var r := mem.mark(Plan.POST,room.world_time.day)
	r.promise = 1
	await _open()
	var visible := false
	for row in menu._column.get_children():
		if row is Label and "I promised to meet Rue" in row.text:
			visible = row.is_visible_in_tree()
	verify(visible and Book.margin(0,Talk.Memory.new()).is_empty(),"the promise appears on its owner’s page")
	await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_B)
	r.promise = 0
	r.shared = true
	r.kept = true
	r.outing = 1
	r.slice = Talk.Memory.SOFT
	verify("soft middle" in Book.margin(0,mem),"a private taste replaces the promise")
	mem.contacts.erase(Plan.POST)
	var all := []
	for group in Book.PERSONAL:
		all.append_array(group.keys())
	verify(all.size()==Plan.JOBS.size() and Plan.JOBS.has_all(all),"a margin entry for each travelling household")

# The public room check sweeps from the door to every arm. Here start
# at a usable arm and read a copy from each real work or chart table.
const ARM := 1.27

func _reading_rooms() -> void:
	var before:Dictionary = room.story.memories.snapshot()
	var coins:int = room.story.coins
	var membership:bool = room.story.order.member
	for id:String in Sites.HALLS:
		room.guild.place(room,room.story,true,Vector3.INF,false,id)
		await frames(WAIT)
		var start := 0
		var index := 0
		var chairs:Array = room.shops.chairs[id]
		for desk in Sites.tables(id):
			var page:int = Book.SHELVES[id][index]
			var end:int = start+desk[2].size()*2
			var section := chairs.slice(start,end)
			if not await _read_at(id,section,page,index):
				verify(false,"read from table %d · %s"%[index,id])
				return
			start = end
			index += 1
		verify(start==chairs.size(),"every seat has the local books · "+id)
		room.guild.place(room,room.story,false,Vector3.INF,false,id)
	verify(room.story.coins==coins and room.story.order.member==membership and room.story.memories.snapshot()==before,
		"reading cannot buy a card, meet someone or earn their confidence")
	room.atlas._clear()

func _read_at(id:String,section:Array,page:int,index:int) -> bool:
	var seat := section[0] as Node3D
	for chair:Node3D in section:
		if chair.get_meta(&"road_page",-1)!=page:
			return false
	var at := seat.global_position+seat.global_basis.x*ARM
	if not room._free(at):
		return false
	room.actor.position = at
	room.actor.velocity = Vector3.ZERO
	room.actor.reset_physics_interpolation()
	await frames(WAIT)
	await _pad(JOY_BUTTON_A)
	for i in SEAT_TICKS:
		await frames(1)
		if room._can_read_here():
			break
	await frames(WAIT)
	if room.occupied!=seat or "Road book" not in room.hints.text.text:
		return false
	var old:String = room.atlas.routes.label
	await _image(id+"_chair_"+str(index))
	await _pad(JOY_BUTTON_X)
	var title:String = Book.PAGES[page][4][0][0]
	var correct:bool = menu.is_open() and menu._page==menu.Page.ROADS and menu._road_page==page and title in _focus()
	verify(correct,"X opens "+Book.PAGES[page][0]+" · "+id)
	if not correct:
		return false
	await _image(id+"_book_"+str(index))
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	verify(menu._road_page==(page+1)%Book.PAGES.size(),"turn a page from the bench")
	await _pad(JOY_BUTTON_B)
	verify(not menu.is_open() and room.occupied==seat and room.atlas.routes.label==old,"back to this chair without a new trail")
	await press(KEY_F)
	if not menu.is_open() or menu._road_page!=page:
		return false
	await _pad(JOY_BUTTON_A)
	verify(not menu.is_open() and room.atlas.routes.label==title and room.occupied==seat,"mark "+title+" without standing")
	await _pad(JOY_BUTTON_A)
	for i in SEAT_TICKS:
		await frames(1)
		if not room.occupied:
			break
	return not room.occupied and room._free(room.actor.position)

func _notices() -> void:
	var public_life:Public = room.living.public_life
	await _place(8.,NORTH_GATE)
	var opened := false
	var removed := false
	for board:Node3D in public_life._boards:
		if public_life._boards[board]==1 and board.visible:
			opened = true
			public_life.clock(11.5*Plan.H)
			removed = not board.visible
	verify(opened and removed,"Mossbell’s actual Forest Pass sign changes at 11:30")
	var board := Public.Bakehouse.BOARD+Vector2.DOWN*3.
	await _place(15.,board)
	var card:Node3D = public_life._envelope
	verify(is_instance_valid(card) and not card.visible,"Edie’s recipe has not arrived")
	await _oven_pair()
	await _place(17.,board)
	verify(card.is_visible_in_tree() and public_life.letters(),"the wax seal appears at the oven after the letters")
	await _place(24.01,board)
	verify(not card.visible and not public_life.letters(),"a fresh bread board at midnight")

func _oven_pair() -> void:
	# Arrive via the route pin. Keep Bess's first order open across the
	# delivery, then try each side of the same counter.
	var waiting := Vector2(42.,-971.9)
	await _place(16.1,waiting)
	await _pad(JOY_BUTTON_A)
	verify(room.town.chatting=="bess","A reaches Bess before the delivery")
	# Advance the last few metres normally. A cut directly to the visit
	# would miss Rue sidestepping around the player and keeping the offset.
	await _place(16.6,waiting)
	for i in 60*12:
		await frames(1)
		if room.living.actors[Plan.POST].stage==Talk.Diary.VISIT:
			break
	var courier:Vector3 = room.living.actors[Plan.POST].npc.position
	verify(courier.distance_to(room.actor.position)>Town.Neighbours.CONTACT_RANGE and
			courier.distance_to(room.actor.position)<Town.TALK_RADIUS,"the courier gave the queue room")
	verify(room.town.chatting=="bess" and room.town.nearest_at(room.actor.position,"bess")=="bess",
			"an open order survives Rue's arrival")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	verify(room.story.flour.slice=="edge","Bess finishes the order")
	if room.hud.panel.visible:
		await _pad(JOY_BUTTON_B)
	await _pad(JOY_BUTTON_A)
	verify(room.town.chatting==Plan.POST,"A meets the closer courier at the oven pin")
	_check_badge(Plan.POST,"letter")
	await _pad(JOY_BUTTON_B)
	var miller:Vector3 = room.town.marker("bess")
	await _place(16.84,Vector2(miller.x+.25,miller.z+1.25))
	await _pad(JOY_BUTTON_A)
	verify(room.town.chatting=="bess" and "Rue’s brought" in room.hud.speech.text,"Bess speaks from her side of the oven")
	await _pad(JOY_BUTTON_B)

func _check_badge(who:String,expected:String) -> void:
	var card = room.hud.hearth.bubble
	var speaker:Node3D = room.hud.hearth._speaker(room)
	verify(speaker==room.living.actors[who].npc and card._icon.is_visible_in_tree() and
			card._icon.symbol==expected and Plan.JOBS[who].role in card._badge.accessibility_name,
			"speaker, role and visible mark for "+who)

func _counter() -> void:
	var here:Vector2 = Book.K.MOSS+Plan.JOBS.fenn.work+Vector2.DOWN*1.32
	await _place(7.75,here)
	var world = room.living
	var before:int = room.story.coins
	verify(world.public_life._labels[Plan.BELL].text=="Due from Bryn","empty shelf names the expected smith")
	verify(world.public_life.market_note("Mossbell").ends_with("Due from Bryn"),"same delay at the branch")
	await _pad(JOY_BUTTON_A)
	verify(room.town.chatting=="fenn" and "Bryn" in room.hud.speech.text and "11:30" in room.hud.speech.text,
			"the keeper knows the posted time and who brings the pans")
	_check_badge(Plan.BELL,"bell")
	var offers := room.hud.answers.scroll.get_global_rect().grow(1.) as Rect2
	verify(room.hud.choices.size()>=2 and "back at the stall" in room.hud.choices[1].text and
			offers.encloses(room.hud.choices[1].get_global_rect()),"Fenn’s promise is readable before moving focus")
	await _image("counter_empty")
	await _pad(JOY_BUTTON_B)
	await _watch_delivery()
	await _place(31.8,here)
	var shelf:Array = world.public_life._goods.get(Plan.BELL,[])
	verify(shelf.size()==Plan.PACKS.bryn and shelf.all(func(item): return is_instance_valid(item) and item.is_visible_in_tree()),
			"three physical pans after Forest Pass reopens")
	verify("Iron skillet" in world.public_life._labels[Plan.BELL].text,"price card replaces supplier notice")
	verify(world.public_life.market_note("Mossbell").ends_with("Iron skillet × 3"),"same delivery at the branch")
	await _pad(JOY_BUTTON_A)
	verify(room.town.chatting==Plan.BELL and "3 left" in room.hud.choices[0].text and "pans are here" in room.hud.speech.text,
			"delivery changes the keeper’s story and the count on the pad")
	_check_badge(Plan.BELL,"bell")
	await _image("counter_full")
	await _pad(JOY_BUTTON_A)
	await frames(WAIT)
	verify(room.story.coins==before-Story.Goods.ITEMS.iron_pan.buy and room.story.bag.get("iron_pan")==1 and
			world.table.people.bryn.stock==2 and not shelf[-1].visible,"one press takes one pan from the shelf")
	verify(world.public_life.market_note("Mossbell").ends_with("Iron skillet × 2"),"one sale on both boards")
	await _image("counter_bought")
	if room.hud.panel.visible:
		await _pad(JOY_BUTTON_B)
	var sign := await _notice_board()
	verify(sign.text.ends_with("IRON SKILLET × 2"),"one pan sold on the board after returning to the Guild")
	await _image("nursery_sale")
	room.guild.place(room,room.story,false,Vector3.INF,false,NURSERY)

const Sites := preload("res://room_3d/branch_sites.gd")
const NURSERY := "bell_nursery"
const BOARD_REACH := 1.93
const BOARD_PITCH := 13.
const BOARD_ZOOM := 3.57
const BOARD_SETTLE := 38
const GATE_PAUSE := 3
const CHECKED_IN := 23.*Plan.H
const BEFORE_ARRIVAL := 45.
const NOTICE_LIMIT := 100

# Fixture between stops. The door check walks this approach. Here we
# stay inside while the host brings a delayed delivery in from the pass.
func _notice_board() -> Label3D:
	var front := Sites.beside(NURSERY,"Board",Vector3.BACK*BOARD_REACH)
	var approach := Sites.origin(NURSERY)+Sites.board(NURSERY)+front
	room.guild.place(room,room.story,true,approach,false,NURSERY)
	room.orbit.yaw = Sites.angle(NURSERY,"Board")
	room.orbit.pitch = deg_to_rad(BOARD_PITCH)
	room.orbit.desired_distance = BOARD_ZOOM
	room.orbit._frame(1.)
	# The fixture can cross the street faster than a person. Give the
	# purchase notice and the normal entrance fade time to finish.
	await frames(BOARD_SETTLE+ceili(Engine.physics_ticks_per_second*maxf(0.,room.hud.toast_time)))
	var craft = room.shops.branches.art[NURSERY]
	var label:Label3D = craft.bulletin
	var camera:Camera3D = room.orbit.lens
	var view := get_viewport().get_visible_rect()
	var hood:Rect2 = room.hud.hearth._face(camera,room.actor)
	var text := Rect2(camera.unproject_position(label.global_position),Vector2.ZERO)
	for x:float in [-.5,.5]:
		for y:float in [-.5,.5]:
			var edge := label.to_global(Vector3(x*craft.STOCK.x,y*craft.STOCK.y,0))
			text = text.expand(camera.unproject_position(edge))
	verify(view.encloses(text) and not hood.intersects(text) and not room.hud.toast.visible,
		"read the full stock line above the hood in the close view")
	return label

func _watch_delivery() -> void:
	var sign := await _notice_board()
	var life = room.living
	var smith = life.table.people[Plan.SMITH]
	var clock = room.world_time
	clock.seconds = CHECKED_IN
	await frames(WAIT)
	verify(sign.is_visible_in_tree() and sign.text.ends_with("DUE FROM BRYN") and
		smith.stage==Talk.Diary.LODGING and smith.stock==0,"Bryn missed closing, no phantom stock at the Guild")
	await _image("nursery_due")
	# Skip the overnight rest and the short walk back to the gate.
	# Let the final delivery run at the ordinary clock rate.
	for stage in [Talk.Diary.CHECK_OUT,Talk.Diary.WALK_IN]:
		clock.day = floori(smith.due/Plan.D)+1
		clock.seconds = fposmod(smith.due,Plan.D)
		await frames(GATE_PAUSE)
		verify(smith.stage==stage,"Bryn · "+stage)
	var due:float = smith.due
	clock.seconds = fposmod(due-BEFORE_ARRIVAL,Plan.D)
	await frames(WAIT)
	verify(smith.stock==0 and sign.text.ends_with("DUE FROM BRYN"),"no delivery announced before the last turn")
	var early := false
	for i in NOTICE_LIMIT:
		await frames(1)
		if sign.text.ends_with("IRON SKILLET × 3"):
			early = clock.elapsed_seconds()<due or smith.stock!=3
			break
	verify(not early and smith.wages==1 and smith.stock==3 and room.shop_id==NURSERY and
		sign.is_visible_in_tree() and sign.text.ends_with("IRON SKILLET × 3"),
		"the board changes during the same visit, after one handover on the street")
	await _image("nursery_arrived")
	room.guild.place(room,room.story,false,Vector3.INF,false,NURSERY)

func _meeting() -> void:
	# Use a fresh opening and the same weather for the afternoon meeting.
	room.world_time.day = 1
	room.world_time.seconds = 7.*Plan.H
	room.living.start({})
	var here:Vector2 = Book.K.DRIFT+Plan.JOBS.lark.call+Vector2.DOWN*2.
	await _place(16.,here)
	var life = room.living
	verify(life.public_life.celebration() and is_instance_valid(life.public_life._sail) and
			life.public_life._sail.is_visible_in_tree(),"physical lanterns up over the pier")
	verify(life.actors.has("lark") and life.actors.has("elsie") and
			life.actors.lark.npc.is_visible_in_tree() and life.actors.elsie.npc.is_visible_in_tree(),
			"both friends stand by the fitting")
	await _image("two_friends")

func _lamp_signs() -> void:
	var news:Public = room.living.public_life
	for place:Vector2 in [Book.K.DRIFT,Book.K.PORT]:
		await _place(LAMP_MORNING+10.,place)
		var sign:Node3D
		for item:Node3D in news._boards:
			if news._boards[item]==Plan.CAUSEWAY and item.is_visible_in_tree():
				sign = item
				break
		verify(is_instance_valid(sign) and "Lantern Causeway until 18:00" in Book.notice(room.world_time),
				"visible notice and matching Road book on lamp day at "+str(place))
		if sign:
			news.clock((LAMP_MORNING+LAMP_OPEN)*Plan.H)
			verify(not sign.visible,"freight notice removed at the posted hour at "+str(place))
