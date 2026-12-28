shader_type spatial;
// Woven cloth. Vertex alpha is how freely the cloth may swing.

uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
uniform float weave = 260.0;
uniform float gloss = 0.0;
uniform vec3 trim_tint : source_color = vec3(1.0, 0.96, 0.86);
uniform vec3 spot_tint : source_color = vec3(1.0, 0.82, 0.25);
instance uniform vec3 swing = vec3(0.0);
instance uniform float wet = 0.0;
instance uniform float dipped = 0.0;
instance uniform float snowy = 0.0;

varying vec3 rest;
varying vec2 marks;

void vertex() {
	rest = vec3(UV, UV2.x);
	marks = CUSTOM0.xy;
	float flutter = sin(TIME * 9.0 + rest.x * 14.0 + rest.y * 11.0) * 0.25 * length(swing);
	VERTEX += (swing + NORMAL * flutter) * COLOR.a * COLOR.a;
}

void fragment() {
	vec3 w = sin(rest * weave);
	float knit = (w.x * w.y + w.y * w.z + w.z * w.x) * 0.33;
	float fade = clamp(1.0 - length(fwidth(rest)) * weave * 0.35, 0.0, 1.0);
	float fluff = texture(strands, rest * 7.0).r;
	vec2 edge = max(fwidth(marks), 0.0004);
	vec3 c = mix(COLOR.rgb, trim_tint, smoothstep(-edge.x, edge.x, marks.x));
	c = mix(c, spot_tint, smoothstep(-edge.y, edge.y, marks.y));
	ALBEDO = c * (1.0 + knit * 0.22 * fade) * mix(0.90, 1.06, fluff) * mix(1.0, 0.5, wet);
	ALBEDO = mix(ALBEDO, vec3(0.085, 0.032, 0.014), smoothstep(0.3, 0.7, dipped) * 0.92);
	if (snowy > 0.0) {
		ALBEDO = mix(ALBEDO, vec3(0.86, 0.92, 1.0) * mix(0.85, 1.0, fluff), smoothstep(-0.04, 0.14, snowy * 0.86 - 0.33 + 0.33 * dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) - 0.2 - 0.2 * sin(rest.x * 43.0 + sin(rest.y * 37.0)) * cos(rest.y * 41.0 + rest.z * 33.0)));
	}
	ROUGHNESS = mix(mix(0.88, 0.25, gloss), 0.3, wet * 0.8);
	SPECULAR = 0.3;
	RIM = 0.4;
	RIM_TINT = 0.7;
}
