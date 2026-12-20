shader_type spatial;
render_mode unshaded, blend_mix, world_vertex_coords, cull_disabled, depth_draw_never, fog_disabled;
uniform float radius;
uniform float height;
uniform float floor_y = 0.;
varying float opacity;
const float FALL_SPEED = 13.0;
const vec2 BREEZE = vec2(1.65,-2.62);
const float MAX_ALPHA = .42;
const float STREAK_LENGTH = .32;

void vertex() {
	// Different irrational spacings keep the falling lines out of rows.
	vec3 seed = fract(vec3(float(INSTANCE_ID)) * vec3(.75487766,.56984029,.43844719));
	vec2 offset = mod(seed.xz*radius*2.0+BREEZE*TIME-CAMERA_POSITION_WORLD.xz+radius,2.0*radius)-radius;
	float y = mod(seed.y*height-FALL_SPEED*TIME-floor_y,height);
	vec3 origin = vec3(CAMERA_POSITION_WORLD.x+offset.x,y+floor_y,CAMERA_POSITION_WORLD.z+offset.y);
	float depth = distance(origin,CAMERA_POSITION_WORLD);
	float width = clamp(depth*.0018,.005,.037);
	opacity = MAX_ALPHA*smoothstep(2.0,6.0,depth)*(1.-smoothstep(radius*.6,radius,length(offset)));
	opacity *= smoothstep(0.,.6,y)*(1.-smoothstep(height-2.,height,y));
	vec3 fall = normalize(vec3(BREEZE.x,-FALL_SPEED,BREEZE.y));
	VERTEX = origin + INV_VIEW_MATRIX[0].xyz*(UV.x-.5)*width + fall*(UV.y-.5)*STREAK_LENGTH;
}

void fragment() {
	ALBEDO = vec3(.74,.86,1.);
	ALPHA = opacity * (1.0-abs(2.0*UV.x-1.0)) * smoothstep(0.,.65,UV.y);
}
