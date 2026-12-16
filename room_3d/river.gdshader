shader_type spatial;
render_mode unshaded;
uniform float flow=1.0;
uniform sampler2D lamps : filter_linear, repeat_disable;
uniform vec4 bounds;
// The lower lights sit on the pontoons and boats. The high band catches
// the gas lamps above the quays and bridge decks.
const float LOW_LIGHT = 1.6;
const float HIGH_LIGHT = 3.5;
varying vec2 ground;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
}
void fragment(){
	vec2 p=ground;
	float time=TIME*flow;
	float swell=sin(p.y*2.5+p.x*.81+time)+sin(p.x*2.-time*.62);
	float ripple=sin(p.y*11.+sin(p.x*3.+time)+time*1.4+swell)+sin(p.y*8.-time+p.x);
	float crest=.5+ripple*.25;
	vec2 ray=(p-CAMERA_POSITION_WORLD.xz)/max(CAMERA_POSITION_WORLD.y-MODEL_MATRIX[3].y,1.);
	vec2 distorted=p+vec2(swell*.14,ripple*.12)-bounds.xy;
	float low=texture(lamps,(distorted+ray*(LOW_LIGHT+swell*.48))/bounds.zw).r;
	float high=texture(lamps,(distorted+ray*(HIGH_LIGHT+ripple*.75))/bounds.zw).r;
	float sparkle=smoothstep(.62,.98,crest);
	vec3 water=mix(vec3(.043,.092,.225),vec3(.14,.35,.46),.33+.13*swell+.13*ripple);
	water+=vec3(.12,.19,.21)*sparkle;
	water+=vec3(1.,.53,.17)*max(low,high)*(.20+.41*crest+sparkle);
	ALBEDO=water;
}
