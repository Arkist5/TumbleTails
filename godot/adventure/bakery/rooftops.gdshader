shader_type spatial;
render_mode unshaded, shadows_disabled;

// The wheel and all fourteen carriages cost two draws together. Each cup's
// UV gives its swing pivot, not an instruction to rotate the cup itself.
// The positions and light are baked in building space, in metres.
instance uniform int moving = 0;
const vec3 CENTER = vec3(12.423, 6.660, 58.126);

vec2 swung(vec2 p, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y) - p;
}

void vertex() {
	if (moving == 1 || moving == 2) {
		vec3 up = vec3(0., 1., 0.);
		vec3 right = normalize(cross(up, -CENTER));
		vec3 d = VERTEX - CENTER;
		vec2 axis = (moving == 2) ? (UV * 2. - 1.) * 9.114 : vec2(dot(d,right),d.y);
		vec2 shift = swung(axis, TIME * TAU / 120.0);
		VERTEX += right * shift.x + up * shift.y;
	} else if (moving >= 3) {
		float seed = float(moving);
		VERTEX.y += sin(TIME * TAU / 24.0 + seed * 4.23) * 1.12;
		VERTEX.xz += vec2(1.8,1.5) * sin(TIME * TAU / 72.0 + seed * 3.7);
	}
}

void fragment() {
	// A small veil keeps the unlit city a step below the playable surface.
	float veil = .06 + .09 * smoothstep(19.0,43.0,length(VERTEX));
	ALBEDO = mix(COLOR.rgb,vec3(.87,.68,.55),veil);
}
