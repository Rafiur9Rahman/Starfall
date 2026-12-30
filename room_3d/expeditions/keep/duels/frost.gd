extends RefCounted
const TrialPrefs = preload("res://room_3d/expeditions/trial_preferences.gd")
## All the hazard geometry is decided by storm.gd. The reusable mesh
## handles full strokes, individual forks and the aftermath on the ground.
const E=preload("res://room_3d/expeditions/keep/effects.gd")
const Y=Vector3.UP
const LILAC=Color("9768ff")
const CYAN=Color("5dedff")
const CORE=Color("fffdff")

static func strike(fx,p,z,number,primary):
	if not fx.enabled or z<-.144 or z>.691 or not fx.storm_fx:return
	var reduced=TrialPrefs.reduced_motion
	var scale_v=1. if primary else .725
	if reduced:scale_v*=.72
	fx.storm_fx.send(p,z,number,scale_v,reduced,fx.cam)

static func current(b,ledge,t):
	if not b.fx.enabled or t<1.95 or t>7.78:return
	var phase=fposmod(t-2.64+.58,1.16)-.58
	var strength=smoothstep(-.49,-.028,phase)*(1.-smoothstep(.044,.24,phase))
	if strength<.021:return
	var arc=ledge+Y*4.86
	var depth=1.71+.321*strength
	for s in [-1.,1.]:
		var prong=ledge+Vector3(2.111*s,3.356,-.181)
		var stem=[prong,prong+Vector3(-.596*s,.466,.073),prong+Vector3(-.383*s,.811,-.073),arc+Vector3(.771*s,-.369,.081),arc]
		b.fx.filament(stem,.166*strength,Color(LILAC,.658))
		b.fx.filament(stem,.055*strength,CORE)
		b.fx.glow(prong,depth,Color(CYAN,.49*strength))
	b.fx.glyph(arc,.14+strength*.214,CORE)
	b.fx.arc(arc,.86-.481*strength,.076*strength,CYAN,0.,TAU,18,b.fx.cam.global_basis.z)
