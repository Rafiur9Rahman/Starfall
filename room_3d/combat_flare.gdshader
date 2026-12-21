shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
uniform vec3 shade:source_color;
uniform float gain;
uniform bool glint;
void fragment(){
	vec2 p=UV*2.-1.;
	float glow=pow(max(0.,1.-length(p)),3.);
	float flare=pow(max(0.,1.-length(p*vec2(14.,1.))),2.)+pow(max(0.,1.-length(p*vec2(1.,14.))),2.);
	ALBEDO=shade;
	ALPHA=clamp((glow+(glint?flare:0.))*gain,0.,1.);
}
