extends RefCounted
## Order is part of the network protocol and the authored effects timeline.
enum Move {
	UNDERTOW, SLIPSTREAM, HIGH_WATER, TEMPER, RIVET, KILN, FIRST_LIGHT, WING_STEP, DAWN,
	TRELLIS, BLOOM, GARDEN, CROSSWIND, SKIP, HORIZON, PINS, RETURN, SPLIT,
	CATCH, STITCH, EBB, HONEY, BEE, JELLY, CHART, HOME, CONJUNCTION
}
const CHOICES := 3
const CELLS := 3
const WEAPONS := ["Sawtide","Forgefall","Daybreak","Rosebriar","Windkite","Forklight",
	"Pearlsong","Apiary","Northstar"]
const COLOURS := [0x69e1df,0xff9855,0xffdf88,0xff8fa1,0xa2efc3,0xb1bdff,0x8cdffa,0xffca51,0xc2acff]
const TITLES := [
	"Undertow","Slipstream","High water","Temper","Rivet driver","Kiln door",
	"First light","Wing step","Dawn chorus","Trellis","Borrowed bloom","Wild garden",
	"Crosswind","Skipping shot","Red horizon","Twin pins","Return stroke","Split sky",
	"Catch a wave","Pearl stitch","Ebb tide","Honey trail","Errand bee","Royal jelly",
	"Star chart","Homeward","Conjunction"
]
const DESCRIPTIONS := [
	"Hook a light foe or pull yourself to a heavy one.",
	"Sidestep a hit and cut twice across your wake.",
	"Spend lit teeth for a wider breaking wave.",
	"Brace just before a heavy hit to store heat.",
	"Spend heat to break armour for follow-up hits.",
	"Drive three bursts along a molten seam.",
	"Catch a missile and return it on your next hit.",
	"Dash to guard a friend or sidestep alone.",
	"Catch frontal blows and return a radiant fan.",
	"Lay a thorn line to snag a pursuer.",
	"Mark a target. A broken trellis sharpens the shot.",
	"Collapse your brambles around grounded foes.",
	"Kick sideways and shoot. Stronger in the air.",
	"Bounce a low arrow off earth or water.",
	"Ride a gust and loose three arrows on the way.",
	"Stretch a live wire across the target's path.",
	"Spend a spark or fire from the air for a charged hit.",
	"Discharge both pins and the wire between them.",
	"Turn one incoming wave or strike into a pearl.",
	"Restore a friend or yourself. Pearls heal more.",
	"Weave a sheltered lane against ranged attacks.",
	"Coat a pursuer in slowing honey.",
	"Fetch a loose find or return with nectar.",
	"Spend honey cells to absorb incoming blows.",
	"Place a star at your feet for twelve seconds.",
	"Travel back to your star along an open path.",
	"Time the eclipse for a narrow, powerful beam."
]
# Seconds. First impact on the authored motion, recovery and independent refresh.
const CONTACT := [.18,.22,.50,.16,.21,.20,.10,.22,.44,.32,.29,.52,.18,.32,.24,.32,.26,.24,.20,.34,.46,.32,.39,.15,.30,.30,.44]
const LENGTH := [.57,.61,.86,.76,.52,.86,.76,.53,1.44,.68,.57,.88,.52,.58,.86,.60,.54,.74,.88,.67,.79,.66,.89,.52,.58,.78,.82]
const RELOAD := [3.,4.,9.,3.,3.4,8.,3.,4.,10.,4.,3.,9.,3.,3.5,8.,4.,3.,9.,3.,7.,11.,4.,5.,10.,3.,4.,8.]
const REACH := [5.6,3.8,8.,0.,3.5,7.5,0.,5.,7.,13.,20.,13.,21.,23.,21.,15.,21.,15.,0.,9.,11.,17.,11.,0.,0.,18.,19.]
# Kept in a single table so combat tuning does not change rendering or input.
const POWER := [23,17,36,0,31,24,0,18,28,19,32,54,28,43,18,24,31,38,0,0,0,25,0,0,0,0,41]
const POSTURE := ["Teeth","Heat","Light","Buds","Wind","Current","Pearls","Honey","Orbit"]
const NONE := -1

static func weapon(gear:int,variant:int) -> int:
	if gear<0 or gear>=CHOICES or variant<1 or variant>CHOICES:
		return NONE
	return gear*CHOICES+variant-1

static func title(gear:int,variant:int) -> String:
	var index := weapon(gear,variant)
	return WEAPONS[index] if index>=0 else ""

static func colour(index:int) -> Color:
	return Color.hex((COLOURS[index]<<8) | 255) if index>=0 and index<WEAPONS.size() else Color("ffde93")
