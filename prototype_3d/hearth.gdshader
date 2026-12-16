shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec2 atlas_size;
uniform float fire_fps : hint_range(1.0,30.0) = 14.0;
uniform float flame_height : hint_range(36.0,100.0) = 84.0;
uniform vec2 grate = vec2(1593.0, 436.0);
uniform float pixel_size = 3.0;

// Stepped flame bands rise behind the iron grate. The masonry and the
// orange wash on the brick retain their own unmoving texture coordinates.
void fragment() {
	vec3 base = texture(atlas, UV).rgb;
	vec2 p = floor((UV * atlas_size - grate) / pixel_size) * pixel_size;
	float t = floor(TIME * fire_fps) / fire_fps;
	float height = -p.y / flame_height;
	float across = p.x + sin(t * 5.0 - height * 6.0) * 5.0 * height;
	float centre = 1.0 - abs(across) / 34.0;
	float tongues = sin(across * 0.44 + sin(height * 6.0 - t * 7.0));
	float heat = centre * 0.84 + 0.18 * tongues + 0.14 * sin(t*6.0 - height*8.0 + across*0.28);
	float edge = heat - height;
	vec3 flame = vec3(1.0,0.34,0.015);
	if (edge > 0.18) { flame = vec3(1.0,0.66,0.04); }
	if (edge > 0.39) { flame = vec3(1.0,0.90,0.22); }
	if (edge > 0.55) { flame = vec3(1.0,0.99,0.68); }
	float mask = step(0.0, edge) * step(0.0, height) * step(0.1, centre);
	ALBEDO = mix(base, max(base, flame), mask);
}
