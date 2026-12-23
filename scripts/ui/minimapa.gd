class_name Minimapa
extends Control
## Minimapa com norte fixo. Mostra o jogador, a zona e só os inimigos que a Percepcao dele detectou.

const TAM := 210.0
const PX_POR_M := 2.0

var partida: MatchController
var _fundo: ImageTexture
var _mapa_id := ""
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(TAM, TAM)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(d: float) -> void:
	_t += d
	if visible and _t > 0.05:
		_t = 0.0
		queue_redraw()


func zoom(f: float) -> void:
	Preferencias.definir("minimapa_zoom", clampf(Preferencias.obter("minimapa_zoom") * f, 20.0, 160.0))


static func pintar(m: Dictionary) -> ImageTexture:
	var n := int(m.size_m * PX_POR_M)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var grama: bool = m.floor == "grama"
	var verde := Color(m.ground.grass_a).darkened(0.35) if m.has("ground") else Color(0.20, 0.27, 0.13)
	img.fill(verde if grama else Color(0.33, 0.31, 0.29))
	if m.has("terrain"):
		# Encosta clara ou escura, conforme a inclinação; alto mais claro.
		var r := Relevo.de_dados(m.terrain)
		var lado := ceili(r.passo * PX_POR_M)
		var base := verde
		for z in r.n - 1:
			for x in r.n - 1:
				var luz := (r.amostra(x, z) - r.amostra(x + 1, z + 1)) / r.passo * 0.5 + r.amostra(x, z) * 0.035
				img.fill_rect(Rect2i(int(x * r.passo * PX_POR_M), int(z * r.passo * PX_POR_M), lado, lado), base.lightened(luz) if luz > 0 else base.darkened(-luz))
	var terra := Color(0.42, 0.35, 0.24)
	for a in m.areas:
		_circulo(img, Vector2(a.center_xz[0], a.center_xz[1]), a.radius_m * 0.8, Color(0.31, 0.29, 0.19), m.size_m)
	for linha in m.paths:
		for i in linha.size() - 1:
			var p := Vector2(linha[i][0], linha[i][1])
			var q := Vector2(linha[i + 1][0], linha[i + 1][1])
			for k in int(p.distance_to(q)) + 1:
				_circulo(img, p.move_toward(q, k), 1.8, terra, m.size_m)
	var cor_agua := Color(0.16, 0.34, 0.42)
	for a in m.get("water", []):
		match Agua.tipo(a):
			"lake":
				_circulo(img, Vector2(a.center_xz[0], a.center_xz[1]), a.radius_m * 0.75, cor_agua, m.size_m)
			_:
				# rio e mar: pinta cada pixel coberto (só aqui, uma vez por mapa)
				var t: float = m.size_m
				for y in n:
					for x in n:
						if Agua.dentro(a, Vector2((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5) * t, t):
							img.set_pixel(x, y, cor_agua)
	for c in m.cover:
		_retangulo(img, Vector2(c.center_xz[0], c.center_xz[1]), Vector2(c.size_xyz[0], c.size_xyz[2]), 0.0, Color(0.7, 0.68, 0.64), m.size_m)
	for k in m.modules:
		if k.get("y_m", 0.0) > 0.0:
			continue  # andares de cima esconderiam as paredes
		var reg: Dictionary = Dados.catalogo.item(k.module)
		var pos := Vector2(k.pos_xz[0], k.pos_xz[1])
		if reg.category == "natureza":
			if k.module.contains("arvore") or k.module.contains("pinheiro"):
				_circulo(img, pos, 1.6, Color(0.13, 0.20, 0.08), m.size_m)
			elif not reg.boxes.is_empty():
				_circulo(img, pos, 1.5, Color(0.42, 0.43, 0.45), m.size_m)
		elif not reg.boxes.is_empty():
			var b: Array = reg.boxes[0].size_xyz
			_retangulo(img, pos, Vector2(b[0], b[2]), deg_to_rad(k.rot_deg), Color(0.72, 0.70, 0.66), m.size_m)
	return ImageTexture.create_from_image(img)


static func _circulo(img: Image, c: Vector2, r: float, cor: Color, t: float) -> void:
	var p := (c + Vector2.ONE * t / 2.0) * PX_POR_M
	var rp := r * PX_POR_M
	for y in range(int(-rp), int(rp) + 1):
		var larg := sqrt(maxf(rp * rp - y * y, 0.0))
		img.fill_rect(Rect2i(int(p.x - larg), int(p.y + y), maxi(int(larg * 2), 1), 1), cor)


static func _retangulo(img: Image, c: Vector2, tam: Vector2, ang: float, cor: Color, t: float) -> void:
	var u := Vector2(cos(ang), -sin(ang))
	var v := Vector2(sin(ang), cos(ang))
	var n := int(tam.x * PX_POR_M * 1.5) + 1
	var m := int(tam.y * PX_POR_M * 1.5) + 1
	for i in n:
		for j in m:
			var p := (c + u * tam.x * ((i + 0.5) / n - 0.5) + v * tam.y * ((j + 0.5) / m - 0.5) + Vector2.ONE * t / 2.0) * PX_POR_M
			if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
				img.set_pixelv(Vector2i(p), cor)


func _draw() -> void:
	var c := partida.em_foco()
	if c == null:
		return
	var m := partida.arena.mapa
	if _mapa_id != m.id:
		_mapa_id = m.id
		_fundo = pintar(m)
	var raio: float = minf(Preferencias.obter("minimapa_zoom"), m.size_m * 0.75)
	var esc := TAM / 2.0 / raio
	var centro := Vector2(c.global_position.x, c.global_position.z)
	var pt := func(p: Vector2) -> Vector2: return (p - centro) * esc + Vector2.ONE * TAM / 2.0
	draw_rect(Rect2(0, 0, TAM, TAM), Color(0.08, 0.10, 0.10))
	var canto: Vector2 = pt.call(Vector2.ONE * -m.size_m / 2.0)
	draw_texture_rect(_fundo, Rect2(canto, Vector2.ONE * m.size_m * esc), false)
	var z := partida.resolver.zona
	if z:
		draw_arc(pt.call(z.centro), maxf(z.raio * esc, 1.0), 0, TAU, 96, Color(0.3, 0.8, 1.0), 2.5)
		if not z.terminou():
			draw_arc(pt.call(z.centro_alvo), maxf(z.raio_alvo * esc, 2.0), 0, TAU, 72, Color(1, 1, 1, 0.8), 1.5)
	_marcas(c, pt)
	for o in partida.objetivos():
		var p := _preso(pt.call(o.pos))
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -7), p + Vector2(6, 0), p + Vector2(0, 7), p + Vector2(-6, 0)]), o.get("cor", Color(1.0, 0.84, 0.3)))
	var d := Vector2(c.frente.x, c.frente.z)
	var lado := Vector2(-d.y, d.x)
	var o := Vector2.ONE * TAM / 2.0
	draw_colored_polygon(PackedVector2Array([o + d * 9, o - d * 6 + lado * 6, o - d * 3, o - d * 6 - lado * 6]), Color(1, 1, 1))
	draw_rect(Rect2(0, 0, TAM, TAM), Color(0.25, 0.85, 0.76, 0.6), false, 2.0)


## Fora do quadro, a marca fica na borda e indica a direção.
func _preso(p: Vector2) -> Vector2:
	return p.clamp(Vector2.ONE * 8, Vector2.ONE * (TAM - 8))


func _marcas(c: Combatente, pt: Callable) -> void:
	var percep: Percepcao = partida.percepcao_jogador if c == partida.jogador else (c.controlador.percepcao if c.controlador is BotBrain else null)
	if percep == null:
		return
	for a in partida.resolver.participantes:
		if a != c and c.estado.equipe >= 0 and a.estado.equipe == c.estado.equipe and a.estado.vivo():
			draw_circle(_preso(pt.call(Vector2(a.global_position.x, a.global_position.z))), 4.5, Color(0.35, 0.68, 1.0))
	for k in percep.inimigos():
		if is_instance_valid(k.quem) and k.quem.estado.vivo():
			var p: Vector2 = pt.call(Vector2(k.pos.x, k.pos.z))
			draw_circle(p, 4.5, Color(1.0, 0.3, 0.25, 1.0 if k.visto else 0.45))
