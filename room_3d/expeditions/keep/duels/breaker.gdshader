shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
// The water overhangs a darker hollow. Broken reflections, foam and spray
// scroll at different speeds. No screen grab, depth texture or per-frame noise.
varying vec4 shape_data;
varying vec4 flow;
varying float radius;
varying float layer;
float rand1(float seed){
	float p=fract(seed*.1031);
	p*=p+23.1;
	return fract(p*(p+.83));
}
void vertex() {
	float t=INSTANCE_CUSTOM.x*4.4-1.36;
	float span=INSTANCE_CUSTOM.y*24.;
	float power=INSTANCE_CUSTOM.z;
	float wall=INSTANCE_CUSTOM.w;
	float id=UV2.y;
	layer=UV2.x;
	float u=UV.x;
	float v=UV.y;
	float a=rand1(id+3.6);
	float b=rand1(id*7.3+2.1);
	float f=fract(t*(1.34+.93*a)+b*4.52);
	if(layer>1.5)u=fract(.618034*id+.41);
	float x=u*span;
	float gx=MODEL_MATRIX[3].x+MODEL_MATRIX[0].x*x;
	float scale_fx=smoothstep(.0,.197,t)*(1.-smoothstep(2.466,2.807,t));
	// tide.shape uses these same two terms in its hit test.
	float z=.128*cos(14.*u+t*6.)-.531*(2.*u-1.)*(2.*u-1.);
	if(wall>.5){
		z=-sqrt(max(0.,12.34*12.34-gx*gx));
		scale_fx=smoothstep(-1.258,-.217,t)*(1.-smoothstep(.003,.243,t));
	}
	float phase=1.89*x-t*3.56;
	float tide=.79+1.34*pow(max(0.,sin(PI*u)),.651)+.229*sin(phase)+.122*cos(phase*2.31-t*5.4);
	tide+=(.058*sin(x*7.8+t*7.14)+.037*cos(x*11.16-t*5.))*power;
	float h=scale_fx*tide*(1.-wall*.23);
	float curl=.883+.113*cos(phase*.89+t*9.08);
	float fade=scale_fx*min(1.,power*1.6);
	shape_data=vec4(x,t,wall,1.);
	if(layer<.5){
		// Lit footprint ends on the leading edge of the actual hit zone.
		float depth=mix(-3.47-.53*sin(phase),.587,v);
		if(wall>.5)depth=mix(.0,3.03,v);
		VERTEX=vec3(x,.091+.029*sin(phase*1.6+v*12.)*sin(PI*v),z+depth);
	} else if(layer<1.5){
		// Rise from the wake into the lip, then fold under to the base.
		float q=min(v/.63,1.);
		float end=max(0.,(v-.63)/.37);
		float surge=0.54*sin(PI*q*.5)+.46*smoothstep(.13,.82,q);
		float depth=-1.63+1.438*pow(q,.45)+.716*smoothstep(.614,1.,q);
		float cascade=sin(PI*end);
		float y=surge*(1.-pow(end,1.02));
		depth-=.625*pow(max(.0,cascade),.87);
		depth+=.057*end;
		depth+=.115*sin(phase+v*4.+t*4.44)*sin(PI*v);
		y+=.072*sin(phase*1.42+t*2.36)*sin(PI*v);
		y-=.16*smoothstep(.5,.76,v)*(1.-end)*curl;
		if(wall>.5)depth+=.527;
		VERTEX=vec3(x,.083+h*y,z+depth);
		shape_data.w=y;
	} else {
		// Spray travels out of the lip in little arcs. Keep the gap clean.
		float lift=sin(PI*f);
		float spread=sin(id*31.)*.367;
		float size=(.021+.067*a+.05*b*b)*lift*power;
		vec3 origin=vec3(clamp(x+spread*f,.0,span),.096+h*(.874-f*f*.683)+(.29+.83*b)*lift*scale_fx,z+.312+.981*a*f);
		if(id>97.){
			origin.z=z-.38-1.81*f;
			origin.y=.147+h*(.675-.62*f)+lift*.57;
			size*=.682;
		}
		if(id>122.&&power<.9)size=0.;
		vec3 side=(vec4(INV_VIEW_MATRIX[0].xyz,0.)*MODEL_MATRIX).xyz;
		vec3 up=(vec4(INV_VIEW_MATRIX[1].xyz,0.)*MODEL_MATRIX).xyz;
		VERTEX=origin+2.*size*((UV.x-.5)*side+(UV.y-.5)*(up*(1.23+.62*b)+vec3(.2*spread,.0,1.31-2.46*f)));
		shape_data.w=b;
	}
	radius=length((MODEL_MATRIX*vec4(VERTEX,1.)).xz);
	flow=vec4(fade,h,curl,power);
}
void fragment(){
	float x=shape_data.x;
	float t=shape_data.y;
	float u=UV.x;
	float v=UV.y;
	float alpha=flow.x*(1.-smoothstep(12.39,12.86,radius));
	vec3 sea=vec3(.039,.258,.576);
	vec3 mid=vec3(.053,.62,.83);
	vec3 surf=vec3(.196,.923,.95);
	vec3 pearl=vec3(.887,1.,1.);
	vec3 color=pearl;
	if(layer<.5) {
		float s=v*17.-t*14.+1.123*sin(x*2.76+t*5.);
		float veins=.5+.5*cos(s+.971*sin(x*4.9+s*.14)+.391*cos(x*9.+s*.7));
		float ripples=smoothstep(.811,.98,veins)*(.59+.41*sin(x*3.46+s*.25));
		float rim=smoothstep(.927,.989,v);
		color=mix(sea,mid,smoothstep(.0,.69,v));
		color=mix(color,surf,ripples*.74+rim*.18);
		color=mix(color,pearl,rim);
		alpha*=smoothstep(.0,.52,v)*(.17+.19*v+.28*ripples+.42*rim);
		if(shape_data.z>.5)alpha*=1.-smoothstep(.32,1.,v);
	} else if(layer<1.5) {
		float y=shape_data.w;
		float motion=x*2.26-t*3.74+v*5.31;
		float ribbon=v*29.-t*9.76+.926*sin(motion)+.62*sin(x*5.7+t*6.15+v*9.);
		float rift=.5+.5*sin(ribbon+1.11*sin(x*3.46+v*14.+t*5.56));
		float line=smoothstep(.883,.975,rift)*smoothstep(.28,.89,.51+.49*cos(motion*.76));
		float dark=smoothstep(.635,.769,v)*(1.-smoothstep(.824,.994,v));
		color=mix(sea,mid,clamp(.82*y+.17*rift+.29,0.,1.));
		color=mix(color,surf,.85*smoothstep(.33,.94,y)+line*.12);
		color=mix(color,sea,dark*.78);
		color=mix(color,pearl,line*.47*flow.w);
		float curls=.034*sin(x*5.21+t*6.)+.027*cos(x*8.63-t*8.7)+.017*cos(x*17.24+t*6.);
		float border=.096+.039*sin(x*2.33+t*4.)+curls;
		float center=.588+.042*cos(motion);
		float ridge=abs(v-center);
		float froth=1.-smoothstep(border*.79,border,ridge);
		float wash=smoothstep(.886,.983,v+.014*sin(x*3.56+t*6.4)+curls*.21);
		float glint=1.-smoothstep(.008,.021,abs(.923-v+.026*sin(x*4.27+t*5.45)));
		color=mix(color,surf,smoothstep(.811,.948,v)*.783);
		color=mix(color,pearl,glint*.715);
		float flecks=smoothstep(.951,.99,rift)*smoothstep(.695,.94,sin(x*12.+cos(v*31.+t*6.)));
		float frill=1.-smoothstep(.009,.023,abs(ridge-border-.027));
		color=mix(color,pearl,clamp(.936*froth+.942*wash+.84*flecks+.7*frill,0.,1.));
		alpha*=clamp(.42+.38*y+.144*line+.5*froth+.34*wash+.22*frill,0.,.99);
		alpha*=smoothstep(.0,.121,v);
	} else {
		vec2 q=UV*2.-1.;
		float d=length(q);
		alpha*=1.-smoothstep(.72,1.,d);
		color=mix(surf,pearl,smoothstep(.06,.75,shape_data.w+q.y*.4));
	}
	ALBEDO=color;
	ALPHA=alpha;
}
