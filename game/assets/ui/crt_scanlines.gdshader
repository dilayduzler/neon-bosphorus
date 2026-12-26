shader_type canvas_item;

// Subtle retro CRT scanlines + vignette inspired by Y2K hot-pink monitor UI.
uniform float scanline_alpha : hint_range(0.0, 0.4) = 0.11;
uniform float scanline_density : hint_range(100.0, 480.0) = 240.0;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.28;
uniform float sweep_speed : hint_range(0.0, 2.0) = 0.35;

void fragment() {
	vec2 uv = UV;
	float line = sin(uv.y * scanline_density * 3.14159265) * 0.5 + 0.5;
	float scan = (1.0 - line) * scanline_alpha;

	// Gentle refresh beam sweep
	float beam_y = fract(TIME * sweep_speed * 0.22);
	float beam = exp(-pow((uv.y - beam_y) * 18.0, 2.0)) * 0.035;

	// Corner vignette
	vec2 d = (uv - 0.5) * 2.0;
	float vig = clamp(dot(d, d) * vignette_strength, 0.0, 0.55);

	float alpha = clamp(scan + vig * 0.45, 0.0, 0.65);
	vec3 col = mix(vec3(0.03, 0.01, 0.08), vec3(1.0, 0.35, 0.68), beam * 6.0);
	COLOR = vec4(col, alpha);
}
