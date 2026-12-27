shader_type spatial;

// One glaze for both bakeries. The paw stamps and the cream inside the star tip
// light up together, leaving the team colour visible even with an empty spring.
instance uniform vec4 ribbon : source_color = vec4(1.0);
instance uniform float heat = 1.0;

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float open = UV.x;
	float finish = 1.0 - UV.y;
	float lit = smoothstep(0.78, 1.0, heat);
	float flare = smoothstep(1.0, 1.65, heat);
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.2;
	if (finish > 2.5) {
		// Keep the eight ridges of the next dollop visible inside the nozzle.
		paint *= mix(vec3(0.06, 0.022, 0.018), vec3(1.0), lit);
		EMISSION = paint * vec3(1.0, 0.91, 0.76) * (0.36 * lit + 0.39 * flare) * (0.5 + 0.5 * open);
	} else if (finish > 1.5) {
		// Hard to misread at a distance. Dark chocolate becomes warm white icing.
		paint = mix(vec3(0.08, 0.026, 0.019), paint, lit);
		EMISSION = paint * (lit * 0.92 + flare * 1.8);
		ROUGHNESS = 0.37;
	} else if (finish > 0.8) {
		paint *= ribbon.rgb * (0.55 + 0.45 * min(heat, 1.0));
		EMISSION = paint * (0.10 * lit + 0.55 * flare);
		ROUGHNESS = 0.28;
	}
	ALBEDO = paint * mix(vec3(0.46, 0.30, 0.42), vec3(1.0), smoothstep(0.1, 0.92, open));
	AO = open;
	AO_LIGHT_AFFECT = 0.3;
}

#include "sugar_light.gdshaderinc"
