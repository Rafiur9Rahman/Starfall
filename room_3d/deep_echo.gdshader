shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

// A single 3D plane carries glowing faults in the paving. They heat up as
// the keeper gathers strength. Their edges are broken, with no contour,
// hatching, marching timer or safe-zone colour. Physics stays in deep_floor.
uniform vec2 extent;
uniform bool cross_zone;
uniform vec4 clip_rect;
uniform float remaining : hint_range(0., 1.) = 1.;
uniform vec3 hot : source_color = vec3(1., .45, .15);
uniform vec3 core : source_color = vec3(1., .893, .57);
uniform vec3 shade : source_color = vec3(.77, .082, .052);
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

vec2 stone(vec2 tile) {
	vec3 p = fract(tile.xyx * vec3(.1093, .1937, .1379));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xx + p.yz) * p.zy);
}

// The gap between the nearest two stones opens into a crack.
float fault(vec2 pos) {
	vec2 tile = floor(pos);
	vec2 local = fract(pos);
	float near_d = 8.;
	float far_d = 8.;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 adjacent = vec2(float(i), float(j));
			vec2 delta = adjacent + .17 + .66 * stone(tile + adjacent) - local;
			float square_d = dot(delta, delta);
			far_d = min(far_d, max(near_d, square_d));
			near_d = min(near_d, square_d);
		}
	}
	return far_d - near_d;
}

void fragment() {
	// Fade individual seams with distance instead of colouring the whole floor.
	vec2 p = abs(point);
	float radial = length(p);
	float fade = 1.0 - smoothstep(.38, 1., radial / extent.x);
	if (cross_zone) {
		fade = (1. - smoothstep(.3, 1., min(p.x,p.y)/extent.y)) *
			(1. - smoothstep(.45, 1., max(p.x,p.y)/extent.x));
	} else if (extent.y > 0.) {
		fade = 1. - smoothstep(.09, .5, abs((radial-extent.y)/(extent.x-extent.y)-.5));
	}
	vec2 boundary = min(point - clip_rect.xy, clip_rect.zw - point);
	fade *= smoothstep(.0, .3, min(boundary.x, boundary.y));
	if (fade <= .001) {
		discard;
	}
	float pressure = 1. - remaining;
	vec2 q = point * 1.47;
	q += .076 * sin(q.yx * 5.4 + sin(q * 8.54));
	float gap = fault(q);
	float flare = .73 + .27 * sin(3.1 * q.x + q.y * 4.3 - pressure * 4.);
	float heat = sqrt(fade) * flare * (.61 + .39 * pressure);
	float fissure = 1. - smoothstep(.013, .05 + .088 * heat, gap);
	float halo = 1. - smoothstep(.03, .38, gap);
	ALBEDO = mix(mix(shade, hot, halo), core, fissure * heat);
	ALPHA = min(1., heat * (fissure * .83 + halo * .57 + .083));
}
