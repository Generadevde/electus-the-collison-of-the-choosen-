class_name BotBrain
extends Node
## Decide em intervalos e emite Intencao a cada passo, pelas mesmas regras do jogador.
## Só sabe o que a Percepcao diz: visto, ouvido ou lembrado.

var corpo: Combatente
var resolver: CombatResolver
var combate: Dictionary
var rng := RandomNumberGenerator.new()
var dif: Dictionary          ## dificuldade (reação, precisão, memória)
var perfil: Dictionary       ## preferências (recuar, engajar, saquear, perseguir)
var areas: Array = []        ## lugares conhecidos do mapa, para explorar
var percepcao: Percepcao

var alvo: Combatente
var ve_alvo := false
var ultima_pos := Vector3.ZERO
var sem_ver := 999.0
var estado_txt := "explorar"
var _relogio := 0.0
var _prox_decisao := 0.0
var _guardar_em := -1.0
var _ameaca: Combatente
var _ignorar_ameaca := 0     ## uid + golpe já avaliado
var _destino := Vector3.INF
var _caminho := PackedVector3Array()
var _ponto := 0
var _prox_caminho := 0.0
static var _pedidos := [-1, 0, 0]   ## [passo de física, pedidos de caminho feitos nele, hora do primeiro] (todos os bots)
var _quer_atacar := false
var _carregar := false      ## segura o golpe corpo a corpo até sair pesado (para quebrar guarda)
var _parado_em_alcance := false
var _explorar := Vector3.INF
var _lado := 1.0
var _erro := Vector3.ZERO
var _trocar := -1
var _usar := -1
var _conjurar := -1
var _ativa := -1
var _trocar_modo := false
var _segurar_ate := 0.0      ## arma automática: solta o gatilho depois deste instante
var _fugir_da_area := false
var _apanhar := false
var _item_alvo := 0
var _esquivar := false
var _pular := false          ## pula no próximo passo (empacou, ou foge de um tiro)
var _recuo_ate := 0.0
var _pos_ref := Vector3.ZERO
var _t_ref := 0.0
var _desvio_ate := 0.0
var _desvio := Vector3.ZERO
var _pouso := Vector3.INF
var arma_fixa := true        ## no duelo a arma é a da rodada
var cacador := false         ## adversário de onda: sabe por onde anda o alvo mais próximo
var _itens_ruins := {}       ## uid -> até quando ignorar


func montar(c: Combatente, r: CombatResolver, semente := 0, dificuldade := {}, perfil_bot := {}, lugares := []) -> void:
	corpo = c
	resolver = r
	combate = c.estado.combate
	rng.seed = semente
	name = "BotBrain"
	# Sem dificuldade escolhida valem os números do guia do Marco 1.
	dif = dificuldade if not dificuldade.is_empty() else {"decision_s": combate.bot_decision_s, "reaction_s": combate.bot_guard_delay_s,
		"aim_error_deg": 2.0, "memory_s": combate.bot_search_s, "guard_chance": 1.0}
	perfil = perfil_bot if not perfil_bot.is_empty() else {"retreat_hp": 0.0, "engage_m": 200.0, "loot_m": 20.0, "pursue": 1.0}
	areas = lugares
	percepcao = Percepcao.new(c, r, dif.memory_s)
	_prox_decisao = rng.randf() * dif.decision_s
	_lado = 1.0 if rng.randf() < 0.5 else -1.0
	c.atingido.connect(_ao_ser_atingido)
	c.add_child(self)


## Esquece tudo ao voltar ao jogo em outro lugar.
func reiniciar() -> void:
	percepcao.conhecidos.clear()
	alvo = null
	ve_alvo = false
	sem_ver = 999.0
	_caminho = PackedVector3Array()
	_destino = Vector3.INF
	_explorar = Vector3.INF
	_guardar_em = -1.0
	_recuo_ate = 0.0
	_quer_atacar = false
	_parado_em_alcance = false


func _aliados() -> Array:
	if corpo.estado.equipe < 0:
		return []
	return resolver.participantes.filter(func(c): return c != corpo and c.estado.equipe == corpo.estado.equipe and c.estado.vivo())


## Quem a equipe segue: o primeiro vivo da lista, que é o jogador quando ele está nela. null se for este bot.
func _lider() -> Combatente:
	for c in resolver.participantes:
		if c.estado.vivo() and c.estado.equipe == corpo.estado.equipe:
			return null if c == corpo else c
	return null


func _seguir(lider: Combatente) -> void:
	estado_txt = "seguir"
	var folga := 6.0 if perfil.get("support", 0.0) > 0.0 else 12.0
	var p := lider.global_position
	if _explorar == Vector3.INF or Regras.distancia_h(_explorar, p) > folga or Regras.distancia_h(corpo.global_position, _explorar) < 1.5 or _caminho.is_empty():
		_explorar = _dentro(p + Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(2.5, folga * 0.8))
	_ir_para(_explorar)


func _ao_ser_atingido(_d: int, _g: bool, por: Combatente) -> void:
	percepcao.avisar(por)


func ler_intencao() -> Intencao:
	var dt := get_physics_process_delta_time()
	_relogio += dt
	sem_ver += dt
	if corpo.estado.planando:
		return _planar()
	if _relogio >= _prox_decisao:
		# Explorando sem ninguém conhecido por perto, decide com metade da frequência (só poupa processamento:
		# ao ver ou ouvir alguém volta ao ritmo da dificuldade; a ameaça de golpe usa a mesma decisão de sempre).
		var sozinho := estado_txt == "explorar" and percepcao.conhecidos.is_empty()
		_prox_decisao = _relogio + dif.decision_s * (2.0 if sozinho else 1.0)
		_decidir()
	var i := Intencao.new()
	i.olhar = corpo.frente
	i.trocar = _trocar
	i.usar = _usar
	i.conjurar = _conjurar
	_conjurar = -1
	i.ativa = _ativa
	_ativa = -1
	i.trocar_modo = _trocar_modo
	_trocar_modo = false
	i.apanhar = _apanhar
	_trocar = -1
	_usar = -1
	_apanhar = false
	var alvo_ok := is_instance_valid(alvo) and alvo.estado.vivo()
	i.mover = _direcao_caminho()
	if alvo_ok and ve_alvo and estado_txt == "combate":
		i.olhar = Regras.horizontal(alvo.global_position - corpo.global_position)
		if _parado_em_alcance:
			i.mover = Vector3.ZERO
			if corpo.estado.a_distancia():
				i.mover = i.olhar.normalized().cross(Vector3.UP) * _lado * 0.7
	elif i.mover.length_squared() > 0.01:
		i.olhar = i.mover
	if resolver.campo.saida(corpo) != Vector3.ZERO and _fugir_da_area:
		i.mover = resolver.campo.saida(corpo)
	elif corpo.estado.livre() and not corpo.estado.a_distancia() and resolver.campo.barrado(corpo.global_position, i.mover):
		i.atacar = true  # parede mágica no caminho: quebra
		i.olhar = i.mover
	elif corpo.estado.livre() and not corpo.estado.a_distancia() and not (alvo_ok and ve_alvo and Regras.distancia_h(corpo.global_position, alvo.global_position) < corpo.estado.arma_atual().reach_m + 1.0):
		var aj := resolver.campo.ajudas.perto_de(corpo, corpo.estado.arma_atual().reach_m * 0.9)
		if not aj.is_empty():  # criatura, torreta ou torre inimiga a um passo
			i.olhar = Regras.horizontal(aj.pos - corpo.global_position)
			i.atacar = Regras.angulo_para(corpo.global_position, corpo.frente, aj.pos) < 20.0
	if corpo.estado.conjurando >= 0:
		var mg: Dictionary = corpo.estado.magias[corpo.estado.conjurando]
		i.segurar = not Magia.toque(mg, "carregar").is_empty() and alvo_ok and ve_alvo
	if alvo_ok and ve_alvo and (corpo.estado.canal_s > 0.0 or corpo.estado.conjurando >= 0):
		i.olhar = Regras.horizontal(alvo.global_position - corpo.global_position)
		i.mira = alvo.torso() + _erro * Regras.distancia_h(corpo.global_position, alvo.global_position)
		if corpo.estado.conjurando >= 0 and corpo.estado.magias[corpo.estado.conjurando].operation == "wall":
			i.mira = corpo.global_position.lerp(alvo.global_position, 0.45)
	var tiro: Dictionary = corpo.estado.magias[corpo.estado.conjurando] if corpo.estado.conjurando >= 0 else corpo.estado.arma_atual()
	if tiro.has("projectile") and alvo_ok and ve_alvo:
		i.mira = _mirar(tiro.projectile)
	# corre quando o destino ainda está longe (mesma regra do jogador: só para a frente e fora do golpe)
	i.correr = _destino != Vector3.INF and not _parado_em_alcance and Regras.distancia_h(corpo.global_position, _destino) > combate.bot_sprint_m
	if _pular:
		_pular = false
		i.pular = true
	if _esquivar:
		_esquivar = false
		i.esquivar = true
		if is_instance_valid(_ameaca):
			i.mover = (corpo.global_position - _ameaca.global_position).normalized()
	elif _deve_guardar():
		i.guardar = true
		i.mover = Vector3.ZERO
		if is_instance_valid(_ameaca):
			i.olhar = Regras.horizontal(_ameaca.global_position - corpo.global_position)
	elif _relogio < _segurar_ate and alvo_ok and ve_alvo and corpo.estado.arma_atual().get("auto", false):
		i.atacando = Regras.angulo_para(corpo.global_position, corpo.frente, alvo.global_position) < 15.0
	elif _quer_atacar and alvo_ok and ve_alvo:
		var ang := Regras.angulo_para(corpo.global_position, corpo.frente, alvo.global_position)
		if ang < 15.0 and corpo.estado.livre():
			i.atacar = true
			_quer_atacar = false
			# contra quem está na guarda, às vezes carrega o golpe pesado (mesma tecla segurada do jogador)
			_carregar = not corpo.estado.a_distancia() and alvo.estado.fase == EstadoCombate.Fase.GUARDA and rng.randf() < dif.guard_chance * 0.8
			_segurar_ate = _relogio + 0.7
			var e := deg_to_rad(dif.aim_error_deg)
			_erro = Vector3(rng.randfn(0, e), rng.randfn(0, e * 0.5), rng.randfn(0, e))
	if _carregar:
		if corpo.estado.fase == EstadoCombate.Fase.PREPARO or i.atacar:
			i.atacando = true
		else:
			_carregar = false
	return i


## Queda aérea: escolhe onde pousar e plana até lá.
func _planar() -> Intencao:
	if _pouso == Vector3.INF:
		_pouso = _novo_lugar()
	var i := Intencao.new()
	i.mover = (Regras.horizontal(_pouso - corpo.global_position) / 3.0).limit_length(1.0)
	i.olhar = i.mover if i.mover.length_squared() > 0.01 else corpo.frente
	return i


## Ponto de mira: antecipa o movimento visto, compensa a queda e erra conforme a dificuldade.
func _mirar(p: Dictionary) -> Vector3:
	var de := corpo.torso()
	var ate := alvo.torso()
	var t: float = de.distance_to(ate) / p.speed_mps
	ate += Regras.horizontal(alvo.velocity) * t
	ate.y += 0.5 * p.gravity * t * t
	return ate + _erro * de.distance_to(ate)


func _decidir() -> void:
	_fugir_da_area = rng.randf() < dif.guard_chance + 0.25
	percepcao.atualizar()
	if cacador and percepcao.inimigos().is_empty():
		var perto: Combatente
		for c in resolver.participantes:
			if c.estado.vivo() and corpo.estado.pode_atingir(c.estado) and (perto == null or Regras.distancia_h(corpo.global_position, c.global_position) < Regras.distancia_h(corpo.global_position, perto.global_position)):
				perto = c
		percepcao.avisar(perto)
	_escolher_alvo()
	_quer_atacar = false
	var e := corpo.estado
	if ve_alvo:
		_perceber_ameaca()
	if _destravar():
		return
	var d := INF
	if is_instance_valid(alvo):
		d = Regras.distancia_h(corpo.global_position, alvo.global_position if ve_alvo else ultima_pos)
	if ve_alvo and not e.a_distancia() and absf(corpo.global_position.y - alvo.global_position.y) > combate.melee_height_m:
		d = maxf(d, 6.0)  # em outro andar: dá a volta pela escada em vez de parar embaixo
	_guardar_energia(d)
	var fracao := float(e.vida + e.protecao) / e.vida_max
	var z := resolver.zona
	if z and _zona_apertando(z) and not (ve_alvo and d < 3.5):
		estado_txt = "zona"
		_parado_em_alcance = false
		var c := Vector3(z.centro_alvo.x, 0, z.centro_alvo.y)
		var dir := Regras.horizontal(corpo.global_position - c).limit_length(maxf(z.raio_alvo * 0.6, 0.0))
		_ir_para(_no_chao(c + dir))
		_cuidar_de_si(d)
		return
	if ve_alvo and perfil.retreat_hp > 0.0 and fracao < perfil.retreat_hp and alvo.estado.vida + alvo.estado.protecao > 30 \
			and (_tem_util() >= 0 or rng.randf() < 0.6) and _relogio > _recuo_ate + 6.0:
		_recuo_ate = _relogio + 3.5
	if _relogio < _recuo_ate and is_instance_valid(alvo):
		estado_txt = "recuar"
		_parado_em_alcance = false
		var fuga := Regras.horizontal(corpo.global_position - (alvo.global_position if ve_alvo else ultima_pos)).normalized()
		_ir_para(_dentro(corpo.global_position + fuga.rotated(Vector3.UP, 0.5 * _lado) * 14.0))
		_cuidar_de_si(d)
		return
	var desarmado: bool = e.armas[0].is_empty() and e.armas[1].is_empty()
	if resolver.loot and (not ve_alvo or d > (2.0 if desarmado else 18.0) or desarmado and _arma_a_mao()) and _coletar(desarmado):
		return
	if ve_alvo and (d <= perfil.engage_m or sem_ver < 0.5 and d < 12.0):
		_combater(d)
		return
	_parado_em_alcance = false
	if _cuidar_de_si(d):
		return
	if is_instance_valid(alvo) and cacador:
		estado_txt = "procura"
		_ir_para(ultima_pos)
		return
	if is_instance_valid(alvo) and sem_ver <= dif.memory_s and rng.randf() < maxf(perfil.pursue, 0.05) + (0.5 if estado_txt == "procura" else 0.0):
		estado_txt = "procura"
		_ir_para(ultima_pos)
		return
	if corpo.estado.equipe >= 0:
		var lider := _lider()
		if lider:
			_seguir(lider)
			return
	estado_txt = "explorar"
	if _explorar == Vector3.INF or Regras.distancia_h(corpo.global_position, _explorar) < 2.5 or _caminho.is_empty():
		_explorar = _no_chao(_novo_lugar())
	_ir_para(_explorar)


## Sem ninguém por perto, desliga as passivas para a energia voltar.
func _guardar_energia(d: float) -> void:
	var i := corpo.estado.ligadas.find(true)
	if i >= 0 and d > 26.0 and corpo.estado.recargas[i] <= 0.0:
		_conjurar = i


## Escolhe a magia pela situação: domo sob ataque, pulso com alguém colado, orbe a média distância.
func _pensar_magia(d: float) -> void:
	var e := corpo.estado
	if e.magias.is_empty() or not e.livre():
		return
	var ini := rng.randi() % e.magias.size() if e.magias.any(func(x): return x.has("recipe")) else 0
	for k in e.magias.size():
		var i := (k + ini) % e.magias.size()
		var m: Dictionary = e.magias[i]
		if e.recargas[i] > 0.0 or e.energia < m.cost:
			continue
		var ataque := alvo.estado.em_golpe() and d < 4.0
		match m.operation:
			"passive":
				# Liga com energia sobrando e alguém por perto; desliga em _guardar_energia.
				if not e.ligadas[i] and e.energia > 60.0 and d < 20.0 and rng.randf() < 0.4:
					_conjurar = i
			"shield":
				var socorro: bool = perfil.get("support", 0.0) > 0.0 and _aliados().any(func(a): return a.estado.vida < a.estado.vida_max * 0.7 and a.estado.escudo == 0 and Regras.distancia_h(a.global_position, corpo.global_position) < m.shield.radius_m)
				if socorro or e.escudo == 0 and (ataque or e.vida < e.vida_max * 0.6) and d < 12.0 and rng.randf() < 0.5:
					_conjurar = i
			"pulse":
				if d < m.pulse.radius_m * 0.85 and (ataque or e.vida < e.vida_max * 0.4 or m.has("reserved")) and rng.randf() < 0.45:
					_conjurar = i
			"summon", "turret", "totem":
				if d < 18.0 and resolver.campo.ajudas.de(corpo, m.operation).is_empty() and rng.randf() < 0.45:
					_conjurar = i
			"cone":
				if d < m.cone.reach_m * 0.85 and rng.randf() < 0.5:
					_conjurar = i
			"zone":
				if d > 2.5 and d < m.zone.reach_m and rng.randf() < 0.35:
					_conjurar = i
			"rain":
				if d > 4.0 and d < m.rain.reach_m and rng.randf() < 0.4:
					_conjurar = i
			"trap":
				if d < 14.0 and rng.randf() < 0.25:
					_conjurar = i
			"beam":
				if d > 2.5 and d < m.beam.reach_m * 0.85 and rng.randf() < 0.45:
					_conjurar = i
					var er := deg_to_rad(dif.aim_error_deg)
					_erro = Vector3(rng.randfn(0, er), rng.randfn(0, er * 0.5), rng.randfn(0, er))
			"wall":
				var foge: bool = e.vida < e.vida_max * 0.5 and d > 3.0 and d < 12.0
				if (foge or alvo.estado.a_distancia() and d > 6.0 and d < 16.0) and rng.randf() < 0.3:
					_conjurar = i
			"dash":
				if d > 3.0 and d < m.dash.dist_m + 1.5 and rng.randf() < 0.4:
					_conjurar = i
			"projectile":
				if d > 4.0 and d < 24.0 and rng.randf() < 0.5:
					_conjurar = i
					var er := deg_to_rad(dif.aim_error_deg)
					_erro = Vector3(rng.randfn(0, er), rng.randfn(0, er * 0.5), rng.randfn(0, er))
		if _conjurar >= 0:
			return


func _combater(d: float) -> void:
	estado_txt = "combate"
	var e := corpo.estado
	_pensar_magia(d)
	_pensar_forja(d)
	var melhor := _melhor_espaco(d)
	if melhor != e.espaco and e.livre():
		_trocar = melhor
	var arma: Dictionary = e.arma_atual()
	if e.a_distancia():
		_parado_em_alcance = d > 6.0 and d < 24.0
		if rng.randf() < 0.12:
			_lado = -_lado
		if d <= 6.0:
			_ir_para(_dentro(corpo.global_position + Regras.horizontal(corpo.global_position - alvo.global_position).normalized() * 6.0))
		else:
			_ir_para(alvo.global_position)
		_quer_atacar = d < minf(arma.reach_m, 36.0) and _guardar_em < 0.0
		return
	# Para a 90% do alcance e só volta a andar se o alvo sair do alcance: evita tremer.
	if d <= arma.reach_m * combate.bot_approach_factor:
		_parado_em_alcance = true
	elif d > arma.reach_m:
		_parado_em_alcance = false
	_ir_para(alvo.global_position)
	_quer_atacar = _parado_em_alcance and _guardar_em < 0.0


## No duelo mantém a arma da rodada; com loot escolhe pela distância.
func _melhor_espaco(d: float) -> int:
	var e := corpo.estado
	if resolver.loot == null and arma_fixa:
		return e.espaco
	var melhor := e.espaco
	var nota := -1.0
	for i in 2:
		var a: Dictionary = e.armas[i] if not e.armas[i].is_empty() else e.desarmado
		var n := valor_arma(a)
		if a.kind == "projectile":
			n = 60.0 if d > 7.0 else 5.0
		if i == e.espaco:
			n += 4.0
		if n > nota:
			nota = n
			melhor = i
	return melhor


## Habilidade lendária e modo de uso das armas forjadas.
func _pensar_forja(d: float) -> void:
	var e := corpo.estado
	for k in 2:
		var h := e.habilidade(k)
		if h != "" and e.ativas_s.get(h, 0.0) <= 0.0 and d < 12.0 and rng.randf() < 0.25:
			_ativa = k
	var a: Dictionary = e.armas[e.espaco]
	if a.has("modes"):
		var m: String = a.modes[0]
		var serve := d < 3.0 if m in ["baioneta", "giro"] else d > 4.0 and d < 11.0 if m in ["onda", "arremesso"] else d > 8.0 if m in ["preciso", "granada"] else rng.randf() < 0.5
		if serve != (e.modo[e.espaco] > 0) and rng.randf() < 0.3:
			_trocar_modo = true


## Nota de uma arma pelo que ela faz por segundo, com bônus para alcance, distância e guarda.
static func valor_arma(a: Dictionary) -> float:
	if a.is_empty():
		return 0.0
	var v: float = Forja.dps(a)
	if a.has("rarity"):
		v += 3.0 * Forja.ordem(a.rarity)
	if a.kind == "projectile":
		return v + 18.0
	v += minf(a.reach_m - 1.5, 2.0) * 8.0
	if a.has("guard"):
		v += 12.0
	return v


func _tem_util() -> int:
	for i in 2:
		var u: Dictionary = corpo.estado.utils[i]
		if not u.is_empty() and corpo.estado.util_serve(u.reg):
			return i
	return -1


## Cura ou recarrega a proteção quando vale a pena e ninguém está em cima.
func _cuidar_de_si(d: float) -> bool:
	var e := corpo.estado
	if e.fase == EstadoCombate.Fase.USO:
		return true
	if ve_alvo and d < 9.0:
		return false
	for i in 2:
		var u: Dictionary = e.utils[i]
		if u.is_empty():
			continue
		var falta: float = (e.vida_max - e.vida) if u.reg.effect == "heal" else (e.protecao_max - e.protecao)
		if falta >= u.reg.amount * 0.7:
			_usar = i
			return true
	return false


func _coletar(desarmado: bool) -> bool:
	var loot := resolver.loot
	var raio: float = Loot.ALCANCE_VER if desarmado else perfil.loot_m
	var melhor := {}
	var nota := 0.0
	for it in loot.itens.values():
		var d := Regras.distancia_h(corpo.global_position, it.pos)
		if d > raio or _itens_ruins.get(it.uid, 0.0) > _relogio:
			continue
		if resolver.zona and resolver.zona.fora(it.pos, 2.0):
			continue
		var v := _interesse(it) / (4.0 + d)
		if v > nota and _ve_ponto(it.pos):
			nota = v
			melhor = it
	if melhor.is_empty():
		_item_alvo = 0
		return false
	estado_txt = "coletar"
	if _item_alvo != melhor.uid:
		_item_alvo = melhor.uid
		_itens_ruins.erase(melhor.uid)
	if Regras.distancia_h(corpo.global_position, melhor.pos) <= combate.pickup_m * 0.8 and absf(corpo.global_position.y - melhor.pos.y) < combate.pickup_height_m:
		if melhor.ref.begins_with("weapon."):
			var pior := _pior_espaco()
			if corpo.estado.espaco != pior and _espaco_vazio() < 0:
				_trocar = pior  # troca primeiro; apanha na próxima decisão
				return true
		_apanhar = true
		_itens_ruins[melhor.uid] = _relogio + 3.0  # se não der certo, não insiste
	_ir_para(melhor.pos)
	return true


## Há arma no chão a um passo? Desarmado, vale pegar mesmo sob ataque.
func _arma_a_mao() -> bool:
	return resolver.loot.itens.values().any(func(it): return it.ref.begins_with("weapon.") and Regras.distancia_h(corpo.global_position, it.pos) < 2.5)


func _interesse(it: Dictionary) -> float:
	var e := corpo.estado
	if it.ref.begins_with("weapon."):
		var nova := valor_arma(resolver.loot.catalogo.item(it.ref))
		for a in e.armas:
			if not a.is_empty() and a.id == it.ref:
				return 0.0
		if _espaco_vazio() >= 0:
			return nova * 2.0
		return maxf(nova - valor_arma(e.armas[_pior_espaco()]) - 6.0, 0.0)
	var reg := resolver.loot.catalogo.item(it.ref)
	for u in e.utils:
		if not u.is_empty() and u.ref == it.ref:
			return 25.0 if u.qtd < reg.max_stack else 0.0
	return 30.0 if e.utils[0].is_empty() or e.utils[1].is_empty() else 0.0


func _espaco_vazio() -> int:
	for i in 2:
		if corpo.estado.armas[i].is_empty():
			return i
	return -1


func _pior_espaco() -> int:
	return 0 if valor_arma(corpo.estado.armas[0]) <= valor_arma(corpo.estado.armas[1]) else 1


func _ve_ponto(p: Vector3) -> bool:
	if Regras.distancia_h(corpo.global_position, p) < 4.0:
		return true
	var q := PhysicsRayQueryParameters3D.create(corpo.torso(), p + Vector3.UP * 0.7, 1)
	return corpo.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _zona_apertando(z: Zona) -> bool:
	var p := corpo.global_position
	if z.fora(p, 2.0):
		return true
	if z.terminou() or not z.fora_do_alvo(p, 3.0):
		return false
	var falta := Vector2(p.x, p.z).distance_to(z.centro_alvo) - z.raio_alvo
	var tempo := z.restante() if not z.encolhendo else 0.0
	return tempo < falta / corpo.estado.velocidade * 1.5 + 6.0


func _escolher_alvo() -> void:
	var melhor := {}
	var nota := INF
	var amigos := _aliados()
	for k in percepcao.inimigos():
		var d := Regras.distancia_h(corpo.global_position, k.pos)
		if not k.visto:
			d += 25.0
		if k.quem == alvo:
			d *= 0.75  # evita trocar de alvo a toda hora
		# Divide os alvos: cada aliado já ocupado com ele o torna menos interessante.
		for a in amigos:
			if a.controlador is BotBrain and a.controlador.alvo == k.quem and a.controlador.ve_alvo:
				d += 5.0
		if d < nota:
			nota = d
			melhor = k
	ve_alvo = not melhor.is_empty() and melhor.visto
	if not melhor.is_empty():
		alvo = melhor.quem
		ultima_pos = melhor.pos
		sem_ver = resolver.tempo - melhor.quando


## Vê um preparo perto o bastante para ameaçar e agenda a defesa para depois da reação.
func _perceber_ameaca() -> void:
	if _guardar_em >= 0.0:
		return
	var e := alvo.estado
	if e.fase == EstadoCombate.Fase.CONJURA and e.magias[e.conjurando].operation == "pulse" and e.magias[e.conjurando].cast_s > 0.6:
		# Golpe de área lento: sai da marca, se a dificuldade deixar.
		if Regras.distancia_h(corpo.global_position, alvo.global_position) < e.magias[e.conjurando].pulse.radius_m + 0.5 and rng.randf() < dif.guard_chance * 0.5:
			_recuo_ate = _relogio + 0.9
		return
	if e.fase == EstadoCombate.Fase.PREPARO and e.a_distancia():
		# tiro vindo: às vezes pula para sair da linha (uma decisão por tiro)
		var tiro := e.uid * 100000 + e.golpes
		if tiro != _ignorar_ameaca:
			_ignorar_ameaca = tiro
			if Regras.angulo_para(alvo.global_position, alvo.frente, corpo.global_position) < 12.0 and rng.randf() < combate.bot_jump_dodge_chance * dif.guard_chance:
				_pular = true
		return
	if e.fase != EstadoCombate.Fase.PREPARO:
		return
	var golpe := e.uid * 100000 + e.golpes
	if golpe == _ignorar_ameaca:
		return
	var d := Regras.distancia_h(corpo.global_position, alvo.global_position)
	if d <= e.arma_atual().reach_m + 0.6:
		if corpo.estado.a_distancia() or rng.randf() > dif.guard_chance:
			_ignorar_ameaca = golpe
			_esquivar = corpo.estado.a_distancia() and rng.randf() < dif.guard_chance
			_ameaca = alvo
			return
		_ameaca = alvo
		# O passo em que vê já conta, como conta o primeiro passo do golpe no EstadoCombate.
		_guardar_em = _relogio + dif.reaction_s - get_physics_process_delta_time()


func _deve_guardar() -> bool:
	if _guardar_em < 0.0:
		return false
	var perigo := is_instance_valid(_ameaca) and (_ameaca.estado.fase == EstadoCombate.Fase.PREPARO or _ameaca.estado.fase == EstadoCombate.Fase.ATIVA)
	if not perigo:
		_guardar_em = -1.0
		return false
	return _relogio >= _guardar_em - 0.0001


func _novo_lugar() -> Vector3:
	if areas.is_empty():
		return Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-9, 9))
	var z := resolver.zona
	for n in 12:
		var a: Dictionary = areas[rng.randi() % areas.size()]
		var r: float = a.radius_m * sqrt(rng.randf())
		var ang := rng.randf() * TAU
		var p := Vector3(a.center_xz[0] + cos(ang) * r, 0, a.center_xz[1] + sin(ang) * r)
		var d := Regras.distancia_h(corpo.global_position, p)
		if d > 8.0 and (d < 110.0 or n > 6) and not (z and (z.fora(p, 4.0) or z.fora_do_alvo(p))):
			return p
	if z:
		var r := maxf(z.raio_alvo, 1.0) * 0.8 * sqrt(rng.randf())
		var ang := rng.randf() * TAU
		return Vector3(z.centro_alvo.x + cos(ang) * r, 0, z.centro_alvo.y + sin(ang) * r)
	return Vector3.ZERO


## Mesmo ponto na altura do terreno: com relevo, procurar caminho na altura errada leva a outro lugar.
func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, resolver.relevo.altura(Vector2(p.x, p.z)) if resolver.relevo else 0.0, p.z)


func _dentro(p: Vector3) -> Vector3:
	var z := resolver.zona
	if z and z.fora(p, 3.0):
		var c := Vector2(z.centro.x, z.centro.y)
		var v := (Vector2(p.x, p.z) - c).limit_length(maxf(z.raio - 4.0, 0.0)) + c
		return _no_chao(Vector3(v.x, 0, v.y))
	return p


## Se quer andar e não sai do lugar, dá um passo de lado e refaz o caminho.
func _destravar() -> bool:
	if _relogio - _t_ref < 1.2:
		return _relogio < _desvio_ate
	var andou := Regras.distancia_h(corpo.global_position, _pos_ref)
	_pos_ref = corpo.global_position
	_t_ref = _relogio
	var queria: bool = not _parado_em_alcance and not _caminho.is_empty() and _ponto < _caminho.size() and corpo.estado.livre()
	if queria and andou < 0.4:
		_pular = true      # empacou: tenta passar por cima antes de dar a volta
		_desvio = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		_desvio_ate = _relogio + 0.5
		_destino = Vector3.INF
		_explorar = Vector3.INF
		if _item_alvo != 0:
			_itens_ruins[_item_alvo] = _relogio + 15.0
		return true
	return false


func _ir_para(p: Vector3) -> void:
	if p.distance_to(_destino) < 0.4 and not _caminho.is_empty():
		return
	if _relogio < _prox_caminho and not _caminho.is_empty() and p.distance_to(_destino) < 4.0:
		return
	var dist := Regras.distancia_h(corpo.global_position, p)
	# Alvo à vista, perto e no mesmo nível: vai reto, sem pedir caminho (é o caso mais comum numa luta cheia).
	if ve_alvo and is_instance_valid(alvo) and p.distance_to(alvo.global_position) < 1.0 and dist < combate.bot_direct_m \
			and absf(p.y - corpo.global_position.y) < 0.8:
		_destino = p
		_caminho = PackedVector3Array([p])
		_ponto = 0
		return
	# Teto de pedidos de caminho por passo de física: quem passar espera o próximo passo com o caminho que tinha.
	var quadro := Engine.get_physics_frames()
	if _pedidos[0] != quadro:
		_pedidos[0] = quadro
		_pedidos[1] = 0
	if (_pedidos[1] >= combate.bot_paths_per_step or Time.get_ticks_usec() - _pedidos[2] > 1500) and _pedidos[1] > 0 and not _caminho.is_empty():
		return      # teto de pedidos (e de 1,5 ms) neste passo: fica com o caminho que tinha
	if _pedidos[1] == 0:
		_pedidos[2] = Time.get_ticks_usec()
	_pedidos[1] += 1
	_destino = p
	_prox_caminho = _relogio + (0.2 if dist < 10.0 else 0.7 if dist < 40.0 else 1.4)
	_caminho = _consultar_caminho(p)
	_ponto = 0


## Caminho até `p`. A busca para depois de alguns polígonos (mapa gigante): aí vem o trecho até o ponto mais perto do
## destino que ela achou, e o bot pede o resto quando chegar lá ou na próxima decisão.
static var _consulta: NavigationPathQueryParameters3D
static var _resultado: NavigationPathQueryResult3D


func _consultar_caminho(p: Vector3) -> PackedVector3Array:
	if _consulta == null:
		_consulta = NavigationPathQueryParameters3D.new()
		_resultado = NavigationPathQueryResult3D.new()
	_consulta.map = corpo.get_world_3d().navigation_map
	_consulta.start_position = corpo.global_position
	_consulta.target_position = p
	_consulta.path_search_max_polygons = combate.bot_path_polygons
	NavigationServer3D.query_path(_consulta, _resultado)
	return _resultado.path


func _direcao_caminho() -> Vector3:
	if _relogio < _desvio_ate:
		return _desvio
	while _ponto < _caminho.size() and Regras.distancia_h(corpo.global_position, _caminho[_ponto]) < 0.35:
		_ponto += 1
	if _ponto >= _caminho.size():
		return Vector3.ZERO
	return Regras.horizontal(_caminho[_ponto] - corpo.global_position).normalized()
