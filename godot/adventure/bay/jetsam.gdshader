shader_type spatial;
render_mode cull_disabled;
// A fan of fat droplets launched from the point of entry. Almost all
// memory and logic is shared between a whole pod's worth of splashes.
instance uniform float grow = 0.;
instance uniform float heat = 1.;
instance uniform float warn = 0.;
varying float whiteness;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float t = grow - r.w*.124;
	float angle = TAU*r.y;
	vec2 ray = vec2(sin(angle),cos(angle));
	float lift = 4.92+9.6*r.x*r.x;
	float g = 15.8;
	float reach = .25 + 1.28*r.z + (.46 + 2.37*r.z)*t;
	float y = -.08+t*(lift-g*t);
	float show = smoothstep(-.014,.124,t)*(1.-smoothstep(.68,1.043,grow));
	float width = (1.32-.93*r.x)*(.112+.132*r.z)*show;
	vec3 spring = vec3(ray.x*reach,y,ray.y*reach);
	VERTEX *= width;
	VERTEX.y *= 1.26+.128*abs(lift-2.*g*t);
	VERTEX.xz += ray*VERTEX.y*(.21+.15*r.w);
	VERTEX = (VERTEX+spring)*heat;
	whiteness = smoothstep(.02,.51,t)+r.x*.43;
}

void fragment() {
	vec3 soft = mix(vec3(.031,.59,.82),vec3(.06,.32,.59),warn);
	vec3 base = mix(soft,vec3(.841,1.,1.),min(whiteness,1.));
	ALBEDO = base;
	EMISSION = base*.42;
	ROUGHNESS = .237;
	SPECULAR = .55;
}
