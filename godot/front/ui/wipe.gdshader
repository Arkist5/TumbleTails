shader_type canvas_item;
// A sunny curtain with a soft scalloped edge sweeps across, then off the other side.
uniform float cover = 0.0;
uniform float leaving = 0.0;
uniform float aspect = 1.777;
// Zero for the ordinary polka dots. The opening has a printed face that
// must fit completely even when the game window changes shape.
uniform float print_aspect = 0.;
uniform float stamped = 0.;
uniform sampler2D ticket : filter_linear, repeat_disable;
uniform vec4 front : source_color = vec4(1.0, 0.81, 0.21, 1.0);
uniform vec4 band : source_color = vec4(0.19, 0.86, 0.82, 1.0);
uniform vec4 ink : source_color = vec4(0.098, 0.176, 0.341, 1.0);

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	float along = (p.x + p.y * 0.35) / (aspect + 0.35);
	along = mix(along, 1.0 - along, leaving);
	float scallop = abs(sin((p.y - p.x * 0.35) * 16.0)) * 0.035;
	float edge = cover * 1.3 - along - scallop * (1.0 - step(0.999, cover));
	float w = fwidth(edge);
	vec4 colour = mix(ink, band, smoothstep(0.012, 0.012 + w, edge));
	colour = mix(colour, ink, smoothstep(0.075, 0.075 + w, edge));
	vec4 cloth = front;
	if (print_aspect > 0.) {
		vec2 fit = max(vec2(1.), vec2(aspect / print_aspect, print_aspect / aspect));
		vec2 label = (UV - .5) * fit + .5;
		if (all(lessThanEqual(abs(label - .5), vec2(.5)))) {
			cloth = texture(TEXTURE, label);
		}
	} else {
		vec2 cell = fract(p * 9.0 + vec2(floor(p.y * 9.0) * 0.5, 0.0)) - 0.5;
		cloth.rgb *= 1. + .06 * (1. - smoothstep(.16, .18, length(cell)));
		if (stamped > .5) {
			// Subviewports give us premultiplied ink, including the shadow.
			vec2 point = p - .5 * vec2(aspect,1.);
			point = mat2(vec2(.99955,.03),vec2(-.03,.99955)) * point;
			vec2 paper = vec2(1536.,558.) * min(aspect/1706.,1./1080.);
			vec2 uv = point / paper + .5;
			vec4 inked = texture(ticket, uv);
			cloth.rgb = inked.rgb + cloth.rgb * (1. - inked.a);
		}
	}
	colour = mix(colour, cloth, smoothstep(0.087, 0.087 + w, edge));
	COLOR = vec4(colour.rgb, smoothstep(0.0, w, edge));
}
