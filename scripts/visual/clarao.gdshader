shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Clarão de impacto: miolo quente, pontas irregulares e anel que se abre. t vai de 0 a 1.
uniform vec3 cor : source_color = vec3(1.0, 0.5, 0.15);
uniform float t = 0.0;
uniform float semente = 0.0;
uniform float pontas = 7.0;
uniform float forca_anel = 1.0;

float acaso(float x) { return fract(sin(x * 91.17 + semente) * 4375.5); }

void vertex() {
	mat4 m = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float e = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * m * mat4(vec4(e,0,0,0), vec4(0,e,0,0), vec4(0,0,e,0), vec4(0,0,0,1));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = (atan(p.y, p.x) / TAU + 0.5) * pontas + semente;
	float i = floor(a);
	float raio = mix(0.35, 0.95, acaso(mod(i, pontas))) * (1.0 - t * 0.35);
	float ponta = max(0.0, 1.0 - abs(fract(a) - 0.5) * 2.0 * (0.35 + r * 5.0 / max(raio, 0.1)));
	float estrela = ponta * smoothstep(raio, 0.0, r) * pow(1.0 - t, 2.5) * 3.0;
	float miolo = exp(-r * r * mix(14.0, 40.0, t)) * pow(1.0 - t, 2.0) * 2.5;
	float ra = mix(0.15, 0.92, 1.0 - pow(1.0 - t, 3.0));
	float anel = smoothstep(0.10 * (1.0 - t) + 0.012, 0.0, abs(r - ra)) * (1.0 - t) * 1.1 * forca_anel;
	float f = estrela + miolo + anel;
	ALBEDO = mix(cor * 1.6, vec3(1.0, 0.97, 0.9) * 2.0, clamp(miolo + estrela * 0.35, 0.0, 1.0));
	ALPHA = clamp(f, 0.0, 1.0) * smoothstep(1.0, 0.85, r);
}
