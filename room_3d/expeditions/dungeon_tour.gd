extends RefCounted
## Only the private build and editor opt in. A trip is a fresh, unsaved
## single-player room. No IDs from an existing save or a peer are accepted.
const Map := preload("res://room_3d/deep_survey.gd")
const Arms := preload("res://room_3d/armoury/catalogue.gd")
const Keepers := preload("res://room_3d/expeditions/keeper_sites.gd")
const FLAG := "--dungeon-tour"
const FLOORS := [1,2,3,5,10,25]
const KINDS := ["Sword","Bow","Staff"]
const ORIGINALS := ["Cinderbell","Willowbank","Nightfall"]
const PER_KIND := Arms.CHOICES+1
const VAULT_DISTANCE := 7.
const STARTS := ["Entrance","Vault fight","Cleared vault","Keeper duel"]
enum Start { ENTRANCE, VAULT, STAR, DUEL }
enum Row { SITE, LEVEL, FROM, KIT, RULES }
const FIELDS := ["site","floor","start","kit","safe"]
const CAPTIONS := ["Dungeon","Floor","Start at","Weapon","Damage"]
const FIRST := {site=4,floor=0,start=Start.VAULT,kit=0,safe=1}

static func available() -> bool:
	return OS.has_feature("editor") or ProjectSettings.get_setting("starfall/playtest/dungeons",false)==true

static func count(field:int,plan:Dictionary) -> int:
	match field:
		Row.SITE: return Map.COUNT
		Row.LEVEL: return FLOORS.size()
		Row.FROM: return STARTS.size() if Keepers.for_site(plan.site)>=0 else Start.DUEL
		Row.KIT: return KINDS.size()*PER_KIND
		Row.RULES: return 2
	return 0

static func allowed(plan:Dictionary) -> bool:
	if not available():
		return false
	for row in FIELDS.size():
		var value = plan.get(FIELDS[row])
		if not value is int or value<0 or value>=count(row,plan):
			return false
	return true

static func cycle(plan:Dictionary,row:int,step:int) -> void:
	var field:String = FIELDS[row]
	plan[field] = posmod(plan[field]+step,count(row,plan))
	if plan.start==Start.DUEL and Keepers.for_site(plan.site)<0:
		plan.start = Start.VAULT

@warning_ignore("integer_division")
static func family(index:int) -> int:
	return index/PER_KIND

static func weapon_name(index:int) -> String:
	var gear := family(index)
	var item := index%PER_KIND+1
	return Arms.title(gear,item) if item<=Arms.CHOICES else ORIGINALS[gear]

static func choice(plan:Dictionary,row:int) -> String:
	match row:
		Row.SITE: return Map.TITLES[plan.site]
		Row.LEVEL: return str(FLOORS[plan.floor])
		Row.FROM:
			if plan.start==Start.DUEL:
				return "Duel "+Keepers.NAMES[Keepers.for_site(plan.site)]
			return STARTS[plan.start]
		Row.KIT: return weapon_name(plan.kit)+"   ·   "+KINDS[family(plan.kit)]
		Row.RULES: return "No defeat" if plan.safe else "Normal"
	return ""

static func describe(plan:Dictionary) -> String:
	var guest := Keepers.for_site(plan.site)
	var name:String = Keepers.NAMES[guest] if guest>=0 else "Introductory vault"
	return "%02d / %02d    ·    %s    ·    %s"%[plan.site+1,Map.COUNT,Map.BRANCH[plan.site],name]

static func preview(plan:Dictionary) -> String:
	match plan.start:
		Start.ENTRANCE: return "Clear both galleries and ring the bells."
		Start.VAULT: return "Both bells are lit. Face the vault guardian."
		Start.STAR:
			if Keepers.for_site(plan.site)>=0:
				return "Use the centre star to challenge the Keeper."
			return "Inspect the vault or take the next descent."
		Start.DUEL: return "Fight the Keeper, then return to the vault."
	return ""

static func selected(f) -> int:
	if not f or f.gear<0:
		return -1
	return f.gear*PER_KIND+posmod(f.variant-1,PER_KIND)

static func equip(room,plan:Dictionary) -> void:
	var f = room.training._enter(0,room)
	var kind := family(plan.kit)
	f.arts.reset()
	f.arts.variants[kind] = (plan.kit%PER_KIND+1)%PER_KIND
	f.select(kind,true)
	f.shield = true
	f.cooldown = 0.
	room.training.arms.equipped(f)
	room.party.protected = bool(plan.safe)

static func depart(room,plan:Dictionary) -> void:
	# Use the same ledger transitions as real clears. No artificial front,
	# inventory rewards, time advances or changes to an existing world.
	room.training.depart(0)
	room.story.finds.restore({held={},cleared=0,best=0})
	var d = room.depths
	d.restore({})
	d.book.open(plan.site,Map.TOLL,d.clock())
	var destination:int = FLOORS[plan.floor]
	for level in range(1,destination+1):
		if level==destination and plan.start==Start.ENTRANCE:
			break
		var code := Map.id(plan.site,level)
		for i in Map.GUARD:
			d.book.hit(code,i,Map.maximum(plan.site,level,i))
			d.book.ring(code,i)
		if level<destination or plan.start>=Start.STAR:
			d.book.hit(code,Map.GUARD,Map.maximum(plan.site,level,Map.GUARD))
	d._rebuild_thresholds()
	var key := Map.id(plan.site,destination)
	d.floor_at(key)
	var spawn := Map.spawn(key,0)
	if plan.start!=Start.ENTRANCE:
		var gap := VAULT_DISTANCE if plan.start==Start.VAULT else Map.REACH*.78
		spawn = Map.world(key,Map.ALTAR+Vector2.DOWN*gap)
	d._place(room,0,spawn)
	equip(room,plan)
	room.hud.notify("%s   ·   F%d   ·   %s   ·   Start / Esc for travel"%[Map.TITLES[plan.site],destination,weapon_name(plan.kit)])
