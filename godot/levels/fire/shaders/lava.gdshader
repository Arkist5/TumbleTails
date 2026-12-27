shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

// Slow toy lava: rounded dark plates drifting on orange, bright cream seams, a hot rim where it meets anything.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(0.36, 0.022, 0.015);
uniform vec3 body : source_color = vec3(0.88, 0.17, 0.02);
uniform vec3 bright : source_color = vec3(1.0, 0.47, 0.09);
uniform vec3 crust : source_color = vec3(0.075, 0.035, 0.06);
varying vec3 world;

vec2 scatter(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Distance to the nearest seam between drifting plates, and a number for the plate.
vec3 plates(vec2 p, float t) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	float near = 9.0;
	float next = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 step_by = vec2(float(x), float(y));
			vec2 seed = scatter(cell + step_by);
			vec2 to = step_by + 0.5 + 0.38 * sin(t * (0.25 + seed.x * 0.3) + 6.28 * seed) - part;
			float d = dot(to, to);
			if (d < near) {
				next = near;
				near = d;
				id = seed.x;
			} else if (d < next) {
				next = d;
			}
		}
	}
	return vec3(sqrt(next) - sqrt(near), sqrt(near), id);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float t = TIME;
	vec2 warp = texture(cloud_map, p * 0.03 + vec2(t * 0.004, -t * 0.003)).xy - 0.5;
	vec2 flow = p + warp * 5.0 + vec2(t * 0.10, t * 0.05);
	float swirl = texture(cloud_map, flow * 0.045 + vec2(0.0, t * 0.006)).z;
	vec3 plate = plates(flow * 0.36, t);
	// Plates only where it has cooled; the rest is open and glowing.
	float cool = smoothstep(0.22, 0.50, swirl + (plate.z - 0.5) * 0.35);
	float seam = smoothstep(0.03, 0.22, plate.x);
	float skin = cool * seam;
	vec3 molten = mix(deep, body, smoothstep(0.15, 0.6, swirl + (0.3 - plate.x) * 0.4));
	molten = mix(molten, bright, smoothstep(0.17, 0.0, plate.x) * 0.75 * mix(0.4, 1.0, cool));
	vec3 colour = mix(molten * 0.95, crust * (0.7 + 0.9 * plate.z) + body * 0.10 * smoothstep(0.5, 0.2, plate.x), skin * 0.93);
	// Toy bubbles: a dome, a ring, gone.
	vec2 spot = floor(p * 0.5);
	vec2 chance = scatter(spot);
	float life = fract(t * (0.10 + chance.x * 0.12) + chance.y);
	float wide = 0.10 + 0.16 * life;
	float ring = length(fract(p * 0.5) - 0.25 - chance * 0.5);
	float bubble = smoothstep(wide, wide - 0.04, ring) * smoothstep(0.75, 0.82, life) * step(chance.x, 0.5);
	colour = mix(colour, bright * 1.15, bubble * smoothstep(wide - 0.09, wide - 0.02, ring));
	// The rim glows against floors, crusts and rock.
	float raw = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	float wave = 0.32 + 0.10 * sin(t * 1.6 + p.x * 1.9 + p.y * 1.3);
	colour = mix(colour, bright * 1.1, smoothstep(wave, wave - 0.16, gap));
	colour = mix(colour, body * 1.05, smoothstep(wave * 2.6, wave, gap) * 0.6);
	// Ripples in the wake of the twin spillways.
	vec2 foot = vec2(p.x < 0.0 ? -19.86 : 19.42, 12.14);
	float pour = length(p - foot) + warp.x * 1.34;
	float ripple = smoothstep(0.37, 1.0, cos(6.0 * pour - t * 5.2));
	colour = mix(colour, vec3(1.82, 0.54, 0.105), smoothstep(4.0, 0.6, pour) * (0.68 + 0.32 * ripple));
	colour *= 1.0 + warp.y * 0.62;
	// Further off it sinks into the smoky dark.
	colour *= mix(1.0, 0.45, smoothstep(12.0, 34.0, length(p)));
	ALBEDO = colour;
	ALPHA = 1.0;
}
