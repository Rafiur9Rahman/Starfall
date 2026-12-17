extends "res://room_3d/market_story.gd"
## The host keeps one market story per player. Everyone can move the same
## permit forward, but only the person acting earns or spends their Coin.

func copy_town(source) -> void:
	# The permit, evidence and current errand belong to the whole party.
	order.share(source.guild if source is Dictionary else source.order)
	permit = source.permit
	method = source.method
	found_notice = source.found_notice
	seeking_witness = source.seeking_witness
	delayed_once = source.delayed_once
	late_table = source.late_table
	bee_bags = source.bee_bags

func apply_personal(data: Dictionary) -> void:
	# This snapshot comes from the host for this guest alone. The movement
	# system owns the player's side of the door, even during a market update.
	if not _valid(data):
		return
	copy_town(data)
	coins = int(data.coins)
	_restore_bag(data)
	gifted = data.gifted
	met_toma = data.met_toma
	carrying_roll = data.carrying_roll
	deliveries = int(data.deliveries)

func _market_page(who: String) -> Dictionary:
	if who == MARA:
		match permit:
			FIRST:
				return _page("That was Mum’s stall. The rain washed my name off the permit and the market bell’s due any minute. Can you help me get it sorted? I can spare a coin.", [
					["charge","Help and accept the tip   +%d Coin"%READING_FEE,coins <= Goods.MAX_COIN - READING_FEE],
					["gift","Help for free"]])
			DELAYED:
				if found_notice:
					return _page("Two witnesses! Take those names to Toma or leave them at Ink & Quill.")
			OPEN:
				if gifted:
					return _bread("You wouldn’t take a coin when I needed help. You get the family price.")
				# A visitor can arrive after somebody else helped open the stall.
				return _bread("Mum’s old stall is open again. Fancy a warm honey roll?")
	return super._market_page(who)

func act(who: String, action: String) -> String:
	# Keep validation, prices and rewards identical to the existing market.
	var result := super.act(who,action)
	if not result.is_empty() and action in ["charge","gift"]:
		return "Mara needs a fresh permit   ·   Find Toma or visit Ink & Quill"
	return result

# PartyProgress stores all players together. Never touch a solo checkpoint here.
func save(_path: String) -> Error:
	return OK

func restore(_path: String) -> String:
	return ""
