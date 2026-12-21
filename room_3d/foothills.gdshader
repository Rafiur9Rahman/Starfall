shader_type spatial;
render_mode specular_schlick_ggx;
#include "res://room_3d/meadow.gdshaderinc"
#include "res://room_3d/pavers.gdshaderinc"

uniform sampler2D relief : filter_linear, repeat_disable;
uniform sampler2D paving : filter_linear, repeat_disable;
uniform vec2 relief_origin;
uniform float relief_step;
uniform vec4 belt;
uniform float inlet;
uniform float mask_span;
uniform vec2 square_at;
uniform vec4 enamel : source_color;
uniform float tips;
varying vec3 location;
varying float rock;

void vertex() {
	vec2 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	vec2 duv = 1./vec2(textureSize(relief,0));
	vec2 uv = ((p-relief_origin)/relief_step+.5)*duv;
	float left = textureLod(relief,uv-vec2(duv.x,0.),0.).r;
	float right = textureLod(relief,uv+vec2(duv.x,0.),0.).r;
	float front = textureLod(relief,uv-vec2(0.,duv.y),0.).r;
	float back = textureLod(relief,uv+vec2(0.,duv.y),0.).r;
	VERTEX.y = textureLod(relief,uv,0.).r;
	NORMAL = normalize(vec3(left-right,2.*relief_step,front-back));
	rock = 1.-NORMAL.y;
	location = vec3(p.x,VERTEX.y,p.y);
}

// Compass rose laid into the same surface as the flags. The opposite
// edges of a tile share world coordinates, so there are no depth seams.
vec3 inlay(vec2 local, float radius, vec3 tint, float grain, float pixel) {
	float wedge = atan(local.y,local.x+0.0001)*tips/6.2831853;
	float side = fract(wedge+.5);
	float kite = radius*(1.+abs(side-.5)*2.25);
	float fade = 1.-smoothstep(.12,.35,pixel);
	vec3 gold = vec3(.91,.55,.22);
	vec3 stone = mix(enamel.rgb,vec3(.94,.79,.56),.14+grain*.12);
	float spoke = 1.-smoothstep(4.7-pixel,4.7+pixel,kite);
	stone = mix(stone,mix(gold,vec3(.98,.86,.66),step(.5,side)),spoke);
	stone = mix(stone,gold,1.-smoothstep(.59-pixel,.59+pixel,radius));
	float rings = min(abs(radius-4.97),abs(radius-5.44));
	stone = mix(stone,gold,1.-smoothstep(.065-pixel,.065+pixel,rings));
	return mix(tint,stone,fade*.88*(1.-smoothstep(5.55-pixel,5.55+pixel,radius)));
}

void fragment(){
	vec2 p = location.xz;
	vec2 uv = (p-relief_origin+.5)/vec2(textureSize(paving,0));
	vec2 tracks = (.5-texture(paving,uv).rg)*mask_span;
	float stone = tracks.r;
	float grain = field(p*4.6);
	float fleck = field(p*18.);
	float brush = field(p)+(grain-.5)*.36+(fleck-.5)*.17;
	vec3 grass = wild_tint(p,brush,location.y);
	vec3 crag = mix(vec3(.16,.13,.19),vec3(.47,.39,.36),brush);
	float frost = smoothstep(51.,65.,location.y+brush*13.);
	grass = mix(grass,mix(crag,vec3(.51,.56,.67),frost*.64),smoothstep(.04,.23,rock));
	grass = mix(vec3(.65,.493,.26)*(.8+.32*brush),grass,smoothstep(-.12,.64,location.y+grain*.38));
	// Ragged umber trails meet the unbroken stone edge at the turnoff.
	float dirt = 1.-smoothstep(-.18,.25,tracks.g+(grain-.5)*.86+(fleck-.5)*.61);
	vec3 track = mix(vec3(.28,.087,.049),vec3(.62,.258,.09),brush);
	track = mix(track,vec3(.79,.51,.28),smoothstep(.81,.92,fleck)*.64);
	grass = mix(grass,track*(1.-rain*.32),dirt);
	vec3 base = mix(vec3(.393,.366,.417),vec3(.266,.299,.36),frost);
	vec3 flags = pavers(p,vec2(.73,.47),.012,.068,base,vec3(.145,.124,.176));
	vec3 kerb = pavers(p+vec2(.17,.36),vec2(.56,.38),.012,.038,vec3(.74,.554,.378),vec3(.275,.186,.182));
	float wear = clamp(fwidth(stone)*.59,.01,.15);
	vec3 road = mix(flags,kerb,smoothstep(-.52-wear,-.52+wear,stone));
	road = mix(road,vec3(.221,.148,.192),.78*band(stone+.55,.052));
	road = mix(road,vec3(.93,.688,.381),.85*band(stone+.63,.026));
	vec2 local = p-square_at;
	float radius = length(local);
	float pixel = clamp(fwidth(radius),.005,.5);
	if (radius < 34.) {
		float dye = .36*(1.-smoothstep(13.,34.,radius));
		road = mix(road,road*(enamel.rgb+vec3(.52)),dye);
		if (radius<6.) {
			road = inlay(local,radius,road,brush,pixel);
		}
	}
	road *= (.925+.15*field(p))*(1.-rain*.23);
	float paved = 1.-smoothstep(-wear,wear,stone+.05*(grain-.5));
	// Use the original detailed city banks and exact height at each bridge.
	if ((p.x>=bounds.x && p.x<=bounds.x+bounds.z && p.y>=inlet && p.y<=bounds.y+bounds.w) ||
		(p.x>=belt.x && p.x<=belt.z && p.y>=belt.y && p.y<=belt.w)) {
		discard;
	}
	ALBEDO = mix(grass,road,paved);
	ROUGHNESS = mix(1.,.81-rain*.49,paved);
	SPECULAR = mix(.07,.28+rain*.24,paved);
}
