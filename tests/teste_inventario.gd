extends BaseTeste
## Inventário, proteção, escudo, projéteis, zona e migração.


func _abrir_br(n := 4, zona := false) -> Node:
	Sessao_().config = Sessao_().battle_royale(n - 1, "difficulty.normal", zona, "map.vale")
	Sessao_().config.semente = 5
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(2)
	return m


func Sessao_() -> Node:
	return arvore.root.get_node("Sessao")


func _fechar(m: Node) -> void:
	Sessao_().config = Sessao_().PADRAO.duplicate()
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame


func test_protecao_absorve_antes_da_vida() -> void:
	var c := catalogo()
	var e := EstadoCombate.new(c.ator("actor.sobrevivente"), c)
	e.protecao = 30
	e.receber_dano(25)
	igual([e.vida, e.protecao], [100, 5], "só proteção")
	e.receber_dano(25)
	igual([e.vida, e.protecao], [80, 0], "o resto vai para a vida")


func test_escudo_guarda_melhor_e_ataca_fraco() -> void:
	var c := catalogo()
	var a := participante(Vector3.ZERO, Vector3.FORWARD)
	var b := participante(Vector3.FORWARD * 1.5, Vector3.RIGHT)  # atacante a 90° da frente
	b.estado.armas[0] = c.arma("weapon.escudo")
	igual(golpe([a, b], 0, ve_tudo, [1])[0].dano, 5, "guarda do escudo cobre 90° e reduz a 20%")
	certo(c.arma("weapon.escudo").damage < c.arma("weapon.espada").damage, "ataque fraco")


func test_uso_de_pocao() -> void:
	var ps := [participante(Vector3.ZERO, Vector3.FORWARD), participante(Vector3.FORWARD * 9, Vector3.BACK)]
	var e: EstadoCombate = ps[0].estado
	var reg := catalogo().item("item.pocao")
	e.utils[0] = {"uid": 1, "ref": "item.pocao", "qtd": 2, "reg": reg}
	passo(ps, {0: intencao({"usar": 0})})
	certo(e.livre(), "recusa curar com vida cheia")
	e.vida = 30
	passo(ps, {0: intencao({"usar": 0})})
	igual(e.fase, EstadoCombate.Fase.USO, "usando")
	passo(ps, {0: intencao({"atacar": true})})
	igual(e.fase, EstadoCombate.Fase.USO, "não ataca enquanto usa")
	for i in 100:
		passo(ps)
	igual([e.vida, e.utils[0].qtd], [80, 1], "curou 50 e gastou uma")


func test_trecho_de_projetil() -> void:
	var pe := Vector3(0, 0, -5)
	certo(Regras.trecho_atinge(Vector3(0, 1.2, 0), Vector3(0, 1.2, -10), pe, 0.5, 1.8) > 0, "acerta no meio")
	certo(Regras.trecho_atinge(Vector3(1, 1.2, 0), Vector3(1, 1.2, -10), pe, 0.5, 1.8) < 0, "passa ao lado")
	certo(Regras.trecho_atinge(Vector3(0, 2.5, 0), Vector3(0, 2.5, -10), pe, 0.5, 1.8) < 0, "passa por cima")
	certo(Regras.trecho_atinge(Vector3(0, 1.2, 0), Vector3(0, 1.2, -4), pe, 0.5, 1.8) < 0, "não chega")


func test_besta_acerta_e_parede_bloqueia() -> void:
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	for caso in [[Vector3(-10, 0, 12), Vector3(10, 0, 12), 70], [Vector3(-10, 0, 5), Vector3(10, 0, 5), 100]]:
		m.partida.iniciar_rodada()
		var a: Combatente = m.resolver.participantes[0]
		var b: Combatente = m.resolver.participantes[1]
		a.controlador = null
		b.controlador = null
		a.global_position = caso[0]
		b.global_position = caso[1]
		a.olhar_para(Vector3.RIGHT)
		a.estado.armas[0] = catalogo().arma("weapon.besta")
		await esperar_fisica(2)
		a.estado.atacar(a.frente)
		a.intencao.mira = b.torso()
		await esperar_fisica(90)
		igual(b.estado.vida, caso[2], "besta: vida do alvo")
		igual(m.resolver.projeteis.size(), 0, "projétil some depois")
	m.queue_free()
	await arvore.process_frame


func test_disputa_do_mesmo_item_nao_duplica() -> void:
	var m: Node = await _abrir_br(4)
	var loot: Loot = m.resolver.loot
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var ps: Array = m.resolver.participantes
	for c in ps:
		c.controlador = null
	for p in ps.size():
		ps[p].global_position = Vector3(p * 0.8, 0, 60)
	for i in 14:
		loot.criar(["weapon.espada", "weapon.besta", "item.pocao", "item.cristal"][i % 4], 1 + (i % 2 if i % 4 > 1 else 0), Vector3(rng.randf_range(-1, 3), 0, 60 + rng.randf_range(-1, 1)))
	for n in 800:
		for c in ps:
			if c.estado.livre():
				if rng.randf() < 0.4: loot.apanhar(c)
				if rng.randf() < 0.15: loot.descartar_arma(c)
				if rng.randf() < 0.2: c.estado.trocar_arma(rng.randi() % 2)
				if rng.randf() < 0.1:
					c.estado.vida = 40
					c.estado.usar_util(rng.randi() % 2)
			for k in 12:
				c.estado.avancar(DT)
		if n == 600:
			loot.largar_tudo(ps[0])
		var prob := loot.auditar(ps)
		if not prob.is_empty():
			certo(false, "passo %d: %s" % [n, ", ".join(prob)])
			break
	certo(loot.auditar(ps).is_empty(), "nada duplicou nem sumiu em 800 rodadas de disputa")
	var gastos := 0
	for c in ps:
		gastos += c.estado.usados
	certo(gastos > 0, "utilitários foram usados no teste (%d)" % gastos)
	await _fechar(m)


func test_zona_avisa_encolhe_e_fere_fora() -> void:
	var m: Node = await _abrir_br(2, true)
	var z: Zona = m.resolver.zona
	var c: Combatente = m.resolver.participantes[0]
	for p in m.resolver.participantes:
		p.controlador = null
	certo(not z.encolhendo and z.restante() > 60, "aviso antecipado")
	var raio := z.raio
	z.relogio = 89.9
	await esperar_fisica(60)
	certo(z.encolhendo and z.raio < raio, "encolhe")
	z.raio_alvo = 5
	z._raio_ini = 5
	z.raio = 5
	z._centro_ini = Vector2(500, 500)
	z.centro = Vector2(500, 500)
	z.centro_alvo = z.centro
	var vida := c.estado.vida
	await esperar_fisica(125)
	igual(vida - c.estado.vida, 4, "2 de dano por segundo fora da zona")
	await _fechar(m)


func test_percepcao_nao_ve_atraves_de_parede_nem_pelas_costas() -> void:
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var a: Combatente = m.resolver.participantes[0]
	var b: Combatente = m.resolver.participantes[1]
	a.controlador = null
	b.controlador = null
	var p := Percepcao.new(a, m.resolver, 1.0)
	for caso in [[Vector3(-10, 0, 12), Vector3.RIGHT, true, "à frente"], [Vector3(-10, 0, 12), Vector3.LEFT, false, "pelas costas"], [Vector3(-10, 0, 5), Vector3.RIGHT, false, "atrás da cobertura"]]:
		p.conhecidos.clear()
		a.global_position = caso[0]
		b.global_position = Vector3(10, 0, caso[0].z)
		a.olhar_para(caso[1])
		await esperar_fisica(3)
		p.atualizar()
		igual(p.conhecidos.has(b.estado.uid), caso[2], "percebe inimigo " + caso[3])
	m.queue_free()
	await arvore.process_frame


func test_migracao_da_versao_1() -> void:
	var antigo := {"schema_version": 1,
		"weapons": [{"id": "weapon.x", "name": "X", "damage": 50, "windup_s": 0.5, "active_s": 0.1, "recovery_s": 0.5, "reach_m": 2, "arc_deg": 90}],
		"actors": [{"id": "actor.y", "name": "Y", "hp": 80, "speed_mps": 4, "weapons": [], "spells": []}],
		"maps": [{"id": "map.z", "name": "Z", "size_m": 50, "spawns": [[-5, 0], [5, 0]], "cover": []}], "spells": []}
	var c := Catalogo.de_dicionario(antigo)
	certo(c.valido(), "versão 1 migra: " + "\n".join(c.erros))
	if c.valido():
		igual(c.arma("weapon.x").kind, "melee", "arma antiga vira corpo a corpo")
		igual(int(antigo.schema_version), 1, "original intacto")


func test_jogador_eliminado_passa_a_espectador() -> void:
	Sessao_().config = Sessao_().battle_royale(4, "difficulty.normal", true, "map.vale")
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var j: Combatente = m.partida.jogador
	certo(j != null and j.controlador is PlayerInput, "há jogador")
	j.estado.vida = 1
	m.resolver.zona._acumulado[0] = 0.99
	j.global_position = Vector3(0, 0, 0)
	m.resolver.zona.centro = Vector2(900, 900)
	await esperar_fisica(3)
	certo(not j.estado.vivo() and not m.partida.terminou, "jogador caiu e a partida continua")
	await esperar_fisica(110)
	certo(m.partida.espectador.ativa and m.partida.em_foco() != j, "espectador segue outro participante")
	await _fechar(m)
