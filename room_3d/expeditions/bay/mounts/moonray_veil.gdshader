shader_type spatial;
render_mode cull_disabled;

// Local metres in the unfolded wing are mirrored on the two sides.
uniform float seconds;
uniform float moonveil : hint_range(0.0,1.0);
uniform vec3 moon : source_color = vec3(1.0,0.732,0.241);
uniform vec3 pearl : source_color = vec3(1.0,0.981,0.838);
uniform vec3 mint : source_color = vec3(0.407,1.0,0.915);
uniform vec3 iris : source_color = vec3(0.71,0.55,1.0);

float inset(float d, float aa) {
	return 1.0-smoothstep(-aa,aa,d);
}

float star(vec2 p, float radius, float aa) {
	vec2 v = abs(p)*vec2(1.12,0.83);
	float d = max(v.x,v.y)+2.8*min(v.x,v.y)-radius;
	return inset(d,aa*1.50);
}

float thread(vec2 p, vec2 a, vec2 b) {
	vec2 edge = b-a;
	return length(p-a-edge*clamp(dot(p-a,edge)/dot(edge,edge),0.0,1.0));
}

void fragment() {
	vec2 p = UV;
	float aa = max(0.001,length(fwidth(p))*0.45);
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		paint = pow(paint,vec3(2.2));
	}
	float blink = sin(2.27*seconds+6.4*p.x-3.5*p.y);
	vec2 center = vec2(1.069, -0.037);
	float crescent = inset(max(length(p-center)-0.323,0.286-length(p-center-vec2(0.139,0.092))),aa);
	float halo = 1.0-smoothstep(0.27,0.44,length(p-center));
	float companion = star(p-vec2(1.176,0.023),0.148+0.012*blink,aa);
	vec2 a = vec2(1.469,0.28);
	vec2 b = vec2(1.62,-0.063);
	vec2 c = vec2(1.787,-0.35);
	vec2 d = vec2(2.028,-0.123);
	vec2 e = vec2(2.228,-0.338);
	float bridge = min(min(thread(p,a,b),thread(p,b,c)),min(thread(p,c,d),thread(p,d,e)));
	float path = inset(bridge-0.0065,aa);
	float stars = star(p-a,0.070,aa)+star(p-b,0.041,aa)+star(p-c,0.087,aa)
		+star(p-d,0.042,aa)+star(p-e,0.066,aa);
	stars += star(p-vec2(0.73,0.456),0.068,aa)+star(p-vec2(0.616,-0.431),0.047,aa);
	float dust = inset(length(p-vec2(1.014,0.489))-0.021,aa)
		+inset(length(p-vec2(0.831,-0.554))-0.032,aa)
		+inset(length(p-vec2(0.708,-0.573))-0.014,aa)
		+inset(length(p-vec2(1.553,-0.516))-0.032,aa)
		+inset(length(p-vec2(1.933,0.03))-0.017,aa)
		+inset(length(p-vec2(1.281,0.375))-0.014,aa);
	float silver = stars+dust;
	float dorsal = UV2.y;
	vec3 gold = mix(moon,pearl,clamp(0.36+p.y*1.48,0.0,1.0));
	vec3 ornament = mix(paint,mint,0.65*path);
	ornament = mix(ornament,pearl,silver);
	ornament = mix(ornament,gold,crescent);
	ornament = mix(ornament,moon,companion);
	float border = float(abs(UV2.x-2.0)<0.5 || abs(UV2.x-10.0)<0.5);
	vec3 light = mint*(0.16+0.04*blink)*border;
	light += dorsal*((silver+companion)*pearl*(0.41+0.18*blink)+gold*crescent*0.28
		+iris*halo*0.105+mint*path*0.19);
	// A broad lilac swell and a narrow turquoise crest roll to the tips.
	float wave = 0.5+0.5*cos(6.9*seconds-3.46*p.x+1.35*p.y-0.8*p.y*p.y);
	light += moonveil*(iris*(0.082+0.39*pow(wave,3.0))
		+mint*(0.85*pow(wave,19.0)+0.34*border)+0.41*pearl*(stars+companion));
	ALBEDO = mix(paint,ornament,dorsal);
	EMISSION = light;
	ROUGHNESS = 0.54;
	METALLIC = 0.12;
}
