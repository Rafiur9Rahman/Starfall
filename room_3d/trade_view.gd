extends RefCounted
## Render only the host's signed-off quantities. Each edit proposes a complete
## replacement offer against the last revision visible to this player.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const Icon := preload("res://room_3d/goods_icon.gd")
const STEPS := ["Item","Quantity","Copper","Silver","Gold"]
enum { ITEM, QUANTITY, COPPER, SILVER, GOLD, CANCEL, CONFIRM }
const ROW_HEIGHT := 43
var controls: Array[Button] = []

func show_state(ui, message: String, fresh: bool) -> void:
	var state: Dictionary = ui.trade
	var old_focus := controls.find(ui.get_viewport().gui_get_focus_owner())
	controls.clear()
	var player: String = ui.friend_name(state.other)
	if state.stage != "open":
		var incoming: bool = state.stage == "incoming"
		ui.sheet("S T A R F A L L     /     FRIENDS","Trade invitation",message if message else "Nothing changes hands until you both confirm.")
		var card: Panel = ui.panel(ui.page,Rect2(145,185,985,365))
		Icon.place(card,"satchel",Rect2(421,15,142,142))
		ui.label(card,Rect2(0,156,985,48),player,29,ui.GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
		var text := "Would like to trade with you." if incoming else "Waiting for your friend to accept…"
		ui.label(card,Rect2(0,208,985,32),text,18,ui.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
		var no: Button = ui.button(card,Rect2(261 if incoming else 378,275,222,55),"Decline" if incoming else "Cancel",ui.send.bind("cancel"))
		if incoming:
			var accept: Button = ui.button(card,Rect2(503,275,222,55),"Review offers",ui.send.bind("accept"),ui.PRIMARY)
			ui.link(no,SIDE_RIGHT,accept)
			ui.link(accept,SIDE_LEFT,no)
		no.grab_focus()
		return
	var note := "Changing an offer clears both confirmations. Worn items stay in your bag."
	if state.ready:
		note = "Waiting for your friend. Editing either side clears both confirmations."
	elif state.other_ready:
		note = "Your friend confirmed. Check both offers before you agree."
	ui.sheet("S T A R F A L L     /     FRIENDS","Trade with "+player,message if message else note)
	var mine: Dictionary = state.mine
	var theirs: Dictionary = state.theirs
	_side(ui,Rect2(145,181,481,308),"You give",state.ready)
	_side(ui,Rect2(649,181,481,308),"You receive",state.other_ready)
	var stock := _items(ui)
	var title := "Money only" if mine.item == "" else str(Goods.ITEMS[mine.item].name)
	if stock.size() == 1:
		title = "No spare items"
	var parts := Money.pieces(mine.coins)
	var values := [title,str(mine.qty),str(parts[2]),str(parts[1]),str(parts[0])]
	for i in STEPS.size():
		var next := _edit.bind(ui,i,1)
		var row: Button = ui.button(ui.page,Rect2(165,239+i*ROW_HEIGHT,441,39),"",next)
		controls.append(row)
		ui.label(row,Rect2(15,0,95,39),STEPS[i],16,ui.MUTED)
		ui.label(row,Rect2(157,0,226,39),values[i],17,ui.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
		for direction in [-1,1]:
			var arrow: Button = ui.button(row,Rect2(110 if direction<0 else 390,1,38,36),
					"‹" if direction<0 else "›",_edit.bind(ui,i,direction))
			arrow.focus_mode = Control.FOCUS_NONE
			arrow.add_theme_font_size_override("font_size",26)
			arrow.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		row.gui_input.connect(_step_input.bind(ui,i))
	var net: int = ui.room.story.coins-mine.coins+theirs.coins
	var limit := "Offer   "+Money.short(mine.coins)+"    ·    After   "+Money.short(net)
	ui.label(ui.page,Rect2(167,455,440,29),limit,15,ui.MUTED)
	var gift: bool = theirs.item == "" and theirs.coins == 0
	if theirs.item:
		Icon.place(ui.page,theirs.item,Rect2(835,238,107,107))
	else:
		Icon.place(ui.page,"coin" if not gift else "satchel",Rect2(835,238,107,107))
	var incoming_goods := "No items" if not theirs.item else "%s   × %d"%[Goods.ITEMS[theirs.item].name,theirs.qty]
	ui.label(ui.page,Rect2(655,345,469,43),incoming_goods,23,ui.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	ui.label(ui.page,Rect2(655,391,469,39),"+"+Money.short(theirs.coins),21,ui.GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
	if gift:
		ui.label(ui.page,Rect2(655,439,469,32),"You will get nothing in return.",16,ui.ROSE,false,HORIZONTAL_ALIGNMENT_CENTER)
	var cancel: Button = ui.button(ui.page,Rect2(145,510,228,54),"Cancel trade",ui.send.bind("cancel"))
	var empty: bool = gift and mine.item == "" and mine.coins == 0
	var caption := "Confirm gift" if gift and not empty else "Confirm trade"
	if state.ready:
		caption = "You confirmed"
	var confirm: Button = ui.button(ui.page,Rect2(652,510,478,54),caption,ui.send.bind("confirm"),
			ui.DISABLED if empty or state.ready else ui.PRIMARY)
	controls.append(cancel)
	controls.append(confirm)
	for i in STEPS.size():
		ui.link(controls[i],SIDE_BOTTOM,controls[i+1] if i+1<STEPS.size() else (cancel if confirm.disabled else confirm))
	ui.link(cancel,SIDE_TOP,controls[STEPS.size()-1])
	ui.link(confirm,SIDE_TOP,controls[STEPS.size()-1])
	var target := 0 if fresh or old_focus<0 or controls[old_focus].disabled else old_focus
	# If the other player changes the terms, a repeated A cannot approve them.
	if target == CONFIRM and not state.other_ready:
		target = 0
	controls[target].grab_focus()

func _side(ui, rect: Rect2, title: String, ready: bool) -> void:
	var panel: Panel = ui.panel(ui.page,rect)
	ui.label(panel,Rect2(22,11,260,44),title,23,ui.PAPER,true)
	ui.label(panel,Rect2(265,11,194,44),"Confirmed" if ready else "Reviewing",16,ui.MINT if ready else ui.MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)

func _items(ui) -> Array:
	var choices := [""]
	for id in Goods.ITEMS:
		if Goods.available(ui.room.story,id) > 0:
			choices.append(id)
	return choices

func _step_input(event: InputEvent, ui, i: int) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		controls[i].accept_event()
		_edit(ui,i,-1 if event.is_action_pressed("ui_left") else 1)

func _edit(ui, i: int, direction: int) -> void:
	if ui.pending or ui.trade.is_empty():
		return
	controls[i].grab_focus()
	var offer: Dictionary = ui.trade.mine.duplicate()
	var story = ui.room.story
	match i:
		ITEM:
			var choices := _items(ui)
			offer.item = choices[wrapi(choices.find(offer.item)+direction,0,choices.size())]
			offer.qty = 0 if offer.item == "" else 1
		QUANTITY:
			if offer.item == "":
				ui.status.text = "Choose an item first."
				return
			offer.qty = clampi(offer.qty+direction,1,Goods.available(story,offer.item))
		COPPER,SILVER,GOLD:
			var step: int = Money.UNITS[STEPS.size()-1-i]
			var amount: int = offer.coins+direction*step
			if amount<0 or amount>story.coins:
				ui.status.text = "Adjust a smaller denomination or check your balance."
				return
			offer.coins = amount
	if offer != ui.trade.mine:
		ui.send("offer",offer)
