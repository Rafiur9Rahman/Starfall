shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
// Low waves around the rider keep the surface combat cues readable.
// At the shelf the water deepens and the swells grow.
uniform vec3 deep_blue : source_color;
uniform vec3 abyss : source_color;
uniform float deep;
uniform float seconds;
uniform vec3 surface : source_color;
uniform vec3 horizon : source_color;
uniform vec3 rim_light : source_color;
uniform vec3 hunter; // x,z,visibility
uniform vec3 swimmer;
uniform vec3 float_at; // x,z,strength
uniform float edge;
uniform float depth_below;
uniform float lens;
uniform float rim_radius;
varying vec2 sea;
void vertex(){
	sea=VERTEX.xz;
	float d=smoothstep(11.,53.,length(sea));
	float rolls=(.041*sin(dot(sea,vec2(.52,.66))+seconds*1.83)+.031*cos(sea.y*.88-seconds*1.6));
	VERTEX.y+=rolls*deep*(1.+3.*d)+d*(.12*sin(dot(sea,vec2(.93,.51))+seconds*1.31)+.10*cos(sea.y-1.63*seconds));
}
float wake(vec2 p,vec3 source,float sz,float t) {
	float d=length(p-source.xy)/sz;
	float curve=sin(d*12.-t*6.8+sin(p.x*3.+t)*.64);
	float rip=smoothstep(.91,1.,curve)*smoothstep(0.,.64,d)*(1.-smoothstep(.92,1.58,d));
	return source.z*rip;
}
void fragment(){
	float t=seconds;
	float d=length(sea);
	float farwater=smoothstep(6.,27.,d);
	vec2 p=sea;
	vec2 q=p+vec2(.13*sin(p.y*1.8+t),.18*sin(p.x*1.57+t*.7));
	float n=sin(dot(q,vec2(2.4,.72))-.74*t)*.4+sin(dot(q,vec2(-1.2,5.7))+t)*.29+sin(q.y*13.+1.18*t+sin(q.x*4.2+t))*.24;
	float gloss=sin(q.x*5.1+q.y*32.+t*2.7)*.41+sin(q.x*3.-q.y*15.7-t*1.4)*.34+sin(1.5*q.x+1.4*q.y+t)*.25;
	float spec=smoothstep(.866,.987,gloss);
	float trail=pow(max(0.,cos(q.x*.24+q.y*.025-1.55)),9.);
	float shimmer=(spec*.93+smoothstep(.757,.907,n)*.54)*(.39+trail*.54+farwater*.49);
	float glints=shimmer*(.41+.32*farwater)*(1.-.54*smoothstep(16.,49.,d));
	float swell=wake(q,hunter,.88,t)+wake(q,swimmer,1.57,t)+wake(p,float_at,.69,t*1.39);
	float coast=pow(max(0.,1.-abs(d-rim_radius+.045*sin(t*2.+p.y*3.)+.04*n)*5.9),2.)*edge;
	float posts=cos(atan(p.y,p.x)*16.);
	float rim=coast*(.21+.47*smoothstep(.15,.93,-posts))+.113*smoothstep(rim_radius-1.,rim_radius+.14,d)*edge*(1.-farwater);
	float distance_tint=1.-clamp(abs(VIEW.z)*.07+abs(dot(NORMAL,VIEW)),.0,1.);
	vec3 shade=mix(surface,horizon,clamp(smoothstep(18.,112.,d)+distance_tint*.18,0.,1.));
	shade+=vec3(.09,.075,.067)*n;
	shade=mix(shade,vec3(.96,.998,1.),clamp(glints*2.8+swell*.96,0.,1.));
	shade=mix(shade,rim_light,min(1.,rim*1.7));
	// Three travelling swells break up each other's ridges. Cooler,
	// deeper patches sit under warm reflections along the horizon.
	float swell_a=sin(q.y*.92+q.x*.37+1.66*t+sin(.7*q.x+.81*t)*.55);
	float swell_b=sin(q.x*.64-q.y*1.36+.84*t+.5*cos(.31*q.y+t));
	float swell_c=sin(q.y*3.25-q.x*.77-t*.81+.8*sin(q.x*.79+t*.27));
	float roll=swell_a*.47+swell_b*.36+swell_c*.17;
	float flank=smoothstep(.45,.91,roll+.12*n);
	float face=smoothstep(.64,.94,roll+.136*gloss);
	float edge_foam=smoothstep(.78,.89,roll+.17*n)*smoothstep(-.12,.71,gloss);
	float reflection=smoothstep(.27,.97,.67*swell_c-.17*roll+.46*n);
	float falls=smoothstep(.22,1.,.55+.34*sin(p.x*.215+p.y*.32+.35*t)+.24*roll);
	vec3 navy=mix(deep_blue,abyss,clamp(.38+.49*falls-.22*roll,.0,1.));
	vec3 sea_light=mix(navy,surface,.109+.127*flank+.142*reflection+.069*n+.10*face);
	float rimshine=pow(1.-clamp(abs(NORMAL.z),.0,1.),3.);
	float gleam=smoothstep(.5,.95,n*gloss*.88+.2*reflection+.23*flank);
	sea_light=mix(sea_light,horizon,farwater*.53+.14*rimshine);
	sea_light=mix(sea_light,vec3(.58,.95,1.),clamp(.28*edge_foam+.27*gleam+.098*face+.29*glints,.0,.67));
	sea_light=mix(sea_light,vec3(.88,.98,1.),clamp(glints*1.37+swell*.76,.0,1.));
	sea_light=mix(sea_light,rim_light,min(.73,rim*.99));
	ALBEDO=mix(shade,sea_light,deep);
	float density=mix(.19+lens*.09+.074*n,.83+.047*roll+.037*falls,deep);
	float foam_under_rider=hunter.z*(1.-smoothstep(1.75,2.9,length(p-hunter.xy)));
	ALPHA=clamp(mix(density,.98,farwater)+glints*.76+swell*.29+rim+.17*foam_under_rider,.085,1.);
	// Project the rider up the view ray to the moving surface. The water
	// stays dark in the distance while the near dive silhouette remains legible.
	if (depth_below > .015) {
		float t_lift=max(.0,depth_below-.4);
		vec2 dive_center=mix(hunter.xy,CAMERA_POSITION_WORLD.xz,t_lift/max(.51,CAMERA_POSITION_WORLD.y+t_lift));
		float depth_mask=(1.-smoothstep(1.52,3.67,length(p-dive_center)))*smoothstep(.18,1.3,depth_below);
		float caustic=1.-smoothstep(.04,.14,abs(.5*sin(q.y*5.7+t)+.45*cos(q.x*3.3-.83*t)+.24*n));
		ALBEDO=mix(ALBEDO,vec3(.08,.62,.78)+vec3(.28,.26,.18)*caustic,.28*depth_mask);
		ALPHA=mix(ALPHA,.5+.03*n,depth_mask);
	}
}
