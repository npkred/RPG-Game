// Draws the part of the hero below the water line as if under water:
// tinted blue and see-through, with a light foam line where the water
// meets the body. The hero sets water_line every frame (in the sprite's own
// pixels: 0 is at the feet, negative is higher up). A large value turns the
// effect off.
shader_type canvas_item;

uniform float water_line = 100000.0;
uniform vec4 water_tint : source_color = vec4(0.14, 0.62, 0.87, 1.0);
uniform vec4 foam_color : source_color = vec4(0.65, 0.99, 0.86, 1.0);

varying vec2 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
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
