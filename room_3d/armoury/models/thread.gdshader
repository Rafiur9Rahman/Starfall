shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
void fragment() {
	// A single joined strip carries a hard white core and a soft envelope.
	// UV2.x controls whiteness. UV2.y > 0 makes a radial flare.
	float s=UV2.y>0.5?length(UV):abs(UV.x);
	float soft=pow(max(0.,1.-s),3.65);
	float hot=1.-smoothstep(.034,.16,s);
	float glow=1.-smoothstep(.07,.32,s);
	vec3 rgb=COLOR.rgb*(.67*soft+.31*glow+.69*hot)+vec3(.95,1.,1.)*UV2.x*hot;
	ALBEDO=rgb;
	ALPHA=COLOR.a;
}
