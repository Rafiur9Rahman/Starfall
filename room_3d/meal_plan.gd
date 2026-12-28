extends RefCounted
## The host advances each active visitor. Saved counters never consult wall time.
const Branch := preload("res://room_3d/branch_sites.gd")
const Clock := preload("res://room_3d/world_time.gd")
const BREAKFAST_START := 7.0
const BREAKFAST_END := 11.0
const BREAKFAST_HOURS := "07:00–11:00"
const REST_CAP := int(Clock.REAL_MINUTES_PER_DAY*60.0)
const TIRED := int(8*Clock.HOUR_SECONDS/Clock.SPEED)
const GRACE := 180
const RECOVERY := 30
const Money := preload("res://room_3d/money.gd")
const CAP := 1200
const POINT := CAP/100
const START := 75*POINT
const LOW := 25*POINT
const SPRINT_BONUS := .25
const RIDE_RATE := .5
const TICK_EPSILON := 1.e-8
# After the server reaches the chair. The kitchen, model and HUD share
# the same simulation clock, including when a solo menu pauses it.
const EAT_SECONDS := 2.5
const BITES := 3
const RESTORE := {"loaf":46,"nuts":13,"apple":15,"biscuit":27,"pear":17,"orange":14,"game_meat":42,"rings":24}
const LODGE := "inn"
const CAFE := "loaf"
const TEA := "tea"
const PACKED_FROM := 20.
const HOT_FROM := 6.
const RECIPES := {
	"Suncrest":{name="Suncrest Oven",hot="Golden oatcake",late="Seeded roll",points=38,
		line="Bess presses the last oats into the dough by hand. Try an edge while it’s crisp."},
	"Mossbell":{name="Bell Landing",hot="Mushroom broth",late="Hazelnut pasty",points=40,
		line="The little brown caps come from beneath the bell trees. We stew them with thyme."},
	"Cinderstep":{name="Forge Kitchen",hot="Hearth beans",late="Pepper pasty",points=42,
		line="We bank the coals after the last shift. The beans stay hot until the lamps come on."},
	"Cairnwatch":{name="Beacon Hearth",hot="High pass stew",late="Barley parcel",points=44,
		line="The watch always puts an extra turnip in the pot for the next traveller over the pass."},
	"Crownmere":{name="Arch Kitchen",hot="Leek tart",late="Herb pie",points=40,
		line="Only a few leaves of water mint. Any more and you’d never taste the leeks."},
	"Tideglass":{name="Lighthouse Kitchen",hot="Harbour chowder",late="Smoked fish bun",points=44,
		line="We hang a lamp here for the last boat in. The chowder’s thick with potatoes and today’s catch."},
	"Driftlight":{name="Star Pier",hot="Citrus rice",late="Lime rice wrap",points=40,
		line="The pier hands taught us to squeeze a little lime over the rice just before serving."}
}
const NAMES := {LODGE:"The Sleeping Stag",CAFE:"Honey Loaf",TEA:"Tide & Tea",
	"light_kitchen":RECIPES.Tideglass.name,"mill_bakery":RECIPES.Suncrest.name,
	"cap_terrace":RECIPES.Mossbell.name,
	"shift_kitchen":RECIPES.Cinderstep.name,
	"beacon_inn":RECIPES.Cairnwatch.name,
	"arch_kitchen":RECIPES.Crownmere.name,
	"star_pier":RECIPES.Driftlight.name
}
const HOSTS := {LODGE:"Bea",CAFE:"Mina",TEA:"Juno",
	"light_kitchen":"Della","mill_bakery":"Clove",
	"cap_terrace":"Fern",
	"shift_kitchen":"Bronn",
	"beacon_inn":"Mads",
	"arch_kitchen":"Alda",
	"star_pier":"Rilla"
}
const MENU := {
	LODGE:["bread","barley","pie"],
	CAFE:["toast","stack","tart"],
	TEA:["lemon","mint","spice","biscuits"],
	"light_kitchen":["chowder"],"mill_bakery":["oatcake"],
	"cap_terrace":["broth"],
	"shift_kitchen":["beans"],
	"beacon_inn":["stew"],
	"arch_kitchen":["leek"],
	"star_pier":["rice"]
}
const FARE := {
	"bread":{title="Breakfast roll",price=0,points=25},
	"barley":{title="Barley & leek soup",price=Money.SILVER,points=48},
	"pie":{title="Orchard pot pie",price=2*Money.SILVER,points=75},
	"toast":{title="Honey toast",price=Money.SILVER,points=32},
	"stack":{title="Berry pancakes",price=2*Money.SILVER,points=60},
	"tart":{title="Warm apple tart",price=2*Money.SILVER,points=54},
	"lemon":{title="Lemon & honey",price=8,points=10},
	"mint":{title="Mint tea",price=6,points=8},
	"spice":{title="Harbour chai",price=Money.SILVER,points=15},
	"biscuits":{title="Lemon tea & biscuits",price=18,points=34},
	"chowder":{title=RECIPES.Tideglass.hot,price=Money.SILVER,points=RECIPES.Tideglass.points},
	"oatcake":{title=RECIPES.Suncrest.hot,price=Money.SILVER,points=RECIPES.Suncrest.points},
	"broth":{title=RECIPES.Mossbell.hot,price=Money.SILVER,points=RECIPES.Mossbell.points},
	"beans":{title=RECIPES.Cinderstep.hot,price=Money.SILVER,points=RECIPES.Cinderstep.points},
	"stew":{title=RECIPES.Cairnwatch.hot,price=Money.SILVER,points=RECIPES.Cairnwatch.points},
	"leek":{title=RECIPES.Crownmere.hot,price=Money.SILVER,points=RECIPES.Crownmere.points},
	"rice":{title=RECIPES.Driftlight.hot,price=Money.SILVER,points=RECIPES.Driftlight.points}
}
const IDS := ["","bread","barley","pie","toast","stack","tart","lemon","mint","spice","biscuits","chowder","oatcake","broth","beans","stew","leek","rice"]
const GREETING := {LODGE:"Fancy something hot? I can bring it to your seat.",CAFE:"Welcome! What would you like me to bring you?",TEA:"What would you like? I can bring biscuits with the lemon and honey tea.",
	"light_kitchen":"Out of the salt wind at last! Chowder?",
	"mill_bakery":"Just in time! A warm oatcake?",
	"cap_terrace":"Broth? I picked the thyme myself.",
	"shift_kitchen":"Beans? The fire’s been good to us.",
	"beacon_inn":"Cold hands? Cup them round the stew.",
	"arch_kitchen":"Leek tart? I saved you a corner.",
	"star_pier":"Rice with a squeeze of lime?"
}

static func packed(clock) -> bool:
	return clock!=null and (clock.hour()<HOT_FROM or clock.hour()>=PACKED_FROM)

static func percent(story) -> int:
	return ceili(float(story.satiety)/POINT)

# A regional meal can only fill the space left in the meter. Quote
# what the diner would gain now. Keep the full recipe on the map.
static func almost_full(story) -> bool:
	return story.satiety<CAP and CAP-story.satiety<POINT

static func serving_gain(story, points:int) -> String:
	if story.satiety>=CAP:
		return "Full"
	if almost_full(story):
		return "<1% gain"
	var space := floori(float(CAP-story.satiety)/POINT)
	return "+%d%%"%mini(points,space)

static func serving_warning(price:int) -> String:
	return "Less than 1%% left to fill. A serving still costs %s."%Money.amount(price)

static func rest_percent(story) -> int:
	return ceili(float(story.rest)*100.0/REST_CAP)

static func can_run(story, mounted: bool) -> bool:
	return mounted or story.satiety>LOW

static func rest_tick(story, delta: float, seconds_in_bed: float, sleep_duration: float) -> void:
	if seconds_in_bed>0:
		story.rest_clock = maxf(0.0,story.rest_clock)+delta*REST_CAP/sleep_duration
		story.rest = REST_CAP if seconds_in_bed<=delta else mini(REST_CAP,story.rest+floori(story.rest_clock))
		story.rest_clock = fmod(story.rest_clock,1.0)
		return
	story.rest_clock = minf(0.0,story.rest_clock)-delta
	if story.rest_clock<=-1.0:
		var spent := floori(-story.rest_clock)
		story.rest_clock += spent
		story.rest = maxi(0,story.rest-spent)

# A point of hunger is a second on foot. Split a long tick at the sprint
# threshold and at empty so neither modifier touches the recovery clock.
static func tick(story, delta: float, running: bool, mounted := false) -> bool:
	var before: int = story.satiety
	var fraction: float = story.appetite_clock
	var rate := RIDE_RATE if mounted and before>0 else 1.0
	var cost := delta*rate
	if running and not mounted and before>LOW:
		var sprint_time := (before-LOW-fraction)/(1.+SPRINT_BONUS)
		cost += minf(delta,sprint_time)*SPRINT_BONUS
	if fraction+cost>=before-TICK_EPSILON:
		var empty_time := maxf(0.,fraction+cost-before)/rate
		var grace := floori(empty_time+TICK_EPSILON)
		story.satiety = 0
		story.hungry_seconds = mini(GRACE,story.hungry_seconds+grace)
		story.appetite_clock = maxf(0.,empty_time-grace)
	else:
		var spend := floori(fraction+cost+TICK_EPSILON)
		story.satiety -= spend
		story.appetite_clock = maxf(0.,fraction+cost-spend)
	return before>LOW and story.satiety<=LOW

static func restore(story, amount: int) -> void:
	story.satiety = mini(CAP,story.satiety+amount*POINT)
	story.appetite_clock = 0.0
	story.hungry_seconds = 0

static func snack(story, id: String) -> String:
	if story.satiety>=CAP or id not in RESTORE or story.bag.get(id,0)<1:
		return ""
	story.bag[id] -= 1
	if story.bag[id]==0:
		story.bag.erase(id)
	restore(story,RESTORE[id])
	return "Fullness   ·   %d%%"%percent(story)

static func _guest(story, day: int) -> bool:
	return day>0 and (story.room_key==story.KeyState.CARRIED or story.checkout_day==day)

static func guest_morning(story, clock) -> bool:
	return clock!=null and _guest(story,clock.day) and clock.hour()>=BREAKFAST_START and clock.hour()<BREAKFAST_END and story.last_breakfast!=clock.day

static func hours(story, clock) -> String:
	if clock and story.last_breakfast==clock.day:
		return "You’ve had today’s roll. You’re welcome to stay."
	if clock and story.room_key==story.KeyState.RETURNED and story.checkout_day==clock.day:
		if clock.hour()>=BREAKFAST_END:
			return "Breakfast is over for today. There’s always something hot on the stove."
		return "I’ve saved your roll, even after checkout. Breakfast is served "+BREAKFAST_HOURS+"."
	if story.room_key!=story.KeyState.CARRIED:
		return "Our guests get one breakfast roll each morning, "+BREAKFAST_HOURS+"."
	if not guest_morning(story,clock):
		return "Your room includes a breakfast roll each morning, "+BREAKFAST_HOURS+"."
	return "Your room includes a warm roll. I can bring one until 11:00."

static func can_order(story, site: String, dish: String, clock=null) -> bool:
	if site in Branch.KITCHENS and packed(clock):
		return false
	return site in MENU and dish in MENU[site] and story.coins>=FARE[dish].price and story.satiety<CAP and (dish!="bread" or guest_morning(story,clock))

static func serve(story, site: String, dish: String, clock=null, reserved_day:=0) -> String:
	if dish=="bread" and reserved_day>0:
		# A server may arrive after the kitchen closes. Only a ticket created
		# by the host during service can override the hour, never a client.
		if site!=LODGE or not clock or reserved_day!=clock.day or story.last_breakfast==reserved_day or not _guest(story,reserved_day) or story.satiety>=CAP:
			return ""
	elif site in Branch.KITCHENS and reserved_day>0:
		# Dinner ordered at the end of the shift is still hot when it arrives.
		if not clock or clock.day!=reserved_day or dish not in MENU[site]:
			return ""
	elif not can_order(story,site,dish,clock):
		return ""
	if dish=="bread":
		story.last_breakfast = clock.day
	if site==TEA:
		story.tea_order = "lemon" if dish=="biscuits" else dish
	return portion(story,FARE[dish])

# Sit-down service settles here on the last bite. Small street portions
# are ready to eat at the counter and use the same price and fullness cap.
static func portion(story, recipe:Dictionary) -> String:
	if story.coins<recipe.price or story.satiety>=CAP:
		return ""
	story.coins -= recipe.price
	restore(story,recipe.points)
	var cost := "On the house" if recipe.price==0 else "−%s"%Money.amount(recipe.price)
	return "%s   ·   %s   ·   %d%% full"%[recipe.title,cost,percent(story)]

static func page(story, site: String, clock=null) -> Dictionary:
	if site in Branch.KITCHENS and packed(clock):
		return {line="The night parcels are ready at the counter. I’ll be back at the tables at six.",options=[],cancel="Just sitting"}
	var options := []
	for dish in MENU[site]:
		if dish=="bread" and not guest_morning(story,clock):
			continue
		var data: Dictionary = FARE[dish]
		var price := "Free" if data.price==0 else "%s"%Money.amount(data.price)
		if data.price>Money.SILVER and data.price%Money.SILVER!=0:
			price = Money.short(data.price)
		var gain := serving_gain(story,data.points) if site in Branch.KITCHENS else "+%d%%"%data.points
		options.append([dish,"%s   ·   %s   %s"%[data.title,price,gain],can_order(story,site,dish,clock)])
	var line: String = GREETING[site]+"\nFullness   ·   %d%%"%percent(story)
	if site in Branch.KITCHENS and story.coins<Money.SILVER:
		line = "Stay and rest. Open the map and choose Food to find free fruit along the road."
	elif site in Branch.KITCHENS and almost_full(story):
		line = serving_warning(Money.SILVER)+" Stay as long as you like."
	if site==TEA and story.tea_order:
		line = "Another "+FARE[story.tea_order].title.to_lower()+"? The lemon and honey also comes with biscuits."
	if site==LODGE:
		line = hours(story,clock)
	if story.satiety==CAP:
		line = "Already full? Stay as long as you like."
	elif site==CAFE and story.coins==0:
		line = "You’re welcome to rest here. The orchard has fruit you can pick yourself."
	return {line=line,options=options,cancel="Just sitting"}
