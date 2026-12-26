shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// Floor-local metres. Use the same two distances and comparisons as
// deep_floor.struck, including the clear eye of the circular band.
uniform vec2 extent;
uniform bool cross_zone;
uniform vec4 clip_rect;
uniform float remaining : hint_range(0., 1.) = 1.;
uniform vec3 border : source_color = vec3(1., .28, .32);
uniform vec3 ember : source_color = vec3(1., .842, .54);
uniform vec3 shade : source_color = vec3(.81, .052, .13);
uniform vec3 safe : source_color = vec3(.32, .96, .81);
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

void fragment() {
	vec2 p = abs(point);
	float radial = length(p);
	float d = radial - extent.x;
	float inner = -100.;
	float spread = extent.x;
	if (cross_zone) {
		d = max(max(p.x, p.y) - extent.x, min(p.x, p.y) - extent.y);
		spread = extent.y;
	} else if (extent.y > 0.) {
		inner = extent.y - radial;
		d = max(d, inner);
		spread = (extent.x - extent.y) * .5;
	}
	float aa = max(fwidth(d), .01);
	float rim = 1. - smoothstep(.065, .065 + aa, abs(d));
	float furrow = d + (1. - remaining) * spread;
	float moving = (1. - smoothstep(.027, .027 + aa, abs(furrow))) * step(d, 0.);
	// Hatching always marks the part that deals damage, even with motion reduced.
	float lines = abs(fract((point.x + point.y) * 1.55) - .5);
	float hatch = 1. - smoothstep(.048, .048 + aa, lines);
	float eye = (1. - smoothstep(.026, .026 + aa, abs(inner - .21)));
	float fill = (.276 + hatch * .24 + (1. - remaining) * .14) * (1. - smoothstep(-aa, aa, d));
	vec3 face = mix(mix(shade, border, hatch), border, rim);
	ALBEDO = mix(mix(face, ember, moving), safe, eye);
	// A player who leaves the vault is safe even if very near a warning.
	vec2 into_vault = min(point - clip_rect.xy, clip_rect.zw - point);
	float visible_area = step(0., min(into_vault.x, into_vault.y));
	ALPHA = max(max(rim, eye), max(moving, fill)) * visible_area;
}
