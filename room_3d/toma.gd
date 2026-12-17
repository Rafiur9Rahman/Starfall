extends "res://room_3d/friendship.gd"
## The Second Lunch. Only lasting choices go in the player record.
## The current speaker's page is temporary. Town notices live on MarketStory.
const HABITS := ["","boots","post","seconds"]
const ADVICE := ["","invite","listen"]
const TIME_AWAY := 4
var habit := ""
var asked_book := false
var postponed := false
var club := false
var sketch := false
var plan_day := 0
var kept_plan := false
var advice := ""
var step := ""

func begin(day: int) -> void:
	visit_day = day
	step = ""

func shared_lunch() -> bool:
	return habit != "" or club or sketch

func bond() -> Stage:
	return stage(shared_lunch(),kept_plan,advice != "")

func snapshot() -> Dictionary:
	return {days=days,last_day=last_day,habit=habit,asked_book=asked_book,
		postponed=postponed,club=club,sketch=sketch,plan_day=plan_day,
		kept_plan=kept_plan,advice=advice}

static func valid(data: Dictionary) -> bool:
	if not valid_dates(data) or not Goods.valid_count(data.get("plan_day"),WorldTime.MAX_DAY):
		return false
	for key in ["asked_book","postponed","club","sketch","kept_plan"]:
		if not data.get(key) is bool:
			return false
	if data.get("habit") not in HABITS or data.get("advice") not in ADVICE:
		return false
	var shared: bool = data.habit != "" or data.club or data.sketch
	if (shared or data.asked_book) and data.days == 0:
		return false
	if data.plan_day and (not shared or data.days < FRIEND):
		return false
	if data.kept_plan and data.plan_day == 0:
		return false
	return data.advice == "" or (data.kept_plan and data.days >= GOOD_FRIEND)

func restore(data: Dictionary) -> void:
	days = int(data.days)
	last_day = int(data.last_day)
	habit = data.habit
	asked_book = data.asked_book
	postponed = data.postponed
	club = data.club
	sketch = data.sketch
	plan_day = int(data.plan_day)
	kept_plan = data.kept_plan
	advice = data.advice

func _page(line: String, options := []) -> Dictionary:
	return {line=line,options=options}

func _memory() -> String:
	var memories: Array[String] = []
	match habit:
		"boots": memories.append("Boots off first, wasn’t it? I tried it. Lost a sock to the floorboards.")
		"post": memories.append("Checked the post? There’s a note for you. It says ‘Lunch?’ Saves me shouting.")
		"seconds": memories.append("I brought another half. You did say you eat again when you get home.")
	if sketch:
		memories.append("Mara paid me for twelve bees. She says the last one looks like a potato.")
	if club:
		memories.append("Rue turned up for the vacancy. I said it was a seat. He’s very qualified.")
	return memories[visit_day % memories.size()] if memories else ""

func _greeting() -> String:
	if last_day and visit_day-last_day >= TIME_AWAY:
		return "You’re back! I kept a list of things to tell you. It’s on the wrong side of a pie receipt."
	match bond():
		Stage.CLOSE_FRIENDS:
			return "Turn the sign for me? I’ve left your usual place free. " + _memory()
		Stage.TRUSTED:
			if advice == "invite":
				return "I asked someone to lunch without writing it down first. I think I startled us both."
			if advice == "listen":
				return "We can sit without talking. I learnt that from you."
			return "I’m glad it’s you. There’s something I’ve been meaning to tell you."
		Stage.FRIENDS:
			if kept_plan:
				return "I still take my break by the fountain. No ledger. Just us and the pigeons."
			if plan_day:
				return "There you are. I’ve got the cups." if plan_day != visit_day else "Next time, the fountain. I’ll bring the cups."
			return "Come out to the fountain with me one day? I’d like to see the square from the other side."
		Stage.REGULAR:
			return "I saw you coming and put the pen down. Progress, I think. " + _memory()
	return _memory()

func _lunch_options(story) -> Array:
	var options := []
	if not habit:
		options.append(["lunch_stay","Just us"])
	if not club:
		options.append(["lunch_table","Join the late table" if story.late_table else "Invite the square"])
	if not sketch:
		options.append(["lunch_sketch","Draw with him" if story.bee_bags else "Close the book"])
	return options

func page(story, original: Dictionary) -> Dictionary:
	match step:
		"lunch_ask":
			if shared_lunch():
				return _page("He closes the ledger on his pencil. “I’ve got a few minutes. What shall we do with them?”",_lunch_options(story))
			return _page("“Are you asking me to lunch?”\n“Making a bit of a meal of it, yes.” He’s already divided the roll. Your half is bigger.",_lunch_options(story))
		"lunch_stay":
			return _page("“Oh. I had quite a bit more prepared.” He turns a list of questions face down.\n“What do you do when you first get home?”",[
				["lunch_boots","Boots off"],["lunch_post","Check the post"],["lunch_seconds","Eat again"]])
		"lunch_boots": return _page("“Civilised.” He writes it down, then catches your eye. “Sorry. Habit.”")
		"lunch_post": return _page("“Even when you’ve just seen Rue?” He folds a scrap of paper into a tiny envelope.")
		"lunch_seconds": return _page("Without a word he pushes the other half towards you. “Well, that saves you the walk.”")
		"lunch_table":
			return _page("“Shall I put ‘all welcome’? Always feels a bit like a threat.”\nOn the market board you pin a notice together. LATE LUNCH. Bring a cup. I have the other one.")
		"lunch_join": return _page("He slides the notice over. You sign beside Rue, who’s put ‘Off duty’ in the space for his occupation.")
		"lunch_sketch":
			return _page("“That would leave a good deal of square suddenly visible.” On the closed cover he draws a tiny bee. Mara leans in. “Could you do twelve? Hang on. Have you eaten?”")
		"lunch_draw": return _page("You sketch beside the bee while he eats. “I like yours. It looks as if it knows where it’s going.”")
		"lunch_later": return _page("“Another day, then.” He tucks the list inside the book. “I’ll keep my best question.”")
		"lunch_book":
			const NOTES := [
				"“A record of departures. People always tell me where they’re going. Nobody writes down who came to see them off.”",
				"“I added a column for the people who waved. Now it’s the widest column in the book.”",
				"“A child waved at every cart today. I’ve had to give her a page of her own.”",
				"“Somebody asked to borrow the book. His mum was on the first page, waving. We made him a copy.”"]
			return _page(NOTES[(days-1) % NOTES.size()])
		"lunch_pause":
			const BREAKS := [
				"He shifts the ink out of reach of your sleeve. Together you watch a pigeon make off with a crumb.",
				"You hold down the loose pages while he sharpens his pencil. He puts the pencil away again. “That’ll keep.”",
				"You hear the fountain behind the chatter of the square. Toma folds yesterday’s receipts into little boats.",
				"He offers you the end of the loaf. The pigeon gets nothing this time.",
				"Someone asks for directions. He points with his sandwich. For once, he doesn’t offer to draw a map."]
			return _page(BREAKS[(days-1) % BREAKS.size()])
		"lunch_plan": return _page("“Next visit, then. I’ll bring the cups. If I’m still working, remind me I said that.”")
		"lunch_keep": return _page("You put the lid on the ink. Toma brings out two cups. For once, he watches the fountain instead of the clock. “You remembered.”")
		"lunch_confide":
			return _page("“I used to invent errands so people would come by. What if I ask someone to stay and they’d rather leave?”",[
				["lunch_invite","Ask them anyway"],["lunch_listen","Stay and listen"]])
		"lunch_invite": return _page("“Would you stay a little longer?” He waits for your nod. “Oh. That was much shorter than a permit.”")
		"lunch_listen": return _page("You stay. After a while he sets down his pen. “I suppose that answers it.”")
	# Normal errands always come first. The third permit button may already be in use.
	if story.carrying_roll or story.permit in [story.READING,story.DELAYED]:
		return original
	if not story.deliveries:
		original.options.append(["lunch_book","How’s the book?"])
		if asked_book:
			original.line = "I saved the next page for you. " + original.line
		return original
	if not shared_lunch():
		var invite := "Wait. I’ve been trying to think of a way of asking this that doesn’t sound like another errand."
		if asked_book:
			invite = "You ask how the book’s coming along. Then I tell you. Then you go. I wondered what it would cost to get to ask you back."
		if postponed:
			invite = "Still got that question. Have you got time for lunch today?"
		return _page(invite,[["lunch_ask","Lunch together?"],["lunch_later","Another day"],["lunch_book","How’s the book?"]])
	var options := []
	if bond() == Stage.TRUSTED and not advice:
		options.append(["lunch_confide","What’s on your mind?"])
	elif bond() == Stage.FRIENDS and not kept_plan:
		if not plan_day:
			options.append(["lunch_plan","Let’s meet next visit"])
		elif visit_day != plan_day:
			options.append(["lunch_keep","Time for our break"])
	if _lunch_options(story):
		options.append(["lunch_ask","Have lunch"])
	options.append(["lunch_pause","Sit quietly"])
	if options.size() < 3:
		options.append(["lunch_book","How’s the book?"])
	return _page(_greeting(),options)

# MarketStory checks the current options first. Only completed exchanges count.
func choose(story, action: String) -> void:
	step = action
	match action:
		"lunch_ask","lunch_stay","lunch_confide": return
		"lunch_later":
			postponed = true
			return
		"lunch_book": asked_book = true
		"lunch_boots","lunch_post","lunch_seconds": habit = action.trim_prefix("lunch_")
		"lunch_table":
			if story.late_table:
				step = "lunch_join"
			club = true
			story.late_table = true
		"lunch_sketch":
			if story.bee_bags:
				step = "lunch_draw"
			sketch = true
			story.bee_bags = true
		"lunch_plan": plan_day = visit_day
		"lunch_keep": kept_plan = true
		"lunch_invite","lunch_listen": advice = action.trim_prefix("lunch_")
	contact()
