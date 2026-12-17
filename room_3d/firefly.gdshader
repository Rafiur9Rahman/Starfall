shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float flight_time;
uniform float activity;
uniform float reach = 31.;
varying float spark;
void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float seed = INSTANCE_CUSTOM.a;
	float t = flight_time*(.64+seed*.42)+seed*51.;
	vec3 drift = vec3(.79*sin(1.3*t),.28*cos(1.91*t),.68*cos(t));
	spark = activity*(.16+.84*pow(.5+.5*sin(2.37*t+.9*cos(t)),1.65));
	spark *= 1.-smoothstep(reach*.49,reach,distance(home,CAMERA_POSITION_WORLD));
	VERTEX = drift+mat3(INV_VIEW_MATRIX)*VERTEX*sqrt(spark);
}
void fragment() {
	float r = length(UV-.5)*2.;
	float glow = max(0.,1.-r);
	ALBEDO = mix(vec3(.61,1.,.23),vec3(1.,1.,.65),1.-smoothstep(.14,.48,r));
	ALPHA = spark*(.65*glow*glow+.94*(1.-smoothstep(.09,.24,r)));
}
