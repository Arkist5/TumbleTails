shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

// Where the claw is going to land. Two rings close in, and the edge turns hot.
instance uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.75, 1.0);
instance uniform float heat = 0.0;
instance uniform float strength = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float px = fwidth(r) * 1.2;
	vec3 hot = vec3(1.0, 0.16, 0.10);
	vec3 ink = mix(tint.rgb, hot, smoothstep(0.0, 0.35, heat));
	float rim = smoothstep(px, -px, abs(r - 0.90) - 0.055);
	float dash = smoothstep(0.25, 0.32, abs(fract(a * 12.0 + TIME * 0.35) - 0.5) + 0.15);
	float closing = mix(0.86, 0.22, heat);
	float inner = heat > 0.0 ? smoothstep(px, -px, abs(r - closing) - 0.03) : 0.0;
	float pool = smoothstep(0.95, 0.2, r) * (0.24 + 0.2 * heat);
	// Three marks where the fingers close.
	float claw = abs(fract(a * 3.0 + 0.25) - 0.5) * r * 2.1;
	float mark = smoothstep(px * 2.0, -px * 2.0, claw - 0.05) * step(0.52, r) * step(r, 0.80);
	float body = max(max(rim * mix(dash, 1.0, step(0.001, heat)), inner), mark * 0.9);
	float outline = smoothstep(px, -px, abs(r - 0.90) - 0.095);
	ALBEDO = mix(vec3(0.05, 0.02, 0.10), ink * 1.5, max(body, step(outline, 0.01)));
	ALPHA = clamp(max(body, max(outline * 0.55, pool)), 0.0, 1.0) * strength * step(r, 1.0);
}
