shader_type spatial;
// Troca a cor do tecido e do metal numa textura de paleta. Pele, couro e madeira (laranja a amarelo) ficam iguais.
uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform float rugosidade = 0.9;
uniform bool usa_cloth = false;
uniform vec3 cloth : source_color = vec3(1.0);
uniform bool usa_metal = false;
uniform vec3 metal : source_color = vec3(1.0);

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float d = mx - mn;
	float sat = d / max(mx, 0.0001);
	float h = 0.0;
	if (d > 0.0001) {
		if (mx == c.r) { h = mod((c.g - c.b) / d, 6.0); }
		else if (mx == c.g) { h = (c.b - c.r) / d + 2.0; }
		else { h = (c.r - c.g) / d + 4.0; }
	}
	h *= 60.0;
	float quente = smoothstep(4.0, 9.0, h) * (1.0 - smoothstep(62.0, 72.0, h));
	float tecido = smoothstep(0.35, 0.5, sat) * (1.0 - quente);
	float cinza = (1.0 - smoothstep(0.3, 0.45, sat)) * smoothstep(0.02, 0.08, mx);
	if (usa_cloth) {
		c = mix(c, cloth * clamp(mx * 1.9, 0.15, 1.3), tecido);
	}
	if (usa_metal) {
		c = mix(c, metal * clamp(mx * 1.5, 0.0, 1.2), cinza * 0.8);
	}
	ALBEDO = c;
	ROUGHNESS = rugosidade;
}
