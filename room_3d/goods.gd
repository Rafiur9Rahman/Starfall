extends RefCounted
## Stable IDs are shared by saves and party offers. A zero buy price excludes an item from market stock.
const Money := preload("res://room_3d/money.gd")
const STACK_LIMIT := 99
# A space holds one kind of good. Key items and delivery parcels live
# separately, so no story choice can make a full box unusable.
const BASE_SPACE := 12
const BIG_SPACE := 20
const MAX_SPACE := 32
const SPACES := [BASE_SPACE,BIG_SPACE,MAX_SPACE]
const EXPANSION := {
	BASE_SPACE: {to=BIG_SPACE,cost=2*Money.GOLD},
	BIG_SPACE: {to=MAX_SPACE,cost=5*Money.GOLD}
}
const MAX_COIN := Money.MAXIMUM
const GATHER_SECONDS := 20.0
const GATHER_MS := int(GATHER_SECONDS*1000)
const GATHERABLE := ["apple","lavender","shell","pear","orange"]
const WHOLE := "bellhorn"
const WILD_FINDS := {
	WHOLE:"Pack a defeated Bellhorn with X or F. Grazing animals shed Moonbells instead.",
	"game_meat":"Keep the meat at the Guild butcher. The kitchen cures it for the road.",
	"hide":"Ask the Guild butcher to keep a Bellhorn hide for you.",
	"horn":"Ask the Guild butcher to keep a silver horn for you.",
	"moonbell":"Look for shed flowers where Bellhorns feed in Bellhorn Glade.",
	"ember_badge":"Look for a fallen goblin’s badge in Ember Camp.",
	"glowcap":"Light both bells underground and clear the vault.",
	"bell_brass":"Inspect a vault chest after defeating its keeper.",
	"moth_silk":"Some dungeon vaults hold spools of luminous silk."
}
const ITEMS := {
	"apple": {name="Orchard apple",detail="A crisp apple grown at Windmill Farm.",buy=10,sell=6,
		vendor="mara",wearable=false,colour=Color("e56e57")},
	"lavender": {name="Lavender",detail="A fragrant sprig with soft violet buds.",buy=0,sell=15,
		vendor="toma",wearable=false,colour=Color("b49aea")},
	"shell": {name="Sea shell",detail="The tide polished its pearly ridges.",buy=0,sell=12,
		vendor="toma",wearable=false,colour=Color("f1c4a5")},
	"biscuit": {name="Honey biscuit",detail="Mara bakes these with a pinch of sea salt.",buy=20,sell=10,
		vendor="mara",wearable=false,colour=Color("d69454")},
	"journal": {name="Pocket journal",detail="A handbound notebook from Toma’s desk.",buy=40,sell=20,
		vendor="toma",wearable=false,colour=Color("74bfc0")},
	"pin": {name="Sunflower pin",detail="Wear a bright sunflower from Mara’s stall.",buy=120,sell=60,
		vendor="mara",wearable=true,colour=Color("ffcb51")},
	"satchel": {name="Courier bag",detail="A stitched satchel. Wear it on your delivery rounds.",buy=180,sell=90,
		vendor="toma",wearable=true,colour=Color("bd8159")},
	"posy": {name="Orchard posy",detail="Tied at Briar & Bloom. Press it onto paper at Skyglass Studio.",buy=0,sell=30,
		vendor="",wearable=false,colour=Color("ff8da6")},
	"clasp": {name="Shell clasp",detail="Made at Cinderbell Forge. Take it to the loom at Silk & Thimble.",buy=0,sell=32,
		vendor="",wearable=false,colour=Color("ffbc55")},
	"print": {name="Flower print",detail="A pressed garden on thick paper. Each petal left its own little mark.",buy=0,sell=65,
		vendor="",wearable=false,colour=Color("87dabb")},
	"pear": {name="Golden pear",detail="A buttery pear with a narrow neck. Pick it just before it turns gold.",buy=0,sell=7,
		vendor="mara",wearable=false,colour=Color("caeb57")},
	"loaf": {name="Fruit loaf",detail="Mara’s soft rye with dried pears. A filling meal for the road.",buy=26,sell=13,
		vendor="mara",wearable=false,colour=Color("dc9256")},
	"nuts": {name="Trail nuts",detail="A paper cone of roasted hazelnuts from Toma’s counter.",buy=8,sell=4,
		vendor="toma",wearable=false,colour=Color("deb464")},
	"wood_blade": {name="Practice sword",detail="A blunt training blade in a leather sheath. Worn on your back for show.",buy=240,sell=120,
		vendor="dain",wearable=true,colour=Color("d99f61")},
	"sun_shield": {name="Sun shield",detail="Dain’s round exhibition shield. Wear it on your back for the parade.",buy=160,sell=80,
		vendor="dain",wearable=true,colour=Color("ffbd62")},
	"iron_pan": {name="Iron skillet",detail="An iron pan with a copper rim. Trade it with a friend or sell it at the market.",buy=40,sell=20,
		vendor="dain",wearable=false,colour=Color("91b5c5")},
	"orange": {name="Sun orange",detail="Thin skin, sweet juice. The millers save the peel for their bread.",buy=0,sell=8,
		vendor="mara",wearable=false,colour=Color("ffa441")},
	"moonbell": {name="Moonbell",detail="A luminous flower shed by a grazing Bellhorn. Perfumed like wild mint.",buy=0,sell=19,
		vendor="",wearable=false,colour=Color("76ebd3")},
	"ember_badge": {name="Ember badge",detail="A copper sunburst from an Ember goblin’s sash. Still warm to the touch.",buy=0,sell=34,
		vendor="",wearable=false,colour=Color("ff985e")},
	WHOLE: {name="Bellhorn",detail="Sealed whole. Any Guild can buy it or dress it to your order.",buy=0,sell=68,
		vendor="",wearable=false,colour=Color("209792")},
	"game_meat": {name="Cured game",detail="Salted over juniper smoke. Ready to eat on a long walk.",buy=0,sell=22,
		vendor="",wearable=false,colour=Color("b85246")},
	"hide": {name="Dappled hide",detail="A supple, chestnut hide flecked with pale stars.",buy=0,sell=32,
		vendor="",wearable=false,colour=Color("cd925a")},
	"horn": {name="Silver horn",detail="A hollow horn. It still rings softly when the wind passes through.",buy=0,sell=38,
		vendor="",wearable=false,colour=Color("68dbd8")},
	"glowcap": {name="Glowcap",detail="A blue cave mushroom. The Guild kitchen uses it to light the night shift.",buy=0,sell=29,
		vendor="",wearable=false,colour=Color("5befdc")},
	"bell_brass": {name="Bell brass",detail="A bright curl of metal from a lost bell. It hums against your palm.",buy=0,sell=42,
		vendor="",wearable=false,colour=Color("efab53")},
	"moth_silk": {name="Moth silk",detail="Cool to the touch. The thread catches the light of the vault.",buy=0,sell=53,
		vendor="",wearable=false,colour=Color("ceacff")},
	"rings": {name="Apple rings",detail="Slow-dried apple slices. A little sunshine for the next crossing.",buy=0,sell=0,
		vendor="",wearable=false,colour=Color("ffb845")},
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


static func valid_cooldowns(times: Variant) -> bool:
	if not times is Dictionary:
		return false
	for item in times:
		if item not in GATHERABLE or not valid_count(times[item],GATHER_MS):
			return false
	return true


static func valid_bag(bag: Dictionary, equipped: String) -> bool:
	if bag.size() > ITEMS.size():
		return false
	for item in bag:
		if not item is String or not ITEMS.has(item):
			return false
		if not valid_count(bag[item],STACK_LIMIT) or bag[item] == 0:
			return false
	return equipped.is_empty() or (is_wearable(equipped) and bag.has(equipped))


# Test the final contents, including stacks completely consumed by the recipe.
static func can_add(story, item: String, consumed := []) -> bool:
	if not ITEMS.has(item) or story.bag.get(item,0)>=STACK_LIMIT:
		return false
	if story.bag.has(item) or story.bag.size()<story.box_slots:
		return true
	for id in consumed:
		if story.bag.get(id,0)==1 and available(story,id)>0:
			return true
	return false


static func expand(story, quote: String) -> String:
	# The request names the exact capacity the player saw. A retry of the
	# same request cannot accidentally buy a second expansion.
	if quote!=str(story.box_slots) or not EXPANSION.has(story.box_slots):
		return ""
	var offer: Dictionary = EXPANSION[story.box_slots]
	if story.coins<offer.cost:
		return ""
	story.coins -= offer.cost
	story.box_slots = offer.to
	return "Item Box expanded to %d spaces   ·   −%s"%[offer.to,Money.amount(offer.cost)]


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
	if bag_a.size()>a.box_slots or bag_b.size()>b.box_slots:
		return false
	if not valid_bag(bag_a,a.equipped) or not valid_bag(bag_b,b.equipped):
		return false
	a.bag = bag_a
	b.bag = bag_b
	a.coins = coins_a
	b.coins = coins_b
	return true
