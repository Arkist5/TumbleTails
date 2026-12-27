shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The sea of mist: slow swells, lit from the sun side, soft wherever stone stands in it.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 light : source_color = vec3(1.0, 0.94, 0.84);
uniform vec3 body : source_color = vec3(0.80, 0.78, 0.96);
uniform vec3 shade : source_color = vec3(0.24, 0.38, 0.78);
uniform vec3 haze : source_color = vec3(1.0, 0.86, 0.72);
uniform vec3 sun_way = vec3(-0.6, 0.5, -0.6);
uniform float swell = 0.75;
uniform float cover = 1.0;
uniform float softness = 2.2;
uniform float drift = 1.0;
varying vec3 world;

// Height and slope of two drifting layers of billows.
vec3 billow(vec2 p, float t, float lod) {
	vec3 a = textureLod(cloud_map, p * 0.021 + vec2(t * 0.0016, t * 0.0007), lod).xyz;
	vec3 b = textureLod(cloud_map, p.yx * 0.047 + vec2(-t * 0.0021, t * 0.0015), lod).xyz;
	return vec3((a.xy - 0.5) * 0.62 + (b.yx - 0.5) * 0.5, a.z * 0.64 + b.z * 0.36);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = billow(world.xz, TIME * drift, 2.0).z;
	world.y += (h - 0.5) * 2.6 * swell;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float t = TIME * drift;
	vec2 p = world.xz;
	float lod = textureQueryLod(cloud_map, p * 0.047).x;
	// Mostly the blurred shapes: crisp creases look like marble, soft ones like vapour.
	vec3 fine = billow(p, t, lod);
	vec3 puff = mix(fine, billow(p, t, max(lod, 0.0) + 3.6), vec3(0.6, 0.6, 0.5));
	float height = puff.z;
	// Billows glow on the side that faces the sun and go to violet in the folds between.
	vec2 toward_sun = normalize(sun_way.xz);
	float lit = clamp(0.48 - dot(puff.xy, toward_sun) * 2.6, 0.0, 1.0);
	float fold = smoothstep(0.12, 0.62, height);
	vec3 colour = mix(shade, body, smoothstep(0.08, 0.62, lit * 0.55 + fold * 0.5));
	colour = mix(colour, light, smoothstep(0.35, 0.8, lit) * smoothstep(0.15, 0.6, height));
	float far = smoothstep(25.0, 150.0, length(p));
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float toward = pow(max(dot(normalize(way.xz), normalize(sun_way.xz)), 0.0), 3.0);
	colour = mix(colour, haze, far * 0.5);
	colour += light * toward * (0.12 + far * 0.4);
	// The stage hangs over it and keeps the light off.
	colour *= mix(vec3(0.80, 0.74, 0.78), vec3(1.0), smoothstep(7.0, 19.0, length((p - vec2(0.5, 1.0)) * vec2(0.85, 1.15))));

	float raw = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	float soft = smoothstep(0.0, softness, gap);
	float hole = mix(1.0, smoothstep(0.42, 0.8, height), 1.0 - cover);
	ALBEDO = colour;
	ALPHA = soft * hole * mix(0.55, 1.0, cover) * smoothstep(1.0, 4.0, -VERTEX.z);
}
