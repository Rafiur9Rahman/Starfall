extends RefCounted
## Mounted staff sockets are solved after torso lean and the independent saddle
## twist. Model space already follows the rider's aim, the bank and the leap.
const RIGHT := 0
const LEFT := 1
const DRAKE := 2
const SHAFT_SCALE := .86
const SHORTEN := .335

static func apply(hero) -> void:
	var rider = hero.model
	var rig = hero.fighter.rig
	var torso: Node3D = rider._body
	var f: float = hero.fighter.frame
	var raise: float = rig.pulse(f,22.,45.,97.,121.)
	var thrust: float = rig.pulse(f,62.,74.,79.,94.)
	var bank: float = hero.motion.bank
	var yaw: float = hero.aim_offset

	# Straighten against the forward rush. On the grip side the hood needs
	# extra room to pass the shaft when the rider braces for release.
	var brace := maxf(0.,torso.rotation.x-.25)*.76*raise
	torso.rotation.x -= brace
	torso.rotation.z += .183*raise*maxf(0.,bank)
	rider._head.rotation.x += brace*.62
	var local: Transform3D = torso.global_transform.affine_inverse()*rider.global_transform

	# The left hand clears the outer knee, then draws in and back as that
	# shoulder passes over the Drake's crest. Keep the sleeve on its socket.
	var neck := 1.-smoothstep(.03,.97,absf(angle_difference(-1.405,yaw))) if hero.id==DRAKE else 0.
	var hand := Vector3(.554-.172*neck+.03*maxf(0.,bank),.942+.024*raise,.182-.344*neck+.014*thrust)
	var axis := Vector3(-.022+.205*neck+.089*bank,1.,.171-.301*neck-.047*raise)
	var orient: Basis = local.basis*rig._orient(axis,Vector3(.4,0,1))
	var target := local*hand
	var shoulder: Node3D = rider._arms[LEFT]
	var pivot := Vector3(.233,rider.SHOULDER_Y,0.)
	var reach := Vector3.BACK*.048
	var delta := target-pivot-reach
	reach += delta.normalized()*maxf(0.,delta.length()-.323)
	shoulder.position = pivot+reach.limit_length(.078)
	rig._grasp(target,Vector3(.75,-.83,-.57),orient)
	_mount_staff(rig.weapon)
	rig.weapon.scale = Vector3.ONE*SHAFT_SCALE
	rig.weapon.position += rig.weapon.basis.y*rig.STAFF_SEAT

	# Keep the gathering gesture on the open side of the neck. In repose
	# the palm rests above the front of the saddle.
	var target_palm := Vector3(-.409-.07*thrust,1.035+.134*thrust,.348+.121*thrust)
	var relaxed: Vector3 = rig.score.palm
	relaxed.y += .128*(1.-raise)
	rig._reach(RIGHT,relaxed.lerp(local*target_palm,raise),Vector3(-.74,-.86,-.37))
	rig.palm_gesture.rotation.y -= .5*raise

	# One origin for seal and projectile. Clear the long muzzle, or lift
	# the lower rim over a folded wing and tail during lateral casts.
	if hero.id==DRAKE:
		rig.spell_launch = Vector3(-.98,1.46,2.22)
	else:
		var forward := 1.-smoothstep(.26,1.24,absf(angle_difference(0.,yaw)))
		rig.spell_launch = Vector3(-.954,2.11-.67*forward,1.72)

# Fit each loaner once. Trim the lower shaft and bring its collar and prism
# up by the same amount. All transformations stay on the instance so shared
# cylinder meshes and the crescent's crystal socket remain unchanged.
static func _mount_staff(weapon: Node3D) -> void:
	if weapon.has_meta(&"short_haft"):
		return
	weapon.set_meta(&"short_haft",true)
	for part in weapon.get_children():
		if part.position.y<-.5:
			part.position.y += SHORTEN
		elif part is MeshInstance3D and part.mesh is CylinderMesh and part.mesh.height>1.:
			part.scale.y = 1.-SHORTEN/part.mesh.height
			part.position.y += SHORTEN*.5
