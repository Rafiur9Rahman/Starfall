extends Control
## A small gold mark on the name tab. Use the profession from the
## conversation, including a guest's private copy of a travelling shift.
const GOLD := Color("ffcf78")
const JOBS := {
	"Courier":"letter", "Coach driver":"wheel", "Grain carrier":"wheat",
	"Smith":"hammer", "Nursery keeper":"sprout", "Shift cook":"cup",
	"Bell keeper":"bell", "Watch keeper":"flag", "Weaver":"thread",
	"Archivist":"book", "Mason":"arch", "Auctioneer":"gavel", "Stagehand":"lantern",
	"Sailmaker":"sail", "Navigator":"compass", "Shepherd":"crook", "Road watch":"flag",
}
var symbol := ""

func identify(title:String,role:String,person:bool) -> void:
	var next := _symbol(title,role) if person else "book"
	if symbol!=next:
		symbol = next
		queue_redraw()

static func _symbol(title:String,role:String) -> String:
	if JOBS.has(role):
		return JOBS[role]
	var words := (title+" "+role).to_lower()
	if "innkeeper" in words:
		return "key"
	if "baker" in words or "loaf" in words or "mill" in words:
		return "wheat"
	if "guild" in words or "book" in words or "quill" in words or "scrivener" in words:
		return "book"
	if "tea" in words or "starling" in words or "meal" in words:
		return "cup"
	return "person"

# Coordinates relative to the middle of a 22-unit badge.
func _stroke(points:PackedVector2Array) -> void:
	draw_polyline(points,GOLD,1.7,true)

func _draw() -> void:
	draw_set_transform(size*.5)
	match symbol:
		"key":
			draw_arc(Vector2(-5,4),4.,0,TAU,24,GOLD,2.,true)
			draw_line(Vector2(-2,1),Vector2(8,-9),GOLD,2.,true)
			for n in [3,7]:
				draw_line(Vector2(n,-n-1),Vector2(n+3,2-n),GOLD,2.,true)
		"wheat":
			draw_line(Vector2(-5,10),Vector2(4,-9),GOLD,1.5,true)
			for i in 3:
				var joint := Vector2(i*2-3,6-i*5)
				for side in [-1,1]:
					draw_line(joint,joint+Vector2(side*5+2,side*2-5),GOLD,2.6,true)
		"book":
			for side in [-1,1]:
				_stroke([Vector2(0,7),Vector2(side*9,5),Vector2(side*9,-8),Vector2(0,-6),Vector2(0,7)])
		"cup":
			draw_arc(Vector2(6,0),4.,-PI*.5,PI*.5,16,GOLD,1.6,true)
			draw_arc(Vector2(-2,-2),7.,0,PI,20,GOLD,1.8,true)
			draw_line(Vector2(-9,-2),Vector2(5,-2),GOLD,1.6,true)
			draw_line(Vector2(-8,8),Vector2(4,8),GOLD,2.,true)
		"letter":
			draw_rect(Rect2(-9,-6,18,13),GOLD,false,1.7,true)
			_stroke([Vector2(-9,-5),Vector2(0,2),Vector2(9,-5)])
		"wheel":
			draw_arc(Vector2.ZERO,8.5,0,TAU,32,GOLD,1.9,true)
			for i in 3:
				var spoke := Vector2.UP.rotated(i*PI/3.)*8.
				draw_line(-spoke,spoke,GOLD,1.4,true)
		"hammer","gavel":
			draw_line(Vector2(-7,8),Vector2(3,-3),GOLD,2.5,true)
			_stroke([Vector2(-3,-6),Vector2(1,-10),Vector2(10,-1),Vector2(6,3),Vector2(-3,-6)])
			if symbol=="gavel":
				draw_line(Vector2(0,8),Vector2(10,8),GOLD,2.,true)
		"sprout":
			for side in [-1,1]:
				var h := 1 if side<0 else -3
				_stroke([Vector2(0,h+5),Vector2(2*side,h),Vector2(9*side,h-4),
						Vector2(7*side,h+2),Vector2(0,h+5)])
			draw_line(Vector2.ZERO,Vector2(0,10),GOLD,1.6,true)
		"bell":
			draw_arc(Vector2(0,-2),6.,PI,TAU,20,GOLD,1.7,true)
			_stroke([Vector2(-6,-2),Vector2(-6,1),Vector2(-9,5),Vector2(9,5),Vector2(6,1),Vector2(6,-2)])
			draw_circle(Vector2(0,8),1.6,GOLD,true,-1,true)
		"flag":
			_stroke([Vector2(-6,10),Vector2(-6,-9),Vector2(9,-5),Vector2(-6,1)])
		"thread":
			for y in [-8,8]:
				draw_line(Vector2(-8,y),Vector2(8,y),GOLD,2.,true)
			draw_rect(Rect2(-5,-8,10,16),GOLD,false,1.5,true)
			for y in [-1,4]:
				draw_line(Vector2(-5,y),Vector2(5,y-4),GOLD,1.6,true)
		"arch":
			for r in [4.,9.]:
				draw_arc(Vector2(0,1),r,PI,TAU,24,GOLD,1.7,true)
				for x in [-r,r]:
					draw_line(Vector2(x,1),Vector2(x,9),GOLD,1.7,true)
			draw_line(Vector2(0,-8),Vector2(0,-3),GOLD,1.6,true)
		"lantern":
			draw_arc(Vector2(0,-5),4.,PI,TAU,16,GOLD,1.6,true)
			draw_line(Vector2(-9,-5),Vector2(9,-5),GOLD,2.,true)
			_stroke([Vector2(-7,-5),Vector2(-5,8),Vector2(5,8),Vector2(7,-5)])
			draw_circle(Vector2(0,2),2.3,GOLD,true,-1,true)
		"sail":
			_stroke([Vector2(-3,3),Vector2(-3,-9),Vector2(8,3),Vector2(-3,3)])
			_stroke([Vector2(-10,5),Vector2(-6,8),Vector2(6,8),Vector2(10,5)])
		"compass":
			draw_arc(Vector2.ZERO,8.5,0,TAU,32,GOLD,1.6,true)
			_stroke([Vector2(-5,5),Vector2(-2,-2),Vector2(5,-5),Vector2(2,2),Vector2(-5,5)])
		"crook":
			draw_arc(Vector2(-1,-4),5.,0,-PI*1.5,24,GOLD,2.,true)
			draw_line(Vector2(4,-4),Vector2(4,10),GOLD,2.,true)
		_:
			draw_arc(Vector2(0,-4),4.8,0,TAU,20,GOLD,1.8,true)
			draw_arc(Vector2(0,10),8.,PI,TAU,20,GOLD,1.8,true)
