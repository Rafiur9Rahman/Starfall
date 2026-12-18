extends RefCounted
## Personal memories. The whole table is visible to friends. What someone
## heard at rehearsal, and the answer they gave at supper, stay private.
const Goods := preload("res://room_3d/goods.gd")
const Neighbours := preload("res://room_3d/neighbour_day.gd")
const TABLE := "third_chair"
const DRUM := "zella"
const PAGES := [TABLE,DRUM]
const CHAT := ["duck","beat"]
const STORIES := ["boot","route","quiet"]
const WALK := 16
const FIELDS := ["rehearsal","supper","sequel","biscuit","stroll","metres"]
const STROLLS := ["","later","walking","complete"]
var rehearsal := ""
var supper := ""
var sequel := ""
var biscuit := false
var stroll := ""
var metres := 0
var table_open := false
var clock := 0.0
var rain := false
var _last := Vector3.INF
var _paces := 0.0

func snapshot() -> Dictionary:
	return {rehearsal=rehearsal,supper=supper,sequel=sequel,biscuit=biscuit,stroll=stroll,metres=metres}

static func valid(d) -> bool:
	if not d is Dictionary or d.size()!=FIELDS.size() or not d.has_all(FIELDS):
		return false
	if not d.rehearsal is String or not d.supper is String or not d.sequel is String or not d.stroll is String:
		return false
	if not d.biscuit is bool or not Goods.valid_count(d.metres,WALK) or not d.stroll in STROLLS:
		return false
	if (d.rehearsal and d.rehearsal not in CHAT) or (d.supper and d.supper not in STORIES):
		return false
	if d.biscuit and d.supper!="boot":
		return false
	if d.sequel and (d.supper!="route" or d.sequel not in ["sky","water"]):
		return false
	if d.stroll and not (d.supper and (d.supper!="route" or d.sequel)):
		return false
	if d.metres>0 and d.stroll not in ["walking","complete"]:
		return false
	return (d.metres==WALK)==(d.stroll=="complete")

func restore(data: Dictionary) -> void:
	rehearsal = data.rehearsal
	supper = data.supper
	sequel = data.sequel
	biscuit = data.biscuit
	stroll = data.stroll
	metres = int(data.metres)

func context(room, body) -> void:
	table_open = room.town.supper.invited(body)
	clock = room.town.schedule.hour
	rain = room.town.raining

func _line(text: String, options := []) -> Dictionary:
	return {line=text,options=options}

func speaker() -> String:
	if supper=="route" and not sequel:
		return "lyra"
	if supper=="quiet" or sequel=="sky":
		return "lyra"
	return DRUM

func _walk() -> Dictionary:
	if stroll=="complete":
		return _line("I was keeping time with your steps on our walk. You speed up whenever somebody smiles. I’ve got a whole new verse out of that.")
	if stroll=="walking":
		return _line("No hurry. Just stay near me for a few more steps. I’m trying to hear the rhythm of your boots.   %d / %d m"%[metres,WALK])
	var first := "Thank you for giving us that moment." if supper=="quiet" else "I wanted to ask you something at supper."
	if stroll=="later":
		first = "Good to see you again. I kept the long way round free, just in case."
	return _line(first+" Walk a little way with me?",[["walk","Let’s walk"],["later","Another day"]])

func page(story, who: String) -> Dictionary:
	if who==DRUM:
		if supper=="boot" and not biscuit:
			return _line("I told Juno you found my boot. She baked you one. I checked the laces. They’re orange peel.",[
				["boot_biscuit","Take the honey biscuit",story.bag.get("biscuit",0)<Goods.STACK_LIMIT]])
		if supper and (supper!="route" or sequel):
			return _walk()
		if not rehearsal and clock>=14 and clock<20:
			return _line("I’m trying to write a song about the harbour. I’ve got the bells and the waves. What am I missing?",[
				["duck","Do a duck impression"],["beat","Tap the rhythm of the oars"]])
		if rehearsal:
			return _line("Save that sound for Juno. We meet in Tide & Tea at nine tonight, after the last pot.")
		return Neighbours.greeting(who,clock,rain)
	if not table_open:
		return _line("A note by the saucers says ‘After the last pot, nine until half past eleven.’")
	if supper=="":
		var hello := "Juno always keeps this chair for whoever’s still up."
		if rehearsal=="duck":
			hello = "Quaaack! I practised your duck all the way here. Lyra nearly dropped her telescope."
		elif rehearsal=="beat":
			hello = "Tap, tap, hush. I kept your oar beat. Listen, the spoons are doing it too."
		return _line(hello,[["boot","Pass her the boot under the table"],["route","How did you get here?"],["quiet","Give them a moment"]])
	if supper=="route" and not sequel:
		return _line("I follow the stars above the north road. Zella follows the lights on the river. Neither of us admits to getting lost.",[
			["sky","I’d follow the stars"],["water","I’d take the river"]])
	if supper=="boot":
		return _line("Two left boots. One is mine. The other’s a very good reason to go back to Festival Green tomorrow. Meet me there?")
	if supper=="quiet":
		return _line("Thank you. There was something I needed to tell her myself. She’ll be back on Festival Green when the sun’s up.")
	if sequel=="sky":
		return _line("Look through the glass at the observatory on a clear night. You can see both routes from up there.")
	return _line("A river can’t lose its way, can it? Mind you, I did once follow it in entirely the wrong direction.")

func act(story, choice: String) -> String:
	match choice:
		"duck","beat":
			rehearsal = choice
			return "Zella saves you a chair   ·   Tide & Tea at 9 pm"
		"boot":
			supper = choice
			return "Zella tries the boot on. Find her at Festival Green tomorrow."
		"quiet":
			supper = choice
			return "Lyra gives you a grateful nod."
		"route":
			supper = choice
			return "Lyra unfolds a map. Ask about the two routes."
		"sky","water":
			sequel = choice
			return "Two ways home   ·   "+("The high road" if choice=="sky" else "The riverside")
		"boot_biscuit":
			biscuit = true
			story.bag["biscuit"] = story.bag.get("biscuit",0)+1
			return "A boot-shaped honey biscuit   +1"
		"walk":
			stroll = "walking"
			_last = Vector3.INF
			return "Stay near Zella as she walks   ·   %d m"%WALK
		"later":
			stroll = "later"
			return "Zella offers to walk with you another day."
	return ""

# Count time walking together in metres. Meeting across an interior cut or
# darting through her radius cannot finish an entire walk in a single tick.
func follow(player, drummer, present: bool, dt: float) -> bool:
	if stroll!="walking" or not present or not player.outside or player.occupied or player.actor.position.distance_to(drummer.position)>4.8:
		_last = Vector3.INF
		return false
	var at: Vector3 = player.actor.position
	if _last.is_finite() and drummer.velocity.length()>.23:
		var step := at.distance_to(_last)
		if step<dt*10.0:
			_paces += minf(step,drummer.velocity.length()*dt*1.22)
	_last = at
	if _paces<1.0:
		return false
	metres += 1
	_paces -= 1.0
	if metres>=WALK:
		metres = WALK
		stroll = "complete"
		return true
	return false
