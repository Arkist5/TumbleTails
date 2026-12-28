shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;
// design 0: the yeti's belly slide. 1: which way everything is about to go.
uniform int design = 0;
instance uniform float heat = 0.;
instance uniform float grow = 0.;
instance uniform vec4 ring = vec4(2.,20.,0.,0.);
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() {
	float t = clamp(heat,0.,1.);
	vec3 hot = mix(vec3(1.,.62,.15),vec3(1.,.20,.24),smoothstep(.5,1.,t));
	float a = 0.;
	if (length((MODEL_MATRIX*vec4(at.x,0.,at.y,1.)).xz) > 14.3) { discard; }
	if (design == 0) {
		float side = abs(at.x)/ring.x;
		float along = at.y/ring.y;
		if (side > 1. || along < 0. || along > 1.) { discard; }
		float chev = fract((at.y+abs(at.x)*.75)*.42-t*3.);
		a = .17+.50*smoothstep(.0,.06,chev)*smoothstep(.46,.40,chev)*step(along,t*1.15);
		a = max(a,smoothstep(.90,.93,side)*.95);
	} else {
		hot = mix(vec3(.45,.95,1.),vec3(1.,.96,.75),t);
		float chev = fract((at.y+abs(fract(at.x*.25)-.5)*2.6)*.24-t*2.5);
		a = .42*smoothstep(.0,.05,chev)*smoothstep(.30,.24,chev)*smoothstep(-14.,10.,at.y);
	}
	ALBEDO = hot*1.25;
	ALPHA = a*(1.-grow)*smoothstep(0.,.12,t);
}
