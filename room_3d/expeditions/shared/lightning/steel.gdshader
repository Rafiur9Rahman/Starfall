shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float charge : hint_range(0.0,1.0) = 0.0;
uniform float gleam : hint_range(0.0,1.0) = 0.0;
varying vec3 edge;
void vertex(){
	edge = VERTEX;
}
void fragment(){
	vec3 N = normalize(NORMAL);
	float facing = abs(dot(N,VIEW));
	float key = dot(N,normalize(vec3(-0.51,0.65,0.65)));
	float rim = pow(1.0-facing,2.);
	float glint = 1. - smoothstep(0.,.19,abs(N.x+.36*N.y-.22-.12*sin(edge.y*6.)));
	float band = pow(max(0.,cos(12.*edge.y-7.*edge.x-gleam*7.)),6.);
	vec3 col=COLOR.rgb*(.94+.19*key+.095*N.y+.11*band*UV.x);
	col += vec3(.17,.28,.36)*(rim+.58*glint+.49*band)*UV.x;
	float charged=charge*UV.y;
	float blue=smoothstep(.10,.40,edge.y)*UV.x;
	col+=vec3(.008,.198,.324)*blue*(.29+.71*gleam);
	col=mix(col,vec3(.43,.80,1.)+vec3(.55,.27,.24)*UV.x,charged);
	ALBEDO=col;
}
