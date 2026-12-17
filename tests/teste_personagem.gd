extends BaseTeste
## Personagens criados: limites, ida e volta, uso pelo jogador e por bots, aparência separada da ficha.

const PASTA := "user://teste_personagem"


func _limpar() -> void:
	for c in Criacoes.listar():
		Criacoes.apagar(c.id)
	DirAccess.remove_absolute(PASTA)
	Criacoes.pasta = Criacoes.PASTA_PADRAO


func test_ficha_equilibrada_compensa_pontos() -> void:
	var e := EdicaoPersonagem.nova("Teste")
	igual(Array(Catalogo.de_dicionario(e.doc).erros), [], "novo é válido")
	e.definir("hp", 999)
	igual(e.ficha.hp, 130.0, "vida presa ao máximo")
	igual(e.erros_ficha().size(), 1, "passou dos pontos")
	e.definir("speed_mps", 4.25)
	igual(e.erros_ficha().size(), 0, "menos velocidade compensa")
	e.ficha_livre(true)
	e.definir("hp", 400)
	certo(Catalogo.de_dicionario(e.doc).valido(), "ficha livre aceita 400 de vida")


func test_aparencia_nao_muda_a_ficha() -> void:
	var e := EdicaoPersonagem.nova("Teste")
	var antes := e.ficha.duplicate(true)
	e.ficha.model = "mago"
	e.cor("cloth", "c0392b")
	for k in ["hp", "speed_mps", "armor", "weapons", "spells", "profile"]:
		igual(e.ficha[k], antes[k], k)


## Critério do design: dois personagens distintos, salvar, reabrir, jogar com um e dar o outro a um bot.
func test_dois_personagens_jogador_e_bot() -> void:
	Criacoes.pasta = PASTA
	var w := EdicaoArma.nova("Lança-chamas frio", "class.adaga")
	igual(Array(w.salvar()), [], "arma salva")
	var a := EdicaoPersonagem.nova("Brisa")
	a.ficha.model = "ladina"
	a.cor("cloth", "8e44ad")
	a.definir("hp", 80)
	a.definir("speed_mps", 5.5)
	a.ficha.weapons = [w.arma.id, "weapon.besta"]
	igual(Array(a.salvar()), [], "usa arma criada")
	var b := EdicaoPersonagem.nova("Muralha")
	b.ficha.model = "sentinela"
	b.ficha_livre(true)
	b.definir("hp", 300)
	b.ficha.profile = "profile.cauteloso"
	b.ficha.weapons = ["weapon.martelo"]
	igual(Array(b.salvar()), [], "ficha livre salva")
	var cat := Criacoes.catalogo_com("", false)
	igual(Array(cat.erros), [], "catálogo combinado válido")
	igual(cat.item(a.ficha.id).speed_mps, 5.5, "reaberto igual")
	certo(not cat.arma(w.arma.id).is_empty(), "leva a arma junto")
	var dados := arvore.root.get_node("Dados")
	var s := arvore.root.get_node("Sessao")
	dados.catalogo = cat
	for regime in ["equilibrado", "livre"]:
		s.config = s.de_modo(cat.item("mode.mata_mata"))
		s.config.merge({"personagem": a.ficha.id, "elenco": [b.ficha.id], "regime": regime, "semente": 2}, true)
		var m: Node = load("res://scenes/Main.tscn").instantiate()
		arvore.root.add_child(m)
		await esperar_fisica(3)
		var eu: Combatente = m.resolver.participantes[0]
		var bot: Combatente = m.resolver.participantes[1]
		igual([eu.modelo, eu.estado.vida_max, eu.estado.velocidade, eu.estado.armas[0].id], ["ladina", 80, 5.5, w.arma.id], "jogador com a ficha")
		igual([bot.modelo, bot.estado.nome, bot.controlador.perfil.id], ["sentinela", "Muralha", "profile.cauteloso"], "bot com aparência e perfil")
		igual(bot.estado.vida_max, 100 if regime == "equilibrado" else 300, "ficha livre só vale no regime livre")
		m.queue_free()
		await arvore.process_frame
		await arvore.process_frame
	dados.recarregar()
	s.config = s.PADRAO.duplicate()
	_limpar()
