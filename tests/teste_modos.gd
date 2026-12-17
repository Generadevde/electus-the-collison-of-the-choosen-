extends BaseTeste
## Regras de partida como dados: vitória, retorno, rodadas, equipes, assumir e presets.


func _abrir(modo: String, mudar := {}) -> Node:
	var s := arvore.root.get_node("Sessao")
	s.config = s.de_modo(catalogo().item("mode." + modo))
	s.config.merge({"so_bots": true, "semente": 5}, true)
	s.config.merge(mudar, true)
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	return m


func _fechar(m: Node) -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.PADRAO.duplicate()
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame


func _parar(m: Node) -> Array:
	for c in m.resolver.participantes:
		c.controlador = null
	return m.resolver.participantes


func _derrubar(m: Node, autor: int, alvo: int) -> void:
	var p: Array = m.resolver.participantes
	p[alvo].estado.vida = 0
	p[alvo].estado.morrer()
	m.resolver.eliminado.emit(p[alvo], p[autor] if autor >= 0 else null)
	m.resolver.caidos.emit([p[alvo]])


func test_mata_mata_pontua_e_devolve() -> void:
	var m: Node = await _abrir("mata_mata", {"pontos": 2})
	var p := _parar(m)
	_derrubar(m, 0, 1)
	igual([m.partida.terminou, m.partida.pontos[0]], [false, 1], "um ponto e segue")
	await esperar_fisica(60 * 4 + 5)
	igual([p[1].estado.vivo(), p[1].estado.vida, p[1].estado.arma_atual().id], [true, 100, "weapon.espada"], "voltou inteiro e armado")
	_derrubar(m, 0, 2)
	certo(m.partida.terminou, "chegou ao limite")
	igual(m.partida.vencedor, p[0], "vencedor é quem pontuou")
	igual(m.partida.placar[p[0].estado.uid].posicao, 1, "primeiro no placar")
	await _fechar(m)


func test_tempo_decide_e_empata() -> void:
	var m: Node = await _abrir("mata_mata", {"tempo": 1.0})
	_parar(m)
	await esperar_fisica(70)
	igual([m.partida.terminou, m.partida.vencedor], [true, null], "zero a zero no tempo é empate")
	await _fechar(m)
	m = await _abrir("mata_mata", {"tempo": 1.0})
	var p := _parar(m)
	_derrubar(m, 3, 1)
	await esperar_fisica(70)
	igual(m.partida.vencedor, p[3], "na frente ao fim do tempo vence")
	await _fechar(m)


func test_duelo_melhor_de_tres() -> void:
	var m: Node = await _abrir("duelo")
	_parar(m)
	_derrubar(m, 0, 1)
	igual([m.partida.terminou, m.partida.fim_da_serie, m.partida.serie.get(0)], [true, false, 1], "uma rodada não decide")
	await esperar_fisica(60 * 4)
	igual([m.partida.rodada, m.partida.terminou], [2, false], "segunda rodada começa sozinha")
	_parar(m)
	_derrubar(m, 0, 1)
	certo(m.partida.fim_da_serie, "duas vitórias encerram")
	m.partida.iniciar_rodada()
	igual([m.partida.rodada, m.partida.serie.size()], [1, 0], "nova partida zera a série")
	await _fechar(m)


func test_equipes_nascem_juntas_e_vencem_juntas() -> void:
	var m: Node = await _abrir("equipes")
	var p := _parar(m)
	var dentro := 0.0
	var fora := INF
	for a in p:
		for b in p:
			if a == b:
				continue
			var d := Regras.distancia_h(a.global_position, b.global_position)
			if a.estado.equipe == b.estado.equipe:
				dentro = maxf(dentro, d)
			else:
				fora = minf(fora, d)
	certo(dentro < fora, "aliados perto (%.0f m), adversários longe (%.0f m)" % [dentro, fora])
	igual(p.filter(func(c): return c.get_node("BotBrain").perfil.get("support", 0) > 0).size(), 2, "um suporte por equipe")
	for i in [1, 3, 5, 7, 9]:
		_derrubar(m, 0, i)
	certo(not m.partida.terminou, "ainda resta um vermelho")
	_derrubar(m, 2, 11)
	igual([m.partida.terminou, m.partida.lado_vencedor], [true, 0], "azul venceu")
	certo(m.partida.venceu(p[4]), "aliado também venceu")
	await _fechar(m)


func test_bots_dividem_alvos_avisam_e_seguem() -> void:
	var m: Node = await _abrir("equipes", {"participantes": 6, "zona": "", "loot": false, "magias": false})
	var p: Array = m.resolver.participantes
	var cerebros := p.map(func(c): return c.controlador)
	_parar(m)
	for i in 6:
		p[i].global_position = Vector3(-100 + i * 40, p[i].global_position.y, 0)
	# Dois azuis de frente para dois vermelhos à mesma distância.
	var b := Vector3(0, 0, 0)
	p[0].global_position = b + Vector3(-1.5, 0, 0)
	p[2].global_position = b + Vector3(1.5, 0, 0)
	p[1].global_position = b + Vector3(-1.5, 0, -9)
	p[3].global_position = b + Vector3(1.0, 0, -9)
	await esperar_fisica(2)
	for i in [0, 2]:
		p[i].olhar_para(Vector3.FORWARD)
		cerebros[i].percepcao.conhecidos.clear()
	for c in [0, 2, 0, 2]:
		cerebros[c]._decidir()
	certo(cerebros[0].alvo != cerebros[2].alvo, "cada um pegou um alvo")
	# O 4 está de costas e longe da vista, mas ao alcance da voz.
	p[4].global_position = b + Vector3(0, 0, 14)
	p[4].olhar_para(Vector3.BACK)
	cerebros[4].percepcao.conhecidos.clear()
	cerebros[4].percepcao.atualizar()
	certo(cerebros[4].percepcao.inimigos().size() >= 1, "aliado avisa o que vê")
	igual(cerebros[4]._lider(), p[0], "segue o primeiro da equipe")
	igual(cerebros[0]._lider(), null, "o primeiro lidera")
	await _fechar(m)


func test_assumir_e_devolver_bot() -> void:
	var m: Node = await _abrir("mata_mata")
	var alvo: Combatente = m.resolver.participantes[3]
	var ia: BotBrain = alvo.controlador
	alvo.estado.vida = 61
	certo(m.partida.assumir(alvo), "assume")
	igual([m.partida.jogador, alvo.controlador is PlayerInput, m.partida.espectador.ativa], [alvo, true, false], "controle do jogador")
	await esperar_fisica(10)
	var pos := alvo.global_position
	certo(m.partida.devolver(), "devolve")
	igual([alvo.controlador, m.partida.jogador, m.partida.espectador.alvo], [ia, null, alvo], "mesma IA, câmera nele")
	perto(alvo.global_position.distance_to(pos), 0.0, 0.01, "mesmo lugar")
	certo(not m.partida.devolver(), "não devolve duas vezes")
	await _fechar(m)
	m = await _abrir("mata_mata", {"assumir": false})
	certo(not m.partida.assumir(m.resolver.participantes[3]), "recusa quando o modo não permite")
	await _fechar(m)


func test_itens_permitidos() -> void:
	var m: Node = await _abrir("battle_royale", {"participantes": 3, "itens": ["distancia", "cura"]})
	var tipos := {}
	for it in m.resolver.loot.itens.values():
		tipos[Loot.tipo(arvore.root.get_node("Dados").catalogo.item(it.ref))] = true
	var t := tipos.keys()
	t.sort()
	igual(t, ["cura", "distancia"], "só os tipos permitidos")
	await _fechar(m)


func test_preset_salva_e_volta_igual() -> void:
	Criacoes.pasta = "user://teste_modos"
	var reg: Dictionary = catalogo().item("mode.mata_mata").duplicate(true)
	reg.id = "mode.meu"
	reg.score_to_win = 25
	igual(Array(Criacoes.salvar(Criacoes.nova("regras", "Meu modo", reg))), [], "salva")
	var l := Criacoes.listar()
	igual([l.size(), l[0].tipo], [1, "regras"], "aparece na lista")
	igual(Criacoes.abrir(l[0].id).item("mode.meu").score_to_win, 25.0, "reabre igual")
	reg.id = "mode.ruim"
	reg.score_to_win = 0
	reg.time_s = 0
	certo(not Criacoes.salvar(Criacoes.nova("regras", "Sem fim", reg)).is_empty(), "modo que não termina é recusado")
	for c in l:
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
