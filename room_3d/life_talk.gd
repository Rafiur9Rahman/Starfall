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
# Day at work, purpose, private confidence. A relationship never depends
# on another visitor's choices, and working friends can still say no.
const VOICES := {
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
		"Across the causeway to the observatory. Lyra and I disagree about the tail of the Swan.",
		"I name the bright ones after people I miss. Only on my own chart."],
	"kip":["It’s the quiet ones you have to count twice. They like hiding behind the gate.",
		"Bess gets the first fleece. I get a warm heel and five minutes off my feet.",
		"The smallest ewe comes when I whistle. Don’t let on. The others want a song."],
	"senn":["The watch starts here. If anything happens at the oven, come and tell me what you saw.",
		"I meet Kip on this round. He brings the bread. I bring the tea.",
		"He still thinks I like very strong tea. I haven’t the heart to tell him."]
}
const BEFORE := [Diary.COMMUTE,Diary.WORK,Diary.DEPART,Diary.OUT,Diary.WALK_IN]
const AFTER := [Diary.TO_STOP,Diary.RETURN,Diary.BOARD,Diary.UNLOAD,Diary.FINISH,Diary.BED]

static func _rue(d:Diary,r:Dictionary,wet:bool) -> String:
	if d.choice=="shower" and d.stage==Diary.WORK:
		return "Half an hour for this to blow over. Even wrapped in my scarf, a page can drink a lot of rain."
	if d.stage in [Diary.CHECK_IN,Diary.CHECK_OUT]:
		return "The mill’s shut. Bess left me the key to the spare room. I’ll knock after seven."
	if d.stage==Diary.VISIT:
		if d.choice=="late":
			return "Too late. I’ll keep the letters dry and try the oven again."
		if r.promise==d.round_id:
			return "You came! Bess read the whole letter aloud. Even the bit at the end that said ‘turn over’."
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
	if r.kept:
		return "Same walk to the oven today? I’ve folded your bit of the recipe into the back pocket."
	return "Edie’s written to Bess. I leave Ink & Quill at 08:15. North Bridge, then straight up to the Suncrest oven."

static func line(d:Diary,r:Dictionary,wet:bool,now:float) -> String:
	if d.who==Plan.BELL:
		if d.stage==Diary.MENDING:
			return "That’s it. Slowly. I’ll keep the bell tied up till I get my breath back."
		if d.choice=="danger":
			return "The Bellhorns are roused. I’m turning back. I’ll come another day."
		if d.stage==Diary.RING:
			return "Hear that? I’ll tune this one from here. The nest belongs to the herd."
		if d.choice=="safe":
			return "A quiet day at the counter for me. I’ve walked quite enough."
		if d.choice=="aid":
			return "I remember that hand you gave me by the bell. Thank you." if r.shared else "I was lucky someone heard the bell."
	if d.choice=="cover":
		return "I’ve put my saplings away. I’ll keep the landing bell ringing for Fenn."
	if d.stage==Diary.WAIT:
		return "Road crew ahead. They’ll let us through at %s. I’d spend longer walking round."%Plan.stamp(d.due)
	if d.choice=="detour" and d.stage in [Diary.RETURN,Diary.OUT]:
		return "The work gang’s taken up the stones. I’m going round by %s."%Diary.Paths.destination(d.route)
	if d.stage==Diary.BREAK or (d.clock and d.clock.stopped(now)):
		return "Half a loaf, a stretch and a drink. My feet know every stone on this road."
	if d.who==Plan.POST:
		return _rue(d,r,wet)
	if d.stage in [Diary.CHECK_IN,Diary.CHECK_OUT]:
		return "I missed the counter at %s. The guest house has a spare bed until seven."%d.job.to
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

static func page(d:Diary,story,body,world) -> Dictionary:
	var r := story.memories.get_contact(d.who) as Dictionary
	var greeting := line(d,r,world.town.raining,world.table.now)
	if r.named:
		greeting = body.look.name+"! "+greeting
	elif r.days:
		greeting = "Good to see you again. "+greeting
	var options := []
	if Public.at_counter(d,world.table.now):
		var sale := Public.offer(d,story,world.table)
		if sale:
			options.append(sale)
		else:
			var source:String = Plan.STOCK[Public.stall(d)][0]
			var item:String = Plan.STOCK[Public.stall(d)][1]
			greeting = "I’m out of %s. %s brings the next lot from %s."%[
				Public.Goods.ITEMS[item].name.to_lower(),source.capitalize(),Plan.JOBS[source].from]
	if not r.named:
		options.append([NAME,"Introduce myself"])
	if d.stage in BEFORE and r.promise!=d.round_id and not r.kept:
		options.append([PROMISE,"I’ll meet you in "+d.job.to])
	if d.stage==Diary.VISIT and d.choice!="late":
		if r.promise==d.round_id:
			options.append([KEEP,"I said I’d come."])
		elif r.last_day!=world.room.world_time.day or not r.shared:
			options.append([SHARE,"Stay for a bite"])
	if r.kept and r.days>=Memory.Friends.FAMILIAR and not r.confidence:
		options.append([CONFIDE,"We can talk here."])
	elif r.confidence and d.who==Plan.POST and d.stage==Diary.WORK:
		greeting = "I put my own address on the corner, just like we said. It’s a small place to start."
	if d.who!=Plan.POST and options.size()<2 and d.stage!=Diary.VISIT:
		options.append([CHAT,"Who are you meeting?"])
	if d.who==Plan.POST and options.size()<2:
		options.append([Old.LIFE,Old.LINES.rue.question])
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
	var r := memory.get_contact(d.who)
	# Extending an unkept promise isn't another day spent together.
	if action!=PROMISE or r.days==0:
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
			r.promise = d.round_id
			return "I’ll save you a place by %s."%d.job.friend
		KEEP:
			r.promise = 0
			r.kept = true
			r.shared = true
			return "I kept a seat for you. I’m glad you came."
		SHARE:
			r.shared = true
			return "We’ve time to split this before the walk back."
		CONFIDE:
			r.confidence = true
			if d.who!=Plan.POST:
				return VOICES[d.who][2]
			return "Just between us, I write stories on the backs of old envelopes. One day I’ll post one."
	return ""
