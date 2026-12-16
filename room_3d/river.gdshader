shader_type spatial;
render_mode unshaded;
uniform float flow=1.0;
uniform sampler2D lamps : filter_linear, repeat_disable;
uniform vec4 bounds;
uniform vec4 reflected_sky : source_color;
uniform vec3 sun_dir;
uniform float daylight;
uniform float lamp_power = 1.0;
uniform float sunlight;
uniform float rain;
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
	ripple+=rain*.5*sin(25.*p.y-36.*p.x+time*5.);
	float crest=.5+ripple*.25;
	vec2 ray=(p-CAMERA_POSITION_WORLD.xz)/max(CAMERA_POSITION_WORLD.y-MODEL_MATRIX[3].y,1.);
	vec2 distorted=p+vec2(swell*.14,ripple*.12)-bounds.xy;
	float low=texture(lamps,(distorted+ray*(LOW_LIGHT+swell*.48))/bounds.zw).r;
	float high=texture(lamps,(distorted+ray*(HIGH_LIGHT+ripple*.75))/bounds.zw).r;
	float sparkle=smoothstep(.62,.98,crest);
	vec3 deep=mix(vec3(.036,.066,.168),vec3(.052,.29,.42),daylight);
	vec3 shallow=mix(vec3(.12,.27,.42),vec3(.26,.63,.68),daylight);
	vec3 water=mix(deep,shallow,.33+.13*swell+.13*ripple);
	vec3 sight=normalize(vec3(ray.x,1.,ray.y));
	water=mix(water,reflected_sky.rgb,(.14+.46*pow(1.-sight.y,2.))*(.92+.08*swell));
	// A broken path of sunlight across the water, opening onto the
	// western bank at sunset. Ripple noise breaks up its edges.
	float track=max(0.,dot(normalize(sight+vec3(.08*ripple,0.,.04*swell)),sun_dir));
	water+=sunlight*vec3(1.,.61,.22)*pow(track,28.)*(.15+.18*crest+sparkle);
	water+=vec3(.12,.19,.21)*sparkle;
	water+=lamp_power*vec3(1.,.53,.17)*max(low,high)*(.20+.41*crest+sparkle);
	ALBEDO=water;
}
