shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float travel_m = 0.0;
uniform float lane_w = 2.2;
uniform float fog_start = 52.0;
uniform float fog_end = 98.0;
uniform vec3 fog_color : source_color = vec3(0.055, 0.082, 0.22);
uniform vec3 road_tint : source_color = vec3(0.032, 0.042, 0.095);
uniform vec3 left_neon : source_color = vec3(0.08, 0.92, 1.0);
uniform vec3 right_neon : source_color = vec3(1.0, 0.25, 0.68);
uniform vec3 center_neon : source_color = vec3(0.22, 0.58, 1.0);
uniform float player_lane_x = 0.0;
uniform float fever_mix = 0.0;
uniform float dash_mix = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float x = world_pos.x;
	// world_pos.z is already in stationary 3D world space (road mesh follows camera Z)
	float rz = -world_pos.z;
	float cam_dist = length(CAMERA_POSITION_WORLD - world_pos);

	// Wet dark asphalt base
	float grain = noise2(vec2(x * 3.5, rz * 1.8));
	float puddle = smoothstep(0.42, 0.72, noise2(vec2(x * 0.48, rz * 0.22)));
	vec3 road_col = road_tint + vec3(0.012, 0.016, 0.032) * grain;

	// Outer sidewalk zone beyond the 3 lanes
	float road_half = lane_w * 1.5 + 0.35;
	float on_sidewalk = step(road_half, abs(x));
	vec3 sidewalk_col = road_tint * 1.65 + vec3(0.01, 0.01, 0.025);
	float tile_grid = max(smoothstep(0.92, 0.99, fract(x * 1.2)), smoothstep(0.92, 0.99, fract(rz * 0.5)));
	sidewalk_col += center_neon * 0.14 * tile_grid;
	vec3 col = mix(road_col, sidewalk_col, on_sidewalk);

	// Fever mode shifts neon palette toward hot gold energy
	vec3 fever_gold = vec3(1.0, 0.82, 0.24);
	vec3 active_left = mix(left_neon, fever_gold, fever_mix * 0.72);
	vec3 active_right = mix(right_neon, vec3(1.0, 0.68, 0.18), fever_mix * 0.72);
	vec3 active_center = mix(center_neon, fever_gold, fever_mix * 0.82);

	// Glowing outer neon lane rails (left / right theme colors)
	float rail_dist = abs(abs(x) - (road_half - 0.08));
	float rail_core = exp(-rail_dist * 14.0);
	float rail_halo = exp(-rail_dist * 3.2) * 0.45;
	vec3 rail_col = mix(active_left, active_right, step(0.0, x));
	col += rail_col * (rail_core * (1.15 + fever_mix * 0.35) + rail_halo);

	// Inner dashed lane dividers between the 3 lanes (x = +- lane_w * 0.5)
	float div_dist = min(abs(x - lane_w * 0.5), abs(x + lane_w * 0.5));
	float dash = smoothstep(0.32, 0.38, fract(rz * 0.18)) * smoothstep(0.94, 0.88, fract(rz * 0.18));
	float div_line = exp(-div_dist * 22.0) * dash;
	col += mix(active_left, vec3(0.85, 0.95, 1.0), 0.45) * div_line * 0.78;

	// Wet-road neon puddle reflections
	float reflect_band = exp(-abs(abs(x) - road_half * 0.72) * 0.95);
	float ripple = 0.65 + 0.35 * sin(rz * 1.4 + x * 2.1);
	vec3 ref_col = mix(active_left, active_right, step(0.0, x));
	col += ref_col * puddle * reflect_band * ripple * 0.34 * (1.0 - on_sidewalk);

	// Player lane aiming guide beam & dash overdrive streaks
	float lane_dx = abs(x - player_lane_x);
	float lane_guide = (1.0 - on_sidewalk) * (1.0 - smoothstep(lane_w * 0.24, lane_w * 0.45, lane_dx));
	float guide_edge = (1.0 - on_sidewalk) * exp(-abs(lane_dx - lane_w * 0.42) * 18.0);
	float guide_pulse = 0.75 + 0.25 * sin(rz * 0.55 - TIME * 7.5);
	vec3 guide_col = mix(vec3(0.22, 0.92, 1.0), fever_gold, fever_mix * 0.75);
	col += guide_col * (lane_guide * 0.16 * guide_pulse + guide_edge * 0.38);
	if (dash_mix > 0.01) {
		float streak = smoothstep(0.45, 0.95, fract(rz * 0.42 - TIME * 6.0)) * (1.0 - smoothstep(0.0, lane_w * 0.42, lane_dx));
		col += vec3(0.75, 0.98, 1.0) * streak * dash_mix * 0.85 * (1.0 - on_sidewalk);
	}

	// Center subtle cyber speed chevrons
	float center_mask = exp(-abs(x) * 3.5) * (1.0 - on_sidewalk);
	float chevron_z = fract(rz * 0.12 - abs(x) * 0.25);
	float chevron = smoothstep(0.84, 0.90, chevron_z) * smoothstep(0.98, 0.92, chevron_z);
	col += active_center * chevron * center_mask * (0.32 + fever_mix * 0.28);

	// Smooth horizon fog blend & alpha fade so distant road meets the skyline cleanly
	float fog = smoothstep(fog_start, fog_end, cam_dist);
	ALBEDO = mix(col, fog_color, fog * 0.85);
	ALPHA = 1.0 - smoothstep(fog_end - 8.0, fog_end + 4.0, cam_dist);
}
