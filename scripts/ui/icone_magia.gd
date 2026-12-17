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


## Só o desenho, fora da partida.
func fixar(m: Dictionary) -> void:
	_m = m
	queue_redraw()


func mostrar(e: EstadoCombate, i: int) -> void:
	visible = i < e.magias.size()
	if not visible:
		return
	_m = e.magias[i]
	_resta = e.recargas[i]
	_pode = e.energia >= _m.cost
	_ativa = e.conjurando == i or e.ligadas[i]
	if e.ligadas[i]:
		_pode = true
	queue_redraw()


func _draw() -> void:
	if _m.is_empty():
		return
	draw_style_box(Estilo.quadro(_ativa), Rect2(Vector2.ZERO, size))
	var c := size / 2.0
	var cor := Color(_m.color) if _pode and _resta <= 0.0 else Color(0.45, 0.48, 0.5)
	GlifoMagia.forma(self, _m.operation, c + Vector2(0, 3), 23, cor)
	if _m.has("recipe"):
		draw_circle(Vector2(size.x - 17, 17), 13, Color(0.05, 0.07, 0.08, 0.9))
		GlifoMagia.elemento(self, _m.recipe.element.trim_prefix("element."), Vector2(size.x - 17, 17), 9, cor)
	if _resta > 0.0:
		var f: float = clampf(_resta / _m.cooldown_s, 0.0, 0.995)
		var pts := PackedVector2Array([c])
		for k in 33:
			pts.append(c + Vector2.from_angle(-PI / 2 - TAU * f * k / 32.0) * 33)
		if f > 0.01:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.5))
		draw_string(get_theme_default_font(), Vector2(0, c.y + 9), str(ceili(_resta)), HORIZONTAL_ALIGNMENT_CENTER, size.x, 26)
	if not Magia.toque(_m, "automatica").is_empty() or _m.operation == "passive":
		draw_string(get_theme_default_font(), Vector2(0, size.y - 5), "auto" if _m.operation != "passive" else "ligada" if _ativa else "desligada", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0.75, 0.95, 0.85))
	draw_string(get_theme_default_font(), Vector2(7, 19), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85, 0.9, 0.9))
