class_name MagiaVisual
extends RefCounted
## Aparência das magias por elemento: fogo em labaredas, gelo em cristais, raio em feixes e natureza em raízes e folhas.
## Só desenho. Os tamanhos recebidos são os das regras, para o que se vê ser o que fere.

const LONGE := 85.0           ## além disto da câmera não desenha
const TIPOS := ["fogo", "gelo", "raio", "natureza", "vento", "terra", "luz", "sombra"]
## Vento, terra, luz e sombra seguem um molde só: peça que brota, nuvem, cor da nuvem e tombo da peça.
const MOLDE := {
	"vento": {"peca": "funil", "nuvem": "nevoa", "cor": Color(0.72, 0.90, 0.86, 0.45), "largo": 0.9, "tombo": 0.0, "brilho": Color(0.9, 1.0, 0.96)},
	"terra": {"peca": "rocha", "nuvem": "nevoa", "cor": Color(0.38, 0.25, 0.15, 0.85), "largo": 1.5, "tombo": 0.5, "brilho": Color(1.0, 0.8, 0.5)},
	"luz": {"peca": "pilar", "nuvem": "energia", "cor": Color(1.0, 0.80, 0.34, 0.75), "largo": 0.45, "tombo": 0.0, "brilho": Color(1.0, 0.92, 0.6)},
	"sombra": {"peca": "garra", "nuvem": "nevoa", "cor": Color(0.16, 0.06, 0.24, 0.85), "largo": 1.15, "tombo": -0.45, "brilho": Color(0.72, 0.3, 1.0)}}
static var _mats := {}
static var _malhas := {}


static func tipo(m: Dictionary) -> String:
	return m.recipe.element.trim_prefix("element.") if m.has("recipe") else ""


## A mesma magia vista pelo segundo elemento, para desenhar a mistura. Vazio se não houver.
static func _eco(m: Dictionary) -> Dictionary:
	if not m.has("recipe") or m.recipe.get("element2", "") == "" or m.has("eco"):
		return {}
	var r := m.duplicate()
	r.recipe = m.recipe.duplicate()
	r.recipe.element = m.recipe.element2
	r.recipe.erase("element2")
	r.color = Magia.elemento(r).get("color", m.color)
	r.eco = true
	return r


static func _fora(no: Node, pos: Vector3) -> bool:
	if Efeitos.sem_tela() or not no.is_inside_tree():
		return true
	var cam := no.get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(pos) > LONGE


static func _som(no: Node, pos: Vector3, nome: String, vol := 0.0) -> void:
	if Efeitos.sem_tela() or not no.is_inside_tree():
		return
	var m := Node3D.new()
	m.position = pos - Vector3.UP * 1.2
	Efeitos._palco(no).add_child(m)
	Sons.tocar(m, nome, vol)
	m.create_tween().tween_callback(m.queue_free).set_delay(4.0)


## Som de uma magia: o da forma (`forma`, se houver) mais o do elemento em `quando` ("lancar", "impacto" ou "area").
## Na mistura o segundo elemento soa junto, mais baixo, e os pares com som próprio (magma, vapor) entram por cima.
static func som(no: Node, pos: Vector3, m: Dictionary, quando: String, vol := 0.0, forma := "") -> void:
	if m.has("eco"):
		return
	if forma != "":
		_som(no, pos, forma, vol)
	if not m.has("recipe"):
		return
	_som(no, pos, "mg_%s_%s" % [tipo(m), quando], vol)
	var outro: String = String(m.recipe.get("element2", "")).trim_prefix("element.")
	if outro != "" and outro != tipo(m):
		_som(no, pos, "mg_%s_%s" % [outro, quando], vol - 5.0)
		var par: String = Magia.elemento(m).get("blend", "")
		if quando == "impacto" and par != "" and Sons.existe("mg_" + par):
			_som(no, pos, "mg_" + par, vol - 2.0)


# --- Materiais e malhas ---

## Quadrado das partículas que se desfazem: "fogo", "nevoa" ou "energia".
static func nuvem(qual: String) -> Mesh:
	var k := "nuvem_" + qual
	if not _malhas.has(k):
		var q := QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/visual/nuvem_magica.gdshader")
		m.set_shader_parameter("modo", ["fogo", "nevoa", "energia"].find(qual))
		q.material = m
		_malhas[k] = q
	return _malhas[k]


## Marca que a magia deixa no chão por um instante: queimado, geada, arcos ou mato.
static func _mancha(no: Node, pos: Vector3, raio: float, m: Dictionary, dura := 1.4, dir := Vector3.ZERO, arco := 360.0) -> void:
	var chao := _chao(no, pos, raio, m, dir, arco)
	var mat: ShaderMaterial = chao.material_override
	mat.set_shader_parameter("contorno", 0.0)
	Efeitos._palco(no).add_child(chao)
	var tw := chao.create_tween()
	tw.tween_method(func(x: float): mat.set_shader_parameter("forca", x), 0.0, 0.95, 0.08)
	tw.tween_interval(dura * 0.45)
	tw.tween_method(func(x: float): mat.set_shader_parameter("forca", x), 0.95, 0.0, dura * 0.55)
	tw.tween_callback(chao.queue_free)


static func _chao(no: Node, pos: Vector3, raio: float, m: Dictionary, dir := Vector3.ZERO, arco := 360.0) -> MeshInstance3D:
	var chao := MeshInstance3D.new()
	chao.mesh = _disco(no, pos, raio) if arco >= 360.0 else _fatia(no, pos, raio, dir, arco)
	chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/chao_magico.gdshader")
	mat.set_shader_parameter("cor", Color(m.color))
	mat.set_shader_parameter("tipo", TIPOS.find(tipo(m)))
	mat.set_shader_parameter("raio", raio)
	mat.set_shader_parameter("semente", randf() * 30.0)
	mat.set_shader_parameter("forca", 0.0)
	chao.material_override = mat
	return chao


## Fatia do cone, acompanhando o relevo.
static func _fatia(no: Node, pos: Vector3, raio: float, dir: Vector3, arco: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v := func(k: int, i: int) -> void:
		var u := i / 10.0 * 2.0 - 1.0
		var f := k / 6.0
		var p := _pe(no, pos + dir.rotated(Vector3.UP, deg_to_rad(arco / 2.0 * u)) * raio * f)
		p.y = clampf(p.y, pos.y - 1.5, pos.y + 1.5) + 0.06
		var q := Vector2(u * 0.96, f * 1.94 - 0.97)
		q = Vector2(q.x * sqrt(1.0 - q.y * q.y * 0.5), q.y * sqrt(1.0 - q.x * q.x * 0.5))  # quadrado -> círculo
		st.set_uv(q * 0.5 + Vector2(0.5, 0.5))
		st.add_vertex(p)
	for k in 6:
		for i in 10:
			for q in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:
				v.call(q[0], q[1])
	return st.commit()


static func _sombreador(chave: String, caminho: String, cor: Color) -> ShaderMaterial:
	var k := chave + cor.to_html()
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load(caminho)
		m.set_shader_parameter("cor", cor)
		_mats[k] = m
	return _mats[k]


static func _mat_chama(cor: Color) -> ShaderMaterial:
	return _sombreador("chama", "res://scripts/visual/chama.gdshader", cor)


static func _mat_cristal(cor: Color) -> ShaderMaterial:
	return _sombreador("cristal", "res://scripts/visual/cristal.gdshader", cor)


static func _mat_raiz() -> StandardMaterial3D:
	if not _mats.has("raiz"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.85
		_mats.raiz = m
	return _mats.raiz


static func malha(nome: String) -> Mesh:
	if _malhas.has(nome):
		return _malhas[nome]
	var r: Mesh
	match nome:
		"chama":
			var q := QuadMesh.new()
			q.size = Vector2(1, 1)
			q.center_offset = Vector3(0, 0.5, 0)
			r = q
		"cristal":
			r = _prisma()
		"raiz", "garra":
			r = _raiz(nome == "garra")
		"funil":
			var c := CylinderMesh.new()
			c.top_radius = 0.42
			c.bottom_radius = 0.1
			c.height = 1.0
			c.radial_segments = 20
			c.rings = 1
			c.cap_top = false
			c.cap_bottom = false
			var st := SurfaceTool.new()
			st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3.UP * 0.5))
			r = st.commit()
		"rocha":
			r = _rocha()
		"pilar":
			var q := QuadMesh.new()
			q.size = Vector2(1, 1)
			q.center_offset = Vector3(0, 0.5, 0)
			r = q
		"folha":
			r = _folha()
	_malhas[nome] = r
	return r


## Cristal de seis lados, 1 m de altura, com ponta torta.
static func _prisma() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := [[0.0, 0.15], [0.62, 0.17]]
	var ponta := Vector3(0.04, 1.0, -0.03)
	for i in 6:
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		var v := func(ang: float, k: int) -> Vector3:
			return Vector3(cos(ang) * aneis[k][1], aneis[k][0] + (0.08 * sin(ang * 2.0) if k == 1 else 0.0), sin(ang) * aneis[k][1])
		st.set_uv(Vector2(0, i % 2))
		for p in [v.call(a, 0), v.call(a, 1), v.call(b, 1), v.call(a, 0), v.call(b, 1), v.call(b, 0), v.call(a, 1), ponta, v.call(b, 1)]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Raiz curva de 1 m com espinhos, marrom na base e verde na ponta.
static func _raiz(escura := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var eixo := func(t: float) -> Vector3: return Vector3(sin(t * 2.4) * 0.28, t - t * t * 0.18, sin(t * 4.0) * 0.07)
	var pinta := func(t: float) -> Color:
		if escura:
			return Color(0.05, 0.03, 0.07).lerp(Color(0.34, 0.12, 0.5), t * t)
		return Color(0.36, 0.23, 0.12).lerp(Color(0.40, 0.72, 0.22), t)
	var n := 8
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		for k in 6:
			var a := TAU * k / 6.0
			var b := TAU * (k + 1) / 6.0
			var p := func(t: float, ang: float) -> Vector3: return eixo.call(t) + Vector3(cos(ang), 0, sin(ang)) * 0.135 * (1.0 - t * 0.93)
			for par in [[t0, a], [t1, a], [t1, b], [t0, a], [t1, b], [t0, b]]:
				st.set_color(pinta.call(par[0]))
				st.add_vertex(p.call(par[0], par[1]))
		if i > 0 and i < n - 1 and not escura:  # espinho e folha
			var base: Vector3 = eixo.call(t0)
			var dir := Vector3(cos(i * 2.3), 0.35, sin(i * 2.3))
			var lado := dir.cross(Vector3.UP).normalized() * 0.035
			dir = dir * 1.25
			for v in [base - lado, base + dir * 0.2, base + lado, base + lado, base + dir * 0.2, base - lado]:
				st.set_color(Color(0.62, 0.66, 0.34))
				st.add_vertex(v)
			var fd := Vector3(cos(i * 2.3 + 1.6), 0.5, sin(i * 2.3 + 1.6)) * 0.34
			var fl := fd.cross(Vector3.UP).normalized() * 0.1
			for v in [base, base + fd * 0.5 + fl, base + fd, base, base + fd, base + fd * 0.5 - fl, base, base + fd, base + fd * 0.5 + fl, base, base + fd * 0.5 - fl, base + fd]:
				st.set_color(Color(0.46, 0.80, 0.24))
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Lasca de rocha irregular, 1 m de altura, com faces chapadas.
static func _rocha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	var aneis := []
	for k in 3:
		var l := []
		for i in 7:
			var a := TAU * i / 7.0 + sorte.randf_range(-0.2, 0.2)
			var rr: float = [0.24, 0.2, 0.11][k] * sorte.randf_range(0.8, 1.2)
			l.append(Vector3(cos(a) * rr, [0.0, 0.5, 0.86][k] + sorte.randf_range(-0.06, 0.06) * k, sin(a) * rr))
		aneis.append(l)
	var ponta := Vector3(0.05, 1.0, 0.02)
	for k in 3:
		for i in 7:
			var j := (i + 1) % 7
			var tom := Color(0.40, 0.27, 0.17).lerp(Color(0.72, 0.53, 0.34), k / 3.0 + sorte.randf() * 0.3)
			var pts: Array = [aneis[k][i], aneis[k + 1][i], aneis[k + 1][j], aneis[k][i], aneis[k + 1][j], aneis[k][j]] if k < 2 else [aneis[2][i], ponta, aneis[2][j]]
			for v in pts:
				st.set_color(tom)
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _mat_peca(m: Dictionary) -> Material:
	var cor := Color(m.color)
	match tipo(m):
		"fogo": return _mat_chama(cor)
		"gelo", "raio": return _mat_cristal(cor)
		"vento": return _sombreador("vento", "res://scripts/visual/vento.gdshader", cor)
		"luz": return _sombreador("pilar", "res://scripts/visual/pilar_luz.gdshader", cor)
		"sombra":
			if not _mats.has("garra"):
				var g := StandardMaterial3D.new()
				g.vertex_color_use_as_albedo = true
				g.vertex_color_is_srgb = true
				g.roughness = 0.35
				g.rim_enabled = true
				g.rim = 1.0
				g.emission_enabled = true
				g.emission = Color(0.36, 0.08, 0.6)
				g.emission_energy_multiplier = 0.55
				_mats.garra = g
			return _mats.garra
	return _mat_raiz()


static func _nome_peca(m: Dictionary) -> String:
	return {"fogo": "chama", "gelo": "cristal", "raio": "cristal", "natureza": "raiz"}.get(tipo(m), MOLDE.get(tipo(m), {}).get("peca", "chama"))


## Nuvem, centelhas e, na terra, pedaços de pedra: o estouro dos elementos de molde.
static func _estouro_molde(no: Node, pos: Vector3, raio: float, m: Dictionary, op := {}) -> void:
	var x: Dictionary = MOLDE[tipo(m)]
	Efeitos.rajada(no, pos, {"malha": nuvem(x.nuvem), "n": 26, "cor": x.cor, "vel": raio * 2.8, "tam": raio * 1.0, "grav": -0.6, "vida": 0.75, "freio": 4.0, "tam_ini": 0.45, "tam_fim": 1.0}.merged(op, true))
	Efeitos.rajada(no, pos, {"n": 24, "cor": x.brilho, "vel": raio * 4.0, "tam": 0.11, "grav": 4.0 if tipo(m) == "terra" else -1.0, "vida": 0.7}.merged(op, true).merged({"malha": Efeitos._malha(true), "cor": x.brilho, "tam": 0.11}, true))
	if tipo(m) == "terra":
		Efeitos.rajada(no, pos, {"n": 16, "vel": raio * 3.4, "tam": 0.4, "grav": 12.0, "vida": 0.8, "tam_fim": 0.8, "freio": 0.0}.merged(op, true).merged({"malha": _pedrinha(), "cor": Color.WHITE, "tam": 0.4, "grav": 12.0}, true))


static func _pedrinha() -> Mesh:
	if not _malhas.has("pedrinha"):
		var r: ArrayMesh = malha("rocha").duplicate()
		r.surface_set_material(0, _mat_raiz())
		_malhas.pedrinha = r
	return _malhas.pedrinha


static func _folha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, -0.5), Vector3(0.2, 0.06, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5), Vector3(0, 0, 0.5), Vector3(-0.2, 0.06, 0)]:
		st.add_vertex(v)
	st.generate_normals()
	var r := st.commit()
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	r.surface_set_material(0, m)
	return r


## Várias cópias de uma malha num desenho só.
static func _varias(nome: String, mat: Material, ts: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malha(nome)
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
	var r := MultiMeshInstance3D.new()
	r.multimesh = mm
	r.material_override = mat
	if nome == "chama":
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return r


static func _em_pe(p: Vector3, alto: float, largo: float, tombo := 0.0) -> Transform3D:
	var b := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, randf_range(-tombo, tombo))
	return Transform3D(b.scaled_local(Vector3(largo, alto, largo)), p)


## Emissor contínuo, para áreas, rastros e corpos em chamas. `op.malha`: nuvem, brasa ou folha.
static func emissor(op: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = malha("folha") if op.get("folha", false) else nuvem(op.nuvem) if op.has("nuvem") else Efeitos._malha(op.get("aditiva", true))
	p.amount = op.n
	p.lifetime = op.get("vida", 0.8)
	p.local_coords = false
	p.direction = op.get("dir", Vector3.UP)
	p.spread = op.get("abertura", 30.0)
	p.initial_velocity_min = op.get("vel", 1.0) * 0.4
	p.initial_velocity_max = op.get("vel", 1.0)
	p.gravity = Vector3.UP * op.get("sobe", 0.0)
	if op.has("caixa"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = op.caixa
	else:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = op.get("raio", 0.2)
	var tam: float = op.get("tam", 0.2)
	p.scale_amount_min = tam * 0.5
	p.scale_amount_max = tam
	if op.get("folha", false):
		p.angular_velocity_min = -260
		p.angular_velocity_max = 260
		p.particle_flag_rotate_y = true
		p.angle_max = 360
	var g := Gradient.new()
	var c: Color = op.cor
	g.set_color(0, c)
	g.set_color(1, Color(c, 0.0 if not op.get("folha", false) else 1.0))
	p.color_ramp = g
	var curva := Curve.new()
	curva.add_point(Vector2(0, op.get("tam_ini", 1.0)))
	curva.add_point(Vector2(1, op.get("tam_fim", 0.0)))
	p.scale_amount_curve = curva
	return p


static func _folhas(no: Node, pos: Vector3, n: int, vel: float, dir := Vector3.UP, abertura := 180.0, vida := 0.9) -> void:
	var p := emissor({"folha": true, "n": n, "vida": vida, "cor": Color(0.36, 0.66, 0.2), "vel": vel, "dir": dir, "abertura": abertura, "sobe": -2.5, "tam": 0.34, "raio": 0.3, "tam_fim": 0.3})
	p.one_shot = true
	p.explosiveness = 0.92
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.position = pos
	p.finished.connect(p.queue_free)
	Efeitos._palco(no).add_child(p)


static func _raios(no: Node, linhas: Array, cor: Color, vida := 0.22, largura := 0.07) -> Relampago:
	var r := Relampago.new()
	r.linhas = linhas
	r.cor = cor
	r.vida = vida
	r.largura = largura
	Efeitos._palco(no).add_child(r)
	return r


## Grupo de peças que brota do chão, fica um instante e some.
static func _brotar(no: Node, peca: Node3D, fica: float, pos := Vector3.ZERO) -> void:
	peca.position = pos
	peca.scale = Vector3(1, 0.02, 1)
	Efeitos._palco(no).add_child(peca)
	var tw := peca.create_tween()
	tw.tween_property(peca, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(fica)
	tw.tween_property(peca, "scale", Vector3(1, 0.01, 1), 0.28).set_ease(Tween.EASE_IN)
	tw.tween_callback(peca.queue_free)


static func _cor_neve(a := 0.4) -> Color:
	return Color(0.82, 0.94, 1.0, a)


# --- Projétil ---

static func projetil(m: Dictionary) -> Node3D:
	var n := Node3D.new()
	var cor := Color(m.color)
	var tam: float = 0.75 + m.projectile.radius_m * 1.6
	match tipo(m):
		"fogo":
			n.add_child(_bola(0.2 * tam, Color(1.0, 0.8, 0.42) * 1.7))
			n.add_child(emissor({"nuvem": "fogo", "n": 44, "vida": 0.5, "cor": Color.WHITE, "vel": 1.1, "abertura": 180.0, "tam": 1.15 * tam, "raio": 0.1, "sobe": 1.8, "tam_ini": 0.9, "tam_fim": 0.75}))
			n.add_child(emissor({"n": 16, "vida": 0.6, "cor": Color(1.0, 0.66, 0.25), "vel": 2.2, "abertura": 180.0, "tam": 0.1, "sobe": -3.0}))
		"gelo":
			var c := _varias("cristal", _mat_cristal(cor), [Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled_local(Vector3(1.0, 1.25, 1.0) * tam), Vector3(0, 0, 0.6 * tam)),
				Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 0.5).scaled_local(Vector3(0.6, 0.6, 0.6) * tam), Vector3(0, -0.1, 0.65 * tam)), Transform3D(Basis(Vector3.RIGHT, -PI / 2 - 0.5).scaled_local(Vector3(0.6, 0.55, 0.6) * tam), Vector3(0.05, 0.1, 0.65 * tam))])
			n.add_child(c)
			c.ready.connect(func(): c.create_tween().set_loops().tween_property(c, "rotation:z", TAU, 0.6).as_relative())
			n.add_child(emissor({"nuvem": "nevoa", "n": 24, "vida": 0.6, "cor": _cor_neve(0.75), "vel": 0.5, "abertura": 180.0, "tam": 0.8 * tam, "tam_ini": 0.5, "tam_fim": 1.0}))
			n.add_child(emissor({"n": 12, "vida": 0.6, "cor": Color(0.8, 0.95, 1.0), "vel": 0.8, "abertura": 180.0, "tam": 0.1, "sobe": -1.5}))
		"raio":
			n.add_child(_bola(0.17 * tam, cor.lerp(Color.WHITE, 0.7) * 1.8))
			n.add_child(_bola(0.34 * tam, Color(cor, 0.32)))
			var r := Relampago.new()
			r.cor = cor
			r.vida = INF
			r.largura = 0.035
			r.sortear = func() -> Array:
				var o := n.global_position
				var l := []
				for i in 4:
					l.append([o, o + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(0.4, 0.85) * tam])
				return l
			n.add_child(r)
			n.add_child(emissor({"nuvem": "energia", "n": 26, "vida": 0.4, "cor": Color(cor.r * 0.75, cor.g * 0.6, cor.b, 0.8), "vel": 0.7, "abertura": 180.0, "tam": 0.75 * tam}))
		"natureza":
			n.add_child(_bola(0.17 * tam, Color(0.78, 1.0, 0.5) * 1.4))
			n.add_child(_bola(0.31 * tam, Color(cor, 0.35)))
			var ts := []
			for i in 5:
				ts.append(Transform3D(Basis(Vector3.FORWARD, TAU * i / 5.0) * Basis(Vector3.RIGHT, -PI / 2).scaled_local(Vector3(0.6, 0.55, 0.6) * tam), Vector3(0, 0, 0.3)))
			var c := _varias("raiz", _mat_raiz(), ts)
			n.add_child(c)
			c.ready.connect(func(): c.create_tween().set_loops().tween_property(c, "rotation:z", -TAU, 0.8).as_relative())
			n.add_child(emissor({"folha": true, "n": 26, "vida": 0.7, "cor": Color(0.42, 0.72, 0.22), "vel": 1.2, "abertura": 180.0, "tam": 0.36, "sobe": -2.0, "tam_fim": 0.2}))
			n.add_child(emissor({"nuvem": "energia", "n": 18, "vida": 0.4, "cor": Color(cor, 0.7), "vel": 0.5, "abertura": 180.0, "tam": 0.7 * tam}))
		"vento":
			var c := _varias("funil", _mat_peca(m), [Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(1.1, 1.5, 1.1) * tam), Vector3(0, 0, -0.5 * tam)), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(0.7, 1.9, 0.7) * tam), Vector3(0, 0, -0.4 * tam))])
			n.add_child(c)
			n.add_child(emissor({"nuvem": "nevoa", "n": 20, "vida": 0.5, "cor": MOLDE.vento.cor, "vel": 0.6, "abertura": 180.0, "tam": 0.8 * tam}))
		"terra":
			var c := _varias("rocha", _mat_raiz(), [Transform3D(Basis.from_scale(Vector3(1.9, 0.85, 1.9) * tam), Vector3(0, -0.4 * tam, 0)), Transform3D(Basis(Vector3.RIGHT, PI).scaled_local(Vector3(1.9, 0.6, 1.9) * tam), Vector3(0, 0.02, 0))])
			n.add_child(c)
			c.ready.connect(func(): c.create_tween().set_loops().tween_property(c, "rotation:x", -TAU, 0.9).as_relative())
			n.add_child(emissor({"nuvem": "nevoa", "n": 22, "vida": 0.6, "cor": MOLDE.terra.cor, "vel": 0.6, "abertura": 180.0, "tam": 0.8 * tam, "tam_ini": 0.5, "tam_fim": 1.0}))
		"luz":
			n.add_child(_bola(0.17 * tam, Color(1.0, 0.96, 0.75) * 1.9))
			n.add_child(_bola(0.36 * tam, Color(cor, 0.4)))
			n.add_child(Efeitos._cauda(Color(cor, 0.75), 2.4, 0.16 * tam))
			n.add_child(emissor({"n": 26, "vida": 0.6, "cor": MOLDE.luz.brilho, "vel": 1.2, "abertura": 180.0, "tam": 0.14}))
			n.add_child(emissor({"nuvem": "energia", "n": 18, "vida": 0.35, "cor": MOLDE.luz.cor, "vel": 0.5, "abertura": 180.0, "tam": 0.7 * tam}))
		"sombra":
			n.add_child(_bola(0.2 * tam, Color(0.05, 0.02, 0.08)))
			n.add_child(_bola(0.3 * tam, Color(0.6, 0.2, 1.0, 0.45)))
			n.add_child(emissor({"nuvem": "nevoa", "n": 36, "vida": 0.6, "cor": MOLDE.sombra.cor, "vel": 0.8, "abertura": 180.0, "tam": 0.95 * tam, "raio": 0.1}))
			n.add_child(emissor({"n": 12, "vida": 0.5, "cor": MOLDE.sombra.brilho, "vel": 1.0, "abertura": 180.0, "tam": 0.1}))
	var m2 := _eco(m)
	if not m2.is_empty():  # mistura: o segundo elemento vai junto, menor
		var eco := projetil(m2)
		eco.scale = Vector3.ONE * 0.6
		eco.position = Vector3(0, 0.12, 0.25)
		n.add_child(eco)
	n.add_child(Efeitos.luz_fixa(cor, 5.5, 2.2))   # o projétil ilumina por onde passa
	return n


static func _bola(raio: float, cor: Color) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = raio
	e.height = raio * 2.0
	e.radial_segments = 16
	e.rings = 8
	b.mesh = e
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k := "bola" + cor.to_html()
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cor
		if cor.a < 0.99:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mats[k] = m
	b.material_override = _mats[k]
	return b


# --- Explosão ---

static func impacto(no: Node, pos: Vector3, raio: float, m: Dictionary) -> void:
	if _fora(no, pos):
		return
	var cor := Color(m.color)
	var pe := _pe(no, pos)
	Efeitos._plano(no, preload("res://scripts/visual/clarao.gdshader"), pos, raio * 2.4, 0.32, cor, false, 0.0)
	Efeitos.luz(no, pos + Vector3.UP * 0.3, cor, 4.0 + raio * 2.5, 2.5 + minf(raio, 3.0), 0.4)
	if raio > 1.0:
		_mancha(no, pe, raio, m)
		Efeitos.distorcao(no, pos, raio * 3.0, 0.4, 0.9 if tipo(m) != "sombra" else 1.5)
	match tipo(m):
		"fogo":
			Efeitos.rajada(no, pos, {"malha": nuvem("fogo"), "n": 30, "vel": raio * 3.4, "tam": raio * 1.15, "grav": -3.0, "vida": 0.85, "freio": 5.0, "tam_ini": 0.45, "tam_fim": 1.0, "raio": raio * 0.2})
			Efeitos.rajada(no, pos, {"n": 22, "cor": Color(1.0, 0.72, 0.3), "vel": raio * 4.5, "tam": 0.11, "grav": 7.0, "vida": 0.8})
			_brotar(no, _varias("chama", _mat_chama(cor), _roda(no, pe, raio * 0.6, 7, 0.9, 1.5, 0.9)), 0.35)
		"gelo":
			_brotar(no, _varias("cristal", _mat_cristal(cor), _roda(no, pe, raio * 0.55, 9, 0.5, 1.15, 1.2, 0.6)), 0.55)
			Efeitos.rajada(no, pos, {"malha": nuvem("nevoa"), "n": 18, "cor": _cor_neve(0.85), "vel": raio * 2.4, "tam": raio * 1.2, "grav": -0.3, "vida": 0.7, "tam_ini": 0.4, "tam_fim": 1.0, "freio": 5.0})
			Efeitos.rajada(no, pos, {"n": 26, "cor": Color(0.85, 0.97, 1.0), "vel": raio * 4.0, "tam": 0.1, "grav": 8.0, "vida": 0.6})
		"raio":
			var l := []
			for i in 7:
				var a := TAU * i / 7.0 + randf() * 0.6
				l.append([pos, pe + Vector3(cos(a), 0.05, sin(a)) * raio * randf_range(0.7, 1.0)])
			_raios(no, l, cor, 0.28)
			if raio > 1.5:
				_raios(no, [[pos + Vector3(randf_range(-2, 2), 12, randf_range(-2, 2)), pe]], cor, 0.2, 0.16)
			Efeitos.rajada(no, pos, {"n": 24, "cor": cor.lerp(Color.WHITE, 0.4), "vel": raio * 5.0, "tam": 0.1, "grav": 2.0, "vida": 0.35})
			Efeitos.rajada(no, pos, {"malha": nuvem("energia"), "n": 14, "cor": Color(cor.r * 0.75, cor.g * 0.6, cor.b, 0.8), "vel": raio * 2.2, "tam": raio * 0.9, "grav": 0.0, "vida": 0.35, "freio": 4.0})
		"natureza":
			_brotar(no, _varias("raiz", _mat_raiz(), _roda(no, pe, raio * 0.5, 8, 0.7, 1.3, 1.1, 0.5)), 0.6)
			_folhas(no, pos, 40, raio * 3.5)
			Efeitos.rajada(no, pos, {"malha": nuvem("energia"), "n": 16, "cor": Color(cor, 0.75), "vel": raio * 2.0, "tam": raio * 0.8, "grav": -0.8, "vida": 0.55, "tam_ini": 0.5, "tam_fim": 1.0, "freio": 4.0})
		_:
			var x: Dictionary = MOLDE[tipo(m)]
			var ts := _roda(no, pe, raio * 0.55, 8, 0.6, 1.3, x.largo, x.tombo)
			if tipo(m) == "vento":
				ts = [_em_pe(pe, raio * 1.4, raio * 1.6), _em_pe(pe, raio * 0.9, raio * 2.3)]
			elif tipo(m) == "luz":
				ts = [_em_pe(pe, raio * 3.4, raio * 0.8)] + _roda(no, pe, raio * 0.6, 6, 1.0, 2.2, 0.28)
			_brotar(no, _varias(x.peca, _mat_peca(m), ts), 0.45)
			_estouro_molde(no, pos, raio, m)
	som(no, pos, m, "impacto", 0.0 if raio > 1.0 else -7.0)
	var m2 := _eco(m)
	if not m2.is_empty():
		impacto(no, pos, raio * 0.7, m2)


static func _pe(no: Node, pos: Vector3) -> Vector3:
	return CampoMagico.chao_em(no.get_viewport().world_3d, pos) if no.get_viewport().world_3d else Vector3(pos.x, 0, pos.z)


## Peças em roda (com uma no meio), assentadas no chão.
static func _roda(no: Node, pe: Vector3, raio: float, n: int, mn: float, mx: float, largo: float, tombo := 0.0) -> Array:
	var ts := [_em_pe(pe, mx, largo * mx, tombo * 0.3)]
	for i in n:
		var a := TAU * i / n + randf_range(-0.25, 0.25)
		var fora := Vector3(cos(a), 0, sin(a))
		var p := _pe(no, pe + fora * raio * randf_range(0.75, 1.15))
		var alto := randf_range(mn, mx)
		var b := Basis(Vector3.UP.cross(fora).normalized(), tombo) * Basis(Vector3.UP, randf() * TAU)
		ts.append(Transform3D(b.scaled_local(Vector3(largo * alto, alto, largo * alto)), p - Vector3.UP * 0.05))
	return ts


# --- Onda em volta ---

static func onda(no: Node, pos: Vector3, raio: float, m: Dictionary) -> void:
	if _fora(no, pos):
		return
	var cor := Color(m.color)
	Efeitos._plano(no, preload("res://scripts/visual/pulso.gdshader"), pos + Vector3.UP * 0.14, raio * 2.0, 0.5, cor, true)
	Efeitos._plano(no, preload("res://scripts/visual/clarao.gdshader"), pos + Vector3.UP, raio, 0.3, cor, false, 0.0)
	Efeitos.luz(no, pos + Vector3.UP, cor, 4.0 + raio * 1.6, 4.5, 0.5)
	Efeitos.distorcao(no, pos + Vector3.UP * 0.8, raio * 2.4, 0.5)
	_mancha(no, pos, raio, m, 1.5)
	var palco := Efeitos._palco(no)
	for k in 3:  # três anéis que saem um depois do outro
		var r := raio * (k + 1) / 3.0 * 0.94
		var n := int(5 + r * 3.0)
		match tipo(m):
			"raio":
				pass
			"vento":
				var t := [_em_pe(pos, 0.9 + 0.2 * k, r * 2.1)]
				palco.create_tween().tween_callback(func(): _brotar(no, _varias("funil", _mat_peca(m), t), 0.2)).set_delay(0.08 * k)
			_:
				var nome := _nome_peca(m)
				var mat := _mat_peca(m)
				var x: Dictionary = MOLDE.get(tipo(m), {})
				var ts := _roda(no, pos, r, n, 0.6, 1.1 + 0.15 * k, x.get("largo", 1.1 if nome != "raiz" else 0.9), x.get("tombo", 0.0 if nome == "chama" else 0.55))
				ts.remove_at(0)
				palco.create_tween().tween_callback(func(): _brotar(no, _varias(nome, mat, ts), 0.22)).set_delay(0.07 * k)
	match tipo(m):
		"fogo":
			Efeitos.rajada(no, pos + Vector3.UP * 0.5, {"malha": nuvem("fogo"), "n": 40, "vel": raio * 3.0, "tam": 1.5, "grav": -1.5, "vida": 0.75, "abertura": 88.0, "freio": 4.0, "tam_ini": 0.4, "tam_fim": 1.0})
			Efeitos.rajada(no, pos + Vector3.UP * 0.4, {"n": 30, "cor": Color(1.0, 0.7, 0.3), "vel": raio * 3.0, "tam": 0.12, "grav": 3.0, "vida": 0.6, "abertura": 85.0})
		"gelo":
			Efeitos.rajada(no, pos + Vector3.UP * 0.4, {"malha": nuvem("nevoa"), "n": 26, "cor": _cor_neve(0.8), "vel": raio * 2.6, "tam": 1.6, "grav": 0.5, "vida": 0.7, "abertura": 88.0, "tam_ini": 0.4, "tam_fim": 1.0})
		"raio":
			var l := []
			for i in 10:
				var a := TAU * i / 10.0
				l.append([pos + Vector3.UP * 0.9, pos + Vector3(cos(a), 0.06, sin(a)) * raio])
			_raios(no, l, cor, 0.34, 0.06)
		"natureza":
			_folhas(no, pos + Vector3.UP * 0.6, 60, raio * 2.4, Vector3.UP, 88.0)
		_:
			_estouro_molde(no, pos + Vector3.UP * 0.4, raio, m, {"n": 34, "tam": 1.5, "abertura": 88.0})
	var m2 := _eco(m)
	if not m2.is_empty():
		onda(no, pos, raio * 0.72, m2)
		return
	som(no, pos, m, "impacto", 0.0, "fm_pulso")


# --- Cone ---

static func cone(no: Node, de: Vector3, dir: Vector3, alcance: float, arco: float, m: Dictionary) -> void:
	if _fora(no, de):
		return
	var cor := Color(m.color)
	var meio := arco / 2.0
	var pe := _pe(no, de)
	Efeitos.luz(no, de + dir * alcance * 0.45 + Vector3.UP * 0.3, cor, alcance * 1.3 + 2.0, 4.0, 0.5)
	_mancha(no, pe, alcance, m, 1.5, dir, arco)
	match tipo(m):
		"fogo":
			Efeitos.rajada(no, de, {"malha": nuvem("fogo"), "n": 90, "dir": dir, "abertura": meio * 0.85, "vel": alcance * 2.5, "tam": 1.9, "grav": -2.0, "vida": 0.8, "freio": alcance * 0.5, "tam_ini": 0.2, "tam_fim": 1.0, "explosao": 0.65})
			Efeitos.rajada(no, de, {"n": 20, "cor": Color(1.0, 0.85, 0.5), "dir": dir, "abertura": meio * 0.8, "vel": alcance * 2.8, "tam": 0.12, "grav": 3.0, "vida": 0.6, "explosao": 0.5})
			_brotar(no, _varias("chama", _mat_chama(cor), _leque(no, pe, dir, alcance, meio, 12, 0.6, 1.4, 1.0, 0.0)), 0.3)
		"gelo":
			Efeitos.rajada(no, de, {"malha": nuvem("nevoa"), "n": 55, "cor": _cor_neve(0.8), "dir": dir, "abertura": meio * 0.9, "vel": alcance * 2.6, "tam": 1.8, "grav": 0.0, "vida": 0.75, "freio": alcance * 0.5, "tam_ini": 0.25, "tam_fim": 1.0, "explosao": 0.6})
			Efeitos.rajada(no, de, {"n": 30, "cor": Color(0.85, 0.97, 1.0), "dir": dir, "abertura": meio, "vel": alcance * 3.0, "tam": 0.1, "grav": 2.0, "vida": 0.5, "explosao": 0.6})
			_brotar(no, _varias("cristal", _mat_cristal(cor), _leque(no, pe, dir, alcance, meio, 18, 0.45, 1.3, 1.2, 0.6)), 0.5)
		"raio":
			var r := _raios(no, [], cor, 0.4, 0.06)
			r.largura = 0.05
			r.sortear = func() -> Array:
				var l := []
				for i in 6:
					var d := dir.rotated(Vector3.UP, deg_to_rad(randf_range(-meio, meio)))
					l.append([de, pe + d * alcance * randf_range(0.75, 1.0) + Vector3.UP * randf_range(0.05, 1.6)])
				return l
			Efeitos.rajada(no, de, {"n": 24, "cor": cor.lerp(Color.WHITE, 0.4), "dir": dir, "abertura": meio, "vel": alcance * 3.0, "tam": 0.1, "grav": 0.0, "vida": 0.35})
		"natureza":
			_folhas(no, de, 90, alcance * 2.6, dir, meio, 0.9)
			Efeitos.rajada(no, de, {"malha": nuvem("energia"), "n": 26, "cor": Color(cor, 0.5), "dir": dir, "abertura": meio, "vel": alcance * 2.4, "tam": 1.3, "grav": 0.0, "vida": 0.5, "tam_ini": 0.3, "tam_fim": 1.0})
			_brotar(no, _varias("raiz", _mat_raiz(), _leque(no, pe, dir, alcance, meio, 20, 0.7, 1.4, 1.1, 0.7)), 0.5)
		_:
			var x: Dictionary = MOLDE[tipo(m)]
			_estouro_molde(no, de, alcance * 0.5, m, {"n": 60, "dir": dir, "abertura": meio * 0.9, "vel": alcance * 2.5, "tam": 1.7, "grav": 0.0, "vida": 0.7, "freio": alcance * 0.5, "tam_ini": 0.25, "explosao": 0.65})
			if tipo(m) == "vento":
				var ts := []
				for i in 3:
					var d := dir.rotated(Vector3.UP, deg_to_rad((i - 1) * meio * 0.55))
					ts.append(Transform3D(Basis(Quaternion(Vector3.UP, d)).scaled_local(Vector3(2.4, alcance * 0.95, 2.4)), de))
				var f := _varias("funil", _mat_peca(m), ts)
				Efeitos._palco(no).add_child(f)
				f.create_tween().tween_callback(f.queue_free).set_delay(0.45)
			else:
				_brotar(no, _varias(x.peca, _mat_peca(m), _leque(no, pe, dir, alcance, meio, 18, 0.6, 1.5 if tipo(m) != "luz" else 2.4, x.largo, absf(x.tombo))), 0.45)
	var m2 := _eco(m)
	if not m2.is_empty():
		cone(no, de, dir, alcance * 0.75, arco * 0.7, m2)
		return
	som(no, de, m, "lancar", 0.0, "fm_cone")


## Peças espalhadas num leque, maiores ao longe e tombadas para a frente.
static func _leque(no: Node, pe: Vector3, dir: Vector3, alcance: float, meio: float, n: int, mn: float, mx: float, largo: float, tombo: float) -> Array:
	var ts := []
	for i in n:
		var f := sqrt((i + 0.7) / n)
		var d := dir.rotated(Vector3.UP, deg_to_rad(randf_range(-meio, meio) * 0.92))
		var p := _pe(no, pe + d * alcance * f * 0.95)
		if absf(p.y - pe.y) > 1.5:
			continue
		var alto := lerpf(mn, mx, f) * randf_range(0.8, 1.15)
		var b := Basis(Vector3.UP.cross(d).normalized(), tombo) * Basis(Vector3.UP, randf() * TAU)
		ts.append(Transform3D(b.scaled_local(Vector3(largo * alto, alto, largo * alto)), p - Vector3.UP * 0.05))
	return ts


# --- Área no chão ---

static func zona(no: Node, pos: Vector3, raio: float, dura: float, m: Dictionary) -> Node3D:
	if Efeitos.sem_tela():
		return null
	var n := Node3D.new()
	Efeitos._palco(no).add_child(n)
	if _fora(no, pos):
		return n
	var cor := Color(m.color)
	var chao := _chao(no, pos, raio, m)
	var mat: ShaderMaterial = chao.material_override
	var brilho := Efeitos.luz_fixa(cor, raio * 1.7 + 2.0, 0.0)   # a área acende devagar e ilumina quem está dentro
	brilho.position = pos + Vector3.UP * 1.3
	n.add_child(brilho)
	brilho.create_tween().tween_property(brilho, "light_energy", 1.8, 0.35)
	n.add_child(chao)
	n.set_meta("mat", mat)
	n.create_tween().tween_method(func(x: float): mat.set_shader_parameter("forca", x), 0.0, 1.0, 0.25)
	var pecas: MultiMeshInstance3D
	match tipo(m):
		"fogo":
			pecas = _varias("chama", _mat_chama(cor), _espalhar(no, pos, raio * 0.9, int(raio * raio * 2.6) + 4, 0.8, 1.7, 0.95))
			_por(n, emissor({"n": 22, "vida": 1.3, "cor": Color(1.0, 0.62, 0.22), "vel": 1.8, "abertura": 25.0, "sobe": 0.6, "tam": 0.1, "caixa": Vector3(raio * 0.7, 0.1, raio * 0.7)}), pos)
			_por(n, emissor({"nuvem": "fogo", "n": 16, "vida": 1.1, "cor": Color(1, 1, 1, 0.8), "vel": 1.8, "abertura": 15.0, "tam": 1.4, "tam_ini": 0.4, "tam_fim": 1.0, "caixa": Vector3(raio * 0.6, 0.1, raio * 0.6)}), pos + Vector3.UP * 0.5)
		"gelo":
			var ts := _roda(no, pos, raio * 0.88, int(raio * 5.0), 0.35, 0.95, 1.15, 0.45)
			ts.remove_at(0)
			ts.append_array(_espalhar(no, pos, raio * 0.7, int(raio * 2.0), 0.2, 0.5, 1.3, 0.4))
			pecas = _varias("cristal", _mat_cristal(cor), ts)
			_por(n, emissor({"nuvem": "nevoa", "n": 20, "vida": 1.8, "cor": _cor_neve(0.5), "vel": 0.5, "abertura": 80.0, "tam": 1.7, "tam_ini": 0.4, "tam_fim": 1.0, "caixa": Vector3(raio * 0.7, 0.05, raio * 0.7)}), pos + Vector3.UP * 0.3)
			_por(n, emissor({"n": 14, "vida": 1.4, "cor": Color(0.85, 0.97, 1.0), "vel": 0.6, "abertura": 60.0, "tam": 0.07, "caixa": Vector3(raio * 0.8, 0.6, raio * 0.8)}), pos + Vector3.UP * 0.6)
		"raio":
			var r := Relampago.new()
			r.cor = cor
			r.vida = dura + 0.1
			r.largura = 0.045
			r.sortear = func() -> Array:
				var l := []
				for i in 3:
					var a := randf() * TAU
					var p := pos + Vector3(cos(a), 0, sin(a)) * raio * sqrt(randf())
					l.append([p + Vector3.UP * 0.1, p + Vector3(randf_range(-1.3, 1.3), randf_range(0.2, 1.2), randf_range(-1.3, 1.3))])
				return l
			n.add_child(r)
			_por(n, emissor({"n": 20, "vida": 0.6, "cor": cor.lerp(Color.WHITE, 0.4), "vel": 2.4, "abertura": 50.0, "tam": 0.08, "caixa": Vector3(raio * 0.7, 0.05, raio * 0.7)}), pos)
		"natureza":
			var ts := _roda(no, pos, raio * 0.86, int(raio * 5.0), 0.6, 1.15, 1.0, -0.45)
			ts.remove_at(0)
			pecas = _varias("raiz", _mat_raiz(), ts)
			for i in int(raio * 2.5):
				var a := randf() * TAU
				var p := _pe(no, pos + Vector3(cos(a), 0, sin(a)) * raio * 0.75 * sqrt(randf()))
				var f: Node3D = (load("res://assets/electus/campo/flor_%s.glb" % ["a", "b", "c"][i % 3]) as PackedScene).instantiate()
				f.position = p
				f.rotation.y = a
				f.scale = Vector3.ONE * 0.01
				n.add_child(f)
				f.create_tween().tween_property(f, "scale", Vector3.ONE * randf_range(0.9, 1.4), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(randf() * 0.3)
			_por(n, emissor({"folha": true, "n": 12, "vida": 1.6, "cor": Color(0.42, 0.72, 0.22), "vel": 1.2, "abertura": 40.0, "tam": 0.24, "tam_fim": 0.2, "caixa": Vector3(raio * 0.7, 0.1, raio * 0.7)}), pos + Vector3.UP * 0.2)
			_por(n, emissor({"n": 12, "vida": 1.6, "cor": Color(0.75, 1.0, 0.4), "vel": 0.8, "abertura": 30.0, "tam": 0.1, "caixa": Vector3(raio * 0.7, 0.2, raio * 0.7)}), pos + Vector3.UP * 0.3)
		_:
			var x: Dictionary = MOLDE[tipo(m)]
			var ts := []
			match tipo(m):
				"vento":
					ts = [_em_pe(pos, raio * 1.5, raio * 2.0), _em_pe(pos, raio * 1.15, raio * 1.2), _em_pe(pos, raio * 0.4, raio * 2.6)]
				"luz":
					ts = _roda(no, pos, raio * 0.9, int(raio * 4.0), 1.2, 2.2, 0.22)
					ts[0] = _em_pe(pos, 4.5, raio * 0.8)
				_:
					ts = _roda(no, pos, raio * 0.88, int(raio * 5.0), 0.5, 1.15, x.largo, x.tombo)
					ts.remove_at(0)
					ts.append_array(_espalhar(no, pos, raio * 0.65, int(raio * 2.0), 0.25, 0.6, x.largo, 0.5))
			pecas = _varias(x.peca, _mat_peca(m), ts)
			_por(n, emissor({"nuvem": x.nuvem, "n": 22, "vida": 1.5, "cor": Color(x.cor, x.cor.a * 0.65), "vel": 0.7, "abertura": 60.0, "tam": 1.5, "tam_ini": 0.4, "tam_fim": 1.0, "caixa": Vector3(raio * 0.7, 0.1, raio * 0.7)}), pos + Vector3.UP * 0.3)
			_por(n, emissor({"n": 16, "vida": 1.3, "cor": x.brilho, "vel": 1.4, "abertura": 25.0, "tam": 0.1, "caixa": Vector3(raio * 0.75, 0.1, raio * 0.75)}), pos + Vector3.UP * 0.1)
	if pecas:
		n.add_child(pecas)
		_crescer(pecas, pos)
	som(no, pos, m, "area", 0.0, "fm_area")
	return n


static func _por(n: Node3D, p: CPUParticles3D, pos: Vector3) -> void:
	p.position = pos
	n.add_child(p)


## As peças têm posição do mundo: cresce em altura a partir do chão da área.
static func _crescer(p: Node3D, pos: Vector3, s := 0.3) -> void:
	var f := func(x: float):
		p.scale.y = x
		p.position.y = pos.y * (1.0 - x)
	f.call(0.01)
	p.create_tween().tween_method(f, 0.01, 1.0, s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _espalhar(no: Node, pos: Vector3, raio: float, n: int, mn: float, mx: float, largo: float, tombo := 0.0) -> Array:
	var ts := []
	for i in n:
		# Espiral do girassol: cobre a área por igual.
		var a := i * 2.39996
		var p := _pe(no, pos + Vector3(cos(a), 0, sin(a)) * raio * sqrt((i + 0.5) / n))
		var alto := randf_range(mn, mx)
		ts.append(_em_pe(p - Vector3.UP * 0.04, alto, largo * alto, tombo))
	return ts


## Disco que acompanha o relevo.
static func _disco(no: Node, pos: Vector3, raio: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gomos := 24
	var aneis := 4
	var v := func(k: int, i: int) -> void:
		var a := TAU * (i % gomos) / gomos
		var d := Vector3(cos(a), 0, sin(a)) * raio * k / aneis
		var p := _pe(no, pos + d)
		p.y = clampf(p.y, pos.y - 1.5, pos.y + 1.5) + 0.07
		st.set_uv(Vector2(d.x, d.z) / raio * 0.5 + Vector2(0.5, 0.5))
		st.add_vertex(p)
	for k in aneis:
		for i in gomos:
			for q in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:
				v.call(q[0], q[1])
	return st.commit()


static func tique(no: Node, pos: Vector3, raio: float, m: Dictionary) -> void:
	var m2 := _eco(m)
	if not m2.is_empty() and not _fora(no, pos):  # área misturada: o segundo elemento estoura a cada tique
		var q := randf() * TAU
		impacto(no, pos + Vector3(cos(q), 0.3, sin(q)) * raio * 0.6 * sqrt(randf()), 0.8, m2)
	if not _fora(no, pos) and randf() < 0.4:
		som(no, pos, m, "area", -5.0)
	if tipo(m) != "raio" or _fora(no, pos):
		return
	var a := randf() * TAU
	var p := pos + Vector3(cos(a), 0, sin(a)) * raio * 0.8 * sqrt(randf())
	_raios(no, [[p + Vector3(randf_range(-1, 1), 9, randf_range(-1, 1)), p]], Color(m.color), 0.16, 0.1)
	_som(no, p, "mg_raio_lancar", -6.0)


# --- Parede ---

static func parede(no: Node, pontos: Array, dir: Vector3, passo: float, alto: float, dura: float, m: Dictionary) -> Node3D:
	if Efeitos.sem_tela() or pontos.is_empty():
		return null
	var n := Node3D.new()
	Efeitos._palco(no).add_child(n)
	var meio: Vector3 = pontos[pontos.size() / 2]
	if _fora(no, meio):
		return n
	var cor := Color(m.color)
	var lado := dir.cross(Vector3.UP)
	var ts := []
	match tipo(m):
		"fogo":
			for p in pontos:
				for k in 3:
					ts.append(_em_pe(p + lado * passo * (k / 3.0 - 0.33) + dir * randf_range(-0.2, 0.2), alto * randf_range(0.75, 1.2), 1.15))
			n.add_child(_varias("chama", _mat_chama(cor), ts))
			for p in pontos:
				_por(n, emissor({"n": 5, "vida": 1.2, "cor": Color(1.0, 0.62, 0.22), "vel": 2.4, "abertura": 20.0, "tam": 0.1, "raio": 0.4}), p + Vector3.UP * 0.4)
		"gelo":
			for p in pontos:
				for k in 4:
					var b := Basis(dir, randf_range(-0.16, 0.16)) * Basis(lado, randf_range(-0.14, 0.14)) * Basis(Vector3.UP, randf() * TAU)
					var h := alto * randf_range(0.72, 1.2)
					ts.append(Transform3D(b.scaled_local(Vector3(2.3, h, 2.3)), p + lado * passo * (k / 4.0 - 0.375) + dir * randf_range(-0.16, 0.16) - Vector3.UP * 0.1))
				for s in [-1.0, 1.0]:
					var b := Basis(lado, -s * 0.6) * Basis(Vector3.UP, randf() * TAU)
					ts.append(Transform3D(b.scaled_local(Vector3(1.3, randf_range(0.6, 1.1), 1.3)), p + dir * s * 0.28 + lado * randf_range(-0.3, 0.3) - Vector3.UP * 0.08))
			n.add_child(_varias("cristal", _mat_cristal(cor), ts))
			_por(n, emissor({"nuvem": "nevoa", "n": 18, "vida": 1.6, "cor": _cor_neve(0.5), "vel": 0.5, "abertura": 90.0, "tam": 1.4, "tam_ini": 0.4, "tam_fim": 1.0, "raio": pontos.size() * 0.35}), meio + Vector3.UP * 0.3)
		"raio":
			for p in [pontos[0], meio, pontos[-1]]:
				ts.append(Transform3D(Basis.from_scale(Vector3(1.2, alto * 1.12, 1.2)), p - Vector3.UP * 0.05))
			n.add_child(_varias("cristal", _mat_cristal(cor), ts))
			var r := Relampago.new()
			r.cor = cor
			r.vida = dura + 0.1
			r.largura = 0.05
			var a: Vector3 = pontos[0]
			var b: Vector3 = pontos[-1]
			r.sortear = func() -> Array:
				var l := []
				for i in 4:
					var h := alto * (0.2 + 0.24 * i)
					l.append([a + Vector3.UP * h, meio + Vector3.UP * (h + randf_range(-0.15, 0.15))])
					l.append([meio + Vector3.UP * h, b + Vector3.UP * (h + randf_range(-0.15, 0.15))])
				return l
			n.add_child(r)
		"natureza":
			for p in pontos:
				for k in 7:
					var b := Basis(dir, randf_range(-0.7, 0.7)) * Basis(lado, randf_range(-0.25, 0.25)) * Basis(Vector3.UP, randf() * TAU)
					var h := alto * randf_range(0.75, 1.15)
					ts.append(Transform3D(b.scaled_local(Vector3(h * 0.95, h, h * 0.95)), p + lado * passo * (k / 7.0 - 0.43) + dir * randf_range(-0.2, 0.2) - Vector3.UP * 0.1))
			n.add_child(_varias("raiz", _mat_raiz(), ts))
			var folhas := []
			for p in pontos:
				for k in 16:
					folhas.append(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled_local(Vector3.ONE * randf_range(0.35, 0.6)), p + lado * randf_range(-0.6, 0.6) + dir * randf_range(-0.35, 0.35) + Vector3.UP * randf_range(0.2, alto)))
			if not _mats.has("folhagem"):
				var mf := StandardMaterial3D.new()
				mf.albedo_color = Color(0.3, 0.56, 0.17)
				mf.cull_mode = BaseMaterial3D.CULL_DISABLED
				_mats.folhagem = mf
			n.add_child(_varias("folha", _mats.folhagem, folhas))
		_:
			var x: Dictionary = MOLDE[tipo(m)]
			for p in pontos:
				match tipo(m):
					"vento":
						ts.append(_em_pe(p, alto * 1.1, 1.9))
					"luz":
						for k in 2:
							ts.append(_em_pe(p + lado * passo * (k / 2.0 - 0.25), alto * 1.5, 0.95))
					"terra":
						for k in 3:
							var b := Basis(dir, randf_range(-0.12, 0.12)) * Basis(lado, randf_range(-0.1, 0.1)) * Basis(Vector3.UP, randf() * TAU)
							ts.append(Transform3D(b.scaled_local(Vector3(2.5, alto * randf_range(0.85, 1.15), 2.5)), p + lado * passo * (k / 3.0 - 0.33) + dir * randf_range(-0.12, 0.12) - Vector3.UP * 0.1))
					"sombra":
						for k in 5:
							var b := Basis(dir, randf_range(-0.4, 0.4)) * Basis(Vector3.UP, randf() * TAU)
							ts.append(Transform3D(b.scaled_local(Vector3(alto * 0.8, alto * randf_range(0.7, 1.1), alto * 0.8)), p + lado * passo * (k / 5.0 - 0.4) - Vector3.UP * 0.1))
				_por(n, emissor({"nuvem": x.nuvem, "n": 7 if tipo(m) != "sombra" else 14, "vida": 1.2, "cor": Color(x.cor, x.cor.a * 0.7), "vel": 1.4, "abertura": 25.0, "tam": 1.4, "tam_ini": 0.5, "tam_fim": 1.0, "raio": 0.4}), p + Vector3.UP * 0.4)
			n.add_child(_varias(x.peca, _mat_peca(m), ts))
	for x in n.get_children():
		if x is MultiMeshInstance3D:
			_crescer(x, meio, 0.35)
	if tipo(m) in ["gelo", "natureza", "terra"]:
		Efeitos.choque(no, meio, 2.5)
	som(no, meio, m, "lancar", 0.0, "fm_parede")
	return n


## Parede que apanhou até cair.
static func quebrar(no: Node, pontos: Array, m: Dictionary) -> void:
	for p in pontos:
		if _fora(no, p):
			return
		if tipo(m) == "terra":
			_estouro_molde(no, p + Vector3.UP, 1.3, m)
		elif tipo(m) == "natureza":
			_folhas(no, p + Vector3.UP, 14, 4.0)
		else:
			Efeitos.rajada(no, p + Vector3.UP, {"n": 16, "cor": Color(0.8, 0.95, 1.0), "vel": 5.0, "tam": 0.2, "grav": 9.0, "vida": 0.7, "raio": 0.6})
	_som(no, pontos[pontos.size() / 2], "quebra_pedra")


## Some com calma: apaga o chão, recolhe as peças e deixa as últimas partículas terminarem.
static func encerrar(n: Node3D) -> void:
	if n.has_meta("rastro"):
		_fim_rastro(n)
		return
	var tw := n.create_tween().set_parallel()
	if n.has_meta("mat"):
		var mat: ShaderMaterial = n.get_meta("mat")
		tw.tween_method(func(x: float): mat.set_shader_parameter("forca", x), 1.0, 0.0, 0.4)
	for x in n.get_children():
		if x is CPUParticles3D:
			x.emitting = false
		elif x is MultiMeshInstance3D:
			var y: float = (x as MultiMeshInstance3D).multimesh.get_instance_transform(0).origin.y
			tw.tween_method(func(k: float): x.scale.y = k; x.position.y = y * (1.0 - k), 1.0, 0.01, 0.35)
		elif x is Relampago or x.name == "Tubo":
			x.queue_free()
		elif x is Node3D and not x is MeshInstance3D:
			tw.tween_property(x, "scale", Vector3.ONE * 0.01, 0.35)
	tw.chain().tween_callback(func():
		for x in n.get_children():
			if not x is CPUParticles3D:
				x.visible = false)
	tw.chain().tween_callback(n.queue_free).set_delay(1.4)


# --- Avanço ---

static func rastro(no: Node, c: Node3D, m: Dictionary) -> Node3D:
	if _fora(no, c.global_position):
		return null
	var n := Node3D.new()
	c.add_child(n)
	n.position.y = 0.9
	var cor := Color(m.color)
	match tipo(m):
		"fogo":
			n.add_child(emissor({"nuvem": "fogo", "n": 60, "vida": 0.6, "cor": Color.WHITE, "vel": 1.0, "abertura": 180.0, "tam": 1.5, "tam_fim": 0.8, "raio": 0.45, "sobe": 2.0}))
		"gelo":
			n.add_child(emissor({"nuvem": "nevoa", "n": 44, "vida": 0.7, "cor": _cor_neve(0.8), "vel": 0.8, "abertura": 180.0, "tam": 1.0, "raio": 0.45, "tam_ini": 0.5, "tam_fim": 1.0}))
		"raio":
			var r := Relampago.new()
			r.cor = cor
			r.vida = 2.0
			r.largura = 0.04
			r.sortear = func() -> Array:
				var l := []
				for i in 4:
					l.append([n.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(-0.7, 0.8), randf_range(-0.4, 0.4)), n.global_position + Vector3(randf_range(-1, 1), randf_range(-0.8, 1), randf_range(-1, 1))])
				return l
			n.add_child(r)
		"natureza":
			n.add_child(emissor({"folha": true, "n": 40, "vida": 0.8, "cor": Color(0.42, 0.72, 0.22), "vel": 1.6, "abertura": 180.0, "tam": 0.3, "raio": 0.5, "sobe": -1.5, "tam_fim": 0.3}))
		_:
			var x: Dictionary = MOLDE[tipo(m)]
			n.add_child(emissor({"nuvem": x.nuvem, "n": 56, "vida": 0.65, "cor": x.cor, "vel": 0.9, "abertura": 180.0, "tam": 1.4, "raio": 0.45, "tam_ini": 0.7, "tam_fim": 1.0}))
			n.add_child(emissor({"n": 24, "vida": 0.6, "cor": x.brilho, "vel": 1.4, "abertura": 180.0, "tam": 0.13, "raio": 0.5}))
	n.set_meta("rastro", {"m": m, "de": c.global_position})
	som(no, c.global_position, m, "lancar", 0.0, "fm_avanco")
	return n


## O que o avanço deixa pelo caminho.
static func _fim_rastro(n: Node3D) -> void:
	var d: Dictionary = n.get_meta("rastro")
	n.remove_meta("rastro")
	for x in n.get_children():
		if x is CPUParticles3D:
			x.emitting = false
		else:
			x.queue_free()
	n.create_tween().tween_callback(n.queue_free).set_delay(1.0)
	if not n.is_inside_tree():
		return
	var ate := n.global_position - Vector3.UP * 0.9
	var de: Vector3 = d.de
	var cor := Color(d.m.color)
	if tipo(d.m) == "raio":
		_raios(n, [[de + Vector3.UP * 0.9, ate + Vector3.UP * 0.9], [de + Vector3.UP * 0.4, ate + Vector3.UP * 1.3]], cor, 0.35, 0.1)
		return
	var ts := []
	var k := clampi(int(de.distance_to(ate) * 1.8), 2, 18)
	for i in k:
		var p := _pe(n, de.lerp(ate, (i + 0.5) / k) + Vector3(randf_range(-0.35, 0.35), 0.3, randf_range(-0.35, 0.35)))
		var h := randf_range(0.5, 1.0)
		ts.append(_em_pe(p - Vector3.UP * 0.04, h, h * 1.1, 0.0 if tipo(d.m) == "fogo" else 0.4))
	match tipo(d.m):
		"vento": pass
		_: _brotar(n, _varias(_nome_peca(d.m), _mat_peca(d.m), ts), 0.65)


static func salto(no: Node, de: Vector3, ate: Vector3, cor: Color) -> void:
	if _fora(no, de):
		return
	_raios(no, [[de, ate]], cor, 0.28, 0.09)
	Efeitos.rajada(no, ate, {"n": 16, "cor": cor.lerp(Color.WHITE, 0.4), "vel": 5.0, "tam": 0.1, "grav": 2.0, "vida": 0.35})


## Sombra: fiapos que voltam de quem apanhou para quem lançou.
static func dreno(no: Node, de: Vector3, ate: Vector3, cor: Color) -> void:
	if _fora(no, de):
		return
	for i in 3:
		var b := _bola(0.06, Color(cor, 0.9))
		b.position = de + Vector3(randf_range(-0.3, 0.3), randf_range(-0.4, 0.4), randf_range(-0.3, 0.3))
		Efeitos._palco(no).add_child(b)
		var meio := de.lerp(ate, 0.5) + Vector3(randf_range(-1, 1), randf_range(0.4, 1.3), randf_range(-1, 1))
		var ini := b.position
		var tw := b.create_tween()
		tw.tween_method(func(t: float): b.position = ini.lerp(meio, t).lerp(meio.lerp(ate, t), t), 0.0, 1.0, 0.35 + i * 0.08).set_ease(Tween.EASE_IN)
		tw.tween_callback(b.queue_free)


# --- Raio contínuo ---

static func feixe(no: Node, m: Dictionary) -> Node3D:
	if Efeitos.sem_tela():
		return null
	var n := Node3D.new()
	Efeitos._palco(no).add_child(n)
	var cor := Color(m.color)
	var alcance: float = m.beam.reach_m
	n.add_child(Efeitos.luz_fixa(cor, 6.0, 2.6))   # anda com a ponta do feixe
	var jato := {"n": 70, "vida": 0.6, "vel": alcance / 0.55, "abertura": 4.0, "dir": Vector3.FORWARD, "tam": 1.9, "tam_ini": 0.28, "tam_fim": 1.0, "raio": 0.08}
	if tipo(m) != "fogo" and tipo(m) != "natureza":
		var tubo := Efeitos.feixe(cor)
		tubo.name = "Tubo"
		tubo.scale = Vector3.ONE * 0.01
		if tipo(m) in ["vento", "terra", "sombra"]:
			tubo.material_override = _mat_peca(m) if tipo(m) == "vento" else null
			tubo.visible = tipo(m) == "vento"
		n.add_child(tubo)
	match tipo(m):
		"fogo":
			n.add_child(emissor(jato.merged({"nuvem": "fogo", "n": 90, "cor": Color.WHITE}, true)))
			n.add_child(emissor(jato.merged({"n": 24, "cor": Color(1.0, 0.75, 0.35), "tam": 0.12, "tam_ini": 1.0, "abertura": 9.0}, true)))
		"gelo":
			n.add_child(emissor(jato.merged({"nuvem": "nevoa", "cor": _cor_neve(0.6), "tam": 1.1}, true)))
			n.add_child(emissor(jato.merged({"n": 34, "cor": Color(0.9, 0.98, 1.0), "tam": 0.11, "tam_ini": 1.0}, true)))
		"raio":
			var r := Relampago.new()
			r.cor = cor
			r.vida = INF
			r.largura = 0.06
			r.sortear = func() -> Array:
				var a: Vector3 = n.get_meta("de", Vector3.ZERO)
				var b: Vector3 = n.get_meta("ate", Vector3.ZERO)
				return [] if a == b else [[a, b], [a, b], [b, b + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))]]
			n.add_child(r)
		"natureza":
			n.add_child(emissor(jato.merged({"folha": true, "n": 80, "cor": Color(0.42, 0.72, 0.22), "tam": 0.36, "tam_ini": 0.6, "abertura": 7.0}, true)))
			n.add_child(emissor(jato.merged({"nuvem": "energia", "n": 46, "cor": Color(cor, 0.45), "tam": 1.1}, true)))
		_:
			var x: Dictionary = MOLDE[tipo(m)]
			n.add_child(emissor(jato.merged({"nuvem": x.nuvem, "n": 90 if tipo(m) != "luz" else 30, "cor": Color(x.cor, 0.9), "tam": 1.6 if tipo(m) != "luz" else 0.6}, true)))
			n.add_child(emissor(jato.merged({"n": 34, "cor": x.brilho, "tam": 0.12, "tam_ini": 1.0}, true)))
	var fim := emissor({"n": 22, "vida": 0.35, "cor": cor.lerp(Color.WHITE, 0.4), "vel": 4.0, "abertura": 180.0, "tam": 0.14, "raio": 0.1})
	fim.name = "Fim"
	n.add_child(fim)
	som(no, n.global_position, m, "lancar")
	return n


static func mover_feixe(n: Variant, de: Vector3, ate: Vector3) -> void:
	if n == null or not is_instance_valid(n) or de.distance_to(ate) < 0.05:
		return
	if not n.has_meta("de"):
		_som(n, de, "fm_feixe")
	n.set_meta("de", de)
	n.set_meta("ate", ate)
	var y := (ate - de).normalized()
	var lado := y.cross(Vector3.UP).normalized() if absf(y.y) < 0.98 else Vector3.RIGHT
	for x in n.get_children():
		if x.name == "Tubo":
			x.global_transform = Transform3D(Basis(lado, y * de.distance_to(ate), lado.cross(y)), (de + ate) / 2.0)
		elif x.name == "Fim":
			x.global_position = ate
		elif x is OmniLight3D:
			x.global_position = ate - y * 0.4
		elif x is CPUParticles3D:
			x.global_transform = Transform3D(Basis.looking_at(y, Vector3.UP if absf(y.y) < 0.98 else Vector3.RIGHT), de)
			x.lifetime = maxf(de.distance_to(ate) / maxf(x.initial_velocity_max, 1.0), 0.12) * 1.15


# --- Chuva do céu e armadilha ---

static func cair(no: Node, pos: Vector3, raio: float, dura: float, m: Dictionary) -> void:
	if _fora(no, pos):
		return
	var alvo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2.ONE * raio * 2.0
	alvo.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/pulso.gdshader")
	mat.set_shader_parameter("cor", Color(m.color))
	alvo.material_override = mat
	alvo.position = pos + Vector3.UP * 0.12
	Efeitos._palco(no).add_child(alvo)
	var ta := alvo.create_tween()
	ta.tween_method(func(x: float): mat.set_shader_parameter("t", x), 0.6, 0.2, dura)
	ta.tween_callback(alvo.queue_free)
	var ini := pos + Vector3(3.5, 13.0, 2.0)
	if tipo(m) == "raio":
		alvo.create_tween().tween_callback(func(): _raios(no, [[ini, pos], [ini, pos]], Color(m.color), 0.25, 0.16)).set_delay(dura * 0.92)
		return
	var falso := {"recipe": m.recipe, "color": m.color, "operation": "projectile", "projectile": {"radius_m": 0.3 + raio * 0.15}}
	var p := projetil(falso)
	p.position = ini
	Efeitos._palco(no).add_child(p)
	p.look_at(pos, Vector3.RIGHT)
	var tw := p.create_tween()
	tw.tween_property(p, "position", pos + Vector3.UP * 0.3, dura).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(p.queue_free)


## Selo discreto no chão: quem presta atenção consegue ver e desviar.
static func armadilha(no: Node, pos: Vector3, m: Dictionary) -> Node3D:
	if Efeitos.sem_tela():
		return null
	var n := Node3D.new()
	Efeitos._palco(no).add_child(n)
	var chao := _chao(no, pos, m.trap.radius_m, m)
	var mat: ShaderMaterial = chao.material_override
	n.add_child(chao)
	n.set_meta("mat", mat)
	n.create_tween().tween_method(func(x: float): mat.set_shader_parameter("forca", x), 0.0, 1.0, 0.2)
	n.create_tween().tween_method(func(x: float): mat.set_shader_parameter("forca", x), 1.0, 0.38, 0.6).set_delay(m.trap.arm_s)
	var pecas := _varias(_nome_peca(m), _mat_peca(m), _roda(no, pos, m.trap.radius_m * 0.7, 5, 0.14, 0.26, 1.4 if tipo(m) != "vento" else 2.4, 0.4))
	n.add_child(pecas)
	_crescer(pecas, pos)
	_som(no, pos, "fm_armadilha")
	return n


## Peças girando em volta de quem tem escudo com elemento.
static func orbita(m: Dictionary) -> Node3D:
	var n := Node3D.new()
	var ts := []
	for i in 5:
		var a := TAU * i / 5.0
		var alto: float = {"luz": 1.1, "fogo": 0.75, "vento": 0.9}.get(tipo(m), 0.55)
		ts.append(Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(alto * (0.35 if tipo(m) == "luz" else 1.0), alto, alto * (0.35 if tipo(m) == "luz" else 1.0))), Vector3(cos(a) * 1.15, 0.45, sin(a) * 1.15)))
	n.add_child(_varias(_nome_peca(m), _mat_peca(m), ts))
	var x: Dictionary = MOLDE.get(tipo(m), {})
	n.add_child(emissor({"n": 14, "vida": 0.9, "cor": x.get("brilho", Color(m.color).lightened(0.3)), "vel": 0.8, "abertura": 40.0, "tam": 0.11, "raio": 1.1}))
	n.ready.connect(func(): n.create_tween().set_loops().tween_property(n, "rotation:y", TAU, 2.4).as_relative())
	return n


# --- No corpo de quem foi atingido ---

## Peça presa ao corpo: "fogo" (em chamas), "gelo" (congelado), "natureza" (preso por raízes).
static func no_corpo(qual: String) -> Node3D:
	var n := Node3D.new()
	var ts := []
	match qual:
		"paralisia":
			n.add_child(AjudanteVisual.paralisia())
		"fogo":
			for i in 6:
				var a := TAU * i / 6.0
				ts.append(Transform3D(Basis.from_scale(Vector3(0.7, randf_range(0.8, 1.2), 0.7)), Vector3(cos(a) * 0.28, 0.25 + 0.18 * (i % 3), sin(a) * 0.28)))
			n.add_child(_varias("chama", _mat_chama(Color("#ff7a24")), ts))
			n.add_child(emissor({"n": 8, "vida": 0.8, "cor": Color(1.0, 0.62, 0.22), "vel": 1.8, "abertura": 25.0, "tam": 0.09, "raio": 0.4}))
		"gelo":
			for i in 9:
				var a := TAU * i / 9.0
				var fora := Vector3(cos(a), 0, sin(a))
				var h := randf_range(0.9, 1.7)
				ts.append(Transform3D((Basis(Vector3.UP.cross(fora).normalized(), randf_range(0.0, 0.25)) * Basis(Vector3.UP, a)).scaled_local(Vector3(1.5, h, 1.5)), fora * 0.45))
			n.add_child(_varias("cristal", _mat_cristal(Color("#7fdcff")), ts))
		"natureza":
			for i in 8:
				var a := TAU * i / 8.0
				var fora := Vector3(cos(a), 0, sin(a))
				ts.append(Transform3D((Basis(Vector3.UP.cross(fora).normalized(), -0.45) * Basis(Vector3.UP, a)).scaled_local(Vector3(1.0, randf_range(0.8, 1.15), 1.0)), fora * 0.55))
			n.add_child(_varias("raiz", _mat_raiz(), ts))
	return n


# --- Preparo e mira ---

## Energia do elemento juntando nas mãos enquanto conjura.
static func nas_maos(corpo: Node3D, pos: Vector3, m: Dictionary) -> void:
	if _fora(corpo, pos):
		return
	var v: float = m.cast_s + 0.15
	match tipo(m):
		"natureza":
			_folhas(corpo, pos, 14, 1.6, Vector3.UP, 180.0, v)
		"raio":
			var r := _raios(corpo, [], Color(m.color), v, 0.03)
			r.sortear = func() -> Array:
				if not is_instance_valid(corpo):
					return []
				var o := corpo.global_position + Vector3.UP * 1.25
				return [[o, o + Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.7), randf_range(-0.6, 0.6))], [o, o + Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.7), randf_range(-0.6, 0.6))]]
	Efeitos.rajada(corpo, pos, {"n": 20, "cor": Color(m.color), "vel": 1.3, "grav": -1.2, "tam": 0.2, "vida": v, "raio": 0.2, "explosao": 0.3})


## Marca no chão de onde a área ou a parede vai cair.
static func marca(m: Dictionary) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = Vector2(m.wall.length_m, 0.7) if m.operation == "wall" else Vector2.ONE * maxf(m[m.operation].radius_m, 0.6) * 2.0
	n.mesh = q
	n.top_level = true
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cor := Color(m.color)
	if m.operation != "wall":
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/visual/pulso.gdshader")
		mat.set_shader_parameter("cor", cor)
		mat.set_shader_parameter("t", 0.45)
		n.material_override = mat
	else:
		n.material_override = _bola(0.1, Color(cor, 0.5)).material_override
	return n
