extends "depth_party_check.gd"
## Deliberately race two outstanding quotes. Whichever network peer wins
## hands the other a key. A restart moves both identities to new seats.
const Titles := preload("res://room_3d/cottage_book.gd")
const HOUSE := "clover"
const ADDRESS := Vector2(42,140.84)
const ARRANGE := JOY_BUTTON_X
const DOWN := JOY_BUTTON_DPAD_DOWN
const REINTRO := ["host","fourth","guest","late"]
const LIMIT := 15
const PAGE_TIME := 32.

func _sessions() -> void:
	if role=="host":
		if scene_id:
			await _second_day()
		else:
			await _first_day()
		party.leave()
	else:
		if role=="fourth":
			await _delve()
		elif scene_id:
			await _revisit()
		else:
			await _compete()
		await until(func():return not party.active,"end home visit",RALLY)

func _resumed() -> void:
	verify(room.housing.book.tenants.size()==1 and room.depths.book.shafts[0].floor==1,"one tenancy and open shaft survive")

func _verify_owner() -> void:
	verify(party.slot==REINTRO.find(role),"different seat on restart")
	if role in ["guest","late"]:
		verify(room.story.coins==START-(Titles.RENT if marker("owner-"+role) else 0),"lease belongs to the original identity")
	else:
		verify(room.story.coins==START,"remote purchase never debits the host or delver")

func _first_day() -> void:
	await until(func():return marker("leases"),"four people",RALLY)
	verify_roster()
	sky.weather_seed = SURVEY_SEED
	room.depths.restore({})
	_time(BEGIN)
	await until(func():return _all("seed"),"all players see the same survey",RALLY)
	await _open(0)
	_point(0,Posts.POST)
	_point(1,ADDRESS+Vector2.RIGHT*.22)
	_point(2,ADDRESS+Vector2.LEFT*.22)
	_point(3,Survey.mouth(0)+Vector2.RIGHT*.64)
	_signal("keys")
	await until(func():return marker("guest-quote") and marker("late-quote") and marker("delver"),"two live quotes and one visitor in the mine",RALLY)
	verify(room.desk.pending.size()==2 and not room.housing.book.tenants,"no reservation while reading")
	_signal("claim")
	await until(func():return marker("guest-result") and marker("late-result"),"competing acknowledgements",RALLY)
	verify(marker("owner-guest")!=marker("owner-late"),"one winner")
	verify(members[1].story.coins+members[2].story.coins==START*2-Titles.RENT,"only one lease charged")
	verify(room.housing.book.tenants.size()==1 and room.depths.active.has(0),"one title while the mine stays occupied")
	print("HOME two live quotes, one payment, mine occupied")
	_signal("door-test")
	await until(func():return marker("lent"),"helper admitted",RALLY)
	var seat := 1 if marker("owner-guest") else 2
	place(seat,room.Shops.ORIGINS[HOUSE]+Vector3(-1.5,0,3.22))
	_signal("dinner")
	await until(func():return marker("seen") and marker("decorated"),"both see helper's work",RALLY)
	var owner: String = room.housing.book.tenants[HOUSE]
	verify(members[seat].body.occupied==room.housing.view.anchors[HOUSE].linen.node,"one seated friend and another editing")
	verify(room.housing.book.records[owner].layout.rush==[-9,5,2],"host received real furniture update")
	verify(members[1].body.shop_id==HOUSE and members[2].body.shop_id==HOUSE and not room.housing.view.room_set.visible,"two visitors inside without host visuals")
	var anchor = room.housing.view.anchors[HOUSE].rush
	verify(not members[1].body._free(anchor.node.global_position),"remote collision remains live")
	verify(party.progress.save(party)==OK,"save with invited helper and owner in the same room")
	print("HOME one key lent, two viewers, host on the road and fourth peer underground")

func _second_day() -> void:
	await until(func():return marker("second-day"),"rejoin in changed seats",RALLY)
	await until(func():return marker("recall") and marker("ousted") and marker("underground"),"revoke while arranging",RALLY)
	var owner: String = room.housing.book.tenants[HOUSE]
	var property: Dictionary = room.housing.book.records[owner]
	verify(not property.guests and not property.until and property.layout.rush==[-9,5,2],"replayed edit blocked and balance paid")
	verify(members[2].story.coins+members[3].story.coins==2*START-Titles.PRICE,"single purchase through two sessions")
	verify(room.depths.active.has(0) and room.depths.active.size()==1,"only other occupied floor simulated")
	verify(party.progress.save(party)==OK,"second complete checkpoint")
	print("HOME seat change, private balances, revoked preview, stale replay rejected, title permanent")

func _delve() -> void:
	if scene_id:
		await until(func():return marker("second-day") and _is_here(0),"rejoin in Orchard Mine",RALLY)
		_signal("underground")
	else:
		await _seed()
		await until(func():return marker("keys") and room.depths.prompt(room,room.story).begins_with("Enter "),"first lift",RALLY)
		await pad(A)
		await _own(0)
		_signal("delver")

func _wait_page(title: String) -> void:
	await until(func():return room.desk.panel.page_name==title and not room.desk.panel.waiting,"sheet "+title,PAGE_TIME)

func _option(label: String, next: String) -> void:
	for step in LIMIT:
		var focus := get_viewport().gui_get_focus_owner() as Button
		if focus and label in focus.text:
			await pad(A)
			await _wait_page(next)
			return
		await pad(DOWN)
	verify(false,"missing property option "+label+" on "+room.desk.panel.page_name)

func _inspect() -> void:
	await pad(ARRANGE)
	await _wait_page("root")

func _grant(label: String, seat: int) -> void:
	await _inspect()
	await _option("Friends","friends")
	await _option("P%d "%(seat+1),"key")
	await _option(label,"friends")
	await pad(B)
	await _wait_page("root")
	await pad(B)
	await _wait_page("")

func _right() -> int:
	return room.housing.view.lots.get(HOUSE,{}).get("role",-1)

func _edit_chair() -> void:
	await _inspect()
	await _option("Arrange","pieces")
	await _option("Rush","edit")

func _seed() -> void:
	await until(func():return sky.weather_seed==SURVEY_SEED,"survey agreed",RALLY)
	_signal(role+"-seed")

func _compete() -> void:
	await _seed()
	await until(func():return marker("keys") and room.outside and room.town.nearest()==HOUSE,"on the same mat",RALLY)
	await pad(A)
	await _wait_page("root")
	await _option("Rent","quote")
	_signal(role+"-quote")
	await until(func():return marker("claim"),"second quote",RALLY)
	var token:int = room.desk.panel.ticket
	await pad(A)
	await _wait_page("")
	await until(func():return _right()>=0,"replicated claim")
	var won := _right()==Titles.OWNER
	verify(room.story.coins==START-(Titles.RENT if won else 0),"one personal charge")
	party.counter_choice.rpc_id(party.SERVER,token,0,Vector3i.ZERO)
	if won:
		_signal("owner-"+role)
	else:
		verify(not room.housing.view.lots[HOUSE].has("layout"),"private contents not sent")
	_signal(role+"-result")
	await until(func():return marker("door-test"),"race checked",RALLY)
	if won:
		await public_cross()
		await until(func():return marker("locked") and room.shop_id==HOUSE,"private latch enforced")
		await _grant("Helper",3-party.slot)
		_signal("lent")
		await until(func():return marker("dinner") and room.nearest_chair()!=null,"beside the linen chair")
		await pad(A)
		await until(func():return room.sit_amount==1.,"seated owner watching the helper")
		_signal("seated")
		await until(func():return marker("decorated"),"helper places a chair",RALLY)
		await _verify_chair()
		_signal("seen")
	else:
		await pad(A)
		await _wait_page("root")
		verify(not room.portal.opening and room.outside,"a neighbour's key cannot open my latch")
		await pad(B)
		await _wait_page("")
		_signal("locked")
		await until(func():return _right()==Titles.HELP,"owner grants key",RALLY)
		await public_cross()
		await until(func():return marker("seated") and room.housing.seats(HOUSE).has("linen"),"helper sees the occupied chair",RALLY)
		await _edit_chair()
		await pad(ARRANGE)
		await pad(DOWN)
		verify(not room.desk.panel.place_button.disabled,"a seated guest does not block unrelated edits")
		await pad(A)
		await _wait_page("pieces")
		await pad(B)
		await _wait_page("root")
		await pad(B)
		await _wait_page("")
		await _verify_chair()
		_signal("decorated")

func _verify_chair() -> void:
	var interior = room.housing.view
	await until(func():return interior.lots[HOUSE].layout.rush==[-9,5,2],"helper's moved chair")
	verify(interior.models.rush.is_visible_in_tree() and interior.models.rush.global_position.is_equal_approx(
		room.Shops.ORIGINS.clover+Vector3(-4.5,0,2.5)),"same real mesh at both ends")
	verify(room.housing.book.tenants.is_empty() and not room.housing.book.records,"only the host holds the actual property book")

func _revisit() -> void:
	var own := marker("owner-"+role)
	await until(func():return marker("second-day") and room.shop_id==HOUSE and _right()==(Titles.OWNER if own else Titles.HELP),"saved permission and room",RALLY)
	await _verify_chair()
	if own:
		await until(func():return marker("in-preview"),"furniture preview opened",RALLY)
		await _grant("Take back",5-party.slot)
		await _inspect()
		await _option("Buy this home","quote")
		await _option("Confirm","root")
		verify(room.story.coins==START-Titles.PRICE,"credit on guest wallet")
		_signal("recall")
	else:
		await _edit_chair()
		var old:int = room.desk.panel.ticket
		var hold := InputEventJoypadButton.new()
		hold.button_index = JOY_BUTTON_LEFT_SHOULDER
		hold.pressed = true
		Input.parse_input_event(hold)
		await until(func():return room.housing.view.overview and room.housing.view.overview.current,"helper looking down at the room",PAGE_TIME)
		_signal("in-preview")
		await until(func():return _right()==Titles.PRIVATE and room.outside and not room.desk.panel.is_open(),"revoked key safely returns to street",RALLY)
		verify(room.orbit.lens.current and not room.housing.view.overview.current,"return to walking camera even with LB still held")
		hold.pressed = false
		Input.parse_input_event(hold)
		party.counter_choice.rpc_id(party.SERVER,old,0,Vector3i(7,5,1))
		verify(not room.housing.view.lots[HOUSE].has("layout") and not room.housing.view.ghost.visible,"dismissed preview no longer exposes contents")
		await pad(A)
		await _wait_page("root")
		verify(room.outside and not room.portal.opening,"key remains revoked")
		_signal("ousted")
