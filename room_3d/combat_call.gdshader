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

uniform vec4 spark : source_color;
uniform bool vertex_paint;
uniform bool unlit_inlay;

vec3 finish_colour(vec3 pigment_colour, vec3 paint) {
	if (!vertex_paint) return pigment_colour;
	if (!OUTPUT_IS_SRGB) {
		paint = mix(paint / 12.92, pow((paint + .055) / 1.055, vec3(2.4)), step(vec3(.04045), paint));
	}
	return pigment_colour * paint;
}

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
	vec3 base = finish_colour(pigment.rgb,COLOR.rgb);
	vec3 glow=mix(spark.rgb,mix(spark.rgb,vec3(1.),.69),rim);
	ALBEDO=unlit_inlay?vec3(0.):mix(base,glow,.68*pulse);
	EMISSION=base*(unlit_inlay?1.:warmth)+glow*(pulse*.91+.74*rim);
	METALLIC=metal;
	ROUGHNESS=gloss;
}
