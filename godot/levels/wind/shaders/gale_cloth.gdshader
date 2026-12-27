shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

// Sailcloth. Vertex colour is the dye of each patch. UV.x: how loose it hangs. UV.y: 1 on a seam.
uniform vec2 way = vec2(1.0, 0.0);
uniform float gale = 0.0;
uniform float flow = 0.0;
uniform float idle = 0.35;
varying vec3 dye;
varying vec3 at;
varying float seam;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float loose = UV.x;
	float force = idle + gale;
	float run = dot(world.xz, way);
	float beat = flow * 0.9 + TIME * 2.2;
	float wave = sin(run * 3.2 - beat + world.y * 1.7) * 0.6 + sin(run * 6.1 - beat * 1.7 + world.y * 3.1) * 0.3;
	vec3 push = vec3(way.x, 0.0, way.y) * loose * loose * force * 0.42;
	push += vec3(-way.y, 0.35, way.x) * wave * loose * (0.05 + 0.09 * force);
	push.y += loose * loose * gale * 0.12;
	world += push;
	at = VERTEX;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = normalize(NORMAL + vec3(cos(run * 3.2 - beat) * 0.35 * loose, 0.0, 0.0));
	dye = COLOR.rgb;
	seam = UV.y;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float weave = 0.94 + 0.06 * sin(at.x * 160.0) * sin(at.y * 160.0);
	float stitch = smoothstep(0.55, 0.9, seam);
	vec3 colour = dye * weave * mix(1.0, 0.72, stitch);
	ALBEDO = colour;
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
	BACKLIGHT = colour * 0.55;
}
