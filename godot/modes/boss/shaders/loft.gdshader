shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// All of the loft outside the toy track is one surface. UV.x comes from build_attic.py.
// Give it its own quiet light so neither the fight's key nor the boss flash washes it out.
uniform sampler2D grain_map : hint_default_black, filter_linear_mipmap, repeat_enable;
varying vec2 grain_at;
varying float grain_amount;

void vertex() {
	float kind = UV.x;
	vec3 face = abs(NORMAL);
	grain_at = (face.y > 0.7 ? VERTEX.xz : (face.x > face.z ? VERTEX.zy : VERTEX.xy)) * vec2(0.045, 0.16);
	grain_amount = 0.29;
	if (kind > 3.5) {
		// A common pivot at the rafter. The top of each thread stays pinned.
		float phase = floor(VERTEX.z / 12.0 + 0.5) + step(0.0, VERTEX.x);
		float sway = 0.016 * sin(TIME * TAU / 10.0 + phase);
		VERTEX.xz += vec2(0.74, 0.62) * max(0.0, 15.3 - VERTEX.y) * sway;
	} else if (kind > 2.5) {
		// Sails on a brass pin through the mill, one revolution in 48 seconds.
		vec2 pin = vec2(1.5, 3.0);
		float angle = TIME * TAU / 48.0;
		mat2 spin = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
		VERTEX.yz = pin + spin * (VERTEX.yz - pin);
		NORMAL.yz = spin * NORMAL.yz;
	}
	if ((kind > 0.5 && kind < 2.5) || kind > 4.5) {
		// Glass and painted skies.
		COLOR.rgb *= kind < 1.5 ? 0.61 : 0.78;
		grain_amount = 0.0;
	} else {
		float cool = max(dot(NORMAL, vec3(0.31, 0.61, -0.73)), 0.0);
		float warm = max(dot(NORMAL, vec3(-0.48, 0.58, 0.66)), 0.0);
		vec3 light = vec3(0.22, 0.22, 0.41) + vec3(0.23, 0.35, 0.58) * cool;
		light += vec3(0.37, 0.25, 0.19) * warm;
		COLOR.rgb *= light * mix(0.46, 0.88, smoothstep(-8.0, 1.0, VERTEX.y));
	}
}

void fragment() {
	float grain = texture(grain_map, grain_at).b;
	ALBEDO = COLOR.rgb * (1.0 + (grain - 0.5) * grain_amount);
}
