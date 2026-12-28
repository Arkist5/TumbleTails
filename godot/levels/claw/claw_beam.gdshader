shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

instance uniform vec4 tint : source_color = vec4(1.0, 0.95, 0.75, 1.0);
instance uniform float heat = 0.0;
instance uniform float strength = 1.0;

varying float along;

void vertex() {
	along = UV.y;
}

void fragment() {
	float edge = abs(dot(normalize(NORMAL), VIEW));
	vec3 ink = mix(tint.rgb, vec3(1.0, 0.2, 0.12), smoothstep(0.0, 0.35, heat));
	ALBEDO = ink * 0.52 * pow(edge, 1.6) * mix(0.9, 0.28, along) * strength;
}
