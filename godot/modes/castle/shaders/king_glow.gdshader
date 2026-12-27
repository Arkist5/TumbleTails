shader_type spatial;
// The pumpkin: sugar glaze that lights up from inside. Painted like everything sweet.
instance uniform float glow = 0.0;
varying float low;

void vertex() {
	low = VERTEX.y;
}

void fragment() {
	float stuff = 1.0 - UV.y;
	ALBEDO = COLOR.rgb * mix(vec3(0.45, 0.30, 0.36), vec3(1.0), smoothstep(0.2, 0.9, UV.x));
	float shiny = smoothstep(0.4, 0.55, stuff);
	ROUGHNESS = mix(0.75, 0.24, shiny);
	CLEARCOAT = shiny * 0.7;
	CLEARCOAT_ROUGHNESS = 0.12;
	RIM = 0.25;
	RIM_TINT = 0.6;
	AO = UV.x;
	float skin = shiny * step(stuff, 0.8);
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = vec3(1.0, 0.38, 0.05) * glow * skin * (1.6 - edge) + COLOR.rgb * step(0.8, stuff) * (0.7 + 3.0 * glow);
}
