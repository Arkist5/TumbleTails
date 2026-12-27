shader_type spatial;
render_mode cull_disabled;
#include "res://front/camera/foreground.gdshaderinc"

// Reef only the canvas between the lens and the action. On the far half
// of the deck the rig stays up. Each split-screen viewport gets its own cut.
uniform vec3 paint : source_color = vec3(1.);
uniform float brass = 0.;
uniform float gloss = .64;
uniform int sail = 0;
uniform bool rival = false;
instance uniform float grow = 0.;
instance uniform float warn = 0.;
instance uniform float ring = 0.;
varying float high;

void vertex() {
	float billow = UV.x*(sin(grow*2.04+TAU*UV.y) + .32*warn*sin(grow*4.79+TAU*UV.y));
	if (sail == 1) {
		VERTEX.x += .265*billow;
	} else if (sail == 2) {
		VERTEX.z += .341*billow;
	}
	high = VERTEX.y;
}

void fragment() {
	if (!IN_SHADOW_PASS && ring > .001) {
		uint side = CAMERA_VISIBLE_LAYERS & 49152u;
		float range_to_deck = clamp((CAMERA_POSITION_WORLD.y-.58) / max(.1,INV_VIEW_MATRIX[2].y),5.5,62.);
		if (side == 16384u || side == 32768u) {
			range_to_deck = -(side == 16384u ? first_plush.z : second_plush.z);
		}
		float across = smoothstep(-3.7, .23, range_to_deck + VERTEX.z);
		float near = 1. - smoothstep(3.7, 6.1, length(VERTEX));
		float remove = ring * max(near,across) * smoothstep(1.12,2.38,high);
		float dots = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056,.00583715))));
		if (dots < remove) { discard; }
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 tint = COLOR.rgb * paint;
	if (rival && tint.r > max(tint.g,tint.b)*1.7) {
		tint = tint.bgr*vec3(2.4,1.39,1.25);
	}
	ALBEDO = tint;
	ROUGHNESS = gloss;
	METALLIC = brass;
	SPECULAR = .25;
	EMISSION = tint * (.114 - .034*warn);
}
