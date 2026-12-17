class_name Combatente
extends CharacterBody3D
## Corpo de um participante. Não decide nada: recebe a intenção do controlador
## e o CombatResolver aplica as regras a cada passo de física.

signal atingido(dano: int, guardado: bool, por: Combatente)
signal apanhou

const ALTURA := 1.8
const GRAVIDADE := 20.0
const GIRO_MAX_GRAUS := 720.0  ## giro do corpo por segundo, igual para jogador e bot

static var com_visual := DisplayServer.get_name() != "headless"  ## sem tela não monta modelos

var estado: EstadoCombate
var controlador: Node          ## PlayerInput ou BotBrain: precisa de ler_intencao() -> Intencao
var intencao := Intencao.new()
var frente := Vector3.FORWARD
var modelo := "cavaleiro"
var cores := {}
var controles_ativos := true
var meio_mapa := INF           ## limite usado na queda, acima das paredes da arena
var visual: VisualCombatente
var percepcao: Percepcao


func configurar(est: EstadoCombate, modelo_visual: String) -> void:
	estado = est
	modelo = modelo_visual
	collision_layer = 2
	collision_mask = 1 | 2
	floor_snap_length = 0.4  # acompanha descidas do relevo
	var forma := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = est.raio
	cap.height = altura()
	forma.shape = cap
	forma.position.y = altura() / 2.0
	add_child(forma)
	if com_visual:
		visual = VisualCombatente.new()
		visual.name = "Visual"
		add_child(visual)
		visual.montar(self)


func olhar_para(dir: Vector3) -> void:
	var d := Regras.horizontal(dir)
	if d.length_squared() > 0.0001:
		frente = d.normalized()
		rotation.y = atan2(-frente.x, -frente.z)


## Lê a intenção do controlador (com comandos desativados vira intenção vazia).
func coletar_intencao() -> Intencao:
	if controles_ativos and controlador and estado.vivo():
		intencao = controlador.ler_intencao()
	else:
		intencao = Intencao.new()
		intencao.olhar = frente
	return intencao


## Gira o corpo (travado durante o golpe) e move com colisão.
func mover(delta: float) -> void:
	# No corpo a corpo a direção trava no início; com arma de projétil dá para ajustar a mira no preparo.
	var girando := not estado.em_golpe() or (estado.a_distancia() and estado.fase == EstadoCombate.Fase.PREPARO)
	if estado.vivo() and girando and estado.fase != EstadoCombate.Fase.ESQUIVA:
		var alvo := Regras.horizontal(intencao.olhar)
		if alvo.length_squared() > 0.0001:
			var ang := frente.signed_angle_to(alvo.normalized(), Vector3.UP)
			var passo := deg_to_rad(GIRO_MAX_GRAUS) * delta
			olhar_para(frente.rotated(Vector3.UP, clampf(ang, -passo, passo)))
	var v := estado.velocidade_desejada(intencao.mover)
	velocity.x = v.x
	velocity.z = v.z
	if estado.planando:
		velocity.y = -estado.combate.drop_fall_mps
	elif is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVIDADE * delta
	move_and_slide()
	if estado.planando:
		global_position.x = clampf(global_position.x, -meio_mapa, meio_mapa)
		global_position.z = clampf(global_position.z, -meio_mapa, meio_mapa)
		if is_on_floor():
			estado.planando = false
			if visual:
				visual.pousar()


## Volta ao jogo no mesmo corpo (treinamento e modos com retorno).
func reviver(pos: Vector3) -> void:
	estado.reviver()
	global_position = pos
	velocity = Vector3.ZERO
	collision_layer = 2
	if visual:
		visual.reviver()


func altura() -> float:
	return ALTURA * estado.escala


func torso() -> Vector3:
	return global_position + Vector3.UP * estado.combate.torso_height_m * estado.escala


func ao_apanhar() -> void:
	if visual:
		visual.apanhar()
	apanhou.emit()


func ao_ser_atingido(dano: int, guardado: bool, por: Combatente = null, com := "", leve := false) -> void:
	if visual and leve:
		Efeitos.numero(self, dano, guardado)
	elif visual:
		visual.reagir(dano, guardado, Dados.catalogo.item(com))
	atingido.emit(dano, guardado, por)


func _process(delta: float) -> void:
	if visual and estado:
		visual.atualizar(delta)
