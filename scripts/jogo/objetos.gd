class_name Objetos
extends Node3D
## Objetos leves da arena que quebram ou escorregam com golpes, tiros e explosões.
## Só entram os módulos com `hp` no catálogo; árvores, casas, muros e pedras não têm e ficam firmes.

const MAX_PEDACOS := 70      ## na arena toda; os mais antigos somem primeiro
const VIDA_PEDACO := 5.0
const CORES := {"madeira": Color(0.36, 0.20, 0.11), "palha": Color(0.74, 0.54, 0.18), "pano": Color(0.66, 0.50, 0.36), "metal": Color(0.50, 0.53, 0.58)}

signal quebrou(indice: int)

var arena: Arena
var vida := {}               ## índice do módulo -> vida que resta
var _corpo := {}             ## índice -> StaticBody3D
var _origem := {}            ## índice -> posição inicial do corpo
var _pecas := {}             ## índice -> [[MultiMesh, instância, transformação], ...]
var _pedacos: Array[RigidBody3D] = []
static var _materiais := {}


func registrar(i: int, corpo: StaticBody3D, hp: float) -> void:
	vida[i] = hp
	_corpo[i] = corpo
	_origem[i] = corpo.position


## Liga cada objeto às suas peças desenhadas em lote.
func por_pecas(donos: Dictionary) -> void:
	for i in donos:
		if vida.has(i):
			_pecas[i] = donos[i]


func inteiro(i: int) -> bool:
	return vida.get(i, 0.0) > 0.0


## Tudo de volta ao lugar, para uma rodada nova.
func restaurar() -> void:
	for p in _pedacos:
		if is_instance_valid(p):
			p.queue_free()
	_pedacos.clear()
	for i in vida:
		vida[i] = _registro(i).hp
		var c: StaticBody3D = _corpo[i]
		c.collision_layer = 1
		c.position = _origem[i]
		_desenhar(i)


func _registro(i: int) -> Dictionary:
	return Dados.catalogo.item(arena.mapa.modules[i].module)


func _desenhar(i: int) -> void:
	var d: Vector3 = _corpo[i].position - _origem[i]
	for p in _pecas.get(i, []):
		var t: Transform3D = p[2]
		p[0].set_instance_transform(p[1], t.translated(d) if inteiro(i) else Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin + Vector3.DOWN * 50.0))


## Dano em um objeto. `dir` é para onde a pancada empurra.
func ferir(i: int, dano: float, dir: Vector3) -> void:
	if not inteiro(i) or dano <= 0.0:
		return
	vida[i] -= dano
	var c: StaticBody3D = _corpo[i]
	if inteiro(i):
		_escorregar(i, Regras.horizontal(dir).normalized() * clampf(dano * 0.018, 0.1, 0.8))
		return
	c.collision_layer = 0
	_desenhar(i)
	_estilhacar(i, dir)
	quebrou.emit(i)


## Arrasta se houver lugar. Em cima de telhado e terraço não escorrega, para não ficar no ar.
func _escorregar(i: int, d: Vector3) -> void:
	var k: Dictionary = arena.mapa.modules[i]
	var c: StaticBody3D = _corpo[i]
	if k.get("y_m", 0.0) > 0.0:
		return
	var espaco := get_world_3d().direct_space_state
	for f in c.get_children():
		var q := PhysicsShapeQueryParameters3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = ((f as CollisionShape3D).shape as BoxShape3D).size * 0.96
		q.shape = caixa
		q.transform = (f as CollisionShape3D).global_transform.translated(d + Vector3.UP * 0.25)
		q.collision_mask = 3
		q.exclude = [c.get_rid()]
		if not espaco.intersect_shape(q, 1).is_empty():
			return
	var p := c.position + d
	var meio: float = arena.mapa.size_m / 2.0 - 1.0
	if absf(p.x) > meio or absf(p.z) > meio:
		return
	p.y = arena.altura(Vector2(p.x, p.z))
	c.position = p
	_desenhar(i)


## Objetos que tocam uma esfera: [índices].
func em_volta(onde: Vector3, raio: float) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var e := SphereShape3D.new()
	e.radius = raio
	q.shape = e
	q.transform.origin = onde
	q.collision_mask = 1
	var r := []
	for x in get_world_3d().direct_space_state.intersect_shape(q, 64):
		var i: int = x.collider.get_meta("modulo", -1)
		if inteiro(i) and not r.has(i):
			r.append(i)
	return r


## Ponto do objeto mais perto de `de`.
func ponto(i: int, de: Vector3) -> Vector3:
	var melhor := Vector3.INF
	for f in _corpo[i].get_children():
		var m: Vector3 = ((f as CollisionShape3D).shape as BoxShape3D).size / 2.0
		var p: Vector3 = f.global_transform * (f.global_transform.affine_inverse() * de).clamp(-m, m)
		if melhor == Vector3.INF or p.distance_squared_to(de) < melhor.distance_squared_to(de):
			melhor = p
	return melhor


## Nada firme entre `de` e o objeto?
func exposto(i: int, de: Vector3) -> bool:
	var p := ponto(i, de)
	if p.distance_to(de) < 0.05:
		return true
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, p + (p - de).normalized() * 0.05, 1))
	return r.is_empty() or r.collider == _corpo[i]


func explodir(onde: Vector3, raio: float, dano: float) -> void:
	for i in em_volta(onde, raio):
		if exposto(i, onde):
			ferir(i, dano, ponto(i, onde) - onde)


## Pedaços com física de verdade. Só enfeite: não colidem com gente nem com tiros.
func _estilhacar(i: int, dir: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var reg := _registro(i)
	var c: StaticBody3D = _corpo[i]
	var k: Dictionary = arena.mapa.modules[i]
	var tam: Vector3 = Vector3(reg.boxes[0].size_xyz[0], reg.boxes[0].size_xyz[1], reg.boxes[0].size_xyz[2]) * k.get("scale", 1.0)
	var centro: Vector3 = c.global_position + Vector3.UP * tam.y * 0.5
	var feito: String = "metal" if Aparencia.pele_em(arena.tema.pele, Vector2(c.position.x, c.position.z)) == "futurista" else reg.get("debris", "madeira")
	var cor: Color = CORES[feito]
	var empurra := Regras.horizontal(dir).normalized() * 2.6
	for n in clampi(int(tam.x * tam.y * tam.z * 2.0), 6, 14):
		var t := Vector3(randf_range(0.12, 0.3), randf_range(0.05, 0.1), randf_range(0.4, 0.9)) if feito in ["madeira", "metal"] else Vector3(randf_range(0.15, 0.35), randf_range(0.08, 0.16), randf_range(0.2, 0.4))
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = 2.0
		var f := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = t
		f.shape = bs
		b.add_child(f)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = t
		mi.mesh = bm
		mi.material_override = _material(feito, cor, n % 3)
		b.add_child(mi)
		add_child(b)
		b.global_position = centro + Vector3(randf_range(-0.35, 0.35) * tam.x, randf_range(-0.3, 0.4) * tam.y, randf_range(-0.35, 0.35) * tam.z)
		b.basis = Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)
		b.linear_velocity = empurra + Vector3(randf_range(-2, 2), randf_range(1.5, 4.5), randf_range(-2, 2))
		b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		_pedacos.append(b)
		var tw := b.create_tween()
		tw.tween_interval(VIDA_PEDACO + randf())
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.5)
		tw.tween_callback(b.queue_free)
	_pedacos = _pedacos.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
	while _pedacos.size() > MAX_PEDACOS:
		_pedacos.pop_front().queue_free()
	Efeitos.rajada(self, centro, {"aditiva": false, "n": 14, "cor": Color(cor.lightened(0.35), 0.55), "vel": 2.2, "grav": -0.2, "tam": 0.9, "tam_ini": 0.4, "tam_fim": 1.3, "vida": 0.9})
	Sons.tocar(c, {"metal": "quebra_metal", "pedra": "quebra_pedra", "vidro": "quebra_vidro"}.get(feito, "quebra"), -5.0 if feito in ["pano", "palha"] else 0.0)


static func _material(feito: String, cor: Color, tom: int) -> StandardMaterial3D:
	var chave := "%s%d" % [feito, tom]
	if not _materiais.has(chave):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor.lightened(tom * 0.12)
		m.roughness = 0.45 if feito == "metal" else 0.9
		m.metallic = 0.4 if feito == "metal" else 0.0
		_materiais[chave] = m
	return _materiais[chave]
