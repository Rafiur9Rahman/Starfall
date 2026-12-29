extends "res://room_3d/town_check.gd"
## Walk up to real counters and use the same button events as a controller.
const Tin := Story.Order.Tin
const Market := preload("res://room_3d/party_market.gd")
const Road := Town.Layout.Suncrest
const Posts := Town.Posts
const Clock := Tin.TimeOfDay
const PAD_A := JOY_BUTTON_A
const PAD_B := JOY_BUTTON_B
const SHOULDER := JOY_BUTTON_RIGHT_SHOULDER
const FOCUS_TICKS := 8
const NEAR_OVEN := Road.COURT+Vector2(.48,0)
const BY_POST := Posts.POST+Vector2.LEFT*1.3
var capture := false

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	room.save_path = temp_path
	add_child(room)
	await frames(FOCUS_TICKS)
	_records()
	await _play()
	await _rue()
	await _last_bake()
	print("GUILD failures: ",errors)
	get_tree().quit(int(errors>0))

func _pad(key:JoyButton) -> void:
	await pad_button(key,true)
	await pad_button(key,false)

func _picture(id:String) -> void:
	if capture:
		await frames(6)
		await shot("guild_"+id)

func _at(pos:Vector2,yaw:=0.) -> void:
	room.actor.position = Road.ground(pos)
	room.actor.velocity = Vector3.ZERO
	room.actor.rotation.y = yaw+PI
	room.actor.reset_physics_interpolation()
	room.orbit.yaw = yaw
	room.orbit._frame(1.)
	await frames(FOCUS_TICKS)
	for i in 90:
		if room.town.stream.settled():
			break
		await frames(1)
	verify(room._free(room.actor.position),"standing room at "+str(pos))

func _records() -> void:
	var s := Market.new()
	var b := Market.new()
	var tin := s.order.tin
	tin.post(11)
	var fresh:Dictionary = s.snapshot()
	verify(s._valid(fresh) and not tin.sign_up(false,"Juno"),"initial notice requires membership")
	verify(not tin.mail_departure(10*Tin.DAY+18*Tin.HOUR),"older save gets an entire morning")
	for change in [{"role":Tin.Role.SECOND},{"paid":true},{"loaves":1},{"posted":-1},
			{"stage":Tin.Stage.POST,"sender":"Robin"},{"stage":Tin.Stage.RETURNED},
			{"stage":Tin.Stage.OUTBOUND,"sender":"Bad\nName"},{"role":.42},{"posted":null},{"bake_at":2.5}]:
		var broken := fresh.duplicate(true)
		broken.guild.tin.merge(change,true)
		verify(not s._valid(broken),"bad manifest rejected "+str(change))
	s.act("registrar","register")
	verify(tin.sign_up(s.order.member,"Rin") and not tin.sign_up(true,"Flynn"),"one reservation")
	verify(Tin.valid(JSON.parse_string(JSON.stringify(tin.snapshot())),true),"reserved tin through JSON")
	verify(tin.release() and not tin.collect(),"release before collection")
	tin.sign_up(true,"Rin")
	verify(s.page("toma").options[0][0]==Tin.PICK_UP and s.page("scribe").options[0][0]==Tin.PICK_UP,"Toma and Orin both honour the same collection")
	verify(tin.collect() and not tin.collect() and not tin.release() and not tin.mail_departure(14*Tin.DAY),"one tin, never poached by post")
	b.copy_town(s)
	verify(not b.order.member and not b.order.tin.carrying() and not tin.pass_to(b.order,"Rin"),"a matching name confers no membership or custody")
	b.act("registrar","register")
	verify(tin.pass_to(b.order,"Rin") and not tin.carrying() and b.order.tin.carrying(),"namesakes can hand over custody once")
	verify(Tin.valid(JSON.parse_string(JSON.stringify(b.order.tin.snapshot())),true),"relay through JSON")
	verify(not tin.pass_to(b.order,"Rin") and not tin.deliver(12*Tin.DAY),"first leg cannot deliver or pass twice")
	var final_leg := b.order.tin
	verify(final_leg.deliver(12*Tin.DAY+17*Tin.HOUR) and final_leg.bake_at==13*Tin.DAY+7*Tin.HOUR,"late delivery goes to the next morning")
	s.copy_town(b)
	var pay := s.coins
	var coins := b.coins
	verify(tin.pay(s)==Tin.SHARE and final_leg.pay(b)==Tin.SHARE and tin.pay(s)==0 and final_leg.pay(b)==0,"split reward paid once")
	verify((s.coins-pay)+(b.coins-coins)==Tin.REWARD,"the two legs never create extra money")
	verify(Tin.manifest_matches(tin.snapshot(),[tin.snapshot(),final_leg.snapshot()]) and not Tin.manifest_matches(tin.snapshot(),[tin.snapshot(),tin.snapshot()]),"only one role per leg")
	var capped := Story.new()
	capped.order.member = true
	var full := capped.order.tin
	full.post(1)
	full.sign_up(true,"Rose")
	full.collect()
	full.deliver(9*Tin.HOUR)
	capped.coins = Tin.Money.MAXIMUM
	verify(not full.pay(capped) and full.amount_due()==Tin.REWARD,"full purse keeps its exact entitlement")
	capped.coins -= Tin.REWARD
	verify(full.pay(capped)==Tin.REWARD and capped.coins==Tin.Money.MAXIMUM and not full.pay(capped),"exactly one payment after room is made")
	verify(full.bake(12*Tin.HOUR) and not full.bake(18*Tin.HOUR),"no repeat bake")
	capped.bag.loaf = Tin.Goods.STACK_LIMIT
	verify(not full.buy(capped) and full.loaves==Tin.BATCH and capped.coins==Tin.Money.MAXIMUM,"full stack cannot burn a loaf or money")
	capped.bag.clear()
	capped.coins = Tin.PRICE-1
	verify(not full.buy(capped) and full.loaves==Tin.BATCH,"insufficient money leaves stock alone")

func _play() -> void:
	var s = room.story
	var tin:Tin = s.order.tin
	var board = room.hud.papers
	var old_balance:int = s.coins
	room._travel(true,false)
	room.guild.place(room,s,true)
	await guild_spot(room.guild.BOARD+Vector3.BACK*1.56)
	await _pad(PAD_A)
	verify(board.visible and not board.letter.active and board.cards.size()==6,"six local notices remain")
	await _picture("papers")
	await _pad(SHOULDER)
	verify(board.letter.active and board.has_focus(),"bumper opens shared letter with focus")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	verify(board.letter.courier==board.Letter.Courier.FRIEND,"compare a two person delivery")
	await _picture("relay")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	verify(board.letter.courier==board.Letter.Courier.MAIL,"compare waiting for Rue")
	await _picture("wait")
	await _pad(PAD_B)
	await _pad(PAD_B)
	verify(not s.order.member and tin.stage==Tin.Stage.OPEN and s.coins==old_balance and not room.hud.panel.visible,"backing out is free")
	await guild_spot(room.guild.DESK+Vector3.BACK*1.38)
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.order.member and s.coins==old_balance-s.order.FEE,"one fee for both desks")
	await guild_spot(room.guild.BOARD+Vector3.BACK*1.56)
	await _pad(PAD_A)
	await _pad(SHOULDER)
	await _picture("notice")
	await _pad(PAD_A)
	verify(tin.stage==Tin.Stage.RESERVED and not room.hud.panel.visible and room.atlas.routes.label==Tin.QUILL,"acceptance points to Ink & Quill")
	var street:PackedVector2Array = room.atlas.routes.path
	var quill:Vector2 = room.living.Paths.INK
	verify(street.size()>1 and not Array(street).any(func(p):return p.distance_to(quill)<room.atlas.routes.COUNTER_CLEARANCE),
			"the suggested path goes around Rue’s morning pitch")
	var saved := Story.new()
	saved.restore(temp_path)
	verify(saved.order.member and saved.in_guild and saved.order.tin.role==Tin.Role.FIRST and saved.order.tin.posted==1,"save the signed notice inside the guild")
	await press(KEY_E)
	await press(KEY_TAB)
	await press(KEY_ENTER)
	verify(board.letter.returning and tin.stage==Tin.Stage.RESERVED,"release requires confirmation")
	await press(KEY_ESCAPE)
	verify(not board.letter.returning and board.letter.active,"back cancels release")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_I)
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	verify(room.bag.tab==room.bag.Tab.GUILD and room.bag._guild_action.text=="Mark "+Tin.QUILL,"card keeps the pickup pin")
	await _picture("card")
	await _pad(PAD_B)
	room.guild.place(room,s,false)
	room.guild.place(room,s,true,Vector3.INF,false,"quill")
	room.actor.position = room.Shops.ORIGINS.quill+room.Shops.DESK+Vector3.BACK*1.62
	await frames(8)
	await _pad(PAD_A)
	verify(room.town.chatting=="scribe" and room.hud.choices[0].get_meta("action")==Tin.PICK_UP,"Toma’s counter when he steps out")
	await _picture("collection")
	var contents:Dictionary = s.bag.duplicate()
	await _pad(PAD_A)
	verify(tin.carrying() and s.bag==contents and room.atlas.routes.label==Tin.OVEN,"sealed tin, no bag space and the right trail")
	room.guild.place(room,s,false,Vector3.INF,false,"quill")
	await _at(BY_POST,-PI*.5)
	verify(room.town.nearest()==Tin.HOLLOW,"post on the shoulder of the safe lane")
	await _picture("bluebell")
	await _pad(PAD_A)
	verify(room.town.chatting==Tin.HOLLOW and room.hud.choices.is_empty(),"solo continues without a handoff")
	await _pad(PAD_B)
	room._save()
	saved.restore(temp_path)
	verify(saved.order.tin.carrying() and not saved.recovered and not saved.save_locked,"restore in transit")
	await _at(Posts.STEP)
	verify(room.town.nearest()==Tin.SUNCREST and room.atlas.places.has(Posts.PIN),"Suncrest office has a real address")
	await _picture("office")
	await _pad(PAD_A)
	verify(board.letter.suncrest and board.letter.active and not board.letter.returning,"both desks share custody")
	await _pad(PAD_B)
	verify(tin.carrying() and s.coins==old_balance-s.order.FEE,"no second registration fee")
	await _at(NEAR_OVEN)
	verify(room.town.nearest()=="bess","oven path ends at Bess")
	await _pad(PAD_A)
	verify(room.hud.choices[0].get_meta("action")==Tin.FINISH,"Bess offers hand-in without forcing the flour job")
	await _picture("bess")
	await _pad(PAD_A)
	var balance:int = old_balance-s.order.FEE+Tin.REWARD
	verify(s.coins==balance and tin.paid and tin.loaves==0 and s.bag==contents,"one Gold on return, no instant bake")
	verify(not tin.deliver(room.world_time.elapsed_seconds()) and not tin.pay(s),"cannot duplicate hand-in")
	room.world_time.seconds = fmod(tin.bake_at,Tin.DAY)+1.
	await frames(10)
	verify(tin.loaves==Tin.BATCH,"four extra loaves at the scheduled bake")
	await _at(Posts.STEP)
	await _picture("fresh")
	var goods = room.town.guild_posts._goods
	verify(goods.size()==4 and goods.all(func(g):return g.visible) and room.town.guild_posts._tin.visible,"streamed tray shows all four loaves and tin")
	await _pad(PAD_A)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	verify(board.letter.courier==board.Letter.Courier.SELF and board.letter._routes==1,"a finished job shows the actual route")
	await _picture("receipt")
	await _pad(PAD_B)
	await _at(NEAR_OVEN)
	for n in Tin.BATCH:
		await _pad(PAD_A)
		verify(room.hud.choices[0].get_meta("action")==Tin.BUY,"Bess can sell loaf %d"%(n+1))
		await _pad(PAD_A)
		verify(s.bag.get(Tin.LOAF,0)==n+1 and s.coins==balance-Tin.PRICE*(n+1) and tin.loaves==Tin.BATCH-1-n,"exact cost and stock")
	verify(not tin.buy(s) and not tin.bake(7*Tin.DAY) and goods.all(func(g):return not g.visible),"empty shelf stays sold out")
	saved.restore(temp_path)
	verify(saved.order.tin.paid and saved.order.tin.stage==Tin.Stage.BAKED and saved.order.tin.loaves==0 and saved.coins==s.coins and not saved.recovered,"receipt and sales on disk")
	verify(s.page("bess").options[0][0]==s.Flour.TAKE,"the original delivery is still there")

func _rue() -> void:
	var tin := Tin.new()
	var s = room.story
	s.order.tin = tin
	var before:int = s.coins
	room.world_time.day = 11
	room.world_time.seconds = 7*Tin.HOUR
	room.world_time.weather_seed = 457
	room.dispatch.open(room)
	room.living.start({})
	room.world_time.seconds = 19*Tin.HOUR
	await frames(3)
	verify(tin.stage==Tin.Stage.OPEN,"Rue does not take the tin on posting day")
	room.world_time.day += 1
	room.world_time.seconds = 8*Tin.HOUR
	await _at(room.living.Paths.INK+Vector2(-1.53,1.82))
	verify(tin.stage==Tin.Stage.OPEN,"still waiting before the mail leaves")
	verify(room.living.actors.has("rue") and not room.living.actors.rue.tin.visible,"Rue has no tin before departure")
	var rue = room.living.table.people.rue
	for i in 8:
		if tin.stage!=Tin.Stage.OPEN:
			break
		room.world_time.seconds = fmod(rue.due,Tin.DAY)+1
		await frames(2)
	verify(tin.stage==Tin.Stage.POST and rue.stage==room.living.Diary.DEPART,"the actual walk from Ink & Quill takes the tin")
	await frames(4)
	verify(room.living.actors.has("rue") and room.living.actors.rue.tin.is_visible_in_tree() and not room.shops.parcel.visible,"one visible tin rides on the postbag")
	var greeting:Dictionary = room.living.page("rue",room,s)
	verify("tin" in greeting.line,"Rue talks about the extra parcel")
	if capture:
		await frames(22)
		await _picture("carrier")
	verify(not tin.sign_up(true,"Too late") and tin.loaves==0,"closed to players while in transit")
	room._save()
	var saved := Story.new()
	saved.restore(temp_path)
	verify(not saved.recovered and saved.order.tin.stage==Tin.Stage.POST and saved.saved_living.rue.stage==rue.stage,"save in the mailbag")
	room.world_time.seconds = 18*Tin.HOUR
	await frames(6)
	verify(rue.last_visit>=11*Tin.DAY and tin.stage in [Tin.Stage.RETURNED,Tin.Stage.BAKED],"Bess has a recorded visit from Rue")
	room.world_time.day += 1
	room.world_time.seconds = 8*Tin.HOUR
	await frames(6)
	verify(tin.stage==Tin.Stage.BAKED and tin.loaves==4 and s.coins==before and tin.amount_due()==0,"Rue replenishes the same shelf without player credit")
	await _at(Posts.STEP)
	await _pad(PAD_A)
	var board = room.hud.papers
	verify(board.visible and board.letter.courier==board.Letter.Courier.MAIL,"Suncrest keeps the record of Rue’s delivery")
	await _picture("mail")
	await _pad(PAD_B)
	# A new visitor must be able to join even when the featured work is taken.
	var first := Market.new()
	first.order.member = true
	first.order.tin.post(room.world_time.day)
	first.order.tin.sign_up(true,"Ari")
	first.order.tin.collect()
	var visitor := Market.new()
	visitor.copy_town(first)
	s.order = visitor.order
	room._refresh()
	await _pad(PAD_A)
	verify(board.letter._offer(board,s.order.tin)[0]==Tin.JOIN,"a late friend can still register during the first leg")
	# Solo cannot save someone else's claim. Test the real fee on the
	# completed mail delivery, which is a valid solo world for a visitor.
	await _pad(PAD_B)
	s.order.tin = tin
	room._refresh()
	await _pad(PAD_A)
	await _pad(PAD_A)
	verify(s.order.member and s.coins==before-s.order.FEE and not s.order.tin.carrying(),"late membership charges only the card fee")
	saved.restore(temp_path)
	verify(saved.order.member and saved.order.tin.loaves==Tin.BATCH and not saved.recovered,"a new visitor keeps the mail record and shelf")

# A final physics tick may fall between clock advancement and the town
# update. Close on the noon bake. The last solo save must include it
# even though the HUD has already left the tree when the room exits.
func _last_bake() -> void:
	var tin := Tin.new()
	var now = room.world_time
	var balance:int = room.story.coins
	now.seconds = 12.*Tin.HOUR-1.
	var at:float = now.elapsed_seconds()
	tin.post(now.day-1)
	tin.mail_departure(at-2.*Tin.HOUR)
	tin.deliver(at-Tin.HOUR,true)
	room.story.order.tin = tin
	room._save()
	var before := Story.new()
	before.restore(temp_path)
	verify(not before.recovered and before.order.tin.stage==Tin.Stage.RETURNED
			and before.order.tin.bake_at==at+1.,"the last second before the bake is on disk")
	now.advance(1./Clock.SPEED)
	await finish_audio_check()
	var after := Story.new()
	after.restore(temp_path)
	verify(not after.recovered and after.order.tin.stage==Tin.Stage.BAKED
			and after.order.tin.loaves==Tin.BATCH and after.coins==balance
			and not after.order.tin.bake(at+1.),"closing at noon saves one batch with no extra payment")
