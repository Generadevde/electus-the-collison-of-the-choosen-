class_name Espectador
extends Node3D
## Câmera que segue um participante por trás. Usada quando não há jogador vivo.

var resolver: CombatResolver
var alvo: Combatente
var camera: Camera3D
var _braco: SpringArm3D
var yaw := 0.6
var pitch := -0.35


func montar(r: CombatResolver) -> void:
	resolver = r
	_braco = SpringArm3D.new()
	_braco.spring_length = 6.0
	_braco.collision_mask = 1
	add_child(_braco)
	camera = Camera3D.new()
	camera.fov = 65
	_braco.add_child(camera)


func ativar() -> void:
	camera.current = true


func _process(delta: float) -> void:
	if not is_instance_valid(alvo) or not alvo.estado.vivo():
		var vivos := resolver.participantes.filter(func(c): return c.estado.vivo())
		if vivos.is_empty():
			return
		alvo = vivos[0]
	var k := 1.0 - exp(-6.0 * delta)
	global_position = global_position.lerp(alvo.global_position + Vector3.UP * 1.4, k)
	yaw = lerp_angle(yaw, alvo.rotation.y + 0.7, k * 0.3)
	rotation = Vector3(pitch, yaw, 0)
