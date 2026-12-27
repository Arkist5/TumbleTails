shader_type spatial;

// UV.x runs all the way round the drum, UV.y is the radius. Rotating each
// link's corners separately keeps even the gold inlays tight to the belt.
uniform float path_m = 27.2;
instance uniform float grow = 0.0;
instance uniform float heat = 0.0;

vec3 track(float m) {
	float h = path_m * 0.5;
	float a = (h - PI * 0.8) * 0.5;
	float k = mod(m, path_m);
	float d = k < h ? 1.0 : -1.0;
	float f = mod(k, h);
	float t = max(f - 2.0 * a, 0.0) / 0.8;
	return vec3(min(f, 2.0 * a) - a, sin(t), cos(t)) * d;
}

void vertex() {
	float m = UV.x * path_m;
	vec3 a = track(m);
	vec3 b = track(m + grow);
	VERTEX.xy = vec2(b.x, -0.812) + UV.y * b.yz;
	float c = dot(a.yz, b.yz);
	float s = dot(vec2(a.z, -a.y), b.yz);
	NORMAL.xy = mat2(vec2(c, -s), vec2(s, c)) * NORMAL.xy;
}

void fragment() {
	// Ivory arrows take the warning colour before the drum speeds up.
	float arrow = smoothstep(.46,.72,COLOR.r);
	vec3 hot = mix(vec3(.50,.037,.012),vec3(1.,.85,.19),arrow);
	ALBEDO = mix(COLOR.rgb,hot,smoothstep(.0,.75,heat));
	EMISSION = hot * heat * (.28 + arrow * 1.36);
	ROUGHNESS = 0.553;
	METALLIC = 0.043;
	SPECULAR = 0.32;
}
