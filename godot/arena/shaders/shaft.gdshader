shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// One slanting beam of late light. UV.x across, UV.y along. INSTANCE_CUSTOM.x: its own phase.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 light : source_color = vec3(1.0, 0.78, 0.48);
uniform float strength = 0.17;
varying float own;

void vertex() {
	own = INSTANCE_CUSTOM.x;
}

void fragment() {
	float across = smoothstep(0.0, 0.45, UV.x) * smoothstep(1.0, 0.55, UV.x);
	float along = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.35, UV.y);
	float streak = texture(cloud_map, vec2(UV.x * 0.22 + own, TIME * 0.006 + own * 3.0)).z;
	float raw = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float soft = smoothstep(0.0, 1.6, VERTEX.z - behind.z / behind.w);
	float breathe = 0.75 + 0.25 * sin(TIME * 0.35 + own * 20.0);
	ALBEDO = light;
	ALPHA = across * along * smoothstep(0.2, 0.85, streak) * soft * breathe * strength;
}
