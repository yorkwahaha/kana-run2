shader_type spatial;
// Runner sprite-sheet frame on a quad + white flash (hit_wrong / hit_shield). Never shakes the camera.
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0);   // uv x, y, w, h of the current frame
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 aura_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float aura_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 c = texture(tex, region.xy + UV * region.zw);
	float max_ch = max(c.r, max(c.g, c.b));
	float min_ch = min(c.r, min(c.g, c.b));
	float sat = (max_ch > 0.01) ? (max_ch - min_ch) / max_ch : 0.0;
	// Recolor cyber jacket/visor cool accents strongly while preserving skin & dark linework.
	float cool_outfit = smoothstep(0.18, 0.42, sat) * smoothstep(0.0, 0.16, (c.b + c.g * 0.5) - c.r * 0.9);
	vec3 outfit_col = max_ch * aura_color.rgb * 1.18;
	vec3 base_tinted = mix(c.rgb, c.rgb * aura_color.rgb * 1.32, aura_strength * 0.25);
	vec3 tinted = mix(base_tinted, outfit_col, cool_outfit * clamp(aura_strength * 1.55, 0.0, 1.0));
	if (rim_strength > 0.05 && c.a > 0.1) {
		float rim = smoothstep(0.2, 0.65, abs(UV.x - 0.5) * 2.0);
		tinted += rim_color.rgb * rim * rim_strength * 0.5;
	}
	ALBEDO = mix(tinted, vec3(1.0), flash);
	ALPHA = c.a * opacity;
}
