shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The sea of cloud: white billows with the deep blue morning showing between them.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(0.05, 0.27, 0.78);
uniform vec3 blue : source_color = vec3(0.20, 0.54, 0.96);
uniform vec3 haze : source_color = vec3(0.70, 0.88, 1.0);
uniform vec3 sun_way = vec3(-0.5, 0.8, 0.34);
uniform float veil = 0.0;
uniform float drift = 1.0;
varying vec3 world;

vec3 billow(vec2 p, float t, float lod) {
	vec3 a = textureLod(cloud_map, p * 0.017 + vec2(t * 0.0022, t * 0.0007), lod).xyz;
	vec3 b = textureLod(cloud_map, p.yx * 0.041 + vec2(-t * 0.0021, t * 0.0021), lod).xyz;
	return vec3((a.xy - 0.5) * 0.7 + (b.yx - 0.5) * 0.45, a.z * 0.66 + b.z * 0.34);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.y += (billow(world.xz, TIME * drift, 2.0).z - 0.5) * 3.4;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	float t = TIME * drift;
	vec2 p = world.xz;
	float lod = max(textureQueryLod(cloud_map, p * 0.041).x, 0.0);
	vec3 fine = billow(p, t, lod);
	vec3 soft_shape = billow(p, t, lod + 3.2);
	vec3 puff = mix(fine, soft_shape, 0.62);
	float height = puff.z;
	float mass = smoothstep(0.38, 0.60, height + (fine.z - soft_shape.z) * 0.35);
	float lit = clamp(0.55 - dot(puff.xy, normalize(sun_way.xz)) * 2.8, 0.0, 1.0);
	vec3 white = mix(vec3(0.34, 0.60, 1.08), vec3(1.75, 1.72, 1.62), smoothstep(0.30, 0.86, lit * 0.75 + height * 0.45));
	vec3 colour = mix(mix(deep, blue, smoothstep(0.12, 0.34, height)), white, mass);
	float far = smoothstep(30.0, 170.0, length(p));
	colour = mix(colour, haze * 1.35, far * 0.6);
	float raw = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float soft = smoothstep(0.0, 2.4, VERTEX.z - behind.z / behind.w);
	ALBEDO = mix(colour, white, veil);
	ALPHA = soft * mix(1.0, smoothstep(0.50, 0.85, height) * 0.7, veil) * smoothstep(1.0, 4.0, -VERTEX.z);
}
