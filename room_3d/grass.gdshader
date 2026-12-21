shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled;
#include "res://room_3d/breeze.gdshaderinc"
#include "res://room_3d/meadow.gdshaderinc"

uniform sampler2D paving : filter_linear, repeat_disable;
uniform sampler2D clearings : filter_linear, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform vec2 relief_origin;
uniform float relief_step;
uniform vec4 valley;
uniform sampler2D trail : filter_linear, repeat_disable;
uniform sampler2D hillside : filter_linear, repeat_disable;
uniform vec4 pond;
uniform vec2 grain_band;
uniform float reach;
uniform vec2 field_center;
uniform float blade_bend = .14;
varying vec3 shade;

void vertex() {
	// UV is the per-vertex offset from a tuft's root. Every vertex of a
	// flower samples the same ground, even where paths cross a tile.
	vec2 p = VERTEX.xz - UV;
	vec2 uv = (p-bounds.xy)/bounds.zw;
	float path = textureLod(roads,uv,0.).r;
	float soil = textureLod(clearings,uv,0.).r * (1.-smoothstep(.16,.44,path));
	float height = 0.;
	bool outside = false;
	float wheat = 0.;
	vec2 lane = (p-valley.xy)/valley.zw;
	if (all(greaterThanEqual(lane,vec2(0.))) && all(lessThanEqual(lane,vec2(1.)))) {
		height = textureLod(hillside,vec2(.5,(p.y-valley.y+.5)/(valley.w+1.)),0.).r;
		soil = 1.-smoothstep(.0,.15,textureLod(trail,lane,0.).r);
		wheat = smoothstep(grain_band.x,grain_band.x+8.,p.y)*(1.-smoothstep(grain_band.y-11.,grain_band.y,p.y));
		if (all(lessThan(abs(p-pond.xy),pond.zw))) {
			soil = 0.;
		}
	} else if (any(lessThan(uv,vec2(0.))) || any(greaterThan(uv,vec2(1.)))) {
		vec2 grid = (p-relief_origin)/relief_step;
		height = textureLod(relief,(grid+.5)/vec2(textureSize(relief,0)),0.).r;
		outside = true;
		vec2 stone = (p-relief_origin+.5)/vec2(textureSize(paving,0));
		vec2 tracks = textureLod(paving,stone,0.).rg;
		float road = max(tracks.r,tracks.g);
		soil = smoothstep(.01,.55,height)*(1.-smoothstep(.34,.48,road))*(1.-smoothstep(56.,67.,height));
		if(p.x>bounds.x && p.x<bounds.x+bounds.z && p.y>=valley.y+valley.w && p.y<bounds.y){
			soil = 0.;
		}
		if (any(lessThan(grid,vec2(0.))) || any(greaterThan(grid,vec2(textureSize(relief,0))))) {
			soil = 0.;
		}
	}
	float distance_fade = 1.-smoothstep(reach*.54,reach,distance(p,field_center));
	float patch = field(p);
	float growth = smoothstep(.07,.63,patch*.65 + UV2.x*.35);
	float size = distance_fade*soil*growth;
	float wave = gust(p);
	float swish = .3*breeze*sin(dot(p,vec2(2.1,1.4))-wind_clock*3.6);
	float bend = blade_bend*(wave+swish)*UV2.y;
	VERTEX.xz = p+size*(UV+DOWNWIND*bend);
	VERTEX.y = VERTEX.y*size*(1.+wheat*1.42)+height;
	NORMAL = vec3(0.,1.,0.);
	vec3 base = outside ? wild_tint(p,patch,height) : meadow_tint(p,patch);
	vec3 blade = base*mix(.81,1.24,UV2.y) + vec3(.11,.09,.015)*UV2.y;
	vec3 straw = mix(vec3(.44,.19,.03),vec3(1.,.73,.095),UV2.y)*(.68+.51*patch);
	blade = mix(blade,straw,wheat);
	shade = mix(blade*(1.+wave*.09),COLOR.rgb,COLOR.a);
}
void fragment() {
	// Light both sides from above as a continuous carpet of grass.
	NORMAL = VIEW_MATRIX[1].xyz;
	ALBEDO = shade;
	ROUGHNESS = 1.;
}
