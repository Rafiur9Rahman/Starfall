// Both the painted ground and the blade roots read the same underlying field.
uniform sampler2D meadow_noise : filter_linear, repeat_enable;
uniform vec4 bounds;
uniform sampler2D roads : filter_linear, repeat_disable;
uniform float rain;

float field(vec2 p) {
	return textureLod(meadow_noise, p / 96., 0.).r;
}
vec3 meadow_tint(vec2 p, float patch) {
	float farm = 1. - smoothstep(16.,50.,length((p-vec2(-109.,-22.))*vec2(1.,.8)));
	float willow = 1. - smoothstep(14.,51.,length(p-vec2(-90.,69.)));
	float north = smoothstep(42.,82.,-p.y);
	vec3 dark = mix(vec3(.086,.26,.181), vec3(.074,.30,.236),willow+north);
	vec3 light = mix(vec3(.52,.71,.285),vec3(.82,.74,.34),farm);
	light = mix(light,vec3(.36,.701,.406),willow);
	light = mix(light,vec3(.42,.58,.256),north);
	return mix(dark,light,smoothstep(.19,.86,patch))*(1.-rain*.13);
}

vec3 wild_tint(vec2 p, float brush, float height) {
	vec3 tint = meadow_tint(p,brush);
	float west = 1.-smoothstep(-780.,-345.,p.x);
	float east = smoothstep(480.,825.,p.x);
	tint = mix(tint,vec3(.046,.21,.176)+brush*vec3(.222,.297,.054),west);
	tint = mix(tint,vec3(.18,.29,.152)+brush*vec3(.445,.351,.028),east*.8);
	tint = mix(tint,vec3(.37,.15,.121)+brush*vec3(.32,.34,.064),west*smoothstep(510.,950.,-p.y));
	float snow = smoothstep(1120.,1440.,-p.y)*smoothstep(44.,68.,height+brush*20.);
	return mix(tint,vec3(.295,.369,.51)+brush*.24,snow)*(1.-rain*.12);
}
