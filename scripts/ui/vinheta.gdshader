shader_type canvas_item;
uniform float forca = 0.0;
void fragment() {
	float d = length((UV - 0.5) * 2.0);
	COLOR = vec4(0.8, 0.05, 0.03, smoothstep(0.65, 1.45, d) * forca);
}
