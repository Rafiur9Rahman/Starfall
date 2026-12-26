extends "res://room_3d/town_check.gd"
const Jobs := preload("res://room_3d/town_contracts.gd")
const Market := preload("res://room_3d/party_market.gd")

func _ready() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(8)
	_records()
	_invitations()
	var hud = room.hud
	var posts = hud.papers
	room._travel(true,false)
	room.actor.position = Town.BOARD+Vector3.BACK*1.39
	await frames(8)
	await press(KEY_E)
	verify(posts.visible and hud.panel.visible and not hud.hearth.bubble.visible,"paper grid instead of conversation")
	if capture:
		await shot("notices")
	await _tab(posts.OUTINGS.get_center())
	verify(posts.around,"click around town")
	await _tab(posts.MARKETS.get_center())
	verify(not posts.around,"click town news")
	await press(KEY_TAB)
	verify(posts.around and posts.cards.size()==6,"Tab reveals six invitations")
	if capture:
		await shot("around")
	for i in range(6):
		await press(KEY_1+i)
		verify(posts.detail and not posts.ready_action and room.atlas.places.has(posts.cards[i].place),"routable local invitation "+str(i+1))
		if capture and i in [0,2,3,4]:
			await shot("invite"+str(i))
		await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(not posts.around and posts.selected==0,"return to town news")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	verify(posts.around and posts.selected==5,"shoulders remember selection")
	await pad(JOY_BUTTON_DPAD_LEFT)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_X)
	verify(not hud.panel.visible and room.atlas.routes.label=="West Bridge","mark the ferry route on pad")
	room.atlas.routes.clear()
	await press(KEY_E)
	for i in range(6):
		await press(KEY_1+i)
		verify(posts.detail and posts.selected==i and not room.story.found_notice,"browse notice "+str(i+1))
		await press(KEY_ESCAPE)
	await pad(JOY_BUTTON_DPAD_UP)
	await pad(JOY_BUTTON_DPAD_LEFT)
	verify(posts.selected==1,"two-dimensional selection")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_X)
	verify(room.atlas.routes.label=="Guild Hall" and not hud.panel.visible,"mark without joining guild")
	room.atlas.routes.clear()
	await press(KEY_E)
	await pad(JOY_BUTTON_A)
	if capture:
		await shot("register")
	await pad(JOY_BUTTON_A)
	verify(room.story.found_notice and not hud.panel.visible,"witnesses copied on confirmation")
	room.guild.place(room,room.story,true)
	await guild_spot(room.guild.BOARD+Vector3.BACK*1.56)
	await press(KEY_E)
	await press(KEY_TAB)
	verify(posts.letter.active and posts.guild,"Tab reveals the Northern Road notice")
	await pad(JOY_BUTTON_B)
	verify(not posts.letter.active and posts.cards[0].place=="Honey Loaf","Back returns to local notices")
	await press(KEY_2)
	verify(not posts.ready_action and room.story.order.contracts.current=="","can read as visitor")
	await pad(JOY_BUTTON_B)
	await pad(JOY_BUTTON_B)
	var funds: int = room.story.coins
	await guild_spot(room.guild.DESK+Vector3.BACK*1.41)
	await press(KEY_E)
	await press(KEY_1)
	verify(room.story.order.member and room.story.coins==funds-room.story.order.FEE,"registration and visible balance")
	await guild_spot(room.guild.BOARD+Vector3.BACK*1.56)
	await press(KEY_E)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	if capture:
		await shot("work")
	await pad(JOY_BUTTON_A)
	verify(posts.ready_action and not room.story.order.contracts.current,"read the offer first")
	if capture:
		await shot("work_sheet")
	await pad(JOY_BUTTON_A)
	verify(room.story.order.contracts.current=="lamp" and not hud.panel.visible,"accepted by controller")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(saved.order.contracts.current=="lamp","active work through solo save")
	await press(KEY_E)
	await press(KEY_2)
	await press(KEY_ENTER)
	verify(not room.story.order.contracts.current and not hud.panel.visible,"return without accepting a different job")
	room.queue_free()
	await frames(SETTLE_TICKS)
	print("POSTINGS failures: ",errors)
	get_tree().quit(int(errors>0))

func pad(key: JoyButton) -> void:
	await pad_button(key,true)
	await pad_button(key,false)

func _records() -> void:
	var s := Market.new()
	var friend := Market.new()
	var old := s.snapshot()
	old.version = 9
	old.guild.erase("contracts")
	Story.upgrade(old)
	verify(s._valid(old),"pre-postings migration")
	verify(s.act("requests","take:lamp")=="" and s.order.contracts.current=="","no member card, no job")
	s.act("registrar","register")
	friend.act("registrar","register")
	for id in Jobs.JOBS:
		var job: Dictionary = Jobs.JOBS[id]
		var before := s.coins
		var client: String = job.maker.to_lower()
		verify(s.act("requests",Jobs.TAKE+id)!="" and s.act("requests",Jobs.TAKE+id)=="","take once "+id)
		var action: String = Jobs.GIVE+id
		verify(s.act(client,action)=="","short supply "+id)
		s.bag[job.item] = job.amount
		verify(s.act("mara",action)=="" and s.coins==before and s.bag.has(job.item),"only correct recipient "+id)
		friend.copy_town(s)
		verify(friend.order.contracts.current=="" and not friend.order.contracts.receipts,"private contract "+id)
		var checkpoint := Market.new()
		checkpoint.apply_personal(JSON.parse_string(JSON.stringify(s.snapshot())))
		verify(checkpoint.order.contracts.current==id,"guest recovery "+id)
		verify(s.act(client,action)!="" and s.coins==before+job.pay and not s.bag.has(job.item),"settles once "+id)
		verify(s.act(client,action)=="" and s.act("requests",Jobs.TAKE+id)=="" and s.page(client).line==job.after,"customer remembers "+id)
		verify(s._valid(s.snapshot()),"valid receipts "+id)
	var bad := s.snapshot()
	bad.guild.contracts.current = "lamp"
	verify(not s._valid(bad),"reject replayed job")
	bad.guild.contracts.current = "fake"
	verify(not s._valid(bad),"reject unknown job")


func _tab(point: Vector2) -> void:
	var posts = room.hud.papers
	var at: Vector2 = posts.get_global_transform_with_canvas()*point
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		get_viewport().push_input(click,true)
		await frames(2)

func _invitations() -> void:
	const Board := preload("res://room_3d/town_postings.gd")
	var guest := Story.new()
	var first := guest.snapshot()
	var fresh := Board.around(guest,14.0)
	verify(fresh[2].place=="Observatory" and fresh[3].place=="Festival Green" and fresh[1].title=="Lavender wanted","afternoon leads to rehearsal and star wheel")
	verify(Board.around(guest,21.)[3].place=="Tide & Tea","late invitations reach the harbour")
	verify(first==guest.snapshot(),"reading leaves belongings and story untouched")
	guest.ward.charted = true
	guest.satiety = 0
	guest.after.rehearsal = "beat"
	var returning := Board.around(guest,17.)
	verify(returning[1].title=="Hot soup" and returning[2].place=="Lantern Hospital" and returning[3].place=="Tide & Tea","a personal lead after the puzzle or a rehearsal")
	guest.ward.projection = "ferry"
	guest.ward.memory = "stars"
	var closing := Board.around(guest,22.)
	verify(closing[2].title=="One extra star" and closing[4].title=="He answered!","shared news, private letter")
	for sheet in [Board.market(guest),Board.guild(guest),fresh,returning,closing]:
		var fit := true
		var font = room.hud.papers.get_theme_default_font()
		for card in sheet:
			var size: Vector2 = font.get_multiline_string_size(card.body,HORIZONTAL_ALIGNMENT_LEFT,735,16)
			fit = fit and room.atlas.places.has(card.place) and size.y<=171
		verify(fit,"routable and legible set including "+sheet[2].title)
