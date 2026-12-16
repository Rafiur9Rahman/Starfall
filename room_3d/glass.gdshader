shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float district = 0.0;
uniform bool moon = false;
uniform bool still = false;
uniform float aspect = .58;
uniform vec4 night_top : source_color = vec4(.065,.10,.32,1.);
uniform vec4 horizon : source_color = vec4(.35,.56,1.0,1.);

float hash(vec2 uv) {
	return fract(sin(dot(uv,vec2(93.43,37.17)))*2753.37);
}

void fragment() {
	float t = still ? 0.0 : TIME;
	vec2 p = vec2(UV.x*aspect,1.0-UV.y);
	vec2 q = p + vec2(district,0.);
	vec3 sky = mix(horizon.rgb,night_top.rgb,smoothstep(.20,1.1,p.y));
	vec2 field = q*42.0;
	float sparkle = hash(floor(field));
	vec2 star = abs(fract(field)-.5);
	if (sparkle>.94 && max(star.x,star.y)+min(star.x,star.y)*2.7 < .24) {
		sky += vec3(.8,.9,1.0)*(.75+.2*sin(t*1.8+sparkle*190.));
	}
	if (moon) {
		vec2 c = p-vec2(aspect*.44,.669);
		sky += vec3(.37,.4,.4)*exp(-length(c)*9.);
		if (length(c)<.114 && length(c-vec2(.044,.029))>.094) {sky=vec3(1.,.95,.73);}
	}
	for(int layer=0;layer<2;layer++) {
		float k = float(layer);
		float street = q.x*(7.0-1.4*k)+k*4.0;
		float house = floor(street);
		float h = .18 + .19*hash(vec2(house,k)) - k*.12;
		float roof = .14 - .29*abs(fract(street)-.5);
		if(p.y < h+roof) {
			sky = mix(vec3(.15,.235,.48),vec3(.085,.105,.27),k);
			vec2 windows = vec2(street*4.,(p.y-h)*12.);
			if(p.y<h && hash(floor(windows))>.61 && abs(fract(windows.x)-.5)<.21 && abs(fract(windows.y)-.5)<.29){
				sky = mix(vec3(1.,.69,.32),vec3(.83,.44,.16),k);
			}
		}
	}
	vec2 rain = vec2((q.x-q.y*.22)*96., (p.y+t*1.4)*9.);
	float drop = hash(floor(rain));
	if(drop>.94 && fract(rain.x)<.14 && fract(rain.y)<.46){sky += vec3(.16,.20,.25);}
	ALBEDO = sky;
}
