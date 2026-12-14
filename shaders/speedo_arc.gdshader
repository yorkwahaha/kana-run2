shader_type canvas_item;
render_mode unshaded;

uniform float speed_ratio : hint_range(0.0, 1.0) = 0.0;
uniform vec4 arc_color : source_color = vec4(0.18, 0.94, 1.0, 1.0);
uniform float glow_boost = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// Dial center in speedo_arc_ring.png: (0.5, 0.74), arc spans 166 deg -> 374 deg (208 deg sweep).
	vec2 d = UV - vec2(0.5, 0.74);
	// Scale y to square pixel aspect (560x340 -> 0.607)
	d.y *= 340.0 / 560.0;
	float ang = degrees(atan(d.y, d.x)); // -180 .. 180, 0 right, -90 top, +90 bottom
	if (ang < 100.0) {
		ang += 360.0;
	}
	// Map 166 .. 374 -> 0.0 .. 1.0
	float frac = (ang - 166.0) / 208.0;
	float mask = (speed_ratio > 0.005) ? smoothstep(speed_ratio + 0.015, speed_ratio - 0.015, frac) : 0.0;
	// Bright white-hot leading tip along the progress front
	float tip = (speed_ratio > 0.015) ? exp(-abs(frac - speed_ratio) * 48.0) : 0.0;
	vec3 col = mix(arc_color.rgb, vec3(1.0, 0.98, 0.94), tip * 0.85) * glow_boost;
	COLOR = vec4(col, tex.a * arc_color.a * mask);
}
