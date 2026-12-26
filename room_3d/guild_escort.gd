extends RefCounted
## A warrant travels with a character. The world already owns the road,
## schedule and actual visitor. A player cannot claim a made-up arrival.
const R := preload("res://room_3d/regional_orders.gd")
const Diary := R.Public.Diary
const Plan := R.Plan
const COACH := Plan.DRIVER
const KEEPER := Plan.BELL
const BELL_OUT := [Diary.DEPART,Diary.BELLS,Diary.FERN]
const BELL_BACK := [Diary.BACK_TRAIL,Diary.BACK_ROAD,Diary.UNLOAD]
const WALK := 150
const LEG := 150
const WALK_RADIUS := 8.
const GUIDE_RADIUS := 32.
const COACH_RADIUS := 14.
const OUTBOUND := [Diary.DEPART,Diary.OUT,Diary.WALK_IN,Diary.BREAK,Diary.WAIT,Diary.CHECK_IN,Diary.CHECK_OUT]
const UPDATE_STEP := 15
const HEADING_SECONDS := .25
const POSITION_MARGIN := .1
const TO_CM := 100
const PAY := {"rue":140,"paz":220,"bryn":165,"ena":155,"orla":125,"ansel":175,"tess":240,"nima":170,"lark":155,KEEPER:190}
const POST := "guard_"
const MAX_TRIP := Plan.Day.MAX_DAY
# Only the fields returned by snapshot belong in a save or market message.
var who := ""
var trip := 0
var ready := false
var turn := false
var first := 0.
var second := 0.
var paid := {}
var _route := ""
var _last := 0.
var _pos := Vector3.ZERO
var _at := -1.
var _present := false
var _crest := -1
var _line := ""

func snapshot() -> Dictionary:
	return {who=who,trip=trip,ready=ready,turn=turn,first=roundi(first*TO_CM),
		second=roundi(second*TO_CM),paid=paid.duplicate()}

static func valid(d:Variant,member:bool) -> bool:
	if not d is Dictionary or d.size()!=7 or not d.get("turn") is bool or not d.get("who") is String or not d.get("ready") is bool or not d.get("paid") is Dictionary:
		return false
	if d.who and (d.who not in PAY or not member):
		return false
	if not R.Goods.valid_count(d.get("trip"),MAX_TRIP) or (d.trip and not d.who):
		return false
	for id in d.paid:
		if not member or id not in PAY or not R.Goods.valid_count(d.paid[id],MAX_TRIP) or d.paid[id]<1:
			return false
	if d.trip and d.trip<=d.paid.get(d.who,0):
		return false
	var front := LEG if d.who==COACH else WALK
	var back := LEG if d.who in [COACH,KEEPER] else 0
	if not R.Goods.valid_count(d.get("first"),front*TO_CM) or not R.Goods.valid_count(d.get("second"),back*TO_CM):
		return false
	if d.turn and (d.who!=KEEPER or d.first!=front*TO_CM):
		return false
	if d.who==KEEPER and d.second and not d.turn:
		return false
	if not d.trip and (d.first or d.second or d.ready):
		return false
	return not d.ready or (d.first==front*TO_CM and d.second==back*TO_CM)

func _reset() -> void:
	trip = 0
	first = 0.
	second = 0.
	ready = false
	turn = false
	_route = ""
	_present = false
	_crest = -1
	_line = ""

func restore(d:Dictionary) -> void:
	_reset()
	paid = {}
	for id in d.paid:
		paid[id] = int(d.paid[id])
	who = d.who
	trip = int(d.trip)
	ready = d.ready
	turn = d.turn
	first = float(d.first)/TO_CM
	second = float(d.second)/TO_CM

static func title(id:String) -> String:
	if id==KEEPER:
		return "The bell at Fern Hollow"
	return "North Bridge outrider" if id==COACH else "Walk with "+id.capitalize()

static func linked(id:String,city:String) -> bool:
	var job:Dictionary = Plan.JOBS[id]
	return city==job.from or city==job.to

func act(game,story,city:String,verb:String,id:String) -> String:
	if id not in PAY:
		return ""
	var job:Dictionary = Plan.JOBS[id]
	if verb=="escort" and not who and not story.order.book.work and linked(id,city):
		if id==KEEPER and game.living.public_life.remembered():
			return ""
		who = id
		_reset()
		return "%s   ·   Meet in %s around %s."%[title(id),job.from,Plan.stamp(job.leave*Plan.H)]
	if id!=who:
		return ""
	if verb=="release" and not ready:
		who = ""
		_reset()
		return "Escort cancelled. "+id.capitalize()+" keeps their own plans."
	if verb!="settle" or not ready or trip<=paid.get(id,0):
		return ""
	var amount:int = PAY[id]
	if story.coins>R.Goods.MAX_COIN-amount:
		return "Make room in your purse. The Guild still owes you."
	paid[id] = trip
	story.coins += amount
	story.order.book.record(game.world_time.day,POST+id,city,amount)
	who = ""
	_reset()
	return "Safe arrival at "+job.to+"   ·   +"+Plan.Money.amount(amount)

func complete() -> bool:
	if who==KEEPER:
		return first>=WALK and turn and second>=LEG
	return first>=LEG and second>=LEG if who==COACH else first>=WALK

func progress() -> String:
	if ready:
		return "Arrival witnessed   ·   Fee waiting"
	if not trip:
		return "Meet "+who.capitalize()+"   ·   "+Plan.JOBS[who].from
	if complete():
		return "Stay for arrival in "+Plan.JOBS[who].to
	if who==KEEPER:
		if turn:
			return "Keep Fenn safe on the way back   ·   %d / %d m"%[int(second),LEG]
		return "Stay with Fenn at the bell" if first>=WALK else "Walk out together   ·   %d / %d m"%[int(first),WALK]
	if who==COACH:
		return "Bridge %d/%d m   ·   Climb %d/%d m"%[int(first),LEG,int(second),LEG]
	return "Walk together   ·   %d / %d m"%[int(first),WALK]

func guide(game,at:Vector3) -> String:
	var coach := who==COACH
	var distance:float = at.distance_to(game.actor.position)
	var name := who.capitalize()
	if game.ride.mounted!=coach:
		return "Mount up for Paz" if coach else "Dismount for "+name
	if distance>(COACH_RADIUS if coach else WALK_RADIUS):
		return "Catch up with "+name
	if not trip:
		return "Leave with "+name+"   ·   "+Plan.stamp(Plan.JOBS[who].leave*Plan.H)
	if complete():
		return name+"   ·   Stay to arrival"
	if who==KEEPER:
		if turn:
			return "Return   ·   %d/%d m"%[int(second),LEG]
		return "Watch over Fenn" if first>=WALK else "Fenn   ·   %d/%d m"%[int(first),WALK]
	if coach:
		return "Watch   %d/%d m   ·   %d/%d m"%[int(first),LEG,int(second),LEG]
	return name+"   ·   %d / %d m"%[int(first),WALK]

func _miss() -> void:
	_reset()
	_line = "Missed the handover. Meet "+who.capitalize()+" on the next trip."

func _finished(d:Diary) -> bool:
	if d.round_id!=trip:
		return true
	if who==KEEPER:
		return d.stage in [Diary.HOME,Diary.BED] or (d.returning and not turn)
	if who==COACH:
		return d.stage in [Diary.VISIT,Diary.TO_STOP,Diary.BOARD,Diary.RETURN,Diary.BED,Diary.HOME]
	return d.returning or d.stage in [Diary.HOME,Diary.BED,Diary.FINISH]

func _arrived(d:Diary) -> bool:
	if d.city!=d.job.to or d.round_id!=trip:
		return false
	if who==KEEPER:
		return d.stage==Diary.FINISH and d.last_visit>d.shift
	if who==COACH:
		return d.stage in [Diary.ALIGHT,Diary.WALK_IN] and d.choice!="rain"
	return d.stage==Diary.VISIT and d.last_visit>d.shift and d.choice!="late"

# The keeper's own schedule decides whether to turn at the fork, ring the
# bell or wait for first aid. A safe retreat earns the same fee. Picking a
# fight cannot improve the reward. Neither a jump in time nor the unseen
# rescue party can witness this part of the job for the player.
func _bell_watch(d:Diary,near:bool) -> bool:
	if d.stage in [Diary.LOST,Diary.MEMORIAL]:
		who = ""
		_reset()
		_line = "Fenn’s bell is silent. The Mossbell Guild has withdrawn the watch."
		return false
	if trip and d.choice=="safe" and d.care.hurt>=d.shift:
		_miss()
		return false
	if d.stage==Diary.HURT:
		if turn:
			turn = false
			_line = "Fenn needs help at the bell."
		return false
	if d.stage in BELL_BACK:
		return turn
	if d.stage in BELL_OUT:
		return true
	if d.stage in [Diary.BREAK,Diary.RING,Diary.MENDING] and near and first>=WALK and not turn and d.choice!="safe":
		turn = true
		_line = "Turn back together. Walk Fenn home to Mossbell." if d.stage==Diary.BREAK else "Stay with Fenn and walk back to Mossbell."
	return false

# Track only active players. On reconnect no baseline exists. During a
# pause, black screen, skipped clock or route change no distance accrues.
func _follow(world,body,jumped:bool) -> void:
	var d:Diary = world.table.people[who]
	if trip and _finished(d) and d.stage not in [Diary.LOST,Diary.MEMORIAL]:
		_miss()
		return
	var coach := who==COACH
	var actor = world.actors.get(who)
	var pos:Vector3 = body.actor.position
	var near:bool = not jumped and actor!=null and body.outside and not body.occupied and not body.passage.crossing and (
		actor.npc.position.distance_to(pos)<=(COACH_RADIUS if coach else WALK_RADIUS))
	if trip and _present and _arrived(d) and near and complete():
		ready = true
		_line = who.capitalize()+" made it! Collect "+Plan.Money.amount(PAY[who])+" at any Guild."
		return
	var moving:bool = d.stage==Diary.OUT if coach else (d.stage in OUTBOUND and not d.returning and d.choice!="cover")
	if who==KEEPER:
		moving = _bell_watch(d,near and not body.ride.mounted)
		if d.stage==Diary.FINISH and trip:
			_miss()
			return
	if not near or not moving or (body.ride.mounted!=coach) or d.round_id<=paid.get(who,0):
		_route = ""
		_present = false
		return
	if not trip:
		trip = d.round_id
		_line = "On watch with Paz   ·   Ride beside the coach." if coach else "Walking with "+who.capitalize()+"   ·   Keep close."
	_present = true
	if not d.clock or (who!=KEEPER and d.stage not in [Diary.DEPART,Diary.OUT,Diary.WALK_IN]):
		_route = ""
		return
	var now:float = world.table.now
	var metres := d.clock.metres(now)
	if not d.clock.stopped(now):
		body.escort_direction = pos_along(d,now)
		body.escort_pace = d.speed()
	if _route==d.route and _at<now and now-_at<=world.table.MAX_FRAME:
		# Neither waiting at the end nor running circles around a stationary
		# wagon earns miles. A sudden distant warp breaks this pair of samples.
		var walked := pos.distance_to(_pos)
		var limit:float = body.ride.GALLOP*(now-_at)/Plan.Day.SPEED+POSITION_MARGIN
		if walked<=limit:
			var joined := clampf(metres-_last,0.,walked)
			if (coach and metres>d.clock.length*.5) or (who==KEEPER and turn):
				second = minf(LEG,second+joined)
			else:
				first = minf(LEG if coach else WALK,first+joined)
	_at = now
	_route = d.route
	_last = metres
	_pos = pos

static func pos_along(d:Diary,now:float) -> Vector3:
	var ahead := d.at(minf(d.due,now+Plan.Day.SPEED*HEADING_SECONDS))-d.at(now)
	ahead.y = 0
	return ahead.normalized()

# Omit per-frame network traffic. Transitions and distance milestones go
# to this character only. Progress in between is present in host saves.
func tick(world,body,story,slot:int,jumped:bool) -> void:
	body.escort_pace = 0.
	if not who or ready:
		return
	_line = ""
	var was := complete()
	_follow(world,body,jumped)
	if not was and complete() and not ready:
		_line = progress()
	var crest := floori((first+second)/UPDATE_STEP)
	if not _line and crest==_crest:
		return
	_crest = crest
	var room = world.room
	if _line:
		story.order.book.next()
	if slot>=0:
		room.party.send_market(slot,_line)
		if _line:
			room.party.progress.request_save()
	elif _line:
		room.hud.notify(_line)
		room._save()
