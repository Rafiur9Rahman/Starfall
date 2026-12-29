extends RefCounted
## Validate against the host's character, conversation and physical place.
## No network token, inventory item or offered hand ever goes in the save.
const Tin := preload("res://room_3d/blue_tin.gd")
const Money := Tin.Money
const Order := preload("res://room_3d/guild_order.gd")
const OFFER := "tin/offer/"
const ACCEPT := "tin/accept/"
const CANCEL := "tin/cancel"
const DECLINE := "tin/decline/"
const WINDOW_MS := 30000
const CHANGED := "This notice has changed. Check the board again."
const HANDS := "Stand together at the post with both guild cards."
const TO_BESS := "Blue tin collected   ·   Take it to Bess at Suncrest Oven."
const PASS := "Handoff agreed   ·   5 Silver each when Bess gets her tin."
const CLOSED := "Bess has her tin   ·   Four fruit loaves at the next bake."
const COURIER := "Rue has collected the blue tin from Ink & Quill."
const FRESH := "Fresh from the oven   ·   Four fruit loaves at Suncrest."
var room
var _offer := {}
var _serial := 0

func open(game) -> void:
	room = game
	_offer.clear()
	room.story.order.tin.post(room.world_time.day)

func depart(at:float) -> void:
	if room.story.order.tin.mail_departure(at):
		_publish(room.story,COURIER)

func arrive(at:float) -> void:
	if room.story.order.tin.deliver(at,true):
		_publish(room.story,CLOSED)

func tick(at:float) -> void:
	if _offer and not _together():
		_offer.clear()
	if room.story.order.tin.bake(at):
		_publish(room.story,FRESH)

func _session() -> bool:
	return room.town.party_active and not room.town.party_guest

func _here(body) -> bool:
	return body.outside and not body.ride.mounted and not body.occupied and not body.passage.crossing and (
		room.town.nearest_at(body.actor.position)==Tin.HOLLOW)

func _together() -> bool:
	if not _session() or _offer.is_empty() or Time.get_ticks_msec()>=_offer.until:
		return false
	var members:Dictionary = room.party.play.members
	for slot in [_offer.first,_offer.second]:
		if not members.has(slot) or members[slot].body.get_instance_id()!=_offer.bodies[slot] or not _here(members[slot].body):
			return false
	return members[_offer.first].story.order.tin.carrying()

func _address(slot:int,body) -> String:
	# A stale list cannot offer to a different player who reused the seat.
	return OFFER+str(slot)+"/"+str(body.get_instance_id())

func post_page(number:int,story) -> Dictionary:
	var tin:Tin = story.order.tin
	var page := {who=Tin.HOLLOW,title=Tin.MEETING,role="Northern Road   ·   Guild relay",
		line="The stone road goes to Suncrest. Take turns carrying Bess’s tin here with another guild member.",options=[]}
	if not _session() or tin.stage!=Tin.Stage.OUTBOUND:
		page.line = tin.status()+". "+("Carry on north to Bess at the oven." if tin.carrying() else page.line)
		return page
	var members:Dictionary = room.party.play.members
	var pending := _together()
	if pending and number==_offer.second:
		page.line = "%s wants you to take the tin on to Bess. When you deliver it, you’ll each earn 5 Silver."%tin.sender
		page.options = [[ACCEPT+str(_serial),"Take the second leg"],[DECLINE+str(_serial),"No thanks"]]
	elif tin.carrying():
		if pending:
			page.line = "Waiting for %s to accept. Stay by the post until they do."%members[_offer.second].body.look.name
			page.options = [[CANCEL,"Keep the tin"]]
		else:
			page.line = "Carry on to Suncrest for 1 Gold, or offer a friend the second leg for 5 Silver each. "+HANDS
			for slot in members:
				var friend = members[slot]
				if slot!=number and friend.story.order.member and _here(friend.body):
					page.options.append([_address(slot,friend.body),"Offer to P%d   ·   %s"%[slot+1,friend.body.look.name]])
	else:
		page.line = ("Ask %s to offer you the second leg. Then read this post again to accept."%tin.sender
			if story.order.member else "For a relay, pick up a card at any Guild office first.")
	return page

func _relay(number:int, story, action:String) -> void:
	if not _session():
		return
	var members:Dictionary = room.party.play.members
	# Rebuild the available choices. Never take a name or a slot on trust.
	var allowed := false
	for option in post_page(number,story).options:
		if option[0]==action:
			allowed = true
			break
	if not allowed or not _here(members[number].body):
		room.party.cue(number,"notice",HANDS)
		return
	if action.begins_with(OFFER):
		var other := int(action.get_slice("/",2))
		_serial += 1
		_offer = {first=number,second=other,until=Time.get_ticks_msec()+WINDOW_MS,bodies={}}
		for slot in [number,other]:
			_offer.bodies[slot] = members[slot].body.get_instance_id()
		room.party.cue(number,"notice","Offer sent   ·   Stay by the post for a reply.")
		room.party.cue(other,"notice","Blue tin offered   ·   Read the post to accept.")
	elif action==CANCEL or action.begins_with(DECLINE):
		for slot in [_offer.first,_offer.second]:
			room.party.cue(slot,"notice","Handoff cancelled   ·   The first courier keeps the tin.")
		_offer.clear()
	elif action.begins_with(ACCEPT):
		var first = members[_offer.first]
		if first.story.order.tin.pass_to(story.order,members[number].body.look.name):
			_offer.clear()
			_publish(first.story,PASS)

func _credit(tin:Tin,story,message:String) -> String:
	var result := tin.pay(story)
	if result:
		return "Bess’s Blue Tin   ·   +%s   ·   Thank you!"%Money.amount(result)
	return tin.receipt() if tin.amount_due() else message

func _absent(source:Tin) -> void:
	# Preserve the original traveller record, including position, memories and
	# cooldowns. A full purse leaves a claim on the card for either branch.
	var progress = room.party.progress
	for key in progress.store.players:
		if progress.present(key):
			continue
		var data:Dictionary = progress.store.players[key].story
		if data.guild.tin.role==Tin.Role.NONE:
			continue
		var entry := Tin.new()
		entry.restore(data.guild.tin)
		entry.share(source)
		entry.pay(data)
		data.guild.tin = entry.snapshot()

func _publish(source, message:String, only:=-1) -> void:
	var common:Tin = source.order.tin
	if not _session():
		message = _credit(common,source,message)
		# A closing solo game still settles the last tick in _exit_tree.
		# The HUD is a child and has already left the tree at that point.
		if room.hud.is_inside_tree():
			room._refresh()
			room.hud.notify(message)
		return
	if common.stage==Tin.Stage.RETURNED and common.receiver:
		_absent(common)
	var party = room.party
	for slot in party.play.members:
		var recipient = party.play.members[slot].story
		if recipient!=source:
			recipient.order.tin.share(common)
		var reply:String = message if only<0 or only==slot else ""
		party.send_market(slot,_credit(recipient.order.tin,recipient,reply))
	party.progress.request_save()

func _act(story,who:String,action:String,player_name:String) -> String:
	var order:Order = story.order
	var tin:Tin = order.tin
	if who in Tin.BRANCHES:
		match action:
			Tin.JOIN:
				if who==Tin.SUNCREST:
					return order.issue(story,room.world_time.day)
			Tin.SIGN:
				if tin.sign_up(order.member,player_name):
					return "On your guild card   ·   Collect the tin at Ink & Quill."
			Tin.RELEASE:
				if tin.release():
					return "Notice reopened   ·   The tin is still at Ink & Quill."
			Tin.CLAIM:
				if tin.amount_due() and story.coins<=Money.MAXIMUM-tin.amount_due():
					return "Payment collected"
	elif who in ["toma","scribe"] and action==Tin.PICK_UP and tin.collect():
		return TO_BESS
	elif who=="bess":
		if action==Tin.FINISH and tin.deliver(room.world_time.elapsed_seconds()):
			_offer.clear()
			return CLOSED
		if action==Tin.BUY and tin.buy(story):
			return "Warm fruit loaf   ·   −%s   ·   %d left"%[Money.amount(Tin.PRICE),tin.loaves]
	return ""

# The caller rechecks the player's speaker and distance before dispatch.
func answer(body,story,who:String,action:String,number:=-1) -> void:
	if who==Tin.HOLLOW:
		_relay(number,story,action)
		return
	var message := _act(story,who,action,body.look.name)
	if not message:
		if _session():
			room.party.cue(number,"notice",CHANGED)
		else:
			room.hud.notify(CHANGED)
		return
	_publish(story,message,number if action!=Tin.FINISH else -1)
	if not _session():
		room._save()

# A physical counter is required even when a saved card knows the order.
# The active desk, day, revision, stock and inventory all belong to the host.
func office(body,story,who:String,action:String,number:=-1) -> void:
	var city := Order.Records.Orders.city_at(who)
	if not city or room.town.party_guest or body.occupied or body.ride.mounted or body.passage.crossing:
		return
	if who==Order.BOARD:
		if not body.in_guild or room.guild.target(body)!=who:
			return
	elif body.shop_id in room.Shops.Branch.HALLS:
		if room.shops.target(body)!=who:
			return
	elif not body.outside or room.town.nearest_at(body.actor.position)!=who:
		return
	var book = story.order.book
	var old_rank := Order.Records.Standing.grade(story.order)
	var message:String = book.act(room,story,city,action)
	if message:
		# Visitors have no card serial. Their own claim changes the receipt
		# token, so a duplicate cannot pass inspection.
		if story.order.member:
			book.next()
		message = Order.Records.Standing.promoted(story.order,old_rank,message)
	else:
		message = "That offer has changed. Check the desk again."
	if not _session():
		room._refresh()
		room.hud.notify(message)
		room._save()
		return
	for slot in room.party.play.members:
		var friend = room.party.play.members[slot].story
		if friend!=story:
			friend.order.book.share(book)
		room.party.send_market(slot,message if slot==number else "")
	room.party.progress.request_save()
