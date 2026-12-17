shader_type spatial;
// Troca a cor do tecido e do metal nos personagens realistas, mantendo relevo, brilho e sujeira da textura.
// Pele, couro, bronze e cabelo (tons quentes) ficam iguais.
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D luz : source_color, hint_default_black, filter_linear_mipmap;
uniform float forca_luz = 0.0;
uniform bool usa_cloth = false;
uniform vec3 cloth : source_color = vec3(1.0);
uniform bool usa_metal = false;
uniform vec3 metal : source_color = vec3(1.0);

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	vec3 m = texture(orm, UV).rgb;
	vec3 s = pow(c, vec3(1.0 / 2.2));
	float mx = max(s.r, max(s.g, s.b));
	float d = mx - min(s.r, min(s.g, s.b));
	float sat = d / max(mx, 0.0001);
	float h = 0.0;
	if (d > 0.0001) {
		if (mx == s.r) { h = mod((s.g - s.b) / d, 6.0); }
		else if (mx == s.g) { h = (s.b - s.r) / d + 2.0; }
		else { h = (s.r - s.g) / d + 4.0; }
	}
	h *= 60.0;
	float frio = smoothstep(120.0, 140.0, h) * (1.0 - smoothstep(210.0, 230.0, h));
	float tecido = frio * smoothstep(0.22, 0.34, sat);
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	if (usa_cloth) {
		c = mix(c, cloth * clamp(lum * 7.0, 0.02, 1.4), tecido);
	}
	if (usa_metal) {
		c = mix(c, metal * clamp(lum * 4.0, 0.0, 1.3), smoothstep(0.45, 0.75, m.b) * 0.85);
	}
	// O ambiente do jogo é uma cor só, sem reflexos: metal puro ficaria quase preto.
	ALBEDO = min(c * 1.35, vec3(1.0));
	EMISSION = texture(luz, UV).rgb * forca_luz;
	NORMAL_MAP = texture(relevo, UV).rgb;
	ROUGHNESS = m.g;
	METALLIC = m.b * 0.55;
}
