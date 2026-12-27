shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// The disc of felt under everybody's feet that says which side they are on.
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float strength = 1.0;
instance uniform float hollow = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = fwidth(r) * 1.3;
	float disc = 1.0 - smoothstep(0.80, 0.80 + w, r);
	float rim = 1.0 - smoothstep(0.90, 0.90 + w, r);
	float dash = smoothstep(-0.1, 0.1, sin(atan(p.y, p.x) * 16.0)) * (1.0 - smoothstep(0.03, 0.03 + w, abs(r - 0.70)));
	vec3 colour = mix(vec3(1.0, 0.95, 0.84), tint, disc);
	colour = mix(colour, vec3(1.0, 0.95, 0.84), dash * 0.9);
	ALBEDO = colour;
	float inside = mix(0.80, 0.62, smoothstep(0.75, 0.0, r));
	ALPHA = mix(rim * inside, (rim - (1.0 - smoothstep(0.62, 0.62 + w, r))) * 0.0, hollow) * strength;
}
