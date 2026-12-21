extends RefCounted
## One copy per stable player. The ledger of work is public. A resident's
## recognition, confidences and promises never go through copy_town().
const Plan := preload("res://room_3d/life_plan.gd")
const Friends := preload("res://room_3d/friendship.gd")
const Goods := preload("res://room_3d/goods.gd")
const MAX_DAY := Plan.Day.MAX_DAY
const FACE := "face"
const NAME := "name"
const INCIDENT := ["when","seen","source","evidence","told","paid","receipt"]
const FIELDS := ["days","last_day","named","parted","promise","kept","confidence","shared"]
# An outing can cross midnight. Keep its route number separately from
# contact dates so the next morning is never a second invitation.
const MOMENTS := ["outing","walk","rescue","slice"]
const CRUST := "crust"
const SOFT := "soft"
var contacts := {}
var tray_day := 0
var incident := {}

func get_contact(id:String) -> Dictionary:
	return contacts.get(id,{days=0,last_day=0,named=false,parted=0,promise=0,kept=false,confidence=false,
		shared=false,outing=0,walk=0,rescue=0,slice=""})

func mark(id:String,day:int) -> Dictionary:
	var record := get_contact(id)
	var contact := Friends.new()
	contact.last_day = int(record.last_day)
	contact.days = int(record.days)
	contact.visit_day = day
	if day>contact.last_day:
		contact.contact()
	record.days = contact.days
	record.last_day = contact.last_day
	contacts[id] = record
	return record

# A promise belongs to an outing, which can run past midnight. Close it
# only when that particular resident actually leaves the meeting place.
# A guest who is away keeps the original number until a later visit.
static func part(contacts:Dictionary,who:String,trip:int) -> bool:
	if not contacts.has(who) or trip<=0 or contacts[who].promise!=trip:
		return false
	contacts[who].promise = 0
	contacts[who].missed = true
	return true

static func retire(contacts:Dictionary,who:String) -> bool:
	if not contacts.has(who):
		return false
	var r:Dictionary = contacts[who]
	if not r.promise and not r.has("missed"):
		return false
	r.promise = 0
	r.erase("missed")
	return true

static func closeness(r:Dictionary) -> Friends.Stage:
	var contact := Friends.new()
	contact.days = int(r.days)
	return contact.stage(r.shared,r.kept,r.confidence)

func snapshot() -> Dictionary:
	return {contacts=contacts.duplicate(true),tray_day=tray_day,incident=incident.duplicate(true)}

static func _incident(record:Dictionary,day:int) -> bool:
	if record.is_empty():
		return true
	if not record.has_all(INCIDENT) or record.size()!=INCIDENT.size() or not record.seen is Dictionary:
		return false
	for key in ["when","told","paid"]:
		var t = record[key]
		if not (t is float or t is int) or not is_finite(t) or t<0 or t>Plan.D*MAX_DAY:
			return false
	if floori(record.when/Plan.D)+1!=day or (record.paid>0 and record.paid<record.when):
		return false
	for id in record.seen:
		if not Plan.JOBS.has(id) or record.seen[id] not in [FACE,NAME]:
			return false
	if record.source!="":
		if record.source!=Plan.SHEPHERD or not record.seen.has(record.source) or record.told<record.when:
			return false
		if record.evidence not in [FACE,NAME] or (record.evidence==NAME and record.seen[record.source]!=NAME):
			return false
		if record.seen.has(Plan.GUARD) or record.paid>0 and record.told>record.paid:
			return false
	elif record.evidence!="" or record.told!=0.:
		return false
	if not record.receipt is Array or (record.paid==0 and not record.receipt.is_empty()):
		return false
	for id in record.receipt:
		if not (id in record.seen or id==Plan.GUARD and record.source!="") or record.receipt.count(id)!=1:
			return false
	return true

static func valid(data:Variant) -> bool:
	if not data is Dictionary or data.size()!=3 or not data.get("contacts") is Dictionary:
		return false
	if not Goods.valid_count(data.get("tray_day"),MAX_DAY) or not data.get("incident") is Dictionary:
		return false
	if not _incident(data.incident,int(data.tray_day)):
		return false
	for id in data.contacts:
		var r = data.contacts[id]
		if not Plan.JOBS.has(id) or not r is Dictionary or not r.has_all(FIELDS):
			return false
		var fields:int = r.size()
		if r.has("missed"):
			if not r.missed is bool or not r.missed or r.kept or r.promise!=0:
				return false
			fields -= 1
		if fields!=FIELDS.size():
			if fields!=FIELDS.size()+MOMENTS.size() or not r.has_all(MOMENTS):
				return false
			for event in ["outing","walk","rescue"]:
				if not Goods.valid_count(r[event],MAX_DAY) or (r[event]>0 and not r.shared):
					return false
			if r.slice not in ["",CRUST,SOFT] or (r.slice!="" and (id!=Plan.POST or not r.outing)):
				return false
			if r.rescue and id!=Plan.BELL:
				return false
		if not Friends.valid_dates(r) or r.days>r.last_day:
			return false
		for key in ["parted","promise"]:
			if not Goods.valid_count(r[key],MAX_DAY):
				return false
		for key in ["named","kept","confidence","shared"]:
			if not r[key] is bool:
				return false
		if r.kept and (not r.shared or r.promise>0):
			return false
		if r.confidence and (not r.kept or r.days<Friends.FAMILIAR):
			return false
	if not data.incident.is_empty():
		for id in data.incident.seen:
			if data.incident.seen[id]==NAME and (not data.contacts.has(id) or not data.contacts[id].named):
				return false
	return true

func restore(data:Dictionary) -> void:
	contacts = data.contacts.duplicate(true)
	for r in contacts.values():
		if not r.has("outing"):
			r.merge({outing=0,walk=0,rescue=0,slice=""})
		for key in ["last_day","days","parted","promise","outing","walk","rescue"]:
			r[key] = int(r[key])
	tray_day = int(data.tray_day)
	incident = data.incident.duplicate(true)
