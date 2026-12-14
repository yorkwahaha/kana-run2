shader_type canvas_item;
render_mode unshaded;

uniform sampler2D corridor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sky_reveal : source_color, filter_linear, repeat_disable;
uniform vec2 vanishing_px;
uniform float camera_height;
uniform float focal_px;
uniform float travel_m = 0.0;
uniform vec3 sky_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 horizon_glow_col : source_color = vec3(0.12, 0.45, 0.75);

void fragment() {
	// Rock-steady Cyber Tokyo starry skyline plate (no horizon flicker).
	vec4 base = texture(TEXTURE, UV);
	float horizon_glow = exp(-abs(UV.y - 0.445) * 14.0) * 0.14;
	COLOR = vec4(base.rgb * sky_tint + horizon_glow_col * horizon_glow, base.a);
}
