shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx, diffuse_burley;

// The tide. One sheet: colour by how deep it is, foam where it is thin or meets something, streaks that
// show the pull, rings round swimmers, the whirlpool, and past the brink the fall itself.
uniform sampler2D screen_map : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 shallow : source_color = vec3(0.16, 0.92, 0.84);
uniform vec3 deep : source_color = vec3(0.0, 0.50, 0.68);
uniform vec3 foam_colour : source_color = vec3(0.96, 1.0, 0.98);
uniform float level = 0.0;
uniform float rush = 0.0;
uniform float brink = 7.0;
uniform vec4 whirl = vec4(0.0);
uniform vec4 rings[8];
uniform vec4 swimmers[8];
uniform int ring_count = 0;
uniform int swimmer_count = 0;
varying vec3 world;
varying float drop;

float swell(vec2 p) {
	return sin(p.x * 0.9 + TIME * 1.3) * 0.5 + sin(p.y * 1.3 - TIME * 1.7 + p.x * 0.4) * 0.35 + sin(p.x * 2.7 - p.y * 1.9 + TIME * 2.3) * 0.15;
}

void vertex() {
	drop = UV.y;
	float edge = smoothstep(brink, brink - 2.5, VERTEX.z);
	VERTEX.y += swell(VERTEX.xz) * 0.045 * edge;
	vec2 out_way = VERTEX.xz - whirl.xy;
	float far = length(out_way);
	VERTEX.y -= whirl.z * 0.95 * exp(-far * far * 0.42) - whirl.z * 0.16 * exp(-(far - 3.2) * (far - 3.2) * 0.9);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Height in z, slope in xy.
vec3 waves(vec2 p, vec2 flow) {
	vec3 a = texture(cloud_map, p * 0.11 - flow * 0.055 + vec2(TIME * 0.012, 0.0)).xyz;
	vec3 b = texture(cloud_map, p.yx * 0.23 - flow.yx * 0.12 - vec2(0.0, TIME * 0.02)).xyz;
	return vec3((a.xy - 0.5) + (b.yx - 0.5) * 0.7, a.z * 0.6 + b.z * 0.4);
}

// No refraction or swimmer loops beyond the shelf. By the time the old sheet
// ends, the opaque bay below it takes over all the way to the distant ridges.
vec3 open_water(vec2 p, float reach) {
	float rib = texture(cloud_map, p * vec2(0.07, 0.17) - TIME * vec2(0.006, 0.026)).z;
	return mix(vec3(0.026, 0.36, 0.46), vec3(0.33, 0.61, 0.70), smoothstep(25.0, 83.0, reach)) * (0.91 + 0.18 * rib);
}

void fragment() {
	bool inland = world.x > -9.0 && world.x < 7.35;
	float reach = length(world.xz);
	if (drop > 0.0) {
		// The fall: glassy and green where it bends over, then long ropes that whiten on the way down.
		// At low tide only a trickle comes over in front of the terraces, and it tears apart on the way down.
		float over = inland ? max(smoothstep(0.02, 0.35, level), 1.0 - smoothstep(0.3, 3.2, drop)) : 1.0;
		float run = sqrt(drop);
		vec2 p = vec2(world.x + sin(world.x * 1.7) * 0.12, run);
		float broad = texture(cloud_map, vec2(p.x * 0.21, p.y * 0.10 - TIME * 0.30)).z;
		p.x += (broad - 0.5) * 0.28 * smoothstep(0.12, 2.2, run);
		float rope = texture(cloud_map, vec2(p.x * 0.62 + 0.3, p.y * 0.16 - TIME * 0.46)).z;
		float hair = texture(cloud_map, vec2(p.x * 1.9 + (rope - 0.5) * 0.18, p.y * 0.24 - TIME * 0.62)).z;
		float body = broad * 0.4 + rope * 0.38 + hair * 0.22;
		float foam = smoothstep(0.66 - 0.22 * smoothstep(0.2, 2.6, run), 0.80 - 0.18 * smoothstep(0.2, 2.6, run), body);
		foam = max(foam, smoothstep(2.1, 3.2, run) * 0.72);
		// The lip roars: its foam carries over the edge and tears into ropes.
		foam = max(foam, smoothstep(0.75, 0.0, run - (rope - 0.5) * 1.6) * 0.92);
		vec3 glassy = mix(vec3(0.16, 0.74, 0.74), vec3(0.03, 0.42, 0.56), smoothstep(0.35, 0.65, broad));
		glassy *= mix(1.15, 0.8, smoothstep(0.0, 1.6, run));
		ALBEDO = mix(glassy * 0.70, foam_colour * mix(0.55, 0.85, hair), foam);
		// The face of the fall is in its own shade, so it brings some of the sky's light with it.
		EMISSION = mix(glassy * 0.28, vec3(0.68, 0.87, 0.90) * mix(0.35, 0.72, hair), foam);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3((rope - 0.5) * 2.2, 0.75 - run * 0.2, 0.8)), 0.0)).xyz);
		// Meet the same lower pool at every tide and disappear behind the headlands.
		float ends = (1.0 - smoothstep(8.4, 9.6, -world.y)) * (1.0 - smoothstep(30.0, 42.0, abs(world.x)));
		ALPHA = over * mix(0.93, 1.0, foam) * ends * mix(smoothstep(0.42, 0.6, body), 1.0, over);
		ROUGHNESS = mix(0.18, 0.75, foam);
		SPECULAR = 0.30;
	} else if (reach > 33.0) {
		ALBEDO = vec3(0.0);
		EMISSION = open_water(world.xz, reach);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		ALPHA = 1.0 - smoothstep(52.0, 84.0, reach);
	} else {
		float channel = (world.x < -9.4 || world.x > 7.4) ? 1.0 : 0.0;
		float pull = mix(1.1 + rush * 0.8, 2.6, channel) + 1.6 * smoothstep(brink - 4.0, brink, world.z);
		vec2 p = world.xz;
		vec2 out_way = p - whirl.xy;
		float far = length(out_way);
		float spin = whirl.z * smoothstep(4.6, 1.0, far);
		vec3 wave = waves(p, vec2(0.0, TIME * 1.5));
		vec3 n = normalize(vec3(wave.x, 3.4, wave.y));

		// Seen straight on, then again a little aside for the bend of the light.
		vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
		vec3 floor_at = (INV_VIEW_MATRIX * vec4(behind.xyz / behind.w, 1.0)).xyz;
		float under = world.y - floor_at.y;
		// At a low camera angle the paw we see through the surface can be well
		// behind that surface point. Protect both ends of the ray from foam
		// and refraction, and collect the small wake in the same pass.
		float swum = 0.0;
		float on_fur = 0.0;
		float wake = 0.0;
		float lace = wave.z;
		for (int i = 0; i < swimmer_count; i++) {
			float own = distance(p, swimmers[i].xy);
			vec3 gap = floor_at - swimmers[i].xzy;
			on_fur = max(on_fur, 1.0 - smoothstep(0.47, 1.34, dot(gap, gap)));
			swum = max(swum, 1.0 - smoothstep(0.50, 1.10, own));
			float pulse = fract(TIME * 0.85 + float(i) * 0.37);
			float rim = abs(own - 0.64 - pulse * 0.86 + (lace - 0.5) * 0.14);
			wake = max(wake, (1.0 - smoothstep(0.012, 0.064, rim)) * (1.0 - pulse) * 0.38);
		}
		swum = max(swum, on_fur);
		vec2 bent = SCREEN_UV + n.xz * 0.027 * (1.0 - swum) * clamp(under, 0.0, 1.0);
		vec4 aside = INV_PROJECTION_MATRIX * vec4(bent * 2.0 - 1.0, texture(depth_map, bent).r, 1.0);
		float bent_under = world.y - (INV_VIEW_MATRIX * vec4(aside.xyz / aside.w, 1.0)).y;
		if (bent_under < 0.02 || abs(bent_under - under) > 0.36 + 0.35 * under) {
			bent = SCREEN_UV;
			bent_under = under;
		}
		vec3 below = texture(screen_map, bent).rgb;
		float murk = 1.0 - exp(-max(bent_under, 0.0) * 0.36);
		vec3 tint = mix(shallow, deep, smoothstep(0.8, 5.0, bent_under)) * 1.12;
		vec3 through = below * mix(vec3(1.0), vec3(0.34, 1.06, 1.04), clamp(bent_under * 0.95, 0.0, 1.0));

		// A narrow contact line and a few loose flecks off the wet stone.
		float lip = (1.0 - smoothstep(0.018, 0.10 + lace * 0.074, under)) * 0.82;
		// Over a floor that is only just wet the lip would be the whole floor: there it is torn into patches.
		float flat_floor = inland ? smoothstep(0.8, 0.96, abs(normalize(cross(dFdx(floor_at), dFdy(floor_at)) + vec3(0.0, 1e-9, 0.0)).y)) : 0.0;
		lip *= mix(1.0, smoothstep(0.50, 0.66, lace) * 0.55, flat_floor);
		float second = 1.0 - smoothstep(0.01, 0.042, abs(under - 0.27 - (lace - 0.5) * 0.21));
		second *= smoothstep(0.48, 0.67, lace) * (1.0 - flat_floor);
		// Streaks that ride the current.
		float streak = texture(cloud_map, vec2(p.x * 0.30 + wave.x * 0.16, p.y * 0.034 - TIME * 0.034 * pull)).z;
		float fine = texture(cloud_map, vec2(p.x * 0.85 + wave.y * 0.16, p.y * 0.11 - TIME * 0.11 * pull)).z;
		float thread = 1.0 - abs(streak * 0.72 + fine * 0.28 - 0.5) * 10.0;
		float lines = smoothstep(0.2, 1.0, thread) * smoothstep(0.40, 0.66, fine) * mix(0.17, 0.32, max(channel, rush)) * (1.0 - spin);
		float torn_edge = smoothstep(brink - 2.6, brink, world.z);
		lines = max(lines, smoothstep(0.62 - torn_edge * 0.22, 0.80 - torn_edge * 0.1, streak * 0.45 + fine * 0.55) * torn_edge * 0.8);
		// Far out the lagoon lies still.
		lines *= smoothstep(-26.0, -8.0, p.y) * smoothstep(40.0, 16.0, abs(p.x));
		float foam = max(max(lip, second * 0.38), lines);

		if (whirl.z > 0.01 && far < 5.0) {
			float a = atan(out_way.y, out_way.x);
			// Ragged ribbons of foam. Two whole texture repeats close the
			// seam where the angle wraps around the funnel.
			float arm = a + whirl.w - log(far + 0.35) * 3.4;
			float grain = lace * 0.56 + fine * 0.44;
			float band = sin(arm * 3.0 + (grain - 0.5) * 0.95) * 0.5 + 0.5;
			float torn = texture(cloud_map, vec2(arm / PI, far * 0.35)).z;
			float froth = smoothstep(0.55, 0.95, band * 0.75 + torn * 0.55);
			froth *= 0.63 + 0.37 * smoothstep(0.35, 0.59, grain);
			foam = max(foam, froth * whirl.z * smoothstep(4.7, 3.2, far));
			foam = max(foam, whirl.z * smoothstep(0.75, 0.3, far));
			tint = mix(tint, deep, spin * 0.75);
			murk = max(murk, spin * 0.8);
		}
		for (int i = 0; i < ring_count; i++) {
			float gap = distance(p, rings[i].xy);
			float grow = 0.35 + rings[i].z * 2.6;
			foam = max(foam, smoothstep(0.16, 0.03, abs(gap - grow) + (lace - 0.5) * 0.2) * smoothstep(1.0, 0.1, rings[i].z) * rings[i].w);
		}
		foam = max(foam * (1.0 - swum * 0.93), wake * (1.0 - on_fur));
		float to_lip = brink - world.z + (lace - 0.5) * 0.5;
		tint = mix(tint, deep * 0.8, smoothstep(2.4, 0.5, to_lip) * 0.7);
		murk = max(murk, smoothstep(2.2, 0.4, to_lip) * 0.75);
		foam = max(foam, smoothstep(0.55, 0.12, to_lip) * 0.95 * (1.0 - on_fur * 0.85));
		foam = clamp(foam, 0.0, 1.0);
		// The opaque screen copy is missing the outer fur shells. TideSea
		// draws those before water. Tint the real coat more deeply as it sinks.
		float coat = on_fur * (1.0 - foam) * (1.0 - smoothstep(0.65, 1.55, under));
		float depth = smoothstep(0.02, 1.05, under);
		vec3 colour = mix(through, tint, murk * 0.9);
		colour = mix(colour, mix(vec3(0.045, 0.36, 0.32), vec3(0.026, 0.34, 0.43), depth), coat);
		float fresnel = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz)), 0.0, 1.0), 4.0);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(wave.x * 0.5, 1.0, wave.y * 0.5)), 0.0)).xyz);
		// What shows through is lit already, so only the foam and the glints take light here.
		ALBEDO = foam_colour * foam * (0.75 - 0.15 * spin);
		EMISSION = colour * (1.0 - foam * 0.92) * (1.0 - fresnel * 0.4) + vec3(0.7, 0.88, 0.92) * fresnel * 0.14 * (1.0 - foam);
		EMISSION += vec3(0.19, 0.26, 0.25) * foam * spin;
		ROUGHNESS = mix(0.21, 0.8, foam);
		SPECULAR = mix(0.24, 0.1, foam) * (1.0 - swum * 0.65);
		ALPHA = smoothstep(0.0, 0.035, under) * mix(1.0, 0.23 + 0.34 * depth, coat);
		if (reach > 15.0) {
			float calm = smoothstep(15.0, 33.0, reach);
			ALBEDO *= 1.0 - calm;
			EMISSION = mix(EMISSION, open_water(p, reach), calm);
			ROUGHNESS = mix(ROUGHNESS, 1.0, calm);
			SPECULAR *= 1.0 - calm;
		}
	}
}
