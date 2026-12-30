extends RefCounted

const MODELS = [preload("res://room_3d/expeditions/keep/keepers/sivra.gd"),preload("res://room_3d/expeditions/keep/keepers/folio.gd"),preload("res://room_3d/expeditions/keep/keepers/basso.gd"),preload("res://room_3d/expeditions/keep/keepers/porter.gd"),preload("res://room_3d/expeditions/keep/keepers/wick.gd"),preload("res://room_3d/expeditions/keep/keepers/solvane.gd")]
const NAMES = preload("res://room_3d/expeditions/keeper_sites.gd").NAMES
const TITLES = ["The Storm Wolf","The Loose Leaves","The Coal Choir","The Harbour King","The Lantern Keeper","The Keeper of Time"]
const SITES = ["Winterglass","Root Archive","The Coal Choir","Salt Lanterns","The Drowned Stage","The Split Crown"]
const PLACES = ["Cairnwatch","Mossbell","Cinderstep","Tideglass","Driftlight","Crownmere"]
const TIPS = [
	"A howl rolls down from Winterglass.\nThe pack answers from every ridge.",
	"The last librarian left years ago.\nThe books still turn their own pages.",
	"Under Cinderstep, miners still hear\nthe old furnace singing on its own.",
	"On stormy nights, the harbour bells\nring from beneath the waves.",
	"One lantern still burns on the stage.\nEvery night the audience grows.",
	"The clocks in Crownmere fell silent.\nOnly the keeper knows what time it is."
]
const SKILLS = [
	["Storm refuge","Glass hunt","Twin claws"],
	["Book flight","Wing rush","Wax seals"],
	["Bass drop","High notes","Cinder volley"],
	["Double snap","Riptide","Pufferfish"],
	["Soul hook","Spirit chase","Seven locks"],
	["Aster","Recall","Rekindle"]
]
const SCALE = [1.35695826,1.32225455,1.59776412,1.68867605,1.58162487,1.40890149]
const BODY = [1.44,1.15,2.264,1.984,1.02,1.15]
const HEIGHT = [1.73,2.24,2.12,1.73,2.18,2.02]
const LIFE = [425,515,576,600,655,988]
const ACCENTS = [Color("83edff"),Color("b2ee98"),Color("ffba70"),Color("64f2da"),Color("72f3ac"),Color("e7adff")]
const SKY = [Color("506eb1"),Color("448688"),Color("ac595f"),Color("527db1"),Color("396678"),Color("774ca3")]
const GLYPHS = ["STORM","LEAF","FLAME","TIDE","LIGHT","TIME"]
const RADIUS = 12.5

static func flat(p: Vector3) -> Vector3:
	return Vector3(p.x,0,p.z)

static func direction(a: float) -> Vector3:
	return Vector3(sin(a),0,cos(a))

static func yaw(p: Vector3) -> float:
	return atan2(p.x,p.z)
