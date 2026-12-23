extends BaseTeste
## Testes com a cena real: física, navegação, reinícios e bot.


class Roteiro extends Node:
	var proxima := Intencao.new()
	func ler_intencao() -> Intencao:
		var i := proxima
		proxima = Intencao.new()
		proxima.olhar = i.olhar
		proxima.mover = i.mover
		proxima.guardar = i.guardar
		return i


func _abrir() -> Node:
	# Semente fixa: sem ela o resultado muda a cada execução.
	var sessao := arvore.root.get_node("Sessao")
	sessao.config = sessao.PADRAO.duplicate()
	sessao.config.semente = 11
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	return m


func _fechar(m: Node) -> void:
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame


## Troca os controladores por roteiros e posiciona os dois.
func _roteirizar(m: Node, pa: Vector3, pb: Vector3) -> Array:
	var r := []
	var pos := [pa, pb]
	for i in 2:
		var c: Combatente = m.resolver.participantes[i]
		var rot := Roteiro.new()
		c.add_child(rot)
		c.controlador = rot
		c.global_position = pos[i]
		c.olhar_para(pos[1 - i] - pos[i])
		rot.proxima.olhar = c.frente
		r.append(rot)
	return r


func test_parede_bloqueia_e_sem_parede_acerta() -> void:
	var m: Node = await _abrir()
	# Martelo alcança 2,5 m; a cobertura em z=5 tem 2 m de espessura (z de 4 a 6).
	for caso in [[Vector3(0, 0, 3.55), Vector3(0, 0, 6.0), true], [Vector3(6, 0, 3.55), Vector3(6, 0, 5.9), false]]:
		m.partida.iniciar_rodada()
		var rots := _roteirizar(m, caso[0], caso[1])
		if caso[2]:
			# Cobertura mais fina só para o teste: os dois encostados numa placa de 0,4 m.
			m.arena._colisor("PlacaTeste", Vector3(3, 3, 0.4), Vector3(12, 1.5, 0))
			m.resolver.participantes[0].global_position = Vector3(12, 0, -0.8)
			m.resolver.participantes[1].global_position = Vector3(12, 0, 0.8)
			m.resolver.participantes[0].olhar_para(Vector3.BACK)
			rots[0].proxima.olhar = Vector3.BACK
		await esperar_fisica(2)
		m.resolver.participantes[0].estado.espaco = 1
		rots[0].proxima.atacar = true
		await esperar_fisica(70)
		igual(m.resolver.participantes[1].estado.vida, 100 if caso[2] else 55, "parede" if caso[2] else "campo aberto")
	await _fechar(m)


func test_esquiva_percorre_2_5_m_e_respeita_parede() -> void:
	var m: Node = await _abrir()
	var rots := _roteirizar(m, Vector3(-15, 0, 10), Vector3(15, 0, 10))
	var c: Combatente = m.resolver.participantes[0]
	await esperar_fisica(5)
	var ini := c.global_position
	rots[0].proxima = intencao({"esquivar": true, "mover": Vector3.RIGHT, "olhar": Vector3.FORWARD})
	await esperar_fisica(1)
	rots[0].proxima.mover = Vector3.ZERO
	await esperar_fisica(25)
	perto(Regras.distancia_h(ini, c.global_position), 2.5, 0.12, "distância da esquiva")
	c.global_position = Vector3(-24, 0, 10)
	await esperar_fisica(60)
	rots[0].proxima = intencao({"esquivar": true, "mover": Vector3.LEFT, "olhar": Vector3.FORWARD})
	await esperar_fisica(25)
	certo(c.global_position.x > -24.7, "não atravessa o limite (x=%.2f)" % c.global_position.x)
	await _fechar(m)


func test_cinco_reinicios_sem_duplicar() -> void:
	var m: Node = await _abrir()
	var eventos := [0]
	m.partida.rodada_terminada.connect(func(_v): eventos[0] += 1)
	for i in 5:
		var alvo: Combatente = m.resolver.participantes[1]
		alvo.estado.vida = 1
		var rots := _roteirizar(m, Vector3(0, 0, 0), Vector3(1.5, 0, 0))
		await esperar_fisica(1)
		rots[0].proxima.atacar = true
		await esperar_fisica(50)
		igual(eventos[0], i + 1, "um evento de fim por rodada")
		certo(m.partida.vencedor == m.partida.jogador, "jogador venceu a rodada %d" % (i + 1))
		m.partida.iniciar_rodada()
		await esperar_fisica(2)
		igual(m.get_node("Combatants").get_child_count(), 2, "dois combatentes")
		igual(m.resolver.participantes.size(), 2, "dois participantes")
		igual(m.resolver.caidos.get_connections().size(), 1, "uma conexão de queda")
		igual(m.resolver.participantes[1].estado.espaco, (i + 1) % 2, "arma inicial do bot alternada")
	await _fechar(m)


func test_comandos_desativados_apos_resultado() -> void:
	var m: Node = await _abrir()
	var rots := _roteirizar(m, Vector3.ZERO, Vector3(1.5, 0, 0))
	m.resolver.participantes[1].estado.vida = 1
	await esperar_fisica(1)
	rots[0].proxima.atacar = true
	await esperar_fisica(80)
	certo(m.partida.terminou, "terminou")
	rots[0].proxima.atacar = true
	await esperar_fisica(3)
	certo(m.resolver.participantes[0].estado.livre(), "ataque ignorado após o resultado")
	await _fechar(m)


func test_bot_contorna_cobertura_e_acerta() -> void:
	var m: Node = await _abrir()
	var c: Combatente = m.resolver.participantes[0]
	var bot: Combatente = m.resolver.participantes[1]
	var rot := Roteiro.new()
	c.add_child(rot)
	c.controlador = rot
	c.global_position = Vector3(0, 0, 9)
	bot.global_position = Vector3(0, 0, 1)
	bot.controlador.ultima_pos = c.global_position
	bot.controlador.sem_ver = 0.0
	var passos := 0
	while c.estado.vida == 100 and passos < 60 * 15:
		await esperar_fisica(1)
		passos += 1
	certo(c.estado.vida < 100, "bot contornou a caixa e acertou em até 15 s")
	await _fechar(m)


func test_bot_defende_martelo_as_vezes_espada() -> void:
	var m: Node = await _abrir()
	for arma in [0, 1]:
		var guardados := 0
		for n in 12:
			m.partida.iniciar_rodada()
			var rots := _roteirizar(m, Vector3.ZERO, Vector3(1.6, 0, 0))
			var bot: Combatente = m.resolver.participantes[1]
			bot.controlador = bot.get_node("BotBrain")
			bot.controlador.rng.seed = n
			bot.controlador._prox_decisao = n / 60.0
			bot.estado.fase = EstadoCombate.Fase.RECUPERACAO  # ocupado um instante, como depois de errar
			bot.estado.tempo_fase = 0.3
			m.resolver.participantes[0].estado.espaco = arma
			rots[0].proxima.atacar = true
			await esperar_fisica(48)
			if bot.estado.vida > 0 and bot.estado.vida == 100 - (13 if arma == 0 else 23):
				guardados += 1
		print("         bot guardou %d de 12 contra %s" % [guardados, ["espada", "martelo"][arma]])
		if arma == 1:
			igual(guardados, 12, "martelo defendido com folga")
		else:
			certo(guardados > 0 and guardados < 12, "espada defendida só às vezes (%d de 12)" % guardados)
	await _fechar(m)


func test_duelo_de_bots_termina() -> void:
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	m.get_node("MatchController").so_bots = true
	arvore.root.add_child(m)
	m.partida.so_bots = true
	m.partida.iniciar_rodada()
	var passos := 0
	while not m.partida.terminou and passos < 60 * 90:
		await esperar_fisica(1)
		passos += 1
	certo(m.partida.terminou, "duelo de bots termina em 90 s (durou %.1f s)" % (passos / 60.0))
	await _fechar(m)


func _com_objeto(mod: String, z := -1.8) -> Node:
	var m: Node = await _abrir()
	_roteirizar(m, Vector3(0, 0, 14), Vector3(12, 0, 14))
	var a: Arena = m.arena
	a.mapa = a.mapa.duplicate(true)
	a.mapa.modules.append({"module": "module." + mod, "pos_xz": [0, 14.0 + z], "rot_deg": 0})
	a.atualizar_modulos()
	m.resolver.objetos = a.objetos
	await esperar_fisica(3)
	return m


func test_caixote_quebra_muro_nao_e_rodada_restaura() -> void:
	for caso in [["caixote", true], ["muro", false], ["arvore_a", false]]:
		var m: Node = await _com_objeto(caso[0])
		var c: Combatente = m.resolver.participantes[0]
		var i: int = m.arena.mapa.modules.size() - 1
		c.olhar_para(Vector3.FORWARD)
		c.controlador.proxima.olhar = Vector3.FORWARD      # Marco 7: o golpe segue a mira durante o preparo
		var vida_antes: float = m.arena.objetos.vida.get(i, 0.0)
		for n in 5:
			c.estado.atacar(Vector3.FORWARD)
			await esperar_fisica(8)
			await esperar_fisica(100)
			if n == 0 and caso[1]:
				perto(vida_antes - m.arena.objetos.vida[i], c.estado.arma_atual().damage, 0.01, "um golpe fere uma vez só")
		igual(m.arena.objetos.vida.has(i), caso[1], "%s registrado como quebrável" % caso[0])
		var q := PhysicsRayQueryParameters3D.create(Vector3(0, 0.5, 14), Vector3(0, 0.5, 9), 1)
		igual(c.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), caso[1], "%s: passagem" % caso[0])
		if caso[1]:
			m.arena.objetos.restaurar()
			await esperar_fisica(2)
			certo(m.arena.objetos.inteiro(i) and not c.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "rodada nova devolve o caixote")
		await _fechar(m)


func test_tiro_e_explosao_quebram_caixote() -> void:
	var m: Node = await _com_objeto("caixote", -5.0)
	var c: Combatente = m.resolver.participantes[0]
	var i: int = m.arena.mapa.modules.size() - 1
	c.olhar_para(Vector3.FORWARD)
	c.intencao.mira = Vector3(0, 0.8, 9)
	m.resolver._disparar(c, catalogo().arma("weapon.besta"))
	await esperar_fisica(30)
	certo(m.arena.objetos.vida[i] < 45.0, "a flecha feriu o caixote")
	m.arena.objetos.explodir(Vector3(0, 0.8, 11), 4.0, 100.0)
	certo(not m.arena.objetos.inteiro(i), "a explosão quebrou")
	await _fechar(m)
