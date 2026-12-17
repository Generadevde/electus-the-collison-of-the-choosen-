shader_type spatial;
// Acabamento das peças forjadas: textura projetada nos três eixos da peça, desgaste nas quinas e relevo fino.
// tipo: 0 metal pintado, 1 aço, 2 metal fosfatado, 3 madeira, 4 couro
uniform vec3 cor : source_color = vec3(0.5);
uniform int tipo = 0;
uniform bool de_pe = true; // arma branca: comprida em Y; de fogo: em Z
uniform sampler2D grao : repeat_enable, filter_linear_mipmap;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 n;

void vertex() {
	p = VERTEX;
	n = NORMAL;
}

float tri(sampler2D t, vec3 q, vec3 w) {
	return texture(t, q.zy).r * w.x + texture(t, q.xz).r * w.y + texture(t, q.xy).r * w.z;
}

void fragment() {
	vec3 w = pow(abs(normalize(n)), vec3(5.0));
	w /= w.x + w.y + w.z;
	float esc = tipo == 3 ? 3.0 : (tipo == 4 ? 7.0 : 4.0);
	// O veio corre ao longo da peça: Y nas armas brancas, Z nas de fogo.
	vec3 q = p * esc;
	if (tipo == 3 && de_pe) {
		q = q.xzy;
		w = w.xzy;
	}
	float g = tri(grao, q, w);
	float s = tri(manchas, (tipo == 3 && de_pe ? p.xzy : p) * 5.0, w);
	float quina = COLOR.r;
	vec3 aco = vec3(0.56, 0.57, 0.6) * (0.8 + 0.35 * g) * (0.85 + 0.3 * s);
	float gasto;
	float alt = g;
	float forca = 0.0006;
	if (tipo == 0) {
		gasto = clamp(quina * smoothstep(0.46, 0.68, s) * 0.85 + smoothstep(0.86, 0.98, g) * 0.55 + smoothstep(0.78, 0.9, s) * 0.35, 0.0, 1.0);
		ALBEDO = mix(cor * (0.72 + 0.4 * s), aco, gasto);
		METALLIC = mix(0.25, 0.95, gasto);
		ROUGHNESS = mix(0.46 + 0.2 * (1.0 - s), 0.3, gasto);
		forca = 0.00025;
	} else if (tipo == 1) {
		ALBEDO = mix(aco * 0.82, vec3(0.78, 0.79, 0.82), quina * 0.8);
		METALLIC = 0.92;
		ROUGHNESS = clamp(0.24 + 0.3 * (1.0 - s) + 0.12 * g - quina * 0.1, 0.12, 0.7);
		forca = 0.0003;
	} else if (tipo == 2) {
		gasto = quina * smoothstep(0.35, 0.65, s) * 0.8;
		ALBEDO = mix(cor * (0.7 + 0.6 * s), aco * 0.75, gasto);
		METALLIC = mix(0.6, 0.95, gasto);
		ROUGHNESS = mix(0.5 + 0.15 * (1.0 - s), 0.32, gasto);
		forca = 0.0002;
	} else if (tipo == 3) {
		ALBEDO = cor * mix(0.72, 1.2, g) * (0.8 + 0.35 * s) * mix(1.0, 0.8, quina);
		METALLIC = 0.0;
		ROUGHNESS = 0.5 + 0.2 * (1.0 - g);
		forca = 0.0003;
	} else {
		ALBEDO = cor * (0.55 + 0.6 * g) * (0.75 + 0.45 * s) * (1.0 + quina * 0.5);
		METALLIC = 0.0;
		ROUGHNESS = 0.78 - 0.2 * quina;
		forca = 0.0009;
	}
	SPECULAR = 0.5;
	// Relevo a partir da própria textura; some de longe, onde viraria chiado.
	float longe = 1.0 - smoothstep(4.0, 9.0, -VERTEX.z);
	if (longe > 0.0) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		vec3 grad = sign(det) * (dFdx(alt) * r1 + dFdy(alt) * r2) * forca * 2.0;
		NORMAL = normalize(abs(det) * NORMAL - grad * longe);
	}
}
