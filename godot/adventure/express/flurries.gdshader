shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

// Keep snow in river space. It falls, rolls, and crosses in a light
// sidewind independently of the movement of the train.
instance uniform float grow = 0.;
instance uniform float heat = 0.;
varying float light;
varying float glint;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float t = heat/17.3;
	vec3 seed = vec3(fract(r.x - grow/144.),fract(r.y-t*(.054+.062*r.w)),r.z);
	vec3 p = (seed-.5)*vec3(144.,27.,54.)+vec3(0.,5.8,0.);
	p.x += sin(r.z*TAU*3.+t*1.47)*.53;
	p.z += sin(r.w*11.9+t*.74)*.72;
	vec3 eye = (MODELVIEW_MATRIX * vec4(p,1.)).xyz;
	float d = length(eye);
	float phase = .5 + .5 * sin(4.4*t + r.y*20.);
	light = smoothstep(6.1,11.1,d) * (1. - smoothstep(28.,52.,d)) * (.32+.59*r.x);
	light *= (1. - smoothstep(63.,71.,abs(p.x))) * (1. - smoothstep(15.,19.,p.y)) * smoothstep(-7.2,-4.1,p.y);
	if (abs(p.z) < 4.35) {
		light *= smoothstep(.1,2.38,p.y);
	}
	glint = .78 + .44*phase;
	float size = (.017 + .039 * r.w) * (1.0 + 0.16 * phase);
	VERTEX = p + VERTEX * vec3(1.53,.78,.74) * size;
}

void fragment() {
	ALBEDO = vec3(.91,1.0,1.18) * glint;
	ALPHA = light;
}
