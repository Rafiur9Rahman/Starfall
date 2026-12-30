shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
// Authored palettes and timing for cinders, water, time, lantern glass and ice.
varying vec4 burst;
varying vec4 attr;
varying float layer;
varying float style;
float noise1(float n) {
	float x=fract(n*.1731);
	x*=x+19.26;
	return fract(x*(x+2.81));
}
void vertex(){
	burst=INSTANCE_CUSTOM;
	layer=UV2.x;
	style=floor(burst.y*5.);
	float t=burst.x;
	float intensity=burst.z;
	float id=UV2.y;
	float seed=burst.a*12.3;
	float r=noise1(id+seed+9.37);
	float j=noise1(id*16.12+seed+33.83);
	float a=id*2.399963+seed;
	float heat=1.-smoothstep(.061,.524,t);
	float grow=1.-pow(1.-min(t*5.6,1.),3.);
	float soft=step(.78,intensity);
	float wet=1.-step(.1,abs(style-1.));
	attr=vec4(1.,r,j,0.);
	if(layer>.5&&layer<1.5) {
		// A ring of expanding, billowing shapes. Keep the centre readable.
		float age=clamp((t-.048*j)/(.694+.219*r),0.,1.);
		float tt=age*age;
		float phase=-1.44+3.21*id/11.;
		float q=1.-pow(1.-min(age*4.,1.),2.);
		float rise=(.467+.837*r)*pow(age,.72);
		if(style<.5 && id>8.)rise+=.58*q;
		float rad=.178+.413*j;
		if(id>8.)rad=.133;
		vec3 origin=vec3(sin(a)*rad,(.19+.217*r)*intensity,cos(a)*rad)*q;
		origin.y+=rise*intensity;
		float radius=(.245+.286*j)*(.56+.44*intensity)*(.187+.813*q);
		if(wet>.5){
			radius*=.449;
			origin.y+=.262*sin(PI*age);
			origin.xz*=1.26;
		}
		float opacity=(1.-smoothstep(.35,.986,age))*smoothstep(.0,.041,age);
		if(style>1.5){radius*=.367;opacity*=.59;}
		VERTEX=origin+vec3(UV.x-.5,UV.y-.5,0.)*radius*2.17;
		attr=vec4(opacity,r,phase,age);
	} else if(layer>1.5 && layer<2.5){
		float theta=UV.x*TAU;
		float teeth=pow(max(0.,.5+.5*cos(theta*8.+seed+.92*sin(theta*5.+seed))),1.53);
		float flame=.631+.318*cos(theta*7.+seed)+.143*cos(theta*11.);
		float swell=(.314+.69*grow);
		float h=(.128+.131*flame+teeth*(.226+.16*flame))*swell;
		float curve=.312+.36*grow+UV.y*(.144+.13*teeth);
		float life=1.-smoothstep(.147,.547,t);
		if(wet>.5) {
			life=1.-smoothstep(.235,.674,t);
			h*=1.17;
			curve+=.073*cos(theta*3.+t*11.)-.063*sin(theta*6.);
		} else if(style<.5){
			h*=.23;
			life*=.68;
		} else {
			h=.156;
			curve=.649+.254*grow;
			life*=.63;
			teeth=.0;
		}
		VERTEX=vec3(cos(theta)*curve*grow,.057+h*UV.y*intensity*life,sin(theta)*curve*grow);
		attr=vec4(life,teeth,flame,0.);
	} else if(layer>2.5){
		float big=1.-step(3.5,layer);
		float radius=.47+.681*j;
		float life=mix(.438+.412*r,.209+.206*j,big);
		float u=clamp((t-.048*j)/life,0.,1.);
		float fade=(1.-smoothstep(.421,1.,u))*smoothstep(0.,.026,u);
		float height=(.387+1.178*r)*intensity;
		float w=mix(.021+.026*j,.056+.069*r,big);
		vec3 way=vec3(cos(a),0.,sin(a));
		vec3 centre=way*(1.-(1.-u)*(1.-u))*radius;
		centre.y=.069+height*4.*u*(1.-u);
		vec3 v=normalize(way*.691+vec3(0.,height*(3.-6.*u),0.));
		float span=(.121+.361*j)*fade;
		if(big>.5) {
			centre=way*(.079+.328*u)+vec3(0.,.073,0.);
			v=normalize(way+vec3(0.,.291+2.17*j,0.));
			span=fade*(.482+.924*r)*intensity;
			if(wet>.5){span*=.42;w*=.53;}
		}
		vec3 tangent=normalize(cross(v,vec3(0.,0.,1.))+vec3(.0001,0.,0.));
		float taper=mix(.741,1.-.87*UV.y,big);
		if(wet>.5 && big<.5){
			w*=1.521;
			span*=.227;
			centre.y*=1.036;
		}
		if(style>1.5){
			taper=.855;
			w*=1.537;
		}
		if(soft<.5&&id>5.)fade=0.;
		VERTEX=centre+v*(UV.y*span*fade)+tangent*(UV.x*2.-1.)*w*taper*fade;
		attr=vec4(fade,r,j,u);
	}
}
void fragment(){
	float t=burst.x;
	float power=burst.z;
	float wet=1.-step(.1,abs(style-1.));
	vec3 base=vec3(.283,.09,.229);
	vec3 mid=vec3(1.,.241,.036);
	vec3 edge=vec3(1.,.745,.068);
	vec3 bright=vec3(1.,.983,.68);
	if(wet>.5){
		base=vec3(.014,.283,.596);
		mid=vec3(.029,.726,.904);
		edge=vec3(.273,1.,1.);
		bright=vec3(.981,1.,1.);
	} else if(style>1.5 && style<2.5){
		base=vec3(.194,.08,.423);
		mid=vec3(.677,.304,.738);
		edge=vec3(1.,.657,.093);
	} else if(style>2.5){
		base=vec3(.129,.068,.458);
		mid=vec3(.3,.538,1.);
		edge=style<3.5?vec3(.124,1.,.786):vec3(.345,.837,1.);
		bright=vec3(.9,1.,1.);
	}
	vec3 color=bright;
	float opacity=attr.x;
	float start=1.-smoothstep(.039,.195,t);
	if(layer<.5) {
		vec2 q=UV*2.-1.;
		float len=length(q);
		float glow=exp2(-len*3.2);
		float age=clamp(t*4.79,0.,1.);
		float rim=abs(len-(.106+.82*(1.-pow(1.-age,2.))));
		float ring=1.-smoothstep(.0,.091-.053*age,rim);
		float wash=(1.-smoothstep(.0,.623,t))*glow;
		float soot=(1.-smoothstep(.37,.768,len))*(1.-smoothstep(.38,.895,t));
		color=mix(base*.48,edge,clamp(start+ring+wash,0.,1.));
		color+=bright*(ring*.46+wash);
		opacity=(.54*soot+wash*1.69+ring*.91*(1.-smoothstep(.101,.39,t)))*(1.-smoothstep(.929,1.,len));
	} else if(layer<1.5) {
		vec2 q=UV*2.-1.;
		float theta=atan(q.y,q.x);
		float jitter=.073*sin(5.*theta+attr.z+attr.w*2.091)+.046*sin(8.*theta+attr.y*14.-attr.w*3.71);
		float d=length(q)+jitter;
		float age=attr.w;
		float rim=smoothstep(.669,.943,d);
		float core=(.92-.27*age)-length(q+vec2(0.,.23))+jitter+(attr.y-.5)*.167;
		float ash=smoothstep(.159,.728,age+.023*attr.y);
		color=mix(mid,edge,smoothstep(.19,.251,core));
		color=mix(color,bright,smoothstep(.439,.52,core));
		color=mix(color,base*(1.+.423*max(q.y,0.))+.145*mid*(1.-rim),ash);
		if(wet>.5){
			color=mix(mid,bright,rim*.91+.063);
			color+=vec3(.16,.127,.087)*smoothstep(.821,.87,q.y);
		}
		if(style>1.5)color=mix(mid,edge,1.-rim);
		opacity*= (1.-smoothstep(.859,.945,d))*(.843-.33*ash);
	} else if(layer<2.5) {
		color=mix(mid,edge,smoothstep(.18,.75,UV.y));
		color=mix(color,bright,smoothstep(.661-.163*attr.y,.87,UV.y));
		opacity*=.44+.49*UV.y;
	} else {
		float streak=abs(UV.x-.5)*2.;
		color=mix(edge,bright,1.-streak);
		if(attr.y<.24)color=mix(mid,edge,UV.y);
		if(layer>3.5&&wet>.5){
			vec2 q=UV*2.-1.;
			float d=length(q);
			color=mix(mid,bright,smoothstep(.31,.8,d));
			color+=vec3(.67)*smoothstep(.58,.73,q.y-q.x*.33);
			opacity*=1.-smoothstep(.79,1.,d);
		}
		if(style>1.5){
			float k=abs(UV.y*2.-1.)+streak;
			opacity*=1.-smoothstep(.86,1.,k);
			color=mix(mid,bright,smoothstep(.32,.69,UV.x+UV.y*.19));
		}
		opacity*=1.-.23*streak;
	}
	ALBEDO=mix(color,bright,start*.19);
	ALPHA=clamp(opacity,0.,1.)*power;
}
