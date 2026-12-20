shader_type spatial;
render_mode cull_disabled;
// Clip the real bow meshes in handle space, including their gold fittings.
// Travelling in from the nocks last gives the bowstring two luminous ends.
uniform vec3 origin;
uniform vec3 axis;
uniform float extent;
uniform float silk;
uniform bool thread;
uniform vec4 pigment : source_color;
uniform float metal;
uniform float gloss;
uniform float warmth;
varying float along;
varying float offset;

void vertex() {
	vec3 relative=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	along=dot(relative,axis);
	offset=length(relative-axis*along);
}
void fragment() {
	float y=abs(along);
	float distance_left=extent-y+.009*sin(offset*73.+along*36.);
	if(thread)distance_left=.606*silk-(.606-y);
	if(distance_left<0.)discard;
	float rim=1.-smoothstep(.0,.056,distance_left);
	float pulse=1.-smoothstep(0.,.157,distance_left);
	vec3 lime=vec3(.67,1.,.64);
	vec3 mint=vec3(.034,.93,.67);
	vec3 glow=mix(mint,lime,rim);
	ALBEDO=mix(pigment.rgb,glow,.68*pulse);
	EMISSION=pigment.rgb*warmth+glow*(pulse*.91+.74*rim);
	METALLIC=metal;
	ROUGHNESS=gloss;
}
