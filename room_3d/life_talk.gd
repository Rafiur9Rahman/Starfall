extends RefCounted
## Host-authored pages. A greeting is free. A kept arrangement, real time
## together and taking someone into confidence belong to that friend alone.
const Diary := preload("res://room_3d/life_diary.gd")
const Plan := Diary.Plan
const Memory := preload("res://room_3d/life_memory.gd")
const Public := preload("res://room_3d/life_public.gd")
const Old := preload("res://room_3d/neighbour_chat.gd")
const NAME := "life_name"
const PROMISE := "life_promise"
const KEEP := "life_keep"
const CONFIDE := "life_trust"
const SHARE := "life_share"
const CHAT := "life_chat"
const MIDDLE := "life_middle"
const COMPANY := "life_company"
const WALK_METRES := 36.
const LOCAL_MEETING := {
	"una":"by the forge", "keir":"by the flags", "miri":"at the arch",
	"corin":"by the stage", "elsie":"at Star Pier", "kip":"at the oven",
	"senn":"at the oven", "fenn":"back at the stall"
}
# Day at work, purpose, private confidence. A relationship never depends
# on another visitor's choices, and working friends can still say no.
const VOICES := {
	"paz":["First call at North Bridge. We set out at half nine if I can get the mail tied down.",
		"Rue has first call on the seat. I turn home at 17:45 unless the descent’s wet.",
		"I talk to the horse on the climbs. I think she knows the names of half the town."],
	"ena":["Una counts helmets. I count sacks. One day the two tallies might agree.",
		"Grain for the Cinderstep kitchen. The miller let me measure it myself.",
		"I still count on my fingers. Bess holds up a hand when I run out."],
	"bryn":["Three pans, two shears, one hinge that closes if you ask nicely.",
		"I promised Orla a sharp pair of shears. The iron pans are for the stall.",
		"My apprentices think I keep all their crooked hinges. Most of them are mine."],
	"orla":["The saplings are sleeping. Even trees like a lie-in.",
		"Pella wants a tree that flowers before the market opens. I’ve brought her three.",
		"I kept the first cutting. The label still has my mother’s handwriting."],
	"una":["If you hear the meal bell twice, it’s only me looking for a spoon.",
		"I count the tins at the forge. One more than the helmets. Someone’s always hungry.",
		"I leave a little soup out for the night crew. They leave me notes in the tins."],
	"fenn":["Hear the fourth bell? No? Three it is, then.",
		"I’m off to check the bell by Fern Hollow. I keep clear of the nest.",
		"Orla heard it too. The fourth one. Neither of us wants to say it first."],
	"keir":["Three flags. I touch each knot before I light the beacon.",
		"I’ve left the red flags for Tess to mend. Mind the pins.",
		"Everyone thinks I like the view. I go up there to practise singing."],
	"tess":["Feel that edge. Two knots for east, three for home. You can read it in the dark.",
		"Over the High Pass to Crownmere, then down to Tideglass. Corin wants wool seats for the show.",
		"Keir thinks the little knots are for fog. They’re for him. His eyes tire easily."],
	"ansel":["There used to be a stair where we’re standing. My map still insists on it.",
		"Clean paper for Bess. Her old recipe book is half flour by weight.",
		"I drew that missing stair for Miri. She wanted to remember how it looked."],
	"miri":["See the wet line below the arch? That’s where I’ll put the next stone.",
		"Ansel’s taken fresh paper to the mill. I’ve got his maps till he’s back.",
		"I signed the very first stone. Mind keeping that between us?"],
	"corin":["Hand up to bid, both hands up if the pier’s moving.",
		"The crates are seats tonight. Tess is bringing wool so the audience stays for the second act.",
		"My first auction was three herrings and a very patient gull."],
	"lark":["Elsie and I are trying the new awning at Driftlight this afternoon. Just us, if we’re lucky.",
		"Island Steps to Elsie’s pier. I know every line of the show except my own.",
		"I practise after everyone goes home. The tide always claps."],
	"elsie":["Lark’s coming over this afternoon. I’ve cut the lantern cloth a little long.",
		"I’ll wait by the pier till dusk. It takes two of us to stretch that sail.",
		"Lark sings beautifully when he thinks nobody’s listening."],
	"nima":["Pick a star. Any one you can find again.",
		"Charts for the observatory. Lyra and I disagree about the tail of the Swan.",
		"I name the bright ones after people I miss. Only on my own chart."],
	"kip":["It’s the quiet ones you have to count twice. They like hiding behind the gate.",
		"Bess gets the first fleece. I get a warm heel and five minutes off my feet.",
		"The smallest ewe comes when I whistle. Don’t let on. The others want a song."],
	"senn":["The watch starts here. If anything happens at the oven, come and tell me what you saw.",
		"I meet Kip on this round. He brings the bread. I bring the tea.",
		"He still thinks I like very strong tea. I haven’t the heart to tell him."]
}
const ARRIVED := {
	"una":"Ena’s wheat, hot from the oven. The night shift voted for raisins. Twice.",
	"fenn":"Bryn’s pans are here. I tried one for a bell. Orla heard it all the way home.",
	"corin":"Tess made bags with the wool left over from our seats. Feel that lining."
}
const BEFORE := [Diary.COMMUTE,Diary.WORK,Diary.DEPART,Diary.OUT,Diary.WALK_IN]
const AFTER := [Diary.TO_STOP,Diary.RETURN,Diary.BOARD,Diary.UNLOAD,Diary.FINISH,Diary.BED]

static func _rue(d:Diary,r:Dictionary,wet:bool) -> String:
	if d.choice=="shower" and d.stage==Diary.WORK:
		return "Half an hour for this to blow over. Even wrapped in my scarf, a page can drink a lot of rain."
	if d.stage in [Diary.CHECK_IN,Diary.CHECK_OUT]:
		return "Bess left me a key to the spare room. I’ll bring the letters after breakfast."
	if d.stage==Diary.VISIT:
		if d.choice=="late":
			return "Too late. I’ll keep the letters dry and try the oven again."
		if r.promise==d.round_id:
			return "You came! Bess read the whole letter aloud. Even the bit at the end that said ‘turn over’."
		if r.outing==d.round_id:
			return "There’s a crumb on your sleeve. Don’t worry, you can keep that one."
		if r.slice==Memory.SOFT:
			return "Soft middle, still warm. I asked Bess to leave yours under the cloth."
		if r.slice==Memory.CRUST:
			return "There’s a corner with your name on it. I had to rescue it from Edie."
		if r.parted==d.round_id:
			return "You made good time from the square. Here, take the warm end. I promised Edie I’d save her the crust."
		return "That was a recipe from Edie. Bess is already changing the quantities. Shall we try a piece?"
	if d.stage==Diary.BOARD:
		return "Paz leaves at 17:45. Two Silver to save my feet, and I’ll be home before the lamps go out."
	if d.stage in AFTER:
		match d.choice:
			"saving": return "I could pay for the coach or supper. I’ve got good boots."
			"rain": return "Paz won’t risk those wheels on wet stone. We’re walking home."
			"missed": return "There goes my seat. At least the bread will still be good in the morning."
		if d.stage==Diary.FINISH:
			return "The oven sent a loaf back for Edie. My bag smells better than it did this morning."
		return "Aunt Edie asked for one slice. Bess sent a whole loaf. I’m carrying it very carefully."
	if d.stage==Diary.OUT:
		if wet:
			return "I’ve wrapped the letters in my scarf. If it clears, I’ll dry it by Bess’s oven."
		return "Bess is trying Edie’s bread recipe. If you get there first, ask her to leave the oven on."
	if d.stage==Diary.WORK:
		match Memory.closeness(r):
			Memory.Friends.Stage.CLOSE_FRIENDS:
				return "I posted one of my stories. Sit with me when I open the reply? I’d like you to be here."
			Memory.Friends.Stage.TRUSTED:
				return "I’m writing the last page on the way up. Can I read it to you at the oven?"
			Memory.Friends.Stage.FRIENDS:
				return "Save me a little road past the bridge. I know a tune you can walk to."
			Memory.Friends.Stage.REGULAR:
				if r.confidence:
					return "I put my own address on the corner, just like we said. It’s a small place to start."
				return "I’ve saved a place for you again. Edie asked if we should start cutting a third slice."
	if r.kept:
		return "Same walk to the oven today? I’ve folded your bit of the recipe into the back pocket."
	return "Edie’s written to Bess. I leave Ink & Quill at 08:15. North Bridge, then straight up to the Suncrest oven."

static func line(d:Diary,r:Dictionary,wet:bool,now:float) -> String:
	if d.who==Plan.DRIVER:
		if d.choice=="rain":
			return "That’s it for today. One night in the village, then we’ll try the hill again tomorrow."
		if d.stage==Diary.VISIT:
			return "I promised Rue the seat. We leave the stile at 17:45 if the stones are dry."
		if d.stage==Diary.BED:
			return "The team’s bedded down. One last walk up the lane for me."
		return VOICES[d.who][0]
	if d.who==Plan.BELL:
		if d.stage==Diary.MENDING:
			return "That’s it. Slowly. I’ll keep the bell tied up till I get my breath back."
		if r.promise==d.round_id and d.stage==Diary.FINISH:
			return "You remembered. Sit by the stall with me. I’ll tell you about the hollow."
		if d.choice=="danger":
			return "The Bellhorns are roused. I’m turning back. I’ll come another day."
		if d.stage==Diary.RING:
			return "Hear that? I’ll tune this one from here. The nest belongs to the herd."
		if d.choice=="safe":
			return "A quiet day at the counter for me. I’ve walked quite enough."
		if d.choice=="aid":
			return "I remember that hand you gave me by the bell. Thank you." if r.rescue==d.round_id else "I was lucky someone heard the bell."
	if d.choice=="cover":
		return "I’ve put my saplings away. I’ll keep the landing bell ringing for Fenn."
	if d.stage==Diary.WAIT:
		return "Road crew ahead. They’ll let us through at %s. I’d spend longer walking round."%Plan.stamp(d.due)
	if d.who==Plan.NAVIGATOR and not d.returning:
		if d.stage==Diary.OUT and d.route==Diary.Paths.link(Plan.PIER_WALK):
			return "I can see the observatory from Pier Walk. By the time I get there they’ll have locked up."
		if d.stage==Diary.BREAK and d.city=="Tideglass":
			return "A bowl of chowder here, then Pier Walk. Lyra can wait till morning for her stars."
		if d.choice=="detour" or (d.stage in [Diary.WORK,Diary.DEPART] and Plan.works(now)[0]==Plan.CAUSEWAY):
			return "They’re mending the lamps on the causeway. I’ll take the Steps to Tideglass with the charts."
		if d.stage==Diary.CHECK_OUT:
			return "First light. Time for the observatory. I kept the charts flat under the mattress."
	if d.choice=="detour" and d.stage in [Diary.RETURN,Diary.OUT]:
		return "The work gang’s taken up the stones. I’m going round by %s."%Diary.Paths.destination(d.route)
	if d.stage in [Diary.OUT,Diary.RETURN] and r.walk==d.round_id:
		return "Good to have you beside me. The next hill looks a little smaller."
	if d.stage==Diary.BREAK or (d.clock and d.clock.stopped(now)):
		return "Half a loaf, a stretch and a drink. My feet know every stone on this road."
	if d.who==Plan.POST:
		return _rue(d,r,wet)
	if d.stage in [Diary.CHECK_IN,Diary.CHECK_OUT]:
		return "I missed the counter at %s. A bed, a little sleep, and I’ll try again."%d.job.to
	if d.stage==Diary.VISIT:
		if d.who in Plan.MEETING:
			if d.met_at>=d.shift and d.met_at>0.:
				return "There! We pulled the awning up together. Watch how the two colours meet in the middle."
			return "I’ll wait here for %s. I can’t stretch this sail alone."%d.job.friend
		if r.promise==d.round_id:
			return "You kept our appointment! I was just getting us something hot."
		return "There’s a bit of time before I head home. Pull up a seat."
	if d.stage in AFTER:
		if d.helping and d.who in Plan.MEETING:
			return "We got the lanterns up before dark. You should see the pier now."
		if d.stage==Diary.FINISH:
			return VOICES[d.who][0]
		return "Home to %s. I’ve saved the last of the bread for the walk."%d.job.from
	if d.stage==Diary.WORK:
		if d.choice=="shower":
			return "Give it half an hour. I’d like to arrive with something dry."
		return VOICES[d.who][0]
	return VOICES[d.who][1]

static func can_walk(d:Diary,r:Dictionary,now:float) -> bool:
	return d.stage in [Diary.OUT,Diary.RETURN] and not d.riding() and d.who!=Plan.DRIVER and (
			r.walk!=d.round_id and d.clock and d.clock.length-d.clock.metres(now)>WALK_METRES+1.)

static func _meeting(d:Diary) -> bool:
	if d.who==Plan.BELL:
		return d.stage==Diary.FINISH
	return d.stage==Diary.VISIT and d.choice!="late"

static func _invite(d:Diary,world) -> bool:
	if d.stage not in BEFORE or d.choice in ["cover","safe"]:
		return false
	return d.who!=Plan.NURSERY or not world.table.needs_cover()

static func page(d:Diary,story,body,world) -> Dictionary:
	var r := story.memories.get_contact(d.who) as Dictionary
	var greeting := line(d,r,world.town.raining,world.table.now)
	if d.who==Plan.POST and d.stage in [Diary.DEPART,Diary.OUT] and story.order.tin.stage==story.Order.Tin.Stage.POST:
		greeting = ("Hear that tapping? That’s rain on Bess’s tin. It keeps my letters dry."
			if world.town.raining else "Know how I found Bess’s blue tin? I asked Toma where he kept his stamps.")
	if r.named:
		greeting = body.look.name+"! "+greeting
	elif r.days:
		greeting = "Good to see you again. "+greeting
	var options := []
	if Public.at_counter(d,world.table.now):
		var sale := Public.offer(d,story,world.table)
		if sale:
			options.append(sale)
			if d.who in ARRIVED and d.choice not in ["aid","safe"] and r.promise!=d.round_id:
				greeting = ARRIVED[d.who]
		else:
			var source:String = Plan.STOCK[Public.stall(d)][0]
			var empty:String = Public.SOLD_OUT[Public.stall(d)]
			greeting = "I’m out of %s. %s brings the next lot from %s."%[
				empty,source.capitalize(),Plan.JOBS[source].from]
			var works := Plan.works(world.table.now)
			if source==Plan.SMITH and works[0]==Plan.FOREST_PASS:
				greeting = "No pans yet. Forest Pass opens to freight at %s. Bryn’s coming over from the forge."%Plan.stamp(works[1])
			if d.who==Plan.BELL and d.stage==Diary.FINISH and r.promise==d.round_id:
				greeting = "You remembered. No pans yet, but I’ve got time to sit with you."
	if not r.named:
		options.append([NAME,"Introduce myself"])
	if _invite(d,world) and not r.promise and not r.kept:
		var place:String = LOCAL_MEETING.get(d.who,"in "+d.job.to)
		if r.has("missed"):
			greeting = "We missed each other last time. I’m glad you stopped by."
			options.append([PROMISE,"Let’s try again "+place])
		else:
			options.append([PROMISE,"I’ll meet you "+place])
	if _meeting(d) and r.outing!=d.round_id:
		if r.promise>0 and r.promise<=d.round_id:
			if r.promise<d.round_id:
				greeting = "I saved you a place. There’s time now, if you fancy a bite."
			options.append([KEEP,"I said I’d come."])
		elif d.who==Plan.POST:
			options.append([SHARE,"Share the crust"])
			options.append([MIDDLE,"I like the soft middle."])
		else:
			options.append([SHARE,"Stay for a bite"])
	if can_walk(d,r,world.table.now) and not world.company.joined(story,d):
		options.append([COMPANY,"Walk together for a while"])
	if r.kept and r.days>=Memory.Friends.FAMILIAR and not r.confidence:
		options.append([CONFIDE,"We can talk here."])
	if d.who!=Plan.POST and options.size()<2 and d.stage!=Diary.VISIT:
		options.append([CHAT,"Who are you meeting?"])
	if d.who==Plan.POST and options.size()<2:
		options.append([Old.LIFE,Old.LINES.rue.question])
	if d.who=="corin" and Public.at_counter(d,world.table.now):
		greeting += " For chowder, try the yellow awning next door. The Guild’s across the square."
	return {who=d.who,title=d.who.capitalize(),role=d.job.role,line=greeting,options=options,
			cancel="Safe travels"}

static func answer(d:Diary,action:String,story,body,world) -> String:
	# Fetch the options again from the live stage and this player's own
	# record. A delayed packet can never claim last week's arrangement.
	var eligible := false
	for option in page(d,story,body,world).options:
		if action==option[0]:
			eligible = true
	if not eligible:
		return ""
	var memory:Memory = story.memories
	var day:int = world.room.world_time.day
	if action==CHAT:
		return VOICES[d.who][1]
	if action==Old.LIFE:
		return Old.LINES.rue.life
	if action==COMPANY:
		return world.company.begin(world,d,body,story)
	var r := memory.get_contact(d.who)
	# Extending an unkept promise isn't another day spent together.
	if action!=CONFIDE and (action!=PROMISE or r.days==0):
		r = memory.mark(d.who,day)
	if d.stage in BEFORE:
		r.parted = d.round_id
	match action:
		NAME:
			r.named = true
			if not memory.incident.is_empty() and memory.incident.seen.has(d.who):
				memory.incident.seen[d.who] = Memory.NAME
			return "I’ll remember that, %s. I’m %s."%[body.look.name,d.who.capitalize()]
		PROMISE:
			r.erase("missed")
			r.promise = d.round_id
			if d.who==Plan.BELL:
				return "Come back after my bell round. If the herd’s restless, I’ll be back early."
			if LOCAL_MEETING.has(d.who):
				return "Look for me %s. I’ll save you a place."%LOCAL_MEETING[d.who]
			return "I’ll save you a place in %s."%d.job.to
		KEEP:
			r.promise = 0
			r.kept = true
			r.outing = d.round_id
			r.shared = true
			return "I kept a seat for you. I’m glad you came."
		SHARE,MIDDLE:
			r.erase("missed")
			r.outing = d.round_id
			r.shared = true
			if d.who==Plan.POST:
				r.slice = Memory.SOFT if action==MIDDLE else Memory.CRUST
				return "I’ll keep the middle warm for you." if action==MIDDLE else "The crust is yours. I’ll remember."
			return "We’ve time to split this before the walk back."
		CONFIDE:
			r.confidence = true
			if d.who!=Plan.POST:
				return VOICES[d.who][2]
			return "Just between us, I write stories on the backs of old envelopes. One day I’ll post one."
	return ""
