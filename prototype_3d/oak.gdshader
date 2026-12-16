shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 atlas_size;
uniform float join_width : hint_range(4.0, 36.0) = 22.0;

// Source strips measured along unoccupied boards. Mirrored repeats leave
// nails and grain continuous at the seam, even in the exposed back aisle.
float fold(float x, float edge, float width) {
	return edge + width - abs(mod(x - edge, width * 2.0) - width);
}

vec3 sample_wood(vec2 p) {
	return texture(atlas, p / atlas_size).rgb;
}

float band(float p, float low, float high) {
	return smoothstep(low, low + join_width, p) * (1.0 - smoothstep(high - join_width, high, p));
}

void fragment() {
	vec2 p = UV * atlas_size;
	float x = p.x;
	float y = p.y;
	// The back of the room is in the window's cool shadow. Compress the
	// plank spacing with distance to match the perspective in the paint.
	float courses = y + min(0.0, y - 720.0) * 0.48;
	vec2 board = vec2(fold(x, 1000.0, 307.0), fold(courses, 751.0, 186.0));
	vec3 wood = sample_wood(board);
	vec3 cool = vec3(0.62, 0.76, 1.05);
	float shade = smoothstep(295.0, 850.0, y);
	wood *= mix(cool, vec3(1.0), shade);

	// Angled edges of the two clear strips between tables and shelves.
	float west = max(403.0, 801.0 - y);
	west = mix(west, 499.0, smoothstep(435.0, 466.0, y));
	float east = min(613.0, 695.0 - 0.27 * y);
	float blue = band(x, west, east) * band(y, 309.0, 644.0);
	wood = mix(wood, sample_wood(p), blue);

	// The panes continue to reflect in front of the chairs.
	float left = mix(539.0, 281.0, smoothstep(742.0, 858.0, y));
	float right = 690.0 - 0.086 * (y - 650.0);
	float reflected = band(x, left, right) * smoothstep(652.0, 665.0, y);
	wood = mix(wood, sample_wood(p), reflected);

	// Reflect the last clean courses under the lamp and toward the hearth.
	float start = min(1146.0, 1086.0 + 0.365 * (y - 465.0));
	start = mix(start, 944.0 + 0.194 * (y - 650.0), smoothstep(652.0, 680.0, y));
	float edge = 1362.0 + 91.0 * smoothstep(762.0, 892.0, y);
	float amber = smoothstep(start, start + join_width, x)
		* smoothstep(427.0, 465.0, y)
		* (1.0 - smoothstep(1510.0, 1668.0, x));
	float lamp_x = min(x, edge + (edge - x) * 0.69);
	wood = mix(wood, sample_wood(vec2(lamp_x, y)), amber);

	ALBEDO = wood;
	ROUGHNESS = 1.0;
}
