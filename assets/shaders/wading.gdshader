// Draws the hero. Hydra's outfit first (src/core/outfits.gd): a pixel of
// one of the colours in dye_from is drawn in the colour at the same place in
// dye_to (dye_count says how many there are; 0 = Hydra's own colours).
// Then the part of the hero below the water line is drawn as if under
// water: tinted blue and see-through, with a light foam line where the
// water meets the body. The hero sets water_line every frame (in the
// sprite's own pixels: 0 is at the feet, negative is higher up). A large
// value turns the effect off.
shader_type canvas_item;

const int MAX_DYES = 24;

uniform float water_line = 100000.0;
uniform vec4 water_tint : source_color = vec4(0.14, 0.62, 0.87, 1.0);
uniform vec4 foam_color : source_color = vec4(0.65, 0.99, 0.86, 1.0);
uniform int dye_count = 0;
// Colours as vec4 (alpha unused): arrays of vec3 do not upload reliably.
uniform vec4 dye_from[MAX_DYES];
uniform vec4 dye_to[MAX_DYES];

varying vec2 local_position;
// The sprite's modulate. In fragment() COLOR already holds the picture, so
// the picture is read again from TEXTURE (to find the colours to dye) and
// multiplied by this instead.
varying vec4 tint;

void vertex() {
	local_position = VERTEX;
	tint = COLOR;
}

void fragment() {
	vec4 picture = texture(TEXTURE, UV);
	for (int i = 0; i < MAX_DYES; i++) {
		if (i >= dye_count) {
			break;
		}
		if (distance(picture.rgb, dye_from[i].rgb) < 0.006) {
			picture.rgb = dye_to[i].rgb;
			break;
		}
	}
	vec4 color = picture * tint;
	float depth = local_position.y - water_line;
	if (depth > 0.0 && color.a > 0.0) {
		if (depth < 1.0) {
			color.rgb = foam_color.rgb;
		} else {
			color.rgb = mix(color.rgb, water_tint.rgb, 0.55);
			color.a *= 0.45;
		}
	}
	COLOR = color;
}
