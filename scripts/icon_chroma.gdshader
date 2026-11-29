shader_type canvas_item;

void fragment() {
	float key = COLOR.g - max(COLOR.r, COLOR.b);
	float opacity = 1.0 - smoothstep(0.11, 0.29, key);
	COLOR.a *= opacity;
}
