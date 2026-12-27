shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// Repeated chevrons speed up as launch approaches. White and dark rails
// keep the path legible on a light pastry board or on a moonlit roof.
instance uniform float warn = 0.;

void fragment() {
	float u = abs(UV.x);
	float across = 0.94 - u;
	float beat = 0.5 + 0.5 * sin(warn * 20.0 + 3.0 * warn * warn);
	float d = UV.y * 0.57 + u * 0.36 - warn * (1.4 + 1.15 * warn);
	float dist = abs(fract(d) - 0.5);
	float aa = max(0.006, min(fwidth(d) * 0.6, 0.085));
	float arrow = (1.0 - smoothstep(0.107 - aa, 0.107 + aa, dist))
		* (1.0 - smoothstep(0.54, 0.58, u));
	float edge = smoothstep(0.775, 0.79, u) * smoothstep(0.006, 0.022, across);
	float ink = max(edge, arrow);
	ALBEDO = mix(vec3(0.34,0.002,0.046),vec3(1.2,0.045,0.012),beat);
	ALBEDO = mix(ALBEDO,vec3(0.11,0.0,0.008),step(0.93,u));
	ALBEDO = mix(ALBEDO,vec3(2.1,1.83,0.47),ink);
	ALPHA = max(0.65 + 0.075 * beat + warn * 0.16, max(ink,step(0.83,u)) * 0.995);
}
