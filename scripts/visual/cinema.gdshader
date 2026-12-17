shader_type canvas_item;
// Acabamento de imagem: raios de sol, tons (sombra fria, luz quente) e vinheta.
uniform sampler2D tela : hint_screen_texture, filter_linear, repeat_disable;
uniform vec2 sol = vec2(0.5);
uniform float raios = 0.0;
const int N = 14;

void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	if (raios > 0.001) {
		vec2 passo = (sol - SCREEN_UV) / float(N) * 0.75;
		float ruido = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec2 p = SCREEN_UV + passo * ruido;
		float soma = 0.0, peso = 1.0, total = 0.0;
		for (int i = 0; i < N; i++) {
			float l = dot(texture(tela, p).rgb, vec3(0.299, 0.587, 0.114));
			soma += smoothstep(0.62, 0.95, l) * peso;
			total += peso;
			peso *= 0.92;
			p += passo;
		}
		float perto = 1.0 - smoothstep(0.0, 1.1, distance(sol, SCREEN_UV));
		c += vec3(1.0, 0.80, 0.52) * (soma / total) * perto * raios * 0.45 * (1.0 - c * 0.6);
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c += mix(vec3(-0.012, 0.0, 0.028), vec3(0.025, 0.010, -0.022), smoothstep(0.15, 0.8, l));
	c = mix(vec3(l), c, 1.10);
	c = clamp(c, 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.28);
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - 0.30 * smoothstep(0.18, 0.75, dot(q, q) * 1.6);
	COLOR = vec4(c, 1.0);
}
