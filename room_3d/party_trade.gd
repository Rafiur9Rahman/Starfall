extends RefCounted
## Host only. Nothing leaves either inventory until the second confirmation.
## The two participants receive separate views, even when one is the host.
const Goods := preload("res://room_3d/goods.gd")
const INVITE_SECONDS := 30.0
const INACTIVITY_SECONDS := 120.0
const EMPTY := {"item":"","qty":0,"coins":0}
const TOO_FAR := "Stand near each other to trade."
const CHANGED := "The offer changed. Check both sides again."

class Deal:
	var id: int
	var inviter: int
	var target: int
	var accepted := false
	var revision := 0
	var remaining := INVITE_SECONDS
	var offers := {}
	var confirmed := {}

	func _init(serial: int, sender: int, recipient: int) -> void:
		id = serial
		inviter = sender
		target = recipient
		offers[inviter] = EMPTY.duplicate()
		offers[target] = EMPTY.duplicate()

	func view(number: int) -> Dictionary:
		var other := target if number == inviter else inviter
		var stage := "waiting" if number == inviter else "incoming"
		# Local UI gets copies too. Editing a draft must not change the host's offer.
		return {"id":id,"revision":revision,"stage":"open" if accepted else stage,"other":other,
				"mine":offers[number].duplicate(),"theirs":offers[other].duplicate(),
				"ready":confirmed.has(number),"other_ready":confirmed.has(other)}

var session
var _serial := 0
var _deals: Array[Deal] = []

func _current(number: int) -> Deal:
	for deal in _deals:
		if deal.offers.has(number):
			return deal
	return null

func busy(number: int) -> bool:
	return _current(number) != null

func _near(a: int, b: int) -> bool:
	var members: Dictionary = session.play.members
	if a == b or not members.has(a) or not members.has(b):
		return false
	if session.room.desk.pending.has(a) or session.room.desk.pending.has(b):
		return false
	var first = members[a]
	var second = members[b]
	for member in [first,second]:
		if member.body.passage.crossing or member.body.rest_left>0 or member.body.occupied or not member.speaker.is_empty():
			return false
	return session.room.lodge.same_space(first.body,second.body) and (
			first.body.actor.position.distance_to(second.body.actor.position) <= session.TRADE_RANGE)

func _publish(deal: Deal) -> void:
	# Local callbacks may immediately close a trade, e.g. during another menu.
	session.send_trade(deal.inviter,deal.view(deal.inviter),"")
	if _deals.has(deal):
		session.send_trade(deal.target,deal.view(deal.target),"")

func _close(deal: Deal, message: String, settled := false) -> void:
	_deals.erase(deal)
	if settled:
		# Both changes are final before any callback or network message.
		session.progress.request_save()
		session.send_market(deal.inviter,"",true)
		session.send_market(deal.target,"",true)
	session.send_trade(deal.inviter,{},message)
	session.send_trade(deal.target,{},message)

func _invite(number: int, target: Variant) -> void:
	if not target is int or not _near(number,target):
		session.send_trade(number,{},TOO_FAR)
	elif busy(target):
		session.send_trade(number,{},"That player is already trading.")
	else:
		_serial += 1
		var deal := Deal.new(_serial,number,target)
		_deals.append(deal)
		_publish(deal)

func action(number: int, kind: String, payload: Dictionary) -> void:
	var deal := _current(number)
	if not deal:
		if kind == "invite":
			_invite(number,payload.get("target"))
		else:
			session.send_trade(number,{},"That trade has ended.")
		return
	if not _near(deal.inviter,deal.target):
		_close(deal,TOO_FAR)
		return
	# Slots are reused. A delayed click must match this invitation and this
	# exact pair of offers, including when an edit restores an earlier price.
	if not payload.get("id") is int or not payload.get("revision") is int or (
			payload.id != deal.id or payload.revision != deal.revision):
		session.send_trade(number,deal.view(number),CHANGED)
		return
	if kind == "cancel":
		_close(deal,"Trade cancelled." if deal.accepted else "Invitation closed.")
		return
	if not deal.accepted:
		if kind != "accept" or number != deal.target:
			session.send_trade(number,deal.view(number),"Waiting for the invitation to be accepted.")
			return
		deal.accepted = true
		deal.revision += 1
	elif kind == "offer":
		var offer = payload.get("offer")
		var story = session.play.members[number].story
		if not offer is Dictionary or not Goods.valid_offer(story,offer):
			session.send_trade(number,deal.view(number),"Check your available items and wallet.")
			return
		deal.offers[number] = offer.duplicate()
		deal.confirmed.clear()
		deal.revision += 1
	elif kind == "confirm":
		if deal.offers[deal.inviter] == EMPTY and deal.offers[deal.target] == EMPTY:
			session.send_trade(number,deal.view(number),"Offer an item or money first.")
			return
		if deal.confirmed.has(number):
			return
		deal.confirmed[number] = true
		if deal.confirmed.size() == deal.offers.size():
			_settle(deal)
			return
	else:
		session.send_trade(number,deal.view(number),"Check the current trade.")
		return
	deal.remaining = INACTIVITY_SECONDS
	_publish(deal)

func _settle(deal: Deal) -> void:
	var a := deal.inviter
	var b := deal.target
	var members: Dictionary = session.play.members
	if not Goods.exchange(members[a].story,members[b].story,deal.offers[a],deal.offers[b]):
		_close(deal,"Trade cancelled. Check both bags and balances.")
		return
	_close(deal,"Trade complete.",true)

func tick(delta: float) -> void:
	if _deals.is_empty():
		return
	for deal in _deals.duplicate():
		deal.remaining -= delta
		if deal.remaining <= 0.0:
			_close(deal,"Trade timed out.")
		elif not _near(deal.inviter,deal.target):
			_close(deal,TOO_FAR)

func end_visit(number: int) -> void:
	var deal := _current(number)
	if deal:
		_close(deal,"Trade cancelled. The visit ended.")

func departed(number: int) -> void:
	var deal := _current(number)
	if deal:
		_deals.erase(deal)
		var other := deal.target if number == deal.inviter else deal.inviter
		session.send_trade(other,{},"Trade cancelled. Your trading partner left.")

func clear() -> void:
	_deals.clear()
