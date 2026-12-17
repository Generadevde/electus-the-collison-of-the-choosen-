class_name BotBrain
extends Node
## Decide a cada 0,2 s e emite Intencao a cada passo, pelas mesmas regras do jogador.
## Só sabe o que vê (linha de visão) ou o que lembra (última posição).

var corpo: Combatente
var resolver: CombatResolver
var combate: Dictionary
var rng := RandomNumberGenerator.new()

var alvo: Combatente
var ve_alvo := false
var ultima_pos := Vector3.ZERO
var sem_ver := 999.0
var estado_txt := "patrulha"
var _relogio := 0.0
var _prox_decisao := 0.0
var _guardar_em := -1.0
var _ameaca: Combatente
var _destino := Vector3.ZERO
var _caminho := PackedVector3Array()
var _ponto := 0
var _quer_atacar := false
var _parado_em_alcance := false
var _patrulha := Vector3.ZERO


func montar(c: Combatente, r: CombatResolver, semente := 0) -> void:
	corpo = c
	resolver = r
	combate = c.estado.combate
	rng.seed = semente
	name = "BotBrain"
	_prox_decisao = rng.randf() * combate.bot_decision_s
	c.add_child(self)


func ler_intencao() -> Intencao:
	var dt := get_physics_process_delta_time()
	_relogio += dt
	sem_ver += dt
	if _relogio >= _prox_decisao:
		_prox_decisao = _relogio + combate.bot_decision_s
		_decidir()
	var i := Intencao.new()
	i.olhar = corpo.frente
	var alvo_ok := is_instance_valid(alvo) and alvo.estado.vivo()
	if alvo_ok and ve_alvo:
		i.olhar = Regras.horizontal(alvo.global_position - corpo.global_position)
		if not _parado_em_alcance:
			i.mover = _direcao_caminho()
	else:
		i.mover = _direcao_caminho()
		if i.mover.length_squared() > 0.01:
			i.olhar = i.mover
	if _deve_guardar():
		i.guardar = true
		i.mover = Vector3.ZERO
		if is_instance_valid(_ameaca):
			i.olhar = Regras.horizontal(_ameaca.global_position - corpo.global_position)
	elif _quer_atacar and alvo_ok and ve_alvo:
		var ang := Regras.angulo_para(corpo.global_position, corpo.frente, alvo.global_position)
		if ang < 15.0 and corpo.estado.livre():
			i.atacar = true
			_quer_atacar = false
	return i


func _decidir() -> void:
	_escolher_alvo()
	_quer_atacar = false
	if is_instance_valid(alvo) and ve_alvo:
		estado_txt = "combate"
		var arma := corpo.estado.arma_atual()
		var d := Regras.distancia_h(corpo.global_position, alvo.global_position)
		# Para a 90% do alcance e só volta a andar se o alvo sair do alcance: evita tremer.
		if d <= arma.reach_m * combate.bot_approach_factor:
			_parado_em_alcance = true
		elif d > arma.reach_m:
			_parado_em_alcance = false
		_ir_para(alvo.global_position)
		_perceber_ameaca()
		_quer_atacar = _parado_em_alcance and _guardar_em < 0.0
	elif sem_ver <= combate.bot_search_s:
		estado_txt = "procura"
		_parado_em_alcance = false
		_ir_para(ultima_pos)
	else:
		estado_txt = "patrulha"
		_parado_em_alcance = false
		if Regras.distancia_h(corpo.global_position, _patrulha) < 1.0 or _caminho.is_empty():
			_patrulha = Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-9, 9))
		_ir_para(_patrulha)


func _escolher_alvo() -> void:
	var melhor: Combatente = null
	var melhor_d := INF
	for c in resolver.participantes:
		if c == corpo or not c.estado.vivo() or not corpo.estado.pode_atingir(c.estado):
			continue
		var d := Regras.distancia_h(corpo.global_position, c.global_position)
		if d < melhor_d and CombatResolver.tem_visao(corpo, c):
			melhor = c
			melhor_d = d
	ve_alvo = melhor != null
	if melhor:
		alvo = melhor
		ultima_pos = melhor.global_position
		sem_ver = 0.0


## Vê um preparo perto o bastante para ameaçar e agenda a guarda para depois da reação.
func _perceber_ameaca() -> void:
	if _guardar_em >= 0.0:
		return
	var e := alvo.estado
	if e.fase != EstadoCombate.Fase.PREPARO:
		return
	var d := Regras.distancia_h(corpo.global_position, alvo.global_position)
	if d <= e.arma_atual().reach_m + 0.6:
		_ameaca = alvo
		# O passo em que vê já conta, como conta o primeiro passo do golpe no EstadoCombate.
		_guardar_em = _relogio + combate.bot_guard_delay_s - get_physics_process_delta_time()


func _deve_guardar() -> bool:
	if _guardar_em < 0.0:
		return false
	var perigo := is_instance_valid(_ameaca) and _ameaca.estado.vivo() \
			and (_ameaca.estado.fase == EstadoCombate.Fase.PREPARO or _ameaca.estado.fase == EstadoCombate.Fase.ATIVA)
	if not perigo:
		_guardar_em = -1.0
		return false
	return _relogio >= _guardar_em - 0.0001


func _ir_para(p: Vector3) -> void:
	if not _caminho.is_empty() and p.distance_to(_destino) < 0.3 and _ponto < _caminho.size():
		return
	_destino = p
	_caminho = NavigationServer3D.map_get_path(corpo.get_world_3d().navigation_map, corpo.global_position, p, true)
	_ponto = 0


func _direcao_caminho() -> Vector3:
	while _ponto < _caminho.size() and Regras.distancia_h(corpo.global_position, _caminho[_ponto]) < 0.35:
		_ponto += 1
	if _ponto >= _caminho.size():
		return Vector3.ZERO
	return Regras.horizontal(_caminho[_ponto] - corpo.global_position).normalized()
