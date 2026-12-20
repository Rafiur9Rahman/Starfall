float random_cell(vec2 a){
	return fract(52.982 * fract(dot(a,vec2(0.06711,0.00584))));
}
float band(float distance, float width){
	float aa = clamp(fwidth(distance),0.001,0.04);
	return 1.-smoothstep(width-aa,width+aa,abs(distance));
}
float shade_id(vec2 p){
	vec3 u=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	u+=dot(u,u.yxz+33.33);
	return fract((u.x+u.y)*u.z);
}
vec3 pavers(vec2 p,vec2 size,float margin,float rounding,vec3 base,vec3 joint){
	float id_y=floor(p.y/size.y);
	float off=mod(id_y,2.)*.5+(shade_id(vec2(id_y,21.))-.5)*.13;
	vec2 n=vec2(p.x/size.x+off,p.y/size.y);
	vec2 id=floor(n);
	float tone=shade_id(id);
	float rad=rounding*(.84+.35*tone);
	vec2 uv=(fract(n)-.5)*size;
	vec2 edge=abs(uv)-.5*size+vec2(rad);
	float shape=length(max(edge,vec2(0.)))+min(max(edge.x,edge.y),0.)-rad;
	float aa=clamp(length(fwidth(p)),.002,.05)*.55;
	float grout=1.-smoothstep(-aa,aa,shape+margin);
	float bevel=smoothstep(-.046,-.003,shape);
	vec2 norm=normalize(sign(uv)*max(edge,vec2(.00001)));
	float rim=dot(norm,vec2(-.55,-.75))*.26*bevel;
	vec3 stone=mix(base,base.bgr,tone*.20)*(.89+tone*.25+rim);
	return mix(base*.965,mix(joint,stone,grout),1.-smoothstep(.048,.29,2.*aa+max(fwidth(p.x),fwidth(p.y))));
}
