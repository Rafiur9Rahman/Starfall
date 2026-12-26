extends RefCounted
## The two branches read the same consignment. Only role and paid belong to
## a character. Names are for the board, never authority to collect a reward.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const Looks := preload("res://room_3d/character_look.gd")
const TimeOfDay := preload("res://room_3d/world_time.gd")
const TITLE := "Bess’s Blue Tin"
const STARFALL := "requests"
const SUNCREST := "suncrest_guild"
const HOLLOW := "bluebell_post"
const BRANCHES := [STARFALL,SUNCREST]
const QUILL := "Ink & Quill"
const MEETING := "Bluebell Hollow"
const OVEN := "Suncrest Oven"
const PREFIX := "tin/"
const JOIN := "tin/register"
const SIGN := "tin/sign"
const RELEASE := "tin/release"
const PICK_UP := "tin/collect"
const FINISH := "tin/return"
const BUY := "tin/loaf"
const CLAIM := "tin/pay"
const REWARD := Money.GOLD
const SHARE := 5*Money.SILVER
const LOAF := "loaf"
const PRICE:int = Goods.ITEMS[LOAF].buy
const BATCH := 4
const BAKES := [7,12,17]
const DAY := TimeOfDay.DAY_SECONDS
const HOUR := TimeOfDay.HOUR_SECONDS
enum Stage { OPEN, RESERVED, OUTBOUND, RELAY, POST, RETURNED, BAKED }
enum Role { NONE, FIRST, SECOND }

var posted := 0
var stage := Stage.OPEN
var sender := ""
var receiver := ""
var bake_at := 0
var loaves := 0
var role := Role.NONE
var paid := false

func snapshot() -> Dictionary:
	return {posted=posted,stage=stage,sender=sender,receiver=receiver,bake_at=bake_at,
		loaves=loaves,role=role,paid=paid}

func share(source) -> void:
	posted = int(source.posted)
	stage = int(source.stage) as Stage
	sender = source.sender
	receiver = source.receiver
	bake_at = int(source.bake_at)
	loaves = int(source.loaves)

func restore(record:Dictionary) -> void:
	share(record)
	role = int(record.role) as Role
	paid = record.paid

static func valid(d:Variant, member:bool) -> bool:
	if not d is Dictionary or d.size()!=8 or not d.get("paid") is bool:
		return false
	if not Goods.valid_count(d.get("stage"),Stage.BAKED) or not Goods.valid_count(d.get("role"),Role.SECOND):
		return false
	if not Goods.valid_count(d.get("posted"),TimeOfDay.MAX_DAY) or (d.stage!=Stage.OPEN and d.posted==0):
		return false
	if not Goods.valid_count(d.get("bake_at"),int((TimeOfDay.MAX_DAY+1)*DAY)) or not Goods.valid_count(d.get("loaves"),BATCH):
		return false
	if not d.get("sender") is String or not d.get("receiver") is String:
		return false
	if d.sender!="" and not Looks.valid_name(d.sender):
		return false
	if d.receiver!="" and (d.sender=="" or not Looks.valid_name(d.receiver)):
		return false
	if d.stage<Stage.RETURNED:
		# JSON reloads enums as floats. Array membership is type sensitive.
		var player_job:bool = int(d.stage) in [Stage.RESERVED,Stage.OUTBOUND,Stage.RELAY]
		if player_job!=(d.sender!="") or (d.stage==Stage.RELAY)!=(d.receiver!=""):
			return false
		if d.paid or d.bake_at!=0:
			return false
	elif d.bake_at<=0 or fmod(d.bake_at,HOUR)!=0. or int(fmod(d.bake_at,DAY)/HOUR) not in BAKES:
		return false
	if d.stage!=Stage.BAKED and d.loaves!=0:
		return false
	if d.role==Role.NONE:
		return not d.paid
	return member and (d.sender!="" if d.role==Role.FIRST else d.receiver!="")

# Offline travellers may have an older snapshot. Check their personal claims
# against the world's actual manifest before trusting a host checkpoint.
static func manifest_matches(common:Dictionary, records:Array) -> bool:
	var first := 0
	var second := 0
	for record in records:
		if record.role==Role.FIRST:
			first += 1
		elif record.role==Role.SECOND:
			second += 1
		if record.paid and common.stage<Stage.RETURNED:
			return false
	return first==int(common.sender!="") and second==int(common.receiver!="")

func post(day:int) -> void:
	# A pre-Guild world, even on Day 80, gets the same first day to read it.
	if posted==0:
		posted = day

func carrying() -> bool:
	return (role==Role.FIRST and stage==Stage.OUTBOUND) or (role==Role.SECOND and stage==Stage.RELAY)

func destination() -> String:
	if stage==Stage.RESERVED and role==Role.FIRST:
		return QUILL
	if carrying():
		return OVEN
	return ""

func amount_due() -> int:
	if stage<Stage.RETURNED or paid or role==Role.NONE:
		return 0
	return REWARD if receiver.is_empty() else SHARE

func pay(story) -> int:
	var amount := amount_due()
	if amount==0 or story.coins>Money.MAXIMUM-amount:
		return 0
	story.coins += amount
	paid = true
	return amount

func sign_up(member:bool, player_name:String) -> bool:
	if not member or stage!=Stage.OPEN or posted==0 or not Looks.valid_name(player_name):
		return false
	stage = Stage.RESERVED
	sender = player_name
	role = Role.FIRST
	return true

func release() -> bool:
	if stage!=Stage.RESERVED or role!=Role.FIRST:
		return false
	sender = ""
	role = Role.NONE
	stage = Stage.OPEN
	return true

func collect() -> bool:
	if stage!=Stage.RESERVED or role!=Role.FIRST:
		return false
	stage = Stage.OUTBOUND
	return true

func pass_to(friend, friend_name:String) -> bool:
	if stage!=Stage.OUTBOUND or role!=Role.FIRST or not Looks.valid_name(friend_name):
		return false
	if not friend.member or friend.tin.role!=Role.NONE:
		return false
	stage = Stage.RELAY
	receiver = friend_name
	friend.tin.share(self)
	friend.tin.role = Role.SECOND
	return true

func mail_departure(at:float) -> bool:
	if stage!=Stage.OPEN or posted==0 or at<posted*DAY:
		return false
	stage = Stage.POST
	return true

func deliver(at:float, by_post:=false) -> bool:
	if not (stage==Stage.POST if by_post else carrying()):
		return false
	stage = Stage.RETURNED
	var midnight := floorf(at/DAY)*DAY
	bake_at = int(midnight+DAY+BAKES.front()*HOUR)
	for hour in BAKES:
		if midnight+hour*HOUR>at:
			bake_at = int(midnight+hour*HOUR)
			break
	return true

func bake(now:float) -> bool:
	if stage!=Stage.RETURNED or now<bake_at:
		return false
	stage = Stage.BAKED
	loaves = BATCH
	return true

func can_buy(story) -> bool:
	return loaves>0 and story.coins>=PRICE and Goods.can_add(story,LOAF)

func buy(story) -> bool:
	if not can_buy(story):
		return false
	story.coins -= PRICE
	story.bag[LOAF] = story.bag.get(LOAF,0)+1
	loaves -= 1
	return true

func next_bake() -> String:
	return "Day %d at %02d:00"%[floori(bake_at/DAY)+1,int(fmod(bake_at,DAY)/HOUR)]

func status() -> String:
	match stage:
		Stage.OPEN:
			return "At Ink & Quill   ·   Open until Rue leaves on Day %d"%(posted+1)
		Stage.RESERVED:
			return "Collect from Toma or Orin at Ink & Quill" if role==Role.FIRST else "Reserved for %s at Ink & Quill"%sender
		Stage.OUTBOUND:
			return "Carry the tin to Bess at Suncrest Oven" if carrying() else "%s has the tin   ·   Meet at Bluebell Hollow"%sender
		Stage.RELAY:
			return "Second leg   ·   Give the tin to Bess" if carrying() else "%s passed the tin to %s"%[sender,receiver]
		Stage.POST:
			return "Rue has the tin in his postbag for Suncrest"
		Stage.RETURNED:
			return "Tin returned   ·   Next bake on "+next_bake()
	return "Fruit loaves at the oven   ·   %d left"%loaves if loaves else "All four fruit loaves sold"

func receipt() -> String:
	if amount_due():
		return "Make room for %s and collect at either guild."%Money.amount(amount_due())
	if paid:
		return "Paid %s   ·   %s"%[Money.amount(REWARD if not receiver else SHARE),"First leg" if role==Role.FIRST and receiver else "Delivered"]
	if stage>=Stage.RETURNED:
		return "Returned by "+(sender+" and "+receiver if receiver else sender if sender else "Rue")
	return ""

func counter(who:String, story, page:Dictionary) -> Dictionary:
	# The regular permit, lunch and flour choices stay on their own counters.
	if who in ["toma","scribe"] and stage==Stage.RESERVED and role==Role.FIRST:
		page.line = ("Those thank-you notes? I wrote them with the tin under my elbow. Tell Bess I’ve washed it twice." if who=="toma"
			else "Toma left this under a stack of letters. I promised I’d put it straight into your hands.")
		page.options.push_front([PICK_UP,"Collect Bess’s blue tin"])
	elif who=="bess":
		if carrying():
			page.line = "That little dent by the handle! I’d know my tin anywhere. Let me take it off your hands."
			page.options.push_front([FINISH,"Give Bess her tin   ·   "+("5 Silver each" if receiver else "1 Gold")])
		elif stage==Stage.RETURNED:
			page.line = "It’s buttered and ready. Four fruit loaves coming out on "+next_bake()+"."
		elif stage==Stage.BAKED and loaves:
			page.line = "Dried pears and a pinch of orange peel. I’ve got %d left from the blue tin."%loaves
			var label := "Fruit loaf   ·   −"+Money.amount(PRICE)
			if story.coins<PRICE:
				label += "   ·   Short of coin"
			elif not Goods.can_add(story,LOAF):
				label += "   ·   Item Box full"
			page.options.push_front([BUY,label,can_buy(story)])
	return page
