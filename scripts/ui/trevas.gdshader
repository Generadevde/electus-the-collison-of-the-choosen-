shader_type canvas_item;
// Sombra fechando a visão pelas bordas.
uniform float forca = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.5, 1.2);
	float r = length(p) + 0.02 * sin(atan(p.y, p.x) * 7.0 + TIME * 1.3);
	COLOR = vec4(0.03, 0.0, 0.06, smoothstep(0.12, 0.62, r) * 0.96 * forca);
}
