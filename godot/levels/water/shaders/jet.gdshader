shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

// Thick rope of water. The mesh is a unit tube; time along the flight is spread over UV.y.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 clear : source_color = vec3(0.30, 0.82, 0.86);
uniform vec3 white : source_color = vec3(0.97, 1.0, 1.0);
uniform float speed = 15.0;
uniform float fall = 7.5;
uniform float width = 0.6;
uniform bool column = false;
instance uniform float head = 1.0;
instance uniform float tail = 0.0;
varying float along;
varying float life;

void vertex() {
	float t = mix(tail, head, UV.y);
	vec2 ring = VERTEX.xy;
	if (column) {
		// The spout: straight up, narrow waist, wide foot and a mushroom of foam on top.
		float y = UV.y * head;
		float w = mix(1.5, 0.75, smoothstep(0.0, 0.35, UV.y)) + smoothstep(0.62, 0.95, UV.y) * 0.95;
		w *= sqrt(max(0.0, 1.0 - pow(UV.y, 9.0))) * (1.0 - tail * 0.9);
		w *= 1.0 + 0.10 * sin(UV.x * 31.4 + TIME * 14.0 + y * 3.0) + 0.06 * sin(UV.x * 18.8 - TIME * 21.0);
		VERTEX = vec3(ring.x * w, y - 0.4, ring.y * w);
		NORMAL = vec3(ring.x, 0.2, ring.y);
		along = -y * 0.5;
		life = UV.y;
	} else {
		// Mirrored, so the outside of the tube is its front.
		ring.x = -ring.x;
		float round_off = sqrt(max(0.0, 1.0 - pow(UV.y, 12.0)));
		float w = width * (0.55 + 0.5 * smoothstep(0.0, 0.5, t)) * round_off;
		w *= 1.0 + 0.13 * sin(UV.x * 25.1 + t * 40.0 - TIME * 34.0) + 0.08 * sin(UV.x * 12.6 - t * 65.0 + TIME * 47.0);
		VERTEX = vec3(ring * w, 0.0) + vec3(0.0, -0.5 * fall * t * t, speed * t);
		NORMAL = vec3(ring, 0.0);
		along = t * 14.0;
		life = UV.y;
	}
}

void fragment() {
	float rope = texture(cloud_map, vec2(UV.x * 2.0, along * 0.30 - TIME * 1.5)).z * 0.5 + texture(cloud_map, vec2(UV.x * 5.0 + 0.4, along * 0.42 - TIME * 2.2)).z * 0.5;
	float hair = texture(cloud_map, vec2(UV.x * 9.0, along * 0.35 - TIME * 2.8)).z;
	float foam = smoothstep(0.50, 0.62, rope * 0.75 + hair * 0.25 + smoothstep(0.6, 1.0, life) * 0.16 + (column ? 0.0 : 0.05 + life * 0.05));
	vec3 water = mix(vec3(0.05, 0.56, 0.68), clear, smoothstep(0.32, 0.55, rope));
	ALBEDO = mix(water, white * mix(0.70, 1.0, hair), foam);
	EMISSION = ALBEDO * 0.24;
	ROUGHNESS = mix(0.12, 0.7, foam);
	SPECULAR = 0.6;
}
