extends RefCounted
## Stable IDs are shared by saves and party offers. A zero buy price excludes an item from market stock.
const STACK_LIMIT := 99
const MAX_COIN := 2147483647
const GATHERABLE := ["apple","lavender","shell","pear","orange"]
const ITEMS := {
	"apple": {name="Orchard apple",detail="A crisp apple grown at Windmill Farm.",buy=0,sell=1,
		vendor="mara",wearable=false,colour=Color("e56e57")},
	"lavender": {name="Lavender",detail="A fragrant sprig with soft violet buds.",buy=0,sell=2,
		vendor="toma",wearable=false,colour=Color("b49aea")},
	"shell": {name="Sea shell",detail="The tide polished its pearly ridges.",buy=0,sell=2,
		vendor="toma",wearable=false,colour=Color("f1c4a5")},
	"biscuit": {name="Honey biscuit",detail="Mara bakes these with a pinch of sea salt.",buy=2,sell=1,
		vendor="mara",wearable=false,colour=Color("d69454")},
	"journal": {name="Pocket journal",detail="A handbound notebook from Toma’s desk.",buy=4,sell=2,
		vendor="toma",wearable=false,colour=Color("74bfc0")},
	"pin": {name="Sunflower pin",detail="Wear a bright sunflower from Mara’s stall.",buy=5,sell=3,
		vendor="mara",wearable=true,colour=Color("ffcb51")},
	"satchel": {name="Courier bag",detail="A stitched satchel. Wear it on your delivery rounds.",buy=8,sell=5,
		vendor="toma",wearable=true,colour=Color("bd8159")},
	"posy": {name="Orchard posy",detail="Tied at Briar & Bloom. Press it onto paper at Skyglass Studio.",buy=0,sell=3,
		vendor="",wearable=false,colour=Color("ff8da6")},
	"clasp": {name="Shell clasp",detail="Made at Cinderbell Forge. Take it to the loom at Silk & Thimble.",buy=0,sell=3,
		vendor="",wearable=false,colour=Color("ffbc55")},
	"print": {name="Flower print",detail="A pressed garden on thick paper. Each petal left its own little mark.",buy=0,sell=6,
		vendor="",wearable=false,colour=Color("87dabb")},
	"pear": {name="Golden pear",detail="A buttery pear with a narrow neck. Pick it just before it turns gold.",buy=0,sell=1,
		vendor="mara",wearable=false,colour=Color("caeb57")},
	"orange": {name="Sun orange",detail="Thin skin, sweet juice. The millers save the peel for their bread.",buy=0,sell=1,
		vendor="mara",wearable=false,colour=Color("ffa441")},
}


static func is_wearable(item: String) -> bool:
	return ITEMS.has(item) and ITEMS[item].wearable


static func available(story, item: String) -> int:
	if not ITEMS.has(item):
		return 0
	return maxi(0, story.bag.get(item,0) - int(story.equipped == item))


# JSON numbers arrive as floats. Check the original value before narrowing it
# so fractional, negative and out-of-range amounts never become valid stacks.
static func valid_count(value: Variant, limit: int) -> bool:
	return (value is int or value is float) and value >= 0 and value <= limit and value == floor(value)


static func valid_bag(bag: Dictionary, equipped: String) -> bool:
	if bag.size() > ITEMS.size():
		return false
	for item in bag:
		if not item is String or not ITEMS.has(item):
			return false
		if not valid_count(bag[item],STACK_LIMIT) or bag[item] == 0:
			return false
	return equipped.is_empty() or (is_wearable(equipped) and bag.has(equipped))


static func valid_offer(story, offer: Dictionary) -> bool:
	# Network offers use native integers, unlike JSON saves.
	if offer.size() != 3 or not offer.get("item") is String or not offer.get("qty") is int or not offer.get("coins") is int:
		return false
	if story.coins > MAX_COIN or not valid_bag(story.bag,story.equipped):
		return false
	if offer.coins < 0 or offer.coins > story.coins:
		return false
	if offer.item == "":
		return offer.qty == 0
	return offer.qty > 0 and offer.qty <= STACK_LIMIT and offer.qty <= available(story,offer.item)


static func _transfer(bag: Dictionary, outgoing: Dictionary, incoming: Dictionary) -> Dictionary:
	var result := bag.duplicate()
	if outgoing.qty:
		result[outgoing.item] -= outgoing.qty
		if result[outgoing.item] == 0:
			result.erase(outgoing.item)
	if incoming.qty:
		result[incoming.item] = result.get(incoming.item,0) + incoming.qty
	return result


static func exchange(a, b, offer_a: Dictionary, offer_b: Dictionary) -> bool:
	if a == b or not valid_offer(a,offer_a) or not valid_offer(b,offer_b):
		return false
	if not (offer_a.qty or offer_a.coins or offer_b.qty or offer_b.coins):
		return false
	# Validate the net result for both people before touching either wallet.
	# This also lets a full stack receive items if it gives enough away.
	var coins_a: int = a.coins - offer_a.coins + offer_b.coins
	var coins_b: int = b.coins - offer_b.coins + offer_a.coins
	if coins_a > MAX_COIN or coins_b > MAX_COIN:
		return false
	var bag_a := _transfer(a.bag,offer_a,offer_b)
	var bag_b := _transfer(b.bag,offer_b,offer_a)
	if not valid_bag(bag_a,a.equipped) or not valid_bag(bag_b,b.equipped):
		return false
	a.bag = bag_a
	b.bag = bag_b
	a.coins = coins_a
	b.coins = coins_b
	return true
