extends RefCounted
# Rider and encounter tuning. World units are metres. +Z is local forward.
const MOUNTS=["Ripplefin","Moonray","Azure Drake"]
const ART=["res://room_3d/expeditions/bay/mounts/ripplefin.gd","res://room_3d/expeditions/bay/mounts/moonray.gd","res://room_3d/expeditions/bay/mounts/azure_drake.gd"]
const CLASS=["Flying fish","Lunar ray","Sea dragon"]
const SIGNATURE=["Sunburst","Moonveil","Water cannon"]
const SIGNATURE_HINT=["Charge a double leap and hit with a golden splash.","Slip through attacks and send out a pulse of light.","Fire a water jet. Hold jump to fly."]
const COLORS=[Color("ffc27a"),Color("84f0e1"),Color("97cdff")]
const BOOST_SPEED=[12.8,11.9,11.35]
const CRUISE=[7.9,7.55,7.3]
const TURN=[4.38,4.03,3.8]
const LEAP_TIME=[1.14,1.21,1.24]
const LEAP_HEIGHT=[3.45,3.24,3.67]
const DIVE_SECONDS=[1.33,1.78,1.29]
const COST=[5.2,6.6,5.3]
const RADIUS=18.5
const TRAIN_RADIUS=28.
enum Foe { REEFJAW, STORMFIN, IRONCLAW }
const NAMES=["Reefjaw","Stormfin","Ironclaw"]
const SITES=["Coral Cut","Beacon Reef","The Breakwater"]
const SCRIPTS=["res://room_3d/expeditions/bay/reefjaw/species.gd","res://room_3d/expeditions/bay/stormfin/species.gd","res://room_3d/expeditions/bay/ironclaw/species.gd"]
const ACCENTS=[Color("ff9d76"),Color("8ae9ff"),Color("ffc26a")]
const BODY=[1.54,1.32,1.55]
const HEIGHT=[.85,.67,1.35]
const LIFE=[700.,720.,810.]
const BATTLES=3
const MOVES_PER_FOE=4
const GAUNTLET_TIP=[
	["At Coral Cut, entire shoals vanish","between one wave and the next."],
	["Beacon Reef glows after sundown.","Sailors call it the second sky."],
	["The Breakwater is littered with anchors.","Every one has been cut clean in two."]]
static func match_id(foe:int,mount:int)->int:
	return foe*MOUNTS.size()+mount
static func direction(a:float)->Vector3:
	return Vector3(sin(a),0.,cos(a))
static func yaw(v:Vector3)->float:
	return atan2(v.x,v.z)
static func flat(p:Vector3)->Vector3:
	return Vector3(p.x,0.,p.z)
