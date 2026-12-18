class_name Efeitos
extends RefCounted
## Efeitos curtos de partículas e números de dano. Sem luzes dinâmicas.

static var _bolinha: Mesh
static var _fumaca: Mesh


static func _malha(aditiva: bool) -> Mesh:
	if aditiva and _bolinha: return _bolinha
	if not aditiva and _fumaca: return _fumaca
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	if aditiva:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	m.albedo_texture = t
	q.material = m
	if aditiva: _bolinha = q
	else: _fumaca = q
	return q


static func sem_tela() -> bool:
	return DisplayServer.get_name() == "headless"


## Explosão única de partículas em `pos` global; some sozinha.
static func rajada(no: Node, pos: Vector3, op: Dictionary) -> void:
	if sem_tela() or not no.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.mesh = op.malha if op.has("malha") else _malha(op.get("aditiva", true))
	p.one_shot = true
	p.explosiveness = op.get("explosao", 1.0)
	p.amount = op.get("n", 16)
	p.lifetime = op.get("vida", 0.35)
	p.direction = op.get("dir", Vector3.UP)
	p.spread = op.get("abertura", 180.0)
	p.initial_velocity_min = op.get("vel", 4.0) * 0.4
	p.initial_velocity_max = op.get("vel", 4.0)
	p.gravity = Vector3.DOWN * op.get("grav", 6.0)
	p.damping_min = op.get("freio", 2.0)
	p.damping_max = op.get("freio", 2.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = op.get("raio", 0.08)
	var tam: float = op.get("tam", 0.14)
	p.scale_amount_min = tam * 0.5
	p.scale_amount_max = tam
	var curva := Curve.new()
	curva.add_point(Vector2(0, op.get("tam_ini", 1.0)))
	curva.add_point(Vector2(1, op.get("tam_fim", 0.0)))
	p.scale_amount_curve = curva
	var g := Gradient.new()
	var c: Color = op.get("cor", Color.WHITE)
	g.set_color(0, c)
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	p.color_ramp = g
	p.finished.connect(p.queue_free)
	# A posição vem antes de entrar na árvore: a emissão usa a transformação daquele instante.
	p.emitting = false
	p.position = pos
	_palco(no).add_child(p)
	p.emitting = true


static func _palco(no: Node) -> Node:
	var t := no.get_tree()
	return t.current_scene if t.current_scene else t.root


## Plano com um dos shaders de tempo (t de 0 a 1); some ao terminar.
static func _plano(no: Node, shader: Shader, pos: Vector3, tam: float, vida: float, cor: Color, deitado := false, anel := 1.0) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	if deitado:
		q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	m.scale = Vector3.ONE * tam
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("cor", cor)
	mat.set_shader_parameter("semente", randf() * 50.0)
	mat.set_shader_parameter("forca_anel", anel)
	m.material_override = mat
	_palco(no).add_child(m)
	var tw := m.create_tween()
	tw.tween_method(func(x: float): mat.set_shader_parameter("t", x), 0.0, 1.0, vida)
	tw.tween_callback(m.queue_free)


## Luz curta na cor do efeito: ilumina o chão e os lutadores em volta. No máximo dez acesas; a mais velha cede a vez.
static func luz(no: Node, pos: Vector3, cor: Color, alcance := 6.0, forca := 3.0, vida := 0.35) -> void:
	if sem_tela() or not no.is_inside_tree():
		return
	var l: OmniLight3D = _do_rodizio(no, "luz", 10, func():
		var x := OmniLight3D.new()
		x.shadow_enabled = false
		x.omni_attenuation = 1.3
		return x)
	if l.has_meta("tw") and (l.get_meta("tw") as Tween).is_valid():
		(l.get_meta("tw") as Tween).kill()
	l.global_position = pos
	l.light_color = cor.lightened(0.2)
	l.omni_range = alcance
	l.light_energy = forca
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, vida).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	l.set_meta("tw", tw)


## Luz que acompanha um efeito que dura (projétil, área, ponta do feixe). Some junto com ele.
static func luz_fixa(cor: Color, alcance: float, forca: float) -> OmniLight3D:
	var x := OmniLight3D.new()
	x.shadow_enabled = false
	x.omni_attenuation = 1.3
	x.light_color = cor.lightened(0.2)
	x.omni_range = alcance
	x.light_energy = forca
	return x


## Anel que entorta o ar ao se abrir: explosões, pulsos e pancadas pesadas.
static func distorcao(no: Node, pos: Vector3, tam: float, vida := 0.4, forca := 1.0) -> void:
	if sem_tela() or not no.is_inside_tree():
		return
	_plano(no, preload("res://scripts/visual/distorcao.gdshader"), pos, tam, vida, Color.WHITE, false, forca)


## Cores do Edgeflux a partir de uma só: miolo claro, corpo na cor, ponta escura.
static func paleta_lamina(cor: Color) -> EdgefluxPalette:
	var p := EdgefluxPalette.new()
	p.core_color = cor.lerp(Color.WHITE, 0.75)
	p.glow_color = cor
	p.tail_color = cor.darkened(0.55)
	p.spark_color = cor.lerp(Color.WHITE, 0.4)
	p.light_color = cor
	return p


## Efeitos dos pacotes em addons/, reaproveitados em rodízio: criar um nó por golpe pesaria no quadro.
static func _do_rodizio(no: Node, tipo: String, quantos: int, criar: Callable) -> Node3D:
	var palco := _palco(no)
	var chave := "rodizio_" + tipo
	var lista: Array = palco.get_meta(chave, [])
	if lista.size() < quantos:
		var n: Node3D = criar.call()
		palco.add_child(n)
		lista.append(n)
	else:
		lista.append(lista.pop_front())
	palco.set_meta(chave, lista)
	return lista[-1]


static func _faiscas(no: Node, pos: Vector3, normal: Vector3, cor: Color, estilo: int, tam: float, dur := 1.0) -> void:
	var h: EdgefluxHit3D = _do_rodizio(no, "faiscas", 10, func():
		var x := EdgefluxHit3D.new()
		x.autoplay = false
		x.light_enabled = false
		return x)
	h.palette = paleta_lamina(cor)
	h.style = estilo as EdgefluxHit3D.Style
	h.size = tam
	h.duration = 0.35 * dur
	h.spark_count = 40 if estilo == EdgefluxHit3D.Style.CRITICAL else 26
	h.spark_gravity = -1.0 if estilo == EdgefluxHit3D.Style.MAGIC else 9.0
	h.hit(pos, normal)


## Frente de poeira correndo pelo chão até `raio`.
static func choque(no: Node, pos: Vector3, raio: float) -> void:
	if sem_tela() or not no.is_inside_tree():
		return
	var o: BlastluxShockwave3D = _do_rodizio(no, "choque", 4, func():
		var x := (load("res://addons/blastlux_fx/presets/3d/shockwave_dust_ring.tscn") as PackedScene).instantiate()
		x.autoplay = false
		var p := BlastluxPalette.new()
		p.dust = Color(0.86, 0.77, 0.64, 0.42)
		p.smoke = Color(0.78, 0.70, 0.60, 0.35)
		x.palette = p
		return x)
	o.wave_at(pos, raio)


## Clarão, anel e faíscas; golpe pesado levanta uma onda de poeira.
static func impacto(c: Combatente, guardado: bool, dano := 25, arma := {}) -> void:
	if sem_tela() or not c.is_inside_tree():
		return
	if arma.has("recipe"):  # a magia já desenha o próprio impacto
		rajada(c, c.torso(), {"n": 12, "cor": Color(arma.color), "vel": 4.0, "tam": 0.12, "grav": 5.0, "vida": 0.4})
		return
	var pesado := dano >= 35 and not guardado
	var fx := vfx(arma, "impacto")
	var cor: Color = Color(0.3, 0.7, 1.0) if guardado else fx.cor if fx.tem else Color(1.0, 0.5, 0.15)
	var pos := c.torso() + c.frente * (0.75 if guardado else 0.35)
	_plano(c, preload("res://scripts/visual/clarao.gdshader"), pos, (3.4 if pesado else 2.2) * fx.tam, (0.34 if pesado else 0.26) * fx.dur, cor)
	_faiscas(c, pos, c.frente, cor, EdgefluxHit3D.Style.CRITICAL if pesado else EdgefluxHit3D.Style.SPARK, (1.2 if pesado else 0.9) * fx.tam, fx.dur)
	luz(c, pos, cor, 6.0 if pesado else 4.0, 3.0 if pesado else 1.6, 0.22)
	if pesado:
		distorcao(c, pos, 3.2, 0.3, 0.8)
		choque(c, c.global_position, 3.2)
	if not guardado:
		rajada(c, pos, {"aditiva": false, "n": 5, "cor": Color(0.85, 0.74, 0.62, 0.35), "vel": 1.6, "grav": -0.4,
			"tam": 0.8, "tam_ini": 0.4, "tam_fim": 1.0, "vida": 0.45, "freio": 4.0})


static func poeira(c: Combatente) -> void:
	if sem_tela() or not c.is_inside_tree():
		return
	var t: TerraluxFootfall3D = _do_rodizio(c, "poeira", 4, func():
		return (load("res://addons/terralux_fx/presets/3d/footfall_stone.tscn") as PackedScene).instantiate())
	t.land(c.global_position, 5.0)


static func numero(c: Combatente, dano: int, guardado: bool) -> void:
	if sem_tela() or not c.is_inside_tree():
		return
	var r := Label3D.new()
	r.text = str(dano)
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.font_size = 64 if not guardado else 48
	r.pixel_size = 0.006
	r.outline_size = 14
	r.modulate = Color(1, 0.86, 0.35) if not guardado else Color(0.6, 0.85, 1.0)
	r.no_depth_test = true
	r.top_level = true
	# Números do mesmo instante sobem em alturas diferentes, para não se juntarem.
	var junto := c.get_children().filter(func(x): return x.has_meta("dano") and Time.get_ticks_msec() - x.get_meta("dano") < 250).size()
	r.set_meta("dano", Time.get_ticks_msec())
	c.add_child(r)
	r.global_position = c.global_position + Vector3(randf_range(-0.35, 0.35), 2.0 + 0.42 * junto, 0)
	var tw := r.create_tween()
	tw.tween_property(r, "global_position:y", r.global_position.y + 0.9, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(r, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.parallel().tween_property(r, "outline_modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.tween_callback(r.queue_free)


static func faisca_parede(no: Node, pos: Vector3) -> void:
	rajada(no, pos, {"n": 10, "cor": Color(1.0, 0.8, 0.5), "vel": 4.0, "tam": 0.09, "grav": 9.0})
	rajada(no, pos, {"aditiva": false, "n": 5, "cor": Color(0.7, 0.66, 0.6, 0.5), "vel": 1.0, "grav": -0.3, "tam": 0.5, "tam_ini": 0.4, "tam_fim": 1.0, "vida": 0.5})


static func cura(c: Combatente, vida: bool) -> void:
	rajada(c, c.global_position + Vector3.UP * 0.4, {"n": 26, "cor": Color(0.35, 1.0, 0.5) if vida else Color(0.35, 0.65, 1.0), "vel": 2.4,
		"grav": -3.0, "tam": 0.16, "vida": 0.9, "raio": 0.5, "abertura": 40.0, "explosao": 0.4})


static func material_feixe(cor: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/visual/feixe.gdshader")
	m.set_shader_parameter("cor", cor)
	return m


## Corpo visual do projétil, apontando para -Z.
## Ajuste visual de uma arma ou magia para uma base (projetil, impacto, area, aura): cor, tamanho e duração.
static func vfx(reg: Dictionary, base: String, cor_padrao := Color.WHITE) -> Dictionary:
	for v in reg.get("vfx", []):
		var x: Dictionary = Dados.catalogo.item(v)
		if x.get("base", "") == base:
			return {"cor": Color(x.color), "tam": float(x.size), "dur": float(x.duration), "tem": true}
	return {"cor": Color(reg.color) if reg.has("color") else cor_padrao, "tam": 1.0, "dur": 1.0, "tem": false}


## Meia-lua deitada e brilhante, para o golpe que voa.
static func _onda_de_corte(cor: Color) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 12:
		for q in [[k, 0], [k + 1, 0], [k, 1], [k + 1, 0], [k + 1, 1], [k, 1]]:
			var a := lerpf(-1.15, 1.15, q[0] / 12.0)
			var grosso := 0.26 * cos(a * 1.3)
			var r: float = 0.75 - (grosso if q[1] == 1 else 0.0)
			st.set_color(Color(cor, 0.95 if q[1] == 0 else 0.05))
			st.add_vertex(Vector3(sin(a) * r, 0, 0.55 - cos(a) * r))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.6, 1.6, 1.6)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var n := Node3D.new()
	n.add_child(m)
	var m2 := m.duplicate()
	m2.rotation_degrees.z = 14
	m2.scale = Vector3.ONE * 0.85
	n.add_child(m2)
	return n


static func corpo_projetil(arma: Dictionary) -> Node3D:
	if arma.get("magia", {}).has("recipe"):
		return MagiaVisual.projetil(arma.magia)
	var fx := vfx(arma, "projetil")
	var n := Node3D.new()
	var tipo: String = Aparencia.modelo_da_arma(arma).get("projetil", "flecha")
	match String(Forja.dados().modes[arma.mode].get("look", "")) if arma.has("mode") else "":
		"onda":
			n.add_child(_onda_de_corte(Color(arma.get("color", "#ffd890"))))
			return n
		"arma":
			var a := Aparencia.no_da_arma(arma)
			a.rotation_degrees = Vector3(-90, 0, 0)
			n.add_child(a)
			n.add_child(_cauda(Color(arma.get("color", "#ffd890"), 0.5), 1.6, 0.06))
			return n
		"granada": tipo = "energia"
	if tipo == "flecha":
		var f: Node3D = (load(Aparencia.KIT + "armas/arrow.gltf") as PackedScene).instantiate()
		f.rotation_degrees.x = -90
		f.scale = Vector3.ONE * 1.1
		n.add_child(f)
	if fx.tem and tipo == "flecha":
		tipo = "energia"
	n.scale = Vector3.ONE * fx.tam
	var cor: Color = fx.cor if fx.tem or arma.has("color") else Color(0.35, 0.9, 1.0) if tipo == "energia" else Color(1.0, 0.85, 0.6)
	if tipo in ["raio", "bala"]:
		for par in [[0.035, 1.0, cor.lerp(Color.WHITE, 0.7) * 1.6], [0.09, 1.15, Color(cor, 0.45)]]:
			var r := MeshInstance3D.new()
			var cp := CapsuleMesh.new()
			cp.radius = par[0]
			cp.height = par[1]
			r.mesh = cp
			r.rotation_degrees.x = 90
			r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mr := StandardMaterial3D.new()
			mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mr.albedo_color = par[2]
			r.material_override = mr
			n.add_child(r)
	if tipo == "energia":
		var b := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = 0.16
		e.height = 0.32
		b.mesh = e
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mb := StandardMaterial3D.new()
		mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mb.albedo_color = cor.lerp(Color.WHITE, 0.35) * 1.3
		b.material_override = mb
		n.add_child(b)
		# Halo colorido em volta do núcleo claro.
		var h := MeshInstance3D.new()
		var eh := SphereMesh.new()
		eh.radius = 0.3
		eh.height = 0.6
		h.mesh = eh
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mh := StandardMaterial3D.new()
		mh.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mh.albedo_color = Color(cor, 0.55)
		h.material_override = mh
		n.add_child(h)
	n.add_child(_cauda(Color(cor, 0.6), (2.2 if tipo == "energia" else 1.6) * fx.dur, 0.13 if tipo == "energia" else 0.05))
	return n


static func _cauda(cor: Color, comprimento: float, largura: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = largura
	c.bottom_radius = 0.0
	c.height = comprimento
	c.radial_segments = 6
	c.cap_top = false
	m.mesh = c
	m.rotation_degrees.x = -90
	m.position.z = comprimento / 2.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = cor
	m.material_override = mat
	return m


## Explosão de energia no ponto de impacto.
static func explosao(no: Node, pos: Vector3, cor: Color, raio: float, dur := 1.0) -> void:
	if sem_tela():
		return
	_plano(no, preload("res://scripts/visual/clarao.gdshader"), pos, raio * 2.4, 0.45 * dur, cor)
	luz(no, pos + Vector3.UP * 0.5, cor, 5.0 + raio * 3.0, 5.0, 0.5 * dur)
	distorcao(no, pos, raio * 3.4, 0.45 * dur)
	_faiscas(no, pos, Vector3.UP, cor, EdgefluxHit3D.Style.MAGIC, raio * 0.9, 1.4 * dur)
	rajada(no, pos, {"n": 14, "cor": Color(cor, 0.5), "vel": 2.0, "tam": 0.9, "grav": -0.6, "vida": 0.55 * dur, "tam_ini": 0.5, "tam_fim": 1.0, "freio": 4.0})


## Onda do pulso: anel no chão até o raio da magia, clarão e faíscas para fora.
static func pulso(c: Combatente, cor: Color, raio: float, tam := 1.0, dur := 1.0) -> void:
	if not sem_tela():
		area(c, c.global_position, cor, raio, tam, dur)


## O anel mostra o raio real. `tam` muda só o clarão e as faíscas.
static func area(no: Node, onde: Vector3, cor: Color, raio: float, tam := 1.0, dur := 1.0) -> void:
	var pe := onde + Vector3.UP * 0.12
	_plano(no, preload("res://scripts/visual/pulso.gdshader"), pe, raio * 2.0, 0.45 * dur, cor, true)
	_plano(no, preload("res://scripts/visual/clarao.gdshader"), onde + Vector3.UP, raio * 1.1 * tam, 0.3 * dur, cor)
	choque(no, onde, raio)
	luz(no, onde + Vector3.UP, cor, 4.0 + raio * 1.6, 4.0, 0.45 * dur)
	distorcao(no, onde + Vector3.UP * 0.8, raio * 2.4, 0.45 * dur)
	rajada(no, pe, {"n": 36, "cor": cor.lightened(0.3), "vel": 11.0 / dur, "tam": 0.12 * tam, "grav": 3.0, "vida": 0.4 * dur, "abertura": 85.0, "raio": 0.4})


static func domo(cor := Color(0.22, 0.48, 1.0), tam := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 1.25 * tam
	e.height = 2.5 * tam
	m.mesh = e
	m.position.y = 0.85
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/domo.gdshader")
	mat.set_shader_parameter("cor", cor)
	m.material_override = mat
	return m


## Feixe contínuo de arma: cilindro de 1 m esticado até onde o feixe chega.
static func feixe(cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.16
	c.bottom_radius = 0.16
	c.height = 1.0
	c.radial_segments = 12
	c.cap_top = false
	c.cap_bottom = false
	m.mesh = c
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/feixe.gdshader")
	mat.set_shader_parameter("cor", cor)
	m.material_override = mat
	return m
