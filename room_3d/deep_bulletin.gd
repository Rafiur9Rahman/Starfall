extends RefCounted
## Public dispatches report the same open entrances and expedition receipts
## to all eight offices. This visitor alone sees their private claim.
const Book := preload("res://room_3d/deep_log.gd")
const Map := Book.Map
const Offers := preload("res://room_3d/guild_offers.gd")
const Money := Offers.Money
const DESK := "Underways"
const RUMOURS := [
	"The orchard keeper heard a cart roll under the roots.",
	"The cold pipes still whistle at shift change.",
	"A book came up in the roots of a fallen oak.",
	"The miners heard a pipe organ under the ash.",
	"The ice chimes even when the wind drops.",
	"Two tiny stone towers turned up in the quarry.",
	"Blue lights keep shining up through the salt.",
	"The tide washed up a handful of piano keys."
]
const KITS := "Bring your field kit. The lift back to daylight works on every floor."
const SENTRY := ["the west gallery","the east gallery","the vault"]
const STOPS := ["west","east","keeper"]
const CARGO := ["bell brass","a glowcap","moth silk"]

static func _news(game,site:int) -> Dictionary:
	var hub:String = Map.BRANCH[site]
	var s:Dictionary = game.depths.book.shafts[site]
	var title:String = Map.TITLES[site]
	var place:String = Map.Sites.TITLES[site]
	var r := Offers.make("shaft"+str(site),title,hub,Map.FINDS[site%Map.FINDS.size()],hub+"   /   "+place,"")
	r.label = "Survey report"
	r.footer = KITS
	if s.floor==0:
		var fell:int = game.depths.counts[site]
		r.price = "%d / %d fallen"%[fell,Map.TOLL]
		r.status = place+"   ·   "+r.price
		r.body = RUMOURS[site]+" The third monster to fall in this clearing breaks the seal. No Guild request needed."
		r.tip = "Approach by the marked trail. Stay on the stone road to pass safely."
		Offers.mark(r,place,Map.Sites.ENTRY[site])
	else:
		var bells := int(bool(int(s.bells)&1))+int(bool(int(s.bells)&2))
		r.price = "Floor %d"%s.floor
		r.status = "%d / 2 bells lit   ·   "%bells+("Gate open" if bells==2 else "Gate sealed")
		r.body = "The arch at "+place+" leads to floor %d. "%s.floor+_orders(s)
		r.tip = ("Last landing." if s.floor==Map.MAX_DEPTH else "The keeper’s fall opens another floor.")+" Everyone in the vault earns a separate find."
		if s.hp[Map.GUARD]==0:
			r.body = "All %d floors are clear. The arch remains open for visitors."%Map.MAX_DEPTH
			r.tip = "Use the short lift near a landing to revisit the previous floor."
		elif game.depths.book.meal(hub,game.world_time.day):
			r.footer = "Crew sale   ·   "+hub+" serves stew until midnight."
		Offers.mark(r,title,Map.mouth(site))
	return r

static func _orders(s:Dictionary) -> String:
	# A crew may have cleared part of this floor since the player's last visit.
	if s.bells==Map.SEALS:
		return "Both bells are lit. Head north through the open gate to face the keeper."
	if s.bells==0:
		if s.hp[0]==0 and s.hp[1]==0:
			return "Both sentries are down. Ring the bells in the west and east galleries."
		if s.hp[0]>0 and s.hp[1]>0:
			return "Defeat the two sentries and ring their bells. The keeper guards the way down."
		var free := "west" if s.hp[0]==0 else "east"
		return "Ring the "+free+" bell. The other gallery still has a sentry."
	var i := 1 if s.bells==1 else 0
	var wing := "east" if i==1 else "west"
	if s.hp[i]>0:
		return "Defeat the "+wing+" sentry and ring its bell to open the north gate."
	return "The last sentry is down. Ring the "+wing+" bell to open the north gate."

static func _treasure(game,city:String) -> Dictionary:
	var s = game.story
	var finds = s.finds
	var r := Offers.make("vault","Your vault finds","Personal","bell_brass","All branches   /   Collection","")
	r.price = "%d cleared"%finds.cleared
	r.status = "Deepest clear   ·   "+("Floor %d"%finds.best if finds.best else "None yet")
	r.footer = "Collection is free, with or without a Guild card."
	r.tip = "Sell Glowcaps, bell brass and moth silk at the Monster desk."
	r.label = "Nothing waiting"
	if finds.held:
		r.price = "Ready to collect"
		r.body = "Held for you   ·   "+finds.listing()
		r.action = finds.receipt(s,city,game.world_time.day)
		r.label = "Collect what fits" if r.action else "Make space first"
		r.tip = "Anything that won’t fit stays here. Any branch or cleared vault chest can release it."
		r.status = "Item Box   ·   %d / %d spaces used"%[s.bag.size(),s.box_slots]
	else:
		r.body = "Be in the vault when the keeper falls. Open the chest for your share or collect it here later. Friends keep their own finds."
	return r

static func _crew(game) -> Dictionary:
	var b:Book = game.depths.book
	var r := Offers.make("outfits","The expedition log","Guild crews","journal","Field notes   /   Three crews","")
	r.body = "Second Bell, the Brass Ducks and Low Tide visit opened passages. They can clear a room, stand watch for you or turn back empty-handed."
	r.price = "%d sales"%b.sales
	r.status = "%d trips   ·   %d sales   ·   %d retreats"%[b.runs,b.sales,b.failures]
	r.tip = "Sales at a branch pay for stew there until midnight."
	r.footer = "No active expedition"
	r.label = "Field report"
	var job := b.outfit
	if job:
		var post:String = SENTRY[job.post]
		var place:String = Map.TITLES[job.site]
		var age:float = game.depths.clock()-job.start
		var progress := "heading for "+post
		if age>=Book.SALE-Book.TO_TOWN:
			progress = "on the way to "+Map.BRANCH[job.site]
		elif age>=Book.SETTLE:
			progress = "heading back"
		elif age>=Book.WALK_IN:
			progress = "at "+post
		r.body = "%s leads %s into %s, floor %d. They’re %s."%[Book.CAPTAINS[job.crew],Book.CREWS[job.crew],place,job.floor,progress]
		r.footer = "Current report   ·   "+Book.OUTCOME[job.result]
		Offers.mark(r,place,Map.mouth(job.site))
	if b.last:
		var recent := b.last
		var result:String = Book.OUTCOME[recent.result]
		if recent.result==Book.CLEAR:
			result = "Sold %s for %s"%[CARGO[recent.crew],Money.amount(Book.FEES[recent.crew])]
		r.tip = "%s   ·   %s   ·   %s"%[Book.CREWS[recent.crew],Map.BRANCH[recent.site],result]
		if not job:
			r.footer = "Crew purses   ·   "+Money.amount(b.bank.reduce(func(a,b):return a+b,0))+" in total"
	return r

static func rows(game,city:String) -> Array:
	var local := Map.BRANCH.find(city)
	var result := []
	if game.story.finds.held:
		result.append(_treasure(game,city))
	if local>=0:
		result.append(_news(game,local))
	if not game.story.finds.held:
		result.append(_treasure(game,city))
	result.append(_crew(game))
	for opened in [true,false]:
		for i in Map.COUNT:
			if i!=local and (game.depths.book.shafts[i].floor>0)==opened:
				result.append(_news(game,i))
	return result
