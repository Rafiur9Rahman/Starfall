shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float flight_time;
uniform float activity;
uniform float reach = 30.0;
varying vec3 tint;
void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float seed = INSTANCE_CUSTOM.a;
	float t = flight_time*(.67+seed*.47)+seed*46.;
	// The flight path's tangent sets heading. Flap both wings about the body.
	vec2 dir = normalize(vec2(1.18*cos(t),-.77*sin(t*.83))+.001);
	float flap = .36+.80*sin(t*32.+1.4*sin(t*4.));
	float size = activity*(1.-smoothstep(reach*.5,reach,distance(home,CAMERA_POSITION_WORLD)));
	vec2 wing = vec2(dir.y,-dir.x)*cos(flap)*VERTEX.x-dir*VERTEX.z;
	vec3 path = vec3(1.18*sin(t),.24*sin(2.7*t)+.14*cos(t),.93*cos(.83*t));
	VERTEX = path+size*vec3(wing.x,abs(VERTEX.x)*sin(flap),wing.y);
	tint = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	NORMAL = VIEW_MATRIX[1].xyz;
	float rim = smoothstep(.77,.84,UV.x);
	vec3 paint = mix(tint,vec3(1.,.97,.72),1.-smoothstep(.15,.62,UV.x));
	ALBEDO = mix(paint,vec3(.146,.08,.19),rim);
	EMISSION = ALBEDO*.17;
}
