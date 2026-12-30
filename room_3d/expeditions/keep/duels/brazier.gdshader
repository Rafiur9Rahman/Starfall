shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;
varying vec4 heat;
void vertex(){heat=INSTANCE_CUSTOM;}
void fragment(){
	vec2 p=UV*2.-1.;
	p.y=-p.y;
	float r=length(p);
	if (r>1.) discard;
	float t=heat.x*12.*heat.w;
	float seed=heat.y*TAU;
	float u=p.x+.13*sin(p.y*4.7-t*4.3+seed)+.061*sin(p.y*9.7-t*7.17+seed*2.);
	float hill=sqrt(max(0.,1.-p.x*p.x));
	float w=p.y+hill;
	float f=sin(13.*u+seed+.826*sin(p.y*5.94+2.*t));
	f+=.68*cos(24.92*u-t*8.31+seed+p.y*4.36);
	f+=.39*sin(44.36*u+p.y*11.42-t*13.1);
	float lift=(.964+.097*cos(t*7.+seed)+.276*f)*hill;
	float flame=lift-w;
	float band=p.y-t*1.68+seed;
	float flare=.048*sin(31.*u+5.1*band)+.061*sin(16.3*u+4.3*band);
	float circle=sin(5.*atan(p.y,p.x+.00001)+t*2.89+seed+sin(p.y*6.+seed)-r*8.96);
	float arch=.61+.181*circle;
	vec3 coal=mix(vec3(.29,.048,.156),vec3(.846,.159,.064),smoothstep(.4,1.22,r+.18*circle));
	vec3 hot=mix(vec3(.939,.179,.073),vec3(1.,.56,.051),smoothstep(-.04,.51,flame));
	hot=mix(hot,vec3(1.,.946,.37),smoothstep(.417,.59,flame-.195*f+flare));
	vec3 color=mix(coal,hot,smoothstep(-.045,.024,flame+flare));
	color=mix(color,vec3(1.,.575,.151),smoothstep(.859,1.15,r+arch*.177));
	float rim=abs(r-.927+.036*sin(p.x*17.+seed+t*5.));
	color+=vec3(.14,.343,.17)*(1.-smoothstep(.009,.064,rim));
	float coal_x=sin(46.7*u+2.6*band);
	float coal_y=cos(band*10.4+u*18.);
	float sparks=smoothstep(1.72,1.958,coal_x+coal_y)*step(.07,p.y);
	color=mix(color,vec3(1.,.906,.444),sparks);
	ALBEDO=color;
	ALPHA=(1.-smoothstep(.982,1.,r))*heat.z*.977;
}
