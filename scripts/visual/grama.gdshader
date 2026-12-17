shader_type spatial;
render_mode specular_disabled;
uniform sampler2D mascara : filter_linear_mipmap, repeat_disable;
uniform float tamanho = 300.0;
uniform vec3 grama_a : source_color = vec3(0.30, 0.43, 0.14);
uniform vec3 grama_b : source_color = vec3(0.43, 0.53, 0.20);
uniform vec3 terra : source_color = vec3(0.58, 0.45, 0.30);
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float m = texture(mascara, w.xz / tamanho + 0.5).r;
	if (abs(w.x) > tamanho * 0.5 || abs(w.z) > tamanho * 0.5) m = 0.0;
	float g = n(w.xz * 0.07) * 0.6 + n(w.xz * 0.4) * 0.4;
	float fino = n(w.xz * 3.0);
	vec3 verde = mix(grama_a, grama_b, smoothstep(0.25, 0.75, g)) * (0.9 + 0.2 * fino);
	vec3 chao = terra * (0.82 + 0.22 * n(w.xz * 1.3) + 0.12 * fino);
	float k = smoothstep(0.35, 0.6, m + (fino - 0.5) * 0.35);
	ALBEDO = mix(verde, chao, k);
	ROUGHNESS = 1.0;
}
