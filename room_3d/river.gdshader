shader_type spatial;
render_mode unshaded;
uniform float flow = 1.0;
uniform sampler2D lamps : filter_linear, repeat_disable;
uniform vec4 bounds;
uniform vec4 reflected_sky : source_color;
uniform vec3 sun_dir;
uniform float daylight;
uniform float lamp_power = 1.0;
uniform float sunlight;
uniform float rain;
uniform vec2 ferry_light = vec2(-999.0);
uniform vec4 ferry = vec4(-999.0, -999.0, 1.0, 0.0);
// The lower lights sit on the pontoons and boats. The high band catches
// the gas lamps above the quays and bridge decks.
const float LOW_LIGHT = 1.6;
const float HIGH_LIGHT = 3.5;
const float BANK_WIDTH = 3.8;
const float EDGE_FOAM = .15;
const float DROP_GRID = 1.19;
const float DROP_CYCLES = 1.38;
const float DROP_SIZE = .26;
const float DROP_RANGE = 32.;
const float HULL_LENGTH = 2.56;
const float HULL_WIDTH = .91;
varying vec3 position;

vec3 seed(vec2 p) {
	vec3 h = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	h += dot(h, h.yxz+33.33);
	return fract((h.xxy+h.yzz)*h.zyx);
}

float field(vec2 p) {
	vec2 cell = floor(p);
	vec2 a = fract(p);
	a = a*a*(3.-2.*a);
	float x = mix(seed(cell).x, seed(cell+vec2(1.,0.)).x, a.x);
	float y = mix(seed(cell+vec2(0.,1.)).x, seed(cell+1.).x, a.x);
	return mix(x, y, a.y)*2.-1.;
}

// One impact per active cell. The maximum radius stays within the cell.
// Filter the band in screen space so distant drops don't turn to glitter.
float drops(vec2 p, float time, float pixel) {
	vec3 s = seed(floor(p));
	float age = fract(time*DROP_CYCLES+s.z);
	float d = length(fract(p)-mix(vec2(.30),vec2(.70),s.xy));
	float w = max(.019,pixel);
	float line = 1.-smoothstep(0.,w,abs(d-age*DROP_SIZE));
	return line*(1.-age*age)*smoothstep(0.,.09,age)*min(1.,.05/w);
}

void vertex() {
	float t = TIME*flow;
	vec2 p = VERTEX.xz;
	float lift = .032*sin(p.x*.83-p.y*.47-t*1.27);
	lift += .021*sin(p.y*.93+p.x*.33-t*.83);
	VERTEX.y += lift*(1.+rain*.45);
	position = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
	float time = TIME*flow;
	vec2 p = position.xz;
	vec3 eye = CAMERA_POSITION_WORLD-position;
	float span = length(eye);
	vec2 ray = -eye.xz/max(eye.y,.34);
	vec3 sight = normalize(vec3(ray.x,1.,ray.y));
	float pixel = length(fwidth(p));
	float near_wave = 1.-smoothstep(.14,.70,pixel);
	// Long waves carry smaller broken crests downstream. The cross wind is
	// deliberately slower so both sides of a bridge read as the same river.
	vec2 current = p-vec2(.57,.10)*time;
	float broad = field(current*vec2(.30,.52));
	float cross_wave = field(p*vec2(.8,1.35)-vec2(.41,-.13)*time+broad);
	float small = field(current*vec2(1.34,2.45)+vec2(broad,cross_wave));
	float swash = sin(p.x*1.18+p.y*2.43+2.43*broad-time*1.36);
	float riffle = .54*cross_wave+.26*swash+.20*small;
	float glitter = smoothstep(.33,.72,riffle)*smoothstep(-.32,.43,small)*near_wave;
	float edge = max(0.,min(UV.x,UV.y));
	float margin = 1.-smoothstep(.0,BANK_WIDTH,edge+.52*broad+.28*riffle);
	float foam = 1.-smoothstep(EDGE_FOAM*.5,EDGE_FOAM+pixel,edge+.16*cross_wave+.09*swash);
	float surface = .51+.15*broad+.15*riffle;
	vec3 deep = mix(vec3(.035,.084,.195),vec3(.022,.255,.39),daylight);
	vec3 bright = mix(vec3(.125,.225,.37),vec3(.13,.545,.575),daylight);
	vec3 water = mix(deep,bright,surface);
	float glass = .14+.57*pow(1.-sight.y,2.);
	water = mix(water,reflected_sky.rgb,glass*(1.+.19*riffle));
	water *= 1.-margin*.36;
	water += vec3(.24,.43,.45)*(glitter*.56+foam*(.31+.27*small))*(.31+.69*daylight);
	float mooring = texture(lamps,(p+.24*vec2(riffle,broad)-bounds.xy)/bounds.zw).g;
	water *= 1.-.57*mooring;
	float shade = smoothstep(-.11,.0,sun_dir.y);
	float track = max(0.,dot(normalize(sight+vec3(.12*riffle,.06*cross_wave,.12*broad)),sun_dir));
	water += sunlight*shade*vec3(1.,.60,.24)*pow(track,24.)*(.25+.38*riffle+.93*glitter);
	// Project light positions into the surface, broken up by the current.
	vec2 bend = vec2(.29*cross_wave+.13*small,.32*broad+.12*swash);
	vec2 low_at = p+bend+ray*(LOW_LIGHT+.72*riffle);
	vec2 high_at = p+bend+ray*(HIGH_LIGHT+1.21*riffle);
	float low = texture(lamps,(low_at-bounds.xy)/bounds.zw).r;
	float high = texture(lamps,(high_at-bounds.xy)/bounds.zw).r;
	float glow = max(max(low,high),1.-smoothstep(.0,1.44,length(low_at-ferry_light)));
	water += lamp_power*vec3(1.,.53,.155)*glow*(.48+.53*riffle+.65*glitter);
	if (rain>.0 && span<DROP_RANGE) {
		float splash = drops(p*DROP_GRID,time,pixel*DROP_GRID);
		splash += drops(p.yx*DROP_GRID*.71+27.,time*.89,pixel*DROP_GRID*.71);
		water += vec3(.58,.79,.92)*splash*rain*.58*(1.-smoothstep(10.,DROP_RANGE,span));
	}
	// The crests spread outward behind the moving skiff, never ahead of it.
	vec2 local = p-ferry.xy;
	vec2 boat = vec2(dot(local,ferry.zw),dot(local,vec2(-ferry.w,ferry.z)));
	if (abs(boat.x)<13. && abs(boat.y)<6.) {
		float keel = length(boat/vec2(HULL_LENGTH,HULL_WIDTH));
		float stern = HULL_LENGTH-boat.x;
		float trail = smoothstep(.12,2.6,stern)*(1.-smoothstep(4.,14.,stern));
		float wave = abs(boat.y)-.57-.28*stern+.16*riffle;
		float wake = 1.-smoothstep(.012,.13+pixel,abs(wave));
		wake += .6*(1.-smoothstep(.01,.15+pixel,abs(wave+.38+.13*swash)));
		water *= .53+.47*smoothstep(.91,1.41,keel);
		water += vec3(.43,.61,.57)*wake*trail*flow*(.42+.21*small)*(.45+.55*daylight);
	}
	ALBEDO = water;
}
