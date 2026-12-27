// Chomper and Bobbin use the same dye, weave and stuffing channels.
#include "res://front/camera/foreground.gdshaderinc"
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
uniform bool seagoing = false;
uniform vec3 scarf : source_color = vec3(1.);
instance uniform float heat = 0.;
// A second pin half way along the seam lets the lion's elbow, coat
// and knotted tail swing without pulling the ends off their sockets.
instance uniform vec4 ring = vec4(.0);
instance uniform float grow = 0.;
instance uniform float warn = 0.;
instance uniform vec4 glow : source_color = vec4(1.,1.,1.,0.);
varying vec3 loom;
varying float fibre;
varying flat int fabric;
varying float shade;

void sew_vertex(inout vec3 p, inout vec3 n, vec4 colour, float bend, bool sea) {
	if (sea) {
		// The sleeve joins the rigid tail as it swings. Its Jacobian
		// keeps the lighting continuous across the bending seam.
		float u = clamp((-.422-p.z)/1.091,0.,1.);
		p.x += bend * colour.a;
		n.z += n.x * bend * 6.*u*(1.-u)/1.091;
		n = normalize(n);
	} else if (ring.w != .0) {
		float t = colour.a;
		vec3 mid = ring.xyz;
		vec3 end = vec3(bend,grow,warn);
		p += 4.*t*(1.-t)*mid + t*(2.*t-1.)*end;
		if (t > .0 && t < 1.) {
			// Inverse transpose of the bend, using the grain of the
			// sleeve, the pleats of the coat or the cord of the tail.
			vec3 grad = vec3(.92*ring.w,-1.59,1.10)*.232;
			if (ring.w > 1.5) { grad = vec3(.0,-.339,.0); }
			if (ring.w > 2.5) { grad = vec3(-.264,.047,-.026); }
			vec3 velocity = (4.-8.*t)*mid + (4.*t-1.)*end;
			n = normalize(n-grad*dot(n,velocity)/max(.67,1.+dot(grad,velocity)));
		}
	}
}

vec3 dye(vec3 c, int kind, float light, float pile, float fuzz) {
	if (seagoing && kind == 1 && c.r > 2.8*max(c.g, c.b)) {
		if (scarf.r < .99) {
			c = scarf*max(.1,c.r);
		}
	}
	float plush = smoothstep(.002,.022,pile);
	float hair = fuzz*plush;
	c *= mix(vec3(.61,.47,.45),vec3(1.),smoothstep(.01,.906,light));
	c *= mix(vec3(.83,.737,.69),vec3(1.13,1.10,1.08),clamp(hair+.47,0.,1.));
	return c;
}
