extends RefCounted
## Personal, one-off requests live alongside the shared apple order.
## A posting, a delivery and its callback all read the same record.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const PIN := "pin:"
const TAKE := "take:"
const GIVE := "give:"
const DROP := "pass:"
const JOBS := {
	"lamp":{
		title="Fog on the quay", maker="Dain", place="Cinderbell Forge", icon="shell",
		item="shell", amount=2, pay=70, need="2 sea shells", tag="Harbour lights",
		where="Look for shells by the harbour. Take two to Dain at Cinderbell Forge.",
		note="I counted the boats by their lamps last night. One came in dark. I can fix the reflector if someone brings me a pair of bright shells.",
		hello="You saw my note! I need two shells for the harbour lamp. Put them down gently. I need the shiny side intact.",
		thanks="Dain turns a shell in the light. The whole bench glows.",
		after="See that glint on my workbench? That's your pair of shells. One for the boat and one to guide it home."},
	"pillow":{
		title="A little sleep", maker="Sela", place="Silk & Thimble", icon="lavender",
		item="lavender", amount=2, pay=70, need="2 lavender sprigs", tag="Night shift",
		where="Gather two lavender sprigs. Bring them to Sela at Silk & Thimble.",
		note="The night watch sleeps while the square is at its loudest. I'm making the guards little pillows that smell like the gardens after rain.",
		hello="Do you have two sprigs of lavender? Even the captain asked for one of my little pillows. Don't tell the others.",
		thanks="Sela stitches the last pillow shut. It smells like summer.",
		after="The captain wants six more pillows. Apparently the entire watch knows now."},
	"press":{
		title="A garden by post", maker="Iris", place="Briar & Bloom", icon="print",
		item="print", amount=1, pay=130, need="1 flower print", tag="A keepsake",
		where="Order a posy at Briar & Bloom. Take it and a pocket journal to Skyglass Studio. Bring the print to Iris.",
		note="My brother's ship leaves at high tide. Fresh flowers won't last at sea. Could someone help me tuck a bit of our garden between the pages of a book?",
		hello="My brother sails at high tide. Have you finished the print at Skyglass? I saved a place for it in his log.",
		thanks="Iris closes the ship’s log around your garden.",
		after="He wrote from the next port. He’s pinned the print up over his bunk."},
	"blank":{
		title="First page jitters", maker="Oriel", place="Skyglass Studio", icon="journal",
		item="journal", amount=1, pay=60, need="1 pocket journal", tag="The sign painter",
		where="Buy a pocket journal at Ink & Quill and deliver it to Oriel at Skyglass Studio.",
		note="Kit has been sketching on my scrap wood. We can’t keep a winter’s worth of firewood in a portfolio. Would someone fetch a small blank book?",
		hello="A pocket journal for Kit? It needs to fit inside a coat. Anything bigger and he'll go straight back to drawing on the logs.",
		thanks="Oriel writes ‘Kit, volume one’ on the first page.",
		after="That book for Kit? Full already. Every page is the same horse, from a slightly different angle."}
}
var current := ""
var receipts := {}

func snapshot() -> Dictionary:
	return {current=current,receipts=receipts.duplicate()}

static func valid(data: Variant, member: bool) -> bool:
	if not data is Dictionary or data.size()!=2 or not data.get("receipts") is Dictionary:
		return false
	if not data.get("current") is String or (data.current!="" and data.current not in JOBS):
		return false
	if not member and (data.current!="" or not data.receipts.is_empty()):
		return false
	for job in data.receipts:
		if job not in JOBS or job==data.current or not data.receipts[job] is bool or not data.receipts[job]:
			return false
	return true

func restore(data: Dictionary) -> void:
	current = data.current
	receipts = data.receipts.duplicate()

func options(story) -> Array:
	var list := []
	if story.order.member:
		for id in JOBS:
			if id in receipts:
				continue
			if current==id:
				list.append([DROP+id,"Return this request"])
			elif current=="":
				list.append([TAKE+id,"Accept request"])
	return list

func at_counter(story, who: String, page: Dictionary) -> Dictionary:
	for id in JOBS:
		var job: Dictionary = JOBS[id]
		if job.maker.to_lower()!=who:
			continue
		if id==current:
			page.line = job.hello
			var ready: bool = Goods.available(story,job.item)>=job.amount and story.coins<=Goods.MAX_COIN-job.pay
			page.options.push_front([GIVE+id,"Give %s   +%s"%[job.need,Money.amount(job.pay)],ready])
		elif receipts.has(id):
			page.line = job.after
		break
	return page

func act(story, who: String, action: String) -> String:
	if not story.order.member:
		return ""
	if who==story.Order.BOARD:
		for entry in options(story):
			if entry[0]!=action:
				continue
			if action.begins_with(DROP):
				current = ""
				return "Request returned to the board"
			current = action.trim_prefix(TAKE)
			return "On your Guild card   ·   "+JOBS[current].title
	if current=="" or action!=GIVE+current:
		return ""
	var job: Dictionary = JOBS[current]
	if who!=job.maker.to_lower() or Goods.available(story,job.item)<job.amount or story.coins>Goods.MAX_COIN-job.pay:
		return ""
	story.bag[job.item] -= job.amount
	if story.bag[job.item]==0:
		story.bag.erase(job.item)
	story.coins += job.pay
	receipts[current] = true
	current = ""
	return job.thanks
