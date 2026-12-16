extends MarginContainer
## Resolution-independent brass trim. Margins belong to each scene, so content
## and text can grow without stretching the corners or the engraved stars.

const OUTLINE := Color("#100a1c")
const SHADOW := Color("#0d071994")
const WALNUT := Color("#59332d")
const BRASS := Color("#cb9957")
const GILT := Color("#ffda86")
const ENGRAVING := Color("#795045")
const PLUM := Color("#1e152bf9")
const PAGE := Color("#f4dfb5")
const PAGE_SHADOW := Color("#c19362")
const CORNER := 8.0
const SHADOW_DROP := 3.0
const OUTER_INSET := 2.0
const SURFACE_INSET := 4.0
const INNER_INSET := 8.0
const STAR_INSET := 18.0
const STAR_RADIUS := 7.0

@export var parchment := false
@export var stars := false

func _draw() -> void:
	if size.x <= CORNER * 2 or size.y <= CORNER * 2:
		return
	var bounds := Rect2(Vector2.ZERO, size)
	_plate(Rect2(Vector2.DOWN * SHADOW_DROP, size), CORNER, SHADOW)
	_plate(bounds, CORNER, OUTLINE)
	_plate(bounds.grow(-OUTER_INSET), CORNER - OUTER_INSET, BRASS)
	_plate(bounds.grow(-OUTER_INSET - 1), CORNER - OUTER_INSET, WALNUT)
	_plate(bounds.grow(-SURFACE_INSET), CORNER - SURFACE_INSET, PAGE_SHADOW if parchment else PLUM)
	if parchment:
		_plate(bounds.grow(-INNER_INSET + 1), CORNER, ENGRAVING)
		_plate(bounds.grow(-INNER_INSET), CORNER, PAGE)
	# Short polished corners leave the long edges a quieter burnished brass.
	for x in [CORNER, size.x - CORNER * 3]:
		draw_rect(Rect2(x, OUTER_INSET, CORNER * 2, 1), GILT)
	if stars:
		var mid_y := floorf(size.y * 0.5)
		for x in [STAR_INSET, size.x - STAR_INSET]:
			_star(Vector2(x, mid_y))

func _plate(box: Rect2, cut: float, colour: Color) -> void:
	var a := box.position
	var b := box.end
	draw_colored_polygon(PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y),
		Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
		Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut),
	]), colour)

func _star(centre: Vector2) -> void:
	var points := PackedVector2Array()
	for corner in 4:
		var axis := Vector2.RIGHT.rotated(corner * TAU / 4)
		points.append(centre + axis * STAR_RADIUS)
		points.append(centre + (axis - axis.orthogonal()) * STAR_RADIUS * 0.25)
	draw_colored_polygon(points, GILT)
