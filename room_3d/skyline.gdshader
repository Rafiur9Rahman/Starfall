shader_type spatial;
render_mode depth_prepass_alpha;

// Draw this small horizon model in the last part of the depth range.
// Leave its perspective, lighting and fog alone. The live land and wheat
// in front should always hide the bottom of the distant hill.
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float skirt = 0.0;
const float DEPTH_BAND = 0.28;

void vertex() {
	if (skirt > 0.0) {
		COLOR.a *= 1.0 - smoothstep(0.5, skirt, -VERTEX.y);
	}
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	clip.z = mix(CLIP_SPACE_FAR * clip.w, clip.z, DEPTH_BAND);
	POSITION = clip;
}

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.85;
	ALPHA = COLOR.a * opacity;
}
