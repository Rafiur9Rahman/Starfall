shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 cloudline : source_color;
uniform vec3 haze : source_color;
uniform float dusk = 0.0;
uniform float gold = 0.0;
// Soft ribbon clouds drawn in sky space, so a quick turn never exposes
// the end of a sky plane. Sparse, fixed starbursts emerge at twilight.
float hash(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 st) {
	vec2 i=floor(st),a=fract(st);
	a=a*a*(3.-2.*a);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),a.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),a.x),a.y);
}
void sky() {
	vec3 dir=normalize(EYEDIR);
	float height=max(0.,dir.y);
	float level=clamp(height*1.68,0.,1.);
	vec3 wash=mix(haze,cloudline,smoothstep(-.02,.19,level));
	wash=mix(wash,zenith,smoothstep(.085,1.,level));
	vec3 sun=normalize(vec3(.39,mix(.23,.113,gold),-.95));
	float dist=length(dir-sun);
	vec2 p=dir.xz/max(.063,height+.047);
	vec2 base=p*vec2(.36,.52)+4.2;
	float n=.55*field(base)+.29*field(base*2.7)+.16*field(base*6.1);
	float layer=smoothstep(.49,.557,n)*smoothstep(.025,.13,height)*(1.-smoothstep(.46,.88,height));
	vec3 clouds=mix(mix(vec3(.97,.925,.875),vec3(1.,.68,.6),dusk*.63),vec3(1.,.99,.92),smoothstep(.48,.71,n)*(.92-.64*dusk));
	wash=mix(wash,clouds,layer*.88);
	vec3 sun_color=mix(vec3(1.,.9,.66),vec3(1.,.48,.18),gold);
	wash+=sun_color*(.18*exp(-dist*3.3)+.41*exp(-dist*14.)+1.1*(1.-smoothstep(.046,.048,dist)))*(1.-dusk*.88);
	if (dusk>.5) {
		vec2 cell=dir.xz/(.35+height)*74.;
		vec2 d=fract(cell)-.5;
		float s=hash(floor(cell));
		float k=smoothstep(.025,.26,height)*smoothstep(.986,1.,s);
		wash+=vec3(1.,.975,.9)*k*(exp(-290.*dot(d,d))+exp(-29.*length(d)));
		vec3 moon=normalize(vec3(.28,.159,-1.));
		float close=length(dir-moon);
		float slice=length(dir-normalize(moon+vec3(.018,.012,.0)));
		wash+=vec3(.51,.73,1.)*.32*exp(-12.*close);
		wash+=vec3(1.,1.,.8)*1.63*(1.-smoothstep(.036,.037,close))*smoothstep(.031,.032,slice);
	}
	COLOR=wash;
}
