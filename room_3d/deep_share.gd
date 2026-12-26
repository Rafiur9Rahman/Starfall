extends RefCounted
## A clear reserves one personal find for each player who was in the
## vault. Claim at a chest or a Guild, even after a seat change or restart.
const Map := preload("res://room_3d/deep_survey.gd")
const Goods := preload("res://room_3d/goods.gd")
const ACTION := "unseal"
var held := {}
var cleared := 0
var best := 0

func snapshot() -> Dictionary:
	return {held=held.duplicate(),cleared=cleared,best=best}

static func valid(d:Variant) -> bool:
	if not d is Dictionary or d.size()!=3 or not d.get("held") is Dictionary:
		return false
	if not Goods.valid_count(d.get("cleared"),Map.MAX_ROOMS) or not Goods.valid_count(d.get("best"),Map.MAX_DEPTH):
		return false
	if (d.best>0)!=(d.cleared>0):
		return false
	var left := int(d.cleared)
	for item in d.held:
		if item not in Map.FINDS or not Goods.valid_count(d.held[item],left) or d.held[item]==0:
			return false
		left -= int(d.held[item])
	return true

func restore(d:Dictionary) -> void:
	held.clear()
	for key in d.held:
		held[key] = int(d.held[key])
	cleared = int(d.cleared)
	best = int(d.best)

func earn(map:Map) -> void:
	held[map.reward] = held.get(map.reward,0)+1
	best = maxi(best,map.level)
	cleared += 1

func listing() -> String:
	var list := PackedStringArray()
	for item in Map.FINDS:
		if held.has(item):
			list.append("%d × %s"%[held[item],Goods.ITEMS[item].name])
	return ", ".join(list)

func receipt(story,city:String,day:int) -> String:
	if not held:
		return ""
	var fits := false
	var parts := PackedStringArray([city,str(story.box_slots),str(story.bag.size()),str(cleared)])
	for item in Map.FINDS:
		if held.has(item) and Goods.can_add(story,item):
			fits = true
		parts.append(str(held.get(item,0)))
		parts.append(str(story.bag.get(item,0)))
	return story.order.book.slip(ACTION,".".join(parts),day) if fits else ""

func collect(story) -> String:
	var given := 0
	for item in Map.FINDS:
		if not held.has(item) or not Goods.can_add(story,item):
			continue
		var qty:int = story.bag.get(item,0)
		var take := mini(Goods.STACK_LIMIT-qty,held[item])
		story.bag[item] = qty+take
		given += take
		held[item] -= take
		if not held[item]:
			held.erase(item)
	if not given:
		return "Your vault finds are safe. Make space and come back."
	return "%d vault find%s collected   ·   "%[given,"s" if given>1 else ""]+("More held for you" if held else "Check your Item Box")
