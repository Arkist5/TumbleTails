shader_type spatial;
render_mode cull_disabled;

// A low rope of sound. The paired ribbons roll over each other and
// the brighter, raised line of gold always runs along the leading edge.
instance uniform float grow = 0.;
instance uniform float heat = 1.;
instance uniform float warn = 0.;
varying vec4 normal_and_edge;
varying float high;
varying float travel;

void vertex() {
	vec3 outwards = normalize(vec3(VERTEX.x,.0,VERTEX.z));
	float theta = atan(outwards.x,outwards.z);
	float spin = theta*32.-.91*grow;
	float open = heat;
	float up = .036*sin(spin)+.019*sin(2.*spin);
	float width = (.189+.013*cos(spin*2.))*open;
	vec3 aim = outwards * grow + NORMAL * width;
	normal_and_edge = vec4(outwards.xz,NORMAL.y,dot(outwards,NORMAL));
	VERTEX = aim;
	VERTEX.y += (.254+up)*open;
	high = up;
	travel = grow;
}

void fragment() {
	float circle = atan(normal_and_edge.x,normal_and_edge.y);
	float twist = atan(normal_and_edge.z,normal_and_edge.w);
	float seam = circle*54. + twist*2. - travel*1.46;
	float tick = .5+.5*cos(circle*96.+travel);
	float braid = smoothstep(-.056,.056,sin(seam));
	float wire = 1.-smoothstep(.055,.37,abs(sin(seam)));
	vec3 violet = mix(vec3(.355,.038,.705),vec3(.979,.092,.371),.37*warn);
	vec3 light = mix(vec3(.878,.29,1.),vec3(.994,.643,.154),.36*warn);
	vec3 gold = vec3(1.,.774,.084);
	vec3 base = mix(violet,light,braid);
	base = mix(base,gold,wire);
	float hem = smoothstep(.852,.966,normal_and_edge.w);
	base = mix(base,gold+vec3(.0,.17,.158)*tick,hem);
	ALBEDO = base;
	EMISSION = base*(.247+.17*tick+1.093*wire+1.528*hem+2.36*high);
	RIM = .677;
	RIM_TINT = .614;
	SPECULAR = .252;
	ROUGHNESS = .598;
}
