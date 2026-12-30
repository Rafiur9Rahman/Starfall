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
uniform bool forged;
uniform vec2 steel_light;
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
	if (forged) {
		// Grozabrand carries its colours and bevels in vertex data.
		// Match the original silver up to the instant the weave clears.
		vec3 n = normalize(NORMAL);
		float key = dot(n, normalize(vec3(-.51,.65,.65)));
		float rim = pow(1. - abs(dot(n, VIEW)),2.);
		float gleam = steel_light.y;
		float glint = 1. - smoothstep(.0,.19,abs(n.x+.36*n.y-.22-.12*sin(socket.y*6.)));
		float band = pow(max(0.,cos(12.*socket.y-7.*socket.x-gleam*7.)),6.);
		vec3 col = COLOR.rgb*(.94+.19*key+.095*n.y+.11*band*UV.x);
		col += vec3(.17,.28,.36)*(rim+.58*glint+.49*band)*UV.x;
		col += vec3(.008,.198,.324)*smoothstep(.10,.40,socket.y)*UV.x*(.29+.71*gleam);
		ALBEDO = vec3(0.);
		EMISSION = mix(col,vec3(.43,.80,1.)+vec3(.55,.27,.24)*UV.x,steel_light.x*UV.y);
	} else {
		vec3 base = finish_colour(pigment.rgb, COLOR.rgb);
		ALBEDO = unlit_inlay ? vec3(0.) : mix(base, light, .6*glow);
		EMISSION = base*(unlit_inlay ? 1. : warmth);
		METALLIC = metal;
		ROUGHNESS = gloss;
	}
	EMISSION += light*(glow*.96 + seam*1.22);
}
