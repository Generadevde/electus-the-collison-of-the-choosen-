shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Partícula que se desfaz em fiapos. modo 0: fogo que esfria até virar fumaça; 1: névoa ou poeira na cor; 2: energia acesa na cor.
uniform int modo = 0;
varying float vida;
varying float semente;
varying vec4 tinta;

float acaso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1, 0)), f.x), mix(acaso(i + vec2(0, 1)), acaso(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	vida = INSTANCE_CUSTOM.y;
	semente = fract(float(INSTANCE_ID) * 0.6180339) * 40.0;
	tinta = COLOR;
	float a = semente + vida * 1.4 * (fract(semente) > 0.5 ? 1.0 : -1.0);
	vec2 v = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	vec3 w = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * v.x + INV_VIEW_MATRIX[1].xyz * v.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = w;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = ruido(p * 2.2 + semente) * 0.6 + ruido(p * 5.0 - semente) * 0.4;
	float come = mix(0.05, 0.85, vida * vida);
	float f = smoothstep(1.0, 0.25, r + (n - 0.5) * 0.9) ;
	f *= smoothstep(come, come + 0.28, n + (1.0 - r) * 0.45);
	if (modo == 0) {
		float calor = clamp(0.92 - vida * 1.25 + (f - 0.6) * 0.55 + (n - 0.5) * 0.35, 0.0, 1.0);
		vec3 c = mix(vec3(0.09, 0.07, 0.065), vec3(0.75, 0.13, 0.02), smoothstep(0.05, 0.3, calor));
		c = mix(c, vec3(1.5, 0.45, 0.05), smoothstep(0.25, 0.6, calor));
		c = mix(c, vec3(1.9, 1.15, 0.38), smoothstep(0.7, 1.0, calor));
		ALBEDO = c;
		ALPHA = f * mix(0.45, 0.95, smoothstep(0.1, 0.35, calor)) * tinta.a;
	} else if (modo == 1) {
		ALBEDO = tinta.rgb * (0.82 + 0.3 * n);
		ALPHA = f * tinta.a;
	} else {
		ALBEDO = mix(tinta.rgb * 1.25, vec3(1.5), f * f * 0.55 * (1.0 - vida));
		ALPHA = f * tinta.a;
	}
}
