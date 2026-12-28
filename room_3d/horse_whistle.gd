extends RefCounted
## A bond is a permanent, personal key item. No physical horse or collision
## object is saved. Loading a game leaves the road clear until the next call.
const Money := preload("res://room_3d/money.gd")
const Horse := preload("res://room_3d/trail_horse.gd")
const PRICE := 8*Money.GOLD
const VISIT := "@stable"
const BOND := "buy_horse"
const STABLE := "Orchard Stables"
const REVIEW := "review_horse"
const CALL := "call_horse"
const RECALL := "recall_horse"
const REQUESTS := [BOND,CALL,RECALL]
const NOTES := [
	"Bramble knows the lanes round the mill. The chestnut coat gives him away even in the rain.",
	"Honey has four white socks and a nose for orchard apples. She likes to keep you in sight.",
	"Lark is easy to spot in twilight. Look for a grey coat and a blue saddle cloth.",
	"Ink has a steady step on the cobbles. On a moonless night, follow the violet blanket."]
const RATE := 22050
const LENGTH := .72
const LOW := 740.
const HIGH := 1108.73
static var calls := {}
var candidate := ""
var captured := false
var confirming := false

static func valid(value: Variant) -> bool:
	return value is String and (value.is_empty() or value in Horse.NAMES)

# The solo admission lives only in the slot. Neither a key returned to
# reception nor a chosen journal job changes this permanent, single bond.
static func included(story) -> bool:
	return not story.arrival.is_empty() and story.horse.is_empty()

func browse(game) -> bool:
	if game.story.horse or game.ride.mounted or game.hud.panel.visible:
		return false
	var i: int = game.ride.nearby(game)
	if i<0 or i>=Horse.NAMES.size() or game.town.stable.borrowers[i]!=null:
		return false
	candidate = Horse.NAMES[i]
	game.actor.velocity = Vector3.ZERO
	game.town.chatting = VISIT
	captured = Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.hints.hide()
	_preview(game,i)
	return true

func _preview(game, i: int) -> void:
	confirming = false
	var free := included(game.story)
	var enough: bool = free or game.story.coins>=PRICE
	var option := "Choose %s   ·   Free"%candidate if free else "Buy %s   ·   %s"%[candidate,Money.amount(PRICE)]
	var line: String = NOTES[i]
	line += "\nShow your Sleeping Stag whistle to choose one companion." if free else "\nOne horse per character. The whistle is yours for good."
	if not enough:
		line += "\n"+Money.after(game.story.coins,PRICE)+". Come back any time."
	game.hud.show_page("board",{line=line,options=[[REVIEW if free else BOND,option,enough]],cancel="Keep looking"})
	game.hud.nameplate.text = candidate
	game.hud.role.text = STABLE

func choose(game, action: String) -> void:
	var free := included(game.story)
	if candidate and free:
		if action==REVIEW and not confirming:
			confirming = true
			var decision := "Choose %s for good? Your stay covers the full price. You can’t swap horses later."%candidate
			game.hud.show_page("board",{line=decision,options=[[BOND,"Confirm "+candidate+"   ·   Free"]],cancel="Back"})
			game.hud.nameplate.text = candidate
			game.hud.role.text = STABLE
			return
		if confirming and not action:
			_preview(game,Horse.NAMES.find(candidate))
			return
	game.town.chatting = ""
	game.hud.panel.hide()
	game.hints.show()
	if captured and game.get_window().has_focus():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if action==BOND and candidate and confirming==free:
		game.inventory_action(BOND,candidate)
	candidate = ""
	confirming = false

static func request(body, story, action: String, horse: String) -> String:
	if body.outside and body.Cavern.at(body.actor.position)>=0:
		return "Use the lift before calling your horse."
	if not body.outside or body.occupied or body.passage.crossing or body.portal.opening:
		return "Step outside and clear the doorway first."
	if body.ride.mounted or body.ride.grace>0:
		return "Get both feet on the ground first."
	if action==BOND:
		var i: int = body.ride.nearby(body)
		if i<0 or i>=Horse.NAMES.size() or Horse.NAMES[i]!=horse or body.town.stable.borrowers[i]!=null:
			return "Visit this horse at Orchard Stables."
		if story.horse:
			return "Your whistle already belongs to "+story.horse+"."
		if included(story):
			story.horse = horse
			return "%s is yours   ·   Ride with E / A   ·   Whistle with H / D-pad Left"%horse
		if story.coins<PRICE:
			return "A horse costs "+Money.amount(PRICE)+"."
		story.horse = horse
		story.coins -= PRICE
		return "%s is yours   ·   −%s   ·   Whistle added to Item Box"%[horse,Money.amount(PRICE)]
	if not story.horse or story.horse!=horse:
		return "Meet the horses at Orchard Stables."
	if action==RECALL:
		return body.ride.give_back(body)
	if action==CALL:
		return body.ride.call_horse(body,Horse.NAMES.find(horse))
	return ""

# A breath, a short rising grace note and a longer answer. Keep a little
# headroom in the sample as well as in the effects mix. One copy per cue.
static func sound(returning: bool) -> AudioStreamWAV:
	if calls.has(returning):
		return calls[returning]
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	var data := PackedByteArray()
	var frames := roundi(RATE*LENGTH)
	data.resize(2*frames)
	var phase := 0.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1220
	for i in frames:
		var t := float(i)/RATE
		var lead := smoothstep(.14,.27,t)
		var note := lerpf(LOW,HIGH,1.-lead if returning else lead)
		var pitch := note*(.90+.10*smoothstep(0.,.08,t)+.005*sin(34.*t)-.047*smoothstep(.52,.68,t))
		var attack := smoothstep(.0,.055,t)*(1.-smoothstep(.15,.22,t))
		var answer := smoothstep(.19,.245,t)*(1.-smoothstep(.41,LENGTH,t))
		phase += TAU*pitch/RATE
		var level := .62*attack+.77*answer
		var value := sin(phase)+.052*sin(phase*2.)+rng.randf_range(-.014,.014)
		data.encode_s16(i*2,roundi(24576.*level*value))
	wave.data = data
	calls[returning] = wave
	return wave
