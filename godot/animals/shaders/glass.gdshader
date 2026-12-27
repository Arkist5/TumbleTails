shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// A clean glass bubble: nearly nothing in the middle, bright at the edge, with two window shines.

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge = pow(1.0 - facing, 2.6);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec2 pane = vec2(NORMAL.x + 0.42, NORMAL.y - 0.52);
	float shine = smoothstep(0.20, 0.17, length(pane * vec2(1.0, 1.35))) * smoothstep(0.012, 0.028, abs(pane.x + pane.y * 0.35));
	float low = smoothstep(0.09, 0.07, length(NORMAL.xy - vec2(0.52, -0.42)));
	ALBEDO = mix(vec3(0.62, 0.86, 1.0), vec3(1.0), clamp(edge + shine, 0.0, 1.0));
	EMISSION = ALBEDO * (edge * 0.25 + shine * 0.5 + low * 0.3);
	ALPHA = clamp(0.045 + edge * 0.62 + shine * 0.55 + low * 0.35, 0.0, 0.9);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
}
