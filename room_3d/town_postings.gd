extends RefCounted
## Two public boards. Browsing never mutates a quest or sends a network action.
const Money := preload("res://room_3d/money.gd")
const Jobs := preload("res://room_3d/town_contracts.gd")
const Guild := preload("res://room_3d/guild_order.gd")

static func _paper(title: String, tag: String, icon: String, teaser: String, foot: String,
		body: String, by: String, place: String, action := []) -> Dictionary:
	return {title=title,tag=tag,icon=icon,teaser=teaser,foot=foot,body=body,by=by,place=place,action=action}

static func market(story) -> Array:
	var register: Dictionary = story.page(story.BOARD)
	var open: bool = story.permit==story.OPEN
	var signed := "Stall Seven is trading" if open else "Copied" if story.found_notice else "Witness list"
	var sheet := [
		_paper("Stall Seven","Town register","journal","Mara Venn, baker",signed,
			register.line.split("\n")[0]+("" if open else "\n\nWitnesses   ·   Nia of Honey Loaf and Nell at the guild."),
			"Orin, keeper of records","Stall Seven" if open else "Ink & Quill",register.options[0] if register.options else []),
		_paper("Work in the square","Paid work","satchel","First guild card   ·   1 Silver","New requests",
			"Need work? Take a look at the board in the guild hall. There’s no charge to read it. Register with me to take a job.\n\nThe apple order can be shared with friends. Your other deliveries belong to you.",
			"Nell, Guild Hall","Guild Hall"),
		_paper("The north crossing","Road watch","clasp","North Bridge is open","Please read",
			"Past the teal banners you can cross for Suncrest again. Look for white sails and the village oven. Bess has flour for the Sleeping Stag.\n\n"+("Thanks to the person who relit our signal. Everyone got home." if story.evening.beacon else "If you’re carrying the watch lantern, light the signal on this side."),
			"Night watch","Suncrest Oven"),
		_paper("Late lunch" if story.late_table else "A table for one","The Starling","biscuit",
			"Toma’s invitation" if story.late_table else "Find a seat by the fire","Everyone welcome",
			"Bring a cup. I have the other one.\n\nI've saved a seat for anyone who's spent a whole day talking to customers and still hasn't had a conversation." if story.late_table else
			"Travelling alone? Pull up a chair. The one by the stove gets the evening light. First glass of water’s on me.\n\nThere’s a songbook at the far end if you know a tune.",
			"Toma" if story.late_table else "Pip at the bar","The Starling"),
		_paper("Beneath the sails","Windmill Farm","apple","An orchard walk","Fruit in season",
			"Follow the windmill to the orchard west of Lantern Market. Pick a pear and an orange and I’ll give you 4 Silver for the pair.\n\nLook for my scales under the awning between six in the morning and half past nine at night.",
			"Sorrel, at the mill","Windmill Farm"),
		_paper("Petals on paper","Artisan Row","print","An afternoon in the studio","Open workshop",
			"Bring lavender and an apple to Iris. She’ll show you how to tie a posy. Add a pocket journal and I can help you press its colours onto paper.\n\nMy studio is across the road.",
			"Oriel, Skyglass Studio","Briar & Bloom")
	]
	var ties = story.ties
	if ties.site:
		var posted: bool = ties.garden==ties.Step.POSTED
		var destination: String = "Artisan Row" if posted else ties.site
		var title: String = ties.sign if ties.sign else "A sign for the bees"
		sheet[-1] = _paper(title,"Town garden","posy","A painter wanted" if posted else ties.site,
			"Pella’s note" if posted else "Pella & Kit",ties.paper(),"Pella, florist",destination)
	return sheet

static func guild(story) -> Array:
	var record = story.order
	var apple: Dictionary = record.page(story,Guild.BOARD)
	var action := []
	for choice in apple.options:
		if choice[0]=="sign":
			action = choice
	var status := "Signed" if record.active() else "Paid" if record.signed_sheet==Guild.PAID else "Shared order"
	var cards := [_paper("Apples for Mara","%s each"%Money.amount(Guild.REWARD),"apple","%d apples for Honey Loaf"%Guild.REQUIRED,
		status,apple.line,"Mara Venn, Stall Seven","Honey Loaf",action)]
	var work = record.contracts
	for id in Jobs.JOBS:
		var job: Dictionary = Jobs.JOBS[id]
		var taken: bool = work.current==id
		var done: bool = id in work.receipts
		var bottom: String = job.maker+"   ·   "+job.place
		var detail: String = job.note+"\n\n"+job.where
		var choice := []
		if done:
			bottom = "Delivered"
			detail = job.after
		elif taken:
			bottom = "On your card"
			choice = [Jobs.DROP+id,"Return request"]
		elif not record.member:
			detail += "\n\nAsk Nell for a guild card first."
		elif work.current:
			detail += "\n\nFinish or return your current delivery first."
		else:
			choice = [Jobs.TAKE+id,"Accept request"]
		cards.append(_paper(job.title,"%s"%Money.amount(job.pay),job.icon,job.need,bottom,detail,
			job.maker+", "+job.place,job.place,choice))
	cards.append(_paper("Safe passage","Road watch","pin","The road to Suncrest","Town bulletin",
		"The road beyond North Gate is open. Follow either lane to Suncrest.\n\nThe watch is home safe." if story.evening.beacon else
		"North Bridge has reopened. Both lanes lead to Suncrest. The watch still needs a light to find its way home. Ask at the lodge.",
		"Nell, Guild Hall","Suncrest Oven"))
	return cards


# Optional local invitations. A paper can suggest a walk without starting a
# quest. A resident's next note depends on what this particular reader did.
static func around(story,hour: float) -> Array:
	var ward = story.ward
	var supper = story.after
	var meal: bool = story.satiety<=story.Meals.LOW
	var free: bool = story.Whistle.included(story)
	var cost := "Included" if free else Money.amount(story.Whistle.PRICE)
	var terms := "Your Sleeping Stag whistle covers one horse. Keep your room if you like." if free else "Choose one companion. The price includes a whistle."
	if story.horse:
		cost = story.horse
		terms = "You and "+story.horse+" are already a pair."
	var notice := "The smell of warm bread is free. If you want a proper meal, sit at an empty table and order from your seat. We’ll bring it to you.\n\nAt The Sleeping Stag your room key includes one roll each morning, 07:00–11:00."
	var cards := [
		_paper("A horse of your own","Orchard Stables","shoe","Ride the west road",cost,
			"Bramble, Honey, Lark and Ink are at the stables west of Windmill Farm. "+terms+"\n\nOpen your Item Box to call your horse outdoors. Dismount and they’ll follow. Whistle again to send them home.",
			"Orchard Stables","Orchard Stables"),
		_paper("Hot soup" if meal else "Lavender wanted","Lantern Hospital","lavender",
			"A bowl by the ward door" if meal else "Two sprigs for the linen",
			"Free while hungry" if meal else "Thank you" if ward.helped else "%s"%Money.amount(story.Ward.THANKS),
			("There’s hot barley soup by the door. If you’re down to a quarter full or less, please help yourself. No charge.\n\nSit a while with Nico if you have time." if meal else
			"The pillows smell like a summer evening. Come back and see us when the lamps are lit. Nico’s been counting down to the last ferry." if ward.helped else
			"Could somebody bring two sprigs of lavender to the ward? I tuck them inside the pillowcases to help people sleep. You’ll find some by the paths.\n\nWe’re just west of the Sleeping Stag."),
			"Alma, ward keeper","Lantern Hospital"),
		_paper("A pocketful of sky","Observatory","chart","A puzzle in the upper gallery","Free admission",
			"Upstairs there’s a brass wheel with three rings. Line up the stars to take home a copy of the Bent Oar.\n\nOur old bell ringer can’t climb the stairs just now. If you visit Nico in the ward, please take the stars along.",
			"Safi, museum keeper","Observatory"),
		_paper("A missing sound","Festival Green","drum","Join Zella at rehearsal","2 pm to 8 pm",
			"I’ve got a song about the harbour. I’ve got waves and bells, and a space four beats long. What am I missing?\n\nCome and try something out on the green this afternoon. I’ll have my drum.",
			"Zella","Festival Green"),
		_paper("Two short rings","West Bridge","lantern","Listen for the ferry","After sunset",
			"I round the bend by the west bridge at a quarter past the hour. Listen for two rings after dark.\n\nYou can hear them from the hospital too. Nico always used to answer. We keep ringing just in case.",
			"The night pilot","West Bridge"),
		_paper("Pull up a chair","Honey Loaf","cup","Table service at the bakery","Open all day",
			notice,"Nia, Honey Loaf","Honey Loaf")
	]
	if ward.charted and not ward.memory:
		cards[2] = _paper("Special delivery","A note from Safi","chart","Take the sky to Nico","Your chart is ready",
			"Your chart fits the ward lamp. Take it to Nico in Lantern Hospital and ask how he’s passing the time.\n\nIt’ll feel like he’s back on the water, even with that foot up.","Safi","Lantern Hospital")
	elif ward.memory:
		cards[2] = _paper("One extra star","Observatory","chart","The Bent Oar","A note of thanks",
			"Someone in the ward counted an extra star. That’s the first time I’ve seen one of my charts get more accurate after it left the gallery.\n\nThank you for taking the sky down the stairs for us.","Safi","Observatory")
	if ward.projection=="ferry":
		cards[4] = _paper("He answered!","West Bridge","lantern","Two rings, then two lights","A quarter past each hour",
			"Two rings from my bell. Two little flashes in the window. I thought I’d imagined it the first time.\n\nStand on the west bridge at a quarter past any evening hour. You’ll hear me. Go to the ward to see Nico’s reply.","The night pilot","West Bridge")
	if supper.rehearsal or hour>=20. or hour<5.:
		var tea := "I set out a third cup at nine. When Zella and Lyra arrive, take the empty chair at their table and join in. We usually stay until half past eleven."
		if supper.rehearsal:
			tea += "\n\nZella tells me you’ve found the missing sound. We want to hear it."
		cards[3] = _paper("A third cup","Tide & Tea","cup","Join our table by the harbour","9 pm to 11:30 pm",tea,"Juno, Tide & Tea","Tide & Tea")
	if supper.supper and (supper.supper!="route" or supper.sequel) and hour>=6. and hour<20.:
		cards[3] = _paper("The long way","Festival Green","drum","A walk with Zella","On the green today",
			"I’ve got an idea for the walk back. Let’s take it a little slower this time. You can tell me what you hear.","Zella","Festival Green")
	return cards
