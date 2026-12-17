class_name Espectador
extends Node3D
## Câmera que segue um participante por trás. Clique troca de participante.

var resolver: CombatResolver
var alvo: Combatente
var camera: Camera3D
var ativa := false
var _braco: SpringArm3D
var yaw := 0.6
var pitch := -0.35


func montar(r: CombatResolver) -> void:
	resolver = r
	_braco = SpringArm3D.new()
	_braco.spring_length = 6.0
	_braco.collision_mask = 1
	_braco.margin = 0.3
	add_child(_braco)
	camera = Camera3D.new()
	camera.fov = 65
	camera.far = 900
	_braco.add_child(camera)


func ativar() -> void:
	ativa = true
	_garantir_alvo()
	if is_instance_valid(alvo):
		global_position = alvo.global_position + Vector3.UP * 1.6
	camera.current = true


func desativar() -> void:
	if is_instance_valid(alvo) and alvo.visual:
		alvo.visual.esconder_de_perto(9.0)
	ativa = false
	alvo = null


func _vivos() -> Array:
	return resolver.participantes.filter(func(c): return c.estado.vivo())


func _garantir_alvo() -> void:
	if not is_instance_valid(alvo) or not alvo.estado.vivo():
		var v := _vivos()
		if not v.is_empty():
			alvo = v[0]


func mudar(passo: int) -> void:
	var v := _vivos()
	if not v.is_empty():
		if is_instance_valid(alvo) and alvo.visual:
			alvo.visual.esconder_de_perto(9.0)
		alvo = v[posmod(v.find(alvo) + passo, v.size())]


func _unhandled_input(ev: InputEvent) -> void:
	if not ativa:
		return
	if ev.is_action_pressed("atacar"):
		mudar(1)
	elif ev.is_action_pressed("guardar"):
		mudar(-1)
	elif ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= ev.relative.x * 0.003
		pitch = clampf(pitch - ev.relative.y * 0.003, -1.2, 0.4)


func _process(delta: float) -> void:
	if not ativa:
		return
	_garantir_alvo()
	if not is_instance_valid(alvo):
		return
	var k := 1.0 - exp(-8.0 * delta)
	var p := alvo.global_position + Vector3.UP * 1.6
	global_position = p if global_position.distance_to(p) > 15.0 else global_position.lerp(p, k)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		yaw = lerp_angle(yaw, alvo.rotation.y + 0.5, k * 0.25)
	rotation = Vector3(pitch, yaw, 0)
	if alvo.visual:
		alvo.visual.esconder_de_perto(_braco.get_hit_length())
