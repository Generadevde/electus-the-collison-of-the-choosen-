class_name GlifoMagia
extends RefCounted
## Desenhos simples dos elementos e das formas, usados nos botões do editor e nos quadros da partida.


static func elemento(t: CanvasItem, qual: String, c: Vector2, r: float, cor: Color) -> void:
	match qual:
		"fogo":
			t.draw_colored_polygon(_pts(c, r, [[0, -1], [.35, -.45], [.62, -.1], [.6, .45], [.3, .85], [-.3, .85], [-.6, .45], [-.55, 0], [-.25, -.25], [-.2, -.6]]), cor)
			t.draw_colored_polygon(_pts(c, r, [[.05, -.15], [.3, .3], [.2, .72], [-.2, .72], [-.28, .35]]), Color(1, .92, .6))
		"gelo":
			for k in 6:
				var d := Vector2.from_angle(TAU * k / 6.0 + PI / 2) * r
				t.draw_line(c, c + d, cor, r * .16, true)
				for s in [-1, 1]:
					t.draw_line(c + d * .58, c + d * .58 + d.rotated(s * .8) * .34, cor, r * .12, true)
		"raio":
			t.draw_colored_polygon(_pts(c, r, [[.2, -1], [-.55, .12], [-.08, .12], [-.25, 1], [.58, -.2], [.08, -.2]]), cor)
		"natureza":
			t.draw_colored_polygon(_pts(c, r, [[0, -.95], [.5, -.45], [.6, .1], [.3, .55], [0, .7], [-.3, .55], [-.6, .1], [-.5, -.45]]), cor)
			t.draw_line(c + Vector2(0, -.55) * r, c + Vector2(0, 1) * r, cor.darkened(.5), r * .12, true)
			for y in [-.1, .25]:
				for s in [-1, 1]:
					t.draw_line(c + Vector2(0, y + .15) * r, c + Vector2(.32 * s, y - .12) * r, cor.darkened(.5), r * .08, true)
		"vento":
			for k in 3:
				var y: float = [-.5, 0.0, .5][k] * r
				var x: float = [.35, .7, .15][k] * r
				t.draw_line(c + Vector2(-.9 * r, y), c + Vector2(x, y), cor, r * .16, true)
				t.draw_arc(c + Vector2(x, y - r * .22), r * .22, PI / 2, -PI * .75, 14, cor, r * .16, true)
		"terra":
			t.draw_colored_polygon(_pts(c, r, [[-.95, .75], [-.5, -.15], [-.2, .1], [.2, -.8], [.6, 0], [.95, .75]]), cor)
			t.draw_colored_polygon(_pts(c, r, [[.2, -.8], [.6, 0], [.95, .75], [.25, .75], [.35, .1]]), cor.darkened(.35))
		"luz":
			t.draw_circle(c, r * .42, cor)
			for k in 8:
				var d := Vector2.from_angle(TAU * k / 8.0) * r
				t.draw_line(c + d * .58, c + d * (1.0 if k % 2 == 0 else .82), cor, r * .14, true)
		"sombra":
			var p := PackedVector2Array()
			for k in 17:
				p.append(c + Vector2.from_angle(lerpf(-PI * .72, PI * .72, k / 16.0) + PI) * r * .92)
			for k in 17:
				p.append(c + Vector2(.42, 0) * r + Vector2.from_angle(lerpf(PI * .62, -PI * .62, k / 16.0) + PI) * r * .72)
			t.draw_colored_polygon(p, cor)


static func forma(t: CanvasItem, op: String, c: Vector2, r: float, cor: Color) -> void:
	var l := r * .15
	match op:
		"projectile":
			for k in 4:
				t.draw_line(c + Vector2(-.95 + k * .16, .95 - k * .16) * r, c + Vector2(.1, -.1) * r, Color(cor, .2 * (k + 1)), r * (.62 - k * .12), true)
			t.draw_circle(c + Vector2(.35, -.35) * r, r * .48, cor)
			t.draw_circle(c + Vector2(.35, -.35) * r, r * .2, Color.WHITE)
		"cone":
			t.draw_colored_polygon(_pts(c, r, [[-.9, .0], [.6, -.85], [.85, -.4], [.92, 0], [.85, .4], [.6, .85]]), Color(cor, .4))
			for a in [-.5, 0, .5]:
				t.draw_line(c + Vector2(-.9, 0) * r, c + Vector2(.8, a * 1.35) * r, cor, l, true)
		"pulse":
			for k in 3:
				t.draw_arc(c, r * (.32 + k * .3), k * 1.1, k * 1.1 + TAU * .74, 28, cor, l, true)
		"zone":
			_elipse(t, c + Vector2(0, .35) * r, r * .95, r * .45, cor, l)
			for x in [-.45, 0, .45]:
				t.draw_line(c + Vector2(x, .35) * r, c + Vector2(x, -.55 + absf(x) * .6) * r, cor, l, true)
		"wall":
			for k in 3:
				t.draw_rect(Rect2(c + Vector2(-.95 + k * .66, -.6 + (k % 2) * .2) * r, Vector2(.56, 1.3) * r), Color(cor, .9 - .2 * (k % 2)))
		"dash":
			for k in 3:
				var x := -.75 + k * .6
				t.draw_polyline(_pts(c, r, [[x, -.65], [x + .5, 0], [x, .65]]), Color(cor, .45 + .27 * k), l * 1.3, true)
		"beam":
			t.draw_line(c + Vector2(-.95, .5) * r, c + Vector2(.95, -.5) * r, Color(cor, .4), r * .55, true)
			t.draw_line(c + Vector2(-.95, .5) * r, c + Vector2(.95, -.5) * r, cor, r * .28, true)
			t.draw_line(c + Vector2(-.95, .5) * r, c + Vector2(.95, -.5) * r, Color.WHITE, r * .09, true)
		"rain":
			for p in [[-.5, -.5], [.15, -.85], [.65, -.35], [-.1, .0]]:
				t.draw_line(c + Vector2(p[0] + .3, p[1] - .4) * r, c + Vector2(p[0], p[1] + .4) * r, Color(cor, .55), l, true)
				t.draw_circle(c + Vector2(p[0], p[1] + .45) * r, r * .17, cor)
			_elipse(t, c + Vector2(0, .75) * r, r * .85, r * .2, Color(cor, .7), l * .7)
		"trap":
			_elipse(t, c + Vector2(0, .3) * r, r * .95, r * .5, cor, l)
			for k in 5:
				var x := -.6 + k * .3
				t.draw_colored_polygon(_pts(c, r, [[x - .12, .35], [x, -.45 - .15 * (k % 2)], [x + .12, .35]]), cor)
		"summon":
			t.draw_circle(c + Vector2(0, .3) * r, r * .46, cor)
			for p in [[-.72, -.1], [-.28, -.55], [.28, -.55], [.72, -.1]]:
				t.draw_circle(c + Vector2(p[0], p[1]) * r, r * .21, cor)
		"turret":
			for x in [-.6, 0, .6]:
				t.draw_line(c + Vector2(0, .05) * r, c + Vector2(x, .95) * r, cor, l, true)
			t.draw_line(c + Vector2(-.25, .05) * r, c + Vector2(.95, -.55) * r, cor, r * .3, true)
			t.draw_circle(c + Vector2(-.1, 0) * r, r * .36, cor)
		"totem":
			t.draw_colored_polygon(_pts(c, r, [[-.38, .95], [-.2, -.4], [.2, -.4], [.38, .95]]), cor)
			t.draw_colored_polygon(_pts(c, r, [[0, -1], [.24, -.72], [0, -.48], [-.24, -.72]]), cor)
			for s in [-1, 1]:
				t.draw_arc(c + Vector2(0, -.6) * r, r * .62, -.6 if s > 0 else PI - .6, .6 if s > 0 else PI + .6, 10, cor, l, true)
		"passive":
			t.draw_circle(c + Vector2(0, -.38) * r, r * .22, cor)
			t.draw_colored_polygon(_pts(c, r, [[-.34, .55], [-.26, 0], [.26, 0], [.34, .55]]), cor)
			t.draw_arc(c, r * .92, 0, TAU, 36, cor, l, true)
		"shield":
			var p := _pts(c, r, [[0, -1], [.82, -.65], [.74, .25], [0, 1], [-.74, .25], [-.82, -.65]])
			t.draw_colored_polygon(p, Color(cor, .35))
			p.append(p[0])
			t.draw_polyline(p, cor, l, true)


static func _pts(c: Vector2, r: float, l: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in l:
		p.append(c + Vector2(v[0], v[1]) * r)
	return p


static func _elipse(t: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color, l: float) -> void:
	var p := PackedVector2Array()
	for k in 33:
		p.append(c + Vector2(cos(TAU * k / 32.0) * rx, sin(TAU * k / 32.0) * ry))
	t.draw_polyline(p, cor, l, true)


## Botão quadrado com desenho e nome. `desenho`: recebe (tela, centro, raio).
class Botao extends Button:
	var desenho: Callable
	var ativo := false
	var cor := Color.WHITE

	static func novo(nome: String, dica: String, c: Color, sim: bool, d: Callable, acao: Callable, tam := Vector2(94, 77)) -> Botao:
		var b := Botao.new()
		b.desenho = d
		b.ativo = sim
		b.cor = c
		b.tooltip_text = dica
		b.custom_minimum_size = tam
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("nome", nome)
		b.pressed.connect(acao)
		for e in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(e, Estilo.caixa(Color(c.r * .22, c.g * .22, c.b * .22, .95) if sim else Color(.08, .10, .12, .85 if e == "normal" else .98), c if sim else Color(.25, .3, .33) if e == "normal" else Color(.5, .58, .6), 2 if sim else 1, 8, 4))
		return b

	func _draw() -> void:
		desenho.call(self, Vector2(size.x / 2.0, size.y * .40), minf(size.x, size.y) * .25)
		draw_string(get_theme_default_font(), Vector2(2, size.y - 9), get_meta("nome"), HORIZONTAL_ALIGNMENT_CENTER, size.x - 4, 14, Color.WHITE if ativo else Color(.78, .83, .84))
