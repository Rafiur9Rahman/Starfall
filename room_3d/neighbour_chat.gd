extends RefCounted
## Optional questions run on the local conversation panel. The host keeps
## the speaker reserved until Leave, so asking a question never spends
## money or accepts another player's errand.
const LIFE := "talk_life"
const PLACE := "talk_place"
const ANSWERS := [LIFE,PLACE]
const INVITE := "What brings you this way?"
const LINES := {
	"lio": {
		question="How do you light them all?",
		life="I start at the house with the blue shutters. By the time I reach the river, Hal’s lit the last one for me. He thinks I haven’t noticed.",
		place="Lost after dark? Find the blue light over the fountain. Face the guild and the Sleeping Stag is on your left."},
	"pella": {
		question="What’s in your hair?",
		life="A marigold. My gran used to tuck one behind my ear before market. Now I catch myself doing it when I’m nervous.",
		place="Iris keeps the little seed book in Briar & Bloom. Some of those flowers only grow along the river."},
	"rue": {
		question="Ever lost a letter?",
		life="Just the one. I found it a week later. I’d posted it to myself to see how long the trip took.",
		place="First day? Check the notices near Honey Loaf. The guild keeps a second board indoors, just off the square."},
	"hal": {
		question="Tell me about that trout.",
		life="Three hooks. Same fish. I’d know that look anywhere. If Edie asks, tell her you got the short version.",
		place="Take the river path to the harbour. You’ll find shells by the water. Orin likes them for his book covers."},
	"wren": {
		question="Why do you carry a spanner?",
		life="For doors, kettles, and one very particular clock at Honey Loaf. If you hear it strike twelve, you’ve still got five minutes.",
		place="Pick up a shell and a sprig of lavender. Orin can turn them into a pocket journal at Ink & Quill."},
	"edie": {
		question="Who taught you to sew?",
		life="I used to mend sails with Hal. A sail never asks for another pocket. Course, I’d put one in if it did.",
		place="If you’ve a spare clasp, take it to Sela at Silk & Thimble. Ask about the courier bag."},
	"juno": {
		question="What’s your favourite tea?",
		life="Lemon and honey. My first pot came out so sour Bram used it to polish a bell. I’ve a lighter hand now.",
		place="Come back to Tide & Tea at nine tonight. Zella and Lyra always keep a place for someone who can’t sleep."},
	"kit": {
		question="Why paint shop signs?",
		life="The first time someone found their way home by one of my pictures I stopped wishing they were all in galleries.",
		place="Pop into Skyglass and look at the lettering near the back. Mara wants a sign for Honey Loaf. We’re down to two."},
	"bram": {
		question="Do you grow all this yourself?",
		life="The trees do most of it. I keep the ladders steady. Juno claims she can tell which tree a pear came from by the smell.",
		place="Hungry? There’s fruit at Windmill Farm. If you’re back by the lodge, look just east of the front door for an apple."},
	"zella": {
		question="Where did that tune come from?",
		life="An oar knocking against a boat, two gulls and a kettle lid. I can do almost anything with a kettle lid.",
		place="Try Festival Green in the afternoon. Bring a rhythm I haven’t heard yet. I’m always one beat short."},
	"otis": {
		question="Do horses remember people?",
		life="Honey remembers everyone who ever brought her an apple. I think she knows my boots before she hears my voice.",
		place="Meet the horses at the stables. When one is yours, use the whistle outdoors to call them over. Whistle again to send them home."},
	"lyra": {
		question="What do you watch for?",
		life="Two stars just above the guild. By winter the roof hides the smaller one. I always stay a little late the first night it comes back.",
		place="Come up to the Observatory. Take the steps to the star wheel. Safi can show you how the harbour looks from there."}
}

static func follow(who: String, first: Dictionary, action: String) -> Dictionary:
	if not LINES.has(who) or not first.options.is_empty():
		return first
	var entry: Dictionary = LINES[who]
	if action in [LIFE,PLACE]:
		var other := [PLACE,"Where should I visit?"] if action==LIFE else [LIFE,entry.question]
		return {line=entry.life if action==LIFE else entry.place,options=[other,["","Thanks. See you around!"]]}
	var line: String = first.line
	if line.length()<122 and not line.ends_with("?"):
		line += " "+INVITE
	return {line=line,options=[[LIFE,entry.question],[PLACE,"Where should I visit?"]]}
