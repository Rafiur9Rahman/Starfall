shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
// The time parameter comes from the collision clock, including the negative
// interval of the leader. No unbounded TIME animation or per-hit allocations.
varying vec4 strike;
varying float kind;
varying vec4 fleck;
float hash11(float n){
	float p=fract(n*.1031);
	p*=p+33.33;
	p*=p+p;
	return fract(p);
}
float steps(float x){
	float i=floor(x);
	return mix(hash11(i),hash11(i+1.0),fract(x))-.5;
}
void vertex(){
	strike=INSTANCE_CUSTOM;
	kind=UV2.x;
	fleck=vec4(0.);
	if(kind>2.5){
		float id=UV2.y;
		float seed=strike.y*84.;
		float t=strike.x-.15;
		float u=UV.y;
		float gain=step(.89,strike.z);
		float q=UV.x*2.-1.;
		float tag=seed+id*5.367;
		float energized=1.-step(.25,strike.a);
		float weight=1.;
		float twig=step(.5,mod(kind+1.,2.));
		vec3 spot=vec3(0.);
		if(kind<4.5){
			float heat=smoothstep(-.117,.054,t)*(1.-smoothstep(.084,.371,t));
			float root=1.91+id*1.265+.643*cos(tag*.685);
			float v=root+seed;
			float bend=smoothstep(0.,1.8,root);
			float wind=.48*sin(seed+root*.83)+.167*sin(seed*.31+root*1.93);
			float drift=steps(v*1.319)*.603+steps(v*3.02)*.296+steps(v*7.8)*.181+steps(v*27.14)*.062;
			float spine=(wind+drift)*bend+sin(seed+.91)*root*.054;
			float phase=root*2.31+seed+max(0.,t)*2.9;
			spine+=sin(phase)*(.185+.138*strike.z)*smoothstep(0.,1.012,root);
			float sign_x=mod(id,2.)*2.-1.;
			float dx=sign_x*(.998+sin(tag*.94)*.548+.239*id)*strike.z;
			float dy=max(.121,root*.39-.65)-root;
			float dz=.391*cos(tag*.82);
			float v2=mix(u,.4,twig);
			float n=10.*v2;
			vec3 jolt=vec3(.26*sin(17.38*n+tag)*sign_x,.16*cos(n*8.71+seed),.0)*sin(PI*v2);
			spot=vec3(spine,root,0.)+vec3(dx,dy,dz)*v2+jolt;
			spot+=vec3((.823*u+.103*sin(u*18.)*sin(u*PI))*sign_x,.132*u+.154*sin(15.*u),.09*u)*twig;
			vec2 width_axis=normalize(vec2(-dy,dx));
			width_axis=mix(width_axis,vec2(.0,1.),twig);
			energized*=(1.-step(1.53+3.*gain,id))*(1.-twig*(1.-gain))*heat;
			spot.xy+=width_axis*q*(.18+.085*gain)*(1.-.56*u)*(1.-.62*twig)*heat;
			weight=(.83+.17*gain)*(1.-.21*twig);
		}else{
			float fade=1.-smoothstep(.126,.642,t);
			float spread=(1.21+gain*.628)*smoothstep(-.016,.215,t);
			energized*=step(.0,t)*fade*(1.-step(2.5+4.*gain,id))*(1.-twig*(1.-gain));
			float angle=id*2.39996+seed*4.1;
			vec2 dir=vec2(sin(angle),cos(angle));
			vec2 lateral=vec2(dir.y,-dir.x);
			float v=mix(u,.6,twig);
			float jolt=sin(v*11.76+tag)*sin(v*PI)*.231;
			float end=spread*(.873+sin(id*7.14+seed)*.238);
			vec2 pt=dir*end*v+lateral*jolt;
			pt+=twig*(dir*u*.498-lateral*(u*.442+.092*sin(u*PI*3.)));
			pt+=lateral*q*(.216-.091*u)*(1.-.53*twig)*fade;
			// Keep the ground pattern stationary as the player turns the view.
			spot=(vec4(pt.x,.101,pt.y,0.)*MODEL_MATRIX).xyz;
			weight=1.-.19*twig;
		}
		VERTEX=spot*step(.001,energized);
		fleck=vec4(energized,weight,twig,0.);
	}else if(kind>1.5){
		float tag=UV2.y+strike.y*31.0;
		float r=hash11(tag+6.76);
		float a=tag*2.399963;
		float size=strike.z;
		float calm=strike.a;
		float life=.24+r*.394;
		float age=clamp((strike.x-.15-hash11(tag*.4)*.047)/life,0.,1.);
		float crown=1.-step(14.,UV2.y);
		float fade=(1.-smoothstep(.37,1.,age))*smoothstep(.0,.036,age);
		float dist=(.369+hash11(tag+17.2)*1.95)*size;
		vec3 axis=vec3(cos(a),0.,sin(a));
		float loft=(.58+2.21*r)*size;
		vec3 base=axis*(.074+dist*(1.-(1.-age)*(1.-age)))+vec3(0.,.12+loft*age*(2.61-2.51*age),0.);
		vec3 dir=normalize(axis*dist*(1.-age)*2.+vec3(0.,(2.61-5.02*age)*loft,0.));
		float span_s=.016+.031*hash11(tag*.43);
		float len=(.116+.628*r)*(1.-.76*age);
		if(crown>.5){
			base=vec3(0.,.12,0.)+axis*(.073+age*.693);
			dir=normalize(axis+vec3(0.,.236+.878*r,0.));
			len=(.68+1.07*hash11(tag*1.72))*size;
			span_s=.145+r*.098;
			fade*=1.-smoothstep(.22,.54,age);
		}
		if(calm>.5&&UV2.y>8.)fade=0.;
		vec3 side=normalize(cross(dir,vec3(0.,0.,1.))+vec3(.0001,0.,0.));
		float taper=1.-UV.y*.91;
		VERTEX=base+dir*len*UV.y*fade+side*((UV.x*2.-1.)*span_s*taper*fade*size);
		fleck=vec4(fade,hash11(8.61*tag),crown,age);
	}
}
void fragment(){
	float t=strike.x-.15;
	float seed=strike.y*84.;
	float scale=strike.z;
	float calm=strike.a;
	float gold=step(.89,scale);
	vec3 warm=mix(vec3(.17,.74,1.),vec3(1.,.55,.06),gold);
	vec3 wire=vec3(.28,.21,1.);
	vec3 ice=vec3(.62,1.,1.);
	vec3 spark=mix(ice,vec3(1.,.97,.58),gold);
	vec3 color=vec3(0.);
	float opacity=0.;
	if(kind<.5){
		vec2 p=vec2((UV.x-.5)*5.4,UV.y*11.6);
		float h=p.y;
		float z=max(0.,t);
		float bend=smoothstep(0.,1.8,h);
		float v=h+seed;
		float noise=steps(v*1.319)*.603+steps(v*3.02)*.296+steps(v*7.8)*.181+steps(v*27.14)*.062;
		float wind=.48*sin(seed+h*.83)+.167*sin(seed*.31+h*1.93);
		float spine=(noise+wind)*bend+sin(seed+.91)*h*.054;
		float phase=h*2.31+seed+z*(2.9-2.4*calm);
		float flare=(.185+.138*scale)*smoothstep(.0,1.012,h);
		float turn=sin(phase)*flare;
		float dx=p.x-spine;
		float crown=max(0.,1.-h*1.24);
		float w=(.095+.065*scale)*scale*(1.+.51*crown+.128*steps(v*12.));
		float gain=(1.-smoothstep(.069,.382,z))*(1.-.22*calm);
		float leader=smoothstep(-.15,0.,t);
		float growth=smoothstep(-.72,.31,h-11.48*(1.-leader));
		if(t<0.){w*=.213;gain*=leader*.677;}
		float core=max(.009,w*(.23+.77*gain));
		float d1=abs(dx-turn-.086*steps(v*11.5-z*2.)*bend)/core;
		float d2=abs(dx+turn*.966+.233*steps(v*5.3+z)*bend)/core;
		float d3=abs(dx+.27*cos(phase*.674)*bend+steps(v*6.)*.25)/core;
		float drift=exp2(-abs(dx)*2.79);
		float glow_1=exp2(-.653*d1);
		float glow_2=exp2(-.54*d2);
		float l1=1.-smoothstep(.41,1.2,d1);
		float l2=1.-smoothstep(.32,.93,d2);
		float l3=1.-smoothstep(.04,.24,d3);
		color=wire*drift*.39+warm*glow_1+wire*glow_2;
		color=mix(color,wire*1.17+vec3(.054,.079,.0),l2);
		color=mix(color,ice,1.-smoothstep(.06,.34,d2));
		color=mix(color,warm*1.18,l1);
		color=mix(color,spark*1.19,1.-smoothstep(.07,.61,d1));
		color+=vec3(1.)*(1.-smoothstep(.018,.229,d1));
		color+=vec3(.45,.24,.7)*l3;
		opacity=clamp((glow_1+glow_2)*.78+l1+l2+l3*.73+.102*drift,0.,1.)*growth*gain;
		float flash=(1.-smoothstep(.011,.311,z))*step(0.,t);
		float contact=exp2(-length(vec2(p.x*.72,h-.15))*3.57/max(.1,scale))*flash;
		color+=spark*contact*2.;
		opacity+=contact*1.67;
	} else if(kind<1.5){
		vec2 pos=(UV-.5)*5.4;
		float len=length(pos)/max(.24,scale);
		float age=max(t,0.);
		float burn=1.-smoothstep(.059,.48,age);
		float pool=exp2(-len*1.96);
		float flare=exp2(-abs(pos.y)*26.-abs(pos.x)*1.67);
		float crossfade=1.-smoothstep(.02,.217,age);
		float spiral=atan(pos.y,pos.x)*3.+seed;
		float rim=abs(len-(.19+1.82*(1.-pow(1.-min(age*3.04,1.),3.)))+.066*sin(spiral*2.));
		float crest=(1.-smoothstep(.0,.127,rim))*max(0.,sin(spiral))*crossfade;
		float fade=step(0.,t)*burn*(1.-.55*calm);
		color=warm*(.632+pool)+ice*pool+spark*flare+spark*crest;
		opacity=fade*(pool*1.55+flare+crest*.92);
	} else if(kind>2.5){
		float w=abs(UV.x*2.-1.);
		float soft=1.-smoothstep(.0,.97,w);
		float core=1.-smoothstep(.041,.197,w);
		float bright=1.-smoothstep(.0,.071,w);
		color=mix(vec3(.355,.192,.884),vec3(.19,.86,1.),core);
		color=mix(color,vec3(.963,.997,1.),bright);
		opacity=clamp(.666*soft+core+.341*bright,0.,1.)*fleck.x*fleck.y;
	} else {
		float hot=1.-abs(UV.x-.5)*2.;
		color=mix(warm,spark,hot);
		if(fleck.y<.26)color=mix(wire,ice,hot);
		color+=spark*pow(hot,3.)*.77;
		opacity=fleck.x*min(1.,hot*2.64)*(1.-calm*.55);
	}
	ALBEDO=color;
	ALPHA=clamp(opacity,0.,1.)*step(.01,scale);
}
