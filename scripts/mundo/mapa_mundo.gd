class_name MapaMundo
extends Control
## O mapa hexagonal: biomas, lugares, névoa, rivais e o jogador.

signal clicada(celula: Dictionary)

const L := 66.0
var escolhida := {}
var escala := 1.0
var desloc := Vector2.ZERO
var _arrastou := 0.0
var _enfeites := {}      ## célula -> [[tipo, posição, tamanho]]
var _onda := 0.0


func _ready() -> void:
	size = Vector2(1090, 800)
	clip_contents = true
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for c in Jornada.celulas():
		var l := []
		for k in 9:
			var a := r.randf() * TAU
			l.append([r.randf(), centro(c.pos) + Vector2(cos(a), sin(a) * 0.9) * L * r.randf_range(0.5, 0.76), r.randf_range(0.85, 1.2)])
		l.sort_custom(func(a, b): return a[1].y < b[1].y)
		_enfeites[Jornada.chave(c.pos)] = l


## Mostra o mundo inteiro se couber com letras legíveis; senão, o pedaço em volta do jogador.
func enquadrar() -> void:
	var caixa := Rect2(centro(Jornada.d.pos), Vector2.ZERO)
	for c in Jornada.celulas():
		caixa = caixa.expand(centro(c.pos))
	caixa = caixa.grow(L * 1.1)
	escala = clampf(minf(size.x / caixa.size.x, size.y / caixa.size.y), 0.8, 1.35)
	var meio := caixa.get_center() if caixa.size.x * escala <= size.x + 1.0 and caixa.size.y * escala <= size.y + 1.0 else centro(Jornada.d.pos)
	desloc = size / 2.0 - meio * escala


func _zoom(f: float, em: Vector2) -> void:
	var nova := clampf(escala * f, 0.35, 1.8)
	desloc = em - (em - desloc) * (nova / escala)
	escala = nova
	queue_redraw()


static func centro(p: Array) -> Vector2:
	return Vector2(60 + int(p[0]) * L * 1.74 + posmod(int(p[1]), 2) * L * 0.87, 78 + int(p[1]) * L * 1.5)


static func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 6:
		p.append(c + Vector2.from_angle(PI / 6 + i * PI / 3) * r)
	return p


func _process(delta: float) -> void:
	_onda += delta
	if int(_onda * 12.0) != int((_onda - delta) * 12.0):
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		desloc += ev.relative
		_arrastou += ev.relative.length()
		queue_redraw()
	if not ev is InputEventMouseButton:
		return
	if ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
		_zoom(1.12, ev.position)
	elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_zoom(1.0 / 1.12, ev.position)
	elif ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_arrastou = 0.0
	elif ev.button_index == MOUSE_BUTTON_LEFT and _arrastou < 8.0:
		for c in Jornada.celulas():
			if centro(c.pos).distance_to((ev.position - desloc) / escala) < L * 0.87:
				clicada.emit(c)
				return


func _draw() -> void:
	if Jornada.d.is_empty():
		return
	draw_set_transform(desloc, 0.0, Vector2.ONE * escala)
	var tam: Array = Jornada.regras().size
	for r in range(-2, int(tam[1]) + 2):
		for c in range(-3, int(tam[0]) + 3):
			var m := centro([c, r])
			if not Rect2(Vector2.ZERO, size).grow(L * 2).has_point(m * escala + desloc):
				continue
			draw_colored_polygon(_hex(m, L - 1.5), Color("#2e5c7c"))
			for k in 2:
				var o := m + Vector2(-18 + k * 24 + sin(_onda + r + k) * 3.0, -12 + k * 26)
				draw_polyline([o + Vector2(-9, 0), o + Vector2(-4, -3), o, o + Vector2(5, -3), o + Vector2(10, 0)], Color(0.45, 0.65, 0.78, 0.6), 2, true)
	var cels: Array = Jornada.celulas()
	for c in cels:
		var cor := Color(Jornada.bioma(c).color)
		draw_colored_polygon(_hex(centro(c.pos) + Vector2(0, 9), L), cor.darkened(0.55))
	for c in cels:
		var m := centro(c.pos)
		if not Jornada.vista(c.pos):
			_nevoa(m)
			continue
		var cor := Color(Jornada.bioma(c).color)
		draw_colored_polygon(_hex(m, L - 1), cor)
		var p := _hex(m, L - 1)
		p.append(p[0])
		draw_polyline(p, cor.darkened(0.3), 2, true)
		for e in _enfeites[Jornada.chave(c.pos)]:
			_enfeite(c.biome, e[0], e[1], e[2])
	for c in Jornada.vizinhas(Jornada.d.pos):
		var a := centro(Jornada.d.pos)
		var b := centro(c.pos)
		var livre: bool = Jornada.nivel_fama() >= int(c.fame)
		for k in range(2, 7, 2):
			draw_line(a.lerp(b, k / 8.0), a.lerp(b, (k + 1) / 8.0), Color(1, 0.95, 0.78) if livre else Color(1, 0.45, 0.4, 0.8), 5, true)
	for c in cels:
		if Jornada.vista(c.pos):
			_lugares(c)
	for r in Jornada.rivais():
		var p: Array = Jornada.onde(r)
		if Jornada.vista(p):
			var quem: Array = Jornada.rivais_em(p)
			_pessoa(centro(p) + Vector2(34 - 26 * quem.find(r), 24), Color(Magia.achar(Magia._vigentes(), "elements", r.recipes[0].element).color), r.name)
	if not escolhida.is_empty():
		var p := _hex(centro(escolhida.pos), L + 1)
		p.append(p[0])
		draw_polyline(p, Color(1, 0.88, 0.43), 5, true)
	var eu := centro(Jornada.d.pos) + Vector2(0, -20 + sin(_onda * 3.0) * 2.5)
	draw_colored_polygon([eu + Vector2(-12, -30), eu + Vector2(12, -30), eu + Vector2(0, -12)], Estilo.DESTAQUE)
	draw_circle(eu, 13, Color(0.04, 0.16, 0.14))
	draw_circle(eu, 10, Estilo.DESTAQUE)


func _nevoa(m: Vector2) -> void:
	draw_colored_polygon(_hex(m, L - 1), Color("#8d99a3"))
	for i in 9:
		var a := i * 2.4 + _onda * 0.12
		draw_circle(m + Vector2(cos(a), sin(a)) * L * 0.52 * sqrt(i / 9.0), 27, Color(0.66 + 0.02 * (i % 4), 0.71 + 0.02 * (i % 3), 0.75, 0.5))
	_texto(m + Vector2(0, 9), "?", 28, Color(0.35, 0.41, 0.46), 0)


func _texto(p: Vector2, t: String, tam: int, cor := Color.WHITE, contorno := 6) -> void:
	var f := get_theme_default_font()
	var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if contorno > 0:
		draw_string_outline(f, p - Vector2(l / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, contorno, Color(0.04, 0.07, 0.08))
	draw_string(f, p - Vector2(l / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _arvore(p: Vector2, s: float, cor: Color) -> void:
	draw_line(p, p + Vector2(0, s * 0.5), Color("#543c28"), s * 0.16)
	draw_colored_polygon([p + Vector2(-s * 0.45, s * 0.1), p + Vector2(0, -s), p + Vector2(s * 0.45, s * 0.1)], cor)
	draw_colored_polygon([p + Vector2(0, -s), p + Vector2(s * 0.45, s * 0.1), p + Vector2(s * 0.05, s * 0.1)], cor.darkened(0.2))


func _monte(p: Vector2, s: float, cor: Color, topo := Color.TRANSPARENT) -> void:
	draw_colored_polygon([p + Vector2(-s, s * 0.6), p + Vector2(0, -s), p + Vector2(s, s * 0.6)], cor)
	draw_colored_polygon([p + Vector2(0, -s), p + Vector2(s, s * 0.6), p + Vector2(s * 0.1, s * 0.6)], cor.darkened(0.28))
	if topo.a > 0.0:
		draw_colored_polygon([p + Vector2(-s * 0.32, -s * 0.48), p + Vector2(0, -s), p + Vector2(s * 0.32, -s * 0.48)], topo)


func _enfeite(b: String, x: float, p: Vector2, s: float) -> void:
	match b:
		"campo":
			if x < 0.75: _arvore(p, 15 * s, Color("#3a6832"))
			else: draw_circle(p, 2.5, Color("#f0dc6e"))
		"neve":
			if x < 0.5: _arvore(p, 14 * s, Color("#789ca0"))
			else: _monte(p, 14 * s, Color("#96aabc"), Color("#f5f8fc"))
		"deserto":
			if x < 0.7: draw_polyline([p + Vector2(-14, 0), p + Vector2(-5, -5), p + Vector2(5, -2), p + Vector2(14, -6)], Color("#ba924e"), 3, true)
			else: draw_polyline([p + Vector2(0, 8), p + Vector2(0, -9)], Color("#548246"), 5); draw_polyline([p, p + Vector2(7, -1), p + Vector2(7, -7)], Color("#548246"), 3.5)
		"vulcao":
			if x < 0.5: _monte(p, 16 * s, Color("#462c2c"), Color("#ff6e24"))
			else: draw_polyline([p + Vector2(-12, 0), p + Vector2(-3, 4), p + Vector2(5, -2), p + Vector2(13, 3)], Color("#ff7828"), 2.5, true)
		"pantano":
			if x < 0.65: _arvore(p, 14 * s, Color("#342c4a"))
			else: draw_circle(p, 6, Color(0.38, 0.24, 0.51, 0.7))
		"planalto":
			if x < 0.45: _monte(p, 13 * s, Color("#769684"))
			else: draw_polyline([p + Vector2(-13, 0), p + Vector2(8, 0), p + Vector2(12, -5), p + Vector2(7, -7)], Color("#e8f6f0"), 2.5, true)
		"tempestade":
			if x < 0.4: draw_colored_polygon([p + Vector2(2, -13), p + Vector2(-7, 2), p + Vector2(-1, 2), p + Vector2(-3, 13), p + Vector2(7, -3), p + Vector2(1, -3)], Color("#cec4ff"))
			else: _monte(p, 13 * s, Color("#4a4c6c"))
		"santuario":
			if x < 0.5: draw_line(p + Vector2(0, 9), p + Vector2(0, -9), Color("#faf4dc"), 5); draw_circle(p + Vector2(0, -12), 3.5, Color("#ffe26e"))
			else: _arvore(p, 13 * s, Color("#b0aa54"))


func _lugares(c: Dictionary) -> void:
	var m := centro(c.pos)
	var l: Array = c.places
	for i in l.size():
		lugar(self, l[i], m + Vector2((i - (l.size() - 1) / 2.0) * 42.0, 2), 21.0 if l.size() == 1 else 17.0, Jornada.d.chefes.has(Jornada.chave(c.pos)))
	_texto(m + Vector2(0, 46), c.name, 13)
	var sinal: Color = {"theme.medieval": Color("#e0c27a"), "theme.contemporaneo": Color("#ff9a5c"), "theme.futurista": Color("#5fe6ff")}[Jornada.tema(c)]
	draw_circle(m + Vector2(0, 54), 4.5, Color(0.04, 0.07, 0.08))
	draw_circle(m + Vector2(0, 54), 3.2, sinal)
	if Jornada.nivel_fama() < int(c.fame):
		draw_circle(m + Vector2(0, -40), 12, Color(0.1, 0.12, 0.14, 0.9))
		draw_rect(Rect2(m + Vector2(-5, -41), Vector2(10, 8)), Color(1, 0.6, 0.5))
		draw_arc(m + Vector2(0, -41), 4, PI, TAU, 10, Color(1, 0.6, 0.5), 2)


## Desenho de um lugar; também usado nos botões.
static func lugar(t: CanvasItem, qual: String, p: Vector2, s: float, vencido := false) -> void:
	var pol := func(l: Array, cor: Color) -> void:
		var q := PackedVector2Array()
		for v in l:
			q.append(p + Vector2(v[0], v[1]) * s)
		t.draw_colored_polygon(q, cor)
	match qual:
		"cidade", "mercado":
			for x in [[-0.75, 0.05], [0.75, 0.0], [-0.3, 0.45], [0.42, 0.5]]:
				pol.call([[x[0] - 0.4, x[1] - 0.1], [x[0] + 0.4, x[1] - 0.1], [x[0] + 0.4, x[1] + 0.4], [x[0] - 0.4, x[1] + 0.4]], Color("#e2d0b0"))
				pol.call([[x[0] - 0.52, x[1] - 0.1], [x[0], x[1] - 0.58], [x[0] + 0.52, x[1] - 0.1]], Color("#c45c3a"))
			if qual == "cidade":
				pol.call([[-0.2, -0.9], [0.2, -0.9], [0.2, 0.3], [-0.2, 0.3]], Color("#b0b2ba"))
				pol.call([[-0.32, -0.9], [0, -1.45], [0.32, -0.9]], Color("#3c6ea0"))
		"laboratorio":
			pol.call([[-0.36, 0.7], [-0.28, -0.4], [0.28, -0.4], [0.36, 0.7]], Color("#7a64a0"))
			pol.call([[-0.46, -0.4], [0, -1.25], [0.46, -0.4]], Color("#54348c"))
			t.draw_circle(p, s * 0.15, Color("#bef0ff"))
			t.draw_circle(p + Vector2(0.58, -0.7) * s, s * 0.12, Color("#c882ff"))
			t.draw_circle(p + Vector2(-0.58, -0.35) * s, s * 0.1, Color("#78dcff"))
		"acampamento", "taverna":
			pol.call([[-0.85, 0.6], [-0.1, -0.6], [0.5, 0.6]], Color("#deceaa"))
			pol.call([[-0.26, 0.6], [-0.1, 0.0], [0.12, 0.6]], Color("#5a4230"))
			pol.call([[0.62, 0.6], [0.84, -0.15], [1.06, 0.6]], Color("#ff8c28"))
			pol.call([[0.74, 0.6], [0.84, 0.2], [0.95, 0.6]], Color("#ffe278"))
		"estadio", "salao":
			var oval := func(meio: Vector2, r: float, cor: Color) -> void:
				var q := PackedVector2Array()
				for k in 28:
					q.append(meio + Vector2(cos(k * TAU / 28), sin(k * TAU / 28) * 0.58) * r)
				t.draw_colored_polygon(q, cor)
			var tom := Color("#c4a67e") if qual == "estadio" else Color("#7f9fc4")
			oval.call(p + Vector2(0, s * 0.2), s, tom.darkened(0.25))
			oval.call(p, s, tom)
			oval.call(p, s * 0.64, tom.lightened(0.4))
			for k in [-0.8, 0.0, 0.8]:
				t.draw_line(p + Vector2(k, -0.4) * s, p + Vector2(k, -1.1) * s, Color("#503c32"), 2)
				pol.call([[k, -1.1], [k + 0.38, -0.97], [k, -0.84]], Color("#d63c3c"))
		"covil":
			var osso := Color("#ece8dc") if not vencido else Color("#8a8f90")
			t.draw_circle(p + Vector2(0, -0.15) * s, s * 0.58, osso)
			t.draw_rect(Rect2(p + Vector2(-0.3, 0.2) * s, Vector2(0.6, 0.42) * s), osso)
			for k in [-0.22, 0.22]:
				t.draw_circle(p + Vector2(k, -0.15) * s, s * 0.15, Color("#961414") if not vencido else Color("#3a3f40"))
		"ruinas":
			for k in [-0.65, -0.1, 0.5]:
				var alto: float = {-0.65: 0.75, -0.1: 1.15, 0.5: 0.5}[k]
				pol.call([[k - 0.16, 0.6], [k - 0.16, 0.6 - alto], [k + 0.04, 0.5 - alto], [k + 0.16, 0.66 - alto], [k + 0.16, 0.6]], Color("#a3a49c"))
			pol.call([[-0.95, 0.55], [0.9, 0.55], [0.8, 0.72], [-0.85, 0.72]], Color("#74756f"))
		"ferreiro":
			pol.call([[-0.8, -0.4], [0.75, -0.4], [0.4, 0.0], [0.2, 0.05], [0.35, 0.55], [-0.35, 0.55], [-0.2, 0.05], [-0.5, -0.05]], Color("#9aa2ab"))
			t.draw_line(p + Vector2(-0.3, -0.95) * s, p + Vector2(0.25, -0.5) * s, Color("#8a6a44"), s * 0.14)
			t.draw_line(p + Vector2(-0.5, -0.75) * s, p + Vector2(-0.12, -1.1) * s, Color("#d0d5da"), s * 0.3)
		"missoes":
			pol.call([[-0.6, -0.85], [0.6, -0.85], [0.6, 0.75], [-0.6, 0.75]], Color("#e8dbb8"))
			for k in 4:
				t.draw_line(p + Vector2(-0.4, -0.5 + k * 0.32) * s, p + Vector2(0.4 if k < 3 else 0.0, -0.5 + k * 0.32) * s, Color("#7c6a48"), 2)


func _pessoa(p: Vector2, cor: Color, nome: String) -> void:
	draw_circle(p, 13, cor)
	draw_circle(p, 10.5, Color(0.06, 0.09, 0.11))
	draw_circle(p + Vector2(0, -3), 3.6, cor)
	draw_colored_polygon([p + Vector2(-6, 7), p + Vector2(-4, 2), p + Vector2(4, 2), p + Vector2(6, 7)], cor)
	_texto(p + Vector2(0, -16), nome, 12, cor.lightened(0.4))
