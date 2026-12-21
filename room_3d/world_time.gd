extends RefCounted
## A world advances only while open. One clock and a repeatable forecast
## let a late arrival reconstruct a shower even halfway through its fade.
const DAY_SECONDS := 86400.0
const HOUR_SECONDS := 3600.0
const REAL_MINUTES_PER_DAY := 24.0
const SPEED := DAY_SECONDS / (REAL_MINUTES_PER_DAY * 60.0)
const FIRST_HOUR := 7.0
const SKY_INTERVAL := 0.10
const SYNC_INTERVAL := 2.0
const SNAP_ERROR := SPEED * 0.5
const MAX_SLEW := SPEED * 0.10
const MAX_DAY := 2147483647
const MAX_SEED := 2147483646
const FORECAST_HOURS := 2
const PERIODS_PER_DAY := 24 / FORECAST_HOURS
const TRANSITION_HOURS := 0.65
const FAIR := Vector2(0.16,0.0)
const OVERCAST := Vector2(0.78,0.0)
const SHOWERS := Vector2(1.0,0.85)
const RAIN_THRESHOLD := 0.08
const CLOUD_THRESHOLD := 0.53
const FIRST_DAY := {6: FAIR, 8: FAIR, 14: FAIR, 16: FAIR, 18: Vector2(0.38,0.0), 20: SHOWERS, 22: OVERCAST}
const FORECAST := [FAIR,FAIR,FAIR,OVERCAST,OVERCAST,SHOWERS]

var day := 1
var seconds := FIRST_HOUR * HOUR_SECONDS
var weather_seed := randi_range(1,MAX_SEED)
var _correction := 0.0

static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(value)

static func valid(data: Variant) -> bool:
	return data is Dictionary and _number(data.get("day")) and _number(data.get("seed")) and (
		_number(data.get("seconds")) and data.day >= 1 and data.day <= MAX_DAY and
		data.day == floor(data.day) and data.seed >= 1 and data.seed <= MAX_SEED and
		data.seed == floor(data.seed) and data.seconds >= 0 and data.seconds < DAY_SECONDS)

func snapshot() -> Dictionary:
	return {day=day,seconds=seconds,seed=weather_seed}

func restore(data: Dictionary, correct_drift := false) -> bool:
	if not valid(data):
		return false
	var error: float = (int(data.day)-day)*DAY_SECONDS + data.seconds-seconds
	if correct_drift and weather_seed == int(data.seed) and absf(error) < SNAP_ERROR:
		# A small timing difference should never make the HUD tick backwards.
		_correction = error
	else:
		seconds = float(data.seconds)
		day = int(data.day)
		weather_seed = int(data.seed)
		_correction = 0.0
	return true

func advance(delta: float) -> void:
	var adjustment := clampf(_correction,-MAX_SLEW*delta,MAX_SLEW*delta)
	_correction -= adjustment
	seconds += delta*SPEED + adjustment
	if seconds >= DAY_SECONDS:
		day += floori(seconds/DAY_SECONDS)
		if day > MAX_DAY:
			day = 1
		seconds = fmod(seconds,DAY_SECONDS)

# One continuous timeline for timers, including a route crossing midnight.
# Pausing the world or loading a save never consults the machine's clock.
func elapsed_seconds() -> float:
	return (day-1)*DAY_SECONDS+seconds

func hour() -> float:
	return seconds/HOUR_SECONDS

func _forecast(period: int) -> Vector2:
	if period >= 0 and period < PERIODS_PER_DAY and FIRST_DAY.has(period*FORECAST_HOURS):
		return FIRST_DAY[period*FORECAST_HOURS]
	# No shared RNG state. Visiting a building or streaming a tree can't
	# alter the weather. This uses only the world's seed and absolute time.
	return FORECAST[hash(Vector2i(weather_seed,period % MAX_DAY)) % FORECAST.size()]

func weather() -> Vector2:
	return weather_at(elapsed_seconds())

# A timeline may catch up after an absence. Check the sky at the decision,
# even if a player later opens the world during a different forecast.
func weather_at(at: float) -> Vector2:
	var hours := at/HOUR_SECONDS
	var period := floori(hours/FORECAST_HOURS)
	var progress := smoothstep(0.0,TRANSITION_HOURS,hours-period*FORECAST_HOURS)
	return _forecast(period-1).lerp(_forecast(period),progress)

static func description(sky: Vector2) -> String:
	if sky.y >= RAIN_THRESHOLD:
		return "Rain"
	return "Cloudy" if sky.x >= CLOUD_THRESHOLD else "Clear"
