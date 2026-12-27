shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// Two surfaces from build_grandstand.py. Soft light in the stands, with the full
// stadium lights reserved for the players, the pitch and the nearest cushions.
uniform sampler2D fuzz_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 goal_colour : source_color = vec3(1.0);
uniform float goal_age = 3.0;
varying vec2 weave;

void vertex() {
	float kind = round(UV.x);
	vec3 face = abs(NORMAL);
	weave = (face.y > 0.72 ? VERTEX.xz : (face.x > face.z ? VERTEX.zy : VERTEX.xy)) * 0.94;
	if (kind == 4.0) {
		float loose = 1.0 - UV.y;
		float wind = 2.7 * TIME + VERTEX.x * 3.2;
		VERTEX.yz += loose * vec2(0.09 * sin(wind), 0.16 * cos(wind));
	} else if (kind == 6.0) {
		float rotor = TIME * TAU / 2.4;
		mat2 spin = mat2(vec2(cos(rotor), sin(rotor)), vec2(-sin(rotor), cos(rotor)));
		VERTEX.yz = spin * VERTEX.yz;
		NORMAL.yz = spin * NORMAL.yz;
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (kind == 1.0) {
		COLOR.rgb *= 0.86;
	} else if (kind == 2.0 || kind == 3.0) {
		// One soft sweep out from halfway after a goal. The embroidered paw
		// on the airship and the matching crest hold the winning colour.
		float t = goal_age - (kind == 2.0 ? abs(world.x) * 0.036 : 0.0);
		float swell = smoothstep(0.0, 0.38, t);
		swell *= 1.0 - (kind == 2.0 ? smoothstep(0.67, 1.40, t) : smoothstep(1.54, 2.40, t));
		COLOR.rgb = mix(COLOR.rgb * (kind == 2.0 ? 1.35 : 1.06), goal_colour * (0.6 + 1.35 * COLOR.r), swell);
	} else {
		vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
		float key = max(0.0, dot(n, vec3(-0.54, 0.75, 0.38)));
		float bounce = max(0.0, dot(n, vec3(0.59, 0.35, -0.72)));
		vec3 light = vec3(0.40, 0.36, 0.54) + key * vec3(0.92, 0.69, 0.50);
		light += bounce * vec3(0.52, 0.36, 0.48);
		COLOR.rgb *= light * mix(0.49, 1.0, smoothstep(-2.0, 1.6, world.y));
		if (kind == 5.0) {
			// Evening haze between the felt ridges.
			COLOR.rgb = mix(COLOR.rgb, vec3(0.51, 0.20, 0.29), 0.22 + smoothstep(29.0, 66.0, length(world.xz)) * 0.28);
		} else if (kind == 7.0) {
			// The felt lettering is batched by ParkLook.
			COLOR.rgb *= 1.37;
		}
	}
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float nap = texture(fuzz_map, weave).b;
	ALBEDO = COLOR.rgb * mix(0.81, 1.13, nap);
}
