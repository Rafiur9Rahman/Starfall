extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## Ripplefin throws water at three distinct points. The takeoff and landing
## stay at sea level. The second stroke kicks a free-standing crest out of
## the air. All three share the workshop's transparent triangle batch.
const R = preload("res://room_3d/expeditions/bay/roster.gd")
const UP := Vector3.UP
const SIDES := [-1.,1.]
const GOLD := Color("ffb73a")
const SUN := Color("ffe980")
const CREAM := Color("fffad5")
const WHITE := Color("edfffa")
const FOAM := Color("94fff5")
const CYAN := Color("30ddf3")
const SEA := Color("058abf")
const HEAT := Color("ff7539")
const SAMPLES := 24
const SURFACE := .058
var first_at := Vector3.ZERO
var first_dir := Vector3.BACK
var first_age := 10.
var crest_at := Vector3.ZERO
var crest_dir := Vector3.BACK
var crest_age := 10.
var splash_at := Vector3.ZERO
var splash_dir := Vector3.BACK
var splash_age := 10.
var first_tidal := false
var crest_gold := false
var splash_gold := false
var seen_jump := 0
var head := 0
var count := 0
var clock := .0
var points := PackedVector3Array()
var times := PackedFloat32Array()
var fire := PackedByteArray()

func _init() -> void:
	points.resize(SAMPLES*2)
	times.resize(SAMPLES)
	fire.resize(SAMPLES)

func reset() -> void:
	first_age = 10.
	crest_age = 10.
	splash_age = 10.
	first_tidal = false
	crest_gold = false
	splash_gold = false
	seen_jump = 0
	head = 0
	count = 0
	clock = .0

func launch(hero) -> void:
	crest_gold = hero.sun_armed
	crest_at = hero.position
	crest_dir = hero.motion.heading_dir
	crest_age = 0.
	seen_jump = hero.motion.jumps

func land(hero) -> void:
	splash_gold = hero.sun_armed
	splash_at = R.flat(hero.position)+UP*SURFACE
	splash_dir = hero.motion.heading_dir
	splash_age = 0.

func tick(hero,dt: float) -> void:
	var fx = hero.g.fx
	if not fx.enabled:
		return
	var m = hero.motion
	var jumping: bool = m.state==m.State.LEAP
	if jumping and seen_jump!=m.jumps and not m.double:
		first_tidal = m.tidal
		first_age = .0
		first_at = R.flat(hero.position)+UP*SURFACE
		first_dir = m.heading_dir
		seen_jump = m.jumps
		count = 0
	clock += dt
	if jumping:
		var fish = hero.creatures[0]
		points[head*2] = fish.fin_tip(0)
		points[head*2+1] = fish.fin_tip(1)
		times[head] = clock
		fire[head] = 1 if m.double and crest_gold else 0
		head = (head+1)%SAMPLES
		count = mini(count+1,SAMPLES)
	if count>0:
		_trails(fx)
	if first_age<.48:
		first_age += dt
		_crown(fx,first_at,first_dir,first_age,false)
	if crest_age<.75:
		crest_age += dt
		_spring(fx,crest_age)
	if splash_age<.91:
		splash_age += dt
		_crown(fx,splash_at,splash_dir,splash_age,true)
		var limit: float = hero.BLAST_RADIUS if splash_gold else 3.2
		_roller(fx,splash_age,hero.foam.radius_at(limit,splash_age))

# Short ribbons break up into separate falling beads. History wraps in
# place so that banking and changing direction still leave a smooth arc.
func _trails(fx) -> void:
	var life := .20 if TrialPrefs.reduced_motion else .34
	var before := Vector3.ZERO
	for j in 2:
		for i in count:
			var slot := (head+SAMPLES-1-i)%SAMPLES
			var age := clock-times[slot]
			if age>life:
				count = i
				break
			var hot := fire[slot]!=0
			var q := age/life
			var fade := (1.-q)*(1. if hot else .76)
			var p := points[slot*2+j]
			var outward := p-points[slot*2+1-j]
			p += outward*.092*q*q-UP*(age*age*6.65)
			if i>0:
				var pigment := SUN.lerp(GOLD,q) if hot else FOAM
				if hot:
					fx.line(before,p,.213*fade,Color(HEAT,.54*fade))
				fx.line(before,p,.098*fade,Color(pigment,fade))
				if slot%4==0:
					var drop := p-UP*(.045+.23*q)+outward*(.014*q)
					fx.glyph(drop,.085*fade,Color(CREAM if hot else WHITE,fade))
			elif hot:
				fx.glow(p,.33,Color(GOLD,.48*fade))
			before = p

# A low golden crescent cups the belly at the instant of the second
# stroke. Its two lips peel outward, curl, then fall away independently.
func _spring(fx,age: float) -> void:
	var u := clampf(age/.75,0.,1.)
	var show := 1.-smoothstep(.28,.91,u)
	var fan := 1.-pow(1.-minf(1.,age/.47),2.)
	var reach := (1.04+2.91*fan)*(1. if crest_gold else .75)
	var top := (.42+1.74*fan)*(1. if crest_gold else .69)
	var tint := GOLD if crest_gold else CYAN
	var gleam := SUN if crest_gold else FOAM
	var centre := crest_at-crest_dir*.38-UP*(.32+age*(5.78*age-1.3))
	var right := UP.cross(crest_dir)
	if show>.001:
		for s: float in SIDES:
			var prev := centre
			var low := centre-UP*.57
			var prev_rim := centre-UP*.23
			for j in 16:
				var f := (j+1.)/16.
				var curl := smoothstep(.68,1.,f)
				var x := reach*(f-.162*curl*curl)
				var y := top*(f*f+.22*curl-.07*pow(curl,6.))
				var lift := .045*sin(14.*f-age*8.+s)*f
				var p := centre+right*s*x+UP*(y+lift)-crest_dir*f*(.38+.34*curl)
				var w := (.58+.59*sin(PI*f))*sqrt(show)*(1.-.89*curl)
				var normal := (UP-right*s*(.14+1.05*f)).normalized()
				var edge := p-normal*w+crest_dir*(.13+.15*f)*show
				var rim := p-normal*w*(.37+.074*sin(f*23.-age*11.))
				var depth := Color(CYAN.lerp(FOAM,f),show*(.81-.37*curl))
				_wash(fx,low,edge,rim,prev_rim,Color(CYAN,0.),depth)
				_wash(fx,prev_rim,rim,p,prev,Color(tint,show),Color(gleam,.97*show))
				fx.line(prev,p,.081*show,Color(CREAM,show))
				if j>2 and j%4!=0:
					fx.line(prev_rim,rim,.047*show,Color(WHITE,.82*show))
				prev = p
				prev_rim = rim
				low = edge
			if not TrialPrefs.reduced_motion:
				fx.glow(prev,.58*show,Color(gleam,.29*show))
			fx.glyph(prev,.134*show,Color(CREAM,show))
	# The small spray separates from the crest early and falls under gravity.
	for j in (12 if TrialPrefs.reduced_motion or not crest_gold else 26):
		var s: float = SIDES[j%2]
		var v := age-.006*(j%11)
		if v<=0.:
			continue
		var height := .5+.5*sin(3.86*j+.32)
		var lateral := .5+.5*cos(4.56*j)
		var velocity := right*s*(3.15+3.37*lateral)+UP*(2.4+4.3*height)-crest_dir*(.74+1.92*sin(j*.91))
		var at := crest_at+right*s*(.60+.81*height)-UP*.39+velocity*v-UP*9.5*v*v
		var fade := 1.-smoothstep(.19,.61+.11*lateral,v)
		if fade<=0. or at.y<.0:
			continue
		var tail := (velocity-UP*19.*v)*(.021+.017*height)*fade
		_drop(fx,at,tail,.044*fade,Color(gleam if j%3 else FOAM,fade))
		if j%3==0:
			fx.glyph(at,.097*fade,Color(CREAM,fade))

# Feather a sheet from one tint to another using the active effect batch.
# The bottom disappears into the sea so the lip can break up independently.
func _wash(fx,a: Vector3,b: Vector3,c: Vector3,d: Vector3,low: Color,high: Color) -> void:
	var batch: ImmediateMesh = fx.mesh
	batch.surface_set_color(low)
	batch.surface_add_vertex(a)
	batch.surface_add_vertex(b)
	batch.surface_set_color(high)
	batch.surface_add_vertex(c)
	batch.surface_add_vertex(c)
	batch.surface_add_vertex(d)
	batch.surface_set_color(low)
	batch.surface_add_vertex(a)
	fx.draw_count += 2

# A bead with a tapering tail, oriented by its projected velocity.
func _drop(fx,p: Vector3,v: Vector3,w: float,hue: Color) -> void:
	var across := v.cross(fx.cam.global_basis.z).normalized()*w
	var at := p-v*.19
	fx.tri(p-v,at+across,at-across,hue)
	fx.tri(p+v*.04,at+across,at-across,WHITE)

# The flanks rise highest. The lower rim towards the camera lets the
# player see through the impact to the saddle and approaching attacks.
func _crown(fx,origin: Vector3,forward: Vector3,t: float,impact: bool) -> void:
	var strong := impact and splash_gold
	var upwell := not impact and first_tidal
	var size := (1. if strong else .72) if impact else (.74 if upwell else .57)
	var span := (.66 if strong else .58) if impact else .48
	var u := clampf(t/span,.0,1.)
	if u>=1.:
		return
	var n := (96 if strong else 72) if impact else 54
	var axis := UP.cross(forward)
	var camera := R.flat(fx.cam.global_basis.z).normalized()
	var rise := 4.*u*(1.-u)
	var ease := u*(2.-u)
	var fade := 1.-smoothstep(.31,1.,u)
	var reach := .54+size*(.48+ease*2.26)
	var last := Vector3.ZERO
	var ledge := Vector3.ZERO
	var brim := Vector3.ZERO
	var prev_weight := .0
	for j in n+1:
		var a := TAU*j/n
		var d := axis*sin(a)+forward*cos(a)
		var across := UP.cross(d)
		var lobe := .5+.5*sin(7.*a+.71*sin(3.*a)+.23*cos(5.*a)+u*.98)
		var wash := .5+.5*cos(17.*a+.55*sin(9.*a)-u*1.65)
		var view := 1.-.79*smoothstep(.30,1.,d.dot(camera))
		var crest := .11+.31*wash+pow(lobe,1.47)*(1.47+.42*cos(5.*a+u))
		var height := size*rise*view*crest*(.62+.62*absf(d.dot(axis)))
		var brim_r := reach+size*(.31*lobe+.18*cos(5.*a))+.42*height
		var foot := origin+d*(reach-.63*size)
		var top := origin+d*brim_r+UP*height+across*(.31*height)
		var edge := top.lerp(foot,.135+.079*wash)-d*height*.099-across*.06*height
		var weight := fade*view*(.30+.70*lobe)
		if j>0:
			# Feather both along and up the curl. A continuous foamy rim
			# holds the silhouette even as the troughs turn translucent.
			var w := .5*(weight+prev_weight)
			_wash(fx,last,foot,edge,ledge,Color(SEA,0.),Color(CYAN,.74*w))
			_wash(fx,ledge,edge,top,brim,Color(FOAM,.89*w),Color(WHITE,w))
			if strong and lobe>.55:
				fx.line(ledge,edge,.066*w,Color(SUN,w))
			if lobe>.90 and wash>.26:
				fx.line(brim,top,.125*size*w,Color(WHITE,w))
		prev_weight = weight
		last = foot
		ledge = edge
		brim = top
	# Independent ballistic droplets clear the lip before falling back.
	var drops := (36 if strong else 22) if impact else 12
	if upwell or TrialPrefs.reduced_motion:
		drops >>= 1
	for j in drops:
		var seed := .5+.5*sin(19.15*j+.86)
		var a := j*2.39996
		var d := axis*sin(a)+forward*cos(a)
		var skew := cos(27.92*j)
		var v := (t-.032*seed)/(span*(.74+.26*seed))
		if v<=0. or v>=1.:
			continue
		var travel := size*(.49+(3.97+1.05*skew)*v)
		var peak := size*(1.12+1.59*seed+.53*skew)*(1.-.36*maxf(.0,d.dot(camera)))
		var at := origin+d*(.71+travel)+UP*peak*4.*v*(1.-v)
		var tangent := (d+UP*peak*(1.-2.*v)).normalized()
		var energy := size*(1.-smoothstep(.48,1.,v))
		var hue := SUN if strong and j%3==0 else FOAM
		_drop(fx,at,tangent*energy*(.24+.12*skew),.046*energy,hue)
		if j%5==0:
			fx.glyph(at,.10*energy,Color(hue,energy))

# Scalloped foam follows the expanding strike already emitted by water.gd.
# Leave gaps between the breakers so the ring and enemy tells stay readable.
func _roller(fx,t: float,r: float) -> void:
	var fade := smoothstep(.035,.21,t)*(1.-smoothstep(.29,.90,t))
	if not splash_gold:
		fade *= .69
	if fade<.005:
		return
	for j in 10:
		var angle := TAU*(j+.081*sin(j*4.08))/10.
		var length := .25+.19*(.5+.5*sin(j*6.82))
		var inside := r-.13-.25*fade+.13*cos(j*2.41)
		var width := .14+.12*fade
		fx.arc(splash_at,inside,width*fade,Color(CYAN,.64*fade),angle,length,4)
		fx.arc(splash_at+UP*.043,inside+.081,.076*fade,Color(WHITE,.92*fade),angle,length*.86,4)
		var p := splash_at+R.direction(PI*.5+angle+length*.63)*(inside+.15)
		var h := fade*(.19+.38*(.5+.5*sin(j*9.12)))
		var end := p+UP*h+R.direction(PI*.5+angle)*h*.48
		fx.line(p,end,.093*fade,Color(FOAM,.78*fade))
		fx.glyph(end,.089*fade,Color(CREAM if splash_gold else WHITE,fade))
