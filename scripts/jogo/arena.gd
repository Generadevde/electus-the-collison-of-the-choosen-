class_name Arena
extends Node3D
## Monta a arena a partir do registro do mapa: colisão simples, peças visuais, luz e navegação.
## A colisão vem só dos dados; as peças do kit são aparência.

const M := "res://assets/kaykit/masmorra/"
const ALTURA_LIMITE := 8.0  ## parede invisível acima do muro visual

var mapa: Dictionary
var tema: Tema              ## pele das peças e paleta; não muda a geometria
var regiao_nav: NavigationRegion3D
var relevo: Relevo          ## nulo em mapas planos
var _chao: MeshInstance3D   ## malha do relevo
var _corpo_relevo: StaticBody3D
var _caixas := {}
var _categoria := {}
var clima: Clima
var _tochas := []           ## tochas do muro: acendem à noite
var _clima_pedido := {}
var objetos: Objetos         ## os que quebram
var _corpos_mod: Array[Node] = []
var _pecas_mod: Node3D
var _rng := RandomNumberGenerator.new()


func montar(m: Dictionary, t_visual: Tema = null, clima_pedido := {}) -> void:
	_clima_pedido = clima_pedido
	mapa = m
	tema = t_visual if t_visual else Tema.criar(Dados.catalogo, m.get("theme", ""))
	var chao: Dictionary = m.get("ground", {})
	if chao.has("sky"):
		tema.paleta = tema.paleta.merged(chao.sky, true)
	_rng.seed = hash(m.id)  # decoração sempre igual para o mesmo mapa
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_corpos_mod.clear()
	_pecas_mod = null
	_chao = null
	_corpo_relevo = null
	_tochas = []
	objetos = null
	relevo = Relevo.de_dados(m.terrain) if m.has("terrain") else null
	var t: float = m.size_m
	_ambiente()
	regiao_nav = NavigationRegion3D.new()
	regiao_nav.name = "Navegacao"
	add_child(regiao_nav)
	if relevo:
		atualizar_colisao_relevo()
	else:
		_colisor("Piso", Vector3(t + 2, 1.0, t + 2), Vector3(0, -0.5, 0))
	for l in [["LimiteNorte", Vector3(0, 0, -1)], ["LimiteSul", Vector3(0, 0, 1)], ["LimiteOeste", Vector3(-1, 0, 0)], ["LimiteLeste", Vector3(1, 0, 0)]]:
		var dir: Vector3 = l[1]
		var tam := Vector3(t + 2, ALTURA_LIMITE, 1) if dir.x == 0 else Vector3(1, ALTURA_LIMITE, t + 2)
		_colisor(l[0], tam, dir * (t / 2.0 + 0.5) + Vector3.UP * ALTURA_LIMITE / 2.0)
	var i := 0
	for c in m.cover:
		var tam := Vector3(c.size_xyz[0], c.size_xyz[1], c.size_xyz[2])
		# Caixa apoiada no piso: Y do centro = metade da altura.
		_colisor("Cobertura%d" % i, tam, Vector3(c.center_xz[0], tam.y / 2.0, c.center_xz[1]))
		i += 1
	for reg in Dados.catalogo.lista("modules"):
		_caixas[reg.id] = reg.boxes
		_categoria[reg.id] = reg.category
	# Cenário de fora (casas, árvores, rochedos) não cai no mar.
	LotePecas.excluir = func(p: Vector3) -> bool: return (absf(p.x) > t / 2.0 or absf(p.z) > t / 2.0) and _no_mar(Vector2(p.x, p.z))
	if DisplayServer.get_name() != "headless":
		if m.border == "muro":
			_decorar_muros(t)
		else:
			_decorar_montanhas(t)
		if m.floor == "pedra" and relevo == null:
			if tema.pele == "futurista":
				_piso_metal(t)
			else:
				_piso_pedra(t)
		else:
			_piso_grama(t)
		_aguas()
	LotePecas.excluir = Callable()
	_som_do_chao()
	atualizar_modulos()
	cozer_navegacao()


## Refaz colisores e peças dos módulos. O editor chama a cada mudança; a navegação fica para antes do teste.
func atualizar_modulos() -> void:
	for c in _corpos_mod:
		c.free()
	_corpos_mod.clear()
	if objetos:
		objetos.free()
	objetos = Objetos.new()
	objetos.arena = self
	add_child(objetos)
	for i in mapa.modules.size():
		_colisor_modulo(mapa.modules[i], _caixas.get(mapa.modules[i].module, []), i)
	if _pecas_mod:
		_pecas_mod.free()
	_pecas_mod = null
	if DisplayServer.get_name() != "headless":
		_pecas_mod = Node3D.new()
		add_child(_pecas_mod)
		_decorar_modulos()


func altura(p: Vector2) -> float:
	return relevo.altura(p) if relevo else 0.0


func atualizar_malha_relevo() -> void:
	if _chao:
		_chao.mesh = relevo.malha()


func atualizar_colisao_relevo() -> void:
	if _corpo_relevo:
		_corpo_relevo.free()
	_corpo_relevo = StaticBody3D.new()
	_corpo_relevo.name = "Relevo"
	_corpo_relevo.collision_mask = 0
	var f := CollisionShape3D.new()
	f.shape = relevo.forma()
	f.scale = Vector3(relevo.passo, 1, relevo.passo)
	f.position = Vector3(relevo.centro().x, 0, relevo.centro().y)
	_corpo_relevo.add_child(f)
	regiao_nav.add_child(_corpo_relevo)


## Inícios e pontos de loot que não se alcançam a pé a partir do primeiro início.
## Chamar depois de `await navegacao_pronta()`.
func inalcancaveis() -> PackedStringArray:
	var r := PackedStringArray()
	var nav := regiao_nav.get_navigation_map()
	var pts := inicios()
	var alvos := []
	for i in range(1, pts.size()):
		alvos.append(["Início %d" % (i + 1), pts[i]])
	for i in mapa.loot_points.size():
		var p: Array = mapa.loot_points[i].pos_xz
		alvos.append(["Ponto de loot %d" % (i + 1), Vector3(p[0], altura(Vector2(p[0], p[1])) + mapa.loot_points[i].get("y_m", 0.0), p[1])])
	for a in alvos:
		var q := NavigationPathQueryParameters3D.new()
		q.map = nav
		q.start_position = pts[0]
		q.target_position = a[1]
		q.path_search_max_polygons = 0  # sem limite: em arena grande a busca normal desiste no meio do caminho
		var res := NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(q, res)
		var c := res.path
		if c.is_empty() or Regras.distancia_h(c[-1], a[1]) > 1.2 or absf(c[-1].y - a[1].y) > 1.0:
			r.append("%s não se alcança a pé" % a[0])
	return r


func _colisor(nome: String, tam: Vector3, pos: Vector3) -> void:
	var corpo := StaticBody3D.new()
	corpo.name = nome
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	corpo.position = pos
	var forma := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = tam
	forma.shape = bs
	corpo.add_child(forma)
	regiao_nav.add_child(corpo)


## Um corpo por módulo, com as caixas do catálogo giradas e escaladas.
func _colisor_modulo(k: Dictionary, caixas: Array, indice := -1) -> void:
	if caixas.is_empty():
		return
	var esc: float = k.get("scale", 1.0)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	corpo.position = Vector3(k.pos_xz[0], k.get("y_m", 0.0) + altura(Vector2(k.pos_xz[0], k.pos_xz[1])), k.pos_xz[1])
	corpo.set_meta("modulo", indice)
	_corpos_mod.append(corpo)
	corpo.rotation.y = deg_to_rad(k.rot_deg)
	for b in caixas:
		var f := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(b.size_xyz[0], b.size_xyz[1], b.size_xyz[2]) * esc
		f.shape = bs
		f.position = Vector3(b.center_xyz[0], b.center_xyz[1], b.center_xyz[2]) * esc
		f.rotation.x = deg_to_rad(b.get("tilt_deg", 0.0))
		corpo.add_child(f)
	regiao_nav.add_child(corpo)
	var hp: float = Dados.catalogo.item(k.module).get("hp", 0.0)
	if hp > 0.0:
		objetos.registrar(indice, corpo, hp)


func _decorar_modulos() -> void:
	var lote := LotePecas.new()
	var miudo := LotePecas.new()
	var medio := LotePecas.new()
	var mato := LotePecas.new()
	for i in mapa.modules.size():
		var k: Dictionary = mapa.modules[i]
		var esc: float = k.get("scale", 1.0)
		var base := Transform3D(Basis(Vector3.UP, deg_to_rad(k.rot_deg)).scaled_local(Vector3.ONE * esc), Vector3(k.pos_xz[0], k.get("y_m", 0.0) + altura(Vector2(k.pos_xz[0], k.pos_xz[1])), k.pos_xz[1]))
		for p in Aparencia.pecas(k.module, tema.pele, Vector2(k.pos_xz[0], k.pos_xz[1])):
			var t := base
			if p.size() > 1:
				t = base * Transform3D(Basis(Vector3.UP, deg_to_rad(p[2])).scaled_local(p[3]), p[1])
			var onde := lote
			if k.module in ["module.arbusto", "module.pedra_c", "module.trigo", "module.lapide"]:
				onde = miudo
			elif _categoria.get(k.module) == "natureza":
				onde = mato
			elif _categoria.get(k.module) != "estrutura":
				onde = medio
			onde.por(p[0], t, i if objetos.vida.has(i) else -1)
	for c in mapa.cover:
		_vestir_cobertura(lote, Vector3(c.center_xz[0], 0, c.center_xz[1]), Vector3(c.size_xyz[0], c.size_xyz[1], c.size_xyz[2]))
	var fogos := _tochas.duplicate()
	for k in mapa.modules:
		if k.module in ["module.tocha", "module.fogueira", "module.obelisco"]:
			var p := Vector2(k.pos_xz[0], k.pos_xz[1])
			var frio: bool = k.module == "module.obelisco" or Aparencia.pele_em(tema.pele, p) == "futurista"
			if tema.pele == "contemporaneo" and k.module == "module.tocha":
				var braco := Basis(Vector3.UP, deg_to_rad(k.rot_deg)) * Vector3(0.95, 3.7, 0)
				fogos.append([Vector3(p.x, altura(p), p.y) + braco, Color(1.0, 0.8, 0.5)])
				continue
			fogos.append([Vector3(p.x, altura(p) + k.get("y_m", 0.0) + (1.0 if k.module == "module.fogueira" else 2.4), p.y), Color(0.45, 0.9, 1.0) if frio else Color(1.0, 0.62, 0.28)])
	clima.por_fogos(fogos)
	lote.construir(_pecas_mod)
	medio.construir(_pecas_mod, true, 130.0)
	objetos.por_pecas(medio.donos)
	mato.tom = Color(mapa.get("ground", {}).get("foliage", "#ffffff"))
	mato.construir(_pecas_mod, true, 260.0)
	miudo.construir(_pecas_mod, true, 90.0)


func _ambiente() -> void:
	var luz := DirectionalLight3D.new()
	luz.name = "Sol"
	luz.rotation_degrees = Vector3(-48, -38, 0)
	luz.light_color = Color(tema.paleta.sun)
	luz.light_energy = 1.35
	luz.shadow_enabled = true
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luz.directional_shadow_max_distance = 55.0
	luz.shadow_blur = 1.4
	add_child(luz)
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://scripts/visual/ceu.gdshader")
	ceu.set_shader_parameter("topo", Color(tema.paleta.sky_top))
	ceu.set_shader_parameter("horizonte", Color(tema.paleta.sky_horizon))
	ceu.set_shader_parameter("nuvem", Color(tema.paleta.cloud))
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = ceu
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(tema.paleta.ambient)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(tema.paleta.fog)
	env.fog_density = 0.0015
	env.fog_sky_affect = 0.0
	var amb := WorldEnvironment.new()
	amb.name = "Ambiente"
	amb.environment = env
	add_child(amb)
	var cinema: Cinema
	if DisplayServer.get_name() != "headless":
		cinema = Cinema.new()
		cinema.montar(luz)
		add_child(cinema)
	clima = Clima.new()
	add_child(clima)
	clima.montar(Dados.catalogo, Clima.resolver(Dados.catalogo, mapa, _clima_pedido), luz, env, ceu, cinema, tema)


func _piso_pedra(t: float) -> void:
	var piso := LotePecas.new()
	# Piso em lajes de 4 m, ajustadas para fechar o tamanho exato.
	var n := int(ceil(t / 4.0))
	var passo := t / n
	var esc := Vector3(passo / 4.0, 1.0, passo / 4.0)
	for ix in n:
		for iz in n:
			var pos := Vector3(-t / 2 + (ix + 0.5) * passo, -0.05, -t / 2 + (iz + 0.5) * passo)
			if _rng.randf() < 0.22:
				for k in 4:
					var sub := pos + Vector3((k % 2 - 0.5) * passo / 2, 0, (k / 2 - 0.5) * passo / 2)
					var op := ["floor_tile_small_broken_A", "floor_tile_small_broken_B", "floor_tile_small_weeds_A", "floor_tile_small_weeds_B", "floor_tile_small"]
					piso.peca(M + op[_rng.randi() % op.size()] + ".gltf.glb", sub, 90.0 * _rng.randi_range(0, 3), esc)
			else:
				piso.peca(M + "floor_tile_large.gltf.glb", pos, 90.0 * _rng.randi_range(0, 3), esc)
	piso.construir(self, false)


## Chapas de metal de 4 m com juntas, faixas laranja e luzes, desenhadas num só plano.
func _piso_metal(t: float) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(t, t)
	mi.mesh = pm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/piso_metal.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _decorar_muros(t: float) -> void:
	if tema.pele == "futurista":
		_decorar_muros_metal(t)
		return
	var alto := LotePecas.new()
	var n := int(ceil(t / 4.0))
	var passo := t / n
	# Muros: módulos de 4 m nos quatro lados, com variação, estandartes e tochas. Do lado do mar, nenhum muro.
	var mar := _lados_mar()
	for lado in 4:
		if mar.has([Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)][lado]):
			continue
		var giro := 90.0 * lado
		var b := Basis(Vector3.UP, deg_to_rad(giro))
		for k in n:
			var x := -t / 2 + (k + 0.5) * passo
			var pos := b * Vector3(x, 0, -(t / 2 + 0.5))
			var tipo := "wall"
			var sorte := _rng.randf()
			if k % 4 == 2: tipo = "wall_pillar"
			elif sorte < 0.15: tipo = "wall_cracked"
			elif sorte < 0.28: tipo = "wall_archedwindow_gated"
			alto.peca(M + tipo + ".gltf.glb", pos, giro, Vector3(passo / 4.0, 1, 1))
			var face := b * Vector3(x, 0, -(t / 2 - 0.12))
			if tipo == "wall" and k % 4 == 0:
				alto.peca(M + ["banner_patternA_blue", "banner_patternA_red", "banner_shield_green", "banner_shield_yellow"][lado] + ".gltf.glb", face, giro)
			elif tipo == "wall" and k % 2 == 1:
				alto.peca(M + "torch_mounted.gltf.glb", face + Vector3.UP * 2.3, giro)
				_tochas.append([face + Vector3.UP * 2.9 + b * Vector3(0, 0, 0.7), Color(1.0, 0.62, 0.28)])
		alto.peca(M + "pillar.gltf.glb", b * Vector3(-(t / 2 + 0.2), 0, -(t / 2 + 0.2)), giro, Vector3(1, 1.12, 1))
	alto.construir(self)
	_chao_de_fora(t, Color(0.40, 0.40, 0.24))
	# Vila e mata além do muro, só para o horizonte.
	var fora := LotePecas.new()
	for i in int(t * 1.6):
		var a := _rng.randf() * TAU
		var p := _fora_do_muro(a, t, _rng.randf_range(6.0, t * 0.9))
		fora.peca("res://assets/electus/natureza/%s.glb" % ["pinheiro", "arvore_a", "arvore_b"][_rng.randi() % 3], p, _rng.randf() * 360.0, Vector3.ONE * _rng.randf_range(1.2, 2.1))
	for i in 18:
		var p := _fora_do_muro(TAU * (i + _rng.randf() * 0.5) / 18.0, t, _rng.randf_range(8.0, 26.0))
		var e := _rng.randf_range(1.1, 1.7)
		var giro := _rng.randi_range(0, 3) * 90.0
		for k in 4:
			var b := Basis(Vector3.UP, deg_to_rad(giro + k * 90.0))
			for x in [-2.0, 2.0]:
				fora.peca(M + ("wall_window_closed" if x > 0 else "wall") + ".gltf.glb", p + b * Vector3(x, 0, -4) * e, giro + k * 90.0, Vector3(1, 1.3, 1) * e)
		fora.peca(Aparencia.K + "telhado.glb", p + Vector3.UP * 5.2 * e, giro, Vector3.ONE * e)
	fora.construir(self, false)
	add_child(_serra(t * 2.2, t * 0.6, Color(0.36, 0.42, 0.40), 5))
	add_child(_serra(t * 2.7, t * 1.0, Color(0.48, 0.52, 0.62), 9))


func _no_mar(p: Vector2) -> bool:
	for a in mapa.get("water", []):
		if Agua.tipo(a) == "sea" and Agua.dentro(a, p, mapa.size_m):
			return true
	return false


## Lados da arena que dão para o mar (vetores no plano XZ).
func _lados_mar() -> Array:
	return mapa.get("water", []).filter(func(a): return Agua.tipo(a) == "sea").map(func(a): return Agua.LADOS.get(a.get("side", "sul"), Vector2(0, 1)))


## Ponto a `longe` metros além do muro quadrado, na direção `a`.
func _fora_do_muro(a: float, t: float, longe: float) -> Vector3:
	var d := Vector3(cos(a), 0, sin(a))
	return d * ((t / 2.0) / maxf(absf(d.x), absf(d.z)) + longe)


func _chao_de_fora(t: float, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(t, t) * 6.0
	mi.mesh = pm
	# Com relevo, o chão em volta já vem da grama; este fica abaixo de qualquer terreno e de qualquer água
	# (a −0,3 m ele brigava na tela com lagos no mesmo nível).
	mi.position.y = -0.3 if relevo == null else Relevo.MIN - 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)


func _decorar_muros_metal(t: float) -> void:
	var lote := LotePecas.new()
	var n := int(ceil(t / 4.0))
	var passo := t / n
	var mar := _lados_mar()
	for lado in 4:
		if mar.has([Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)][lado]):
			continue
		var giro := 90.0 * lado
		var b := Basis(Vector3.UP, deg_to_rad(giro))
		for k in n:
			var x := -t / 2 + (k + 0.5) * passo
			lote.peca(Aparencia.F + "muro.glb", b * Vector3(x, 0, -(t / 2 + 0.5)), giro + (180.0 if k % 2 else 0.0), Vector3(passo / 4.0, 1, 1))
			if k % 4 == 1:
				lote.peca(Aparencia.F + "painel_holo.glb", b * Vector3(x, 0, -(t / 2 - 0.2)), giro)
		lote.peca(Aparencia.F + "pilar.glb", b * Vector3(-(t / 2 + 0.2), 0, -(t / 2 + 0.2)), giro, Vector3(1.2, 1.15, 1.2))
	lote.construir(self)
	_chao_de_fora(t, Color(0.30, 0.27, 0.27))
	# A colônia em volta da estação, só para o horizonte.
	var fora := LotePecas.new()
	var E := Aparencia.E
	for i in 46:
		var p := _fora_do_muro(TAU * (i + _rng.randf() * 0.6) / 46.0, t, _rng.randf_range(9.0, 60.0))
		var op: Array = [["basemodule_A", 7.0], ["basemodule_C", 8.0], ["structure_tall", 6.0], ["windturbine_tall", 7.0], ["cargodepot_B", 7.0], ["lander_A", 9.0], ["drill_structure", 8.0], ["windturbine_tall", 9.0]][_rng.randi() % 8]
		fora.peca(E + op[0] + ".gltf", p, _rng.randf() * 360.0, Vector3.ONE * op[1] * _rng.randf_range(0.85, 1.25))
	fora.construir(self, false)
	add_child(_serra(t * 1.6, t * 0.3, Color(0.42, 0.36, 0.38), 5))
	add_child(_serra(t * 2.0, t * 0.5, Color(0.52, 0.48, 0.56), 9))


## Distância de um ponto à trilha mais próxima.
static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


func _dist_trilha(p: Vector2) -> float:
	var d := INF
	for linha in mapa.paths:
		for i in linha.size() - 1:
			var a := Vector2(linha[i][0], linha[i][1])
			var b := Vector2(linha[i + 1][0], linha[i + 1][1])
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return d


## Grama com trilhas de terra e chão gasto nas áreas, pintados numa máscara; tufos de capim só de perto.
func _piso_grama(t: float) -> void:
	var res := 256
	var img := Image.create(res, res, false, Image.FORMAT_R8)
	var ruido := FastNoiseLite.new()
	ruido.seed = 7
	ruido.frequency = 0.09
	var mascara := PackedFloat32Array()
	mascara.resize(res * res)
	for y in res:
		for x in res:
			var p := Vector2((x + 0.5) / res - 0.5, (y + 0.5) / res - 0.5) * t
			var v := 1.0 - smoothstep(1.4, 3.6, _dist_trilha(p) + ruido.get_noise_2d(p.x, p.y) * 1.6)
			for a in mapa.areas:
				var da := p.distance_to(Vector2(a.center_xz[0], a.center_xz[1]))
				v = maxf(v, (1.0 - smoothstep(a.radius_m * 0.55, a.radius_m * 1.0, da + ruido.get_noise_2d(p.x * 1.7, p.y * 1.7) * 9.0)) * 0.8)
			mascara[y * res + x] = v
			img.set_pixel(x, y, Color(v, 0, 0))
	img.generate_mipmaps()
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(t * 2.4, t * 2.4)
	mi.mesh = relevo.malha() if relevo else pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/grama.gdshader")
	mat.set_shader_parameter("mascara", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("tamanho", t)
	var chao: Dictionary = mapa.get("ground", {})
	for par in [["grama_a", "grass_a"], ["grama_b", "grass_b"], ["terra", "soil"], ["areia", "sand"], ["pedra", "stone"]]:
		if chao.has(par[1]):
			mat.set_shader_parameter(par[0], Color(chao[par[1]]))
	var verde: float = chao.get("grass", 1.0)
	if relevo:
		var mt := mat.duplicate() as ShaderMaterial      # só a malha do relevo traz a pintura
		mt.set_shader_parameter("com_tinta", true)
		mi.material_override = mt
	else:
		mi.material_override = mat
	add_child(mi)
	if relevo:
		_chao = mi
		var mar := _lados_mar()
		for k in 4:  # chão plano em volta da grade (menos do lado do mar)
			if mar.has([Vector2(0, -1), Vector2(-1, 0), Vector2(0, 1), Vector2(1, 0)][k]):
				continue
			var fora := MeshInstance3D.new()
			var pf := PlaneMesh.new()
			pf.size = Vector2(t * 2.4, t * 0.7)
			fora.mesh = pf
			fora.material_override = mat
			fora.basis = Basis(Vector3.UP, k * PI / 2)
			fora.position = fora.basis * Vector3(0, -0.01 * (k % 2), -t * 0.85)
			fora.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(fora)
	var capim := LotePecas.new()
	for i in int(t * t * 0.16 * verde):
		var p := Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * t
		var m := mascara[clampi(int((p.y / t + 0.5) * res), 0, res - 1) * res + clampi(int((p.x / t + 0.5) * res), 0, res - 1)]
		if m < 0.25 and ruido.get_noise_2d(p.x * 0.6, p.y * 0.6) > -0.25 and not (relevo and relevo.tinta_em(p) > 0) and Agua.em(mapa, p).is_empty():
			capim.peca("res://assets/electus/natureza/capim.glb", Vector3(p.x, altura(p), p.y), _rng.randf() * 360.0, Vector3.ONE * _rng.randf_range(0.6, 1.25))
	var mc := ShaderMaterial.new()
	mc.shader = preload("res://scripts/visual/capim.gdshader")
	if chao.has("grass_b"):
		mc.set_shader_parameter("ponta_a", _linear(Color(chao.grass_a).lightened(0.12)))
		mc.set_shader_parameter("ponta_b", _linear(Color(chao.grass_b).lightened(0.12)))
		mc.set_shader_parameter("base", _linear(Color(chao.grass_a).darkened(0.4)))
	capim.construir(self, false, 38.0, mc)
	# Flores em canteiros, samambaias e cogumelos: só desenho, sem colisão.
	var flores := LotePecas.new()
	for i in int(t * t * 0.035 * verde):
		var p := Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * (t - 4.0)
		var m := mascara[clampi(int((p.y / t + 0.5) * res), 0, res - 1) * res + clampi(int((p.x / t + 0.5) * res), 0, res - 1)]
		var campo := ruido.get_noise_2d(p.x * 0.45 + 300.0, p.y * 0.45)
		if m > 0.2 or relevo and relevo.tinta_em(p) > 0 or not Agua.em(mapa, p).is_empty():
			continue
		var tipo := ""
		if campo > 0.16:
			tipo = ["flor_a", "flor_b", "flor_c"][int(absf(ruido.get_noise_2d(p.x * 0.12, p.y * 0.12 + 90.0)) * 9.0) % 3]
		elif campo < -0.22:
			tipo = "samambaia" if _rng.randf() < 0.8 else "cogumelo"
		elif _rng.randf() < 0.05:
			tipo = "toco"
		if tipo != "":
			flores.peca(Aparencia.K + tipo + ".glb", Vector3(p.x, altura(p), p.y), _rng.randf() * 360.0, Vector3.ONE * _rng.randf_range(0.8, 1.4))
	flores.construir(self, false, 45.0)


## Diz aos sons em que chão se pisa aqui: pedra, metal, grama, areia, terra ou neve, e onde há água.
func _som_do_chao() -> void:
	var chao: Dictionary = mapa.get("ground", {})
	var piso := "passo_grama"
	if mapa.floor == "pedra" and relevo == null:
		piso = "passo_metal" if tema.pele == "futurista" else "passo_pedra"
	elif chao.get("grass", 1.0) < 0.15:
		piso = "passo_areia" if Color(chao.get("soil", "#000000")).get_luminance() > 0.3 else "passo_terra"
	if clima and clima.atual.get("snow", 0.0) > 0.3:
		piso = "passo_neve"
	Sons.piso = piso
	Sons.tinta = relevo if relevo and relevo.tinta.count(0) < relevo.tinta.size() else null
	Sons.aguas = mapa.get("water", [])
	Sons.aguas_lado = mapa.size_m
	# Pisos de cima, terraços, blocos e escadas soam como construção, não como o chão do mapa.
	Sons.piso_alto = {"futurista": "passo_metal", "contemporaneo": "passo_pedra"}.get(tema.pele, "passo_madeira")
	Sons.estruturas = []
	var medidas := {"module.piso": [2.0, 2.0, -0.4, 0.6], "module.terraco": [2.0, 2.0, 1.4, 2.6], "module.plataforma": [1.1, 1.1, 1.4, 2.6], "module.escada": [2.0, 2.3, 0.25, 2.6], "module.escada_alta": [2.0, 4.5, 0.25, 4.6]}
	for k in mapa.modules:
		if medidas.has(k.module):
			var md: Array = medidas[k.module]
			var esc: float = k.get("scale", 1.0)
			var c := Vector2(k.pos_xz[0], k.pos_xz[1])
			var y: float = k.get("y_m", 0.0) + altura(c)
			Sons.estruturas.append([c, deg_to_rad(k.rot_deg), md[0] * esc, md[1] * esc, y + md[2] * esc, y + md[3] * esc])
		elif k.module == "module.fogueira" and DisplayServer.get_name() != "headless":
			var f := AudioStreamPlayer3D.new()
			f.stream = Trilha._laco("fogueira")
			f.bus = "Ambiente"
			f.unit_size = 3.0
			f.max_distance = 20.0
			f.volume_db = -3.0
			f.position = Vector3(k.pos_xz[0], altura(Vector2(k.pos_xz[0], k.pos_xz[1])) + 0.4, k.pos_xz[1])
			add_child(f)
			f.play(randf() * 7.0)


## Lagos rasos, que se atravessa a pé: um disco de água; a margem é o próprio relevo.
func _aguas() -> void:
	var alturas: ImageTexture = null
	if relevo and not mapa.get("water", []).is_empty():
		var img := Image.create_from_data(relevo.n, relevo.n, false, Image.FORMAT_RF, relevo.h.to_byte_array())
		alturas = ImageTexture.create_from_image(img)
	for a in mapa.get("water", []):
		var mi := MeshInstance3D.new()
		mi.mesh = malha_agua(a, mapa.size_m)
		mi.position = Vector3(a.center_xz[0], a.level_m, a.center_xz[1]) if Agua.tipo(a) == "lake" else Vector3(0, a.level_m, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/visual/agua.gdshader")
		var chao: Dictionary = mapa.get("ground", {})
		if chao.has("water"):
			mat.set_shader_parameter("funda", _linear(Color(chao.water).darkened(0.5)))
			mat.set_shader_parameter("rasa", _linear(Color(chao.water)))
			mat.set_shader_parameter("brilho", chao.get("glow", 0.0))
		if alturas:
			mat.set_shader_parameter("alturas", alturas)
			mat.set_shader_parameter("tem_alturas", true)
			mat.set_shader_parameter("alt_origem", relevo.origem)
			mat.set_shader_parameter("alt_lado", (relevo.n - 1) * relevo.passo)
			mat.set_shader_parameter("alt_n", float(relevo.n))
		mi.material_override = mat
		add_child(mi)


## Superfície da água: disco no lago, faixa com pontas redondas no rio, plano até o horizonte no mar.
static func malha_agua(a: Dictionary, lado_m: float) -> Mesh:
	match Agua.tipo(a):
		"river":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_normal(Vector3.UP)
			var l := Agua.linha(a)
			var r := float(a.radius_m)
			var q := func(p: Vector2) -> void: st.add_vertex(Vector3(p.x, 0, p.y))
			for i in l.size() - 1:
				var d := (l[i + 1] - l[i]).normalized()
				var n := Vector2(-d.y, d.x) * r
				for v in [l[i] + n, l[i + 1] + n, l[i] - n, l[i + 1] + n, l[i + 1] - n, l[i] - n]:
					q.call(v)
			for c in l:   # juntas e pontas redondas
				for k in 24:
					var a0 := TAU * k / 24.0
					var a1 := TAU * (k + 1) / 24.0
					q.call(c)
					q.call(c + Vector2(cos(a1), sin(a1)) * r)
					q.call(c + Vector2(cos(a0), sin(a0)) * r)
			return st.commit()
		"sea":
			var n: Vector2 = Agua.LADOS.get(a.get("side", "sul"), Vector2(0, 1))
			var pm := PlaneMesh.new()
			var fundo := lado_m * 3.0
			var largura := lado_m * 6.0
			pm.size = Vector2(largura if n.x == 0 else fundo, fundo if n.x == 0 else largura)
			var inicio := lado_m / 2.0 - float(a.radius_m)
			pm.center_offset = Vector3(n.x, 0, n.y) * (inicio + fundo / 2.0)
			return pm
		_:
			# disco só com a face de cima (o cilindro achatado, com tampa embaixo, estragava a leitura da profundidade)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_normal(Vector3.UP)
			var r := float(a.radius_m)
			for k in 48:
				var a0 := TAU * k / 48.0
				var a1 := TAU * (k + 1) / 48.0
				st.add_vertex(Vector3.ZERO)
				st.add_vertex(Vector3(cos(a1), 0, sin(a1)) * r)
				st.add_vertex(Vector3(cos(a0), 0, sin(a0)) * r)
			return st.commit()


## Cerca de rochedos no limite e serras ao longe.
func _decorar_montanhas(t: float) -> void:
	var lote := LotePecas.new()
	var n := int(t * 4 / 6.5)
	for i in n:
		var u := float(i) / n * 4.0
		var lado := int(u)
		var x := (u - lado - 0.5) * t
		var p := Basis(Vector3.UP, lado * PI / 2) * Vector3(x, -0.4, -(t / 2 + _rng.randf_range(2.2, 4.0)))
		lote.peca("res://assets/electus/objetos/pedra_b.glb", p, _rng.randf() * 360.0, Vector3(1.5, _rng.randf_range(1.6, 3.2), 1.5))
	for i in int(t * 0.9):
		var a := _rng.randf() * TAU
		var r := t * _rng.randf_range(0.74, 0.95)
		lote.peca("res://assets/electus/natureza/pinheiro.glb", Vector3(cos(a) * r, 0, sin(a) * r), _rng.randf() * 360.0, Vector3.ONE * _rng.randf_range(1.2, 2.2))
	var chao: Dictionary = mapa.get("ground", {})
	lote.tom = Color(chao.get("foliage", "#ffffff"))
	lote.construir(self, false)
	var serra := Color(chao.hills) if chao.has("hills") else Color(0.30, 0.40, 0.34)
	add_child(_serra(t * 0.95, t * 0.28, serra, 5))
	add_child(_serra(t * 1.15, t * 0.46, serra.lerp(Color(0.62, 0.68, 0.78), 0.4) if chao.has("hills") else Color(0.44, 0.52, 0.62), 9))


func _serra(raio: float, altura: float, cor: Color, semente: int) -> MeshInstance3D:
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 1.1
	ruido.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 90
	var mar := _lados_mar()
	var pico := func(i: int) -> Vector3:
		var a := TAU * (i % n) / n
		var h := (0.35 + 0.65 * absf(ruido.get_noise_2d(cos(a) * 2.2, sin(a) * 2.2)) * 2.0) * altura
		for d in mar:      # do lado do mar a serra afunda: fica o horizonte aberto
			h = lerpf(h, -3.0, smoothstep(0.2, 0.7, Vector2(cos(a), sin(a)).dot(d)))
		return Vector3(cos(a) * raio, h, sin(a) * raio)
	var pe := func(i: int, r: float) -> Vector3:
		var a := TAU * (i % n) / n
		return Vector3(cos(a) * r, -2.0, sin(a) * r)
	for i in n:
		for v in [pe.call(i, raio * 0.8), pico.call(i), pe.call(i + 1, raio * 0.8), pico.call(i), pico.call(i + 1), pe.call(i + 1, raio * 0.8)]:
			st.add_vertex(v)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Cobre a caixa de colisão com blocos de pedra do mesmo tamanho e objetos em cima.
func _vestir_cobertura(lote: LotePecas, pos: Vector3, tam: Vector3) -> void:
	if Aparencia.pele_em(tema.pele, Vector2(pos.x, pos.z)) == "futurista":
		lote.peca(Aparencia.F + "plataforma.glb", pos, 0.0, tam / Vector3(2.2, 2.0, 2.2))
		return
	var nx := maxi(1, roundi(tam.x / 2.4))
	var nz := maxi(1, roundi(tam.z / 2.4))
	var cel := Vector3(tam.x / nx, tam.y, tam.z / nz)
	for ix in nx:
		for iz in nz:
			var p := pos + Vector3((ix + 0.5) * cel.x - tam.x / 2, 0, (iz + 0.5) * cel.z - tam.z / 2)
			lote.peca(M + "floor_foundation_allsides.gltf.glb", p, 0.0, Vector3(cel.x / 2.2, cel.y / 2.0, cel.z / 2.2))
	if tam.y <= 2.5 and tam.x >= 1.5 and tam.z >= 1.5:
		var topo := pos + Vector3.UP * tam.y
		for lado in [-0.25, 0.22]:
			var onde := topo + Vector3(tam.x * lado, 0, _rng.randf_range(-0.2, 0.2))
			if _rng.randf() < 0.5:
				lote.peca(Aparencia.O + "barril.glb", onde, _rng.randf_range(0, 360), Vector3(0.48, 0.45, 0.48))
			else:
				lote.peca(Aparencia.O + "caixote.glb", onde, _rng.randf_range(0, 360), Vector3.ONE * _rng.randf_range(0.42, 0.56))


func cozer_navegacao() -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.75
	nm.agent_max_climb = 0.25
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	NavigationServer3D.map_set_use_async_iterations(regiao_nav.get_navigation_map(), false)
	NavigationServer3D.region_set_use_async_iterations(regiao_nav.get_rid(), false)
	regiao_nav.navigation_mesh = nm
	regiao_nav.bake_navigation_mesh(false)


## Espera o servidor aplicar a malha cozida. A sincronização em outra linha de execução fica desligada
## (ver cozer_navegacao), para o resultado não depender da velocidade dos quadros.
func navegacao_pronta() -> void:
	for i in 4:
		await get_tree().physics_frame


func inicios() -> Array:
	return mapa.spawns.map(func(s): return Vector3(s[0], altura(Vector2(s[0], s[1])), s[1]))
