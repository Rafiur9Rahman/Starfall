shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://room_3d/meadow.gdshaderinc"
#include "res://room_3d/pavers.gdshaderinc"
uniform sampler2D highway : filter_linear, repeat_disable;
uniform float stile;
uniform float trough;
varying vec2 ground;

void vertex(){
	ground = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment(){
	vec2 p = ground;
	vec2 uv = (p-bounds.xy)/bounds.zw;
	float mark = texture(roads,uv).r;
	float stone = texture(highway,uv).r;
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
	// Loam is reserved for the two warning trails and the training floor.
	float grit = mark+(brush-.5)*.32;
	float edge = smoothstep(.39,.55,grit);
	float track = 1.-smoothstep(.032,.13+fwidth(mark),abs(mark-.77+(grain-.5)*.04));
	vec3 dirt = mix(vec3(.36,.153,.067),vec3(.76,.37,.145),grain*.52+fleck*.48);
	dirt *= (1.-track*.22)*(1.-.24*rain);
	dirt = mix(dirt,grass,.42*(1.-smoothstep(.35,.58,grit)));
	vec3 field_color = mix(grass,dirt,edge);
	// A continuous broad course of slate with warm sandstone shoulders.
	// The kerb follows the survey, including the inside of both forks.
	float yard = 1.-smoothstep(stile-1.,stile+1.,p.y);
	vec3 base = mix(vec3(.393,.366,.417),vec3(.58,.354,.29),yard);
	vec3 flags = pavers(p,vec2(.73,.47),.012,.068,base,vec3(.145,.124,.176));
	vec3 kerb = pavers(p+vec2(.17,.36),vec2(.56,.38),.012,.038,vec3(.74,.554,.378),vec3(.275,.186,.182));
	float wear = clamp(fwidth(stone)*.64,.012,.08);
	vec3 highroad = mix(kerb,flags,smoothstep(.817-wear,.817+wear,stone));
	highroad = mix(highroad,vec3(.221,.148,.192),.78*band(stone-.835,.032));
	highroad = mix(highroad,vec3(.93,.688,.381),.85*band(stone-.887,.016));
	highroad *= (.925+.15*patch)*(1.-rain*.23);
	float paved = smoothstep(.49-wear,.49+wear,stone+.026*(grain-.5));
	ALBEDO = mix(field_color,highroad,paved);
	ROUGHNESS = mix(1.-rain*edge*.36,.81-rain*.49,paved);
	SPECULAR = mix(.07,.28+rain*.24,paved);
}
