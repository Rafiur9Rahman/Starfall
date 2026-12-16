shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec2 room;
uniform float course = 0.31;
uniform float length_m = 2.32;
uniform vec4 moon : source_color = vec4(0.15,0.32,0.73,1.0);
uniform vec4 oak : source_color = vec4(0.49,0.24,0.18,1.0);

float hash(vec2 v) {
	return fract(52.982 * fract(dot(v,vec2(.06711056,.00583715))));
}
void fragment() {
	vec2 p = (UV-0.5) * room;
	float row = floor(p.y / course);
	vec2 cell = vec2(p.x / length_m + 0.41 * row,p.y / course);
	vec2 q = fract(cell);
	vec2 edge = min(q,1.0-q) * vec2(length_m,course);
	float join = min(edge.x,edge.y);
	float board = hash(floor(cell));
	float wave = sin(p.x*2.0 + board*7.0) * .9 + sin(p.x*5.0+row) * .28;
	float grain = sin(q.y*49.0 + wave + sin(q.y*21.0+wave));
	float nail = length(edge-vec2(.05,.053));
	float shade = .76 + board*.35 + grain*.05 + hash(floor(p*90.0))*.046;
	float filter_m = max(.007, fwidth(p.y));
	shade *= mix(.44,1.0,smoothstep(.001,.009+filter_m,join));
	shade += .12 * (1.0-smoothstep(.0,.007+filter_m,abs(join-.014)));
	shade *= mix(.37,1.0,smoothstep(.008,.014,nail));
	vec2 wall = (0.5-abs(UV))*room;
	shade *= .55+.45*smoothstep(.0,1.25,min(wall.x,wall.y));
	ALBEDO = oak.rgb * shade;
	// A dim projection of the rear mullions falls diagonally across the oak.
	vec2 beam = vec2(p.x+0.59*(p.y+5.9), p.y+4.);
	vec2 pane = abs(fract(beam/vec2(.54,.85)+.5)-.5);
	float glass = (1.0-smoothstep(.31,.48,pane.x))*(1.0-smoothstep(.35,.47,pane.y));
	float spill = (1.0-smoothstep(2.28,2.77,abs(beam.x))) * (1.0-smoothstep(.9,2.05,abs(beam.y)));
	EMISSION = moon.rgb * spill * (.07+.33*glass) * shade;
	ROUGHNESS = .66 + board*.15;
}
