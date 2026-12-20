shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;

// The plane stays perpendicular to the shot. Keep all animation keyed to
// authored time for slow playback, stepping and an indefinite held charge.
uniform float ink : hint_range(0.,1.) = 1.;
uniform float turn = 0.;
uniform float focus : hint_range(0.,1.) = 0.;
uniform float strength : hint_range(0.,1.) = 1.;
uniform float release : hint_range(0.,1.) = 0.;
uniform float flare : hint_range(0.,1.) = 0.;
uniform vec3 amethyst : source_color = vec3(.63,.39,1.);
uniform vec3 moonlit : source_color = vec3(.93,.87,1.);
uniform vec3 gilt : source_color = vec3(1.,.82,.47);

vec2 spin(vec2 p,float a){
	float s=sin(a), c=cos(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
vec2 repeat_sector(vec2 p,float count,float offset){
	float sector = TAU/count;
	float angle = atan(p.y,p.x)+offset;
	float a = mod(angle+.5*sector,sector)-.5*sector;
	return length(p)*vec2(cos(a),sin(a));
}
float line_to(vec2 p,vec2 a,vec2 b){
	vec2 h=p-a;
	vec2 d=b-a;
	return length(h-d*clamp(dot(h,d)/dot(d,d),0.,1.));
}
float diamond(vec2 p,vec2 span){
	return (dot(abs(p),1./span)-1.)*min(span.x,span.y);
}
float sparkle(vec2 p,float size){
	vec2 q=abs(p);
	if(q.x<q.y)q=q.yx;
	return line_to(q,vec2(size,0.),vec2(.205*size)) * sign(q.y+.258*q.x-.258*size);
}
float mark(float d, float width, float aa){
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}

void fragment(){
	vec2 p=vec2(UV.x-.5,.5-UV.y)*2.64;
	float r=length(p);
	float aa=clamp(.57*length(fwidth(p)),.0025,.028);
	float t=turn;
	float angle=atan(p.y,p.x);
	float progress=abs(fract((angle+.41)/PI)-.5)*2.;
	float write=1.-smoothstep(ink*1.35-.325,ink*1.35+.008,progress);
	float engraved=smoothstep(.32,.95,ink);
	float core=smoothstep(.1,.78,ink);
	vec2 outer=repeat_sector(p,8.,t*.62);
	vec2 card=repeat_sector(p,4.,t*.62);
	vec2 inner=repeat_sector(p,8.,-t*.34);
	vec2 rays=repeat_sector(p,4.,-t*.34);
	vec2 jewels=repeat_sector(p,8.,t*.62+PI*.125);
	vec2 scale_mark=repeat_sector(p,64.,t*.62);
	// Broken concentric bezels, individual engraved minute marks.
	float aperture=smoothstep(.024,.066,abs(card.y));
	float slots=smoothstep(.023,.045,abs(outer.y));
	float gap=smoothstep(.068,.092,abs(outer.y));
	float rim=(mark(r-.923,.008,aa)+mark(r-.833,.006,aa))*gap;
	float rim_gold=mark(r-.971,.005,aa)*slots;
	float grid=mark(r-.876,.0035,aa)*slots*(.25+.75*gap);
	float ticks=mark(scale_mark.y,.006,aa)*mark(r-.876,.024,aa)*gap;
	float crown=mark(diamond(outer-vec2(.88,0.),vec2(.158,.086)),.008,aa);
	float jewel=1.-smoothstep(.0,aa,diamond(outer-vec2(.88,0.),vec2(.089,.038)));
	float spark=1.-smoothstep(0.,aa,sparkle(jewels-vec2(.875,0.),.079));
	// Nested openwork compass with a star at the heart of the ring.
	float point=line_to(vec2(inner.x,abs(inner.y)),vec2(.736,0.),vec2(.343,.142));
	float fine=line_to(vec2(inner.x,abs(inner.y)),vec2(.582,0.),vec2(.303,.126));
	float spokes=mark(point,.0065,aa)+.46*mark(fine,.004,aa);
	float border=mark(r-.74,.004,aa);
	float pearl=1.-smoothstep(.026-aa,.026+aa,length(inner-vec2(.736,0.)));
	float rays_end=mark(rays.y,.005,aa)*mark(r-.545,.168,aa);
	float seed=mark(r-(.247-.1*focus),.012,aa);
	float pulse=mark(r-(.299-.082*focus),.004,aa)*(.57+.4*smoothstep(.08,.14,abs(inner.y)));
	float ray=(1.-smoothstep(.0,aa,sparkle(spin(p,t*.81),.24-.091*focus)))*(1.-release);
	// Four moons cut from overlapping discs echo the crescent on the staff.
	vec2 phase=repeat_sector(p,8.,-t*.34+PI*.125)-vec2(.567,0.);
	float moon=max(length(phase)-.083,.082-length(phase+vec2(.047,0.)));
	float moons=1.-smoothstep(-aa,aa,moon);
	float beads=1.-smoothstep(.011-aa,.011+aa,length(phase+vec2(.063,0.)));
	// Detached planetary orbit and rotating shards outside the main ring.
	vec2 arcs=repeat_sector(p,4.,-t*1.14+.4);
	float bar=1.-smoothstep(.32,.38,abs(arcs.y));
	float orbit=bar*mark(r-1.06,.007,aa)*aperture;
	float comet=1.-smoothstep(0.,aa,sparkle(arcs-vec2(.987,.384),.071));
	float lavender=write*(rim+.67*grid+.64*ticks+orbit)+engraved*(border+spokes+.56*rays_end)+core*(pulse+seed);
	float amber=write*(rim_gold+crown+spark+comet)+engraved*(moons+beads+pearl)+core*ray;
	float white=write*jewel+core*ray;
	float aura=exp(-14.*abs(r-.874))*write+.56*core*exp(-10.*abs(r-.27))+.41*engraved*exp(-26.*point);
	float shine=.74+.26*cos(8.*angle+3.*t);
	float veil=(1.-smoothstep(.6,1.,r))*.2*ink;
	float line=clamp(lavender+amber+white,0.,1.);
	vec3 tint=mix(amethyst,moonlit,clamp(.28+.61*shine+flare,0.,1.));
	vec3 detail=mix(tint,gilt,clamp(amber/max(.005,amber+lavender),0.,1.));
	detail=mix(detail,vec3(1.,.98,.89),clamp(white+flare*.75,0.,1.));
	vec3 light=mix(vec3(.19,.083,.53),amethyst,min(1.,.13+aura*.9));
	ALBEDO=mix(light,detail,smoothstep(.01,.56,line));
	ALPHA=strength*mix(1.,smoothstep(.13,.42,r),release)*clamp(.39*aura+veil+1.04*line,0.,1.);
}
