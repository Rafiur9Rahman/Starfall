extends "res://room_3d/life_scale_check.gd"
## Put a stocked shift and a furnished cottage in the four-observer
## fixture. The controller and ENet checks cover how a keeper gets here.
## This test follows real clock ticks while everyone is off the quay.
const Store := Story.Store
const Walk := Store.Walk
const Ledger := Store.Ledger
const OWNER := "host"
const HOUSE := "clover"
const PRINT := "print"
const PRICE := Store.BUDGET
const STAGES := [Walk.DUE,Walk.WALK,Walk.WAIT,Walk.BACK,""]

func _sample() -> void:
	var trade = room.retail
	var book: Store = trade.book
	var sky: Day = room.world_time
	var player: Story = room.story
	var home: Story.Homes = room.housing.book
	player.bag = {PRINT:1,Ledger.RINGS:1}
	verify(home.claim(OWNER,HOUSE,player,sky.day,false) and home.display(OWNER,player,PRINT),"one reserved keepsake")
	room.housing._publish(HOUSE)
	var wallet := player.coins
	verify(book.act(OWNER,player,"claim","",sky) and book.act(OWNER,player,"stock",Ledger.RINGS,sky)
		and book.act(OWNER,player,"mark",Ledger.RINGS,sky,PRICE) and book.act(OWNER,player,"bell","",sky),
		"start with one bag on an unattended shelf")
	trade._publish()
	if book.order.is_empty():
		verify(false,"expected lunch break")
		return
	var sale := Walk.arrival(book.order)+Store.SELF_SERVICE
	var back := sale+Walk.duration(book.order.wet)
	var limit := ceili((back-sky.elapsed_seconds())*PHYSICS_HZ/Day.SPEED)+PHYSICS_HZ
	var steps := 0
	var visible := 0
	var stages := [book.order.stage]
	var largest := 0
	var start := book.version
	for frame in limit:
		await get_tree().process_frame
		steps += 1
		if trade.view.posing or trade.view.willa.is_visible_in_tree() or room.shops.roots[Walk.ID].visible or room.housing.view.room_set.visible:
			visible += 1
		var stage: String = book.order.get("stage","")
		if stages.back()!=stage:
			stages.append(stage)
			var state: Dictionary = trade.counter(OWNER)
			largest = maxi(largest,var_to_bytes(state).size())
			verify(not state.has("accounts") and not state.has("keeper"),"public change without account names or log")
		if not stage:
			break
	verify(stages==STAGES and book.due==book.until and book.version==start+1,"one packing break, four changes and one settlement")
	verify(visible==0 and room.town.visitors.size()==PITCHES.size(),"four distant observers, no local posing or interior")
	verify(book.purse()==Store.SEED_PURSE-PRICE and book.active().sales==1 and not book.active().stock
		and Ledger.till(book.active())==PRICE and book.active().log[0].time==sale and book.active().log[0].clerk==Ledger.BELL,
		"one timed sale at the correct world second")
	verify(player.coins==wallet and home.records.host.display==PRINT and not player.bag,"home and private wallet stayed put")
	print("QUAY AWAY ",life.table.people.size()," journeys, ",steps," steps, ",visible," visible, ",
		stages.size()-1," stage changes, largest owner update ",largest," bytes")

func _distant() -> void:
	# Round-trip only the shop model. Synthetic journeys have no save slots.
	var store: Store = room.retail.book
	var data: Dictionary = JSON.parse_string(JSON.stringify(store.snapshot()))
	var sky: Day = room.world_time
	if not Store.valid(data,sky.snapshot()):
		verify(false,"invalid shift")
		return
	var again := Store.new()
	again.restore(data,sky)
	verify(not again.advance(sky) and again.snapshot()==store.snapshot(),"no repeat on reloading the same world tick")
	verify(again.act(OWNER,room.story,"collect","",sky) and not again.act(OWNER,room.story,"collect","",sky),
		"one withdrawal from the restored till")
	print("QUAY AWAY complete")
