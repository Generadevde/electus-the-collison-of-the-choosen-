shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Labareda de pé virada para a câmera. Cada cópia do MultiMesh varia pela própria posição.
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.1);
uniform float forca = 1.0;
varying float semente;

float acaso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1, 0)), f.x), mix(acaso(i + vec2(0, 1)), acaso(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	semente = fract(o.x * 1.37 + o.z * 2.11) * 40.0;
	vec3 lado = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float lx = length(MODEL_MATRIX[0].xyz);
	float ly = length(MODEL_MATRIX[1].xyz) * (0.85 + 0.15 * sin(TIME * 7.0 + semente));
	vec3 w = o + lado * VERTEX.x * lx + vec3(0.0, VERTEX.y * ly, 0.0);
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = w;
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 2.0, 1.0 - UV.y);
	float n = ruido(vec2(p.x * 1.6 + semente, p.y * 2.2 - TIME * 2.6)) * 0.65 + ruido(vec2(p.x * 4.0 - semente, p.y * 5.0 - TIME * 4.4)) * 0.35;
	float larg = pow(max(1.0 - p.y, 0.0), 0.65) * 0.8 * smoothstep(-0.02, 0.18, p.y) + 0.02;
	float d = abs(p.x + (n - 0.5) * 0.9 * p.y) / larg;
	float f = smoothstep(1.0, 0.15, d) * smoothstep(1.0, 0.35, p.y + (n - 0.5) * 0.9);
	f *= smoothstep(0.0, 0.12, p.y);
	vec3 quente = mix(cor * vec3(0.8, 0.22, 0.1), cor * vec3(1.5, 1.0, 0.45), smoothstep(0.12, 0.6, f));
	ALBEDO = mix(quente, vec3(1.9, 1.35, 0.5), smoothstep(0.62, 1.0, f) * (1.0 - p.y * 0.8));
	ALPHA = smoothstep(0.02, 0.4, f) * 0.95 * forca;
}
