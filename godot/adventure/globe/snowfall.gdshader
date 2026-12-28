shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Every flake runs off one clock, so pauses and replays keep their place.
instance uniform float grow = 0.;
instance uniform vec4 ring = vec4(0.,1.,0.,.4);
varying float fade;
void vertex() {
	vec3 seed = INSTANCE_CUSTOM.xyz;
	float speed = mix(.9,1.9,seed.y)*ring.y;
	float drop = fract(seed.y*7.31+grow*speed*.065);
	vec3 p = vec3(seed.x*2.-1.,0.,seed.z*2.-1.)*19.;
	p.xz += vec2(ring.x,ring.z)*(1.-drop)*-9.+vec2(sin(grow*.8+seed.x*40.),cos(grow*.7+seed.z*50.))*.5;
	p.y = mix(19.,-3.,drop);
	float inside = step(length(p-vec3(0.,3.,0.)),20.);
	float shown = step(INSTANCE_CUSTOM.w,ring.w)*inside;
	fade = smoothstep(0.,.08,drop)*smoothstep(1.,.92,drop);
	vec4 eye = VIEW_MATRIX*vec4(p,1.);
	float size = mix(.034,.10,seed.z)*shown*smoothstep(1.5,5.,-eye.z);
	eye.xy += VERTEX.xy*size;
	POSITION = PROJECTION_MATRIX*eye;
}
void fragment() {
	float d = length(UV-.5)*2.;
	ALBEDO = vec3(.93,.97,1.);
	ALPHA = (1.-smoothstep(.45,1.,d))*fade*.85;
}
