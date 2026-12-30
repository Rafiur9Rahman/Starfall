shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, blend_mix;

// One family of ink strokes, shared by all 27 attacks. A stroke is a real
// quad in the world. The four corners are stored in a MultiMesh transform.
// Use an interpolated fourth corner so the silhouettes never open a gap as
// a blade trail curls. The CPU owns time, so pausing freezes even the sparks.
varying flat vec4 paint;
varying flat float kind;
varying flat float span;

void vertex() {
    VERTEX = vec3(UV, UV.x * UV.y);
    paint = COLOR;
    kind = floor(INSTANCE_CUSTOM.x * 32.0 + .5);
    // Round both ends of a stroke so the corona follows a sharp bend.
    // The local basis carries a segment in column 1 and its width in 0.
    span = 1.0;
    if (kind == 2.) {
        span = max(.005, length(MODEL_MATRIX[1].xyz) / max(.0001, length(MODEL_MATRIX[0].xyz)));
        VERTEX.y += (UV.y - .5) / span;
    }
}

float edge(float x, float w) {
    return 1.0 - smoothstep(-w, w, x);
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    vec2 a = abs(p);
    vec3 tint = paint.rgb;
    vec3 cream = vec3(1.0, .981, .87);
    float alpha = 1.;
    float w = clamp(max(fwidth(p.x), fwidth(p.y)) * .52, .006, .24);

    if (kind < .5) {
        // Simple facets link together, with no fixed border.
        tint *= .83 + .17 * UV.y;
    } else if (kind < 1.5) {
        // Ribbons have a thin pearl edge and a translucent tail.
        float u = UV.x;
        float core = exp2(-abs(u - .82) * 17.);
        tint = mix(tint * (.5 + .76 * u), cream, core);
        alpha = (1. - smoothstep(.83, 1., u)) * smoothstep(0., .71, u);
    } else if (kind < 2.5) {
        // Fine wire and a softer corona share the same stroke.
        float cap = max(.0,(1. + span)*a.y - span);
        float d = length(vec2(a.x,cap));
        float bright = edge(d - .11, w * .8);
        alpha = (1. - smoothstep(.77, 1., d)) * max(.98 * bright, exp2(-d * 4.05));
        tint = mix(tint, vec3(1.), .74 * bright);
    } else if (kind < 3.5) {
        // Four-point glints have a little warm glass at the centre.
        float d = length(p);
        float g = min(a.x, a.y) * 10. + max(a.x, a.y);
        float ray = max(0., 1. - g * g);
        tint = mix(tint, cream, smoothstep(.38, .96, ray));
        alpha = max(ray, pow(max(0.,1.-d), 3.1) * .72);
    } else if (kind < 4.5) {
        float halo = max(0., 1.-dot(p,p));
        alpha = halo * halo * (1. - .65 * length(p));
        tint = mix(tint, vec3(1.), .33 * pow(halo, 7.));
    } else if (kind < 5.5) {
        // A sliver of metal or a shooting star. Positive Y leads.
        float d = a.x + max(-p.y, p.y * 2. - 1.);
        alpha = edge(d - .92, w);
        tint = mix(tint * (.69 + .48 * UV.y), cream, .82 * edge(a.x + .64 * a.y - .6, w));
    } else if (kind < 6.5) {
        // Leaves and quills taper at both ends with a second, darker face.
        float stem = p.x - .16 * sin(3.14159 * UV.y);
        float d = abs(stem) + pow(a.y, 1.32);
        alpha = edge(d - .96, w);
        tint = mix(tint * (stem < .0 ? .69 : 1.07), cream, .74 * edge(abs(stem) - .045, w));
    } else if (kind < 7.5) {
        // A little pearl. The highlight tracks the camera, not world time.
        float d = length(p);
        vec3 n = vec3(p,sqrt(max(0.,1.-d*d)));
        float l = max(.0,dot(n,vec3(-.34,.65,.68)));
        float h = 1.-smoothstep(.04,.21,length(p-vec2(-.32,.46)));
        tint = mix(tint * (.48 + .76*l), vec3(1.), max(h,.77*pow(d,5.)));
        alpha = edge(d - .97, w);
    } else if (kind < 8.5) {
        // Honeycomb panes are transparent between the beeswax ribs.
        float d = max(a.x, dot(a, vec2(.5,.866)));
        float border = edge(abs(d-.78)-.066,w);
        float inner = edge(abs(d-.59)-.019,w);
        tint = mix(tint, cream, border*.65 + .29*inner);
        alpha = max(.21 * edge(d-.81,w), max(border,inner*.6));
    } else if (kind < 9.5) {
        // Rosebriar's double corolla, five petals, and a curled heart.
        float d = length(p);
        float theta = atan(p.y,p.x+.00001);
        float outer = .74 + .168 * cos(theta * 5.);
        float inner = .445 - .102 * cos(theta * 5. - .51);
        float lim = edge(d-outer,w);
        float heart = edge(d-.174,w);
        tint *= .78 + .34 * cos(theta*5.);
        tint = mix(tint, vec3(1.,.64,.59), .85 * max(edge(abs(d-inner)-.047,w),edge(abs(d-outer)-.038,w)));
        tint = mix(tint, vec3(1.,.91,.36), heart);
        alpha = lim;
    } else if (kind < 10.5) {
        // A luminous bead with a long, pointed tail.
        float cap = length(vec2(p.x,p.y-.29));
        float d = min(cap-.65,max(.29-p.y,abs(p.x)+p.y*.69-.63));
        tint = mix(tint,cream,.77*edge(length(p-vec2(-.2,.38))-.14,w));
        alpha = edge(d,w);
    } else if (kind < 11.5) {
        // Fine standing light inside a glass barrier.
        tint = mix(tint,cream,.54*edge(a.y-.956,w)*smoothstep(.814,.98,a.y));
        alpha = (.14+.41*pow(a.y,4.))*(1.-smoothstep(.94,1.,a.y));
    } else if (kind < 12.5) {
        // Elliptical rim with a faint aura.
        float d = abs(length(p)-.77);
        float hair = edge(d-.034,w);
        tint = mix(tint,cream,hair*.54);
        alpha = max(hair,exp2(-d*19.)*.72) * edge(d-.213,w);
    } else if (kind < 13.5) {
        // Compression wave. An opaque crest gives way to an open, dark foot.
        float l = pow(UV.x, 2.4);
        tint = mix(tint*.58, vec3(.2, .91, 1.), .12 + .84*l);
        alpha = .22 + .67 * UV.x;
    } else {
        // Starlight diffuses and tapers toward the planet at each pole.
        float falloff = smoothstep(.0,.32,1.-a.y);
        float width = mix(.3, .91, falloff);
        float distance_to_axis = a.x / width;
        tint = mix(tint*.88,vec3(1.,.93,.92),pow(max(.0,1.-distance_to_axis),7.));
        alpha = pow(max(.0,1.-distance_to_axis),1.48)*(.44+.56*falloff);
    }

    ALBEDO = tint;
    ALPHA = clamp(alpha * paint.a,0.,1.);
}
