extends BaseTeste
## Editor de armas, treinamento e o teste de aprovação do Marco 3.

const PASTA := "user://teste_arma"


func test_limites_do_modo_equilibrado() -> void:
	var e := EdicaoArma.nova("Teste")
	igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "arma nova é válida")
	e.definir("damage", 999)
	igual(e.arma.damage, 38.0, "dano preso ao máximo da classe")
	e.definir("windup_s", 0.2)
	e.definir("recovery_s", 0.25)
	certo(not Catalogo.de_dicionario(e.doc).valido(), "dano por segundo alto demais é recusado")
	e.modo_livre(true)
	e.definir("damage", 100)
	igual(e.arma.damage, 100.0, "modo livre aceita mais")
	certo(Catalogo.de_dicionario(e.doc).valido(), "modo livre é válido")
	e.modo_livre(false)
	igual(e.arma.damage, 38.0, "voltar ao equilibrado traz para a faixa")


func test_todas_as_classes_e_modelos_existem() -> void:
	var e := EdicaoArma.nova("Teste")
	for c in catalogo().lista("weapon_classes"):
		e.trocar_classe(c.id)
		igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "base da classe %s cabe nos limites" % c.name)
		for m in c.models:
			certo(Aparencia.ARMAS.has(m) and ResourceLoader.exists(Aparencia.ARMAS[m].cena), "modelo %s" % m)
			certo(ResourceLoader.exists("res://assets/electus/icones/%s.png" % m), "ícone %s" % m)
			for g in Aparencia.ARMAS[m].golpes:
				certo(Aparencia.GOLPES.has(g), "golpe %s" % g)


func test_treino_registra_e_alvo_volta() -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.treino("weapon.martelo")
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(5)
	var t: Treino
	for n in m.get_children():
		if n is Treino:
			t = n
	var eu: Combatente = m.resolver.participantes[0]
	var alvo: Combatente = m.resolver.participantes[2]
	igual(eu.estado.arma_atual().id, "weapon.martelo", "começa com a arma testada")
	eu.controlador = null
	eu.global_position = alvo.global_position + Vector3(0, 0, 1.6)
	eu.olhar_para(Vector3.FORWARD)
	for i in 3:
		eu.estado.atacar(Vector3.FORWARD)
		await esperar_fisica(90)
	igual(t.total, 135, "registro soma três golpes")
	certo(not m.partida.terminou, "treino não termina")
	await esperar_fisica(60)
	igual([alvo.estado.vivo(), alvo.estado.vida], [true, 100], "alvo volta inteiro")
	t.modo = "guarda"
	t.aplicar()
	await esperar_fisica(5)
	igual(alvo.estado.fase, EstadoCombate.Fase.GUARDA, "alvo em guarda")
	m.queue_free()
	s.config = s.PADRAO.duplicate()
	await arvore.process_frame


## Aprovação do Marco 3: cria arena e arma, salva, reabre, valida e joga com as duas.
func test_aprovacao_arena_e_arma_criadas_numa_partida() -> void:
	Criacoes.pasta = PASTA
	var a := EdicaoArena.nova("Arena de aprovação")
	a.relevo.pincelar(Vector2(4, 4), 9, 1.5, "elevar")
	a.adicionar_modulo("module.caixas", Vector2(-8, 3))
	for p in [Vector2(-10, 10), Vector2(10, -10), Vector2(0, 0), Vector2(12, 12), Vector2(-12, -9)]:
		a.adicionar_loot(p, "loot.armas")
	igual(Array(a.salvar()), [], "arena salva")
	var w := EdicaoArma.nova("Lâmina azul", "class.lamina")
	w.definir("reach_m", 2.6)
	w.arma.color = "#4d8dff"
	igual(Array(w.salvar()), [], "arma salva")
	var cat := Criacoes.catalogo_com(a.doc.creation.id, true)
	igual(Array(cat.erros), [], "catálogo combinado válido")
	igual(cat.arma(w.arma.id).get("reach_m"), 2.6, "arma reaberta igual")
	var dados := arvore.root.get_node("Dados")
	var s := arvore.root.get_node("Sessao")
	dados.catalogo = cat
	s.config = s.battle_royale(3, "difficulty.normal", false, a.mapa.id)
	s.config.merge({"so_bots": true, "semente": 3, "armas": [w.arma.id]}, true)
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	var usou := [0]
	m.resolver.impacto.connect(func(q, _b, _d, _g): if q and q.estado.arma_atual().id == w.arma.id: usou[0] += 1)
	var n := 0
	while not m.partida.terminou and n < 60 * 400:
		await arvore.physics_frame
		n += 1
	certo(m.partida.terminou and m.partida.vencedor != null, "partida termina com vencedor")
	certo(usou[0] > 0, "a arma criada acertou golpes (%d)" % usou[0])
	m.queue_free()
	dados.recarregar()
	s.config = s.PADRAO.duplicate()
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(PASTA)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
	await arvore.process_frame
