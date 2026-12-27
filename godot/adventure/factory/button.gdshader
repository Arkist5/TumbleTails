shader_type spatial;

// The brass trim on these same meshes already uses slot 0 for glow.
instance uniform float heat : instance_index(1) = 0.0;
uniform bool halo = false;

void fragment() {
	vec3 paint = mix(vec3(.92,.012,.023), vec3(.023,.81,.43), heat) * COLOR.rgb;
	ALBEDO = paint;
	SPECULAR = .48;
	ROUGHNESS = halo ? .24 : .21;
	METALLIC = .04;
	EMISSION = paint * (halo ? 1.48 : .13);
}
