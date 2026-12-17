extends BaseTeste
## Editor de arena: operações, desfazer, validação e partida de bots numa arena criada.


func test_operacoes_e_desfazer() -> void:
	var e := EdicaoArena.nova("Teste")
	e.adicionar_modulo("module.muro", Vector2(3.2, 4.1))
	igual(e.mapa.modules[0].pos_xz, [3.0, 4.0], "encaixa na grade")
	e.girar(45)
	igual(e.mapa.modules[0].rot_deg, 45.0, "gira")
	e.duplicar()
	igual(e.mapa.modules.size(), 2, "duplica")
	igual(e.mapa.modules[1].rot_deg, 45.0, "cópia mantém o giro")
	e.apagar()
	igual(e.mapa.modules.size(), 1, "apaga")
	e.marcar()
	e.relevo.pincelar(Vector2.ZERO, 4, 1, "elevar")
	for i in 5:
		certo(e.desfazer(), "desfaz %d" % i)
	igual([e.mapa.modules.size(), e.relevo.altura(Vector2.ZERO)], [0, 0.0], "voltou ao começo")
	certo(not e.desfazer(), "nada mais a desfazer")
	for i in 5:
		e.refazer()
	igual(e.mapa.modules.size(), 1, "refez os módulos")
	perto(e.relevo.altura(Vector2.ZERO), 1.0, 0.001, "refez o relevo")


func test_validacao_acusa_inicio_bloqueado() -> void:
	var e := EdicaoArena.nova("Teste")
	igual(Array(e.fechar()), [], "arena nova é válida")
	e.adicionar_modulo("module.pilar", Vector2(-20, 0))
	certo(not e.fechar().is_empty(), "pilar em cima do início")


func test_inicio_cercado_e_inalcancavel() -> void:
	var e := EdicaoArena.nova("Teste")
	var a := Arena.new()
	arvore.root.add_child(a)
	for cercar in [false, true]:
		if cercar:
			for k in 4:
				var v := Vector2(0, -2.5).rotated(k * PI / 2)
				for s in [-2.0, 2.0]:
					var lado := Vector2(s, 0).rotated(k * PI / 2)
					e.adicionar_modulo("module.muro", Vector2(20, 0) + v + lado, 90.0 * (k % 2))
		igual(Array(e.fechar()), [], "dados válidos")
		a.montar(e.mapa)
		await a.navegacao_pronta()
		igual(a.inalcancaveis().is_empty(), not cercar, "alcance com cerco = %s: %s" % [cercar, a.inalcancaveis()])
	a.queue_free()
	await arvore.process_frame


func test_cria_salva_reabre_e_joga() -> void:
	Criacoes.pasta = "user://teste_editor"
	var e := EdicaoArena.nova("Colina")
	e.relevo.pincelar(Vector2.ZERO, 11, 2.0, "elevar")
	e.adicionar_modulo("module.caixas", Vector2(6, 6))
	e.adicionar_modulo("module.muro", Vector2(-6, 5), 90)
	for p in [Vector2(-10, 10), Vector2(10, -10), Vector2(0, 0)]:
		e.adicionar_loot(p, "loot.armas")
	igual(Array(e.salvar()), [], "salvou")
	var id: String = e.doc.creation.id
	var volta := EdicaoArena.de_doc(Criacoes.abrir(id).dados)
	igual([volta.mapa.modules.size(), volta.mapa.loot_points.size()], [2, 3], "reabriu igual")
	perto(volta.relevo.altura(Vector2.ZERO), 2.0, 0.01, "relevo salvo")
	var dados := arvore.root.get_node("Dados")
	var sessao := arvore.root.get_node("Sessao")
	dados.catalogo = Catalogo.de_dicionario(volta.doc)
	sessao.config = volta.config_teste(true)
	sessao.config.semente = 4
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	var passos := 0
	var caiu := false
	while not m.partida.terminou and passos < 60 * 400:
		await arvore.physics_frame
		passos += 1
		for c in m.resolver.participantes:
			if is_instance_valid(c) and c.global_position.y < -1.0:
				caiu = true
	certo(m.partida.terminou and m.partida.vencedor != null, "partida de bots termina (%d s)" % (passos / 60))
	certo(not caiu, "ninguém atravessa o relevo")
	m.queue_free()
	dados.recarregar()
	sessao.config = sessao.PADRAO.duplicate()
	Criacoes.apagar(id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
	await arvore.process_frame
