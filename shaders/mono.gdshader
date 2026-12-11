shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform float contrast : hint_range(0.5, 3.0) = 1.0;

void fragment() {
	vec4 col = texture(screen_texture, SCREEN_UV);
	float gray = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	gray = clamp((gray - 0.5) * contrast + 0.5, 0.0, 1.0);
	COLOR = vec4(mix(col.rgb, vec3(gray), intensity), col.a);
}
