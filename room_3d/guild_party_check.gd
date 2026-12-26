extends "living_party_check.gd"
## Four Godot peers on loopback. Move the test actors between stops, then
## use the normal controller, dialog and reporting paths at each one.
const Tin := preload("res://room_3d/blue_tin.gd")
const Posts := preload("res://room_3d/guild_posts.gd")
const Order := preload("res://room_3d/guild_order.gd")
const POST_A := Posts.POST+Vector2(-1.17,.65)
const POST_B := Posts.POST+Vector2(-1.17,-.65)
const AT_BESS := Posts.Road.COURT+Vector2(.49,0)
const SECOND_RUN := ["host","fourth","late"]
const LAST_RUN := ["host","late","fourth","guest"]
const FIRST := 1
const SECOND := 2
const A := JOY_BUTTON_A
const B := JOY_BUTTON_B
const EXPECTED := Tin.Money.START-Order.FEE+Tin.SHARE

func _sessions() -> void:
	if role=="host":
		match scene_id:
			"": await _outbound()
			"payout": await _settlement()
			"receipt": await _receipts()
		party.leave()
	elif scene_id=="receipt":
		await _card()
	elif scene_id=="payout":
		if role=="late":
			await _bess()
		else:
			await _observer()
	elif role=="guest":
		await _sender()
	elif role=="late":
		await _receiver()
	else:
		await _watch_post()
	if role!="host":
		await until(func():return not party.active,"guild shutdown",RALLY)

func _resumed() -> void:
	var tin:Tin = room.story.order.tin
	var expected := Tin.Stage.RELAY if scene_id=="payout" else Tin.Stage.BAKED
	verify(tin.stage==expected and tin.sender==character("guest").name and tin.receiver==character("late").name,"public names and custody survive restart")
	verify(tin.role==Tin.Role.NONE and not tin.paid,"host inherits neither courier’s reward")

func _verify_owner() -> void:
	var order := LAST_RUN if scene_id=="receipt" else SECOND_RUN
	verify(party.slot==order.find(role),"assigned expected seat")
	var tin:Tin = room.story.order.tin
	var mine := Tin.Role.FIRST if role=="guest" else Tin.Role.SECOND if role=="late" else Tin.Role.NONE
	verify(tin.role==mine and room.story.order.member==(mine!=Tin.Role.NONE),"identity owns paid card and role")
	if scene_id=="payout":
		verify(tin.carrying()==(role=="late") and not tin.paid,"formerly second player alone has the tin")
	else:
		verify(tin.paid==(mine!=Tin.Role.NONE) and not tin.amount_due() and not tin.carrying(),"receipt restored with no claim")

func _outbound() -> void:
	await until(func():return marker("guild"),"party ready",RALLY)
	verify_roster()
	sky.weather_seed = SEED
	_time(7.55*H)
	var first = members[FIRST]
	_point(FIRST,Vector2(15,-5))
	room.guild.place(first.body,first.story,true)
	place(FIRST,room.guild.ORIGIN+room.guild.DESK+Vector3.BACK*1.41)
	_point(SECOND,Posts.STEP)
	_point(3,Posts.POST+Vector2.LEFT*6.)
	_signal("apply")
	await until(func():return first.story.order.member and members[SECOND].story.order.member,"registration in both cities",RALLY)
	verify(first.story.coins==Tin.Money.START-Order.FEE and members[SECOND].story.coins==first.story.coins,"identical card fee")
	place(FIRST,room.guild.ORIGIN+room.guild.BOARD+Vector3.BACK*1.49)
	await until(func():return marker("contested") and marker("opened"),"two open letters")
	_signal("sign")
	await until(func():return marker("lost-race") and first.story.order.tin.role==Tin.Role.FIRST and not members[SECOND].speaker,"two replies, one job")
	var tin:Tin = room.story.order.tin
	verify(tin.stage==Tin.Stage.RESERVED and members[SECOND].story.order.tin.role==Tin.Role.NONE,"stale board cannot steal the delivery")
	print("GUILD two desks, one fee each, one reservation")
	room.guild.place(first.body,first.story,false)
	room.guild.place(first.body,first.story,true,Vector3.INF,false,"quill")
	place(FIRST,room.Shops.ORIGINS.quill+room.Shops.DESK+Vector3.BACK*1.61)
	await until(func():return tin.stage==Tin.Stage.OUTBOUND,"guest took parcel")
	room.guild.place(first.body,first.story,false,Vector3.INF,false,"quill")
	_point(FIRST,POST_A)
	_point(SECOND,POST_B)
	await until(func():return marker("stale"),"guest sees offer")
	_point(SECOND,POST_B+Vector2.DOWN*11.)
	await until(func():return room.dispatch._offer.is_empty(),"a courier walked away")
	_signal("apart")
	await until(func():return not members[SECOND].speaker and marker("answered-away"),"stale response refused")
	verify(tin.stage==Tin.Stage.OUTBOUND and first.story.order.tin.carrying(),"walking away cannot transfer the parcel")
	_point(SECOND,POST_B)
	_signal("retry")
	await until(func():return tin.stage==Tin.Stage.RELAY and marker("observed"),"accepted at post and observed",RALLY)
	verify(not first.story.order.tin.carrying() and members[SECOND].story.order.tin.carrying(),"only one carrier")
	verify(first.story.coins==Tin.Money.START-Order.FEE and not first.story.order.tin.paid,"no early payment")
	_signal("leave-guild")
	await until(func():return not members.has(FIRST),"first leg leaves")
	verify(party.progress.save(party)==OK,"relay checkpoint")
	print("GUILD refused stale reply, both confirmed, sender left, host restart in transit")

func _sender() -> void:
	await until(func():return marker("apply") and room.in_guild and room.guild.target(room)=="registrar","at Nell",RALLY)
	await pad(A)
	await until(func():return room.guild.focus=="registrar","Nell greets")
	await pad(A)
	await until(func():return room.story.order.member and room.guild.target(room)==Order.BOARD,"first card at board")
	await pad(A)
	await until(func():return room.hud.papers.visible,"board displayed")
	await pad(JOY_BUTTON_RIGHT_SHOULDER)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	verify(room.hud.papers.letter.active,"open the shared letter")
	_signal("opened")
	await until(func():return marker("sign"),"ready to sign")
	await pad(A)
	await until(func():return room.story.order.tin.stage==Tin.Stage.RESERVED,"sign confirmed")
	await until(func():return room.shop_id=="quill" and room.shops.target(room)=="scribe","at Ink & Quill")
	await pad(A)
	await until(func():return room.town.chatting=="scribe","at Orin")
	await pad(A)
	await until(func():return room.story.order.tin.carrying(),"collected on guest")
	for turn in 2:
		await until(func():return room.outside and room.town.nearest()==Tin.HOLLOW and (turn==0 or marker("back")),"both beside post")
		await pad(A)
		await until(func():return room.town.chatting==Tin.HOLLOW,"offer shows")
		verify(room.hud.choices.size()==1 and room.hud.choices[0].get_meta("action").begins_with(room.dispatch.OFFER),"only named friend with card nearby")
		await pad(A)
		_signal("request"+str(turn))
		if not turn:
			await until(func():return marker("retry"),"other courier comes back")
	await until(func():return room.story.order.tin.stage==Tin.Stage.RELAY and marker("leave-guild"),"relay before leaving")
	verify(not room.story.order.tin.carrying() and not room.story.order.tin.paid,"sender has no duplicate tin")
	party.leave()

func _receiver() -> void:
	await until(func():return marker("apply") and room.outside and room.town.nearest()==Tin.SUNCREST,"at Suncrest",RALLY)
	await pad(A)
	await until(func():return room.hud.papers.visible,"Suncrest notice")
	await pad(A)
	await until(func():return room.story.order.member,"paid for registration")
	await pad(A)
	await until(func():return room.hud.papers.visible,"open second copy")
	_signal("contested")
	await until(func():return room.story.order.tin.stage==Tin.Stage.RESERVED,"see friend on other board")
	room._respond(Tin.SIGN)
	_signal("lost-race")
	await until(func():return room.town.nearest()==Tin.HOLLOW and room.story.order.tin.stage==Tin.Stage.OUTBOUND,"reach relay")
	for turn in 2:
		if turn:
			await until(func():return marker("retry") and room.town.nearest()==Tin.HOLLOW,"stand at post again")
			_signal("back")
		await until(func():return marker("request"+str(turn)),"offer from friend")
		await until(func():return "offered" in room.hud.toast.text,"offer notification")
		await pad(A)
		await until(func():return room.town.chatting==Tin.HOLLOW,"offer prompt")
		verify(room.hud.choices.size()==2,"can accept or refuse")
		if not turn:
			_signal("stale")
			await until(func():return marker("apart"),"separated")
		await pad(A)
		if not turn:
			_signal("answered-away")
	await until(func():return room.story.order.tin.carrying(),"second leg only after acceptance")
	verify(room.story.order.tin.role==Tin.Role.SECOND,"personal receipt owner")

func _watch_post() -> void:
	await until(func():return room.story.order.tin.stage==Tin.Stage.RELAY,"watch handoff from the road",RALLY)
	verify(not room.story.order.member and not room.story.order.tin.carrying(),"onlooker has no card and no parcel")
	_signal("observed")

func _settlement() -> void:
	await until(func():return marker("payout"),"three players after restart",RALLY)
	var courier = members[SECOND]
	verify(courier.story.order.tin.carrying() and members.size()==3,"restart without first courier")
	_point(SECOND,AT_BESS)
	_point(1,Posts.STEP)
	await until(func():return marker("delivered") and marker("saw-receipt"),"second courier hands in")
	var tin:Tin = room.story.order.tin
	verify(courier.story.coins==EXPECTED and courier.story.order.tin.paid,"relay partner earns half")
	verify(tin.stage==Tin.Stage.RETURNED and not tin.loaves,"a second hand-in cannot bake early")
	_time(tin.bake_at+1.)
	await until(func():return marker("bought"),"sale at oven")
	verify(tin.loaves==Tin.BATCH-1 and courier.story.coins==EXPECTED-Tin.PRICE,"one loaf at the same price")
	verify(party.progress.save(party)==OK,"post-sale checkpoint")
	print("GUILD Bess accepted one tin, paid both identities, observer saw stock change")

func _bess() -> void:
	await until(func():return room.outside and room.town.nearest()=="bess" and marker("payout"),"return to Bess",RALLY)
	await pad(A)
	await until(func():return room.town.chatting=="bess","deliver prompt")
	await pad(A)
	await until(func():return room.story.order.tin.paid,"second leg paid")
	party.respond(Tin.FINISH)
	await pad(A)
	await until(func():return room.town.chatting=="bess","second conversation at oven")
	room._respond(Tin.FINISH)
	_signal("delivered")
	await until(func():return room.story.order.tin.loaves==Tin.BATCH,"fresh batch")
	await pad(A)
	await until(func():return room.town.chatting=="bess","order bread")
	await pad(A)
	await until(func():return room.story.bag.get(Tin.LOAF)==1 and room.story.coins==EXPECTED-Tin.PRICE,"paid once and bought bread")
	_signal("bought")

func _observer() -> void:
	await until(func():return room.outside and room.town.nearest()==Tin.SUNCREST and marker("payout"),"onlooker at second desk",RALLY)
	await pad(A)
	await until(func():return room.hud.papers.visible and room.story.order.tin.stage==Tin.Stage.RETURNED,"public receipt")
	verify(not room.story.order.tin.paid and not room.story.order.member,"observer gets no payout")
	_signal("saw-receipt")

func _receipts() -> void:
	await until(func():return marker("receipt") and _all("checked"),"all clients checked their receipts",RALLY)
	verify(party.progress.save(party)==OK,"final guild save")
	print("GUILD returning players moved seats and payments did not repeat")

func _card() -> void:
	var expected := EXPECTED if role=="guest" else EXPECTED-Tin.PRICE if role=="late" else Tin.Money.START
	verify(room.story.coins==expected,"correct balance and no repeat payment")
	verify(room.story.order.tin.loaves==Tin.BATCH-1 and room.story.bag.get(Tin.LOAF,0)==int(role=="late"),"shared stock and private purchase")
	_signal(role+"-checked")
