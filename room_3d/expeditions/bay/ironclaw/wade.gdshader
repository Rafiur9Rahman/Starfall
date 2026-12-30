shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// A contact stain and a broken curl of foam at the water line. The foot
// pose drives the patch, so the ripples stop advancing while paused.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float theta = atan(p.y, p.x + .00001);
	float s = sin(theta * 3.0 + .3) + sin(theta * 7.0 - .17);
	float dark = (1.0 - smoothstep(.1,.94,r)) * .60;
	float rim = abs(r - .405 - .019*s);
	float curl = (1.0 - smoothstep(.018,.117,rim)) * smoothstep(-.8,1.0,s+.51);
	float lip = abs(r - .69 - .049*s);
	float traces = (1.0 - smoothstep(.01,.074,lip)) * smoothstep(.23,1.0,s);
	float froth = clamp(curl + traces*.57, 0., 1.);
	ALBEDO = mix(vec3(.019,.105,.144), vec3(.79,.976,1.),froth);
	ALPHA = max(dark,.79*froth);
}
