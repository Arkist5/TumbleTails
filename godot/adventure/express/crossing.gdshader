shader_type spatial;
render_mode specular_disabled, shadows_disabled, fog_disabled;

// One MultiMesh of identical stone arches follows a single odometer.
// Rest offsets are local to each span, and the 18m seam is at its apex.
instance uniform float grow = 0.0;
uniform vec3 haze : source_color = vec3(.263,.325,.514);
varying float depth;

void vertex() {
	VERTEX.x -= mod(grow,18.);
	depth = abs((MODEL_MATRIX * vec4(VERTEX,1.)).x);
}

void fragment() {
	float fog = smoothstep(62.,116.,depth);
	ALBEDO = COLOR.rgb * (1. - fog);
	EMISSION = haze * fog;
	ROUGHNESS = .78;
}
