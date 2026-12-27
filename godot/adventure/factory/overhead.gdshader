shader_type spatial;
#include "res://front/camera/foreground.gdshaderinc"

uniform vec3 varnish : source_color = vec3(1.0);
uniform float metallic = .45;
uniform float emission = 0.;

void fragment() {
	// Beyond the cranes the roof lifts away like a cutaway clock.
	// Fade with viewing height so a climbing camera never hits a rafter.
	if (!IN_SHADOW_PASS) {
		float open = smoothstep(7.25, 11.35, CAMERA_POSITION_WORLD.y);
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056,.00583715))));
		if (grain < open || in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
			discard;
		}
	}
	ALBEDO = varnish;
	ROUGHNESS = .38;
	METALLIC = metallic;
	EMISSION = varnish * emission;
}
