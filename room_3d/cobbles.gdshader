shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec2 square;
uniform vec4 centre;
uniform vec4 bounds;
uniform sampler2D roads : filter_linear, repeat_disable;
varying vec2 ground;
void vertex(){
	ground = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
float random_cell(vec2 a){
	return fract(52.982 * fract(dot(a,vec2(0.06711,0.00584))));
}
float band(float distance, float width){
	float aa = clamp(fwidth(distance),0.001,0.04);
	return 1.-smoothstep(width-aa,width+aa,abs(distance));
}
void fragment(){
	vec2 p = ground;
	vec2 s = p-square;
	float r = length(s);
	float sidewalk = abs(p.y+2.45);
	vec2 inside = min(p - centre.xy,centre.zw - p);
	float market = smoothstep(-1.5,0.0,min(inside.x,inside.y));
	float path = texture(roads,(p-bounds.xy)/bounds.zw).r;
	float paved = max(market, smoothstep(.45,.55,path));
	float promenade = centre.w-6.0;
	bool flag = p.y < -2.45 || p.y > promenade || (p.x<10.0 && p.y>4.35);
	vec2 tile = flag ? vec2(.90,.70) : vec2(.54,.35);
	vec2 cell = p/tile;
	cell.x += 0.50*mod(floor(cell.y),2.0);
	vec2 id = floor(cell);
	float hash = random_cell(id);
	vec2 f = fract(cell);
	vec2 edge = (0.5-abs(f-.5))*tile;
	float joint = min(edge.x,edge.y)-.005*hash;
	float aa = clamp(fwidth(p.y),0.002,0.05);
	float detail = 1.-smoothstep(.045,.32,length(fwidth(p)));
	float mortar = mix(.96,smoothstep(.002,.018+aa*.25,joint),detail);
	float fleck = random_cell(floor(p*46.0));
	vec3 stone = flag ? vec3(.42,.34,.39) : vec3(.21,.20,.29);
	stone = mix(stone,stone.bgr,hash*.36);
	stone *= mix(.95,.79+.30*hash+.07*fleck,detail) * (.48+.52*mortar);
	stone += vec3(.081,.071,.085)*band(joint-.022,.01)*detail;
	float trim = max(band(sidewalk,.045),band(p.y-promenade,.055));
	trim = max(trim,band(p.y-4.35,.045)*(1.-smoothstep(9.5,10.0,p.x)));
	trim = mix(band(path-.64,.06),trim,market);
	stone = mix(stone*1.06 + vec3(.11,.087,.021),stone,market);
	stone = mix(stone,vec3(.76,.55,.32),trim);
	// The star in the square continues the inlay on the shop floor.
	float a = atan(s.y,s.x);
	float star = 3.08 + .95*pow(abs(cos(4.*a)),6.);
	float ring = max(band(r-4.68,.067),band(r-4.39,.024));
	float diamonds = band(abs(r-4.54)+abs(sin(a*16.))*.44,.14);
	stone = mix(stone,vec3(.14,.10,.24),.48*(1.-smoothstep(4.58,4.68,r)));
	stone = mix(stone,vec3(.88,.56,.19),max(max(ring,diamonds),band(r-star,.043)));
	float wet = sin(p.y*3.+p.x+sin(5.*p.x))+cos(.83*p.x-2.*p.y)+.24*fleck;
	vec2 tuft = floor(p*6.);
	float patch = .5 + .17*sin(p.x*.7+p.y*.4)+.15*cos(p.y*1.3)+.22*random_cell(tuft);
	vec3 lawn = mix(vec3(.06,.19,.15),vec3(.30,.52,.23),patch);
	lawn += vec3(.34,.24,.09)*step(.989,random_cell(tuft+71.))*detail;
	ALBEDO = mix(lawn,stone,paved);
	ROUGHNESS = mix(1.,mix(.33,.76,smoothstep(-.9,.33,wet)),paved);
	SPECULAR = .34*paved;
}
