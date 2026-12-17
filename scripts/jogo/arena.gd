class_name Arena
extends Node3D
## Monta a arena a partir do registro do mapa: colisão simples, peças visuais, luz e navegação.
## A colisão vem só dos dados; as peças do kit são aparência.

const M := "res://assets/kaykit/masmorra/"
const ALTURA_LIMITE := 8.0  ## parede invisível acima do muro visual

var mapa: Dictionary
var regiao_nav: NavigationRegion3D
var _rng := RandomNumberGenerator.new()


func montar(m: Dictionary) -> void:
	mapa = m
	_rng.seed = hash(m.id)  # decoração sempre igual para o mesmo mapa
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var t: float = m.size_m
	_ambiente()
	regiao_nav = NavigationRegion3D.new()
	regiao_nav.name = "Navegacao"
	add_child(regiao_nav)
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
	if DisplayServer.get_name() != "headless":
		_decorar(t)
	cozer_navegacao()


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


func _ambiente() -> void:
	var luz := DirectionalLight3D.new()
	luz.name = "Sol"
	luz.rotation_degrees = Vector3(-48, -38, 0)
	luz.light_color = Color(1.0, 0.9, 0.76)
	luz.light_energy = 1.35
	luz.shadow_enabled = true
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luz.directional_shadow_max_distance = 55.0
	luz.shadow_blur = 1.4
	add_child(luz)
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://scripts/visual/ceu.gdshader")
	var env := Environment.new()
	env.sky = Sky.new()
	env.sky.sky_material = ceu
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.85)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.72, 0.66)
	env.fog_density = 0.0015
	env.fog_sky_affect = 0.0
	var amb := WorldEnvironment.new()
	amb.name = "Ambiente"
	amb.environment = env
	add_child(amb)


func _decorar(t: float) -> void:
	var piso := LotePecas.new()
	var alto := LotePecas.new()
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
	for c in mapa.cover:
		_vestir_cobertura(alto, Vector3(c.center_xz[0], 0, c.center_xz[1]), Vector3(c.size_xyz[0], c.size_xyz[1], c.size_xyz[2]))
	piso.construir(self, false)
	alto.construir(self)


## Cobre a caixa de colisão com blocos de pedra do mesmo tamanho e objetos em cima.
func _vestir_cobertura(lote: LotePecas, pos: Vector3, tam: Vector3) -> void:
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
	regiao_nav.navigation_mesh = nm
	regiao_nav.bake_navigation_mesh(false)


func inicios() -> Array:
	return mapa.spawns.map(func(s): return Vector3(s[0], 0.0, s[1]))
