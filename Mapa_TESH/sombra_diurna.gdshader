shader_type canvas_item;
render_mode unshaded;

void fragment() {
	float opacidad = texture(TEXTURE, UV).a;
	COLOR = vec4(0.09, 0.13, 0.11, opacidad * 0.28);
}
