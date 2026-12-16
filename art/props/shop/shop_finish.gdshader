shader_type canvas_item;
render_mode unshaded;

// A single tap in each direction on the native pixel grid. Bound the
// correction so hot candle tips and brass lettering don't acquire halos.
uniform float edge_strength : hint_range(0.0, 2.0) = 0.82;
uniform float edge_limit : hint_range(0.0, 0.2) = 0.085;
uniform float saturation : hint_range(0.0, 1.5) = 1.05;
uniform float contrast : hint_range(0.5, 1.5) = 1.10;
uniform float black_point : hint_range(0.0, 0.5) = 0.23;
uniform vec3 shadow_ink : source_color = vec3(0.051, 0.029, 0.098);
uniform float corner_falloff : hint_range(0.0, 0.5) = 0.20;

void fragment() {
	vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	vec3 around = (texture(TEXTURE, UV - dx).rgb + texture(TEXTURE, UV + dx).rgb
		+ texture(TEXTURE, UV - dy).rgb + texture(TEXTURE, UV + dy).rgb) * 0.25;
	vec3 ink = COLOR.rgb + clamp((COLOR.rgb - around) * edge_strength, -edge_limit, edge_limit);
	float luma = dot(ink, vec3(0.2126, 0.7152, 0.0722));
	ink = mix(vec3(luma), ink, saturation);
	ink = (ink - black_point) * contrast + black_point;
	vec2 offset = (UV - 0.5) * 2.0;
	ink *= 1.0 - corner_falloff * smoothstep(0.48, 1.9, dot(offset, offset));
	COLOR.rgb = max(ink, shadow_ink);
}
