shader_type spatial;
render_mode world_vertex_coords, specular_disabled;
#include "res://room_3d/breeze.gdshaderinc"

uniform float crown_travel = .19;
uniform float leaf_flutter = .028;

void vertex() {
	// A continuous field keeps the fruit and branches attached. World height
	// anchors bark, roots and pots even for scaled, rotated MultiMesh trees.
	// A roadside tree can already be eighteen metres up at the roots.
	float weight = smoothstep(1.1,6.4,VERTEX.y-max(0.,MODEL_MATRIX[3].y));
	vec2 p = VERTEX.xz;
	float flutter = sin(dot(p, vec2(2.7,1.7)) + VERTEX.y*2.4 - wind_clock*3.2);
	VERTEX.xz += weight * DOWNWIND * (gust(p)*crown_travel + breeze*leaf_flutter*flutter);
	VERTEX.y += weight * breeze*leaf_flutter*flutter*.48;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .92;
}
