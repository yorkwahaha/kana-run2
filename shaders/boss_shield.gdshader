shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

uniform float damage_ratio = 0.0;
uniform float pulse = 0.7;

varying vec2 shield_uv;

void vertex() {
	shield_uv = UV;
}

void fragment() {
	vec2 uv = shield_uv;
	float edge_y = smoothstep(0.0, 0.14, uv.y) * smoothstep(1.0, 0.86, uv.y);
	float edge_x = smoothstep(0.0, 0.06, uv.x) * smoothstep(1.0, 0.94, uv.x);
	float rim = max(1.0 - smoothstep(0.0, 0.09, uv.y), 1.0 - smoothstep(0.0, 0.09, 1.0 - uv.y));
	float side_rim = max(1.0 - smoothstep(0.0, 0.04, uv.x), 1.0 - smoothstep(0.0, 0.04, 1.0 - uv.x));

	// Cyber diagonal energy scanlines + honeycomb grid
	float diag_a = abs(fract((uv.x * 12.0 + uv.y * 4.5) - TIME * 0.85) - 0.5);
	float diag_b = abs(fract((uv.x * 12.0 - uv.y * 4.5) + TIME * 0.65) - 0.5);
	float hex_grid = smoothstep(0.14, 0.03, min(diag_a, diag_b));
	float scan = 0.75 + 0.25 * sin(uv.y * 44.0 - TIME * 9.0);

	// Damage fissures appear and flicker orange-red as damage_ratio climbs
	float crack_wave = abs(sin(uv.x * 19.0 + uv.y * 11.0) + cos(uv.x * 7.0 - uv.y * 23.0 + 1.4));
	float crack_mask = smoothstep(1.35 - damage_ratio * 1.15, 1.05 - damage_ratio * 1.05, crack_wave);
	float crack_flicker = 0.65 + 0.35 * sin(TIME * (14.0 + damage_ratio * 16.0));

	vec3 gold_col = vec3(1.0, 0.84, 0.24);
	vec3 ember_col = vec3(1.0, 0.26, 0.18);
	vec3 base_col = mix(gold_col, ember_col, clamp(damage_ratio * 0.85, 0.0, 1.0));
	vec3 col = base_col * (0.65 + 0.55 * hex_grid + 0.70 * max(rim, side_rim));
	col += vec3(1.0, 0.96, 0.85) * crack_mask * damage_ratio * crack_flicker * 0.95;

	float body_alpha = (0.14 + 0.24 * hex_grid + 0.42 * max(rim, side_rim) + 0.30 * crack_mask * damage_ratio) * scan;
	float alpha = clamp(body_alpha * (0.45 + 0.55 * edge_y * edge_x) * pulse, 0.0, 0.88);
	if (!OUTPUT_IS_SRGB) {
		col = pow(col, vec3(2.2));
	}
	ALBEDO = col;
	ALPHA = alpha;
}
