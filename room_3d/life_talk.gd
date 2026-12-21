extends RefCounted
## Host-authored pages. A greeting is free. A kept arrangement, real time
## together and taking someone into confidence belong to that friend alone.
const Diary := preload("res://room_3d/life_diary.gd")
const Plan := Diary.Plan
const Memory := preload("res://room_3d/life_memory.gd")
const Old := preload("res://room_3d/neighbour_chat.gd")
const NAME := "life_name"
const PROMISE := "life_promise"
const KEEP := "life_keep"
const CONFIDE := "life_trust"
const SHARE := "life_share"
const ROUTE := "life_route"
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
	if d.stage==Diary.WAIT:
		return "Road crew ahead. They’ll let us through at %s. I’d spend longer walking round."%Plan.stamp(d.due)
	if d.choice=="detour" and d.clock:
		return "The work gang’s taken up the stones. I’m going round by %s."%Diary.Paths.destination(d.route)
	if d.stage==Diary.BREAK or (d.clock and d.clock.stopped(now)):
		return "Half a loaf, a stretch and a drink. My feet know every stone on this road."
	if d.who==Plan.POST:
		return _rue(d,r,wet)
	return d.job.purpose

static func page(d:Diary,story,body,world) -> Dictionary:
	var r := story.memories.get_contact(d.who) as Dictionary
	var greeting := line(d,r,world.town.raining,world.table.now)
	if r.named:
		greeting = body.look.name+"! "+greeting
	elif r.days:
		greeting = "Good to see you again. "+greeting
	var options := []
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
	if action==Old.LIFE:
		return Old.LINES.rue.life
	var r := memory.mark(d.who,day)
	if d.stage in BEFORE:
		r.parted = d.round_id
	match action:
		NAME:
			r.named = true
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
			return "Just between us, I write stories on the backs of old envelopes. One day I’ll post one."
	return ""
