extends RefCounted
## Check the primitive schema before trying the atlas. The room also verifies
## the route, real length and ETA before a loaded world may autosave.
const Diary := preload("res://room_3d/life_diary.gd")
const Plan := Diary.Plan
const Paths := Diary.Paths
const BELL_STAGES := [Diary.BELLS,Diary.FERN,Diary.RING,Diary.BACK_TRAIL,Diary.BACK_ROAD,
	Diary.HURT,Diary.MENDING,Diary.LOST,Diary.MEMORIAL]
const FARE_STAGES := [Diary.STEP,Diary.BOARD,Diary.ALIGHT]
const STREETS := {Diary.COMMUTE:"walk",Diary.BED:"walk/back",Diary.DEPART:"approach",
	Diary.UNLOAD:"approach/back",Diary.CHECK_IN:"lodging",Diary.CHECK_OUT:"lodging/back",
	Diary.WALK_IN:"visit",Diary.TO_STOP:"visit/back",Diary.WORK:"walk",Diary.HOME:"walk/back",
	Diary.LODGING:"lodging",Diary.VISIT:"visit"}
const HOLLOW := {Diary.BELLS:Paths.BELLS,Diary.FERN:Paths.FERN,Diary.BACK_TRAIL:Paths.FERN+Paths.REVERSE,
	Diary.BACK_ROAD:Paths.BELLS+Paths.REVERSE}
const Goods := preload("res://room_3d/goods.gd")
const FIELDS := ["stage","due","route","trip","city","choice","money","round_id",
	"last_visit","last_meal","wages","fares","returning","fed","shift","offset"]
const EXTRAS := ["stock","met_at","helping"]
const CARE := ["hurt","observed","aid","death","warnings"]
const MAX_LEG := 5000.
const MAX_STEP := 3.
const EPS := .05
static var survey := {}

static func _range(value:Variant,lo:float,hi:float) -> bool:
	return (value is float or value is int) and is_finite(value) and value>=lo and value<=hi

static func valid(data:Variant,world:Variant={}) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not Plan.Day.valid(world) or not (data.has_all(Plan.JOBS.keys()) or data.has_all([Plan.POST,Plan.DRIVER]) and data.size()==2):
		return false
	var time:float = (world.day-1)*Plan.D+world.seconds
	for who in data:
		if not Plan.JOBS.has(who) or not _person(who,data[who],time):
			return false
	return _same_coach(data[Plan.POST],data[Plan.DRIVER])

# A partly boarded passenger hasn't paid yet. A paid passenger may have
# a different clock origin after yielding but must be on the same carriage.
static func _same_coach(post:Dictionary,driver:Dictionary) -> bool:
	if post.stage==Diary.STEP:
		return driver.stage==Diary.BOARD and absf(driver.due-post.due)<=EPS and post.money>=Plan.FARE
	if post.stage!=Diary.RETURN or post.choice!="coach":
		return true
	return post.fares>0 and driver.stage==Diary.RETURN and absf(post.due-driver.due)<=EPS and (
			absf(post.offset[0]-driver.offset[0])<=EPS and absf(post.offset[1]-driver.offset[1])<=EPS)

static func _leg(who:String,d:Dictionary) -> bool:
	if d.fares and who!=Plan.POST:
		return false
	if d.stage in BELL_STAGES and (who!=Plan.BELL or not d.has("care")):
		return false
	if d.stage in FARE_STAGES and who not in [Plan.POST,Plan.DRIVER]:
		return false
	if d.choice=="coach" and who!=Plan.POST:
		return false
	if STREETS.has(d.stage):
		return d.route==who+"/"+STREETS[d.stage]
	if HOLLOW.has(d.stage):
		return d.route==HOLLOW[d.stage]
	if who==Plan.DRIVER:
		# The first 0.17.0 checkpoint placed Paz in the parked carriage.
		match d.stage:
			Diary.WAIT,Diary.RETURN: return d.route==Paths.COACH+Paths.REVERSE
			Diary.OUT: return d.route==Paths.COACH
			Diary.BOARD: return d.route in ["step",Paths.COACH]
			Diary.STEP: return d.route in ["paz/climb","step"]
			Diary.ALIGHT: return d.route in ["paz/climb/back","step/back"]
		return false
	if d.stage in FARE_STAGES:
		return d.choice=="coach" and d.route=={Diary.BOARD:"rue/visit/back",Diary.STEP:"step",Diary.ALIGHT:"alight"}[d.stage]
	if d.stage in [Diary.OUT,Diary.RETURN]:
		if d.returning!=(d.stage==Diary.RETURN):
			return false
		if d.choice=="coach":
			return d.returning and d.route==Paths.COACH+Paths.REVERSE and d.city==Paths.SUN
		if d.route==Paths.BANK:
			return d.city==Paths.STAR
		for i in Paths.LINKS.size():
			if d.route==Paths.link(i) or d.route==Paths.link(i,true):
				return d.city==Paths.LINKS[i][1 if d.route.ends_with(Paths.REVERSE) else 0]
		return false
	if d.stage in [Diary.WAIT,Diary.BREAK]:
		return d.route.begins_with(who+"/") or d.route.begins_with("link/")
	return d.route.begins_with(who+"/")

static func _duration(who:String,d:Dictionary,length:float) -> float:
	if d.stage in [Diary.STEP,Diary.ALIGHT]:
		return Plan.BOARDING
	var pace := Plan.STREET_PACE
	if d.stage in [Diary.OUT,Diary.RETURN] or HOLLOW.has(d.stage):
		pace = Plan.COACH_PACE if d.choice=="coach" else Plan.JOBS[who].pace
		if d.stage==Diary.BACK_TRAIL and d.choice in ["safe","aid"]:
			pace = Plan.STREET_PACE
	return length*Plan.Day.SPEED/pace

static func _person(who:String,d:Variant,time:float) -> bool:
	if not d is Dictionary or not d.has_all(FIELDS):
		return false
	var count:int = d.size()
	if not d.stage is String or d.stage not in Diary.STANDING and d.stage not in Diary.MOVING:
		return false
	if d.has("team_yaw"):
		if who!=Plan.DRIVER or d.stage in [Diary.OUT,Diary.RETURN,Diary.WAIT,Diary.BOARD] or not _range(d.team_yaw,-PI,PI):
			return false
		count -= 1
	if d.has("care"):
		if who!=Plan.BELL or not d.care is Dictionary or not d.care.has_all(CARE) or d.care.size()!=CARE.size():
			return false
		for key in ["hurt","aid","death"]:
			if not _range(d.care[key],0.,time+EPS):
				return false
		if not Goods.valid_count(d.care.warnings,Plan.Day.MAX_DAY) or not _range(d.care.observed,0.,Plan.AID_SECONDS):
			return false
		if (d.care.death>0.)!=(d.stage in [Diary.LOST,Diary.MEMORIAL]):
			return false
		if d.care.death>0. and (d.care.death<d.care.hurt or d.care.aid>0. or d.care.observed<Plan.AID_SECONDS):
			return false
		if d.care.aid>0. and d.care.aid<d.care.hurt:
			return false
		count -= 1
	if count!=FIELDS.size():
		if count!=FIELDS.size()+EXTRAS.size() or not d.has_all(EXTRAS):
			return false
		if not Goods.valid_count(d.stock,Plan.PACKS.get(who,0)) or not _range(d.met_at,0.,time+EPS) or not d.helping is bool:
			return false
	if not _range(d.due,maxf(0.,time-Plan.Day.SPEED),time+Plan.D*2.):
		return false
	for key in ["shift","last_visit","last_meal"]:
		if not _range(d[key],0.,time+EPS):
			return false
	for key in ["round_id","fares","wages"]:
		if not Goods.valid_count(d[key],Plan.Day.MAX_DAY):
			return false
	if not Goods.valid_count(d.money,Plan.Money.MAXIMUM) or d.wages>d.round_id or d.fares>d.round_id:
		return false
	if not (d.fed is bool and d.returning is bool and d.route is String and d.trip is Dictionary):
		return false
	if d.city not in Diary.Paths.TOWNS or d.choice not in Diary.CHOICES:
		return false
	if not d.offset is Array or d.offset.size()!=2:
		return false
	for v in d.offset:
		if not _range(v,-MAX_STEP,MAX_STEP):
			return false
	if not survey.is_empty() and not survey.has(d.route):
		return false
	if not _leg(who,d):
		return false
	if d.stage not in Diary.MOVING:
		return d.stage in Diary.STANDING and d.trip.is_empty()
	var c:Dictionary = d.trip
	if not c.has_all(Diary.Clock.FIELDS) or c.size()!=Diary.Clock.FIELDS.size():
		return false
	if c.version!=Diary.Clock.VERSION or c.route!=d.route or not _range(c.depart,0.,time+EPS):
		return false
	if not _range(c.duration,Diary.Clock.MIN_STEP,Plan.D) or not _range(c.wait,0.,Plan.H):
		return false
	var length:float = survey.get(d.route,MAX_LEG)
	if not _range(c.from_m,0.,length) or not _range(c.stop_m,0.,length):
		return false
	if survey.has(d.route):
		if absf(c.duration-_duration(who,d,length))>EPS or (c.wait>0. and absf(c.stop_m-length*.5)>EPS):
			return false
		if absf(d.due-(c.depart+c.duration*(1.-c.from_m/length)+c.wait))>EPS:
			return false
	return true
