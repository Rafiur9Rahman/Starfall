shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://room_3d/breeze.gdshaderinc"

uniform float fall_rate = .136;
uniform float reach = 37.;
varying vec3 tone;

void vertex() {
	vec3 source = MODEL_MATRIX[3].xyz;
	float seed = INSTANCE_CUSTOM.a;
	float cycle = wind_clock*fall_rate*(.79+.38*fract(seed*37.)) + seed;
	float age = fract(cycle);
	float phase = 6.2831853*fract(seed*19. + floor(cycle)*.618);
	float angle = phase + age*9.;
	float roll = .78*sin(phase + age*16.) + .52;
	float tilt = age*3.2+phase;
	float scale = 1.31*smoothstep(.0,.09,age)*(1.-smoothstep(.83,1.,age));
	scale *= 1.-smoothstep(reach*.68,reach,distance(source.xz,CAMERA_POSITION_WORLD.xz));
	vec2 axis = vec2(cos(tilt),sin(tilt));
	vec3 across = vec3(axis.x,0.,axis.y);
	vec3 along = vec3(-axis.y*cos(roll),sin(roll),axis.x*cos(roll));
	vec3 center = source;
	center.xz += DOWNWIND*age*(1.12+.68*breeze) + vec2(sin(angle),cos(angle*1.29))*.39;
	center.y = mix(source.y,.035,age) + .14*sin(phase+age*17.)*(1.-age);
	VERTEX = center - source + (across*VERTEX.x + along*VERTEX.z + vec3(0.,VERTEX.y,0.))*scale;
	tone = INSTANCE_CUSTOM.rgb*(1.12+.12*cos(roll*2.));
}
void fragment() {
	NORMAL = VIEW_MATRIX[1].xyz;
	ALBEDO = tone;
	ROUGHNESS = 1.;
}
