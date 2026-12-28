shader_type spatial;
render_mode specular_disabled;
// The party tablecloth: a woven check with a gold thread, fading into the dark.
varying vec3 at;
void vertex() { at = VERTEX; }
float band(float x, float w) { float d = abs(fract(x)-.5); float a = fwidth(x); return smoothstep(w+a,w-a,d); }
void fragment() {
	vec2 p = mat2(vec2(.8,.6),vec2(-.6,.8))*at.xz/17.;
	float a = band(p.x,.25);
	float b = band(p.y,.25);
	vec3 base = mix(vec3(.105,.022,.075),vec3(.19,.040,.100),(a+b)*.5);
	float gold = max(band(p.x+.5,.012),band(p.y+.5,.012));
	base = mix(base,vec3(.55,.30,.11),gold*.55);
	float far = smoothstep(125.,30.,length(at.xz));
	float under = smoothstep(17.,31.,length(at.xz));
	ALBEDO = base*mix(.25,1.,far)*mix(.35,1.,under);
	ROUGHNESS = .95;
}
