shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Cristal facetado: corpo frio e contorno aceso.
uniform vec3 cor : source_color = vec3(0.5, 0.86, 1.0);
uniform float brilho = 1.0;

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));  // face chapada
	NORMAL = dot(n, VIEW) < 0.0 ? -n : n;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(cor * 0.62, vec3(0.93, 0.98, 1.0), UV.y < 0.5 ? 0.45 : 0.12);
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
	EMISSION = cor * (0.16 + f * 0.95) * brilho;
}
