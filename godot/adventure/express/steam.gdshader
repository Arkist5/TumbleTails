shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

// Frost on a warm engine. Each pulse has a core and a wreath of smaller
// bubbles, tilted by a common gust. All centres move in metres at track
// speed so the stack can reverse through its own puffs in a saved replay.
instance uniform float grow = 0.;
instance uniform float heat = 0.;
varying float show;
varying float lit;
varying float tint;

void vertex() {
	float seed = INSTANCE_CUSTOM.w;
	float t = fract(heat / 39.65 + INSTANCE_CUSTOM.x);
	float d = smoothstep(.0,.16,t);
	float dissipate = smoothstep(.49,1.,t);
	float rise = 1. - exp(-3.8*t);
	float trail = t * (1. - exp(-6.2*t));
	float roll = seed*TAU + t*6.26;
	float around = INSTANCE_CUSTOM.y + roll;
	float ring = INSTANCE_CUSTOM.z;
	vec3 wobble = vec3(cos(around)*.54,sin(around),cos(around)) * ring;
	vec3 center = vec3(-27.1*trail, 4.65*rise + 2.83*t, (seed-.5)*t*2.2);
	// The steam still rises as the braking locomotive falls back under it.
	center.x += min(18.0 * t, max(0.0, heat - grow) * .68) * smoothstep(.02,.28,t);
	center.y += (seed-.5)*rise*.8;
	center.z += sin(t*9.58 + 6.2*seed)*t*.97;
	center += wobble * (.29 + rise * 1.11);
	float radius = (.34 + 1.46*rise + d*.16) * (1. - .35 * ring);
	radius *= (1. - .46*dissipate) * (.94 + .18*seed);
	vec3 point = VERTEX * radius;
	point.x *= 1. + .49*t;
	VERTEX = center + point;
	show = (1. - dissipate) * smoothstep(0.,.03,t) * (1. - t*.28);
	lit = smoothstep(-.95,.84, NORMAL.y + .18 * wobble.y);
	tint = smoothstep(.09,.69,t);
}

void fragment() {
	float round_edge = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.);
	vec3 top = mix(vec3(1.21,1.01,.80),vec3(.80,.91,1.16),tint);
	vec3 bottom = mix(vec3(.33,.25,.37),vec3(.27,.29,.62),tint);
	ALBEDO = mix(bottom,top,lit) + .12 * (1. - round_edge);
	ALPHA = show * smoothstep(3.5,7.1,length(VERTEX)) * smoothstep(.0,.77,round_edge) * .81;
}
