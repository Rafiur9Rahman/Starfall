extends RefCounted
## One-frame drawings on the workshop's pooled FX batches. Long-lived tells
## are tied to attack time, so replaying a drill always gives the same cue.
const UP := Vector3.UP
const SURFACE := UP*0.084
const SKY := Color("69efff")
const DEEP := Color("5153ec")
const BLAZE := Color("fff17e")
const FIRE := Color("ff8569")
const MINT := Color("b6ffff")
const WHITE := Color("fffdf0")
const PLUM := Color("3f2f90")
const SIDES := [-1.0,1.0]
const RIM=preload("res://room_3d/expeditions/bay/roster.gd").RADIUS+.66

static func outward(a: float) -> Vector3:
	return Vector3(sin(a),0,cos(a))

static func charge(b, manta, phase: float) -> void:
	if not b.fx.enabled:
		return
	var fx = b.fx
	var p: Vector3 = b.pos+UP*(b.lift+0.28)
	var t: float = b.clock
	fx.glow(p-UP*0.16,1.8+phase*0.7,Color(SKY,phase*0.38),true)
	for s in SIDES:
		var tip: Vector3 = p-UP*0.28+Basis(UP,b.heading)*manta.fin_tip(s)
		fx.spark(tip,0.042+0.18*phase,BLAZE)
		for i in 3:
			var a := t*3.42+TAU*i/3.0
			var start := tip+outward(a)*(0.22+0.44*(1.0-phase))+UP*cos(a)*0.41
			fx.line(start,start.lerp(tip,0.48),0.031,Color(MINT,phase))
		if phase > 0.45:
			fx.bolt(tip,p-0.22*UP,SKY,0.067*phase,s*3.4+floor(t*8.0)*0.41,false)

static func ripple(fx, start: Vector3, r: float, age: float) -> void:
	if not fx.enabled or r < 0.01:
		return
	var p := start+SURFACE
	# The ray sends a live wire across the shallows. Twelve separate arcs
	# spark between nodes above the hit radius. Sea foam belongs to Reefjaw.
	fx.arc(p,r,.78,Color(PLUM,.44),0.,TAU,84)
	fx.arc(p,r,.32,Color(DEEP,.74),0.,TAU,84)
	fx.arc(p,r,.072,Color(MINT,.95),0.,TAU,84)
	var arcs:int=12
	for i in arcs:
		var a := TAU*i/arcs+age*.19
		var pos := p+outward(a)*r
		if pos.length()>RIM+r*.53:continue
		var power=.51+.36*cos(2.3*i-age*8.)
		var rise=minf(1.,r*.53)*(.32+.26*power)
		var points=[pos]
		for n in range(1,9):
			var f=n*.125
			var angle=a+TAU*f/arcs
			var tilt=.16*sin(n*2.57+i*1.51+age*14.)
			var q=p+outward(angle)*(r+tilt*sin(f*PI))
			q.y+=sin(f*PI)*rise*(.62+.283*cos(23.4*f+i)+.19*sin(14.6*i+n*4.74+age*12.))
			points.append(q)
		fx.aura(points,.21,Color(SKY,.52))
		fx.filament(points,.098,SKY)
		fx.filament(points,.045,WHITE)
		fx.glyph(pos,.122,BLAZE)
		if power>.58:
			var leader=points[4]
			fx.bolt(leader,leader+UP*rise*.77-outward(a+.13)*.54,BLAZE,.046,i+floor(age*7.),false)

static func wake(b, t: float) -> void:
	if not b.fx.enabled:
		return
	var p: Vector3 = b.pos+SURFACE
	b.fx.glow(p,1.88,Color(DEEP,0.62),true)
	for i in 4:
		var a := t*2.7+TAU*i/4
		var r := fposmod(0.81*t+0.29*i,1.0)
		b.fx.arc(p,0.36+1.58*r,0.058,Color(MINT,1.0-r*0.91),a,1.21,11)
		b.fx.glyph(p+outward(a)*r+UP*0.044,0.081,SKY)

static func splash(fx, point: Vector3, r: float, u: float) -> void:
	if not fx.enabled or u < 0.0 or u > 1.0:
		return
	var p := point+SURFACE
	var v := 1.0-u
	var height := sin(pow(u,0.73)*PI)*1.93
	fx.arc(p,r*(0.71+u*0.39),v*0.15,Color(WHITE,v))
	fx.glow(p,r*1.81,Color(SKY,v*0.81),true)
	for i in 14:
		var a := TAU*i/14.0
		var d := outward(a)
		var tangent := d.cross(UP)
		var peak := (0.671+0.251*sin(i*4.7))*height
		var base := p+d*r*0.78
		var crest := p+d*r*(0.84+0.32*u)+UP*peak
		fx.tri(base+tangent*0.46,base-tangent*0.46,crest,Color(SKY,v*0.71))
		fx.tri(base+tangent*0.26,base-tangent*0.12,crest,Color(WHITE,v))
		fx.glyph(crest+UP*peak*0.35,0.12*v,BLAZE if i%3==0 else MINT)

static func sparks(fx, p: Vector3, u: float, size := 1.0) -> void:
	if not fx.enabled or u < 0.0 or u > 1.0:
		return
	fx.spark(p,(1-u)*0.61*size,SKY)
	for i in 9:
		var d := outward(TAU*i/9.0)+UP*(0.28+sin(i*5.51)*0.82)
		var end := p+d*size*(0.24+u*1.53)
		fx.line(end-d*0.65*(1-u),end,0.066*(1-u),BLAZE if i%2 else MINT)

static func terminal(fx, at: Vector3, u: float, power: float) -> void:
	if not fx.enabled:
		return
	var p := at+SURFACE
	var anchor := p+UP*(0.49+0.082*cos(8.1*u))
	var tint := SKY.lerp(BLAZE,power)
	fx.arc(p,0.49,0.033,tint,0,TAU,18)
	fx.glow(anchor,0.69,Color(tint,0.79))
	for i in 4:
		var a := u*3.5+TAU*i/4
		var start := anchor+outward(a)*0.273
		var finish := anchor+outward(a+PI/2.0)*0.273
		fx.tri(start,finish,anchor+UP*0.481,tint if i%2 else WHITE)
		fx.tri(start,finish,anchor-UP*0.38,DEEP if i%2 else SKY)
	fx.spark(anchor+UP*0.473,0.144,WHITE)

static func link(fx, left: Vector3, right: Vector3, half: float, windup: float, elapsed: float, coaching:=false) -> void:
	if not fx.enabled:
		return
	var charge_level := smoothstep(0.48,1.0,windup)
	terminal(fx,left,windup,charge_level)
	terminal(fx,right,windup,charge_level)
	fx.discharge(left,elapsed,5.98,.67)
	fx.discharge(right,elapsed,1.44,.67)
	var mid := (left+right)*0.5+UP*0.21
	if elapsed < 0:
		if not coaching:
			# Short forks reach out from the conductors. The damaging flash
			# bridges them on release, without a lane or jump arrows.
			for source in [left,right]:
				var foot:Vector3=source+UP*.35
				var fork:Vector3=foot.lerp(mid,.09+.53*charge_level)
				fx.bolt(foot,fork,MINT,.057,floor(elapsed*8.),false)
			return
		fx.lane(left,right,half,SKY.lerp(BLAZE,charge_level),windup)
		var a := left+UP*0.21
		var z := right+UP*0.21
		var tint := Color(BLAZE,0.76)
		fx.band(a,a.lerp(mid,windup),0.094,tint)
		fx.band(z,z.lerp(mid,windup),0.094,tint)
		fx.glyph(a.lerp(mid,windup),0.127,WHITE)
		fx.glyph(z.lerp(mid,windup),0.127,WHITE)
		for s in SIDES:
			var d: Vector3 = (right-left).normalized()*s
			var apex := mid+d*0.42+UP*(0.53+0.18*charge_level)
			fx.line(apex,apex-d*0.19-UP*0.17,0.052,WHITE)
			fx.line(apex,apex+d*0.19-UP*0.17,0.052,WHITE)
	else:
		var f := maxf(0.0,1.0-elapsed/0.34)
		fx.band(left+SURFACE,right+SURFACE,half*2,Color(BLAZE,0.67*f))
		fx.bolt(left+UP*0.37,right+UP*0.37,BLAZE,0.149*f,floor(elapsed*15),false)
		fx.bolt(left+UP*0.23,right+UP*0.23,SKY,0.085*f,5.8+floor(elapsed*12),false)
		sparks(fx,mid,1.0-f,0.82)
