extends "res://room_3d/bag_panel.gd"
## The UI requests a single change. Only the solo story or the host can
## commit it. A visitor never sends a balance, a price or a new inventory.
const Storage := preload("res://room_3d/storage_view.gd")
const Receipt := preload("res://room_3d/trade_view.gd")
const TABS := ["My bag","Buy","Sell","Friends","Guide","Guild card"]
const VENDORS := {"mara":"Mara’s counter","toma":"Toma’s counter"}
const GRID_ORIGIN := Vector2(146,260)
const CARD := Vector2(139,99)
const SHOP_CARD := Vector2(290,224)
const GAP := 12
const COLUMNS := 4
const EMPTY := "Look for sparkling baskets in town. Sell your finds to Mara or Toma."
const VISIT := "The host saves your bag and Coin with this world."
const FRIEND_REFRESH := .4
enum Tab { BAG, BUY, SELL, FRIENDS, GUIDE, GUILD }

var tab := Tab.BAG
var vendor := ""
var trade: Dictionary = {}
var selected := ""
var pending := false
var storage: Storage
var _tabs: Array[Button] = []
var _cards := {}
var _detail: Panel
var _action: Button
var _exit: Button
var _heading: Label
var _friend_timer := 0.0
var _friends := {}
var _receipt := Receipt.new()

func open(at_counter := false) -> void:
	vendor = room.vendor_here()
	pending = false
	trade = {}
	_show_tab(Tab.BUY if at_counter and not vendor.is_empty() else Tab.BAG)

func open_storage() -> void:
	if is_open():
		return
	vendor = ""
	pending = false
	storage = Storage.new()
	room.fx.page("chest")
	storage.build(self)

func close() -> void:
	if storage:
		storage = null
		room.fx.close_chest()
		if _online():
			room.party.respond("")
	super.close()

func _online() -> bool:
	return room.party != null and room.party.active

func _show_tab(index: int) -> void:
	if pending or not trade.is_empty():
		return
	tab = index
	selected = ""
	_build()

func _build(message := "") -> void:
	var online := _online()
	var counter := VENDORS.has(vendor)
	var caption := "Your backpack" if tab == Tab.BAG else "Trade with friends"
	if tab in [Tab.BUY,Tab.SELL]:
		caption = room.Shops.NAMES[room.shop_id] if room.shop_id else VENDORS[vendor]
	if tab==Tab.GUILD:
		caption = "Adventurers’ Guild"
	if tab == Tab.GUIDE:
		caption = "Collection guide"
	var hint := VISIT if online else EMPTY
	if tab == Tab.GUIDE:
		hint = "All known goods. Open My bag to use the items you carry."
	elif tab == Tab.BUY:
		hint = "Purchases go straight into your bag. Equip accessories from My bag."
	elif tab == Tab.SELL:
		hint = "You can sell one at a time. Take off worn items before selling them."
	elif tab == Tab.FRIENDS:
		hint = "Both players review and confirm the same offer. You can cancel at any time."
	elif tab==Tab.GUILD:
		hint = "Your guild record travels with your character in this world."
	sheet("S T A R F A L L     /     "+("CO-OP VISIT" if online else "SOLO"),caption,message if message else hint)
	_tabs.clear()
	_cards.clear()
	_detail = null
	_action = null
	_friends.clear()
	for i in TABS.size():
		var locked: bool = (i==Tab.GUILD and not room.story.order.member) or (i in [Tab.BUY,Tab.SELL] and not counter) or (i == Tab.FRIENDS and not online)
		var name_tag: String = TABS[i]
		var tone := DISABLED if locked else (SELECTED if i == tab else 0)
		var b := button(page,Rect2(146+i*133,172,123,47),name_tag,_show_tab.bind(i),tone)
		_tabs.append(b)
	_exit = button(page,Rect2(992,585,140,48),"Close",close)
	var help := "LB / RB    Tabs" if room.hints.using_pad else "PgUp / PgDn    Tabs"
	label(page,Rect2(948,173,184,45),help,15,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if tab==Tab.GUILD:
		_guild_card()
	elif tab == Tab.FRIENDS:
		_build_friends()
	else:
		_grid()

func _guild_card() -> void:
	var order = room.story.order
	var card := panel(page,Rect2(146,253,444,286),Color("16474d"),GOLD,18)
	label(card,Rect2(28,21,391,32),"✦    C E N T R A L   S Q U A R E",16,GOLD)
	var name_label := label(card,Rect2(28,71,395,64),room.look.name,35,PAPER,true)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label(card,Rect2(28,142,391,36),"Beginner adventurer",23,MINT)
	label(card,Rect2(28,213,391,43),"Guild member   ·   Registration paid",18,PAPER)
	var record := panel(page,Rect2(609,253,519,286))
	Icon.place(record,"apple",Rect2(24,27,69,69))
	label(record,Rect2(105,31,392,54),order.TITLE,24,PAPER,true)
	var detail: String = order.status()
	if order.active():
		detail += "\n\nTake apples to Mara at Honey Loaf. Find a basket east of the lodge. Reward per signer   ·   %d Coin"%order.REWARD
	var requests = order.contracts
	if requests.current:
		var job: Dictionary = requests.JOBS[requests.current]
		detail = order.status()+"\n\n"+job.title+"   ·   %d Coin\n"%job.pay+job.where
	elif requests.receipts:
		detail += "\n\nPersonal deliveries   ·   %d of %d"%[requests.receipts.size(),requests.JOBS.size()]
	var notes := label(record,Rect2(29,89,467,184),detail,17,MINT)
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tabs[tab].grab_focus()

func _grid() -> void:
	var stock: Array = []
	var shop := tab == Tab.BUY
	for id in Goods.ITEMS:
		var item: Dictionary = Goods.ITEMS[id]
		if (shop and item.vendor == vendor and item.buy > 0) or (not shop and (tab == Tab.GUIDE or _count(id)>0)):
			stock.append(id)
	if tab == Tab.BAG and room.story.carrying_roll:
		stock.append("roll")
	var dim := SHOP_CARD if shop else CARD
	var step := dim+Vector2.ONE*GAP
	_heading = label(page,Rect2(146,223,600,35),"",15,MUTED)
	_heading.text = {Tab.BUY:"For sale today", Tab.SELL:"Goods to sell", Tab.GUIDE:"Town goods"}.get(tab,"Carrying")
	_heading.text += "     ·     %d item type%s"%[stock.size(),"" if stock.size()==1 else "s"]
	if stock.is_empty():
		_empty_bag()
		return
	var first_owned := ""
	for i in stock.size():
		var id: String = stock[i]
		var pos := GRID_ORIGIN+Vector2(i%COLUMNS,floori(float(i)/COLUMNS))*step
		var b := button(page,Rect2(pos,dim),"",_inspect.bind(id))
		_cards[id] = b
		var count := _count(id)
		var equipped: bool = room.story.equipped == id
		if count and first_owned.is_empty():
			first_owned = id
		var title := _title(id)
		var icon_size := 122 if shop else 46
		var item_icon := Icon.place(b,id,Rect2((dim.x-icon_size)*.5,13 if shop else 3,icon_size,icon_size))
		if not count and not shop:
			item_icon.modulate = Color(.84,.77,.96,.42)
		label(b,Rect2(0,dim.y-55,dim.x,25),title,19 if shop else 15,PAPER if count or shop else MUTED,shop,HORIZONTAL_ALIGNMENT_CENTER)
		var sub := "× %d"%count if count else "Not owned"
		if shop:
			sub = "%d Coin"%Goods.ITEMS[id].buy
		elif equipped:
			sub = "Worn  ·  × %d"%count
		elif id == "roll":
			sub = "Delivery"
		label(b,Rect2(0,dim.y-32,dim.x,22),sub,15,GOLD if shop else (MINT if count else MUTED),false,HORIZONTAL_ALIGNMENT_CENTER)
		b.focus_entered.connect(_select.bind(id))
		link(b,SIDE_TOP,_tabs[tab] if i<COLUMNS else _cards[stock[i-COLUMNS]])
		if i+COLUMNS >= stock.size():
			link(b,SIDE_BOTTOM,_exit)
	if shop:
		label(page,Rect2(146,495,590,62),"Each seller carries different goods. Both buy your finds.",16,MUTED)
	if not _cards.has(selected):
		selected = first_owned if first_owned else stock.front()
	_cards[selected].grab_focus()
	if not _detail:
		_select(selected)

func _empty_bag() -> void:
	selected = ""
	var card := panel(page,Rect2(146,260,986,300),Color("262037"))
	var selling := tab == Tab.SELL
	Icon.place(card,"apple",Rect2(457,22,72,72))
	label(card,Rect2(30,102,926,46),"No goods to sell" if selling else "Your bag is empty",28,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	label(card,Rect2(30,151,926,36),"Try the sparkling apple basket outside the lodge in Lantern Market.",18,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	var guide := button(card,Rect2(370,212,246,52),"Browse town goods",_show_tab.bind(Tab.GUIDE),PRIMARY)
	for b in _tabs:
		link(b,SIDE_BOTTOM,guide)
	link(guide,SIDE_TOP,_tabs[tab])
	link(guide,SIDE_BOTTOM,_exit)
	link(_exit,SIDE_TOP,guide)
	guide.grab_focus()

func _count(id: String) -> int:
	return int(room.story.carrying_roll) if id == "roll" else room.story.bag.get(id,0)

func _title(id: String) -> String:
	return "Honey roll" if id == "roll" else Goods.ITEMS[id].name

func _select(id: String) -> void:
	if _detail and id == selected:
		return
	if _detail:
		_detail.hide()
		_detail.queue_free()
	if _cards.has(selected):
		_cards[selected].add_theme_stylebox_override("normal",box(PLUM,EDGE))
	selected = id
	var stock: Dictionary = Goods.ITEMS.get(id,{})
	var tint: Color = stock.get("colour",GOLD)
	_cards[id].add_theme_stylebox_override("normal",box(PLUM.lerp(tint,.19),GOLD))
	for b in _tabs:
		link(b,SIDE_BOTTOM,_cards[id])
	_detail = panel(page,Rect2(766,243,366,320),Color("282238"),EDGE)
	var swatch := panel(_detail,Rect2(20,20,86,86),INK.lerp(tint,.21),tint,43)
	Icon.place(swatch,id,Rect2(7,7,72,72))
	label(_detail,Rect2(122,21,223,24),"ACCESSORY" if Goods.is_wearable(id) else ("DELIVERY" if id=="roll" else "GOODS"),14,MINT)
	label(_detail,Rect2(122,44,223,33),_title(id),22,PAPER,true)
	label(_detail,Rect2(122,77,209,23),"In bag   × %d"%_count(id),16,MUTED)
	var summary: String = stock.get("detail","Reserved for Toma. Find him beside the fountain in Central Square.")
	var info := label(_detail,Rect2(24,116,318,58),summary,17,PAPER)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var details := "Delivery reward   ·   %d Coin"%room.story.LUNCH_TIP
	var action := ""
	var words := "For Toma"
	var allowed := false
	if id != "roll":
		var count := _count(id)
		details = "Sells for %d Coin at either counter."%stock.sell
		if tab == Tab.GUIDE:
			if id in Goods.GATHERABLE:
				details = room.forage.DIRECTIONS[id]
			elif stock.vendor.is_empty():
				details = "Craft on Artisan Row."
			else:
				details = "Sold by %s for %d Coin."%[stock.vendor.capitalize(),stock.buy]
			words = "Open My bag" if count else "Not in your bag"
			if count:
				action = "locate"
				allowed = true
		elif tab == Tab.BUY:
			action = "buy"
			allowed = room.story.coins >= stock.buy and count < Goods.STACK_LIMIT
			words = "Buy one   ·   %d Coin"%stock.buy if allowed else ("Stack full" if count>=Goods.STACK_LIMIT else "Need more Coin")
		elif tab == Tab.SELL:
			action = "sell"
			allowed = Goods.available(room.story,id)>0
			words = "Sell one   ·   +%d Coin"%stock.sell if allowed else ("Equipped" if count else "Not in bag")
		elif count and stock.wearable:
			action = "unequip" if room.story.equipped==id else "equip"
			words = "Take off" if action == "unequip" else "Equip accessory"
			allowed = true
		elif count and id in room.story.Meals.RESTORE and not VENDORS.has(vendor):
			action = "eat"
			allowed = room.story.satiety<room.story.Meals.CAP
			details = "Fullness   ·   %d%%"%room.story.Meals.percent(room.story)
			words = "Eat one   ·   +%d%%"%room.story.Meals.RESTORE[id] if allowed else "Already full"
		elif count and VENDORS.has(vendor):
			action = "sell"
			words = "Sell one   ·   +%d Coin"%stock.sell
			allowed = true
		elif id in Goods.GATHERABLE:
			details = room.forage.DIRECTIONS[id]
			words = "Sell to Mara or Toma" if count else "Gather in town"
		elif stock.vendor.is_empty():
			words = "Sell to Mara or Toma" if count else "Craft on Artisan Row"
		else:
			words = "Sold by %s   ·   %d Coin"%[stock.vendor.capitalize(),stock.buy]
			if vendor == stock.vendor:
				action = "buy"
				allowed = room.story.coins >= stock.buy
				words = "Buy one   ·   %d Coin"%stock.buy if allowed else "Need more Coin"
	var detail := label(_detail,Rect2(24,176,318,66),details,16,MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action = button(_detail,Rect2(22,248,322,51),words,_request.bind(action,id),PRIMARY if allowed else DISABLED)
	link(_action,SIDE_LEFT,_cards[id])
	link(_action,SIDE_BOTTOM,_exit)
	link(_action,SIDE_TOP,_tabs[tab])
	link(_exit,SIDE_TOP,_cards[id])
	for i in _cards.size():
		var card: Button = _cards.values()[i]
		if i%COLUMNS == COLUMNS-1 or i == _cards.size()-1:
			link(card,SIDE_RIGHT,_action if allowed else _exit)

func _inspect(id: String) -> void:
	_select(id)
	if not _action.disabled:
		_action.grab_focus()

func _request(kind: String, id: String) -> void:
	if pending or not trade.is_empty() or not is_open():
		return
	if kind == "locate":
		tab = Tab.BAG
		selected = id
		_build()
		return
	pending = true
	room.inventory_action(kind,id,vendor)

func changed(message: String) -> void:
	pending = false
	if not is_open():
		if not message.is_empty():
			room.hud.notify(message)
	elif storage:
		storage.build(self,message)
	elif trade.is_empty():
		_build(message)

func _build_friends() -> void:
	label(page,Rect2(146,245,920,44),"Invite a nearby friend",26,PAPER,true)
	var members: Dictionary = room.party.play.members
	for number in members:
		if number == room.party.slot:
			continue
		var row := _friends.size()
		var y := 303+86*row
		var b := button(page,Rect2(146,y,986,72),"",_invite.bind(number))
		_friends[number] = b
		b.set_meta("visitor",members[number].body.get_instance_id())
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		label(b,Rect2(26,0,506,72),friend_name(number),21,room.party.Menu.COLOURS[number],true)
		var range_text := label(b,Rect2(546,0,405,72),"",17,PAPER,false,HORIZONTAL_ALIGNMENT_RIGHT)
		b.set_meta("distance",range_text)
	if _friends.is_empty():
		label(page,Rect2(146,318,970,48),"When a friend joins your game, you can invite them here.",19,MUTED)
		_tabs[tab].grab_focus()
	else:
		_update_friends()
		_friends.values().front().grab_focus()

func _process(delta: float) -> void:
	if not is_open() or storage or not trade.is_empty() or tab != Tab.FRIENDS:
		return
	_friend_timer -= delta
	if _friend_timer <= 0:
		_friend_timer = FRIEND_REFRESH
		_update_friends()

func _update_friends() -> void:
	var members: Dictionary = room.party.play.members
	if members.size() != _friends.size()+1 or not members.has_all(_friends.keys()):
		_build()
		return
	for number in _friends:
		var other = members[number].body
		if _friends[number].get_meta("visitor") != other.get_instance_id():
			_build()
			return
		var dist: float = other.actor.position.distance_to(room.actor.position)
		var words := "Invite to trade"
		if other.shop_id!=room.shop_id or other.in_guild!=room.in_guild or other.in_tavern!=room.in_tavern or other.outside!=room.outside:
			if other.shop_id:
				words = room.Shops.NAMES[other.shop_id]
			elif other.in_guild:
				words = "Adventurers’ Guild"
			elif other.in_tavern:
				words = "The Starling"
			else:
				words = "Outside" if other.outside else "Inside the lodge"
		elif other.rest_left>0:
			words = "Resting"
		elif not room.lodge.visible_to_guest(other):
			words = "Meet in the common room"
		elif dist > room.party.TRADE_RANGE:
			words = "%.1f m away   ·   Get within %d m"%[dist,room.party.TRADE_RANGE]
		elif other.occupied:
			words = "Seated"
		_friends[number].get_meta("distance").text = words

func _invite(number: int) -> void:
	if not pending and trade.is_empty():
		if _friends.has(number) and (not room.party.play.members.has(number) or
				_friends[number].get_meta("visitor") != room.party.play.members[number].body.get_instance_id()):
			_build("That friend left the game.")
			return
		pending = true
		room.party.trade_action("invite",{"target":number})

func receive(state: Dictionary, message: String) -> void:
	pending = false
	var previous: Dictionary = trade
	trade = state.duplicate(true)
	if trade.is_empty():
		if not previous.is_empty() and is_open():
			close()
		elif is_open():
			status.text = message
			return
		if message:
			room.hud.notify(message)
		return
	_receipt.show_state(self,message,previous.get("stage","") != trade.stage)

func send(kind: String, offer: Dictionary = {}) -> void:
	if trade.is_empty() or (pending and kind != "cancel"):
		return
	var data := {"id":trade.id,"revision":trade.revision}
	if kind == "offer":
		data.offer = offer
	pending = true
	room.party.trade_action(kind,data)

func _input(event: InputEvent) -> void:
	if not is_open() or not event.is_pressed() or event.is_echo():
		return
	if storage:
		if storage.input(self,event):
			get_viewport().set_input_as_handled()
		return
	var focus := get_viewport().gui_get_focus_owner()
	var pad := event is InputEventJoypadButton
	var cancel: bool = event.is_action_pressed("ui_cancel") or (pad and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_Y,JOY_BUTTON_START]) or (event is InputEventKey and event.keycode in [KEY_I,KEY_F2])
	if cancel:
		get_viewport().set_input_as_handled()
		if trade.is_empty():
			close()
		else:
			send("cancel")
	elif pad and event.button_index == JOY_BUTTON_A and focus is Button and not focus.disabled and page.is_ancestor_of(focus):
		get_viewport().set_input_as_handled()
		focus.pressed.emit()
	elif trade.is_empty() and ((pad and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]) or
			(event is InputEventKey and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN])):
		get_viewport().set_input_as_handled()
		var forward: bool = event.button_index == JOY_BUTTON_RIGHT_SHOULDER if pad else event.keycode == KEY_PAGEDOWN
		var direction := 1 if forward else -1
		for step in range(1,TABS.size()+1):
			var i := wrapi(tab+direction*step,0,TABS.size())
			if not _tabs[i].disabled:
				_show_tab(i)
				break
