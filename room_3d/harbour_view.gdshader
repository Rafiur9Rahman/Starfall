shader_type spatial;
render_mode unshaded, cull_disabled;

// Painted distance beyond the open sash. The near boats are separate meshes.
uniform float daylight = 1.0;
uniform float sunset = 0.0;
uniform float rain = 0.0;
uniform float seconds = 0.0;
const float HORIZON = 0.48;

void fragment() {
	vec2 p = vec2(UV.x, 1.0-UV.y);
	float x = p.x*5.0;
	float y = p.y-HORIZON;
	vec3 horizon = mix(vec3(.23,.21,.42),vec3(.98,.79,.49),daylight);
	vec3 zenith = mix(vec3(.02,.04,.17),vec3(.086,.51,.88),daylight);
	zenith = mix(zenith,vec3(.54,.18,.38),sunset);
	vec3 sky = mix(horizon,zenith,smoothstep(0.,.53,y));
	float wave = sin(x*17.+seconds*.08)*.025+sin(x*9.)*.045;
	float clouds = smoothstep(.015,.038,.074-abs(y-.29-wave));
	sky = mix(sky,horizon,clouds*.31);
	float disc = length(vec2(x-3.48,y-.23+.09*sunset));
	sky += (1.-smoothstep(.102,.108,disc))*vec3(1.,.91,.56);
	float peaks = .069+.032*sin(x*8.)+.024*sin(x*19.)+.008*sin(x*46.);
	if (y<peaks) {
		sky = mix(vec3(.05,.12,.26),vec3(.17,.46,.53),daylight);
	}
	if (y<0.) {
		float crest = sin(x*17.+y*156.+seconds+sin(8.*x+seconds))*sin(65.*y+x*2.-seconds*.73);
		float glint = smoothstep(.66,.95,crest);
		sky = mix(vec3(.01,.34,.46),vec3(.08,.74,.77),-y*2.)*(.2+.8*daylight);
		sky += vec3(.65,.82,.78)*glint*(.21+.65*exp(-abs(x-3.48)*4.));
	}
	ALBEDO = mix(sky,vec3(.24,.33,.43),rain*.53);
}
