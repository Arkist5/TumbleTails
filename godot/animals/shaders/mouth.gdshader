shader_type spatial;
render_mode specular_schlick_ggx;
// UV runs corner to corner and bottom lip to top lip. Shut, it is one line of thread.

uniform vec3 thread_tint : source_color = vec3(0.25, 0.09, 0.09);
uniform vec3 inside_tint : source_color = vec3(0.30, 0.03, 0.07);
uniform vec3 tongue_tint : source_color = vec3(0.98, 0.42, 0.47);
instance uniform float open = 0.0;
instance uniform float teeth = 0.0;

void fragment() {
	vec2 p = vec2(UV.x, UV.y);
	float rim = min(1.0 - abs(p.x), min(p.y, 1.0 - p.y));
	vec3 c = mix(inside_tint, inside_tint * 0.35, smoothstep(0.3, 1.0, p.y));
	vec2 t = (p - vec2(0.0, 0.05)) / vec2(0.62, 0.50);
	float tongue = smoothstep(1.0, 0.94, length(t));
	vec3 lick = tongue_tint * mix(0.75, 1.1, smoothstep(1.0, 0.2, length(t)));
	lick *= 1.0 - 0.25 * smoothstep(0.10, 0.0, abs(p.x)) * smoothstep(0.55, 0.2, p.y);
	c = mix(c, lick, tongue);
	float gaps = smoothstep(0.03, 0.06, abs(fract(p.x * 3.0 + 0.5) - 0.5) * 2.0 * 0.5) * smoothstep(0.02, 0.06, abs(p.y - 0.5));
	gaps = mix(1.0, gaps, clamp(1.2 - fwidth(p.x) * 14.0, 0.0, 1.0));
	c = mix(c, vec3(0.98, 0.95, 0.88) * mix(0.45, 1.0, gaps), teeth);
	c = mix(thread_tint, c, smoothstep(0.06, 0.09, rim) * smoothstep(0.15, 0.5, max(open, teeth)));
	ALBEDO = c;
	ROUGHNESS = mix(0.8, 0.35, tongue * open);
	SPECULAR = 0.35;
}
