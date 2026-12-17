shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Chão de uma área mágica. tipo: 0 fogo, 1 gelo, 2 raio, 3 natureza, 4 vento, 5 terra, 6 luz, 7 sombra. A borda acesa mostra o raio real.
uniform vec3 cor : source_color = vec3(1.0, 0.4, 0.1);
uniform int tipo = 0;
uniform float forca = 1.0;
uniform float raio = 3.0;
uniform float semente = 0.0;
uniform float contorno = 1.0;
varying vec2 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

vec2 acaso2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso2(i).x, acaso2(i + vec2(1, 0)).x, f.x), mix(acaso2(i + vec2(0, 1)).x, acaso2(i + vec2(1, 1)).x, f.x), f.y);
}
// Distância até a emenda entre duas células.
float racha(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float a = 8.0; float b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + acaso2(i + g) - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 q = mundo * 1.1 + semente;
	float borda = smoothstep(0.05, 0.0, abs(r - 0.955)) * contorno;
	float dentro = smoothstep(1.0, 0.78 + 0.16 * ruido(q * 2.0), r);
	vec3 c = cor; float a = 0.0;
	if (tipo == 0) {
		float k = smoothstep(0.16, 0.0, racha(q * 1.3));
		float vivo = 0.55 + 0.45 * sin(TIME * 2.5 + ruido(q) * 9.0);
		c = mix(vec3(0.05, 0.025, 0.02), cor * (1.0 + vivo * 1.3), k);
		a = dentro * mix(0.72, 1.0, k);
	} else if (tipo == 1) {
		float k = smoothstep(0.07, 0.0, racha(q * 0.9)) * 0.7 + smoothstep(0.05, 0.0, racha(q * 2.3 + 4.0)) * 0.3;
		c = mix(vec3(0.62, 0.84, 0.96), vec3(1.0), k) + pow(ruido(q * 9.0 + TIME * 0.15), 12.0) * 1.6;
		a = dentro * (0.62 + 0.3 * k);
	} else if (tipo == 2) {
		float salto = floor(TIME * 14.0);
		float x = abs(ruido(q * 1.5 + salto * 3.1) - 0.5);
		float y = abs(ruido(q * 2.6 - salto * 1.7) - 0.5);
		float k = smoothstep(0.035, 0.0, x) + smoothstep(0.03, 0.0, y) * 0.6;
		c = mix(cor * 0.22, mix(cor * 1.8, vec3(1.6), 0.45), clamp(k, 0.0, 1.0));
		a = dentro * clamp(0.38 + k, 0.0, 1.0);
	} else if (tipo == 4) {
		float ang = atan(p.y, p.x);
		float g = ruido(vec2((ang / TAU + 0.5) * 12.0 + r * 5.0 + TIME * 3.0, r * 7.0 + TIME * 0.8));
		float k = smoothstep(0.55, 0.85, g);
		c = mix(cor * vec3(0.38, 0.62, 0.6), vec3(0.98), k);
		a = dentro * (0.16 + 0.62 * k) * smoothstep(0.02, 0.2, r);
	} else if (tipo == 5) {
		float x = racha(q * 0.8);
		float k = smoothstep(0.1, 0.0, x);
		c = mix(mix(vec3(0.16, 0.09, 0.05), vec3(0.34, 0.2, 0.11), ruido(q * 3.0) * 0.7 + x * 0.4), vec3(0.07, 0.045, 0.03), k);
		a = dentro * 0.94;
	} else if (tipo == 6) {
		float ang = atan(p.y, p.x) + TIME * 0.15;
		float raios = smoothstep(0.75, 1.0, abs(cos(ang * 6.0))) * smoothstep(0.95, 0.2, r);
		float aneis = smoothstep(0.03, 0.0, abs(r - 0.62)) + smoothstep(0.025, 0.0, abs(r - 0.34));
		float runa = step(0.5, fract(ang * 12.0 / TAU * 2.0)) * smoothstep(0.05, 0.02, abs(r - 0.78)) * step(0.45, ruido(vec2(floor(ang * 24.0 / TAU) * 3.1, r * 40.0)));
		c = mix(cor, vec3(1.5, 1.4, 1.0), clamp(aneis + runa, 0.0, 1.0)) * 1.25;
		a = dentro * clamp(0.24 + raios * 0.45 + aneis + runa, 0.0, 1.0);
	} else if (tipo == 7) {
		float ang = atan(p.y, p.x);
		float g = ruido(vec2((ang / TAU + 0.5) * 8.0 - r * 4.0 - TIME * 0.5, r * 5.0 + TIME * 0.4)) * 0.6 + ruido(q * 3.0 + TIME * 0.3) * 0.4;
		float veia = smoothstep(0.06, 0.0, abs(g - 0.5));
		c = mix(vec3(0.02, 0.008, 0.035), cor * 1.2, veia * 0.85);
		a = dentro * 0.92;
	} else {
		float ang = atan(p.y, p.x);
		float cipo = smoothstep(0.17, 0.0, abs(sin(ang * 3.0 + r * 7.0 - TIME * 0.25))) * smoothstep(0.1, 0.3, r);
		float tufo = ruido(q * 5.0);
		c = mix(vec3(0.10, 0.26, 0.07), vec3(0.28, 0.55, 0.16), tufo) + cor * cipo * 0.9;
		a = dentro * (0.66 + 0.3 * cipo);
	}
	c = mix(c, mix(cor, vec3(1.0), 0.35) * 1.5, borda);
	ALBEDO = c;
	ALPHA = clamp(max(a, borda * 0.95), 0.0, 1.0) * forca;
}
