// Darkness over a dark room, with round pools of light cut out of it
// (src/effects/darkness.gd). Each light is (x, y, radius, warmth): x, y and
// radius in pixels from the top left of the rectangle, warmth from 0 (plain
// light) to 1 (firelight, tinted orange). The edge of each pool falls off in
// three hard steps, which suits pixel art better than a smooth fade.
shader_type canvas_item;

const int MAX_LIGHTS = 16;

uniform vec4 lights[MAX_LIGHTS];
uniform int light_count = 0;
uniform vec4 shade : source_color = vec4(0.02, 0.01, 0.05, 0.94);
uniform vec2 rect_size = vec2(640.0, 360.0);
uniform vec4 fire_tint : source_color = vec4(1.0, 0.6, 0.25, 0.22);

void fragment() {
	vec2 spot = floor(UV * rect_size) + 0.5;
	float lit = 0.0;
	float warm = 0.0;
	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (i >= light_count) {
			break;
		}
		float reach = lights[i].z;
		float d = distance(spot, lights[i].xy);
		float step_lit = d < reach * 0.6 ? 1.0 : (d < reach * 0.8 ? 0.65 : (d < reach ? 0.3 : 0.0));
		lit = max(lit, step_lit);
		warm = max(warm, step_lit * lights[i].w);
	}
	float dark = shade.a * (1.0 - lit);
	float glow = fire_tint.a * warm;
	float alpha = clamp(dark + glow, 0.0, 1.0);
	vec3 color = alpha > 0.0 ? (shade.rgb * dark + fire_tint.rgb * glow) / (dark + glow) : shade.rgb;
	COLOR = vec4(color, alpha);
}
