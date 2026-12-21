extends RefCounted
## Jobs use Copper and absolute game hours. These are NPC purses. A day's
## work, a fare or a meeting can never change a player's wallet.
const Day := preload("res://room_3d/world_time.gd")
const Money := preload("res://room_3d/money.gd")
const H := Day.HOUR_SECONDS
const D := Day.DAY_SECONDS
const STREET_PACE := 2.1
const COACH_PACE := 8.
const COACH_OUT := 9.5
const COACH_BACK := 17.75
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
const LOCAL_SHIFT := 4.5*H
const WAIT_TOLERANCE := 5.*H
const REPAIR_HOURS := [
	[1,7.,11.5], # Forest Pass, first work party
	[3,7.,13.],  # Ice above the beacon
	[9,14.,19.], # Steps surfaced at low tide
	[6,5.,18.]   # Foundry Trail, full working day
]
const JOBS := {
	"rue":{role="Courier",from="Starfall",to="Suncrest",friend="Bess",purpose="Letters for the mill",
		rise=6.75,leave=8.25,bed=21.28,pace=2.48,coach=COACH_BACK,purse=42,wage=44,look=2},
	DRIVER:{role="Coach driver",from="Starfall",to="Suncrest",friend="Rue",purpose="North Bridge coach",
		rise=COACH_OUT,leave=COACH_OUT,bed=21.,pace=COACH_PACE,coach=COACH_BACK,purse=35,wage=17,look=0}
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
	if at+BOARDING>service:
		return "missed"
	if rainy(day,service):
		return "rain"
	return "coach"

static func stamp(at:float) -> String:
	var minute := floori(fposmod(at,D)/60.)
	return "%02d:%02d" % [floori(minute/60.),minute%60]
