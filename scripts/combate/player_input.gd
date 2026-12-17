class_name PlayerInput
extends Node3D
## Lê teclado e mouse e emite Intencao. Também dona da câmera sobre o ombro.

const SENSIBILIDADE := 0.0025
const PITCH_MIN := -60.0
const PITCH_MAX := 35.0

var corpo: Combatente
var yaw := 0.0
var pitch := -10.0
var _braco: SpringArm3D
var camera: Camera3D
var _tremor := 0.0
var _atacar := false
var _esquivar := false
var _trocar := -1


func montar(c: Combatente) -> void:
	corpo = c
	name = "PlayerInput"
	top_level = true
	_braco = SpringArm3D.new()
	_braco.spring_length = 3.6
	_braco.collision_mask = 1
	_braco.margin = 0.2
	var esfera := SphereShape3D.new()
	esfera.radius = 0.25
	_braco.shape = esfera
	add_child(_braco)
	camera = Camera3D.new()
	camera.fov = 70
	camera.current = true
	_braco.add_child(camera)
	yaw = c.rotation.y
	c.add_child(self)


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= ev.relative.x * SENSIBILIDADE
		pitch = clampf(pitch - rad_to_deg(ev.relative.y * SENSIBILIDADE), PITCH_MIN, PITCH_MAX)
	elif ev.is_action_pressed("soltar_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif ev is InputEventMouseButton and ev.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if ev.is_action_pressed("atacar") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_atacar = true
	if ev.is_action_pressed("esquivar"):
		_esquivar = true
	if ev.is_action_pressed("arma_1"):
		_trocar = 0
	if ev.is_action_pressed("arma_2"):
		_trocar = 1


func _process(delta: float) -> void:
	if not is_instance_valid(corpo):
		return
	# Ombro direito: pivô acima e à direita do corpo.
	_tremor = move_toward(_tremor, 0.0, delta * 1.6)
	camera.h_offset = randf_range(-1, 1) * _tremor * 0.16
	camera.v_offset = randf_range(-1, 1) * _tremor * 0.16
	global_position = corpo.global_position + Vector3.UP * 1.75
	rotation = Vector3(deg_to_rad(pitch), yaw, 0)
	_braco.position = Vector3(0.75, 0, 0)


## Tremor curto da câmera ao dar ou receber um golpe.
func tremer(f: float) -> void:
	_tremor = minf(maxf(_tremor, f), 1.0)


func frente_camera() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func ler_intencao() -> Intencao:
	var i := Intencao.new()
	var f := frente_camera()
	var dir := f.cross(Vector3.UP)  # direita
	var eixo := Input.get_vector("mover_esquerda", "mover_direita", "mover_tras", "mover_frente")
	i.mover = (dir * eixo.x + f * eixo.y).limit_length(1.0)
	i.olhar = f
	i.guardar = Input.is_action_pressed("guardar") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	i.atacar = _atacar
	i.esquivar = _esquivar
	i.trocar = _trocar
	_atacar = false
	_esquivar = false
	_trocar = -1
	return i
