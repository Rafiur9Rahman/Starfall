shader_type spatial;
render_mode cull_disabled;
// A moving edge of light resolves the original skin from the saddle
// out to the tips. All parts of a companion share the same surface.
uniform vec3 centre;
uniform float radius;
uniform vec4 glow: source_color;
uniform vec4 base: source_color = vec4(1.);
uniform float shine;
uniform float gloss;
uniform bool use_vertex;
varying vec3 relative;
void vertex(){
	relative = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz - centre;
}
void fragment(){
	float d=radius-length(relative*vec3(1.,1.12,1.));
	d+=.032*sin(19.*relative.z+13.*relative.y)+.023*sin(23.*relative.x-27.*relative.y);
	if(d<0.)discard;
	float edge=1.-smoothstep(.015,.086,d);
	float flash=1.-smoothstep(.0,.41,d);
	vec3 c=base.rgb;
	if(use_vertex)c=COLOR.rgb;
	vec3 tint=mix(glow.rgb,vec3(.97,1.,1.),edge);
	ALBEDO=mix(c,tint,.9*flash);
	EMISSION=tint*(.82*flash+1.28*edge);
	METALLIC=shine;
	ROUGHNESS=gloss;
}
