shader_type spatial;
render_mode specular_disabled;
#include "res://room_3d/meadow.gdshaderinc"
varying vec2 ground;
void vertex() {
	ground = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment() {
	// Match meadow colours close to the railing. Distant slopes keep
	// broad facets. The vertex mask leaves the stone and firs intact.
	float patch = field(ground);
	float grain = field(ground*6.3);
	float brush = field(ground*vec2(17.,29.));
	float cover = patch+(grain-.5)*.37+(brush-.5)*.19;
	float depth = max(max(bounds.x-ground.x,ground.x-bounds.x-bounds.z),
		max(bounds.y-ground.y,ground.y-bounds.y-bounds.w));
	float blend = UV.x*(1.-.75*smoothstep(5.,35.,depth));
	ALBEDO = mix(COLOR.rgb*(.81+grain*.29),meadow_tint(ground,cover),blend);
	ROUGHNESS = 1.;
}
