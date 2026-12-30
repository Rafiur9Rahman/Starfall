shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_mix;
// The visible leading crest stays centred on the hit radius. The water
// behind it falls away into broken streaks, not another jump cue.
uniform float bay_radius=18.5;
varying float spray;
varying vec4 clock;
varying vec4 rim;
varying float visible_part;

float noise1(float x) {
	float a=fract(x*.1031);
	a*=a+31.13;
	return fract(a*(a+1.236));
}
void vertex(){
	float radius=INSTANCE_CUSTOM.x*32.;
	float t=INSTANCE_CUSTOM.y*4.;
	float kind=round(INSTANCE_CUSTOM.z*2.);
	float motion=INSTANCE_CUSTOM.w;
	float id=UV2.y;
	spray=UV2.x;
	float r1=noise1(id+76.);
	float r2=noise1(id*5.4+2.);
	float life=fract(t*(1.34+.8*r1)+3.84*r2);
	float u=spray>.5?fract(.618034*id+.236):UV.x;
	float v=UV.y;
	float a=TAU*u;
	vec3 d=vec3(sin(a),0.,cos(a));
	float turn=6.*a-4.3*t;
	float pitch=sin(2.*turn)+.6*sin(29.*a+7.8*t)+.31*cos(49.*a-11.8*t);
	float toothed=pow(max(0.,cos(20.*a-1.2*t)),6.);
	float crest=kind<.5?.48+.114*pitch:(kind<1.5?.30+.062*pitch:.35+.21*toothed+.073*pitch);
	float grow=smoothstep(0.,.89,radius);
	float shift=.039*pitch*grow;
	float flash=(.5+.5*sin(32.*a+t*5.));
	float f=1.;
	if(spray<.5){
		// Water climbs a long shoulder then twists underneath the rim.
		float up=min(1.,v*1.5);
		float lip=max(0.,3.*v-2.);
		float y=pow(up,1.43)*(1.-lip);
		float curl=-1.76*pow(1.-up,1.81)+.15*up-.23*sin(PI*lip)+.088*lip;
		curl+=.08*sin(18.*a+t*4.63+v*3.)*sin(PI*v);
		float trail=.052*sin(v*11.+a*28.-t*8.)*sin(PI*v);
		VERTEX=d*max(.001,radius+shift+curl*grow);
		VERTEX.y=.056+max(.0,grow*(crest*y+trail));
		rim=vec4(a,v,pitch,flash);
	} else {
		// Tapered particles follow distinct arcs in world space.
		float lift=sin(PI*life);
		float drift=(.59-1.66*r2)*life-.36*life*life;
		float size=(.042+.066*r1+.057*r2*r2)*sqrt(max(0.,lift))*grow;
		vec3 center=d*max(.0,radius+shift+drift);
		center.y=.041+grow*(crest*(1.-life)+(.13+.59*r2)*lift);
		vec3 across=INV_VIEW_MATRIX[0].xyz;
		vec3 high=INV_VIEW_MATRIX[1].xyz;
		VERTEX=center+size*((UV.x-.5)*across*(1.32-.82*UV.y)+(UV.y-.5)*(high*(1.28+1.22*r2)+d*(1.2-2.7*life)));
		rim=vec4(r1,r2,life,flash);
		f=step(id,(48.+19.*radius)*motion)*(.58+.42*lift);
	}
	float dist=length((MODEL_MATRIX*vec4(VERTEX,1.)).xz);
	visible_part=f*grow*(1.-smoothstep(bay_radius+.11,bay_radius+.52,dist));
	clock=vec4(kind,t,motion,radius);
}
void fragment(){
	float kind=clock.x;
	float t=clock.y;
	float alpha=visible_part;
	vec3 deep=vec3(.014,.22,.43);
	vec3 body=vec3(.012,.72,.8);
	vec3 foam=vec3(.79,1.,.99);
	if(kind>.5&&kind<1.5) {
		deep=vec3(.19,.08,.61);
		body=vec3(.29,.48,1.);
		foam=vec3(.95,1.,.75);
	}
	if(kind>1.5){
		deep=vec3(.24,.13,.24);
		body=vec3(.91,.29,.093);
		foam=vec3(1.,.93,.56);
	}
	vec3 color=foam;
	if(spray>.5){
		float w=abs(UV.x-.5)*1.95+abs(UV.y-.5)*1.55;
		alpha*=1.-smoothstep(.65,1.,w);
		color=mix(body,foam,smoothstep(.0,.58,rim.y));
		if(kind>1.5&&rim.x<.44)color=vec3(.73,.97,1.);
	} else {
		float a=rim.x;
		float v=rim.y;
		float motion=13.*a+7.7*t+v*5.;
		float inner=v*29.-t*8.3+sin(motion)+.38*sin(a*37.+v*3.+t*4.);
		float reflect=.5+.5*sin(inner+1.36*cos(29.*a-t*7.32+v*15.5));
		float surf=smoothstep(.875,.975,reflect)*smoothstep(.32,.8,.5+.5*sin(motion*.79));
		float ridge=1.-smoothstep(.048,.134,abs(v-.675+.03*sin(motion)+.028*rim.z));
		float trail=smoothstep(.23,.63,v)*(1.-smoothstep(.72,.91,v));
		color=mix(deep,body,clamp(trail+.26*reflect,0.,1.));
		color=mix(color,foam,max(ridge,surf*.79));
		float edge=smoothstep(.92,1.,v);
		color=mix(color,foam,edge*.91);
		alpha*=smoothstep(.0,.21,v)*clamp(.3+v*.65+surf*.4+ridge*.43,0.,1.);
	}
	ALBEDO=color;
	ALPHA=alpha;
}
