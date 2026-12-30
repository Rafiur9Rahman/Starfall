shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
// Every point outside the round shelter is unsafe, even between the bolts.
// A quiet travelling front announces impact and stays below the wolf tells.
uniform vec4 shelter=vec4(0.,0.,1.,0.);
uniform vec3 beat=vec3(0.);
float hash(float v){
	float p=fract(v*.1017);
	p*=p+30.519;
	return fract(p*(p+.17))-.5;
}
float path(float value){
	return mix(hash(floor(value)),hash(floor(value)+1.),fract(value));
}
void fragment(){
	vec2 p=(UV-.5)*26.;
	float r=length(p);
	vec2 rel=p-shelter.xy;
	float dist=length(rel)-shelter.z;
	// Only the negative space between live arcs tells the player where
	// the ground is quiet. Soften its edge without changing the hit test.
	float noise=path(p.x*1.72)*.34+path(p.y*1.36)*.38;
	float mask=smoothstep(-.51,.71,dist+noise)*(1.-smoothstep(12.54,12.89,r));
	float tick=beat.x;
	float power=beat.y;
	float next=beat.z;
	float theta=atan(rel.y,rel.x+.00001);
	float warp=path(dist*1.21+next*3.17)*.531+path(dist*4.57)*.182+path(dist*9.37)*.134;
	float lines=abs(fract((theta+PI)/TAU*19.+warp+sin(dist*.93)*.061+next*.191)-.5);
	float cracks=1.-smoothstep(.0,.031,lines);
	float field=1.-smoothstep(.0,.196,lines);
	float glow=exp2(-dist*.276);
	float heat=smoothstep(-.072,.033,tick)*(1.-smoothstep(.093,.456,tick));
	float tell=smoothstep(-.84,-.19,tick)*(1.-smoothstep(-.11,.0,tick))*field;
	float splash=1.-smoothstep(.02,.324,abs(dist-.328-9.*max(.0,tick)+warp*.427));
	float pulse=heat*(cracks*.84+field*.24+splash*.49)*power;
	vec3 ink=mix(vec3(.048,.056,.234),vec3(.189,.227,.581),glow);
	float thread=pulse+.37*tell+.28*field+.32*cracks;
	vec3 color=mix(ink,vec3(.291,.708,1.),clamp(thread,0.,1.));
	color=mix(color,vec3(.829,.974,1.),smoothstep(.833,1.418,thread));
	ALBEDO=color;
	ALPHA=mask*shelter.w*clamp(.44+thread*.467,0.,.91);
}
