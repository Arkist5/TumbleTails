shader_type spatial;
render_mode cull_disabled,unshaded,fog_disabled;

// Streamers behind a falling star. The curve matches RoyalWish.arc().
// The mesh and these five numbers are all the replay needs to rewind it.
instance uniform vec4 ring = vec4(0.); // source, time
instance uniform vec4 glow = vec4(0.); // destination, bend
instance uniform float heat = .0; // height
instance uniform float grow = .0; // parried
instance uniform float warn = 1.; // seconds per flight
varying vec3 braid;

vec3 point(float t) {
	vec3 d = glow.xyz-ring.xyz;
	vec3 left = normalize(vec3(-d.z,.0,d.x+.00001));
	vec3 p = mix(ring.xyz,glow.xyz,vec3(2.-t,1.,2.-t)*t);
	p += 4.*t*(1.-t)*(vec3(0.,heat,.0)+left*glow.w);
	return p;
}

void vertex() {
	float lane = VERTEX.z;
	float u = UV.y;
	float t = clamp(ring.w-.212*u/warn,.0,1.);
	vec3 c = point(t);
	vec3 dir = normalize(point(t+.005)-point(t-.005));
	vec3 delta = glow.xyz-ring.xyz;
	vec3 across = normalize(vec3(-delta.z,.0,delta.x+.00001));
	vec3 outwards = normalize(cross(dir,across));
	float angle = t*4.92+1.23*lane;
	vec3 curl = across*cos(angle)+outwards*sin(angle);
	float width = (1.-u)*.139;
	VERTEX = c + curl*(.41*lane+width*VERTEX.x) + across*(.096*sin(2.1*lane+16.3*t)*lane);
	braid = vec3(lane,u,UV.x);
}

void fragment() {
	vec3 gold = vec3(1.,.663,.043);
	vec3 rose = vec3(.975,.069,.221);
	vec3 mint = vec3(.054,.961,.714);
	vec3 indigo = vec3(.02,.64,1.);
	vec3 dye = mix(mix(rose,gold,1.-abs(braid.x)),mix(indigo,mint,1.-abs(braid.x)),grow);
	float hem = smoothstep(.336,.474,abs(braid.z-.5));
	ALBEDO = mix(1.88*dye,vec3(2.06,1.97,1.04),.78*hem);
	ALPHA = .824 * (1.-smoothstep(.17,1.,braid.y));
}
