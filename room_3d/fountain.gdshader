shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float seconds;
uniform float jets = 8.0;
uniform float splash_radius = 1.69;
const float WAVE_REACH = .78;
const float WATER_EDGE = 1.91;
const float SHADE = .62;
varying vec2 here;
void vertex() {
	here = VERTEX.xz;
}

void fragment() {
	float width = max(.012,length(fwidth(here)));
	float radius = length(here);
	// Fold the pool into sectors so each jet makes its own ripples.
	float arc = TAU / jets;
	float angle = round(atan(here.x,here.y+.0001)/arc)*arc;
	vec2 jet = vec2(sin(angle),cos(angle))*splash_radius;
	float offset = .63*sin(angle*3.);
	float strike = length(here-jet);
	float wave = strike*24.-seconds*6.+offset;
	float surge = 1.-smoothstep(.0,WAVE_REACH,strike);
	float ring = smoothstep(.45,.98,cos(wave))*surge*(1.-smoothstep(.03,.21,width));
	float curl = sin(here.x*5.+seconds+sin(here.y*3.));
	float swell = sin(here.y*6.+seconds*1.8+curl)+sin(here.x*7.-seconds*1.65+curl);
	float shine = smoothstep(1.45,1.95,swell);
	float edge = 1.-smoothstep(WATER_EDGE-.30,WATER_EDGE,radius);
	float core = smoothstep(SHADE,SHADE+.36,radius);
	vec3 colour = mix(vec3(.035,.30,.49),vec3(.16,.78,.86),edge*core*(.71+swell*.13));
	colour += vec3(.04,.12,.11)*shine;
	vec3 light = vec3(.54,.82,.74)*(ring*.92+.36*surge*surge);
	ALBEDO = colour+light;
	EMISSION = .31*colour+.43*light;
	METALLIC = .09;
	ROUGHNESS = .34;
}
