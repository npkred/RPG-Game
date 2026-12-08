// The gold glow round an elite creature (src/entities/enemies/enemy.gd,
// make_elite()): a one-pixel outline round its picture that pulses, and its
// colours warmed a little. The creature's modulate (its white flash when hit)
// still works.
shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(1.0, 0.82, 0.25, 1.0);
uniform vec4 warmth : source_color = vec4(1.12, 1.02, 0.86, 1.0);
uniform float pulse_speed = 5.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 colour = texture(TEXTURE, UV);
	if (colour.a < 0.5) {
		float around = texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a;
		around += texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a;
		around += texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		around += texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y)).a;
		if (around > 0.5) {
			float pulse = 0.8 + 0.2 * sin(TIME * pulse_speed);
			colour = vec4(glow_color.rgb, glow_color.a * pulse);
		}
	} else {
		colour.rgb *= warmth.rgb;
	}
	COLOR = colour * tint;
}
