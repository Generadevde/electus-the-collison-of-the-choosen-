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
var _corpos_mod: Array[Node] = []
var _pecas_mod: Node3D
var _rng := RandomNumberGenerator.new()


func montar(m: Dictionary, t_visual: Tema = null) -> void:
	mapa = m
	tema = t_visual if t_visual else Tema.criar(Dados.catalogo, m.get("theme", ""))
	_rng.seed = hash(m.id)  # decoração sempre igual para o mesmo mapa
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_corpos_mod.clear()
	_pecas_mod = null
	_chao = null
	_corpo_relevo = null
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
	atualizar_modulos()
	cozer_navegacao()


## Refaz colisores e peças dos módulos. O editor chama a cada mudança; a navegação fica para antes do teste.
func atualizar_modulos() -> void:
	for c in _corpos_mod:
		c.free()
	_corpos_mod.clear()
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


static func altura_no_mapa(m: Dictionary, p: Vector2) -> float:
	return Relevo.de_dados(m.terrain).altura(p) if m.has("terrain") else 0.0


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
		alvos.append(["Ponto de loot %d" % (i + 1), Vector3(p[0], altura(Vector2(p[0], p[1])), p[1])])
	for a in alvos:
		var q := NavigationPathQueryParameters3D.new()
		q.map = nav
		q.start_position = pts[0]
		q.target_position = a[1]
		q.path_search_max_polygons = 0  # sem limite: em arena grande a busca normal desiste no meio do caminho
		var res := NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(q, res)
		var c := res.path
		if c.is_empty() or Regras.distancia_h(c[-1], a[1]) > 1.2:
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
	corpo.position = Vector3(k.pos_xz[0], altura(Vector2(k.pos_xz[0], k.pos_xz[1])), k.pos_xz[1])
	corpo.set_meta("modulo", indice)
	_corpos_mod.append(corpo)
	corpo.rotation.y = deg_to_rad(k.rot_deg)
	for b in caixas:
		var f := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(b.size_xyz[0], b.size_xyz[1], b.size_xyz[2]) * esc
		f.shape = bs
		f.position = Vector3(b.center_xyz[0], b.center_xyz[1], b.center_xyz[2]) * esc
		corpo.add_child(f)
	regiao_nav.add_child(corpo)


func _decorar_modulos() -> void:
	var lote := LotePecas.new()
	var miudo := LotePecas.new()
	for k in mapa.modules:
		var esc: float = k.get("scale", 1.0)
		var base := Transform3D(Basis(Vector3.UP, deg_to_rad(k.rot_deg)).scaled_local(Vector3.ONE * esc), Vector3(k.pos_xz[0], altura(Vector2(k.pos_xz[0], k.pos_xz[1])), k.pos_xz[1]))
		for p in Aparencia.pecas(k.module, tema.pele, Vector2(k.pos_xz[0], k.pos_xz[1])):
			var t := base
			if p.size() > 1:
				t = base * Transform3D(Basis(Vector3.UP, deg_to_rad(p[2])).scaled_local(p[3]), p[1])
			(miudo if k.module in ["module.arbusto", "module.pedra_c"] else lote).por(p[0], t)
	for c in mapa.cover:
		_vestir_cobertura(lote, Vector3(c.center_xz[0], 0, c.center_xz[1]), Vector3(c.size_xyz[0], c.size_xyz[1], c.size_xyz[2]))
	lote.construir(_pecas_mod)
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
	if DisplayServer.get_name() != "headless":
		var cinema := Cinema.new()
		cinema.montar(luz)
		add_child(cinema)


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
	# Muros: módulos de 4 m nos quatro lados, com variação, estandartes e tochas.
	for lado in 4:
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
		alto.peca(M + "pillar.gltf.glb", b * Vector3(-(t / 2 + 0.2), 0, -(t / 2 + 0.2)), giro, Vector3(1, 1.12, 1))
	alto.construir(self)


func _decorar_muros_metal(t: float) -> void:
	var lote := LotePecas.new()
	var n := int(ceil(t / 4.0))
	var passo := t / n
	for lado in 4:
		var giro := 90.0 * lado
		var b := Basis(Vector3.UP, deg_to_rad(giro))
		for k in n:
			var x := -t / 2 + (k + 0.5) * passo
			lote.peca(Aparencia.F + "muro.glb", b * Vector3(x, 0, -(t / 2 + 0.5)), giro + (180.0 if k % 2 else 0.0), Vector3(passo / 4.0, 1, 1))
			if k % 4 == 1:
				lote.peca(Aparencia.F + "painel_holo.glb", b * Vector3(x, 0, -(t / 2 - 0.2)), giro)
		lote.peca(Aparencia.F + "pilar.glb", b * Vector3(-(t / 2 + 0.2), 0, -(t / 2 + 0.2)), giro, Vector3(1.2, 1.15, 1.2))
	lote.construir(self)


## Distância de um ponto à trilha mais próxima.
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
	mi.material_override = mat
	add_child(mi)
	if relevo:
		_chao = mi
		for k in 4:  # chão plano em volta da grade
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
	for i in int(t * t * 0.16):
		var p := Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)) * t
		var m := mascara[clampi(int((p.y / t + 0.5) * res), 0, res - 1) * res + clampi(int((p.x / t + 0.5) * res), 0, res - 1)]
		if m < 0.25 and ruido.get_noise_2d(p.x * 0.6, p.y * 0.6) > -0.25:
			capim.peca("res://assets/electus/natureza/capim.glb", Vector3(p.x, altura(p), p.y), _rng.randf() * 360.0, Vector3.ONE * _rng.randf_range(0.6, 1.25))
	var mc := ShaderMaterial.new()
	mc.shader = preload("res://scripts/visual/capim.gdshader")
	capim.construir(self, false, 38.0, mc)


## Cerca de rochedos no limite e serras ao longe.
func _decorar_montanhas(t: float) -> void:
	var lote := LotePecas.new()
	var n := int(t * 4 / 6.5)
	for i in n:
		var u := float(i) / n * 4.0
		var lado := int(u)
		var x := (u - lado - 0.5) * t
		var p := Basis(Vector3.UP, lado * PI / 2) * Vector3(x, -0.4, -(t / 2 + _rng.randf_range(2.2, 4.0)))
		lote.peca("res://assets/electus/natureza/pedra_b.glb", p, _rng.randf() * 360.0, Vector3(1.5, _rng.randf_range(1.6, 3.2), 1.5))
	for i in int(t * 0.9):
		var a := _rng.randf() * TAU
		var r := t * _rng.randf_range(0.74, 0.95)
		lote.peca("res://assets/electus/natureza/pinheiro.glb", Vector3(cos(a) * r, 0, sin(a) * r), _rng.randf() * 360.0, Vector3.ONE * _rng.randf_range(1.2, 2.2))
	lote.construir(self, false)
	add_child(_serra(t * 0.95, t * 0.28, Color(0.30, 0.40, 0.34), 5))
	add_child(_serra(t * 1.15, t * 0.46, Color(0.44, 0.52, 0.62), 9))


func _serra(raio: float, altura: float, cor: Color, semente: int) -> MeshInstance3D:
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 1.1
	ruido.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 90
	var pico := func(i: int) -> Vector3:
		var a := TAU * (i % n) / n
		var h := (0.35 + 0.65 * absf(ruido.get_noise_2d(cos(a) * 2.2, sin(a) * 2.2)) * 2.0) * altura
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
		var objs := ["barrel_small", "box_small", "trunk_small_A", "candle_triple", "box_small"]
		lote.peca(M + objs[_rng.randi() % objs.size()] + ".gltf.glb", topo + Vector3(-tam.x * 0.25, 0, _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0, 360))
		lote.peca(M + objs[_rng.randi() % objs.size()] + ".gltf.glb", topo + Vector3(tam.x * 0.22, 0, _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0, 360))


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
