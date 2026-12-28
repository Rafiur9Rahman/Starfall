extends "res://room_3d/bag_panel.gd"
## The UI requests a single change. Only the solo story or the host can
## commit it. A visitor never sends a balance, a price or a new inventory.
const Storage := preload("res://room_3d/storage_view.gd")
const Receipt := preload("res://room_3d/trade_view.gd")
const GuildOffers := preload("res://room_3d/guild_offers.gd")
const GuildArt := preload("res://room_3d/guild_art.gd")
const Tin := preload("res://room_3d/blue_tin.gd")
const TABS := ["Item Box","Buy","Sell","Friends","Guide","Space","Guild card","Whistle"]
const VENDORS := {"mara":"Mara’s counter","toma":"Toma’s counter","dain":"Cinderbell Forge"}
# A permanent key item like the whistle. It is never in the tradable
# goods catalogue, the paid costume slot, or a hosted offer.
const STARTER := "cinderbell"
const GRID_ORIGIN := Vector2(146,260)
const CARD := Vector2(139,99)
const SHOP_CARD := Vector2(290,145)
const DENSE_CARD := Vector2(139,70)
const WIDE_STOCK := 16
const WIDE_COLUMNS := 5
const WIDE_CARD := Vector2(109,70)
const FULL_CARD := Vector2(109,54)
const FULL_ROW := 4
const CATALOG_CARD := Vector2(109,46)
const CATALOG_GAP := 5
const TALL_CARD_COUNT := 12
const SHOP_COLUMNS := 2
const TAB_STRIDE := 113
const GAP := 12
const COLUMNS := 4
const EMPTY := "Look for sparkling baskets in town. Sell your finds to Mara or Toma."
const VISIT := "Your Item Box and money are saved with this world."
const FRIEND_REFRESH := .4
enum Tab { BAG, BUY, SELL, FRIENDS, GUIDE, SPACE, GUILD, WHISTLE }

var tab := Tab.BAG
var _review_space := false
var _columns := COLUMNS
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
var _guild_status:Label
var _guild_action:Button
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
	_review_space = false
	tab = index
	selected = ""
	_build()

func _build(message := "") -> void:
	var online := _online()
	var counter := VENDORS.has(vendor)
	var caption := "Item Box" if tab == Tab.BAG else "Trade with friends"
	if tab in [Tab.BUY,Tab.SELL]:
		caption = room.Shops.NAMES[room.shop_id] if room.shop_id else VENDORS[vendor]
	if tab==Tab.GUILD:
		caption = "Adventurers’ Guild"
	if tab == Tab.GUIDE:
		caption = "Collection guide"
	if tab == Tab.SPACE:
		caption = "Item Box space"
	if tab==Tab.WHISTLE:
		caption = "Horse whistle"
	var hint := VISIT if online else EMPTY
	if tab==Tab.WHISTLE:
		hint = "A personal keepsake from Orchard Stables. Takes no space and stays with you."
	elif tab == Tab.GUIDE:
		hint = "Select a good you own to find it in your Item Box."
	elif tab == Tab.BUY:
		hint = "Open your Item Box to use purchases and equip accessories."
	elif tab == Tab.SELL:
		hint = "You can sell one at a time. Take off worn items before selling them."
	elif tab == Tab.FRIENDS:
		hint = "Both players review and confirm the same offer. You can cancel at any time."
	elif tab==Tab.GUILD:
		hint = "One card for all eight offices. The blue tin travels outside your Item Box."
		if room.story.order.book.counter.held:
			hint = "Held at any Monster desk    ·    "+GuildOffers.Butcher.summary(room.story.order.book.counter.held)
	elif tab==Tab.SPACE:
		hint = "Room keys, money and delivery parcels take no space."
	if room.story.flour.carrying() and tab in [Tab.SPACE,Tab.BAG]:
		hint = "Carrying Suncrest flour for the Sleeping Stag. The parcel takes no space."
	if tab==Tab.BAG and room.training.eligible(room):
		hint = room.training.panel.inventory_line()
	sheet("S T A R F A L L     /     "+("CO-OP VISIT" if online else "SOLO"),caption,message if message else hint)
	_tabs.clear()
	_cards.clear()
	_detail = null
	_action = null
	_friends.clear()
	var whistle: bool = room.story.horse!="" or room.story.Whistle.included(room.story)
	var stride := 99 if whistle else TAB_STRIDE
	for i in TABS.size():
		var locked: bool = (i==Tab.WHISTLE and not whistle) or (i==Tab.GUILD and not room.story.order.member) or (i in [Tab.BUY,Tab.SELL] and not counter) or (i == Tab.FRIENDS and not online)
		var name_tag: String = TABS[i]
		var tone := DISABLED if locked else (SELECTED if i == tab else 0)
		var b := button(page,Rect2(146+i*stride,172,stride-8,47),name_tag,_show_tab.bind(i),tone)
		b.add_theme_font_size_override("font_size",16 if stride==TAB_STRIDE else 15)
		if i==Tab.WHISTLE and locked:
			b.hide()
		_tabs.append(b)
	_exit = button(page,Rect2(992,585,140,48),"Close",close)
	var help := "LB / RB    Tabs" if room.hints.using_pad else "PgUp / PgDn    Tabs"
	label(page,Rect2(948,173,184,45),help,15,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	if tab==Tab.WHISTLE:
		_whistle()
	elif tab==Tab.GUILD:
		_guild_card()
	elif tab==Tab.SPACE:
		_space()
	elif tab == Tab.FRIENDS:
		_build_friends()
	else:
		_grid()

func _whistle() -> void:
	var horse: String = room.story.horse
	var style: int = room.ride.Horse.NAMES.find(horse)
	var follow: bool = room.ride.index>=0 and not room.ride.mounted
	var available: bool = room.outside and not room.ride.mounted and not room.portal.opening
	var profile := panel(page,Rect2(146,251,432,310),Color("163e43"),Color("489889"),17)
	label(profile,Rect2(26,20,382,30),"O R C H A R D    S T A B L E S",15,GOLD)
	if not horse:
		_boarding(profile)
		return
	var seal := Control.new()
	profile.add_child(seal)
	seal.position = Vector2(92,124)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.draw.connect(_insignia.bind(seal,style))
	label(profile,Rect2(177,81,230,42),horse,29,PAPER,true)
	var state := "In the saddle" if room.ride.mounted else ("At your side" if follow else "In the whistle")
	label(profile,Rect2(177,124,230,36),state,18,MINT)
	var intro := label(profile,Rect2(27,201,375,86),room.story.Whistle.NOTES[style],17,PAPER)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var usage := panel(page,Rect2(598,251,534,310))
	var key := "D-pad Left" if room.hints.using_pad else "H"
	label(usage,Rect2(31,24,476,40),"Whistle   ·   "+key,24,PAPER,true)
	var ride_key := "A" if room.hints.using_pad else "E"
	var fast_key := "B" if room.hints.using_pad else "Shift"
	var words := "%s calls or recalls on open ground. Use %s to mount and dismount. Hold %s to gallop. After a ride, %s follows until you recall or go indoors."%[key,ride_key,fast_key,horse]
	var help := label(usage,Rect2(32,80,468,125),words,18,MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var action := ("Recall " if follow else "Call ")+horse
	if not available:
		action = "Dismount first" if room.ride.mounted else "Use outdoors"
	_action = button(usage,Rect2(30,227,474,55),action,_call_horse,PRIMARY if available else DISABLED)
	if available:
		link(_action,SIDE_TOP,_tabs[tab])
		link(_action,SIDE_BOTTOM,_exit)
		link(_exit,SIDE_TOP,_action)
		_action.grab_focus()
	else:
		_tabs[tab].grab_focus()

func _boarding(profile: Control) -> void:
	var names: Array = room.ride.Horse.NAMES
	const SPACING := 96.
	for i in names.size():
		var seal := Control.new()
		profile.add_child(seal)
		seal.position = Vector2(72.+i*SPACING,126)
		seal.scale = Vector2.ONE*.60
		seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seal.draw.connect(_insignia.bind(seal,i))
		label(profile,Rect2(24.+i*SPACING,174,SPACING,28),names[i],16,PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	label(profile,Rect2(24,234,384,36),"One horse included",23,MINT,true,HORIZONTAL_ALIGNMENT_CENTER)
	var usage := panel(page,Rect2(598,251,534,310))
	label(usage,Rect2(31,24,476,40),"Sleeping Stag whistle",24,PAPER,true)
	var words := "Take the west road past Windmill Farm. Meet the horses by the rail. Choose any one for free. Your choice is permanent. You can keep your room while you’re out."
	var intro := label(usage,Rect2(32,80,468,125),words,18,MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pinned: bool = room.atlas.routes.goal.is_finite()
	var action := "Replace pin with Orchard Stables" if pinned else "Mark Orchard Stables"
	_action = button(usage,Rect2(30,227,474,55),action,_mark_stable,PRIMARY)
	link(_action,SIDE_TOP,_tabs[tab])
	link(_action,SIDE_BOTTOM,_exit)
	link(_exit,SIDE_TOP,_action)
	_action.grab_focus()

func _mark_stable() -> void:
	if pending or not room.story.Whistle.included(room.story):
		return
	close()
	var title: String = room.story.Whistle.STABLE
	if room.atlas.mark(room.town.stable.PIN,title):
		room.hud.notify("Orchard Stables marked   ·   Follow the west road")
	else:
		room.hud.notify(room.atlas.warning)

func _insignia(seal: Control, style: int) -> void:
	var marks: Array = room.ride.Horse.MARKS[style]
	seal.draw_circle(Vector2.ZERO,61,GOLD,true,-1,true)
	seal.draw_circle(Vector2.ZERO,58,Color("122830"),true,-1,true)
	var line := PackedVector2Array([Vector2(-30,30),Vector2(-26,-6),Vector2(-8,-27),Vector2(-11,-44),Vector2(4,-35),Vector2(11,-42),Vector2(17,-18),Vector2(39,5),Vector2(34,18),Vector2(22,17),Vector2(5,7),Vector2(14,30)])
	seal.draw_colored_polygon(line,Color(marks[0]))
	seal.draw_polyline(line,GOLD,2,true)
	seal.draw_circle(Vector2(10,-9),4,INK)
	seal.draw_circle(Vector2(11,-10),1.5,PAPER)
	seal.draw_line(Vector2(23,-8),Vector2(12,11),GOLD,4,true)
	seal.draw_arc(Vector2.ZERO,47,.36,2.74,36,MINT,2,true)

func _call_horse() -> void:
	if not pending:
		close()
		room.sound_whistle()

func _space() -> void:
	var size: int = room.story.box_slots
	var used: int = room.story.bag.size()
	var offer: Dictionary = Goods.EXPANSION.get(size,{})
	var shelf := panel(page,Rect2(146,251,470,310),Color("193c42"),Color("458882"),17)
	Icon.place(shelf,"parcel",Rect2(31,22,72,72))
	label(shelf,Rect2(124,26,310,28),"P E R S O N A L    S T O R A G E",15,MINT)
	label(shelf,Rect2(124,51,313,42),"%d of %d spaces used"%[used,size],25,PAPER,true)
	# One cell per purchased space.
	const PER_ROW := 8
	for i in size:
		var fill := MINT if i<used else Color("163137")
		var cell := panel(shelf,Rect2(32+i%PER_ROW*52,120+floori(float(i)/PER_ROW)*31,44,21),fill,Color("458882"),5)
		if i<used:
			label(cell,Rect2(0,-1,44,22),"✓",14,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	label(shelf,Rect2(31,251,418,32),"One space holds up to %d of the same good."%Goods.STACK_LIMIT,17,PAPER)
	var quote := panel(page,Rect2(634,251,498,310))
	if offer.is_empty():
		label(quote,Rect2(30,53,433,48),"Fully expanded",28,PAPER,true)
		label(quote,Rect2(30,111,433,44),"All %d spaces are yours."%size,19,MINT)
		_action = button(quote,Rect2(29,220,438,56),"Back to Item Box",_show_tab.bind(Tab.BAG),PRIMARY)
		_action.grab_focus()
	else:
		var cost: int = offer.cost
		var can_buy: bool = room.story.coins>=cost
		var title := "Confirm expansion" if _review_space else "Add %d spaces"%(offer.to-size)
		label(quote,Rect2(31,26,429,44),title,27,PAPER,true)
		label(quote,Rect2(32,83,425,34),"%d spaces   →   %d spaces, permanently"%[size,offer.to],19,PAPER)
		label(quote,Rect2(32,123,425,34),"One payment   ·   "+Money.amount(cost),20,GOLD,true)
		label(quote,Rect2(32,161,425,34),Money.after(room.story.coins,cost),18,MINT)
		if _review_space:
			var back := button(quote,Rect2(29,220,144,56),"Cancel",_show_tab.bind(Tab.SPACE))
			_action = button(quote,Rect2(186,220,281,56),"Pay "+Money.amount(cost),_request.bind("expand",str(size)),PRIMARY if can_buy else DISABLED)
			if can_buy:
				link(back,SIDE_RIGHT,_action)
				link(_action,SIDE_LEFT,back)
			back.grab_focus()
		else:
			_action = button(quote,Rect2(29,220,438,56),"Review expansion" if can_buy else "Insufficient funds",_review,PRIMARY if can_buy else DISABLED)
			if can_buy:
				_action.grab_focus()
			else:
				_tabs[tab].grab_focus()
	if not _action.disabled:
		link(_action,SIDE_TOP,_tabs[tab])
		link(_action,SIDE_BOTTOM,_exit)
		link(_exit,SIDE_TOP,_action)

func _review() -> void:
	if pending or tab!=Tab.SPACE or not is_open():
		return
	_review_space = true
	_build()

func _guild_card() -> void:
	var order = room.story.order
	var card := panel(page,Rect2(146,243,444,153),Color("16474d"),GOLD,18)
	label(card,Rect2(25,14,391,29),"✦    EIGHT TOWNS   /   GUILD",16,GOLD)
	var name_label := label(card,Rect2(25,44,395,51),room.look.name,32,PAPER,true)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label(card,Rect2(25,101,391,33),GuildOffers.Standing.title(order)+"    ·    "+GuildOffers.Standing.progress(order),18,MINT)
	var letter := panel(page,Rect2(146,409,444,149),Color("3d3046"),EDGE,15)
	var badge := Control.new()
	letter.add_child(badge)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(func(): GuildArt.tin(badge,Vector2(57,47),.44,false))
	label(letter,Rect2(108,12,318,35),Tin.TITLE,21,PAPER,true)
	_guild_status = label(letter,Rect2(108,44,325,51),"",16,MINT)
	_guild_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guild_action = button(letter,Rect2(24,98,396,40),"",_pin_job)
	update_guild()
	link(_tabs[tab],SIDE_BOTTOM,_guild_action)
	link(_guild_action,SIDE_TOP,_tabs[tab])
	link(_guild_action,SIDE_RIGHT,_exit)
	var record := panel(page,Rect2(609,243,519,315))
	if order.book.work or order.book.escort.who:
		_regional(record)
		_tabs[tab].grab_focus()
		return
	Icon.place(record,"apple",Rect2(24,27,69,69))
	label(record,Rect2(105,31,392,54),order.TITLE,24,PAPER,true)
	var detail: String = order.status()
	if order.active():
		detail += "\n\nTake apples to Mara at Honey Loaf. Find a basket east of the lodge. Reward per signer   ·   %s"%Money.amount(order.REWARD)
	var requests = order.contracts
	if requests.current:
		var job: Dictionary = requests.JOBS[requests.current]
		detail = order.status()+"\n\n"+job.title+"   ·   %s\n"%Money.amount(job.pay)+job.where
	elif requests.receipts:
		detail += "\n\nPersonal deliveries   ·   %d of %d"%[requests.receipts.size(),requests.JOBS.size()]
	var notes := label(record,Rect2(29,89,467,201),detail,17,MINT)
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tabs[tab].grab_focus()

func _regional(record) -> void:
	var id:String = room.story.order.book.work
	var city := GuildOffers.Orders.CAPITAL
	var guard = room.story.order.book.escort
	var info := GuildOffers.result(room,city,id) if id else GuildOffers.escort_info(room,guard.who)
	if guard.ready:
		info.pin = GuildOffers.nearest_office(room)
	Icon.place(record,info.icon,Rect2(24,25,69,69))
	label(record,Rect2(105,25,395,51),info.title,22,PAPER,true)
	var caption := "%s   ·   %s\n\n%s\n\n%s"%[info.section,info.price,info.status,info.tip]
	var desc := label(record,Rect2(29,91,459,152),caption,17,MINT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if info.pin:
		var go := button(record,Rect2(29,254,457,42),"Mark "+info.pin,func():
			close()
			GuildOffers.pin(room,info))
		link(_guild_action,SIDE_RIGHT,go)
		link(go,SIDE_LEFT,_guild_action)
		link(go,SIDE_TOP,_tabs[tab])
		link(go,SIDE_RIGHT,_exit)

func _delivery_pin() -> String:
	var tin:Tin = room.story.order.tin
	if tin.destination():
		return tin.destination()
	if tin.stage==Tin.Stage.OUTBOUND:
		return Tin.MEETING
	if tin.stage==Tin.Stage.OPEN or tin.amount_due():
		return room.town.Posts.PIN if room.actor.position.z<room.town.guild_posts.post.z else "Guild Hall"
	return Tin.OVEN

func update_guild() -> void:
	if not is_open() or tab!=Tab.GUILD or not is_instance_valid(_guild_status):
		return
	var tin:Tin = room.story.order.tin
	_guild_status.text = tin.receipt() if tin.receipt() else tin.status()
	_guild_action.text = "Mark "+_delivery_pin()

func _pin_job() -> void:
	var site := _delivery_pin()
	close()
	if room.atlas.mark(room.atlas.places[site],site):
		room.hud.notify("Route marked   ·   "+site)
	else:
		room.hud.notify("No clear path to "+site)

func _grid() -> void:
	var stock: Array = []
	var shop := tab == Tab.BUY
	for id in Goods.ITEMS:
		var item: Dictionary = Goods.ITEMS[id]
		if (shop and item.vendor == vendor and item.buy > 0) or (not shop and (tab == Tab.GUIDE or (_count(id)>0 and (tab!=Tab.SELL or item.sell>0)))):
			stock.append(id)
	if tab==Tab.BAG and room.training.has_starter():
		stock.append(STARTER)
	if tab == Tab.BAG and room.story.carrying_roll:
		stock.append("roll")
	var dense := stock.size()>TALL_CARD_COUNT
	_columns = SHOP_COLUMNS if shop else COLUMNS
	var dim := SHOP_CARD if shop else (DENSE_CARD if dense else CARD)
	if not shop and stock.size()>WIDE_STOCK:
		_columns = WIDE_COLUMNS
		dim = WIDE_CARD
	var packed := not shop and stock.size()>WIDE_COLUMNS*FULL_ROW
	var catalog := not shop and stock.size()>WIDE_COLUMNS*WIDE_COLUMNS
	if packed:
		dim = CATALOG_CARD if catalog else FULL_CARD
	var step := dim+Vector2(GAP,CATALOG_GAP if catalog else (8 if dense else GAP))
	_heading = label(page,Rect2(146,223,600,35),"",15,MUTED)
	_heading.text = {Tab.BUY:"For sale today", Tab.SELL:"Goods to sell", Tab.GUIDE:"Town goods"}.get(tab,"Carrying")
	_heading.text += "     ·     %d item type%s"%[stock.size(),"" if stock.size()==1 else "s"]
	if tab in [Tab.BAG,Tab.SELL,Tab.BUY]:
		_heading.text = ("For sale" if shop else "In your box")+"     ·     %d / %d spaces used"%[room.story.bag.size(),room.story.box_slots]
	if shop and "apple" in stock:
		stock.erase("apple")
		stock.append("apple")
	if stock.is_empty():
		_empty_bag()
		return
	var first_owned := ""
	for i in stock.size():
		var id: String = stock[i]
		var pos := GRID_ORIGIN+Vector2(i%_columns,floori(float(i)/_columns))*step
		var b := button(page,Rect2(pos,dim),"",_inspect.bind(id))
		_cards[id] = b
		var count := _count(id)
		var equipped: bool = room.story.equipped == id
		if count and first_owned.is_empty():
			first_owned = id
		var title := _title(id)
		var icon_size := 76 if shop else (20 if catalog else 23 if packed else 30 if dense else 46)
		var origin := Vector2(17,34) if shop else Vector2((dim.x-icon_size)*.5,3)
		if packed:
			origin = Vector2(9,2 if catalog else 4)
		var item_icon := Icon.place(b,_icon(id),Rect2(origin,Vector2.ONE*icon_size))
		if not count and not shop:
			item_icon.modulate = Color(.84,.77,.96,.42)
		var box := Rect2(100,43,179,30) if shop else Rect2(0,30 if dense else 44,dim.x,22)
		if packed:
			box = Rect2(0,21 if catalog else 26,dim.x,22)
		var align := HORIZONTAL_ALIGNMENT_LEFT if shop else HORIZONTAL_ALIGNMENT_CENTER
		label(b,box,title,19 if shop else (13 if _columns==WIDE_COLUMNS else 15),PAPER if count or shop else MUTED,shop,align)
		var sub := "× %d"%count if count else "Not owned"
		if shop:
			sub = "%s"%Money.amount(Goods.ITEMS[id].buy)
		elif equipped:
			sub = "Worn  ·  × %d"%count
		elif id==STARTER:
			sub = "Drawn" if room.training.blade_equipped() else "Stowed"
		elif id == "roll":
			sub = "Delivery"
		box.position.y += 32 if shop else (17 if dense else 23)
		if packed:
			box = Rect2(31,1 if catalog else 5,dim.x-31,23)
		label(b,box,sub,17 if shop else 12 if packed else 14,GOLD if shop else (MINT if count else MUTED),false,align)
		b.focus_entered.connect(_select.bind(id))
		link(b,SIDE_TOP,_tabs[tab] if i<_columns else _cards[stock[i-_columns]])
		if i+_columns >= stock.size():
			link(b,SIDE_BOTTOM,_exit)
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
	label(card,Rect2(30,102,926,46),"No goods to sell" if selling else "Your Item Box is empty",28,PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	label(card,Rect2(30,151,926,36),"Try the sparkling apple basket outside the lodge in Lantern Market.",18,MUTED,false,HORIZONTAL_ALIGNMENT_CENTER)
	var guide := button(card,Rect2(370,212,246,52),"Browse town goods",_show_tab.bind(Tab.GUIDE),PRIMARY)
	for b in _tabs:
		link(b,SIDE_BOTTOM,guide)
	link(guide,SIDE_TOP,_tabs[tab])
	link(guide,SIDE_BOTTOM,_exit)
	link(_exit,SIDE_TOP,guide)
	guide.grab_focus()

func _icon(id: String) -> String:
	return "wood_blade" if id==STARTER else id

func _count(id: String) -> int:
	if id==STARTER:
		return int(room.training.has_starter())
	return int(room.story.carrying_roll) if id == "roll" else room.story.bag.get(id,0)

func _title(id: String) -> String:
	if id==STARTER:
		return "Cinderbell"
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
	Icon.place(swatch,_icon(id),Rect2(7,7,72,72))
	var category: String = "ACCESSORY" if Goods.is_wearable(id) else ("DELIVERY" if id=="roll" else "GOODS")
	label(_detail,Rect2(122,21,223,24),"SWORD" if id==STARTER else category,14,MINT)
	label(_detail,Rect2(122,44,223,33),_title(id),22,PAPER,true)
	label(_detail,Rect2(122,77,209,23),"Yours   ·   No space used" if id==STARTER else "In box   × %d"%_count(id),16,MUTED)
	var summary: String = stock.get("detail","Reserved for Toma. Find him beside the fountain in Central Square.")
	if id==STARTER:
		summary = "Your Adventurer’s sword. Draw it on foot at the training yard, in wild habitats or underground."
	var info := label(_detail,Rect2(24,116,318,58),summary,17,PAPER)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var details := "Delivery reward   ·   %s"%Money.amount(room.story.LUNCH_TIP)
	var action := ""
	var words := "For Toma"
	var allowed := false
	if id==STARTER:
		action = "blade"
		allowed = room.training.eligible(room)
		details = "D-pad Up   ·   Draw or toggle shield\nLeft stick press   ·   Stow" if room.hints.using_pad else "1   ·   Draw or toggle shield\nC   ·   Stow"
		words = ("Stow sword" if room.training.blade_equipped() else "Draw sword") if allowed else "Stowed for safety"
	elif id != "roll":
		var count := _count(id)
		details = "Sells for %s at a market counter."%Money.amount(stock.sell)
		if tab == Tab.GUIDE:
			if id=="rings":
				details = "Dry an apple at Quay Stores on South Quay."
			elif id in Goods.WILD_FINDS:
				details = Goods.WILD_FINDS[id]
			elif id in Goods.GATHERABLE:
				details = room.forage.DIRECTIONS[id]
			elif stock.vendor.is_empty():
				details = "Order on Artisan Row."
			else:
				details = "Sold by %s for %s."%[stock.vendor.capitalize(),Money.amount(stock.buy)]
			words = "Open Item Box" if count else "Not in your box"
			if count:
				action = "locate"
				allowed = true
		elif tab == Tab.BUY:
			action = "buy"
			details = "Buy   "+Money.short(stock.buy)+"   ·   Sell   "+Money.short(stock.sell)+"\n"+Money.after(room.story.coins,stock.buy)
			allowed = room.story.coins >= stock.buy and Goods.can_add(room.story,id)
			words = "Buy one   ·   %s"%Money.amount(stock.buy) if allowed else ("Stack full" if count>=Goods.STACK_LIMIT else ("Item Box full" if not Goods.can_add(room.story,id) else "Insufficient funds"))
		elif tab == Tab.SELL:
			action = "sell"
			details = "After sale   "+Money.wallet(room.story.coins+stock.sell)
			allowed = Goods.available(room.story,id)>0 and room.story.coins<=Goods.MAX_COIN-stock.sell
			words = "Sell one   ·   +%s"%Money.amount(stock.sell) if allowed else ("Equipped" if count else "Not in box")
		elif count and stock.wearable:
			action = "unequip" if room.story.equipped==id else "equip"
			words = "Take off" if action == "unequip" else "Equip accessory"
			allowed = true
		elif count and id in room.story.Meals.RESTORE and not VENDORS.has(vendor):
			action = "eat"
			allowed = room.story.satiety<room.story.Meals.CAP
			details = "Fullness   ·   %d%%"%room.story.Meals.percent(room.story)
			words = "Eat one   ·   +%d%%"%room.story.Meals.RESTORE[id] if allowed else "Already full"
		elif count and VENDORS.has(vendor) and stock.sell>0:
			action = "sell"
			words = "Sell one   ·   +%s"%Money.amount(stock.sell)
			allowed = true
		elif id=="rings":
			details = "Sell at your own counter on South Quay."
			words = "Visit Quay Stores"
		elif id==Goods.WHOLE:
			details = "A Guild pays 1 Gold or lets you keep the cuts you want."
			words = "Visit the Monster desk"
		elif id in Goods.WILD_FINDS:
			words = "Sell at a market counter"
		elif id in Goods.GATHERABLE:
			details = room.forage.DIRECTIONS[id]
			words = "Sell to Mara or Toma" if count else "Gather in town"
		elif stock.vendor.is_empty():
			words = "Sell to Mara or Toma" if count else "Order on Artisan Row"
		else:
			words = "Sold by %s   ·   %s"%[stock.vendor.capitalize(),Money.amount(stock.buy)]
			if vendor == stock.vendor:
				action = "buy"
				allowed = room.story.coins >= stock.buy
				words = "Buy one   ·   %s"%Money.amount(stock.buy) if allowed else "Insufficient funds"
	var detail := label(_detail,Rect2(24,176,318,66),details,16,MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action = button(_detail,Rect2(22,248,322,51),words,_request.bind(action,id),PRIMARY if allowed else DISABLED)
	link(_action,SIDE_LEFT,_cards[id])
	link(_action,SIDE_BOTTOM,_exit)
	link(_action,SIDE_TOP,_tabs[tab])
	link(_exit,SIDE_TOP,_cards[id])
	for i in _cards.size():
		var card: Button = _cards.values()[i]
		if i%_columns == _columns-1 or i == _cards.size()-1:
			link(card,SIDE_RIGHT,_action if allowed else _exit)

func _inspect(id: String) -> void:
	_select(id)
	if not _action.disabled:
		_action.grab_focus()

func _request(kind: String, id: String) -> void:
	if pending or not trade.is_empty() or not is_open():
		return
	if kind=="blade" and id==STARTER:
		close()
		room.training.starter_sword()
		return
	if kind == "locate":
		tab = Tab.BAG
		selected = id
		_build()
		return
	pending = true
	_review_space = false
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
			if tab==Tab.SPACE and _review_space:
				_show_tab(Tab.SPACE)
			else:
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
