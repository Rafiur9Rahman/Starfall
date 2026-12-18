extends RefCounted
## The public cloth records which stories reached the table. The back of
## each patch holds a letter that belongs to the player who did the work.
const Evening := preload("res://room_3d/first_evening.gd")
const VIEW := "unfold_cloth"
const SEW := "sew:"
const IDS := ["wick","honey","parcel","sky"]
const NAMES := ["The blue wick","A late supper","A paper parcel","The extra star"]
const ICONS := ["lantern","biscuit","parcel","chart"]
const TINTS := [Color("256677"),Color("ac5435"),Color("684169"),Color("374778")]
const WRITERS := ["Nell at the guild","The night shift","Toma","Nico"]
const LEADS := [
	"Track The last lantern in your journal. Tend the lamp at the broken bridge and tell Nell at the guild.",
	"Track A late supper in your journal. Bring an apple to Honey Loaf. Take the biscuit back to this table.",
	"Help Mara reopen Stall Seven. Bring Toma a warm roll from the stall across the street.",
	"Visit Safi at the Observatory. Take your star chart to Nico at Lantern Hospital."
]
const LETTERS := [
	"I was at my desk when that little blue light came on. Three minutes later I heard boots by the door. I made them all come in muddy, just to be sure I could count them.",
	"Four people came in. One biscuit. We were all very polite until someone suggested thirds.\n\nI left a few crumbs under this seam for you.",
	"The last person to bring me lunch was my mother. She used to write on the paper, so I’d have to put my book down to read it.\n\nIt worked this time too.",
	"Alma’s moved my chair closer to the window. Forty-seven stars, then one in a striped hat. He’s late again.\n\nBest view in town."
]
const TOGETHER := "The last stitch goes in. There’s room at this table for everyone."
var patches := []
var mine := []

func snapshot() -> Dictionary:
	return {patches=patches.duplicate(),mine=mine.duplicate()}

static func earned(story,id: String) -> bool:
	match id:
		"wick": return story.evening.watch==Evening.Stage.PAID
		"honey": return story.evening.tray==Evening.Stage.PAID
		"parcel": return story.deliveries>0
		"sky": return story.ward.memory!=""
	return false

static func valid(story: Dictionary) -> bool:
	var cloth = story.apron
	if not cloth is Dictionary or cloth.size()!=2:
		return false
	for key in ["patches","mine"]:
		var row = cloth.get(key)
		if not row is Array or row.size()>IDS.size():
			return false
		for item in row:
			if not item is String or item not in IDS or row.count(item)>1:
				return false
	for item in cloth.mine:
		if item not in cloth.patches or not earned(story,item):
			return false
	return true

func share(others) -> void:
	patches = others.patches.duplicate()

func restore(data: Dictionary) -> void:
	share(data)
	mine = data.mine.duplicate()

func waiting(story) -> int:
	for i in IDS.size():
		if IDS[i] not in mine and earned(story,IDS[i]):
			return i
	return -1

func caption(story,index: int) -> String:
	var id: String = IDS[index]
	if earned(story,id):
		if id=="parcel" and story.toma.sketch:
			return "I’ve drawn a bee on the corner. If Mara asks, that’s a stripe. If you ask, I dropped a bit of your honey roll on the page and had to make the best of it."
		if id=="sky" and story.ward.memory=="ferry":
			return "Two rings from the river, two little flashes from my bed. Tonight the pilot took his hat off. I’d forgotten he was bald."
		return LETTERS[index]
	return LEADS[index]

func stitch(story,action: String) -> String:
	if not action.begins_with(SEW):
		return ""
	var id := action.trim_prefix(SEW)
	if id in mine or not earned(story,id):
		return ""
	mine.append(id)
	var title: String = NAMES[IDS.find(id)]
	if id in patches:
		return "Your initials join the others   ·   "+title
	patches.append(id)
	return TOGETHER if patches.size()==IDS.size() else "A new square for the lodge   ·   "+title
