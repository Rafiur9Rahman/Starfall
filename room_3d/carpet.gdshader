shader_type spatial;
render_mode specular_disabled,cull_disabled;
uniform vec2 dimensions;
uniform bool oval = false;
uniform vec4 velvet : source_color = vec4(.27,.13,.47,1.0);
uniform vec4 hem : source_color = vec4(.57,.18,.38,1.0);
uniform vec4 braid : source_color = vec4(.99,.68,.26,1.0);
uniform float weave = 170.0;

float band(float d, float width) {
	float aa = max(fwidth(d)*0.6,.001);
	return 1.0 - smoothstep(width-aa,width+aa,abs(d));
}
float star(vec2 p, float size) {
	p = abs(p);
	return 1.0-smoothstep(size-.006,size+.006,max(p.x,p.y) + 3.6*min(p.x,p.y));
}
void fragment(){
	vec2 p = (UV-.5)*dimensions;
	vec2 edge = dimensions*.5-abs(p);
	float d = min(edge.x,edge.y);
	float a = atan(p.y,p.x);
	float r = length(p);
	float u = edge.x < edge.y ? p.y : p.x;
	if (oval) {
		d = (0.5-length(UV-0.5))*dimensions.y;
		if(d<0.0){discard;}
		u = a*dimensions.x*.5;
	}
	vec3 cloth = mix(velvet.rgb,hem.rgb,1.0-smoothstep(.04,.30,d));
	float line = band(d-.045,.011) + band(d-.082,.008) + band(d-.212,.012) + band(d-.257,.005);
	float loop = abs(fract(u*4.0)-.5)*.13 + abs(d-.148);
	line += band(loop-.046,.007);
	line += band(d-.289-.026*sin(u*28.0),.005);
	vec2 motes = fract((p+vec2(.22,.22))/.44)-.5;
	line += star(motes,.080) * .65;
	float radius = min(dimensions.x,dimensions.y)*.29;
	vec2 central = p/radius;
	line += band(r-radius,.009) + band(r-radius*.93,.004);
	line += band(r-radius*.72,.008) * step(.15,cos(a*12.0));
	line += star(central,.89)+star(mat2(vec2(.707,-.707),vec2(.707,.707))*central,.63);
	line += band(r-radius*.28,.01);
	float fibre = fract(dot(floor(UV*dimensions*weave),vec2(.748,.619)));
	ALBEDO = mix(cloth,braid.rgb,clamp(line,0.0,1.0))*(.93+.10*fibre);
	ROUGHNESS = .95;
}
