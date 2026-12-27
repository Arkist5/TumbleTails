// Painted wooden toys, stamped brass, fleece and little lamps. Vertex colours
// carry the illustration. Selectable cutaway for structures behind an animal.
uniform vec3 paint : source_color = vec3(1.0);
uniform float grain = 0.08;
uniform float gloss = 0.53;
uniform float brass = 0.0;
uniform float lamp = 0.0;
uniform bool cut = true;
uniform sampler3D weave : repeat_enable, filter_linear_mipmap;
instance uniform vec4 glow : source_color = vec4(1.0,1.0,1.0,0.0);
varying vec3 local;

void coat(vec3 pos, vec3 colour, out vec3 base, out float rough, out float spec, out float metal, out vec3 lit) {
	base = colour * paint;
	float texture_mix = grain * (1.0 - smoothstep(7., 29., length(pos)));
	float nap = texture(weave, local * 3.0).r - 0.5;
	base *= 1.0 + texture_mix * nap;
	rough = clamp(gloss + nap * texture_mix * 0.55, 0.10, 1.);
	spec = mix(0.34,0.53,brass);
	metal = brass;
	lit = base * lamp + glow.rgb * glow.a;
	base *= glow.rgb;
}
