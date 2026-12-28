shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix, specular_schlick_ggx;

// One pane. Slanted streaks of the arcade outside, and grubby paw prints low down.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
instance uniform float thump = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(world.x + world.z, world.y);
	float slant = p.x * 0.55 + p.y * 0.8;
	float streak = smoothstep(0.75, 0.98, sin(slant * 0.62) * 0.5 + 0.5) * 0.5 + smoothstep(0.9, 1.0, sin(slant * 1.9 + 1.0) * 0.5 + 0.5) * 0.35;
	float smear = texture(cloud_map, p * 0.09).z;
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	vec3 tint = mix(vec3(0.55, 0.80, 1.0), vec3(1.0, 0.55, 0.85), smoothstep(2.0, 9.0, world.y));
	ALBEDO = tint;
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
	EMISSION = tint * (streak * 0.10 * smear + thump * 0.25);
	ALPHA = clamp(0.025 + streak * smear * 0.11 + edge * 0.16 + thump * 0.2, 0.0, 0.5);
}
