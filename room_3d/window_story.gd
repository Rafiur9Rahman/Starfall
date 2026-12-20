extends RefCounted
## The ward belongs to the town. Alma thanks each helper only once.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const Meals := preload("res://room_3d/meal_plan.gd")
const PAGES := ["alma","kettle","nico","safi","wheel","oar","north_lens","glass"]
const CHART := "make_chart"
const LIGHTS := ["ferry","stars"]
const LEGENDS := {"ferry":"The Last Ferry","stars":"Forty-seven Stars"}
const STALKS := 2
const THANKS := Money.GOLD
const SOUP := 42
const BOWL := "broth"
const DELIVERY := "linen"
const MEET := "rail"
var stocked := false
var helped := false
var introduced := false
var charted := false
var memory := ""
var projection := ""

func snapshot() -> Dictionary:
	return {stocked=stocked,helped=helped,introduced=introduced,charted=charted,memory=memory,projection=projection}

static func valid(data) -> bool:
	if not data is Dictionary or data.size()!=6:
		return false
	for name in ["stocked","helped","introduced","charted"]:
		if not data.get(name) is bool:
			return false
	if data.helped and not data.stocked:
		return false
	for field in ["memory","projection"]:
		if not data.get(field) is String or (data[field] and data[field] not in LIGHTS):
			return false
	return data.memory=="" or (data.charted and data.introduced and data.projection!="")

func share(data) -> void:
	stocked = data.stocked
	projection = data.projection

func restore(data: Dictionary) -> void:
	share(data)
	helped = data.helped
	introduced = data.introduced
	charted = data.charted
	memory = data.memory

func page(story, who: String) -> Dictionary:
	if who=="wheel":
		return story._page("The Bent Oar",[[CHART,"Trace the Bent Oar",not charted]])
	if who=="safi":
		if memory:
			return story._page("A note came in from the ward. ‘One more star than there should be.’ I told Nico it was the lantern on the last ferry.")
		if charted:
			return story._page("Hold your chart up to a light. See the little holes? Take it over to Nico in Lantern Hospital, west of the Sleeping Stag. He taught me those stars.")
		if introduced:
			return story._page("Nico misses the Bent Oar? Let’s send him the night sky. Turn the three rings upstairs until the stars sit in their little gold sockets.")
		return story._page("My dad steered the ferry by the stars you can see upstairs. Give the star wheel a turn. You can keep the chart.")
	if who=="oar":
		return story._page("LOW TIDE   ·   The first ferry ran aground so often that her passengers carried dry socks. The last set of oars hangs here. One is three inches shorter than the other.")
	if who=="north_lens":
		return story._page("NORTH GLASS   ·   Beyond the closed bridge, sunlight flashes twice on the hills. One glint is the weather vane at Suncrest. No one can place the other.")
	if who=="glass":
		return story._page("HARBOUR GLASS   ·   The harbour froze on the night this stone fell. By morning a perfect circle had melted in the ice. On loan from the ferry office.")
	if who=="alma":
		if helped:
			return story._page("Every time someone turns a pillow over, the whole room smells like the fields. Thank you. You’ve saved my feet a long walk.")
		var label := "Give %d lavender   +%s"%[STALKS,Money.amount(THANKS)]
		var have := Goods.available(story,"lavender")
		var words := "I tuck lavender inside the pillowcases. Could you spare a couple of sprigs? Look for the purple flowers on the garden paths."
		if stocked:
			words = "We’ve made up the beds. Two sprigs of lavender would see us through tomorrow’s wash. Have any to spare?"
		var can_pay: bool = story.coins<=Goods.MAX_COIN-THANKS
		if not can_pay:
			words = "Make a little space in your purse. I insist on paying you for the lavender."
		return story._page(words,[[DELIVERY,label,have>=STALKS and can_pay]])
	if who=="kettle":
		if story.satiety>Meals.LOW:
			return story._page("A note from Alma reads ‘If you’re hungry there’s a bowl for you, day or night.’\nReturn at 25% fullness or below for a free meal.")
		return story._page("Barley, carrots and a handful of parsley. A stack of clean bowls sits beside the pot.",[[BOWL,"Eat hot soup   +%d%%   ·   Free"%SOUP]])
	if not introduced:
		return story._page("Nico. I used to ring the last ferry in. Missed the bottom step on the jetty. Now I count the knots in the ceiling. Want to know how many?",[[MEET,"Go on, how many?"]])
	if memory=="ferry":
		return story._page("Hear that? The boatman gives me two short rings when he passes. I flash your little chart twice to say goodnight.")
	if memory=="stars":
		return story._page("Forty-six, forty-seven… Forty-eight! See that light under the last star? It’s the ferry. She’s coming in.")
	if charted:
		var line := "Forty-seven. Wait, you brought the Bent Oar! Hold it over the lamp. We can leave a light on for the ferry, or count every star before we sleep."
		if projection:
			line = "Another chart! May I keep yours in my book? What shall we do with all these stars tonight?"
		return story._page(line,[["ferry","Light the way for the ferry"],["stars","Count the stars with Nico"]])
	return story._page("Forty-seven. I miss the Bent Oar, the stars above the ferry. Safi at the Observatory might know a way to bring them indoors.")

static func keep_talking(who: String, action: String) -> bool:
	return who=="nico" and (action==MEET or action in LIGHTS)

func act(story, choice: String) -> String:
	match choice:
		CHART:
			charted = true
			return "The Bent Oar   ·   Take your chart to Nico at Lantern Hospital"
		"ferry","stars":
			memory = choice
			if not projection:
				projection = choice
			return "Nico signals the ferry with your chart" if choice=="ferry" else "Forty-seven stars, and one small light on the river"
		DELIVERY:
			story.bag["lavender"] -= STALKS
			if story.bag.lavender==0:
				story.bag.erase("lavender")
			story.coins += THANKS
			helped = true
			stocked = true
			return "Alma slips lavender into the fresh linen"
		BOWL:
			# The threshold also gates the next request on the host.
			Meals.restore(story,SOUP)
			return "Barley soup   ·   +%d%% fullness"%SOUP
		MEET:
			introduced = true
			return "Nico counts to forty-seven. One knot still bothers him."
	return ""
