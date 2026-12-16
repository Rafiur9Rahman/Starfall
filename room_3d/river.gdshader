shader_type spatial;
render_mode unshaded;
uniform float flow=1.0;
void fragment(){
	vec2 p=UV*vec2(140.,33.);
	float time=TIME*flow;
	float ripple=sin(p.y*17.+sin(p.x*3.+time)+time*1.4)+sin(p.y*8.-time+p.x);
	float trail=pow(max(0.,cos(.78*p.x+ripple*.35)),6.);
	vec3 water=mix(vec3(.038,.066,.2),vec3(.15,.245,.41),.5+ripple*.22);
	water+=vec3(.72,.37,.13)*trail*smoothstep(.12,1.9,ripple);
	ALBEDO=water;
}
