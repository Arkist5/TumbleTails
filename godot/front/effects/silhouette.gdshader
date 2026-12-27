shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_back;

// Drawn over a player only where something solid stands in front of them.
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.0;
uniform float gap = 0.75;
uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;

void fragment() {
	float depth = texture(depth_texture, SCREEN_UV).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float wall = -seen.z / seen.w;
	float mine = -VERTEX.z;
	// A body is about this deep, so an animal never shades its own far side.
	float hidden = smoothstep(gap, gap + 0.20, mine - wall);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = tint * (0.8 + rim * 0.9);
	ALPHA = hidden * strength * (0.5 + 0.45 * rim);
}
