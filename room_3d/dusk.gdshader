shader_type sky;
uniform float horizon_fade = 0.0;
uniform vec3 horizon_colour : source_color;
float hash(vec2 p) {
	return fract(52.982*fract(dot(p,vec2(.06711,.00584))));
}
void sky() {
	vec3 dir = EYEDIR;
	float y = max(0.,dir.y);
	vec3 sky = mix(vec3(.94,.42,.39),vec3(.24,.185,.49),smoothstep(-.10,.24,y));
	sky = mix(sky,vec3(.045,.044,.175),smoothstep(.15,.66,y));
	vec2 grid = vec2(atan(dir.z,dir.x),asin(clamp(y,0.,1.)))*82.;
	float v = hash(floor(grid));
	float size = smoothstep(.935,1.,v)*.13;
	sky += vec3(.95,.79,.57)*step(.935,v)*smoothstep(.14,.36,y)*(1.-smoothstep(.0,size+.01,length(fract(grid)-.5)));
	float moon = length(dir-normalize(vec3(.92,.47,.13)));
	sky += vec3(.57,.36,.23)*pow(max(0.,1.-moon*2.8),4.);
	sky = mix(sky,vec3(1.,.94,.73),1.-smoothstep(.075,.076,moon));
	if (horizon_fade > 0.0) {
		sky = mix(horizon_colour,sky,smoothstep(0.0,horizon_fade,y));
	}
	COLOR=sky;
}
