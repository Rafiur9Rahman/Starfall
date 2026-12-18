extends RefCounted
## One minute of fullness is one minute of real play. Going hungry never
## takes away the controls a visitor needs to reach the inn for a free meal.
const CAP := 1200
const POINT := CAP/100
const START := 75*POINT
const LOW := 25*POINT
const SPRINT_BONUS := .25
const RESTORE := {"apple":15,"biscuit":27,"pear":17,"orange":14}
const LODGE := "inn"
const CAFE := "loaf"
const NAMES := {LODGE:"The Sleeping Stag",CAFE:"Honey Loaf"}
const HOSTS := {LODGE:"Bea",CAFE:"Mina"}
const MENU := {
	LODGE:["bread","barley","pie"],
	CAFE:["toast","stack","tart"]
}
const FARE := {
	"bread":{title="Breakfast roll",price=0,points=25},
	"barley":{title="Barley & leek soup",price=1,points=48},
	"pie":{title="Orchard pot pie",price=2,points=75},
	"toast":{title="Honey toast",price=1,points=32},
	"stack":{title="Berry pancakes",price=2,points=60},
	"tart":{title="Warm apple tart",price=2,points=54}
}
const IDS := ["","bread","barley","pie","toast","stack","tart"]
const GREETING := {LODGE:"Breakfast is on us. Shall I bring you something hot?",CAFE:"Welcome! What would you like me to bring you?"}

static func percent(story) -> int:
	return ceili(float(story.satiety)/POINT)

static func tick(story, delta: float, running: bool) -> bool:
	if story.satiety<=0:
		return false
	story.appetite_clock += delta*(1.0+SPRINT_BONUS if running else 1.0)
	if story.appetite_clock<1.0:
		return false
	var spend := floori(story.appetite_clock)
	story.appetite_clock -= spend
	var before: int = story.satiety
	story.satiety = maxi(0,before-spend)
	return before>LOW and story.satiety<=LOW

static func restore(story, amount: int) -> void:
	story.satiety = mini(CAP,story.satiety+amount*POINT)
	story.appetite_clock = 0.0

static func snack(story, id: String) -> String:
	if story.satiety>=CAP or id not in RESTORE or story.bag.get(id,0)<1:
		return ""
	story.bag[id] -= 1
	if story.bag[id]==0:
		story.bag.erase(id)
	restore(story,RESTORE[id])
	return "Fullness   ·   %d%%"%percent(story)

static func can_order(story, site: String, dish: String) -> bool:
	return site in MENU and dish in MENU[site] and story.coins>=FARE[dish].price and story.satiety<CAP

static func serve(story, site: String, dish: String) -> String:
	if not can_order(story,site,dish):
		return ""
	var recipe: Dictionary = FARE[dish]
	story.coins -= recipe.price
	restore(story,recipe.points)
	var cost := "On the house" if recipe.price==0 else "−%d Coin"%recipe.price
	return "%s   ·   %s   ·   %d%% full"%[recipe.title,cost,percent(story)]

static func page(story, site: String) -> Dictionary:
	var options := []
	for dish in MENU[site]:
		var data: Dictionary = FARE[dish]
		var price := "Free" if data.price==0 else "%d Coin"%data.price
		options.append([dish,"%s   ·   %s   +%d%%"%[data.title,price,data.points],can_order(story,site,dish)])
	var line: String = GREETING[site]+"\nFullness   ·   %d%%"%percent(story)
	if story.satiety==CAP:
		line = "Already full? Stay as long as you like."
	elif site==CAFE and story.coins==0:
		line = "The inn across the lane serves free breakfast all day. You’re welcome to sit here and rest."
	return {line=line,options=options,cancel="Just sitting"}
