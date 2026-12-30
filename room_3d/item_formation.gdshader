shader_type spatial;
render_mode cull_disabled;

// Use each piece's fixed transform inside the held weapon. A moving or
// interpolated wrist should never move the cut plane through the blade.
uniform mat4 to_grip;
uniform vec2 front;
uniform vec4 spark : source_color;
uniform vec4 pigment : source_color;
uniform float metal;
uniform float gloss;
uniform float warmth;
varying vec3 socket;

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
	socket = (to_grip * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	float limit = socket.y > 0.0 ? front.x : front.y;
	float ripple = .009*sin(socket.x*55.+socket.z*77.+socket.y*19.);
	float edge = limit - abs(socket.y) + ripple;
	if (edge < 0.) discard;
	float seam = 1. - smoothstep(.0, .043, edge);
	float glow = 1. - smoothstep(.0, .173, edge);
	vec3 light = mix(spark.rgb, vec3(1.), seam*.89);
	vec3 base = finish_colour(pigment.rgb, COLOR.rgb);
	ALBEDO = unlit_inlay ? vec3(0.) : mix(base, light, .6*glow);
	EMISSION = base*(unlit_inlay ? 1. : warmth);
	METALLIC = metal;
	ROUGHNESS = gloss;
	EMISSION += light*(glow*.96 + seam*1.22);
}
