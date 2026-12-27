shader_type spatial;
render_mode cull_disabled;

// A little coil of cream cord. One thread rolls around the other as
// the stitch travels outwards, then both ends go back into the floor.
instance uniform float grow = 0.0;
uniform float first_m = 2.2;
uniform float last_m = 5.9;
varying vec4 rope;

void vertex() {
	vec3 outwards = normalize(vec3(VERTEX.x,0.,VERTEX.z));
	float angle = atan(outwards.x,outwards.z);
	float fold = angle * 28. + grow * 2.6;
	float radius = mix(first_m,last_m,grow);
	float strength = min(smoothstep(.0,.063,grow), 1. - smoothstep(.845,1.,grow));
	float flounce = .025 * cos(fold);
	float flutter = .019 * sin(fold*2.);
	float wide = strength * (.166 + flounce);
	// Interpolate the directions, not wrapped angles across either seam.
	rope = vec4(outwards.xz,NORMAL.y,dot(outwards,NORMAL));
	VERTEX = outwards * (radius + flounce) + NORMAL * wide;
	VERTEX.y += (.161 + flutter + .041*sin(grow*PI)) * strength;
	vec3 floor_point = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	// Meet the rising north belt, but never reach the bonus shelf.
	VERTEX.y += clamp(-floor_point.z/6.4,0.,1.) * 1.1;
	// Wind both ends down below the surface instead of popping off.
	VERTEX.y -= (1. - strength) * .088;
}

void fragment() {
	float angle = atan(rope.x,rope.y);
	float twist = angle*34. + atan(rope.z,rope.w)*2. - grow*25.;
	float ribbon = smoothstep(.02,.22,cos(twist));
	vec3 wool = mix(vec3(.84,.649,.395),vec3(.68,.042,.023),ribbon);
	float fuzz = .91 + .09*cos(twist*3.);
	ALBEDO = wool*fuzz;
	EMISSION = wool*(.36 + .09*sin(angle*13. - grow*8.));
	ROUGHNESS = .9;
	SPECULAR = .12;
	RIM = .48;
	RIM_TINT = .87;
}
