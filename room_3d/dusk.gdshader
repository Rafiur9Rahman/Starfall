shader_type sky;
uniform float horizon_fade = 0.0;
uniform vec3 horizon_colour : source_color;
uniform vec4 horizon : source_color;
uniform vec4 middle : source_color;
uniform vec4 zenith : source_color;
uniform vec3 sun_dir;
uniform vec2 wind;
uniform float daylight;
uniform float golden;
uniform float stars;
uniform float cover;
const float SUN_RADIUS = .055;
const float MOON_RADIUS = .072;

float hash(vec2 p) {
	return fract(52.982*fract(dot(p,vec2(.06711,.00584))));
}

// Soft painted banks, not a second sky texture. Drift is tied to the
// clock, so a friend arriving midway through sunset sees the same gaps.
float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
			mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),f.x),f.y);
}

void sky() {
	vec3 dir = EYEDIR;
	float y = max(0.,dir.y);
	vec3 colour = mix(horizon.rgb,middle.rgb,smoothstep(-.08,.28,y));
	colour = mix(colour,zenith.rgb,smoothstep(.16,.77,y));

	// Starlight and the pale face of the moon fade behind the cloud deck.
	vec2 grid = vec2(atan(dir.z,dir.x),asin(clamp(y,0.,1.)))*82.;
	float v = hash(floor(grid));
	float size = smoothstep(.935,1.,v)*.13;
	colour += vec3(.95,.79,.57)*stars*step(.935,v)*smoothstep(.08,.28,y)*
			(1.-smoothstep(.0,size+.01,length(fract(grid)-.5)));
	float moon = length(dir+sun_dir);
	colour += stars*vec3(.40,.39,.31)*pow(max(0.,1.-moon*2.8),4.);
	colour = mix(colour,vec3(1.,.94,.79),stars*(1.-smoothstep(MOON_RADIUS-.002,MOON_RADIUS,moon)));
	float sun = length(dir-sun_dir);
	float glare = pow(max(0.,1.-sun),4.);
	vec3 rays = mix(vec3(1.,.89,.63),vec3(1.,.51,.17),golden);
	colour += rays*(.55*glare+.35*exp(-sun*10.));
	colour = mix(colour,vec3(1.0,1.0,.86),1.-smoothstep(SUN_RADIUS-.002,SUN_RADIUS,sun));

	vec2 plane = dir.xz/(.18+y)*vec2(2.15,2.2)+wind;
	float mass = noise_at(plane)*.62+noise_at(plane*2.1+2.6)*.28+noise_at(plane*5.3)*.10;
	float edge = mix(.74,.28,cover);
	float clouds = smoothstep(edge-.08,edge+.10,mass);
	float body = smoothstep(edge,edge+.21,mass);
	vec3 shade = mix(zenith.rgb,middle.rgb,.74);
	vec3 lit = mix(middle.rgb,vec3(1.,.98,.88),.78*daylight);
	lit = mix(lit,vec3(1.,.72,.55),golden*(.7+.3*glare));
	vec3 cloud = mix(shade,lit,.74+body*.26);
	cloud += (rays*.24*glare+vec3(.10,.07,.05)*golden)*(.7+.3*body);
	cloud = mix(cloud,middle.rgb,.48*smoothstep(.6,1.,cover));
	colour = mix(colour,cloud,clouds*smoothstep(0.,.115,y));
	colour = mix(colour,mix(middle.rgb,horizon.rgb,.5),smoothstep(.78,1.,cover)*.62);
	// The short-view blend hides the clip plane but a low sun still
	// catches the tops of the houses and glints between the trees.
	if (horizon_fade > 0.0) {
		float silhouette = smoothstep(0.0,horizon_fade,y);
		colour = mix(horizon_colour,colour,max(silhouette,glare*smoothstep(0.,.045,y)));
	}
	COLOR=colour;
}
