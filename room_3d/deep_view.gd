extends RefCounted
## One camera. An occupied floor on a remote machine never builds a second
## environment on the host. Hide the street exactly as an interior does.
const Props := preload("res://room_3d/deep_fixtures.gd")
const Floor := Props.Floor
const Map := Props.Map
const Stone := Props.Stone
const Unit := Floor.Unit
const Mode := Unit.Mode
const Pose := preload("res://room_3d/wild_pose.gd")
const Views := preload("res://room_3d/wild_views.gd")
const Terrain := preload("res://room_3d/kingdom.gd")
const AUDIO := preload("res://room_3d/audio/bell.res")
const DRUM := preload("res://room_3d/audio/drum.res")
const DARK := Color("19162c")
const LANTERN := Color("ffb967")
const SHINE := Color("f8dd80")
const CHARGE := Color("ff685d")
const LODE_SPARKS := 5
const LODE_FLARE := 2.1
const SCENE_RANGE := 55.
const SIGN_HEIGHT := 2.36
const SIGN_WIDTH := 2.02
const SIGN_PIXEL := .0056
const LIGHT_COUNT := 4
const LIGHT_RANGE := 8.6
const SEARCH := 17.
const LIFT_DEPTH := 4.5
const ARCH_CLEARANCE := 1.98
const TOP_CLEARANCE := 3.89
const FOCUS := 1.14
const CUT_MARGIN := .28
const BELL_TIME := 1.26
const LID_TIME := .46
const HIDE := -1
const ECHO_H := .096
const ABYSS_LIGHT := .53
enum Step { ARCH, PAVING, RAIL, GATE, HOME, WEST, EAST, CHEST, CHAIN, LEFT, RIGHT, KEEPER, READY }
const REVEAL := .16
var step := Step.READY
var batch_us := 0
var heaviest_us := 0
var key := HIDE
var game
var floor_view:Floor
var root:Node3D
var invitation:Node3D
const STAR_HEIGHT := 1.67
const STAR_FLOAT := .085
const STAR_TURN := .74
const STAR_HIDE := .92
var mason:Stone
var deck:Node3D
var gates:Node3D
var cage:Node3D
var bells:Array[Node3D] = []
var cache:Node3D
var escape:Node3D
var stairs:Node3D
var poses:Array[Pose] = []
var cues:Array[Node3D] = []
var modes := []
var markers:Array[Node3D] = []
const ECHO_SHADER := preload("res://room_3d/deep_echo.gdshader")
const BORDER := .23
var echo:MeshInstance3D
var warning:ShaderMaterial
var lamps:Array[OmniLight3D] = []
var sources := []
var notice := preload("res://room_3d/deep_notice.gd").new()
var visitors := preload("res://room_3d/deep_troupe.gd").new()
var forge := Props.new()
var listener:AudioStreamPlayer
var wash:Environment
var previous_environment:Environment
var entrance:Node3D
var entrance_site := HIDE
var previous_lit := HIDE
var swings := [0.,0.]
var last_clear := false
var gate_weight := 0.
var lid_weight := 0.
var time := 0.

func _signal(audio:AudioStream,pitch:=1.) -> void:
	if game.effects<=0 or AudioServer.get_driver_name()=="Dummy":
		return
	if not is_instance_valid(listener):
		listener = AudioStreamPlayer.new()
		listener.bus = &"SFX"
		listener.volume_db = -11.
		game.add_child(listener)
	listener.stream = audio
	listener.pitch_scale = pitch
	listener.play()

func _verge(site:int) -> void:
	if entrance_site==site:
		return
	if is_instance_valid(entrance):
		entrance.queue_free()
	entrance_site = site
	if site<0:
		return
	entrance = game.kit.group(game.town,"Sinkhole",Terrain.ground(Map.arch(site)))
	# The arch is on the far side of the usable verge, leaving the old way open.
	var glade:bool = Map.Sites.KIND[site]==Map.Sites.GLADE
	entrance.rotation.y = 0. if glade else PI*.5
	forge.paint(game,site)
	forge.entrance(entrance)
	# The third-person camera crops a floating tag against the clock.
	# Set the lettering into the arch so the entrance reads as a single sign.
	var title:Label3D = game.town._text(entrance,Map.TITLES[site],Vector3(0,SIGN_HEIGHT,.185),SIGN_PIXEL,false)
	var width:float = title.font.get_string_size(title.text,HORIZONTAL_ALIGNMENT_LEFT,-1,title.font_size).x
	title.pixel_size = minf(SIGN_PIXEL,SIGN_WIDTH/width)
	title.outline_size = 6
	title.modulate = Map.PAINT[site].lightened(.42)
	entrance.reset_physics_interpolation()

func _environment() -> void:
	wash = Environment.new()
	wash.background_mode = Environment.BG_COLOR
	var area := floor_view.map.site
	wash.background_color = DARK.lerp(Stone.Relics.AIR[area],.21)
	wash.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	wash.ambient_light_color = Color("b7b9f9").lerp(Stone.Relics.DYE[area].lightened(.5),.44)
	wash.ambient_light_energy = ABYSS_LIGHT
	wash.fog_enabled = true
	wash.fog_light_color = Stone.Relics.AIR[area]
	wash.fog_light_energy = .77
	wash.fog_density = .016
	wash.fog_sky_affect = .7
	game.orbit.lens.environment = wash
	var moon := DirectionalLight3D.new()
	root.add_child(moon)
	moon.rotation_degrees = Vector3(-52,-121,0)
	moon.light_energy = .64
	moon.light_color = Color("e6ddff")
	moon.shadow_enabled = true
	moon.shadow_normal_bias = .56
	moon.shadow_opacity = .81
	moon.directional_shadow_max_distance = 28.
	for i in LIGHT_COUNT:
		var lamp := OmniLight3D.new()
		lamp.omni_range = LIGHT_RANGE
		lamp.omni_attenuation = 1.1
		lamp.light_specular = .52
		lamp.light_energy = 1.9
		root.add_child(lamp)
		lamps.append(lamp)

func _lighting(p:Vector2) -> void:
	var choices := []
	for i in sources.size():
		var source:Vector2 = sources[i][0]
		var dist := source.distance_squared_to(p)
		if dist<SEARCH*SEARCH:
			choices.append(Vector2(dist,i))
	choices.sort()
	for i in LIGHT_COUNT:
		var lamp := lamps[i]
		lamp.visible = i<choices.size()
		if lamp.visible:
			var choice:Array = sources[int(choices[i].y)]
			lamp.position = Floor.plane(choice[0],choice[2])
			lamp.light_color = choice[1]
			lamp.light_energy = 1.79*(1.-smoothstep(SEARCH*.54,SEARCH,sqrt(choices[i].x)))

func _altar(where:Vector2,i:int) -> void:
	var under := Floor.plane(where,.055)
	var ring:Node3D = game.kit.group(root,"Ward",under)
	var pigment:Color = forge.hue if i!=Map.GUARD else LANTERN
	forge.circle(ring,Vector3.ZERO,1.22 if i!=Map.GUARD else 1.88,.06,game.kit.mat(pigment,0.,.5))
	game.kit.star(ring,Vector3.UP*.018,.86,pigment,6).rotation.x = -PI*.5
	game.kit.batch_town(ring)
	sources.append([where,pigment,3.75])

# Keep the centre free to walk through, even after a victory.
func _invitation() -> void:
	invitation = game.kit.group(root,"KeeperStar",Floor.plane(Map.ALTAR,STAR_HEIGHT))
	var rim = game.kit.mat(SHINE,.35,.45)
	var gem = game.kit.mat(forge.hue,0.,.95)
	forge._jewel(invitation,Vector3.ZERO,.38,gem)
	for side in [-1.,1.]:
		var tip:Vector3 = Vector3.UP*side*.69
		forge._jewel(invitation,tip,.115,rim)
		for sign_x in [-1.,1.]:
			game.kit.rod(invitation,tip*.84,Vector3.RIGHT*sign_x*.365,.025,rim)
		forge._jewel(invitation,Vector3.RIGHT*.58*side,.077,gem)
	var hoop:Node3D = game.kit.group(invitation,"Halo",Vector3.ZERO)
	forge.circle(hoop,Vector3.ZERO,.47,.029,rim)
	hoop.rotation.x = PI*.5
	game.kit.batch_town(invitation)

func _foe(i:int) -> void:
	var u := floor_view.enemies[i]
	var model:Node3D = game.training.field.wildlife.views.templates[u.kind].duplicate(0)
	root.add_child(model)
	var pose := Pose.new()
	pose.build(model,i)
	pose.flat_floor = true
	pose.size = Floor.scale_for(i)
	poses.append(pose)
	modes.append(u.mode)
	var k:Props.Kit = game.kit
	var crown := k.group(pose.head,"Lode")
	var ram := u.kind==Map.Sites.GLADE
	crown.position = Vector3(0,.26,.04) if ram else Vector3(0,.34,.01)
	if i==Map.GUARD:
		k.cyl(crown,Vector3.ZERO,.213,.23,.131,Stone.METAL,10)
		for j in 7:
			var a := TAU*j/7.
			var at := Vector3(sin(a),0,cos(a))*.19
			k.cyl(crown,at+Vector3.UP*.151,.088,0.,.31,SHINE,4)
		forge._jewel(crown,Vector3(0,.37,0),.156,forge.ember)
	else:
		forge._jewel(crown,Vector3.UP*.1,.13,forge.glow)
	k.batch_town(crown)
	if i==Map.GUARD:
		# On wind-up the crown sheds cinders. It follows the keeper's
		# head, so nothing stamps the exact melee arc onto the ground.
		var sparks := k.group(pose.head,"Cinders",crown.position+Vector3.UP*.37)
		var glint := k.mat(LANTERN,0.,LODE_FLARE)
		for j in LODE_SPARKS:
			var turn := TAU*j/LODE_SPARKS
			var at := Vector3(cos(turn)*.26,.13*sin(turn*2.),sin(turn)*.26)
			forge._jewel(sparks,at,.085,glint)
		k.batch_town(sparks)
		sparks.hide()
		cues.append(sparks)
		return
	var cone := k.group(root,"StrikeArc")
	var hot := k.mat(CHARGE,0.,.86)
	var a := acos(Floor.FRONT)
	var reach:float = Unit.REACH[u.kind]
	forge.circle(cone,Vector3.ZERO,reach,.082,hot,14,-a,a)
	for side in [-1.,1.]:
		k.rod(cone,Vector3.ZERO,Vector3.BACK.rotated(Vector3.UP,a*side)*reach,.033,hot,6)
	k.batch_town(cone)
	cone.hide()
	cues.append(cone)

func _pulse() -> void:
	var bounds:Vector2 = Floor.BOUNDS[floor_view.pattern]
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*2.*(bounds.x+BORDER)
	warning = ShaderMaterial.new()
	warning.shader = ECHO_SHADER
	warning.set_shader_parameter(&"extent",bounds)
	warning.set_shader_parameter(&"cross_zone",floor_view.pattern==Floor.Pattern.CROSS)
	echo = MeshInstance3D.new()
	echo.name = "KeeperEcho"
	echo.mesh = plane
	echo.material_override = warning
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	echo.hide()
	root.add_child(echo)

func _in(level:Floor) -> void:
	key = level.map.key
	floor_view = level
	batch_us = 0
	heaviest_us = 0
	step = Step.ARCH
	game.hud.cover()
	_signal(AUDIO,.8)
	previous_environment = game.orbit.lens.environment
	root = game.kit.group(level.root,"Underways")

func ready() -> bool:
	return key>=0 and step==Step.READY

# Build one visible set per presentation tick. Physics and input never await
# the fade. The only spawn is the safe landing, away from the gate and wings.
# Changing floors can cancel this sequence at any point.
func _assemble() -> void:
	var m := floor_view.map
	match step:
		Step.ARCH:
			game.town.visible = false
			_environment()
			forge.paint(game,m.site)
		Step.PAVING:
			deck = game.kit.group(root,"Basalt")
			mason = Stone.new()
			mason.begin(game,m,deck)
		Step.RAIL:
			mason.finish()
			mason = null
		Step.GATE:
			gates = forge.gate(root)
			cage = gates.get_node("Bars")
		Step.HOME:
			markers.append(forge.lift(root,Map.HOME,true))
			if m.level>1:
				markers.append(forge.lift(root,game.depths.UP,true,true))
		Step.WEST,Step.EAST:
			var i := step-Step.WEST
			var bell := forge.bell(root,m.bells[i],i)
			bell.rotation.y = PI*.5 if i==0 else -PI*.5
			bells.append(bell)
			sources.append([m.bells[i],forge.hue,2.25])
		Step.CHEST:
			cache = forge.chest(root)
			escape = forge.lift(root,Map.HOIST,true)
		Step.CHAIN:
			stairs = forge.lift(root,Map.DOWN,false)
			sources.append_array([[Map.ENTRY,LANTERN,2.95],[Map.CACHE,LANTERN,1.9],[Map.DOWN,forge.hue,2.8],
				[Vector2(0,14),forge.hue,3.35],[Vector2(0,1),LANTERN,3.02],[Vector2(0,Map.DOOR_Z+1.),LANTERN,2.55]])
			_pulse()
		Step.LEFT,Step.RIGHT,Step.KEEPER:
			var i := step-Step.LEFT
			_altar(m.nests[i],i)
			_foe(i)
	step += 1
	if ready():
		previous_lit = game.depths.book.lit(key)
		last_clear = not game.depths.book.at_front(key)
		gate_weight = 1. if previous_lit==Map.SEALS else 0.
		lid_weight = 0.
		swings.fill(0.)
		root.reset_physics_interpolation()
		game.hud.reveal(REVEAL)

func _out(next:int) -> void:
	if next<0:
		game.hud.reveal(REVEAL)
	visitors.clear()
	if is_instance_valid(root):
		root.queue_free()
	if game.orbit.lens.environment==wash:
		game.orbit.lens.environment = previous_environment
	game.town.visible = game.outside and next<0
	key = HIDE
	floor_view = null
	mason = null
	step = Step.READY
	root = null
	invitation = null
	bells.clear()
	poses.clear()
	cues.clear()
	modes.clear()
	markers.clear()
	lamps.clear()
	sources.clear()

func _tell(dt:float,reduced:bool) -> void:
	for i in Map.FOES:
		var unit := floor_view.enemies[i]
		var pose := poses[i]
		var cue := cues[i]
		if not unit.hp and unit.clock>=Unit.VANISH:
			pose.root.hide()
			cue.hide()
			continue
		pose.pose(unit,dt,reduced,1.)
		cue.visible = unit.hp>0 and unit.mode==Mode.WINDUP
		if cue.visible and i==Map.GUARD:
			var heat := 1. if reduced else smoothstep(0.,1.,unit.clock/Unit.WINDUP[unit.kind])
			cue.scale = Vector3.ONE*(.75+heat*.64)
			cue.rotation.y = heat*PI*.46
		elif cue.visible:
			cue.position = Floor.plane(unit.point,.087)
			cue.rotation.y = atan2(unit.heading.x,unit.heading.y)
		if unit.mode!=modes[i]:
			modes[i] = unit.mode
			if unit.mode==Mode.WINDUP:
				_signal(Views.STRIKE[unit.kind],.92)
	if floor_view.echo_at>0.:
		var mark := floor_view.echo_point
		if not echo.visible:
			_signal(DRUM,.75)
		if not echo.visible or echo.position!=Floor.plane(mark,ECHO_H):
			var vault := floor_view.map.rooms[Map.GUARD]
			var lo := Vector2(vault.position*Map.TILE)-mark
			var hi := Vector2(vault.end*Map.TILE)-mark
			warning.set_shader_parameter(&"clip_rect",Vector4(lo.x,lo.y,hi.x,hi.y))
		echo.position = Floor.plane(mark,ECHO_H)
		if not echo.visible:
			echo.reset_physics_interpolation()
		echo.show()
		warning.set_shader_parameter(&"remaining",.68 if reduced else floor_view.echo_at/Floor.TELL)
	else:
		echo.hide()

func _seals(dt:float,reduced:bool) -> void:
	var lit:int = game.depths.book.lit(key)
	for i in Map.GUARD:
		var bit := 1<<i
		if (lit&bit) and not (previous_lit&bit):
			swings[i] = BELL_TIME
			_signal(AUDIO,.92+i*.32)
		swings[i] = maxf(0.,swings[i]-dt)
		bells[i].get_node("Rung").visible = bool(lit&bit)
		bells[i].get_node("Bronze").rotation.z = 0. if reduced else .43*sin(swings[i]*14.8)*swings[i]/BELL_TIME
		cage.get_node("Seal"+str(i)).visible = bool(lit&bit)
	var open := lit==Map.SEALS
	previous_lit = lit
	gate_weight = move_toward(gate_weight,float(open),1. if reduced else dt*1.38)
	cage.position.y = -LIFT_DEPTH*smoothstep(0.,1.,gate_weight)
	cage.visible = gate_weight<1.
	var clear:bool = not game.depths.book.at_front(key)
	if clear and not invitation and game.depths.challenge(key)>=0:
		_invitation()
	if invitation:
		var p := floor_view.map.from_here(game.actor.position)
		invitation.visible = p.distance_to(Map.ALTAR)>STAR_HIDE
		invitation.rotation.y = 0. if reduced else time*STAR_TURN
		invitation.position.y = STAR_HEIGHT if reduced else STAR_HEIGHT+STAR_FLOAT*sin(time*2.)
	cache.visible = clear
	stairs.visible = clear and floor_view.map.level<Map.MAX_DEPTH
	escape.visible = clear
	stairs.get_meta("plate").visible = stairs.visible
	escape.get_meta("plate").visible = clear
	if clear and not last_clear:
		_signal(AUDIO,1.43)
	last_clear = clear
	var waiting:bool = clear and not game.story.finds.held.is_empty()
	lid_weight = move_toward(lid_weight,float(waiting),1. if reduced else dt/LID_TIME)
	cache.get_node("Lid").rotation.x = -lid_weight*1.51
	cache.get_node("Treasure").visible = waiting

func _cut(arch:Node3D,eye:Vector3,ray:Vector3,length_sq:float,radius:=ARCH_CLEARANCE,top:=TOP_CLEARANCE) -> void:
	var v := arch.global_position-eye
	var along := Vector2(v.x,v.z).dot(Vector2(ray.x,ray.z))/length_sq
	if along<0. or along>=1.:
		arch.visible = true
		return
	var offset := ray*along-v
	var slack := 0. if arch.visible else CUT_MARGIN
	arch.visible = offset.y>top+slack or Vector2(offset.x,offset.z).length()>radius+slack

func _sight() -> void:
	var eye:Vector3 = game.actor.position+Vector3.UP*FOCUS
	var ray:Vector3 = game.orbit.lens.global_position-eye
	var length_sq := maxf(.01,ray.x*ray.x+ray.z*ray.z)
	for arch in markers:
		_cut(arch,eye,ray,length_sq)
	for bell in bells:
		_cut(bell,eye,ray,length_sq)
	if last_clear:
		_cut(cache,eye,ray,length_sq,1.26,1.96)
		_cut(escape,eye,ray,length_sq)
		if floor_view.map.level<Map.MAX_DEPTH:
			_cut(stairs,eye,ray,length_sq)

func frame(room,dt:float) -> void:
	if not game:
		game = room
	var address:int = game.depths.local()
	if key>=0 and (key!=address or not is_instance_valid(root) or game.depths.active.get(key)!=floor_view):
		_out(address)
	notice.frame(room,dt,address<0 and game.outside)
	if address<0 and game.outside:
		var p := Map.feet(game.actor.position)
		var site := HIDE
		for i in Map.COUNT:
			if game.depths.book.shafts[i].floor and p.distance_squared_to(Map.mouth(i))<SCENE_RANGE*SCENE_RANGE:
				site = i
				break
		_verge(site)
	else:
		_verge(HIDE)
	if address>=0 and key!=address and game.depths.active.has(address):
		_in(game.depths.active[address])
	if key<0:
		return
	if not ready():
		var start_us := Time.get_ticks_usec()
		_assemble()
		var spent := Time.get_ticks_usec()-start_us
		batch_us += spent
		heaviest_us = maxi(heaviest_us,spent)
		if not ready():
			return
		root.set_meta("build_us",batch_us)
		root.set_meta("peak_us",heaviest_us)
	var reduced:bool = Settings.reduced_motion
	time += dt
	var here := floor_view.map.from_here(game.actor.position)
	visitors.frame(game,root,floor_view.company,here,dt)
	_lighting(here)
	_seals(dt,reduced)
	_sight()
	_tell(dt,reduced)
