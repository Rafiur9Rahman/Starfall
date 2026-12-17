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
	float footprint = length(fwidth(p));
	float detail = 1.-smoothstep(.045,.32,footprint);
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
	stone = mix(stone,lawn,.65*moss*(1.-.81*mortar));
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
	ROUGHNESS = mix(1.,mix(.55,.86,damp)-rain*.27,paved);
	SPECULAR = (.27+.26*rain)*paved;
}
