class_name PlayerInput
extends Node3D
## Lê teclado e mouse e emite Intencao. Também dona da câmera sobre o ombro.

const SENSIBILIDADE := 0.0025
const PITCH_MIN := -60.0
const PITCH_MAX := 35.0

static var mouse_livre := false  ## true quando um painel precisa do ponteiro

var corpo: Combatente
var yaw := 0.0
var pitch := -10.0
var _braco: SpringArm3D
var camera: Camera3D
var _tremor := 0.0
var _atacar := false
var _esquivar := false
var _pular := false
var _trocar := -1
var _apanhar := false
var _descartar := false
var _usar := -1
var _conjurar := -1
var _modo := false
var _recarregar := false
var _ativa := -1
var _disparos := 0
var _ponto_mira := Vector3.ZERO
var primeira := false            ## câmera nos olhos em vez de sobre o ombro
var distancia := 3.6             ## da câmera ao ombro, na terceira pessoa
const DIST_MIN := 1.8
const DIST_MAX := 7.5
const DIST_PASSO := 0.6
var _olho := Vector3.ZERO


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
	camera.far = 900
	camera.current = true
	_braco.add_child(camera)
	yaw = c.rotation.y
	primeira = Preferencias.obter("primeira_pessoa")
	distancia = clampf(Preferencias.obter("camera_dist"), DIST_MIN, DIST_MAX)
	c.add_child(self)


## + aproxima e − afasta. Aproximar além do mínimo entra na primeira pessoa; afastar sai dela.
func zoom(perto: bool) -> void:
	if perto and not primeira and distancia <= DIST_MIN + 0.01:
		primeira = true
	elif not perto and primeira:
		primeira = false
	elif not primeira:
		distancia = clampf(distancia + (-DIST_PASSO if perto else DIST_PASSO), DIST_MIN, DIST_MAX)
	Preferencias.definir("primeira_pessoa", primeira)
	Preferencias.definir("camera_dist", distancia)


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = SENSIBILIDADE * Preferencias.obter("sensibilidade") * (camera.fov / 70.0)
		yaw -= ev.relative.x * sens
		pitch = clampf(pitch - rad_to_deg(ev.relative.y * sens), PITCH_MIN, PITCH_MAX)
	elif ev is InputEventMouseButton and ev.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not mouse_livre:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	if ev.is_action_pressed("atacar") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_atacar = true
	if ev.is_action_pressed("esquivar"):
		_esquivar = true
	if ev.is_action_pressed("pular"):
		_pular = true
	if ev.is_action_pressed("zoom_mais") or ev.is_action_pressed("zoom_menos"):
		zoom(ev.is_action_pressed("zoom_mais"))
	if ev.is_action_pressed("primeira_pessoa"):
		primeira = not primeira
		Preferencias.definir("primeira_pessoa", primeira)
	if ev.is_action_pressed("apanhar"):
		_apanhar = true
	if ev.is_action_pressed("descartar"):
		_descartar = true
	if ev.is_action_pressed("util_1"):
		_usar = 0
	if ev.is_action_pressed("util_2"):
		_usar = 1
	if ev.is_action_pressed("trocar_modo"):
		_modo = true
	if ev.is_action_pressed("recarregar"):
		_recarregar = true
	if ev.is_action_pressed("ativa_arma"):
		_ativa = 0
	if ev.is_action_pressed("ativa_traje"):
		_ativa = 1
	for k in 3:
		if ev.is_action_pressed("magia_%d" % (k + 1)):
			_conjurar = k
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
	rotation = Vector3(deg_to_rad(pitch), yaw, 0)
	var nos_olhos: bool = primeira and corpo.estado.vivo() and corpo.visual != null
	if nos_olhos:   # os olhos seguem a cabeça da animação, um pouco amaciados para não enjoar
		var alvo: Vector3 = corpo.visual.olho() + frente_camera() * 0.14
		_olho = alvo if _olho.distance_to(alvo) > 1.5 else _olho.lerp(alvo, 1.0 - exp(-30.0 * delta))
		global_position = _olho
		_braco.position = Vector3.ZERO
		_braco.spring_length = 0.0
		corpo.visual.primeira_pessoa()
	else:
		global_position = corpo.global_position + Vector3.UP * 1.75
		_braco.position = Vector3(0.75, 0, 0)
		if corpo.visual:
			corpo.visual.esconder_de_perto(_braco.get_hit_length())
	var base_fov := 82.0 if nos_olhos else 70.0
	# Botão direito com arma de projétil aproxima a mira.
	var mirando := corpo.estado.vivo() and corpo.estado.a_distancia() and Input.is_action_pressed("guardar") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	camera.fov = lerpf(camera.fov, _fov_da_mira() if mirando else base_fov, 1.0 - exp(-14.0 * delta))
	if not nos_olhos:
		_braco.spring_length = lerpf(_braco.spring_length, (0.9 if _fov_da_mira() < 30.0 else minf(2.2, distancia)) if mirando else distancia, 1.0 - exp(-14.0 * delta))


func _fov_da_mira() -> float:
	return corpo.estado.arma_atual().get("zoom_fov", 45.0)


## Tremor curto da câmera ao dar ou receber um golpe.
func tremer(f: float) -> void:
	_tremor = minf(maxf(_tremor, f), 1.0)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(corpo) or not corpo.estado.vivo():
		return
	# Coice: a mira sobe um pouco a cada tiro, menos com o zoom.
	if corpo.estado.disparos != _disparos:
		_disparos = corpo.estado.disparos
		var forca: float = corpo.estado.arma_atual().get("kick", 0.0) * camera.fov / 70.0
		pitch = clampf(pitch + forca, PITCH_MIN, PITCH_MAX)
		yaw += deg_to_rad(forca * randf_range(-0.35, 0.35))
	# Ponto sob a mira: primeiro corpo ou parede à frente do personagem.
	var de := camera.global_position
	var dir := -camera.global_transform.basis.z
	var ini := de + dir * (_braco.get_hit_length() + 0.6)
	var q := PhysicsRayQueryParameters3D.create(ini, de + dir * 120.0, 1 | 2, [corpo.get_rid()])
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	_ponto_mira = r.position if r else de + dir * 120.0


func frente_camera() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func ler_intencao() -> Intencao:
	var i := Intencao.new()
	i.atacando = Input.is_action_pressed("atacar") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	i.trocar_modo = _modo
	i.recarregar = _recarregar
	i.ativa = _ativa
	_modo = false
	_recarregar = false
	_ativa = -1
	var f := frente_camera()
	var dir := f.cross(Vector3.UP)  # direita
	var eixo := Input.get_vector("mover_esquerda", "mover_direita", "mover_tras", "mover_frente")
	i.mover = (dir * eixo.x + f * eixo.y).limit_length(1.0)
	i.olhar = f
	i.guardar = Input.is_action_pressed("guardar") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	i.atacar = _atacar
	i.esquivar = _esquivar
	i.pular = _pular
	i.correr = Input.is_action_pressed("correr")
	i.agachar = Input.is_action_pressed("agachar")
	i.trocar = _trocar
	i.mira = _ponto_mira
	i.apanhar = _apanhar
	i.descartar = _descartar
	i.usar = _usar
	i.conjurar = _conjurar
	for k in 3:
		i.segurar = i.segurar or Input.is_action_pressed("magia_%d" % (k + 1))
	_conjurar = -1
	_apanhar = false
	_descartar = false
	_usar = -1
	_atacar = false
	_esquivar = false
	_pular = false
	_trocar = -1
	return i
