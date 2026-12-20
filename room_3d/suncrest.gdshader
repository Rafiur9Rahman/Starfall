shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://room_3d/meadow.gdshaderinc"
#include "res://room_3d/pavers.gdshaderinc"
uniform float stile;
uniform float trough;
varying vec2 ground;

void vertex(){
	ground = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment(){
	vec2 p = ground;
	float mark = texture(roads,(p-bounds.xy)/bounds.zw).r;
	float patch = field(p);
	float grain = field(p*4.6);
	float fleck = field(p*18.);
	float brush = patch+(grain-.5)*.36+(fleck-.5)*.17;
	float hill = (1.-smoothstep(trough-23.,trough,p.y))*smoothstep(stile-5.,stile+6.,p.y);
	vec3 grass = meadow_tint(p,brush);
	float rows = sin(.82*p.x+.4*sin(.35*p.y)+.07*p.y)*.5+.5;
	vec3 corn = mix(vec3(.46,.24,.044),vec3(.94,.61,.115),brush*.8+rows*.25);
	// Wide swaths remain visible beyond the small moving grass grid.
	float furrow = .5+.5*sin(1.82*p.x+.12*p.y+.24*sin(.4*p.y));
	corn *= .80+.20*smoothstep(.0,.27+fwidth(furrow),furrow);
	grass = mix(grass,corn,hill);
	float edge = smoothstep(.035,.24,mark+.12*(brush-.5));
	float track = 1.-smoothstep(.032,.103+fwidth(mark),abs(mark-.69+(grain-.5)*.027));
	float moss = smoothstep(.77,.97,mark)*smoothstep(.31,.68,brush);
	vec3 dirt = mix(vec3(.45,.23,.115),vec3(.84,.49,.25),grain*.55+fleck*.45);
	dirt *= (1.-track*.26)*(1.-.26*rain);
	dirt = mix(dirt,grass,moss*.35);
	float yard = 1.-smoothstep(stile-1.,stile+1.,p.y);
	vec3 brick = pavers(p,vec2(.68,.41),.011,.055,vec3(.58,.354,.29),vec3(.245,.14,.18));
	vec3 dust = mix(dirt,brick*(1.-rain*.17),yard);
	ALBEDO = mix(grass,dust,edge);
	ROUGHNESS = 1.-rain*edge*.55;
}
