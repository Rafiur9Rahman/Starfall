shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// UV.x is distance back from the cutting edge. The same ribbon carries
// both the opaque leading edge and the transparent wake.
void fragment(){
	float tail=clamp(UV.x,0.,1.);
	vec3 deep=vec3(.032,.109,.99);
	vec3 sea=vec3(.025,.645,1.);
	float filament=1.-smoothstep(.038,.161,tail);
	float edge=1.-smoothstep(.017,.095,tail);
	vec3 blue=mix(sea,deep,smoothstep(.064,.73,tail));
	float fade=pow(1.-smoothstep(.003,1.,tail),1.24);
	vec3 col=mix(blue,vec3(.72,1.,1.),filament);
	col=mix(col,vec3(1.),edge);
	ALBEDO=col;
	ALPHA=COLOR.a*fade;
}
