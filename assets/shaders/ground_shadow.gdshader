// The shadows things cast on the ground (src/effects/sun_shadows.gd). Each
// shadow is a picture drawn flat and slanted; this shader paints the ground
// that was already there, darkened, wherever the picture is solid. Because
// every shadow paints the same darkened ground, two shadows that overlap are
// no darker than one.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
// How dark a shadow is: 0 not at all, 1 the shade colour itself.
uniform float strength = 0.3;
// The colour the ground turns towards in a shadow.
uniform vec4 shade : source_color = vec4(0.04, 0.03, 0.14, 1.0);

void fragment() {
	vec4 ground = textureLod(screen_texture, SCREEN_UV, 0.0);
	// COLOR holds the picture's own colour here: only how solid it is counts.
	COLOR = vec4(mix(ground.rgb, shade.rgb, strength), COLOR.a);
}
