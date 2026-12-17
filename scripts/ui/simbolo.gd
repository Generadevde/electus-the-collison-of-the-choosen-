class_name Simbolo
extends Control
## Símbolo da marca (01_Menu_Principal): lança em losango com dois arcos.


func _init(tam := 110.0) -> void:
	custom_minimum_size = Vector2(tam, tam)


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0
	var claro := Color(0.45, 0.98, 0.88)
	var cheio := Color(0.18, 0.72, 0.66)
	draw_arc(c + Vector2(0, r * 0.25), r * 0.8, PI * 1.08, PI * 1.38, 24, cheio, 4.0, true)
	draw_arc(c + Vector2(0, r * 0.25), r * 0.8, PI * 1.62, PI * 1.92, 24, cheio, 4.0, true)
	var topo := c + Vector2(0, -r)
	var base := c + Vector2(0, r * 0.95)
	var e := c + Vector2(-r * 0.3, r * 0.1)
	var d := c + Vector2(r * 0.3, r * 0.1)
	draw_colored_polygon(PackedVector2Array([topo, base, e]), claro)
	draw_colored_polygon(PackedVector2Array([topo, d, base]), cheio)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.45, r * 0.3), c + Vector2(-r * 0.12, r * 0.62), c + Vector2(-r * 0.12, r * 0.85)]), cheio)
	draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.45, r * 0.3), c + Vector2(r * 0.12, r * 0.62), c + Vector2(r * 0.12, r * 0.85)]), claro)
