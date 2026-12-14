shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 atlas_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float fog_start = 54.0;
uniform float fog_end = 98.0;
uniform vec3 fog_color : source_color = vec3(0.055, 0.082, 0.22);
uniform vec3 tint_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float brightness = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = atlas_rect.xy + UV * atlas_rect.zw;
	vec4 c = texture(tex, uv);
	float cam_dist = length(CAMERA_POSITION_WORLD - world_pos);
	float fog = smoothstep(fog_start, fog_end, cam_dist);
	ALBEDO = mix(c.rgb * brightness * tint_color, fog_color, fog * 0.82);
	ALPHA = c.a * (1.0 - smoothstep(fog_end - 8.0, fog_end + 3.0, cam_dist));
}
