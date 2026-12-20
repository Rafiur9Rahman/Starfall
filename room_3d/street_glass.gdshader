shader_type spatial;
render_mode unshaded, cull_disabled;

// A single compressed sheet supplies four views of this building by day
// (left column) and night (right). The view changes with the eye ray, not
// the screen. Leave room for two texels at each edge of a tile.
uniform sampler2D street : source_color, filter_linear, repeat_disable;
uniform vec2 pane_origin;
uniform vec2 tan_half_fov;
uniform float wall_row;
uniform float range_m = 17.0;
uniform float lamp_power = 0.0;
uniform float rain = 0.0;
uniform bool still = false;
uniform vec4 horizon : source_color = vec4(0.55,0.72,0.92,1.0);
uniform vec4 sky_top : source_color = vec4(0.32,0.53,0.88,1.0);
uniform float stars;
varying vec3 ray;
varying vec2 aperture;

void vertex() {
	vec3 eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
	ray = VERTEX-eye;
	aperture = pane_origin+VERTEX.xy;
}

float drops(vec2 p) {
	return fract(sin(dot(p,vec2(79.3, 237.8)))*1519.16);
}

void fragment() {
	vec2 slope = ray.xy/max(-ray.z,0.01) + aperture/range_m;
	// Roll off extreme angles smoothly so looking along a wall never
	// stretches its last column or samples the next shop window.
	vec2 uv = 0.5 + vec2(0.495,-0.49)*tanh(slope/tan_half_fov);
	vec2 cell = vec2(uv.x*0.5,(uv.y+wall_row)*0.25);
	vec3 day = texture(street,cell).rgb;
	vec3 night = texture(street,cell+vec2(0.5,0.0)).rgb;
	vec3 view_colour = mix(day,night,smoothstep(0.02,0.94,lamp_power));
	vec3 haze = mix(horizon.rgb,sky_top.rgb,1.0-uv.y);
	vec3 glass = mix(view_colour,haze,0.055+0.12*rain);
	glass *= mix(vec3(0.97,1.0,1.0),vec3(0.62,0.72,0.84),rain);
	glass *= mix(vec3(1.0),vec3(1.0,0.81,0.67),max(horizon.r-horizon.b,0.0));
	if (rain>0.01) {
		vec2 p = vec2((UV.x+UV.y*0.18)*45.0, (UV.y-(still ? 0.0 : TIME*1.27))*10.0);
		float drop = step(0.89,drops(floor(p))) * (1.0-smoothstep(0.03,0.18,abs(fract(p.x)-0.5)));
		glass += vec3(0.35,0.42,0.48)*rain*drop*(1.0-smoothstep(0.0,0.45,fract(p.y)));
	}
	ALBEDO = glass;
}
