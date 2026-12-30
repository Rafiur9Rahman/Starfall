shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float follow : hint_range(0.,1.);
void fragment(){
	float face=1.-abs(dot(VIEW,NORMAL));
	float rim=pow(max(0.,face),3.2);
	float height=UV.y+.042*sin(UV.x*25.13274-9.*follow);
	float ripple=.5+.5*cos(height*34.-follow*15.);
	float seam=1.-smoothstep(.002,.018,abs(height-.30-.67*follow));
	float shine=(.11+.57*rim)*(.74+.33*ripple)+.27*seam;
	vec3 tint=mix(vec3(.14,.87,.95),vec3(.41,.28,1.),smoothstep(.18,.82,UV.y));
	ALBEDO=mix(tint,vec3(.83,1.,.95),rim);
	ALPHA=shine*smoothstep(.0,.11,follow)*(1.-smoothstep(.69,1.,follow));
}
