shader_type spatial;
// Noses, beans, brows and thread. Vertex alpha is how glossy the piece is.

uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = mix(0.95, 0.16, COLOR.a);
	SPECULAR = mix(0.2, 0.55, COLOR.a);
	RIM = 0.35 * (1.0 - COLOR.a);
	RIM_TINT = 0.8;
}
