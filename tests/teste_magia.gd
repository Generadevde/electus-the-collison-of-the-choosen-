extends BaseTeste
## Três operações de magia, pelas mesmas regras para jogador e bot.


func _cena(equipes := []) -> Node:
	var s := arvore.root.get_node("Sessao")
	s.config = s.treino()
	s.config.magias = true
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	for i in 4:
		var c: Combatente = m.resolver.participantes[i]
		c.controlador = null
		if i > 0:
			c.estado.equipar_magias([])  # sem magia automática sorteada no alvo
		# ...nem o que ela já fez nos três passos acima (um domo automático durava a prova inteira e comia o dano)
		c.estado.escudo = 0
		c.estado.escudo_s = 0.0
		c.estado.vida = c.estado.vida_max
		c.global_position = Vector3(-18 + i * 12, 0, -20)
		if not equipes.is_empty():
			c.estado.equipe = equipes[i]
	return m


func _fechar(m: Node) -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.PADRAO.duplicate()
	m.queue_free()
	await arvore.process_frame
	await arvore.process_frame


func test_custo_recarga_e_energia() -> void:
	var c := catalogo()
	var e := EstadoCombate.new(c.ator("actor.duelista"), c)
	certo(not e.conjurar(0), "sem magia equipada não conjura")
	e.equipar_magias(c.lista("spells"))
	certo(e.conjurar(0), "conjura")
	certo(not e.atacar(Vector3.FORWARD), "não ataca conjurando")
	var saiu := -1
	for i in 30:
		e.avancar(DT)
		saiu = maxi(saiu, e.conjurou)
	igual(saiu, 0, "terminou a conjuração")
	certo(e.energia < 75.0 and e.recargas[0] > 2.0, "gastou energia e entrou em recarga")
	certo(not e.conjurar(0), "recusa em recarga")
	e.energia = 10.0
	certo(not e.conjurar(1), "recusa sem energia")


func test_orbe_acerta_e_explode_em_volta() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	p[0].global_position = Vector3(0, 0, 20)
	p[1].global_position = Vector3(0, 0, 12)
	p[2].global_position = Vector3(1.3, 0, 12)
	p[0].olhar_para(Vector3.FORWARD)
	await esperar_fisica(2)
	p[0].estado.conjurar(0)
	p[0].intencao.mira = p[1].torso()
	await esperar_fisica(60)
	igual([p[1].estado.vida, p[2].estado.vida, p[3].estado.vida], [78, 89, 100], "direto 22, em volta 11, longe nada")
	await _fechar(m)


func test_egide_absorve_e_expira_e_cobre_aliado() -> void:
	var m: Node = await _cena([0, 0, 1, 1])
	var p: Array = m.resolver.participantes
	p[0].global_position = Vector3(0, 0, 20)
	p[1].global_position = Vector3(2, 0, 20)
	p[2].global_position = Vector3(-2, 0, 20)
	await esperar_fisica(2)
	p[0].estado.conjurar(1)
	await esperar_fisica(20)
	igual([p[0].estado.escudo, p[1].estado.escudo, p[2].estado.escudo], [40, 40, 0], "aliado sim, inimigo não")
	p[1].estado.receber_dano(50)
	igual([p[1].estado.vida, p[1].estado.escudo], [90, 0], "absorve 40, passa 10")
	await esperar_fisica(60 * 5)
	igual(p[0].estado.escudo, 0, "expira")
	await _fechar(m)


func test_pulso_empurra_interrompe_e_guarda_reduz() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	p[0].global_position = Vector3(0, 0, 14)
	p[1].global_position = Vector3(0, 0, 12)
	await esperar_fisica(2)
	p[1].estado.espaco = 1
	p[0].estado.conjurar(2)
	await esperar_fisica(8)
	p[1].estado.armas[1] = catalogo().arma("weapon.martelo")
	p[1].estado.atacar(Vector3.BACK)
	await esperar_fisica(30)
	igual(p[1].estado.fase, EstadoCombate.Fase.LIVRE, "golpe interrompido")
	perto(p[1].global_position.z, 8.0, 0.35, "empurrado 4 m")
	igual(p[1].estado.vida, 92, "dano leve")
	igual(p[0].estado.vida, 100, "martelo não saiu")
	await _fechar(m)


func test_aliado_nao_leva_golpe() -> void:
	var a := participante(Vector3.ZERO, Vector3.FORWARD)
	var b := participante(Vector3.FORWARD * 1.5, Vector3.BACK)
	a.estado.equipe = 0
	b.estado.equipe = 0
	igual(golpe([a, b]).size(), 0, "mesma equipe")
	b.estado.equipe = 1
	igual(golpe([a, b]).size(), 1, "equipe adversária")


func test_bots_usam_as_tres_magias() -> void:
	var s := arvore.root.get_node("Sessao")
	s.config = s.battle_royale(7, "difficulty.dificil", false, "map.vale")
	s.config.merge({"so_bots": true, "semente": 2, "magias": true, "inicio": "centralizado"}, true)
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	var usos := {}
	m.resolver.magia.connect(func(_c, r): usos[r.id] = usos.get(r.id, 0) + 1)
	var n := 0
	while not m.partida.terminou and n < 60 * 200:
		await arvore.physics_frame
		n += 1
	certo(usos.size() >= 6, "bots usaram magias variadas: %s" % usos)
	await _fechar(m)


func test_editor_de_magia_limita_e_migra() -> void:
	var e := EdicaoMagia.nova("Teste")
	igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "nova é válida")
	e.definir("damage", 60)
	e.efeito(0, "damage")
	e.efeito(1, "slow")
	igual(e.magia.effects.size(), 2, "dois efeitos além da forma")
	certo(not Catalogo.de_dicionario(e.doc).valido(), "forte demais no equilibrado")
	e.modo_livre(true)
	igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "livre aceita")
	e.efeito(0, "")
	igual(e.magia.effects[0].type, "slow", "remover o primeiro sobe o segundo")
	e.visual("projetil", "vfx.brasa")
	e.visual("impacto", "vfx.estouro_gelo")
	e.visual("projetil", "")
	igual(e.magia.vfx, ["vfx.estouro_gelo"], "um visual por base")
	var d: Dictionary = catalogo().dados.duplicate(true)
	for g in ["vfx", "spell_rules", "progression"]:
		d.erase(g)
	d.schema_version = 8
	igual(Array(Catalogo.de_dicionario(d).erros), [], "versão 8 migra")


## Critério do design: lentidão primeiro, e o dano extra só em quem está lento.
func test_efeitos_encadeados_com_condicao() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	p[0].global_position = Vector3(0, 0, 20)
	p[1].global_position = Vector3(0, 0, 17)
	p[0].estado.vida = 50
	var magia := {"id": "spell.teste", "name": "T", "text": "", "operation": "pulse", "cost": 10, "cooldown_s": 5, "cast_s": 0.2, "color": "#ffffff",
		"pulse": {"radius_m": 5, "push_m": 0.1, "damage": 10}, "vfx": [],
		"effects": [{"type": "damage", "value": 20, "duration_s": 0, "target": "hit", "requires": "slow"}, {"type": "slow", "value": 50, "duration_s": 3, "target": "hit", "requires": ""}]}
	p[0].estado.equipar_magias([magia])
	await esperar_fisica(2)
	p[0].estado.conjurar(0)
	await esperar_fisica(30)
	igual(p[1].estado.vida, 90, "não estava lento: só o dano da forma")
	certo(p[1].estado.lento_s > 0.0, "ficou lento")
	igual(p[1].estado.velocidade_desejada(Vector3.FORWARD).length(), p[1].estado.velocidade * 0.5, "metade da velocidade")
	magia.effects.reverse()
	magia.effects.append({"type": "heal", "value": 15, "duration_s": 0, "target": "self", "requires": ""})
	p[1].estado.lento_s = 0.0
	p[0].estado.recargas[0] = 0.0
	p[0].estado.conjurar(0)
	await esperar_fisica(30)
	igual(p[1].estado.vida, 60, "lento antes do dano: 10 mais 20")
	igual(p[0].estado.vida, 65, "curou quem conjurou")
	certo(p[3].estado.vida == 100 and p[3].estado.lento_s <= 0.0, "longe não é afetado")
	await _fechar(m)


func test_projetil_leva_os_efeitos_so_se_acertar() -> void:
	var m: Node = await _cena()
	var p: Array = m.resolver.participantes
	p[0].global_position = Vector3(0, 0, 20)
	p[1].global_position = Vector3(0, 0, 12)
	p[0].olhar_para(Vector3.FORWARD)
	var magia := {"id": "spell.teste", "name": "T", "text": "", "operation": "projectile", "cost": 10, "cooldown_s": 5, "cast_s": 0.2, "color": "#ffffff", "vfx": [],
		"projectile": EdicaoMagia.PADRAO.projectile.duplicate(), "effects": [{"type": "slow", "value": 40, "duration_s": 3, "target": "hit", "requires": ""}]}
	magia.projectile.splash_m = 0
	p[0].estado.equipar_magias([magia])
	await esperar_fisica(2)
	p[0].estado.conjurar(0)
	p[0].intencao.mira = p[1].torso()
	await esperar_fisica(14)
	certo(p[1].estado.lento_s <= 0.0, "nada antes de chegar")
	await esperar_fisica(40)
	igual(p[1].estado.vida, 80, "dano direto")
	certo(p[1].estado.lento_s > 0.0, "lento ao ser atingido")
	await _fechar(m)


func test_efeito_visual_nao_muda_combate() -> void:
	Criacoes.pasta = "user://teste_efeito"
	var f := EdicaoEfeito.novo("Neve")
	igual(Array(f.salvar()), [], "efeito salvo")
	var e := EdicaoMagia.nova("Nevasca")
	var antes: Dictionary = e.magia.projectile.duplicate()
	e.visual("impacto", f.fx.id)
	igual(Array(e.salvar()), [], "magia salva com o efeito")
	igual(e.magia.projectile, antes, "números iguais")
	f.definir("color", "#112233")
	f.salvar()
	var d := Criacoes.atualizar(Criacoes.abrir(e.doc.creation.id).dados)
	igual(Catalogo.de_dicionario(d).item(f.fx.id).color, "#112233", "efeito alterado chega à magia")
	igual(Criacoes.catalogo_com("", true).item(f.fx.id).color, "#112233", "e à partida")
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(Criacoes.pasta)
	Criacoes.pasta = Criacoes.PASTA_PADRAO
