extends "controller_oak.gd"
# The original instrument gallops after each map dot. A 45-degree
# bend at full speed can carry the horse past the dot and into a loop.
# Ease the simulated stick during turns. No change to riding physics.
const BEND_DOT := .976
const STICK_ON_BEND := .79

func _steer(v:Vector2) -> void:
	if not v.is_zero_approx() and scene.ride.mounted:
		var speed:Vector3 = scene.actor.velocity
		var heading := Vector2(speed.x,speed.z).normalized()
		if heading.dot(v.rotated(-scene.orbit.yaw))<BEND_DOT:
			v *= STICK_ON_BEND
	super._steer(v)
