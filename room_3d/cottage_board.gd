extends Control
## A small floor plan stays north-up while the camera stays where the
## player put it. Mouse clicks and D-pad moves share one half-metre grid.
const Plan := preload("res://room_3d/cottage_plan.gd")
const UNIT := 32.
const CREAM := Color("ffe8c9")
const TEAL := Color("82ead4")
const ROSE := Color("ff817a")
var layout := {}
var current := ""
var trial := []
var people := []
var problem := ""
var font := preload("res://data/theme/shop_serif.tres")

func pick(local: Vector2) -> Vector2i:
	return Vector2i(((local-size*.5)/(Plan.STEP*UNIT)).round())

func _place(box: Rect2) -> Rect2:
	return Rect2(size*.5+box.position*UNIT,box.size*UNIT)

func _caption(at: Vector2, text: String, width: float) -> void:
	draw_string(font,at+Vector2(-width*.5,5.),text,HORIZONTAL_ALIGNMENT_CENTER,width,14,CREAM)

func _draw() -> void:
	var space := Rect2(Vector2.ZERO,size)
	draw_rect(space,Color("423443"))
	for path in [Plan.AISLE,Plan.BEDSIDE,Plan.MANTEL]:
		draw_rect(_place(path),Color("30273c"))
	for x in range(-Plan.LIMIT.x,Plan.LIMIT.x+1):
		for z in range(-Plan.LIMIT.y,Plan.LIMIT.y+1):
			draw_circle(size*.5+Vector2(x,z)*UNIT*Plan.STEP,1.,Color("b49aa577"))
	draw_rect(space,Color("ad8263"),false,3)
	for data in [[Plan.BED,Plan.BED_SIZE,"Bed"],[Plan.STOVE,Plan.STOVE_SIZE,"Fire"]]:
		var p := Vector2(data[0].x,data[0].z)
		var v := Vector2(data[1].x,data[1].z)
		var shape := _place(Rect2(p-v*.5,v))
		draw_rect(shape,Color("805867"))
		_caption(shape.get_center(),data[2],shape.size.x)
	var mat := Vector2(size.x*.5,size.y)
	draw_line(mat-Vector2(30,0),mat+Vector2(30,0),TEAL,4)
	_caption(mat-Vector2(0,15),"Door",60)
	for item in layout:
		if item!=current:
			_piece(item,layout[item],false)
	if current:
		_piece(current,trial,true)
	for person: Vector2 in people:
		var dot := size*.5+person*UNIT
		draw_circle(dot,5.5,Color("1b172c"))
		draw_circle(dot,3.5,CREAM)

func _piece(item: String, cell: Array, selected: bool) -> void:
	var shape := _place(Plan.footprint(item,cell))
	var tint := (ROSE if problem else TEAL) if selected else Color("e9b77b")
	draw_rect(shape,Color(tint,.65 if selected else .33))
	draw_rect(shape,tint,false,2.5 if selected else 1.5)
	var p := shape.get_center()
	var forward := Vector2.DOWN.rotated(-Plan.yaw(cell))
	var tip: Vector2 = p+forward*Plan.PIECES[item].size.z*UNIT*.5
	draw_line(tip-forward.orthogonal()*6,tip+forward.orthogonal()*6,tint,4.)
	if item=="fern" or item=="light":
		draw_circle(p,6,tint)
	elif item in Plan.SEATS:
		draw_line(p-forward*9-forward.orthogonal()*8,p-forward*9+forward.orthogonal()*8,tint,3)
