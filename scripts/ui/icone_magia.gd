class_name IconeMagia
extends Control
## Quadro de uma magia: desenho da operação, tecla e recarga girando por cima.

var tecla := "Q"
var _m := {}
var _resta := 0.0
var _pode := true
var _ativa := false


func _init() -> void:
	custom_minimum_size = Vector2(76, 76)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func mostrar(e: EstadoCombate, i: int) -> void:
	visible = i < e.magias.size()
	if not visible:
		return
	_m = e.magias[i]
	_resta = e.recargas[i]
	_pode = e.energia >= _m.cost
	_ativa = e.conjurando == i
	queue_redraw()


func _draw() -> void:
	if _m.is_empty():
		return
	draw_style_box(Estilo.quadro(_ativa), Rect2(Vector2.ZERO, size))
	var c := size / 2.0
	var cor := Color(_m.color) if _pode and _resta <= 0.0 else Color(0.45, 0.48, 0.5)
	match _m.operation:
		"projectile":
			for k in 5:
				draw_line(c + Vector2(-20 + k * 3, 20 - k * 3), c + Vector2(2, -2), Color(cor, 0.18 * (k + 1)), 9.0 - k * 1.4, true)
			draw_circle(c + Vector2(8, -8), 11, cor)
			draw_circle(c + Vector2(8, -8), 5.5, Color.WHITE)
		"shield":
			var p := PackedVector2Array([c + Vector2(0, -23), c + Vector2(19, -15), c + Vector2(17, 6), c + Vector2(0, 24), c + Vector2(-17, 6), c + Vector2(-19, -15)])
			draw_colored_polygon(p, Color(cor, 0.35))
			p.append(p[0])
			draw_polyline(p, cor, 3.5, true)
		"pulse":
			for k in 3:
				draw_arc(c, 8 + k * 7, k * 1.1, k * 1.1 + TAU * 0.72, 32, cor, 3.5, true)
	if _resta > 0.0:
		var f: float = _resta / _m.cooldown_s
		var pts := PackedVector2Array([c])
		for k in 33:
			pts.append(c + Vector2.from_angle(-PI / 2 - TAU * f * k / 32.0) * 33)
		if f > 0.01:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.5))
		draw_string(get_theme_default_font(), Vector2(0, c.y + 9), str(ceili(_resta)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26)
	draw_string(get_theme_default_font(), Vector2(7, 19), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85, 0.9, 0.9))
