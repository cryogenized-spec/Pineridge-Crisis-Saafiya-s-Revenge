shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec2 drift = vec2(1.0, 0.0);

void fragment() {
	vec2 offset = normalize(drift) * SCREEN_PIXEL_SIZE * (2.0 + 13.0 * strength);
	vec3 sharp = texture(scene, SCREEN_UV).rgb;
	vec3 ghost = texture(scene, SCREEN_UV + offset).rgb;
	vec3 edge = texture(scene, SCREEN_UV - offset * 0.65).rgb;
	float vignette = smoothstep(0.23, 0.7, length(SCREEN_UV - 0.5));
	vec3 overlap = sharp * 0.49 + ghost * 0.36 + edge * 0.15;
	COLOR = vec4(mix(sharp, overlap, strength) * (1.0 - vignette * strength * 0.32), 1.0);
}
