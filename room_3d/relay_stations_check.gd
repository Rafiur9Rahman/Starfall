extends RefCounted
## The headless host sweep and the live four-peer relay use the same
## four surveyed pitches, each out of reach of the others.
const Paths := preload("res://room_3d/life_paths.gd")
const SURVEY := [[3,.17],[3,.76],[4,.24],[4,.86]]
const VIEWS := [0,2,1,2]
const SHOULDER := 3.32
const START_HOUR := 9.9

static func station(i:int,lines:Paths) -> Vector3:
	var walk := Paths.Clock.new()
	var id := Paths.link(SURVEY[i][0])
	walk.depart(lines.surveys[id],0.,Paths.Plan.H)
	var m:float = walk.length*SURVEY[i][1]
	var p := walk.position_at(m)
	var side := p.direction_to(walk.position_at(m+1.)).cross(Vector3.UP).normalized()
	var at := p+side*SHOULDER
	at.y = Paths.Layout.street_y(at)
	return at
