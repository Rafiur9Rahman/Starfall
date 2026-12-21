extends RefCounted
## Jobs use Copper and absolute game hours. These are NPC purses. A day's
## work, a fare or a meeting can never change a player's wallet.
const Day := preload("res://room_3d/world_time.gd")
const Money := preload("res://room_3d/money.gd")
const H := Day.HOUR_SECONDS
const D := Day.DAY_SECONDS
const STREET_PACE := 2.1
const RECENTRE_PACE := 1.24
# Room, food and a ticket cost 43 Copper. A 26-Copper mail run
# needs some walking days to pay for another ride.
const MAIL_PAY := 26
const COACH_PACE := 8.
const COACH_OUT := 9.5
const COACH_BACK := 17.75
const DRIVER_READY := 16.75
const DRIVER_RETRY := 8.5
const DRIVER := "paz"
const POST := "rue"
const FARE := 2*Money.SILVER
const BOARDING := .05*H
const VISIT_HOURS := .72
const CLOSE := 19.5
const REST_HOURS := 7.
const WAIT_OUT_RAIN := .50
const DINNER := 6
const RENT := 8
const RESERVE := DINNER+RENT
const PACKED_LUNCH := 3
const OPENS := 7.
const HANDOVER := .12*H
const RELIEF := .5*H
const SHORT_BREAK := .16*H
const LONG_BREAK := .33*H
const LONG_TRIP := 1000.
const WAIT_TOLERANCE := 5.*H
const FOREST_PASS := 1
const PIER_WALK := 5
const CAUSEWAY := 8
const NAVIGATOR := "nima"
const REPAIR_HOURS := [
	[FOREST_PASS,7.,11.5], # Forest Pass, first work party
	[3,7.,13.],  # Ice above the beacon
	[9,14.,19.], # Steps surfaced at low tide
	[6,5.,18.],  # Foundry Trail, full working day
	[CAUSEWAY,8.,18.] # Relight the causeway lamps, leaving the footway clear
]
const SHEPHERD := "kip"
const GUARD := "senn"
const WEAVER := "tess"
const SMITH := "bryn"
const BELL := "fenn"
const HOLLOW := 2
const AID_SECONDS := 35.
const RESCUE_SECONDS := 78.
const RECOVER_SECONDS := 5.5
const REST_SHIFT := 1.5
const BELL_DWELL := .83*H
const STAGEHAND := "lark"
const SAIL := "elsie"
const GRAIN := "ena"
const NURSERY := "orla"
const MEETING := [STAGEHAND,SAIL]
const STOCK := {
	"una":[GRAIN,"loaf",4],
	"fenn":[SMITH,"iron_pan",3],
	"corin":[WEAVER,"satchel",2]
}
const PAIRS := {"lark":"elsie","elsie":"lark"}
const OPEN_COUNTER := 7.
const CLOSE_COUNTER := 19.5
const PACKS := {GRAIN:STOCK.una[2],SMITH:STOCK.fenn[2],WEAVER:STOCK.corin[2]}
const COATS := {
	"ena":Color("cb6028"),"bryn":Color("275e96"),"orla":Color("307452"),
	"una":Color("c05646"),"fenn":Color("318073"),"keir":Color("903848"),
	"tess":Color("8a406e"),"ansel":Color("6650a0"),"miri":Color("df983c"),
	"corin":Color("1d6999"),"lark":Color("3b51ab"),"elsie":Color("a2452a"),
	"nima":Color("154369"),"kip":Color("4b6837"),"senn":Color("234777")
}
# 'home' is the X coordinate along a town's row. 'work' and 'call' are
# offsets in its public square. In Starfall and Suncrest the coordinates
# are absolute, so we can keep the original crooked lanes and doorsteps.
const JOBS := {
	"rue":{role="Courier",from="Starfall",to="Suncrest",friend="Bess",purpose="Letters for the mill",
		rise=6.75,leave=8.25,bed=21.28,pace=2.48,coach=COACH_BACK,purse=42,wage=MAIL_PAY,look=2},
	DRIVER:{role="Coach driver",from="Starfall",to="Suncrest",friend="Rue",purpose="North Bridge coach",
		rise=8.1,leave=COACH_OUT,bed=21.,pace=COACH_PACE,coach=COACH_BACK,purse=35,wage=25,look=0},
	# Grain, tools and the nursery circuit.
	"ena":{role="Grain carrier",from="Suncrest",to="Cinderstep",friend="Una",purpose="Wheat for the shift kitchen",
		rise=5.8,leave=7.1,bed=20.2,pace=2.34,coach=0.,purse=57,wage=39,look=3,
		home=Vector2(52,-980),work=Vector2(44.4,-967.9),call=Vector2(-6.7,-6.4)},
	"bryn":{role="Smith",from="Cinderstep",to="Mossbell",friend="Orla",purpose="Skillets and nursery shears",
		rise=5.5,leave=7.2,bed=20.,pace=2.37,coach=0.,purse=61,wage=53,look=4,
		home=-20.,work=Vector2(6.,-6.),call=Vector2(-6.7,-6.4)},
	"orla":{role="Nursery keeper",from="Mossbell",to="Starfall",friend="Pella",purpose="Saplings for the flower shop",
		rise=6.2,leave=8.4,bed=20.6,pace=2.45,coach=0.,purse=23,wage=41,look=1,
		home=10.,work=Vector2(-12.,-8.2),call=Vector2(78.,2.)},
	"una":{role="Shift cook",from="Cinderstep",to="Cinderstep",friend="Bryn",purpose="Count meal tins by the forge",
		rise=5.,leave=11.4,bed=20.75,pace=1.8,coach=0.,purse=29,wage=34,look=5,
		home=10.,work=Vector2(-11.,-8.2),call=Vector2(5.,-5.)},
	"fenn":{role="Bell keeper",from="Mossbell",to="Mossbell",friend="Orla",purpose="Check the hollow bell",
		rise=6.15,leave=8.,bed=21.1,pace=2.28,coach=0.,purse=18,wage=33,look=0,
		home=-10.,work=Vector2(-10.,-8.1),call=Vector2(6.,6.)},
	# The high pass and the descent to the coast.
	"keir":{role="Watch keeper",from="Cairnwatch",to="Cairnwatch",friend="Tess",purpose="Set the signal flags",
		rise=4.8,leave=10.5,bed=20.35,pace=1.86,coach=0.,purse=39,wage=32,look=0,
		home=-10.,work=Vector2(7.,-6.),call=Vector2(-10.,-8.)},
	"tess":{role="Weaver",from="Cairnwatch",to="Tideglass",friend="Corin",purpose="Wool for the quayside seats",
		rise=7.,leave=10.,bed=21.95,pace=2.28,coach=0.,purse=54,wage=56,look=5,
		home=20.,work=Vector2(-11.,-8.),call=Vector2(-6.7,-6.4)},
	"ansel":{role="Archivist",from="Crownmere",to="Suncrest",friend="Bess",purpose="Paper for the oven recipes",
		rise=6.4,leave=8.8,bed=21.2,pace=2.14,coach=0.,purse=48,wage=43,look=3,
		home=20.,work=Vector2(-10.,-8.),call=Vector2(44.,-970.6)},
	"miri":{role="Mason",from="Crownmere",to="Crownmere",friend="Ansel",purpose="Measure the old arch",
		rise=6.,leave=11.8,bed=19.9,pace=1.79,coach=0.,purse=66,wage=37,look=4,
		home=-20.,work=Vector2(7.,-6.),call=Vector2(-10.,-8.)},
	# Island Steps and Lantern Causeway. Lark and Elsie have a fitting
	# at the pier without requiring a player's invitation.
	"corin":{role="Auctioneer",from="Tideglass",to="Tideglass",friend="Lark",purpose="Loan crates to the stage",
		rise=4.9,leave=12.,bed=19.75,pace=1.93,coach=0.,purse=71,wage=34,look=3,
		home=10.,work=Vector2(-11.,-8.),call=Vector2(6.,5.)},
	"lark":{role="Stagehand",from="Tideglass",to="Driftlight",friend="Elsie",purpose="Fit the lantern awning",
		rise=7.1,leave=10.,bed=22.7,pace=2.38,coach=0.,purse=12,wage=36,look=2,visit=2.55,
		home=-20.,work=Vector2(6.,5.),call=Vector2(-8.35,7.85)},
	"elsie":{role="Sailmaker",from="Driftlight",to="Driftlight",friend="Lark",purpose="Bring sailcloth to the pier",
		rise=6.7,leave=14.7,bed=21.55,pace=1.81,coach=0.,purse=37,wage=32,look=5,visit=3.35,
		home=20.,work=Vector2(-11.,-8.),call=Vector2(-9.9,7.85)},
	NAVIGATOR:{role="Navigator",from="Driftlight",to="Starfall",friend="Lyra",purpose="Charts for the observatory",
		rise=7.65,leave=9.6,bed=22.6,pace=2.51,coach=0.,purse=44,wage=41,look=1,
		home=-20.,work=Vector2(6.,-6.),call=Vector2(5.,-47.)},
	# A real shift around the communal oven. Bess retains her public
	# counter and is never required to abandon anyone's flour hand-in.
	"kip":{role="Shepherd",from="Suncrest",to="Suncrest",friend="Bess",purpose="Bring wool down from the stile",
		rise=5.5,leave=12.,bed=20.5,pace=1.95,coach=0.,purse=22,wage=35,look=3,visit=1.55,
		home=Vector2(34.95,-966),work=Vector2(40.1,-966.25),call=Vector2(41.15,-970.4)},
	"senn":{role="Road watch",from="Suncrest",to="Suncrest",friend="Kip",purpose="Walk the oven watch",
		rise=6.5,leave=12.15,bed=21.5,pace=1.94,coach=0.,purse=50,wage=38,look=0,visit=1.25,
		home=Vector2(49.,-965),work=Vector2(43.5,-961.5),call=Vector2(40.25,-969.42)}
}

# Short daily works are posted to carriers. Walkers already on the stones
# finish their current leg. A traveller at the gate can wait or go round.
static func works(at:float) -> Array:
	var index := floori(at/D)%REPAIR_HOURS.size()
	var shift:Array = REPAIR_HOURS[index]
	var starts:float = day_start(at)+shift[1]*H
	var opens:float = day_start(at)+shift[2]*H
	return [shift[0] if at>=starts and at<opens else -1,opens]

static func day_start(at:float) -> float:
	return floorf(at/D)*D

static func next_hour(at:float, hour:float) -> float:
	var target := day_start(at)+hour*H
	return target if target>=at else target+D

static func rainy(day:Day, at:float) -> bool:
	return day.weather_at(at).y>=Day.RAIN_THRESHOLD

# A return service runs once a day. Keep enough cash for supper and rent.
# A wet descent closes the carriage road, never the walking path.
static func coach_choice(job:Dictionary, at:float, money:int, day:Day) -> String:
	if job.coach<=0:
		return "prefers_foot"
	if money<FARE+RESERVE:
		return "saving"
	var service:float = day_start(at)+job.coach*H
	if at+BOARDING>=service:
		return "missed"
	if rainy(day,service):
		return "rain"
	return "coach"

static func stamp(at:float) -> String:
	var minute := floori(fposmod(at,D)/60.)
	return "%02d:%02d" % [floori(minute/60.),minute%60]
