shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Anel de energia que corre pelo chão até a borda. t vai de 0 a 1.
uniform vec3 cor : source_color = vec3(0.25, 0.85, 0.76);
uniform float t = 0.0;
uniform float semente = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float ra = 1.0 - pow(1.0 - t, 2.4);
	float borda = smoothstep(0.05, 0.0, abs(r - ra * 0.97));
	float cauda = smoothstep(ra - 0.5, ra, r) * step(r, ra);
	float raios = 0.55 + 0.45 * sin(a * 18.0 + semente + r * 9.0);
	ALBEDO = mix(cor * 1.5, vec3(1.0), borda * 0.5);
	ALPHA = clamp(borda + cauda * raios * 0.55, 0.0, 1.0) * (1.0 - t * t) * smoothstep(1.0, 0.96, r);
}
