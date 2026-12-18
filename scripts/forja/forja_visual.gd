class_name ForjaVisual
extends RefCounted
## Monta o modelo de uma peça forjada: junta os componentes nos encaixes e pinta cada um com as cores da marca dele.

const PACOTE := "res://assets/electus/forja/pecas.glb"
## Armas comuns do catálogo que usam componentes da forja: modelo -> [família, tema, componentes na ordem dos encaixes].
const PRONTAS := {
	"espada": ["lamina", "medieval", ["reta@urso", "couro@urso", "cruz@urso", "esfera@urso", "pano@urso"]],
	"espada_larga": ["lamina", "medieval", ["larga@urso", "trancado@carvalho", "asas@urso", "peso@urso", "pano@urso"]],
	"adaga": ["curta", "medieval", ["reta@falcao", "couro@falcao", "disco@falcao", "anel@falcao", "pano@falcao"]],
	"martelo": ["pesada", "medieval", ["martelo@urso", "madeira@urso", "peso@urso", "pano@urso"]],
	"machado": ["pesada", "medieval", ["machado@carvalho", "madeira@carvalho", "esfera@carvalho", "pano@carvalho"]],
	"machado_duplo": ["pesada", "medieval", ["machado_duplo@urso", "ferro@urso", "peso@urso", "pano@urso"]],
	"escudo": ["escudo", "medieval", ["heraldica@falcao", "lisa@falcao", "cupula@falcao", "pano@falcao"]],
	"escudo_torre": ["escudo", "medieval", ["torre@urso", "rebites@urso", "cruz@urso", "pano@urso"]],
	"besta": ["besta", "medieval", ["besta@carvalho", "simples@carvalho", "madeira@carvalho", "ferro@carvalho", "pano@carvalho"]],
	"besta_leve": ["besta", "medieval", ["besta@falcao", "recurvo@falcao", "curta@falcao", "ferro@falcao", "pano@falcao"]],
	"taco": ["lamina", "contemporaneo", ["taco@tiburcio", "anatomico@tiburcio", "anel@tiburcio", "peso@tiburcio", "pano@tiburcio"]],
	"facao": ["curta", "contemporaneo", ["facao@marreco", "reto@marreco", "anel@norte", "peso@marreco", "pano@tiburcio"]],
	"marreta": ["pesada", "contemporaneo", ["marreta@tiburcio", "grossa@tiburcio", "peso@tiburcio", "pano@tiburcio"]],
	"escudo_tatico": ["escudo", "contemporaneo", ["tatica@norte", "rebites@norte", "farol@norte", "pano@norte"]],
	"pistola": ["pistola", "contemporaneo", ["pistola@norte", "curto@norte", "borracha@tiburcio", "ferro@norte", "nenhum@norte", "curto@norte"]],
	"fuzil": ["fuzil", "contemporaneo", ["fuzil@marreco", "medio@marreco", "borracha@norte", "curvo@norte", "tatica@marreco", "ponto@norte", "empunhadura@norte"]],
	"espingarda": ["espingarda", "contemporaneo", ["escopeta@tiburcio", "largo@marreco", "madeira@marreco", "madeira@marreco", "ferro@tiburcio", "nenhum@norte"]],
	"rifle": ["fuzil", "futurista", ["rifle_laser@orion", "emissor@orion", "luz@orion", "celula@orion", "tatica@orion", "holo@orion", "nenhum@orion"]],
	"feixe": ["fuzil", "futurista", ["reator@orion", "bobinas@orion", "luz@orion", "tanque@orion", "curta@orion", "ponto@orion", "bateria@orion"]],
	"punhal_energia": ["curta", "futurista", ["energia@orion", "tecnico@orion", "anel@orion", "peso@orion", "pano@orion"]],
	"marreta_energia": ["pesada", "futurista", ["pulso@orion", "tecnica@orion", "peso@orion", "pano@orion"]],
	"escudo_energia": ["escudo", "futurista", ["hexagonal@orion", "luz@orion", "projetor@orion", "pano@orion"]],
}


## Montagem de uma arma comum, no mesmo formato das forjadas, ou {}.
static func pronta(modelo: String) -> Dictionary:
	if not PRONTAS.has(modelo):
		return {}
	var p: Array = PRONTAS[modelo]
	var partes := {}
	for s in Forja.familia(p[0]).slots:
		partes[s] = p[2][partes.size()]
	return {"family": p[0], "theme": p[1], "parts": partes}


static var _malhas := {}
static var _prontas := {}      ## chave das partes -> ArrayMesh única
static var _materiais := {}
static var _corpos := {}       ## malha do personagem -> {osso: AABB}
static var _icones := {}       ## chave -> SubViewport


static func _malha(nome: String) -> Mesh:
	if _malhas.is_empty():
		var n: Node = (load(PACOTE) as PackedScene).instantiate()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			_malhas[String(m.name)] = m.mesh
		n.free()
	return _malhas.get(nome)


static func _nome(encaixe: String, comp: String) -> String:
	return ("corpo" if encaixe.begins_with("corpo") else encaixe) + "_" + comp.get_slice("@", 0)


## Cor escolhida no editor: nas futuristas muda a luz; nas outras, a pintura.
static func recolorir(n: Node, cor: Color, so_luz: bool) -> void:
	for m in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		for i in m.mesh.get_surface_count():
			var mat: Material = m.get_active_material(i)
			if mat == null or mat.resource_name != ("p_luz" if so_luz else "p_a"):
				continue
			mat = mat.duplicate()
			if so_luz:
				mat.albedo_color = cor
				mat.emission = cor
			else:
				mat.set_shader_parameter("cor", Color.from_hsv(cor.h, cor.s * 0.85, cor.v * 0.8))
			m.set_surface_override_material(i, mat)


## Cada material da peça vira aço, madeira, couro… com a cor da marca onde cabe.
static func _material(base: Material, marca: Dictionary, de_pe: bool) -> Material:
	var nome := base.resource_name
	var da_marca := nome in ["p_a", "p_b", "p_c", "p_luz"]
	var k := "%s/%s/%s" % [nome, marca.id if da_marca else "", de_pe]
	if _materiais.has(k):
		return _materiais[k]
	if nome in ["p_luz", "p_p"]:
		var l := StandardMaterial3D.new()
		l.resource_name = nome
		l.albedo_color = Color(marca.colors.luz) if nome == "p_luz" else Color(0.012, 0.012, 0.014)
		l.roughness = 0.35 if nome == "p_luz" else 0.8
		if nome == "p_luz":
			l.emission_enabled = true
			l.emission = Color(marca.colors.luz)
			l.emission_energy_multiplier = 2.0
		_materiais[k] = l
		return l
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = load("res://assets/electus/forja/forja.gdshader")
	var d: Array = {"p_a": [0, "aco"], "p_b": [0, "aco"], "p_m": [1, "aco"], "p_e": [2, "aco"], "p_w": [3, "madeira"], "p_c": [4, "couro"]}[nome]
	var cor := Color("#3d4046") if nome == "p_e" else Color("#7a4d2b") if nome == "p_w" else Color.WHITE
	if da_marca:
		cor = Color(marca.colors[nome.substr(2)])
		if nome != "p_c":
			cor = Color.from_hsv(cor.h, cor.s * (0.6 if de_pe else 0.85), cor.v * (0.62 if de_pe else 0.8))  # tinta fosca, não plástico; armadura e arma branca ainda mais sóbrias
	m.set_shader_parameter("tipo", d[0])
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("de_pe", de_pe)
	m.set_shader_parameter("grao", load("res://assets/electus/forja/%s.png" % d[1]))
	m.set_shader_parameter("manchas", load("res://assets/electus/forja/manchas.png"))
	_materiais[k] = m
	return m


static func chave(b: Dictionary) -> String:
	var l := PackedStringArray([b.family])
	for s in b.parts:
		l.append(s + ":" + b.parts[s])
	return "|".join(l)


## Malha única com uma superfície por material. `so`: monta só estes encaixes (para as armaduras).
static func malha(b: Dictionary, so := []) -> ArrayMesh:
	var k := chave(b) + "".join(so)
	if _prontas.has(k):
		return _prontas[k]
	var f := Forja.familia(b.family)
	var st := {}
	for s in f.slots:
		var e: Variant = f.slots[s]
		if e == null or not so.is_empty() and not so.has(s):
			continue
		var m := _malha(_nome(s, b.parts[s]))
		if m == null:
			continue
		var t := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(e[3])), Vector3(e[0], e[1], e[2]))
		for i in m.get_surface_count():
			var mat := _material(m.surface_get_material(i), Forja.marca(b.parts[s]), f.group != "distancia")
			if not st.has(mat):
				st[mat] = SurfaceTool.new()
				st[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
			st[mat].append_from(m, i, t)
	var r := ArrayMesh.new()
	for mat in st:
		st[mat].commit(r)
		r.surface_set_material(r.get_surface_count() - 1, mat)
	_prontas[k] = r
	return r


static func no(b: Dictionary, so := []) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = malha(b, so)
	n.add_child(m)
	for id in b.get("mods", []):
		var mo := Forja.achar("modules", id)
		if mo.has("color") and DisplayServer.get_name() != "headless":
			n.add_child(_brilho_modulo(Color(mo.color), mo.element, Forja.familia(b.family).group == "distancia", m.mesh.get_aabb()))
	return n


static var _mat_centelha: StandardMaterial3D


## O módulo de elemento aparece: chama, geada ou faísca correndo pela lâmina, ou na boca do cano.
static func _brilho_modulo(cor: Color, elemento: String, de_fogo: bool, caixa: AABB) -> CPUParticles3D:
	if _mat_centelha == null:
		_mat_centelha = StandardMaterial3D.new()
		_mat_centelha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_centelha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_centelha.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat_centelha.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mat_centelha.vertex_color_use_as_albedo = true
		var bola := GradientTexture2D.new()
		bola.fill = GradientTexture2D.FILL_RADIAL
		bola.fill_from = Vector2(0.5, 0.5)
		bola.fill_to = Vector2(0.5, 0.0)
		bola.width = 32
		bola.height = 32
		bola.gradient = Gradient.new()
		bola.gradient.set_color(0, Color.WHITE)
		bola.gradient.set_color(1, Color(1, 1, 1, 0))
		_mat_centelha.albedo_texture = bola
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.07 if de_fogo else 0.11)
	q.material = _mat_centelha
	p.mesh = q
	p.amount = 12 if de_fogo else 28
	p.lifetime = 0.5
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	if de_fogo:  # na ponta do cano
		p.position = Vector3(0, caixa.get_center().y + 0.02, caixa.end.z - 0.03)
		p.emission_box_extents = Vector3(0.012, 0.012, 0.03)
	else:        # ao longo da lâmina ou da cabeça da arma
		var base := caixa.position.y + caixa.size.y * 0.38
		p.position = Vector3(0, (base + caixa.end.y) * 0.5, 0)
		p.emission_box_extents = Vector3(minf(caixa.size.x * 0.4, 0.09), (caixa.end.y - base) * 0.5, 0.015)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3(0, {"fogo": 1.6, "gelo": -0.9, "terra": -1.5, "natureza": -0.5}.get(elemento, 0.3), 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45 if elemento != "raio" else 1.4
	p.scale_amount_min = 0.45
	p.scale_amount_max = 1.1
	var encolhe := Curve.new()
	encolhe.add_point(Vector2(0, 1))
	encolhe.add_point(Vector2(1, 0.25))
	p.scale_amount_curve = encolhe
	var g := Gradient.new()
	g.set_color(0, Color(cor.lightened(0.3), 0.9))
	g.add_point(0.45, Color(cor, 0.7))
	g.set_color(2, Color(cor.darkened(0.3), 0.0))
	p.color_ramp = g
	return p


## Ícone desenhado na hora e guardado. Sem tela, devolve nulo.
static func icone(b: Dictionary) -> Texture2D:
	if DisplayServer.get_name() == "headless":
		return null
	var k := chave(b)
	if not _icones.has(k) or not is_instance_valid(_icones[k]):
		if _icones.size() > 120:
			for v in _icones.values():
				if is_instance_valid(v):
					v.queue_free()
			_icones.clear()
		var vp := SubViewport.new()
		vp.size = Vector2i(160, 160)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var luz := DirectionalLight3D.new()
		luz.rotation_degrees = Vector3(-40, -30, 0)
		luz.light_energy = 1.6
		vp.add_child(luz)
		var we := WorldEnvironment.new()
		we.environment = Environment.new()
		# Metal só parece metal com algo para refletir.
		var ceu := ProceduralSkyMaterial.new()
		ceu.sky_top_color = Color(0.5, 0.56, 0.65)
		ceu.sky_horizon_color = Color(1.0, 0.97, 0.92)
		ceu.ground_bottom_color = Color(0.12, 0.12, 0.14)
		ceu.ground_horizon_color = Color(0.5, 0.48, 0.46)
		we.environment.sky = Sky.new()
		we.environment.sky.sky_material = ceu
		we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		we.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		we.environment.background_mode = Environment.BG_CLEAR_COLOR
		we.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		vp.add_child(we)
		var piv := Node3D.new()
		vp.add_child(piv)
		piv.add_child(no(b))
		var g: String = Forja.familia(b.family).group
		piv.rotation_degrees = Vector3(12, -62, 22) if g == "distancia" else Vector3(8, 25, -45) if g == "corpo" and b.family != "escudo" else Vector3(8, 25, 0)
		var cx: AABB = piv.transform * malha(b).get_aabb()
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.position = Vector3(cx.get_center().x, cx.get_center().y, 10)
		cam.size = maxf(cx.size.x, cx.size.y) * 1.08
		vp.add_child(cam)
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(vp)
		_icones[k] = vp
	return _icones[k].get_texture()


## Volume do corpo preso a cada osso, na pose de descanso. É por ele que a armadura acha tamanho e lugar.
static func _volumes(esq: Skeleton3D) -> Dictionary:
	for mi: MeshInstance3D in esq.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null:
			continue
		if _corpos.has(mi.mesh):
			return _corpos[mi.mesh]
		var r := {}
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var por := bs.size() / vs.size()
			for i in range(0, vs.size(), 3):
				var m := i * por
				for j in range(i * por + 1, i * por + por):
					if ws[j] > ws[m]:
						m = j
				var b := bs[m]
				r[b] = r[b].expand(vs[i]) if r.has(b) else AABB(vs[i], Vector3.ZERO)
		var nomes := {}
		for b in r:
			var n := String(mi.skin.get_bind_name(b))
			nomes[n if n != "" else esq.get_bone_name(mi.skin.get_bind_bone(b))] = r[b]
		_corpos[mi.mesh] = nomes
		return nomes
	return {}


## Veste as armaduras no esqueleto. Cada peça nasce do tamanho do corpo parado e depois acompanha o osso.
static func vestir(modelo: Node3D, itens: Array) -> void:
	for n in modelo.find_children("*", "BoneAttachment3D", true, false):
		if n.is_in_group("traje_forjado"):
			n.queue_free()
	if itens.is_empty():
		return
	var esq: Skeleton3D = modelo.find_children("*", "Skeleton3D", true, false)[0]
	var v := _volumes(esq)
	for it in itens:
		match it.family:
			"elmo":
				if v.has("head"):
					var c: AABB = v.head
					# O cabelo comprido não conta: largura e fundo têm limite, medidos a partir do rosto.
					var fundo := minf(c.size.z, 0.36)
					var tam := maxf(minf(c.size.x, 0.29) / 0.29, fundo / 0.32) * 1.04
					_prender(esq, "head", no(it), Vector3(0, c.end.y - 0.155 * tam, c.end.z - fundo * 0.5 - 0.01), Vector3.ONE * tam)
			"peitoral":
				if v.has("chest"):
					var c: AABB = v.chest
					var tam := clampf(c.size.x / 0.45, 1.05, 1.35)
					var o := _repouso(esq, "chest")
					_prender(esq, "chest", no(it, ["placa_peito"]), Vector3(0, o.y + 0.04, c.end.z - 0.06 * tam), Vector3.ONE * tam)
				for l in ["l", "r"]:
					if v.has("upperarm." + l):
						var c: AABB = v["upperarm." + l]
						var o := _repouso(esq, "upperarm." + l)
						_prender(esq, "upperarm." + l, no(it, ["ombro"]), Vector3(o.x + signf(o.x) * 0.045, c.end.y - 0.045, o.z), Vector3.ONE * 1.2)
			"botas":
				for l in ["l", "r"]:
					if v.has("lowerleg." + l):
						var c: AABB = v["lowerleg." + l]
						var o := _repouso(esq, "lowerleg." + l).lerp(_repouso(esq, "foot." + l), 0.58)
						_prender(esq, "lowerleg." + l, no(it, ["bota"]), Vector3(o.x, o.y, c.get_center().z), Vector3(1.35, 1.5, clampf(c.size.z / 0.2, 1.35, 1.7)))


static func _repouso(esq: Skeleton3D, osso: String) -> Vector3:
	return esq.get_bone_global_rest(esq.find_bone(osso)).origin


static func _prender(esq: Skeleton3D, osso: String, n: Node3D, onde: Vector3, tam: Vector3) -> void:
	var b := BoneAttachment3D.new()
	esq.add_child(b)
	b.bone_name = osso
	b.add_to_group("traje_forjado")
	n.transform = esq.get_bone_global_rest(esq.find_bone(osso)).affine_inverse() * Transform3D(Basis.from_scale(tam), onde)
	b.add_child(n)
