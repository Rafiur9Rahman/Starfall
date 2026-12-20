extends RefCounted
## One addressed sack per traveller. Like the honey roll, it cannot be sold,
## stored, dropped or traded. It never competes for the last Item Box slot.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const PAY := Money.GOLD
const TAKE := "take_flour"
const GIVE := "deliver_flour"
const ROOMS := "rooms"
const TASTES := {"edge":"A crisp edge, please","middle":"The soft middle"}
enum Stage { OFFERED, CARRYING, PAID }
var stage := Stage.OFFERED
var slice := ""

func snapshot() -> Dictionary:
	return {stage=stage,slice=slice}

static func valid(data: Variant) -> bool:
	return data is Dictionary and data.size()==2 and Goods.valid_count(data.get("stage"),Stage.PAID) and (
		data.get("slice")=="" or data.get("slice") in TASTES)

func restore(data: Dictionary) -> void:
	stage = int(data.stage) as Stage
	slice = data.slice

func carrying() -> bool:
	return stage==Stage.CARRYING

func page() -> Dictionary:
	var greeting := "Edge or middle? Quick, before I cut it."
	if slice=="edge":
		greeting = "I saved you the heel. Hear that crackle?"
	elif slice=="middle":
		greeting = "Soft middle for you. Careful, it’s still steaming."
	var choices := []
	match stage:
		Stage.OFFERED:
			greeting += " Going back to town? The Sleeping Stag pays %s for this sack of flour at reception."%Money.amount(PAY)
			choices.append([TAKE,"Take the flour to the Stag   ·   +%s"%Money.amount(PAY)])
		Stage.CARRYING:
			greeting += " Tell the innkeeper to sift it twice for the breakfast rolls. Either lane takes you back to the bridge."
		Stage.PAID:
			greeting += " The innkeeper sent back the empty sack with two rolls in it. One for each of us."
	if slice.is_empty():
		for key in TASTES:
			choices.append([key,TASTES[key]])
	return {line=greeting,options=choices,cancel="See you, Bess"}

func choose(action: String) -> String:
	if action==TAKE and stage==Stage.OFFERED:
		stage = Stage.CARRYING
		return "Suncrest flour   ·   Take it to reception at the Sleeping Stag"
	if slice.is_empty() and action in TASTES:
		slice = action
		return "Bess saves you the crisp heel." if slice=="edge" else "Bess cuts you a soft, warm slice."
	return ""

func reception(coins: int) -> Dictionary:
	var fits := coins<=Goods.MAX_COIN-PAY
	var text := "Bess sent you? Just in time. I’ve got a bowl of starter bubbling away in the kitchen."
	if not fits:
		text = "Your wallet’s full. Hang on to the flour until there’s room for %s."%Money.amount(PAY)
	return {line=text,options=[[GIVE,"Hand over the flour   +%s"%Money.amount(PAY),fits],[ROOMS,"Ask about rooms or the guild"]]}

# Only called at the lodge desk after the host verifies the speaker and
# distance. Re-check the wallet and parcel together at the point of payment.
func deliver(story) -> String:
	if not carrying() or story.coins>Goods.MAX_COIN-PAY:
		return ""
	stage = Stage.PAID
	story.coins += PAY
	return "Suncrest flour delivered   ·   "+Money.change(PAY)
