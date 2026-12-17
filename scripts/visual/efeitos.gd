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
	p.mesh = _malha(op.get("aditiva", true))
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
	var pai: Node = no.get_tree().current_scene if no.get_tree().current_scene else no.get_tree().root
	pai.add_child(p)
	p.emitting = true


static func impacto(c: Combatente, guardado: bool) -> void:
	var pos := c.torso() + c.frente * 0.35
	if guardado:
		rajada(c, pos + c.frente * 0.4, {"n": 22, "cor": Color(0.5, 0.8, 1.0), "vel": 6.0, "tam": 0.12})
		rajada(c, pos + c.frente * 0.4, {"n": 1, "cor": Color(0.5, 0.8, 1.0, 0.8), "vel": 0.0, "tam": 1.5, "vida": 0.12})
	else:
		rajada(c, pos, {"n": 26, "cor": Color(1.0, 0.65, 0.25), "vel": 7.5, "tam": 0.15, "grav": 12.0})
		rajada(c, pos, {"n": 1, "cor": Color(1.0, 0.85, 0.6, 0.9), "vel": 0.0, "tam": 2.0, "vida": 0.12})


static func poeira(c: Combatente) -> void:
	rajada(c, c.global_position + Vector3.UP * 0.1, {"aditiva": false, "n": 12, "cor": Color(0.75, 0.68, 0.58, 0.5),
		"vel": 2.2, "grav": -0.5, "tam": 0.8, "tam_ini": 0.4, "tam_fim": 1.0, "vida": 0.5, "raio": 0.3, "freio": 4.0})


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
	c.add_child(r)
	r.global_position = c.global_position + Vector3(randf_range(-0.35, 0.35), 2.0, 0)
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
static func corpo_projetil(modelo: String) -> Node3D:
	var n := Node3D.new()
	var tipo: String = Aparencia.ARMAS.get(modelo, {}).get("projetil", "flecha")
	if tipo == "flecha":
		var f: Node3D = (load(Aparencia.KIT + "armas/arrow.gltf") as PackedScene).instantiate()
		f.rotation_degrees.x = -90
		f.scale = Vector3.ONE * 1.1
		n.add_child(f)
	n.add_child(_cauda(Color(1.0, 0.85, 0.6, 0.6), 1.6, 0.05))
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
