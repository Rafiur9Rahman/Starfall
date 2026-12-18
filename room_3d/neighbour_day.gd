extends RefCounted
const DistrictWalk := preload("res://room_3d/district_walk.gd")
## Market names follow Resident.ROUTE_ROLES. The mechanic has a separate
## name so she and Nell at the guild desk can both be on duty.
const MARKET := ["lio","pella","rue","hal","wren","edie"]
# Role, shift start and finish, preferred rest stop, work / break / rain lines.
const PLANS := {
	"lio":["Lamplighter",16,23,0,"I light the short street first. The long one looks better at dusk.","I’m counting the lamps I can see from here.","Dry wick in my left pocket. Matches in my right."],
	"pella":["Florist",7,18,1,"Can you tell which way the flowers are facing? That’s where the sun was.","One spare stem for the walk home.","The roses are happy. My socks are less convinced."],
	"rue":["Courier",7,19,0,"One last envelope for Ink & Quill.","I thought the late table was a vacancy. Turns out I qualify for a seat.","I’ve wrapped the letters in my scarf."],
	"hal":["Fisherman",4,16,1,"There’s a trout under Market Bridge that owes me a hook.","Edie says I can tell the fishing story once. Choose wisely.","Good weather for fish. Ask me again about fishermen."],
	"wren":["Mechanic",8,18,0,"The squeak’s in the left hinge. Or my right boot.","I’m taking the long way home to hear if it still squeaks.","Water in the gears. I’ll oil them under the eaves."],
	"edie":["Seamstress",7,18,1,"That hem will last a season. Two if you stop climbing fences.","Hal’s got a story about a hook. Don’t encourage him.","Bring me that wet sleeve before the dye runs."],
	"juno":["Tide & Tea",6,21,0,"Tea for the terrace. Mind the pot.","Bram saves the bruised apples for our supper.","I’ve brought the cups in. Hot tea at the counter."],
	"kit":["Painter",8,19,1,"Hold still. It’s your shadow I want.","Off to see the exhibition. I left a frame empty.","I can paint the rain or save the paper. Today I’m saving the paper."],
	"bram":["Orchard grower",5,18,4,"The ones with crooked stems are sweeter. Test one.","Juno’s waiting for pears. I’ve got apples. Wish me luck.","The path down to the orchard lift is all mud."],
	"zella":["Drummer",14,22,2,"Tap twice if you know the next bit.","Some days it’s nice to hear the square without me in it.","Keeping the drum skin dry until the clouds pass."],
	"otis":["Animal carer",6,19,0,"Walk slowly. They’ll come to you.","I like this corner when the lane goes quiet.","I’ve left dry straw under the little roof."],
	"lyra":["Astronomer",17,5,0,"You can line the roof of the guild up with the first star.","I’m off watch. If a comet asks, tell it to wait.","Cloud cover again. A good night to mend a map."]
}
const REST_SECONDS := 24.0
const RAIN_SECONDS := 16.0
const MEAL_SECONDS := 11.0
const MEAL_START := 12.0
const MEAL_END := 13.5
const CONTACT_RANGE := 1.7
const FLOWER_STOP := 0
const FOUNTAIN_CHAT_SECONDS := 22.0

static func working(plan: Array, hour: float) -> bool:
	if plan[1]>plan[2]:
		return hour>=plan[1] or hour<plan[2]
	return hour>=plan[1] and hour<plan[2]

static func resting(plan: Array, hour: float) -> bool:
	return not working(plan,hour) or (hour>=MEAL_START and hour<MEAL_END)

static func greeting(who: String, hour: float, wet: bool) -> Dictionary:
	var p: Array = PLANS[who]
	return {line=p[6] if wet else p[5] if resting(p,hour) else p[4],options=[]}

static func advance(who: String, walker, delta: float, player, hour: float, wet: bool, talking: bool) -> void:
	var p: Array = PLANS[who]
	if walker is DistrictWalk:
		walker.on_duty = not (talking or resting(p,hour) or wet)
		if talking:
			walker.actor.performing = false
	if talking:
		walker.npc.velocity = Vector3.ZERO
		var to: Vector3 = player.position-walker.npc.position
		walker.model.rotation.y = lerp_angle(walker.model.rotation.y,atan2(to.x,to.z),1.0-exp(-8*delta))
		walker.model.pose(delta,0,true)
		return
	var old: int = walker.index
	walker.step(delta,player)
	# Extend only a real stop on arrival. Never pause halfway round a corner.
	if old!=walker.index and old==p[3]:
		if wet:
			walker.pause = RAIN_SECONDS
		elif not working(p,hour):
			walker.pause = REST_SECONDS
		elif resting(p,hour):
			walker.pause = MEAL_SECONDS
	if who=="pella" and old!=walker.index and old==FLOWER_STOP and not wet and hour>=MEAL_START and hour<MEAL_END:
		walker.pause = FOUNTAIN_CHAT_SECONDS
