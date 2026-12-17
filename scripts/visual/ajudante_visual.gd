class_name AjudanteVisual
extends RefCounted
## Aparência das criaturas, torretas e torres de bônus. Só desenho; as regras ficam em Ajudantes.

const CORPO := {"fogo": [Color(0.16, 0.05, 0.03), Color(1.0, 0.32, 0.06), 1.3], "gelo": [Color(0.55, 0.82, 0.95), Color(0.2, 0.55, 0.9), 0.35], "raio": [Color(0.16, 0.12, 0.34), Color(0.55, 0.45, 1.0), 1.2],
	"natureza": [Color(0.24, 0.33, 0.12), Color(0.3, 0.7, 0.15), 0.25], "vento": [Color(0.78, 0.93, 0.9), Color(0.5, 0.9, 0.85), 0.4], "terra": [Color(0.42, 0.29, 0.18), Color(0.5, 0.28, 0.1), 0.12],
	"luz": [Color(1.0, 0.86, 0.5), Color(1.0, 0.72, 0.25), 0.9], "sombra": [Color(0.06, 0.03, 0.1), Color(0.5, 0.12, 0.85), 0.8]}


static func criar(no: Node, a: Dictionary, resolver: CombatResolver) -> Node3D:
	if Efeitos.sem_tela():
		return null
	var n := Node3D.new()
	n.position = a.pos
	no.add_child(n)
	var m: Dictionary = a.m
	match a.op:
		"turret": _torreta(n, m)
		"totem": _torre(n, m)
		"summon": _criatura(n, m)
	n.scale = Vector3.ONE * 0.01
	n.create_tween().tween_property(n, "scale", Vector3.ONE * a.tam * (0.9 + 0.2 * m.recipe.power), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	MagiaVisual.impacto(no, a.pos + Vector3.UP * 0.5, 1.1, m)
	_barra(n, a, resolver)
	return n


static func _material(m: Dictionary) -> StandardMaterial3D:
	var c: Array = CORPO[MagiaVisual.tipo(m)]
	var x := StandardMaterial3D.new()
	x.albedo_color = c[0]
	x.roughness = 0.35 if MagiaVisual.tipo(m) in ["gelo", "raio", "luz"] else 0.85
	x.rim_enabled = true
	x.rim = 1.0
	x.rim_tint = 0.2
	x.emission_enabled = true
	x.emission = c[1]
	x.emission_energy_multiplier = c[2]
	return x


static func _pedra() -> StandardMaterial3D:
	var x := StandardMaterial3D.new()
	x.albedo_color = Color(0.27, 0.28, 0.32)
	x.roughness = 0.8
	x.metallic = 0.2
	return x


static func _aceso(cor: Color, forca := 1.7) -> StandardMaterial3D:
	var x := StandardMaterial3D.new()
	x.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	x.albedo_color = Color(cor.r * forca, cor.g * forca, cor.b * forca)
	return x


static func _cilindro(pai: Node3D, baixo: float, cima: float, alto: float, y: float, mat: Material, lados := 8) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = baixo
	c.top_radius = cima
	c.height = alto
	c.radial_segments = lados
	c.rings = 1
	var r := MeshInstance3D.new()
	r.mesh = c
	r.material_override = mat
	r.position.y = y + alto / 2.0
	pai.add_child(r)
	return r


## Peças do elemento espetadas em roda. `fora`: quanto se abrem.
static func _pecas(pai: Node3D, m: Dictionary, n: int, raio: float, y: float, alto: float, fora: float) -> Node3D:
	var ts := []
	var fino := 0.3 if MagiaVisual.tipo(m) == "luz" else 1.0
	for i in n:
		var ang := TAU * i / n
		var d := Vector3(cos(ang), 0, sin(ang))
		ts.append(Transform3D((Basis(Vector3.UP.cross(d).normalized(), fora) * Basis(Vector3.UP, ang)).scaled_local(Vector3(alto * fino, alto, alto * fino)), d * raio + Vector3.UP * y))
	var r := MagiaVisual._varias(MagiaVisual._nome_peca(m), MagiaVisual._mat_peca(m), ts)
	pai.add_child(r)
	return r


static func _nucleo(pai: Node3D, m: Dictionary, raio: float, y: float) -> void:
	var cor := Color(m.color)
	var miolo := MagiaVisual._bola(raio, Color(cor.lerp(Color.WHITE, 0.35)) * 1.5 if MagiaVisual.tipo(m) != "sombra" else Color(0.05, 0.01, 0.09))
	miolo.position.y = y
	pai.add_child(miolo)
	var halo := MagiaVisual._bola(raio * 1.5, Color(cor, 0.35))
	halo.position.y = y
	pai.add_child(halo)


static func _particulas(m: Dictionary, n: int, raio: float) -> CPUParticles3D:
	var x: Dictionary = MagiaVisual.MOLDE.get(MagiaVisual.tipo(m), {})
	return MagiaVisual.emissor({"n": n, "vida": 1.1, "cor": x.get("brilho", Color(m.color).lightened(0.3)), "vel": 1.0, "abertura": 35.0, "tam": 0.1, "raio": raio})


static func _torreta(n: Node3D, m: Dictionary) -> void:
	var cor := Color(m.color)
	var pedra := _pedra()
	_cilindro(n, 0.55, 0.42, 0.22, 0.0, pedra)
	_cilindro(n, 0.26, 0.18, 0.8, 0.2, pedra)
	_cilindro(n, 0.25, 0.25, 0.06, 0.55, _aceso(cor))
	_pecas(n, m, 6, 0.42, 0.12, 0.38, 0.45)
	var cab := Node3D.new()
	cab.name = "Cabeca"
	cab.position.y = 1.3
	n.add_child(cab)
	_nucleo(cab, m, 0.2, 0.0)
	# Aro e cano apontados para a frente (-Z).
	var cano := Node3D.new()
	cano.rotation.x = -PI / 2
	cab.add_child(cano)
	_cilindro(cano, 0.13, 0.1, 0.5, 0.1, pedra)
	_cilindro(cano, 0.16, 0.16, 0.07, 0.56, _aceso(cor))
	var asa := _pecas(cab, m, 4, 0.16, 0.0, 0.5, 0.9)
	asa.rotation.x = PI / 2
	var p := _particulas(m, 10, 0.3)
	p.position.y = 1.3
	n.add_child(p)


static func _torre(n: Node3D, m: Dictionary) -> void:
	var cor := Color(m.color)
	var pedra := _pedra()
	_cilindro(n, 0.62, 0.5, 0.2, 0.0, pedra, 4)
	_cilindro(n, 0.36, 0.2, 1.7, 0.2, pedra, 4)
	_cilindro(n, 0.36, 0.34, 0.07, 0.5, _aceso(cor), 4)
	_cilindro(n, 0.28, 0.27, 0.07, 1.25, _aceso(cor), 4)
	_pecas(n, m, 6, 0.5, 0.05, 0.5, 0.35)
	var alto := Node3D.new()
	n.add_child(alto)
	alto.position.y = 2.35
	_nucleo(alto, m, 0.17, 0.0)
	_pecas(alto, m, 5, 0.26, -0.1, 0.42, 0.5)
	alto.create_tween().set_loops().tween_property(alto, "rotation:y", TAU, 5.0).as_relative()
	var chao := MagiaVisual._chao(n, n.position, m.totem.radius_m, m)
	(chao.material_override as ShaderMaterial).set_shader_parameter("forca", 0.3)
	chao.top_level = true
	n.add_child(chao)
	var p := _particulas(m, 18, m.totem.radius_m * 0.6)
	n.add_child(p)


## Corpo animado feito do elemento, com peças nos ombros, na cabeça e nas mãos.
static func _criatura(n: Node3D, m: Dictionary) -> void:
	var corpo := (load(Aparencia.PERSONAGENS.lutador) as PackedScene).instantiate() as Node3D
	corpo.scale = Vector3.ONE * Aparencia.ESCALA_PERSONAGEM
	corpo.rotation.y = PI
	n.add_child(corpo)
	var mat := _material(m)
	for x in corpo.find_children("*", "MeshInstance3D", true, false):
		x.material_override = mat
	var esq: Skeleton3D = corpo.find_children("*", "Skeleton3D", true, false)[0]
	for o in [["head", 6, 0.16, 0.25, 0.4, 0.25], ["chest", 7, 0.3, 0.15, 0.55, 0.8], ["handslot.r", 5, 0.1, 0.0, 0.4, 0.5], ["handslot.l", 5, 0.1, 0.0, 0.4, 0.5]]:
		if esq.find_bone(o[0]) < 0:
			continue
		var b := BoneAttachment3D.new()
		esq.add_child(b)
		b.bone_name = o[0]
		_pecas(b, m, o[1], o[2], o[3], o[4] * (1.0 if o[0] != "chest" or MagiaVisual.tipo(m) != "vento" else 0.7), o[5])
	var t: AnimationPlayer = corpo.find_children("*", "AnimationPlayer", true, false)[0]
	for nome in ["Idle", "Running_A"]:
		t.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	t.play("Idle")
	n.set_meta("anim", t)
	var p := _particulas(m, 12, 0.4)
	p.position.y = 0.6
	n.add_child(p)


static func _barra(n: Node3D, a: Dictionary, resolver: CombatResolver) -> void:
	var meu := false
	for c in resolver.participantes:
		if c.controlador is PlayerInput:
			meu = c == a.c or c.estado.equipe >= 0 and c.estado.equipe == a.c.estado.equipe
	var b := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.18)
	b.mesh = q
	b.position.y = {"summon": 2.15, "turret": 2.0, "totem": 3.1}[a.op]
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/visual/barra_vida.gdshader")
	mat.set_shader_parameter("cor", Color(0.25, 0.85, 0.4) if meu else Color(0.92, 0.25, 0.2))
	b.material_override = mat
	n.add_child(b)
	n.set_meta("barra", mat)


static func mover(a: Dictionary, delta: float) -> void:
	if a.no == null or not is_instance_valid(a.no):
		return
	var n: Node3D = a.no
	(n.get_meta("barra") as ShaderMaterial).set_shader_parameter("vida", a.hp / a.hp_max)
	var giro := atan2(-a.frente.x, -a.frente.z)
	if a.op == "turret":
		var cab: Node3D = n.get_node("Cabeca")
		cab.rotation.y = lerp_angle(cab.rotation.y, giro, 1.0 - exp(-14.0 * delta))
	elif a.op == "summon":
		n.global_position = n.global_position.lerp(a.pos, 1.0 - exp(-20.0 * delta)) if n.global_position.distance_to(a.pos) < 3.0 else a.pos
		n.rotation.y = giro
		var t: AnimationPlayer = n.get_meta("anim")
		if not t.current_animation.begins_with("Unarmed"):
			t.play("Running_A" if a.andando else "Idle", 0.15)


static func atirou(a: Dictionary) -> void:
	if a.no == null or MagiaVisual._fora(a.no, a.pos):
		return
	var cab: Node3D = a.no.get_node("Cabeca")
	cab.rotation.y = atan2(-a.frente.x, -a.frente.z)
	var tw := cab.create_tween()
	tw.tween_property(cab, "position", Vector3.UP * 1.3 - a.frente * 0.22, 0.05)
	tw.tween_property(cab, "position", Vector3.UP * 1.3, 0.25)
	Efeitos.rajada(a.no, a.pos + Vector3.UP * 1.3 * a.tam + a.frente * 0.6, {"n": 10, "cor": Color(a.m.color), "vel": 2.5, "dir": a.frente, "abertura": 35.0, "tam": 0.14, "vida": 0.3})
	MagiaVisual._som(a.no, a.pos, "mg_" + MagiaVisual.tipo(a.m), -14.0)


static func bateu(a: Dictionary) -> void:
	if a.no == null:
		return
	var t: AnimationPlayer = a.no.get_meta("anim")
	t.play("Unarmed_Melee_Attack_Punch_A", 0.05, 2.2)
	t.seek(0.35, true)  # o soco encosta junto com o dano
	if not MagiaVisual._fora(a.no, a.pos):
		MagiaVisual.impacto(a.no, a.pos + a.frente * 1.0 + Vector3.UP * 1.1, 0.6, a.m)


static func encerrar(n: Node3D) -> void:
	for x in n.get_children():
		if x is CPUParticles3D:
			x.emitting = false
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(0.7, 0.01, 0.7), 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)


## Aura discreta de quem está com bônus.
static func aura(cor: Color) -> Node3D:
	var n := Node3D.new()
	n.add_child(MagiaVisual.emissor({"n": 12, "vida": 1.2, "cor": cor.lightened(0.2), "vel": 1.1, "abertura": 12.0, "tam": 0.09, "raio": 0.45}))
	var anel := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.5
	t.outer_radius = 0.54
	t.rings = 32
	t.ring_segments = 4
	anel.mesh = t
	anel.position.y = 0.08
	anel.material_override = _aceso(cor, 1.3)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(anel)
	return n


## Anéis de energia em volta de quem está paralisado.
static func paralisia() -> Node3D:
	var n := Node3D.new()
	for k in 3:
		var anel := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.5
		t.outer_radius = 0.55
		t.rings = 28
		t.ring_segments = 4
		anel.mesh = t
		anel.position.y = 0.45 + k * 0.5
		anel.rotation = Vector3(0.22 * (k - 1), 0, 0.18 * (1 - k))
		anel.material_override = _aceso(Color(1.0, 0.9, 0.45), 1.5)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(anel)
	n.add_child(MagiaVisual.emissor({"n": 14, "vida": 0.4, "cor": Color(1.0, 0.95, 0.6), "vel": 1.6, "abertura": 180.0, "tam": 0.1, "caixa": Vector3(0.4, 0.8, 0.4)}))
	n.get_child(3).position.y = 0.9
	n.ready.connect(func(): n.create_tween().set_loops().tween_property(n, "rotation:y", TAU, 1.2).as_relative())
	return n
