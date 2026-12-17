// Same travelling gust on the grass, crowns and loose leaves.
// The direction follows the local rain streaks. Positions are in metres.
uniform float breeze = 0.0;
uniform float wind_clock = 0.0;
const vec2 DOWNWIND = vec2(.533, -.846);
float gust(vec2 p) {
	float wave = dot(p, DOWNWIND) * .39 - wind_clock * 1.78;
	return breeze * (.37 + .53*sin(wave) + .28*sin(.59*wave + .27*p.x - wind_clock*.41));
}
