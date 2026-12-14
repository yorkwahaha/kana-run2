shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 hit_tint : source_color = vec4(1.0);
uniform float hit_strength = 0.0;
uniform vec3 custom_dark = vec3(0.18, 0.21, 0.29);
uniform vec3 custom_mid = vec3(0.35, 0.38, 0.46);
uniform vec3 custom_rim = vec3(0.14, 0.65, 0.92);
uniform vec3 custom_rim_alt = vec3(0.88, 0.24, 0.68);
uniform vec3 lane_ring_col = vec3(0.18, 0.92, 1.0);
uniform float lane_ring_mix = 0.0;
uniform float overclock = 0.0;

varying vec3 stone_pos;
varying vec3 stone_normal;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rock_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	stone_pos = VERTEX;
	stone_normal = NORMAL;
}

void fragment() {
	// Chiseled dark blue-slate granite texture across front, bevels, and sides.
	vec2 p = stone_pos.xy * 2.4 + vec2(stone_pos.z * 1.7, 0.0);
	float fine = hash2(floor(p * 14.0));
	float coarse = rock_noise(p * 3.2);
	float strata = rock_noise(vec2(p.x * 1.1, p.y * 5.5));

	vec3 n = normalize(stone_normal);
	// Crisp directional chisel lighting: bright top-left bevels, shadowed right/bottom cuts
	float key = max(dot(n, normalize(vec3(-0.38, 0.82, 0.65))), 0.0);
	float rim_cyan = max(dot(n, normalize(vec3(-1.0, 0.15, 0.15))), 0.0);
	float rim_mag = max(dot(n, normalize(vec3(1.0, 0.15, 0.15))), 0.0);
	float shade = 0.56 + 0.58 * key;

	vec3 rock = mix(custom_dark, custom_mid, coarse * 0.55 + strata * 0.30 + fine * 0.15);

	// Chiseled stone fissures near the outer rock edges
	float fissure_r = abs(stone_pos.x - (0.56 + 0.04 * floor(stone_pos.y * 9.0)));
	float crack_r = (1.0 - step(0.018, fissure_r)) * step(1.15, stone_pos.y);
	float fissure_l = abs(stone_pos.y - (0.42 - 0.18 * stone_pos.x));
	float crack_l = (1.0 - step(0.016, fissure_l)) * (1.0 - step(-0.38, stone_pos.x));
	float crack = max(crack_r, crack_l);

	vec3 base = rock * shade * (1.0 - crack * 0.62);
	// Subtle street-neon bounce light along side bevels so stone feels grounded in Tokyo night
	base += custom_rim * pow(rim_cyan, 2.2) * 0.46;
	base += custom_rim_alt * pow(rim_mag, 2.2) * 0.42;

	// Subtle recessed bevel rim line + carved neon rune ring around the kana center
	float on_front = smoothstep(0.24, 0.33, stone_pos.z);
	float edge_x = smoothstep(0.66, 0.74, abs(stone_pos.x));
	float edge_y = smoothstep(1.92, 2.02, stone_pos.y) + (1.0 - smoothstep(0.18, 0.28, stone_pos.y));
	vec3 rim_glow_col = mix(custom_rim, custom_rim_alt, 0.32);
	float ring_dist = length(stone_pos.xy - vec2(0.0, 1.28));
	float rune_ring = exp(-abs(ring_dist - 0.50) * 24.0);
	float rune_halo = exp(-abs(ring_dist - 0.50) * 6.0) * 0.34;
	vec3 ring_col = mix(mix(custom_rim, custom_rim_alt, step(0.0, stone_pos.x) * 0.45), lane_ring_col, lane_ring_mix);
	if (overclock > 0.01) {
		vec3 gold_over = vec3(1.0, 0.84, 0.22);
		float over_pulse = 0.78 + 0.22 * sin(TIME * 6.5);
		float over_amt = clamp(overclock, 0.0, 1.0) * over_pulse;
		rim_glow_col = mix(rim_glow_col, gold_over, over_amt);
		ring_col = mix(ring_col, gold_over, over_amt);
		base += gold_over * on_front * 0.18 * over_amt;
	}
	base += rim_glow_col * on_front * clamp(max(edge_x, edge_y), 0.0, 1.0) * (0.36 + overclock * 0.35);
	base += ring_col * on_front * (rune_ring * (0.85 + overclock * 0.45) + rune_halo);

	if (!OUTPUT_IS_SRGB) {
		base = pow(base, vec3(2.2));
	}
	ALBEDO = mix(base, hit_tint.rgb, clamp(hit_strength, 0.0, 0.92));
}
