extends Control
## Shape real plain text with the game font. Keep character offsets so
## page changes and resizing can't skip a sentence or execute markup.
const INK := Color("2d1e35")
const EMPHASIS := Color("11605e")
const EMPHASIS_TIME := 5.5
const WRAP := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
const PLACES := [
	"North Bridge","Suncrest","Sleeping Stag","Lantern Market","The Starling",
	"Central Square","Honey Loaf","Ink & Quill","Adventurers’ Guild","Starfall Harbour",
	"Orchard Stables","Windmill Farm","Bluebell Hollow","Mossbell","Cairnwatch","Driftlight",
	"Crownmere","Tideglass","Cinderstep","Bellhorn Glade","Ember Camp","Orchard Mine","Tide & Tea","South Quay",
	"Bell Landing","Arch Court","Star Pier","Bellwood Way","Forest Pass","Copper Ascent",
	"High Pass","Old Road","Pier Walk","Foundry Trail","Kingsway","Lantern Causeway","Island Steps","Northern Road"
]
var text := "":
	set(value):
		text = value
		accessibility_name = text
		_width = 0.
		_anchor = 0
		_mark_places()
var line_height := 0.
var page := 0
var pages := 1
var lines:Array[Vector2i] = []
var marks:Array[Vector2i] = []
var _width := 0.
var _px := 0
var _anchor := 0
var _capacity := 1
var _emphasis := 0.

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)

func _mark_places() -> void:
	marks.clear()
	for place:String in PLACES:
		var i := text.find(place)
		while i!=-1:
			marks.append(Vector2i(i,i+place.length()))
			i = text.find(place,i+place.length())
	marks.sort_custom(func(a,b):return a.x<b.x)
	_highlight()

func _highlight() -> void:
	_emphasis = EMPHASIS_TIME
	set_process(not marks.is_empty() and not Settings.reduced_motion and not Settings.high_contrast)
	queue_redraw()

func _process(delta:float) -> void:
	if not is_visible_in_tree():
		return
	_emphasis -= delta
	if _emphasis<=0.:
		set_process(false)
		queue_redraw()

func prepare(width:float,pixels:int) -> float:
	if width!=_width or pixels!=_px:
		_width = width
		_px = pixels
		var font := get_theme_default_font()
		line_height = ceilf(font.get_height(_px))
		var paragraph := TextParagraph.new()
		paragraph.width = width
		paragraph.break_flags = WRAP
		paragraph.add_string(text,font,_px)
		lines.clear()
		for i in paragraph.get_line_count():
			lines.append(paragraph.get_line_range(i))
	return line_height*lines.size()

func fit(count:int) -> void:
	_capacity = maxi(1,count)
	pages = maxi(1,ceili(float(lines.size())/_capacity))
	var line := 0
	while line+1<lines.size() and _anchor>=lines[line].y:
		line += 1
	page = floori(float(line)/_capacity)
	size = Vector2(_width,line_height*mini(_capacity,lines.size()))
	queue_redraw()

func turn(step:int) -> void:
	page = clampi(page+step,0,pages-1)
	_anchor = lines[page*_capacity].x if lines else 0
	_highlight()

func _draw() -> void:
	if lines.is_empty():
		return
	var font := get_theme_default_font()
	var first := page*_capacity
	var count := mini(lines.size()-first,_capacity)
	var y := roundf((size.y-line_height*count)*.5+font.get_ascent(_px))
	for i in count:
		var bounds := lines[first+i]
		var words := text.substr(bounds.x,bounds.y-bounds.x).strip_edges()
		if not words.is_empty():
			var start := text.find(words,bounds.x)
			var end := start+words.length()
			var x := roundf((size.x-_length(font,words))*.5)
			if _emphasis>0.:
				for mark in marks:
					if mark.x>=end:
						break
					if mark.y<=start:
						continue
					if start<mark.x:
						var prefix := text.substr(start,mark.x-start)
						_write(font,prefix,Vector2(x,y),INK)
						x += _length(font,prefix)
					var left := maxi(mark.x,start)
					start = mini(mark.y,end)
					var place := text.substr(left,start-left)
					_write(font,place,Vector2(x,y),EMPHASIS)
					x += _length(font,place)
			_write(font,text.substr(start,end-start),Vector2(x,y),INK)
		y += line_height

func _write(font:Font,words:String,at:Vector2,tint:Color) -> void:
	if words:
		draw_string(font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,_px,tint)

func _length(font:Font,words:String) -> float:
	return font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,_px).x
