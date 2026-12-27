shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// A player's ring on the floor under them, with an arrow the way they face.
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;
uniform float bounce = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = fwidth(r) * 1.2;
	float ring = 1.0 - smoothstep(0.065, 0.065 + w, abs(r - 0.66 - bounce * 0.05));
	float dark = 1.0 - smoothstep(0.115, 0.115 + w, abs(r - 0.66 - bounce * 0.05));
	// Local +Z is forward, which is +V on a PlaneMesh.
	vec2 a = p - vec2(0.0, 0.93);
	float arrow = max(abs(a.x) * 0.9 + a.y * 0.55, -a.y - 0.08);
	float tip = 1.0 - smoothstep(0.055, 0.055 + w, arrow);
	float tip_dark = 1.0 - smoothstep(0.1, 0.1 + w, arrow);
	float glow = (1.0 - smoothstep(0.0, 0.66, r)) * 0.0 + smoothstep(0.2, 0.62, r) * (1.0 - step(0.66, r)) * 0.22;
	vec3 ink = vec3(0.0097, 0.0262, 0.0953);
	float solid = max(ring, tip);
	ALBEDO = mix(ink, tint * 1.12, max(solid, glow > 0.0 && dark < 0.5 && tip_dark < 0.5 ? 1.0 : 0.0));
	ALPHA = max(max(solid, max(dark, tip_dark) * 0.75), glow) * strength;
}
