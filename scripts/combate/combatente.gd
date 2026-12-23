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
var _capsula: CapsuleShape3D
var _forma: CollisionShape3D
var _desde_chao := 0.0         ## segundos fora do chão (tolerância na borda para pular)
var _pulo_guardado := 0.0      ## pulo pedido um instante antes de tocar o chão ainda vale
var _era_direto := false       ## no passo anterior o movimento foi imposto (esquiva, empurrão…)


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
	_capsula = cap
	_forma = forma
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
	# No preparo ainda dá para ajustar a direção (corpo a corpo e tiro); na janela ativa e na recuperação ela trava.
	var girando := not estado.em_golpe() or estado.fase == EstadoCombate.Fase.PREPARO
	if estado.vivo() and girando and estado.fase != EstadoCombate.Fase.ESQUIVA:
		var alvo := Regras.horizontal(intencao.olhar)
		if alvo.length_squared() > 0.0001:
			var ang := frente.signed_angle_to(alvo.normalized(), Vector3.UP)
			var passo := deg_to_rad(GIRO_MAX_GRAUS) * delta
			olhar_para(frente.rotated(Vector3.UP, clampf(ang, -passo, passo)))
			if estado.fase == EstadoCombate.Fase.PREPARO:
				estado.dir_golpe = frente      # o golpe sai para onde o corpo virou durante o preparo
	_postura()
	var v := estado.velocidade_desejada(intencao.mover)
	var no_chao := is_on_floor()
	_desde_chao = 0.0 if no_chao else _desde_chao + delta
	_pulo_guardado = estado.combate.jump_buffer_s if intencao.pular else maxf(_pulo_guardado - delta, 0.0)
	# aceleração curta: sai do parado e freia em uma fração de segundo; no ar, só um pouco de controle.
	# Esquiva, avanço, empurrão, gelo e raízes valem na hora (a distância da esquiva continua exata).
	var direto := not estado.vivo() or estado.fase == EstadoCombate.Fase.ESQUIVA or estado.avanco_s > 0.0 or estado.empurrao_s > 0.0 \
		or estado.congelado_s > 0.0 or estado.preso_s > 0.0 or estado.planando
	if direto or _era_direto:      # ao sair da esquiva ou do empurrão, não desliza além da distância dele
		velocity.x = v.x
		velocity.z = v.z
	else:
		var atual := Vector2(velocity.x, velocity.z)
		var alvo := Vector2(v.x, v.z)
		var acel: float = estado.combate.accel_mps2 if alvo.length_squared() > 0.0001 and alvo.dot(atual) >= 0.0 else estado.combate.decel_mps2
		if not no_chao:
			acel = estado.combate.air_accel_mps2
		atual = atual.move_toward(alvo, acel * delta)
		velocity.x = atual.x
		velocity.z = atual.y
	_era_direto = direto
	estado.pulou = false
	if estado.planando:
		velocity.y = -estado.combate.drop_fall_mps
	elif _pulo_guardado > 0.0 and _desde_chao <= estado.combate.coyote_s and estado.pode_pular():
		velocity.y = estado.combate.jump_mps * sqrt(estado.escala)
		_pulo_guardado = 0.0
		_desde_chao = 1.0
		estado.pulou = true
		estado.pulos += 1
		if estado.agachado:
			_agachar(false)
	elif no_chao:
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


## Corrida e agachamento conforme a intenção e o que o corpo pode fazer agora.
func _postura() -> void:
	var quer_baixo := intencao.agachar and estado.vivo() and not estado.planando and is_on_floor()
	if quer_baixo != estado.agachado:
		if quer_baixo or _cabe_em_pe():
			_agachar(quer_baixo)
	var m := Regras.horizontal(intencao.mover)
	var folego_ok: bool = estado.folego > (0.0 if estado.correndo else estado.combate.sprint_min_stamina)      # sem fôlego, para de correr
	estado.correndo = intencao.correr and estado.vivo() and estado.fase == EstadoCombate.Fase.LIVRE and not estado.agachado \
		and not estado.planando and m.length() > 0.3 and m.normalized().dot(frente) > 0.5 and folego_ok and estado.atordoado_s <= 0.0


func _agachar(sim: bool) -> void:
	estado.agachado = sim
	if _capsula:
		_capsula.height = maxf(altura(), estado.raio * 2.0 + 0.01)
		_forma.position.y = _capsula.height / 2.0


## Há espaço acima para ficar em pé (não levanta embaixo de uma mesa).
func _cabe_em_pe() -> bool:
	if not is_inside_tree():
		return true
	var de := global_position + Vector3.UP * altura()
	var ate := global_position + Vector3.UP * (ALTURA * estado.escala + 0.05)
	var q := PhysicsRayQueryParameters3D.create(de, ate, 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Volta ao jogo no mesmo corpo (treinamento e modos com retorno).
func reviver(pos: Vector3) -> void:
	estado.reviver()
	if estado.agachado:
		_agachar(false)
	estado.correndo = false
	global_position = pos
	velocity = Vector3.ZERO
	collision_layer = 2
	if visual:
		visual.reviver()


func altura() -> float:
	return ALTURA * estado.escala * (estado.combate.crouch_height_factor if estado.agachado else 1.0)


func torso() -> Vector3:
	return global_position + Vector3.UP * estado.combate.torso_height_m * estado.escala * (estado.combate.crouch_height_factor if estado.agachado else 1.0)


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
