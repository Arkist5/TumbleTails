shader_type spatial;
render_mode cull_disabled;

// Pennants: held at x = 0, looser the further out.
uniform float eager = 0.0;
varying vec3 dye;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float loose = abs(VERTEX.x);
	float beat = TIME * mix(3.4, 8.0, eager) + root.x * 1.3 + root.z;
	float wave = sin(loose * 4.2 - beat) * 0.7 + sin(loose * 7.7 - beat * 1.6 + VERTEX.y * 2.0) * 0.3;
	VERTEX.z += wave * loose * 0.13;
	VERTEX.y -= loose * loose * 0.05;
	NORMAL = normalize(NORMAL + vec3(-cos(loose * 4.2 - beat) * 0.45 * min(loose, 1.0), 0.0, 0.0));
	dye = COLOR.rgb;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = dye;
	ROUGHNESS = 0.85;
	BACKLIGHT = dye * 0.4;
}
