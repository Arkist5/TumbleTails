shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

// A finite, shared curtain. The breeze and ballistic fall live in
// arena space, so the rain is still there when the second player turns
// round. Fade individual streaks before they can flash across the lens.
instance uniform float grow = 0.;
instance uniform float warn = 0.;
varying float opacity;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float wind = smoothstep(.53,.98,warn);
	float t = grow*(.903+.186*r.w);
	vec3 p = fract(r.xyz + t*vec3(-.1024,-.848,.027));
	p = (p-.5)*vec3(57.,22.,46.)+vec3(0.,6.,0.);
	p.x += .54*sin(1.62*grow+.074*p.y+.05*p.z);
	float d = length(p-CAMERA_POSITION_WORLD);
	float deck = 1.-smoothstep(0.,1.1,max(abs(p.x)-12.,abs(p.z)-5.1));
	opacity = wind*smoothstep(4.1,9.2,d)*(1.-smoothstep(24.,36.,d));
	opacity *= smoothstep(-3.42,-2.96,p.y) * (1.-smoothstep(13.,17.,p.y));
	opacity *= mix(1.,smoothstep(.01,2.1,p.y),deck);
	opacity *= .17+r.w*.27;
	float height = .26+.43*r.w;
	vec3 tip = vec3(.314,1.,-.066)*height;
	vec3 eye = normalize(CAMERA_POSITION_WORLD-p);
	vec3 edge = normalize(cross(tip,eye)+vec3(.0001,0.,0.));
	VERTEX = p+tip*VERTEX.y+edge*VERTEX.x*(.023+r.w*.012);
}

void fragment() {
	vec2 edge = abs(UV*2.-1.);
	ALBEDO = vec3(.66,.87,1.);
	ALPHA = opacity*(1.-edge.x*edge.x)*(1.-edge.y*edge.y);
}
