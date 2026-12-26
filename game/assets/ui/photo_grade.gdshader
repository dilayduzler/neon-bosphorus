shader_type canvas_item;

// Live 4-slider color grading + over-edit artifact preview for NeonLab.
// Strict gl_compatibility (GLES3) safe.
uniform float exposure : hint_range(0.0, 1.0) = 0.5;
uniform float contrast : hint_range(0.0, 1.0) = 0.5;
uniform float saturation : hint_range(0.0, 1.0) = 0.5;
uniform float warmth : hint_range(0.0, 1.0) = 0.5;
uniform float artifact_amt : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 col = tex.rgb;

	// Exposure multiplier: 0.4 .. 1.6
	float exp_mul = 0.4 + exposure * 1.2;
	col *= exp_mul;

	// Contrast around 0.5: 0.4 .. 1.8
	float con_mul = 0.4 + contrast * 1.4;
	col = (col - vec3(0.5)) * con_mul + vec3(0.5);

	// Luma saturation: 0.0 .. 2.0
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float sat_mul = saturation * 2.0;
	col = mix(vec3(luma), col, sat_mul);

	// Warmth R/B shift: -0.18 .. +0.18
	float w_shift = (warmth - 0.5) * 0.36;
	col.r += w_shift;
	col.b -= w_shift;

	col = clamp(col, vec3(0.0), vec3(1.0));

	// Subtle posterization / banding when over-edited ("deep-fried" preview)
	if (artifact_amt > 0.01) {
		float levels = mix(16.0, 4.0, clamp(artifact_amt, 0.0, 1.0));
		vec3 posterized = floor(col * levels) / levels;
		col = mix(col, posterized, clamp(artifact_amt, 0.0, 1.0));
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), tex.a);
}
