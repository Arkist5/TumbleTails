shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Only the glass in the cage changes colour. Each light has its own
// recorded intensity, so the red lights follow the correct hits on tape.
instance uniform float heat = 0.;
instance uniform float warn = 0.;

void fragment() {
	vec3 mint = vec3(.007,.86,.63);
	vec3 gold = vec3(1.,.327,.012);
	vec3 red = vec3(1.,.017,.042);
	vec3 emission = mix(mint,gold,smoothstep(.0,1.,heat));
	emission = mix(emission,red,smoothstep(1.,2.,heat));
	emission = mix(emission,vec3(.114,.265,.34),smoothstep(2.,3.,heat));
	emission *= COLOR.rgb;
	ALBEDO = emission;
	ROUGHNESS = .199;
	METALLIC = .14;
	EMISSION = emission * (.42 + 1.15*warn);
}
