shader_type spatial;
render_mode specular_disabled, alpha_to_coverage;
#include "cotton.gdshaderinc"
uniform float layer = .5;

void vertex() {
	loom = VERTEX;
	fibre = UV.x;
	fabric = int(round(UV.y));
	shade = UV2.x;
	sew_vertex(VERTEX,NORMAL,COLOR,heat,seagoing);
	if (fibre < .001) {
		// Eyes, gilt, teeth and areas without fluff need no shells.
		VERTEX = vec3(uintBitsToFloat(0x7fc00000u));
	} else {
		vec3 down = vec3(0.,-1.,0.) * mat3(MODEL_MATRIX);
		float droop = seagoing ? .49 : .266;
		float pile = fibre * layer * (seagoing ? .743 : 1.);
		VERTEX += normalize(NORMAL + down * droop * layer) * pile;
	}
}

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX,FRAGCOORD.xy,CAMERA_VISIBLE_LAYERS,VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 hair = texture(strands,(loom+vec3(0.,.027*layer,0.))*(seagoing ? 4.84 : 3.39)).rgb;
	float height = seagoing ? .32*hair.r + .68*hair.b : .49*hair.r + .51*hair.b;
	float edge = max(fwidth(height),.035);
	ALPHA = clamp((height-.91*layer)/edge+.5,0.,1.);
	ALPHA_SCISSOR_THRESHOLD = .35;
	ALPHA_ANTIALIASING_EDGE = .30;
	ALPHA_TEXTURE_COORDINATE = loom.xy * 512.;
	vec3 base = dye(COLOR.rgb,fabric,shade,fibre,mix(height,layer,.39)-.09);
	base *= .89+.213*hair.g;
	if (seagoing) { base *= vec3(.82,.92,.99); }
	ALBEDO = mix(base,glow.rgb,glow.a);
	ROUGHNESS = seagoing ? .67 : .94;
	AO = .31+.69*shade;
	AO_LIGHT_AFFECT = .28;
	EMISSION = glow.rgb*glow.a*.43;
}

#include "res://modes/ball/shaders/velvet.gdshaderinc"
