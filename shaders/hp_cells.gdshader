shader_type canvas_item;
render_mode unshaded;

uniform float hp_ratio : hint_range(0.0, 1.0) = 1.0;
uniform float delay_ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 delay_color : source_color = vec4(1.0, 0.34, 0.52, 0.9);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Skew horizontal cut slightly to match slanted 18 deg cell geometry
	float skew_x = UV.x - (1.0 - UV.y) * 0.032;
	float fill_mask = step(0.03, skew_x) * smoothstep(hp_ratio + 0.006, hp_ratio - 0.006, skew_x);
	float delay_mask = smoothstep(delay_ratio + 0.006, delay_ratio - 0.006, skew_x) * (1.0 - fill_mask);
	vec3 col = mix(delay_color.rgb, tex.rgb * fill_color.rgb, fill_mask);
	float a = tex.a * max(fill_mask * fill_color.a, delay_mask * delay_color.a);
	COLOR = vec4(col, a);
}
