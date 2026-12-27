shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

instance uniform float grow = 0.0;
uniform bool moving = false;
uniform vec3 haze : source_color = vec3(.263,.325,.514);
varying float distance_to_end;

void vertex() {
	if (moving) {
		VERTEX.x -= mod(grow + 72.,144.) - 72.;
		vec3 spot = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
		float r = length(spot.xz);
		distance_to_end = smoothstep(68.,108.,r);
		VERTEX.y -= max(VERTEX.y + 13.,0.) * smoothstep(92.,116.,r);
	} else {
		distance_to_end = 0.;
	}
}

void fragment() {
	vec3 light = COLOR.rgb * (1. + .6 * UV.x);
	float mist = distance_to_end;
	ALBEDO = mix(light,haze,mist);
}
