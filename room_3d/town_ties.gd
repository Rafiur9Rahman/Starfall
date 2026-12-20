extends RefCounted
## The public flower beds belong to the town. A pressed flower, a private
## joke or an invitation belongs only to the person who was there.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const Clock := preload("res://room_3d/world_time.gd")
const Neighbours := preload("res://room_3d/neighbour_day.gd")
enum Step { NEW, POSTED, MEASURE, PAINTED, FRIENDS }
const PAIR := ["pella","kit"]
const QUAY := "Riverside garden"
const STUDIO := "Artisan garden"
const SITES := {QUAY:Vector2(25.32,15.08),STUDIO:Vector2(85.65,-16.22)}
const TITLES := ["Open Hands","Stay Awhile"]
const FEE := 5*Money.SILVER
const LUNCH_TIME := Vector2(12,13.5)
const NEW_FRIENDS := 2.0
const DRY_TIME := .25
const LAST_HOUR := Clock.MAX_DAY*24.0
var garden := Step.NEW
var site := ""
var sign := ""
var since := 0.0
var offered := false
var first_word := ""
var imprint := ""
# Transient context. Never trust a time, location or partner sent by a guest.
var now := 0.0
var hour := 0.0
var together := false
var rain := false

func snapshot() -> Dictionary:
	return {garden=int(garden),site=site,sign=sign,since=since,offered=offered,first_word=first_word,imprint=imprint}

static func valid(data) -> bool:
	if not data is Dictionary or data.size()!=7 or not data.has_all(["garden","site","sign","since","offered","first_word","imprint"]):
		return false
	if not Goods.valid_count(data.garden,Step.FRIENDS) or not data.site is String or not data.sign is String:
		return false
	if not data.offered is bool or not data.first_word is String or not data.imprint is String:
		return false
	if not (data.since is float or data.since is int) or not is_finite(data.since) or data.since<0 or data.since>LAST_HOUR:
		return false
	if data.garden==Step.NEW:
		if data.site!="" or data.offered:
			return false
	elif not data.site in SITES:
		return false
	if data.garden<Step.PAINTED:
		return not data.sign and not data.first_word and not data.imprint and data.since==0
	return data.sign in TITLES and data.first_word in ["",data.sign] and data.imprint in ["","violet","gold"]

func share(source) -> void:
	garden = int(source.garden) as Step
	site = source.site
	sign = source.sign
	since = float(source.since)

func restore(data: Dictionary) -> void:
	share(data)
	offered = data.offered
	first_word = data.first_word
	imprint = data.imprint

static func time(room) -> float:
	return (room.world_time.day-1)*24.0+room.world_time.hour()

func context(room) -> void:
	now = time(room)
	hour = room.town.schedule.hour
	rain = room.town.raining
	together = room.town.garden.together(self)

func picnic(at: float) -> bool:
	var h := fposmod(at,24.0)
	return garden==Step.FRIENDS and ((at>=since and at<since+NEW_FRIENDS) or (h>=LUNCH_TIME.x and h<LUNCH_TIME.y))

func _line(s: String, options := []) -> Dictionary:
	return {line=s,options=options}

func page(story, who: String) -> Dictionary:
	var florist := who=="pella"
	match garden:
		Step.NEW:
			if florist:
				return _line("The bees get a garden. I get a notice saying KEEP OFF. I’d rather have a little painted sign. Do you know an artist?",[
					["by_river","Ask Kit for the riverside"],
					["by_studio","Ask Kit for Artisan Row"],
					["post_only","Pin it on the noticeboard"]])
			return _line("I’ve a blank frame left at the exhibition. I’d like to put a window in it. Flowers on both sides.",[
				["exhibition","Meet Pella. She grows flowers."]])
		Step.POSTED:
			if florist:
				if offered:
					return _line("Kit paints on Artisan Row. Tell them I’ve measured the bed in hand spans. It’s seven of mine. Or five of yours.")
				return _line("My sign is on the market board. If you see a painter on Artisan Row, would you point them my way?",[["offer","I’ll ask Kit"]])
			return _line(("Pella sent you? " if offered else "I saw a notice. ")+"A garden sign? I’ve painted flowers, but I’ve never met the person who grew them.",[
				["introduce","Introduce them at the garden"]])
		Step.MEASURE:
			if not together:
				return _line("Meet us at the "+site.to_lower()+". We need two people to hold the tape and one to read the numbers.")
			return _line("Kit says we have room for two words." if florist else "Pella’s got her thumb on the zero again. Never mind. What shall we call it?",[
				["hands","Open Hands  +%s"%Money.amount(FEE),story.coins<=Goods.MAX_COIN-FEE],
				["awhile","Stay Awhile  +%s"%Money.amount(FEE),story.coins<=Goods.MAX_COIN-FEE]])
		Step.PAINTED:
			if not together:
				return _line("I left the sign to dry at the "+site.to_lower()+". Meet me there?")
			if now<since+DRY_TIME:
				return _line("Touch the paint and you’ll wear that name all week. Give it a few seconds to dry. We’re nearly done.")
			return _line("Kit’s still here. The paint’s dry. I wonder if they’d stay for a bun?" if florist else "I’ve packed my brushes three times. I’m running out of reasons to stay.",[
				["picnic","Put a bun between them"]])
	if picnic(now) and together:
		if not imprint:
			return _line("I came back without my brushes. Pella brought two cups. Here, pick a petal to keep in your journal.",[
				["violet","Press a violet"],["gold","Keep a marigold"]])
		return _line("You saved the "+("violet" if imprint=="violet" else "marigold")+". We come here most days at noon. There’s always room for another.")
	if first_word:
		return _line("I heard a child sound out ‘"+first_word+"’ this morning. It was the first thing they’d ever read in the street.")
	if offered:
		return _line("You were right about Kit. We’ve got a standing lunch at the "+site.to_lower()+" now.")
	return _line("Have you seen the sign at the "+site.to_lower()+"? That’s where we meet for lunch at noon.")

func act(story, choice: String) -> String:
	match choice:
		"by_river","by_studio","post_only":
			site = STUDIO if choice=="by_studio" else QUAY
			garden = Step.POSTED
			offered = choice!="post_only"
			return "Find Kit on Artisan Row" if offered else "Pella’s request is on the market board"
		"offer":
			offered = true
			return "Look for Kit on Artisan Row"
		"introduce","exhibition":
			if choice=="exhibition":
				site = STUDIO
			garden = Step.MEASURE
			offered = true
			return "Pella and Kit are heading to the "+site.to_lower()
		"hands","awhile":
			garden = Step.PAINTED
			sign = TITLES[0 if choice=="hands" else 1]
			first_word = sign
			story.coins += FEE
			since = floorf(now*1000)/1000
			return "The sign is up! Check back when it’s dry."
		"picnic":
			garden = Step.FRIENDS
			since = floorf(now*1000)/1000
			return "Kit puts the brushes down. Pella pours the tea."
		"gold","violet":
			imprint = choice
			return "A pressed petal, tucked into your journal"
	return ""

func paper() -> String:
	if garden==Step.POSTED:
		return "One painter wanted. We have seeds, a plank and a very particular bee. If you know Kit on Artisan Row, could you ask for me?"
	if garden==Step.MEASURE:
		return "Painter found! Kit and I are measuring up at the "+site.to_lower()+". We’d love a hand choosing a name."
	if garden==Step.PAINTED:
		return "The paint on ‘"+sign+"’ is drying. Come and see it at the "+site.to_lower()+". We’re still here."
	return "Noon at the "+site.to_lower()+". Come by the sign that reads ‘"+sign+"’. Bring a cup. We have a spare bun."
