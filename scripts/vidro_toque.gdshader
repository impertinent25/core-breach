shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float coverage = 1.0 - smoothstep(0.78, 1.0, r);
	vec2 step_uv = SCREEN_PIXEL_SIZE * clamp(0.0019 / SCREEN_PIXEL_SIZE.y, 0.65, 2.4);
	vec3 c = texture(screen, SCREEN_UV + step_uv).rgb
		+ texture(screen, SCREEN_UV - step_uv).rgb
		+ texture(screen, SCREEN_UV + vec2(step_uv.x, -step_uv.y)).rgb
		+ texture(screen, SCREEN_UV + vec2(-step_uv.x, step_uv.y)).rgb;
	COLOR = vec4(c * 0.25, 0.29 * coverage);
}
