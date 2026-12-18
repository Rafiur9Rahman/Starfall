extends RefCounted
## Waypoints on the existing pavements, in (east, south) metres.
## A visit faces a point of interest. A plain waypoint is just a bend.
class Stop:
	var position: Vector3
	var facing: float
	var seconds: float

	func _init(at: Vector2, towards := Vector2.ZERO, duration := 0.0) -> void:
		position = Vector3(at.x,0,at.y)
		facing = atan2(towards.x-at.x,towards.y-at.y)
		seconds = duration

static func routes() -> Dictionary:
	# Start at different stages of work. No wall clock, calendar or save
	# dependency. The next visit starts when the person physically arrives.
	return {
		"juno": [
			Stop.new(Vector2(62.95,89.65),Vector2(64.1,86.7),7.5),
			Stop.new(Vector2(61,87.1)),
			Stop.new(Vector2(56.85,87.4),Vector2(56.85,88.65),5.5),
			Stop.new(Vector2(60,86.35)),
			Stop.new(Vector2(65,86.5)),
			Stop.new(Vector2(68.55,89.35)),
			Stop.new(Vector2(68.35,94.45),Vector2(67,94.45),6.75),
			Stop.new(Vector2(68.55,89.35)),
			Stop.new(Vector2(65.1,88.35)),
			Stop.new(Vector2(61,88.41)),
			Stop.new(Vector2(61,90.18)) # Tide & Tea doorstep before the next outdoor round
		],
		"kit": [
			Stop.new(Vector2(84.6,-7.8),Vector2(86,-4),3.5),
			Stop.new(Vector2(81.5,-9.6),Vector2(81.5,-11.6),6.5),
			Stop.new(Vector2(87,-6.6)),
			Stop.new(Vector2(94,-7.2)),
			Stop.new(Vector2(96.5,-9.65),Vector2(96.5,-11.6),5.75),
			Stop.new(Vector2(92.4,-5.4)),
			Stop.new(Vector2(88.6,-1.3),Vector2(87,2),8.5),
			Stop.new(Vector2(84.1,-3.8))
		],
		"bram": [
			Stop.new(Vector2(-104,-4.6),Vector2(-102,-4.1),6.25),
			Stop.new(Vector2(-104,-11.2)),
			Stop.new(Vector2(-111.9,-18)),
			Stop.new(Vector2(-113.5,-23.5)),
			Stop.new(Vector2(-111.05,-26),Vector2(-109,-26),8.0),
			Stop.new(Vector2(-113.7,-29)),
			Stop.new(Vector2(-115.2,-32.5),Vector2(-113,-30),4.75),
			Stop.new(Vector2(-114,-26)),
			Stop.new(Vector2(-112,-18)),
			Stop.new(Vector2(-104,-11.2))
		],
		"zella": [
			Stop.new(Vector2(-10,73.35),Vector2(-8.8,69),9.5),
			Stop.new(Vector2(-2.2,75.4)),
			Stop.new(Vector2(-.85,79.6),Vector2(1.8,78),5.25),
			Stop.new(Vector2(-1.4,84.6)),
			Stop.new(Vector2(-2.45,89.2),Vector2(1,91.4),8.5),
			Stop.new(Vector2(-4.8,89.6)),
			Stop.new(Vector2(-10,91.45),Vector2(-11,95),6.0),
			Stop.new(Vector2(-18.1,87.9)),
			Stop.new(Vector2(-19.1,81.7),Vector2(-22,80.2),6.5),
			Stop.new(Vector2(-17.3,76.45))
		],
		"otis": [
			Stop.new(Vector2(-99.7,69),Vector2(-96,71),4.25),
			Stop.new(Vector2(-104.2,73.55)),
			Stop.new(Vector2(-112.55,61)),
			Stop.new(Vector2(-108.65,53.5)),
			Stop.new(Vector2(-98,47)),
			Stop.new(Vector2(-96.6,40.25),Vector2(-97,35),9.5),
			Stop.new(Vector2(-98,47)),
			Stop.new(Vector2(-109,53.25)),
			Stop.new(Vector2(-113,61)),
			Stop.new(Vector2(-109.3,67),Vector2(-113,69),6.25),
			Stop.new(Vector2(-104.2,73.55))
		],
		"lyra": [
			# Pause either side of the museum, not in the new portico.
			Stop.new(Vector2(2.45,-51.2),Vector2(4,-49),8.25),
			Stop.new(Vector2(7.75,-53)),
			Stop.new(Vector2(11.5,-53.6),Vector2(17,-50.7),5.5),
			Stop.new(Vector2(6.7,-51.95)),
			Stop.new(Vector2(0,-48.4)),
			Stop.new(Vector2(-7.2,-49.7),Vector2(-10,-47),7.25),
			Stop.new(Vector2(-5.7,-52.3)),
			Stop.new(Vector2(-2.5,-51.2),Vector2(-2,-54),6.25)
		]
	}
