extends RefCounted
## A signpost on the compass when the player leaves the capital without
## a destination. Cache the result by distance instead of scanning every frame.
const Region := preload("res://room_3d/kingdom.gd")
const Sites := Region.Sites
const Road := Region.Road
const Stops := preload("res://room_3d/wayside.gd")
const UPDATE_STEP := 1.2
const SHOULDER := 1.9
const WARNING_MARGIN := .85
const SAFE_START := Region.ROAD_RADIUS+WARNING_MARGIN
const TIP := "Choose a stop on the atlas"
var _last := Vector2.INF
var _district := ""
var title := ""
var caption := ""
var danger := false

func locate(at:Vector2,district:String) -> void:
	if _district==district and _last.distance_squared_to(at)<UPDATE_STEP*UPDATE_STEP:
		return
	_last = at
	_district = district
	title = district
	caption = TIP
	danger = false
	for site in Sites.COUNT:
		var trail:Array = Sites.PATHS[site]
		if at.distance_squared_to(trail[0])<SAFE_START*SAFE_START:
			continue
		if _along(at,trail,Sites.TRACK_WIDTH*.5+WARNING_MARGIN):
			title = Sites.TITLES[site]
			caption = Sites.WARNINGS[Sites.KIND[site]]
			danger = true
			return
	if district in Region.LANDINGS:
		caption = Region.LANDINGS[district]
		return
	if Region.outer(at):
		var stop := Stops.nearby(at)
		if stop>=0:
			title = Stops.STOPS[stop]
			caption = "Bench   ·   Mountain lookout" if Stops.SPECS[stop].w==Stops.ALPINE else "Bench   ·   Pick fruit by the trees"
			return
		for i in Region.HIGHWAYS.size():
			if _along(at,Region.HIGHWAYS[i],Region.ROAD_RADIUS+SHOULDER):
				title = Region.MILE_NAMES[i]
				caption = "%s   ·   %s"%Region.ENDPOINTS[i]
				return
	elif at.y<=Road.STILE.y:
		caption = "Mill and village oven" if district==Road.VILLAGE_TITLE else Road.VILLAGE_TITLE
	elif district=="Three Ways":
		caption = "Cinderstep   ·   Crownmere"
	elif at.y<=Road.MOUTH.y:
		caption = "Starfall   ·   Suncrest"

func _along(at:Vector2,path:Array,width:float) -> bool:
	for i in range(1,path.size()):
		var a:Vector2 = path[i-1]
		var b:Vector2 = path[i]
		if Rect2(a,b-a).abs().grow(width).has_point(at) and \
				at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,a,b))<=width*width:
			return true
	return false
