shader_type canvas_item;
void fragment() { COLOR = vec4(0.03, 0.045, 0.055, 0.93 * (1.0 - smoothstep(0.62, 1.0, UV.x))); }
