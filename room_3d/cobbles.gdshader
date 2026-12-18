shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec2 square;
uniform vec4 centre;
#include "res://room_3d/meadow.gdshaderinc"
uniform bool still;
const float RIPPLE_SPEED = 1.45;
const float RINGS_PER_METRE = 1.8;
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

float district(vec2 p,vec2 half_size,float rounding){
	vec2 d = abs(p) - half_size + vec2(rounding);
	return length(max(d,vec2(0.))) + min(max(d.x,d.y),0.) - rounding;
}
void fragment(){
	vec2 p = ground;
	vec2 s = p-square;
	float r = length(s);
	// Radius and material follow the street. No cuts across the entire map
	// at the Z of a shop wall. The three finishes meet over several metres.
	float court = district(p-(centre.xy+centre.zw)*.5,(centre.zw-centre.xy)*.5,5.);
	float market = 1.-smoothstep(-.22,.17,court);
	float path = texture(roads,(p-bounds.xy)/bounds.zw).r;
	float edge = max(path,market);
	float orchard = 1.-smoothstep(0.,7.,district(p-vec2(-120.,-34.),vec2(33.,28.),9.));
	float apron = min(min(court,length(p-vec2(89.,-6.))-16.),length(p-vec2(69.,88.))-11.);
	float town = 1.-smoothstep(-1.,10.,apron);
	float footprint = length(fwidth(p));
	float detail = 1.-smoothstep(.045,.32,footprint);
	float fleck = mix(.5,random_cell(floor(p*46.0)),detail);
	float noise_offset = (field(p*4.6)-.5)*.23+(field(p*15.)-.5)*.14;
	// Keep a true stone edge in town. Out in the gardens, small variations
	// in the bank soften the outline without a tuft growing on the paving.
	float lip = edge+noise_offset*mix(.65,.09,town)*(1.+orchard);
	float paved = smoothstep(.434,.546,lip);
	// Public buildings have a light continuous apron and a divided brass
	// border. Follow the south row around the foot of the square.
	float street = min(district(p-vec2(-17.,.82),vec2(33.,3.47),1.35),length(s)-7.);
	street = min(street,district(p-vec2(33.,.63),vec2(17.,3.29),2.));
	float outer = max(1.-smoothstep(.59,.67,edge),market*smoothstep(.0,.07,street));
	vec3 cobble = pavers(p,vec2(.51,.345),.008,.066,vec3(.45,.335,.36),vec3(.185,.134,.175));
	vec3 porch = pavers(p+vec2(.56,.1),vec2(.66,.52),.009,.041,vec3(.685,.49,.395),vec3(.26,.158,.165));
	vec3 stone = mix(cobble,porch,outer);
	float lining = max(band(street-.12,.026),band(street-.255,.017))*market;
	stone = mix(stone,vec3(.85,.56,.29),lining);
	stone = mix(stone,vec3(.88,.62,.339),band(edge-.57,.016));
	vec3 garden = pavers(p,vec2(.86,.59),.013,.084,vec3(.748,.629,.522),vec3(.29,.216,.207));
	stone = mix(garden,stone,town);
	// Narrow sandstone edging, worn away as the lane becomes a farm track.
	float kerb = (1.-smoothstep(.584,.618,lip))*(1.-orchard);
	float glint = band(lip-.532,.013);
	vec3 coping = mix(vec3(.46,.303,.247),vec3(.80,.634,.445),smoothstep(.49,.55,lip));
	coping *= .96+.10*field(11.*p)+.13*glint;
	stone = mix(stone,coping,kerb);
	stone *= 1.-.22*band(lip-.617,.012)*(1.-orchard);
	float mellow = field(p*2.4)*.54+field(p*10.)*.36+.10*fleck;
	vec3 loam = mix(vec3(.465,.247,.13),vec3(.87,.595,.326),mellow);
	stone = mix(stone,loam,orchard)*(.957+.086*fleck);
	// The star in the square continues the inlay on the shop floor.
	float a = atan(s.y,s.x);
	float star = 3.08 + .95*pow(abs(cos(4.*a)),6.);
	float ring = max(band(r-4.68,.067),band(r-4.39,.024));
	float diamonds = band(abs(r-4.54)+abs(sin(a*16.))*.44,.14);
	stone = mix(stone,vec3(.14,.10,.24),.48*(1.-smoothstep(4.58,4.68,r)));
	stone = mix(stone,vec3(.88,.56,.19),max(max(ring,diamonds),band(r-star,.043)));
	float wet = sin(p.y*3.+p.x+sin(5.*p.x))+cos(.83*p.x-2.*p.y)+.24*fleck;
	// Broad pools of colour, then small brush marks and worn path shoulders.
	float patch = field(p);
	float grain = field(p*6.3);
	float brush = field(p*vec2(17.,29.));
	float cover = patch + (grain-.5)*.37 + (brush-.5)*.19*detail;
	vec3 lawn = meadow_tint(p,cover);
	float worn = smoothstep(.27,.51,path+(grain-.5)*.43);
	float earth = 1.-smoothstep(.1,.23,cover);
	vec3 clay = mix(vec3(.29,.208,.161),vec3(.68,.49,.25),grain);
	lawn = mix(lawn,clay,max(worn,earth)*.89*(1.-rain*.23));
	float moss = smoothstep(.45,.76,cover)*(1.-market)*(1.-smoothstep(.53,.83,path));
	stone = mix(stone,lawn,(.46*moss+.36*(1.-smoothstep(.42,.84,edge+noise_offset)))*(1.-town));
	// The hollow spots catch rain first. Restrict the little rings to
	// near, visible puddles, leaving distant paving and lawns calm.
	float damp = smoothstep(-.9,.33,wet);
	float puddle = rain*(1.-damp);
	stone *= 1.-.23*rain;
	if (puddle>.04 && detail>.1 && paved>.5 && !still) {
		vec2 drops = p*RINGS_PER_METRE;
		vec2 cell_id = floor(drops);
		vec2 offset = vec2(random_cell(cell_id+23.),random_cell(cell_id.yx+59.));
		float phase = fract(TIME*RIPPLE_SPEED+random_cell(cell_id));
		float radius = length(fract(drops)-mix(vec2(.36),vec2(.64),offset));
		float ring = 1.-smoothstep(.01,.027+min(.04,footprint),abs(radius-.32*phase));
		stone += vec3(.19,.25,.32)*puddle*ring*detail*(1.-phase);
	}
	ALBEDO = mix(lawn,stone,paved);
	ROUGHNESS = mix(1.,mix(.55,.86,damp)-rain*.27,paved*(1.-.55*orchard));
	SPECULAR = (.27+.26*rain)*paved;
}
