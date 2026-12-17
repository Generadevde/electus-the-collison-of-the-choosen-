shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Capim que balança com o vento; base escura, ponta clara.
global uniform float vento;
global uniform float nevado;
// cores em luz linear
uniform vec3 base = vec3(0.07, 0.15, 0.02);
uniform vec3 ponta_a = vec3(0.24, 0.36, 0.07);
uniform vec3 ponta_b = vec3(0.36, 0.42, 0.10);
varying float alt;
varying float tom;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	alt = clamp(VERTEX.y / 0.6, 0.0, 1.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	tom = fract(sin(dot(floor(o.xz), vec2(12.9, 78.2))) * 4375.5);
	float v = sin(TIME * 1.7 + w.x * 0.35 + w.z * 0.25) * 0.08 + sin(TIME * 3.9 + w.x * 1.3) * 0.03;
	VERTEX.x += (v * (1.0 + vento * 1.8) + vento * 0.12) * alt * alt * 1.6;
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	ALBEDO = mix(base, mix(ponta_a, ponta_b, tom), alt);
	ALBEDO = mix(ALBEDO, vec3(0.85, 0.89, 0.95), nevado * alt * 0.75);
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
