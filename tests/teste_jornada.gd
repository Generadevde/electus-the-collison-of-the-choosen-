extends BaseTeste
## O mundo: começo sorteado, viagem, lojas, missões, lutas e gravação.


func _nova(semente := 7) -> Dictionary:
	Jornada.pasta = "user://teste_jornada"
	var k: Dictionary = Jornada.ofertas(semente)[0]
	Jornada.comecar(k, "Teste", "cavaleiro", semente)
	return k


func _limpar() -> void:
	for f in DirAccess.get_files_at(Jornada.pasta):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Jornada.pasta.path_join(f)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jornada.pasta))
	Jornada.d = {}
	Jornada.pasta = "user://"


func test_dados_do_mundo() -> void:
	Jornada.d = {"tamanho": 3}
	var r := Jornada.regras()
	var cat := catalogo()
	var alcance := {}
	var fila := [r.cells[0].pos]
	while not fila.is_empty():
		var p: Array = fila.pop_back()
		if not alcance.has(Jornada.chave(p)):
			alcance[Jornada.chave(p)] = true
			fila.append_array(Jornada.vizinhas(p).map(func(c): return c.pos))
	igual(alcance.size(), r.cells.size(), "dá para chegar a todas as regiões")
	for b in r.biomes:
		certo(not cat.item(b.map).is_empty() and not cat.item(b.weather).is_empty() and not cat.item(b.element).is_empty(), "bioma " + b.id)
		certo(r.cells.any(func(c): return int(c.size) <= 1 and c.biome == b.id and c.places.has("cidade") and c.fame == 0), "cidade inicial em " + b.id)
		certo(r.cells.any(func(c): return c.biome == b.id and c.places.has("covil")), "chefe em " + b.id)
	for x in r.rivals:
		certo(not Jornada.celula(x.cell).is_empty() and not cat.item(x.weapon).is_empty(), "rival " + x.id)
		for rec in x.recipes:
			igual(Array(Magia.problemas({"id": x.id, "recipe": rec, "operation": Magia.achar(cat.dados.magic, "forms", rec.form).get("operation", "")}, cat.dados.magic)), [], x.id)
	for w in r.prices.weapons.keys() + r.prices.items.keys():
		certo(not cat.item(w).is_empty(), w)


func test_kits_servem() -> void:
	for s in 60:
		var l := Jornada.ofertas(s + 1)
		igual(l.size(), 3, "três kits")
		for k in l:
			certo(k.elements.size() == 2 and k.elements[0] != k.elements[1] and k.forms.size() == 3, "peças diferentes")
			certo(k.forms.any(func(f): return f in Jornada.regras().start.attack_forms), "tem ataque")
			certo(k.forms.any(func(f): return k.touches[0] in Magia.achar(catalogo().dados.magic, "forms", f).touches), "o toque serve")
	certo(Jornada.ofertas(1) == Jornada.ofertas(1) and Jornada.ofertas(1) != Jornada.ofertas(2), "sorteio pela semente")
	var k := _nova()
	igual(Jornada.bioma(Jornada.aqui()).element, k.elements[0], "começa na terra do primeiro elemento")
	igual(Jornada.d.magias.size(), 3, "três magias prontas")
	_limpar()


func test_viagem_fama_e_nevoa() -> void:
	_nova()
	var d := Jornada.d
	var viz := Jornada.vizinhas(d.pos)
	certo(viz.all(func(c): return Jornada.vista(c.pos)), "vê as vizinhas")
	certo(d.vistos.size() < Jornada.celulas().size(), "o resto tem névoa")
	var fechada: Dictionary = Jornada.celulas().filter(func(c): return c.fame >= 3)[0]
	d.pos = Jornada.vizinhas(fechada.pos)[0].pos
	certo(Jornada.viajar(fechada.pos) != "", "pede fama")
	d.fama = 999
	igual(Jornada.viajar(fechada.pos), "", "com fama, entra")
	d.evento = {}
	certo(Jornada.viajar([0, 0]) != "", "mar não")
	var dia: int = d.dia
	for i in 6:
		d.evento = {}
		igual(Jornada.viajar(Jornada.vizinhas(d.pos)[0].pos), "", "anda")
	igual(int(d.dia), dia + 1, "seis passos, um dia")
	_limpar()


func test_lojas() -> void:
	_nova()
	var d := Jornada.d
	d.moedas = 0
	certo(Jornada.comprar("item.pocao") != "", "sem moedas")
	d.moedas = 5000
	igual(Jornada.comprar("item.pocao"), "", "compra")
	igual(int(d.itens["item.pocao"]), 2, "duas poções")
	for x in Jornada.escola():
		if not Jornada.tem_peca(x[0], x[1]):
			var antes: int = d.moedas
			igual(Jornada.comprar_peca(x[0], x[1]), "", "aprende")
			igual(int(d.moedas), antes - x[2], "pagou")
			certo(Jornada.tem_peca(x[0], x[1]), "ficou com a peça")
	certo(Jornada.comprar_peca("elements", "element.nada") != "", "o que não ensinam não vende")
	igual(Jornada.reforcar(), "", "proteção")
	for x in Jornada.mercado():
		if x[0].begins_with("weapon.") and not d.armas.has(x[0]):
			Jornada.comprar(x[0])
	var a: String = d.armas[0]
	igual(Jornada.vender_arma(a), "", "vende")
	while d.armas.size() > 1:
		Jornada.vender_arma(d.armas[0])
	certo(Jornada.vender_arma(d.armas[0]) != "" and d.empunhadas.size() == 1, "nunca fica sem arma")
	d.vida = 40
	igual(Jornada.descansar(), "", "dorme")
	igual(int(d.vida), 100, "inteiro")
	var falta: String = catalogo().dados.magic.elements.filter(func(e): return not Jornada.tem_peca("elements", e.id))[0].id
	certo(Jornada.guardar_magia("X", {"element": falta, "form": d.pecas.forms[0], "touch": "", "power": 0.5}) != "", "só monta com o que conhece")
	igual(Jornada.guardar_magia("X", {"element": d.pecas.elements[0], "form": d.pecas.forms[0], "touch": "", "power": 0.5}), "", "guarda")
	Jornada.equipar(0, 3)
	certo(Jornada.esquecer(3) != "", "equipada não se esquece")
	igual(Jornada.esquecer(0), "", "a outra sim")
	igual(int(d.equipadas[0]), 2, "os espaços acompanham")
	_limpar()


func test_lutas_premio_derrota_e_missao() -> void:
	_nova()
	var d := Jornada.d
	for t in ["duel", "pairs", "together", "bandits", "boss"]:
		d.aliado = t == "pairs"
		var r := Jornada.preparar_luta(t, "zuleica")
		certo(not r.has("erro"), "%s monta: %s" % [t, r.get("erro", "")])
		igual(d.luta.tipo, t, "luta pendente")
	d.luta = {}
	var moedas: int = d.moedas
	Jornada.preparar_luta("duel", "brida")
	Jornada.aceitar({"id": "x", "tipo": "rival", "alvo": "brida", "total": 1, "feito": 0, "texto": "", "moedas": 100})
	certo(not Jornada.concluir(true, 37, {"item.pocao": 0}).is_empty(), "relato")
	certo(d.moedas > moedas and d.fama > 0, "ganhou")
	igual([int(d.vida), int(d.itens["item.pocao"])], [37, 0], "vida e poções continuam como terminaram")
	moedas = d.moedas
	certo(Jornada.concluir(true, 100).is_empty() and d.moedas == moedas, "não paga duas vezes")
	igual(Jornada.receber(0), "", "missão paga")
	igual(Jornada.nivel_rival(Jornada.rival("brida")), 1, "a rival treina")
	d.moedas = 1000
	Jornada.preparar_luta("duel", "brida")
	Jornada.concluir(false)
	igual(int(d.moedas), 940, "derrota custa no máximo 60")
	var n: int = d.pecas.elements.size() + d.pecas.forms.size() + d.pecas.touches.size()
	Jornada.preparar_luta("boss")
	Jornada.concluir(true, 50)
	igual(d.pecas.elements.size() + d.pecas.forms.size() + d.pecas.touches.size(), n + 2, "o chefe ensina duas peças")
	d.pos = Jornada.celulas().filter(func(c): return c.places.has("estadio"))[0].pos
	Jornada.entrar_torneio()
	for i in 3:
		certo(not Jornada.preparar_luta("tournament").has("erro"), "fase %d" % i)
		Jornada.concluir(true, 80)
	certo(d.torneio.is_empty(), "campeão")
	_limpar()


func test_gravacao() -> void:
	_nova()
	Jornada.d.moedas = 777
	Jornada.preparar_luta("duel", "ivo")
	certo(Jornada.salvar(), "grava")
	Jornada.d = {}
	certo(Jornada.carregar(), "lê")
	igual(int(Jornada.d.moedas), 777, "moedas")
	certo(Jornada.d.luta.is_empty(), "luta interrompida não conta")
	igual(Jornada.viajar(Jornada.vizinhas(Jornada.d.pos).filter(func(c): return c.fame == 0)[0].pos), "", "segue viagem depois de ler")
	var f := FileAccess.open(Jornada.arquivo(), FileAccess.WRITE)
	f.store_string("estragado")
	f.close()
	certo(Jornada.carregar(), "usa a cópia")
	_limpar()


func test_luta_do_mundo_ate_o_fim() -> void:
	_nova()
	var s := arvore.root.get_node("Sessao")
	var dd := arvore.root.get_node("Dados")
	Jornada.d.vida = 60
	var r := Jornada.preparar_luta("duel", "ivo")
	dd.catalogo = r.catalogo
	s.config = r.config
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var eu: Combatente = m.partida.jogador
	igual([eu.estado.vida, eu.estado.nome != "", eu.estado.magias.size()], [60, true, 3], "entra como está na jornada")
	igual(m.resolver.participantes[1].estado.nome, "Ivo", "contra quem desafiou")
	certo(not m.resolver.participantes[1].estado.arma_atual().id == "weapon.punhos", "armado")
	certo(not eu.estado.utils[0].is_empty(), "leva a poção")
	var moedas: int = Jornada.d.moedas
	m.partida.serie[0] = 1
	m.partida._terminar(0)
	certo(Jornada.d.moedas > moedas and Jornada.d.luta.is_empty(), "prêmio no fim")
	m.queue_free()
	s.config = s.PADRAO.duplicate()
	dd.recarregar()
	await arvore.process_frame
	_limpar()


func test_regioes_validas_e_andaveis() -> void:
	Jornada.d = {"tamanho": 3}
	var base: Dictionary = catalogo().dados
	var ruins := []
	var vistos := {}
	for c in Jornada.celulas():
		var r := Jornada.regiao(c.pos)
		var d := base.duplicate()
		d.maps = [r.map]
		d.match_modes = [base.match_modes.filter(func(x): return x.id == "mode.duelo")[0].merged({"map": r.map.id}, true)]
		var cat := Catalogo.de_dicionario(d)
		if not cat.valido():
			ruins.append("%s: %s" % [c.name, cat.erros[0]])
			continue
		for l in c.places:
			certo(r.points.any(func(p): return p.kind == ("mercado" if l == "cidade" else "bando" if l == "ruinas" else l)), "%s tem %s" % [c.name, l])
		igual(r.gates.size(), Jornada.vizinhas(c.pos).size(), c.name + ": uma saída por vizinha")
		certo(r.points.any(func(p): return p.kind == "bando"), c.name + " tem saqueadores")
		# Cozinhar a navegação demora: a suíte confere uma região por bioma; com --todas, o mundo inteiro.
		if vistos.has(c.biome) and not OS.get_cmdline_user_args().has("--todas"):
			continue
		vistos[c.biome] = true
		var a := Arena.new()
		arvore.root.add_child(a)
		a.montar(r.map)
		await a.navegacao_pronta()
		var nav := a.regiao_nav.get_navigation_map()
		var de: Vector3 = a.inicios()[0]
		for p in r.points + r.gates:
			var ate := Vector3(p.pos[0], a.altura(Vector2(p.pos[0], p.pos[1])), p.pos[1])
			var cam := NavigationServer3D.map_get_path(nav, de, ate, true)
			if cam.is_empty() or Regras.distancia_h(cam[-1], ate) > 2.0:
				ruins.append("%s: não chega a %s" % [c.name, p.get("kind", str(p.get("to")))])
		a.free()
	igual(ruins, [], "regiões")
	Jornada.d = {}


## Em qualquer tamanho o mundo é um só pedaço, tem cidade, chefe e estádio, e dá para chegar a todo lugar com a fama certa.
func test_tamanhos_e_temas() -> void:
	var r := Jornada.regras()
	for t in 4:
		Jornada.d = {"tamanho": t}
		var cs := Jornada.celulas()
		igual(cs.size(), int(r.sizes[t].cells), "contagem do tamanho %d" % t)
		for l in ["cidade", "covil", "estadio", "laboratorio"]:
			certo(cs.any(func(c): return c.places.has(l)), "tamanho %d tem %s" % [t, l])
		for k in ["theme.medieval", "theme.contemporaneo", "theme.futurista"]:
			certo(cs.any(func(c): return Jornada.tema(c) == k), "tamanho %d tem %s" % [t, k])
			certo(Jornada.rivais().any(func(x): return Jornada.tema(Jornada.celula(x.cell)) == k), "rival de %s" % k)
		var visto := {}
		var fila := [cs[0].pos]
		while not fila.is_empty():
			var p: Array = fila.pop_back()
			if not visto.has(Jornada.chave(p)):
				visto[Jornada.chave(p)] = true
				fila.append_array(Jornada.vizinhas(p).map(func(c): return c.pos))
		igual(visto.size(), cs.size(), "tamanho %d é um pedaço só" % t)
		for x in Jornada.ofertas(9, t):
			certo(Jornada.arma_serve(x.weapon, Jornada.tema(Jornada.celula(x.cell))), "arma do kit é do tema da casa")
	for x in r.rivals:
		var casa: Dictionary = r.cells.filter(func(c): return Jornada.chave(c.pos) == Jornada.chave(x.cell))[0]
		certo(Jornada.arma_serve(x.weapon, Jornada.tema(casa)), x.name + " usa arma do seu tema")
	Jornada.d = {}


func test_luta_so_com_o_tema_da_regiao() -> void:
	_nova()
	var d := Jornada.d
	d.armas = ["weapon.espada"]
	d.empunhadas = ["weapon.espada"]
	for c in Jornada.celulas():
		if not c.places.has("cidade"):
			continue
		d.pos = c.pos
		var tema: Dictionary = catalogo().item(Jornada.tema())
		certo(Jornada.armas_daqui().all(func(a): return tema.weapons.has(a)), c.name + ": armas do tema")
		certo(Jornada.mercado().all(func(x): return x[0].begins_with("item.") or tema.weapons.has(x[0])), c.name + ": mercado do tema")
		var r := Jornada.preparar_luta("bandits")
		igual(r.config.tema, tema.id, "tema da luta")
		certo(r.config.ondas.list.all(func(o): return o.all(func(x): return x.actor == Jornada.inimigo(x.actor.trim_prefix("actor.").trim_prefix("c_").trim_prefix("f_")))), "saqueadores do tema")
	for m in catalogo().lista("match_modes"):
		var r := Jornada.preparar_salao(m.id)
		certo(not r.has("erro"), "%s: %s" % [m.name, r.get("erro", "")])
	var moedas: int = d.moedas
	Jornada.concluir_salao(true, 1, 2)
	igual(int(d.moedas), moedas + 76, "prêmio do salão")
	arvore.root.get_node("Dados").recarregar()
	_limpar()


## Entra na região, vence os saqueadores ali mesmo, compra numa janela e sai por uma porta.
func test_andar_pela_regiao() -> void:
	_nova()
	var s := arvore.root.get_node("Sessao")
	var dd := arvore.root.get_node("Dados")
	Jornada.d.vida = 70
	var r := Jornada.preparar_regiao()
	certo(not r.has("erro"), r.get("erro", ""))
	dd.catalogo = r.catalogo
	s.config = r.config
	var m: Node = load("res://scenes/Main.tscn").instantiate()
	arvore.root.add_child(m)
	await esperar_fisica(3)
	var ex: Exploracao = m.get_children().filter(func(x): return x is Exploracao)[0]
	var eu: Combatente = m.partida.jogador
	igual(eu.estado.vida, 70, "a vida da jornada")
	certo(ex.pontos.any(func(p): return p.nome == "Mercado"), "cidade com mercado")
	certo(ex.grupos.size() == 1 and ex.grupos[0].size() >= 2, "há saqueadores")
	var casa: Vector3 = ex.grupos[0][0].global_position
	await esperar_fisica(240)
	certo(ex.grupos[0].all(func(c): return Regras.distancia_h(c.global_position, casa) < 30.0), "eles ficam na área deles")
	eu.global_position = ex.pontos.filter(func(p): return p.nome == "Mercado")[0].pos + Vector3(0.5, 0.1, 0.5)
	igual(ex.mais_perto().nome, "Mercado", "perto do mercado")
	ex.mais_perto().acao.call()
	certo(arvore.paused and ex._mundo.visible, "a janela abre e o mundo espera")
	Jornada.d.moedas = 500
	Jornada.comprar("item.pocao")
	ex._fechar()
	certo(not arvore.paused and eu.estado.utils[0].qtd == 2, "a poção comprada está na bolsa")
	var fama: int = Jornada.d.fama
	for c in ex.grupos[0].duplicate():
		c.estado.morrer()
	m.resolver.caidos.emit([])
	certo(Jornada.d.fama > fama and Jornada.limpo(Jornada.d.pos) and ex.grupos.is_empty(), "prêmio pelos saqueadores")
	certo(not m.partida.terminou and eu.estado.vivo(), "a região continua")
	ex._ao_sair()
	certo(not Jornada.d.na_regiao and not Jornada.d.onde.is_empty(), "guarda o lugar ao sair")
	m.queue_free()
	s.config = s.PADRAO.duplicate()
	dd.recarregar()
	await arvore.process_frame
	_limpar()
