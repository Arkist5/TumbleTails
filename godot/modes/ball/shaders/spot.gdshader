shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// Where a high ball will come down.
instance uniform float strength = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = fwidth(r) * 1.3;
	float spin = atan(p.y, p.x) + TIME * 1.6;
	float dash = smoothstep(-0.2, 0.0, sin(spin * 8.0));
	float ring = (1.0 - smoothstep(0.05, 0.05 + w, abs(r - 0.72))) * dash;
	float dark = 1.0 - smoothstep(0.10, 0.10 + w, abs(r - 0.72));
	ALBEDO = mix(vec3(0.02, 0.02, 0.08), vec3(1.0, 0.93, 0.70), ring);
	ALPHA = max(ring, max(dark * 0.45, (1.0 - smoothstep(0.3, 0.72, r)) * 0.35)) * strength;
}
