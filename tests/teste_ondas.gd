extends BaseTeste
## Sobrevivência e chefe: ondas como dados, pelas mesmas regras de combate.


func _cena(modo: String, n := 2) -> Node:
	var s := arvore.root.get_node("Sessao")
	s.config = s.de_modo(catalogo().item(modo))
	s.config.merge({"semente": 5, "participantes": n}, true)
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


func _matar_lado(m: Node, l: int) -> void:
	for c in m.resolver.participantes:
		if m.partida.lado(c) == l and c.estado.vivo():
			c.estado.vida = 0
			c.estado.morrer()
			m.partida._ao_eliminar(c, null)
	m.partida._ao_cairem([])


func test_ondas_avancam_recuperam_e_terminam() -> void:
	var m: Node = await _cena("mode.sobrevivencia")
	var p: MatchController = m.partida
	igual(p.vivos().size(), 2, "começa só o grupo")
	igual(p.lado(p.jogador), 0, "jogador no grupo")
	await esperar_fisica(190)
	igual(p.onda, 1, "primeira onda depois de 3 s")
	var inim := p.vivos().filter(func(c): return p.lado(c) == 1)
	igual(inim.size(), 4, "3 lacaios mais 40% por um aliado")
	certo(inim.all(func(c): return Regras.distancia_h(c.global_position, p.jogador.global_position) > 8.0), "entram longe")
	p.jogador.estado.vida = 30
	var amigo: Combatente = m.resolver.participantes[1]
	amigo.estado.vida = 0
	amigo.estado.morrer()
	_matar_lado(m, 1)
	certo(p.proxima_onda_em() > 5.0, "pausa antes da próxima")
	p._prox_onda = p.duracao
	await esperar_fisica(2)
	igual(p.onda, 2, "segunda onda")
	igual(p.jogador.estado.vida, 70, "recuperou 40")
	certo(amigo.estado.vivo(), "aliado caído voltou")
	while p.onda < 8:
		_matar_lado(m, 1)
		p._prox_onda = p.duracao
		await esperar_fisica(2)
	certo(p.chefe() != null, "a última tem o guardião")
	_matar_lado(m, 1)
	certo(p.terminou and p.venceu(p.jogador), "vencer a última é vitória")
	await _fechar(m)


func test_grupo_caido_perde() -> void:
	var m: Node = await _cena("mode.sobrevivencia", 1)
	await esperar_fisica(190)
	_matar_lado(m, 0)
	certo(m.partida.terminou and m.partida.lado_vencedor == 1, "a horda vence")
	await _fechar(m)


func test_chefe_avisa_antes_e_nao_e_empurrado() -> void:
	var m: Node = await _cena("mode.chefe", 1)
	await esperar_fisica(190)
	var p: MatchController = m.partida
	var ch := p.chefe()
	var cat := catalogo()
	igual(ch.estado.vida_max, int(cat.ator("actor.guardiao").hp), "vida sem aliados")
	for m2 in ch.estado.magias:
		certo(m2.cast_s >= 1.0, m2.name + " dá tempo de reagir")
	certo(ch.estado.arma_atual().windup_s >= 0.9, "golpe avisado")
	ch.estado.fase = EstadoCombate.Fase.PREPARO
	ch.estado.empurrar(Vector3.FORWARD, 5.0, true)
	igual([ch.estado.fase, ch.estado.empurrao_s], [EstadoCombate.Fase.PREPARO, 0.0], "firme")
	ch.controlador = null
	ch.estado.fase = EstadoCombate.Fase.LIVRE
	ch.global_position = p.jogador.global_position + Vector3(5, 0, 0)
	ch.estado.recargas = [0.0, 0.0, 0.0]
	var antes: int = p.jogador.estado.vida
	certo(ch.estado.conjurar(0), "pisão")
	await esperar_fisica(60)
	igual(p.jogador.estado.vida, antes, "nada durante o aviso")
	await esperar_fisica(20)
	igual(p.jogador.estado.vida, antes - int(cat.item("spell.pisao").pulse.damage), "acerta a 5 m")
	certo(not cat.do_jogador("spells").any(func(x): return x.id == "spell.pisao"), "magia reservada não vai para o jogador")
	await _fechar(m)


func test_tempo_esgotado_contra_o_chefe_e_derrota() -> void:
	var m: Node = await _cena("mode.chefe", 1)
	m.partida.duracao = 600.0
	await esperar_fisica(2)
	igual([m.partida.terminou, m.partida.lado_vencedor], [true, 1], "tempo acabou")
	await _fechar(m)
