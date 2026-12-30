shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// One packed draw for the body, gills, eyes, scales and fin membranes.
// The host clock can stop or rewind. No TIME dependence or new resources.
uniform vec3 stroke; // phase in radians, seconds, effort
uniform vec3 gait;   // tail amplitude, pressure wavelength, pectoral fan

void vertex(){
	float phase=stroke.x;
	float t=stroke.y;
	float pace=stroke.z;
	float sign_x=sign(VERTEX.x);
	float weight=UV.y;
	float x=VERTEX.x;
	float z=VERTEX.z;
	float breath=sin(t*4.1);
	// Local controls are painted by the loft. Leave each hinged base attached.
	if(UV.x>3.5){
		// Lower beak, barbels.
		VERTEX.y-=.006*weight*(.51+.48*breath);
	} else if(UV.x>2.5){
		// Gill plates.
		VERTEX.x+=.004*weight*sign_x*(.55+.45*breath);
	} else if(UV.x>1.5){
		// Spines and pelvic fins flex sideways with the passing wave.
		VERTEX.x+=.016*weight*sin(phase+z*4.6);
	} else if(UV.x>.5){
		// Alternating strokes with a subtle cup in the membrane.
		float fan=sin(phase*.5+sign_x*.64-weight*.76);
		float reach=weight*gait.z*(1.-pace*.42);
		VERTEX.y+=fan*reach;
		VERTEX.x+=sign_x*reach*(.41*fan+.11);
		VERTEX.z+=reach*.57*cos(phase*.5+sign_x*.64);
	}
	// A travelling bend accumulates behind the centre of mass. Correct the
	// cross-section with its tangent so the peduncle and tail don't stretch.
	float aft=clamp(.36-z,0.,1.);
	float amplitude=gait.x*(.47+.66*pace);
	float theta=phase-aft*gait.y;
	float dx=amplitude*aft*aft*sin(theta);
	float slope=amplitude*aft*(aft*gait.y*cos(theta)-2.*sin(theta));
	float length_correction=inversesqrt(1.+slope*slope);
	float side=VERTEX.x;
	VERTEX.x=dx+side*length_correction+.009*sin(phase+z*1.6);
	VERTEX.z-=slope*side*length_correction;
	VERTEX.z+=amplitude*amplitude*aft*aft*aft*.58;
	NORMAL.xz=mat2(vec2(1.,-slope),vec2(slope,1.))*NORMAL.xz*length_correction;
	float roll=.044*sin(phase*.5)+.015*cos(t*1.6);
	mat2 bank=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)));
	VERTEX.xy=bank*VERTEX.xy;
	NORMAL.xy=bank*NORMAL.xy;
	VERTEX.y+=.009*cos(t*2.16)-.013*x*cos(phase);
}

void fragment(){
	vec3 dye=COLOR.rgb;
	if (!OUTPUT_IS_SRGB) dye=pow(dye,vec3(2.2));
	ALBEDO=dye;
	ROUGHNESS=.54;
	METALLIC=.034;
	SPECULAR=.37;
	float edge=1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.);
	EMISSION=dye*(.11+edge*edge*.16);
}
